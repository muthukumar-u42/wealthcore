#!/usr/bin/env python3
"""CPA announcements, record-date snapshot, cash dividend entitlements, pay date (JCPAANNL/JCPARCDT/JCPAENTL/JCPAPAYD).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Vendor calendar feeds (REF JREFCACL -> WCL.REF.CACAL.KSDS) on top of the golden inbound:
  03-16 VNDA announces CA26TFAC0101 TFAC cash dividend 0.24, ex = record 2026-03-25, pay 2026-04-01;
        CA26BLPK0101 BLPK 0.30 (record 03-25); CA26QRVX0101 QRVX 0.50 with ex 03-24 / record 03-25.
  03-17 VNDB repeats TFAC with the same terms -> CONFIRMD (CPA-BR-001);
        VNDB sends BLPK at 0.35 -> sources disagree, stays ANNOUNCD (CPA-BR-001 RC 4).
  QRVX: regular dividend with ex != record -> CPA-BR-010 RC 4; never confirmed -> at its record date
        JCPARCDT takes no snapshot and raises CPA-BR-001.
Tax status (CLI W-9 / W-8BEN, re-derived nightly by JCLITAXD, CPA-BR-021):
  AC00004417 (GT-001, client W-9 not certified -> BKUP 24%)   1,250 TFAC -> gross 300.00, wht 72.00 (GS-21)
  AC00009010 (Canadian resident, valid W-8BEN -> treaty 15%)    300 TFAC -> gross  72.00, wht 10.80
  AC00009011 (UK, no W-8BEN -> NRA 30%)                         600 TFAC -> gross 144.00, wht 43.20
  AC00009012 (IRA, exempt)                                      700 TFAC -> gross 168.00, wht  0.00
Event totals: 4 holders, eligible 2,850, gross 684.00, withholding 126.00. A rerun changes nothing.
GL: record date (JCPAENTL -> JGLXPOST CPA) Dr 1100-00 / Cr 2280-00 684.00 (CPA-BR-050).
Pay date 2026-04-01 (JCPAPAYD): net credited to free cash (228.00 / 61.20 / 100.80 / 168.00, CSH moves CDIV),
  entitlements and event PAID, GL CPADIVPY clears 1100-00 and 2280-00 and books 126.00 to 2320-00.
  A rerun of JCPAPAYD pays nothing twice.
Usage: python3 tests/apps/cpa/test_cpaentl.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cus", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cuslocp import N, check, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402

def runner(work, ib):
    env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(ib))

    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                              capture_output=True, text=True)
    return run


DIV = {"CC-EVENT-TYPE": "CDIV", "CC-EX-DATE": 20260325, "CC-RECORD-DATE": 20260325}


def corp(sec, eid, src, rate, act="A", **kw):
    r = dict(DIV, **{"CC-SECURITY-ID": sec, "CC-ACTION": act, "CC-EVENT-ID": eid, "CC-SOURCE": src,
                     "CC-CASH-RATE": rate, "CC-PAY-DATE": 20260401})
    r.update(kw)
    return r


FEEDS = {
    "20260316": [corp("TFAC", "CA26TFAC0101", "VNDA", 0.24),
                 corp("BLPK", "CA26BLPK0101", "VNDA", 0.30),
                 corp("QRVX", "CA26QRVX0101", "VNDA", 0.50, **{"CC-EX-DATE": 20260324,
                                                              "CC-PAY-DATE": 20260331})],
    "20260317": [corp("TFAC", "CA26TFAC0101", "VNDB", 0.24, "C"),
                 corp("BLPK", "CA26BLPK0101", "VNDB", 0.35, "C")],
}


def inbox(tmp):
    ib = tmp / "inbox"
    shutil.copytree(ROOT / "tests/golden/inbound", ib)
    for d, recs in FEEDS.items():
        doc = {"file_id": "CORPACT", "copybook": "REFCCACL", "hash_field": "CC-RATIO-NEW",
               "key_field": "CC-EVENT-ID", "records": recs}
        (ib / d).mkdir(exist_ok=True)
        (ib / d / "corpact.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))
    return ib


def set_tax(work):
    cb, recs, save = ksds(work, "WCL.CLI.CLIMAST.KSDS", "CLICCLNT")
    for x in recs:
        cid = cb.get(x, "CC-CLIENT-ID").strip()
        if cid == "CL00002201":
            cb.put(x, "CC-W9-STATUS", "PEND")
        elif cid == "CL00003010":
            cb.put(x, "CC-CITIZENSHIP", "CA"); cb.put(x, "CC-RESIDENCE", "CA")
            cb.put(x, "CC-W9-STATUS", ""); cb.put(x, "CC-W8-SIGN-DATE", 20250310)
            cb.put(x, "CC-W8-EXPIRY", 0)
        elif cid == "CL00003011":
            cb.put(x, "CC-CITIZENSHIP", "GB"); cb.put(x, "CC-RESIDENCE", "GB")
            cb.put(x, "CC-W9-STATUS", "")
    save(recs)
    cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    for x in recs:
        if cb.get(x, "AC-ACCOUNT-NO").strip() == "AC00009012":
            cb.put(x, "AC-ACCT-TYPE", "IR")
    save(recs)


def events(work):
    cb, recs, _ = ksds(work, "WCL.CPA.EVENT.KSDS", "CPACEVNT")
    return {cb.get(x, "EV-EVENT-ID").strip(): {k: cb.get(x, k) for k in (
        "EV-STATUS", "EV-SOURCE-1", "EV-SOURCE-2", "EV-SOURCE-CNT", "EV-HOLDER-CNT", "EV-ELIG-TOTAL",
        "EV-GROSS-TOTAL", "EV-WHT-TOTAL", "EV-RATE", "EV-DUE-BILL")} for x in recs}


def entl(work):
    cb, recs, _ = ksds(work, "WCL.CPA.ENTL.KSDS", "CPACENTL")
    return {cb.get(x, "EN-ACCOUNT-NO").strip(): " ".join([
        N(cb.get(x, "EN-ELIGIBLE-QTY")), N(cb.get(x, "EN-GROSS-CASH")), cb.get(x, "EN-WHT-CODE").strip(),
        N(cb.get(x, "EN-WHT-RATE")), N(cb.get(x, "EN-WHT-AMOUNT")), N(cb.get(x, "EN-NET-CASH")),
        cb.get(x, "EN-STATUS").strip()]) for x in recs if cb.get(x, "EN-EVENT-ID").strip() == "CA26TFAC0101"}


def glbal(work):
    cb, recs, _ = ksds(work, "WCL.GLX.BALANCE.KSDS", "GLXCBAL")
    out = {}
    for x in recs:
        k = cb.get(x, "GB-GL-ACCT").strip()
        out[k] = out.get(k, 0) + cb.get(x, "GB-DR-TOTAL") - cb.get(x, "GB-CR-TOTAL")
    return out


def moves(work, gdg, gen="(0)"):
    cat = Catalog(work)
    cb = Copybook.load(ROOT / "mainframe/copybooks/CSHCMOVE.cpy")
    b = Path(cat.path(cat.resolve(gdg + gen)[0])).read_bytes()
    out = []
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            continue
        out.append((cb.get(r, "MV-ACCOUNT-NO").strip(), N(cb.get(r, "MV-AMOUNT"))))
    return out


def busdt(work, data=None):
    """Read (or put back) the business-date record, so a job can be rerun on the date it ran."""
    p = Path(Catalog(work).path("WCL.REF.BUSDT"))
    if data is None:
        return p.read_bytes()
    p.write_bytes(data)


def rejects(work):
    out = []
    for p in sorted((work / "data").glob("WCL.CPA.REJECTS.G*")):
        b = p.read_bytes()
        out += [b[i:i + 400].decode(errors="replace") for i in range(0, len(b), 400)]
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cpaentl-"))
    try:
        work = tmp / "a"
        run = runner(work, inbox(tmp))
        check("init", 0, run("init").returncode)
        set_tax(work)
        r = run("days", "20260316", "20260317")
        check("DAILY 03-16 .. 03-17", 0, r.returncode)
        check("JCPAANNL ran OK", True, "$HASP395 JCPAANNL ENDED - OK" in r.stdout)
        ev = events(work)
        t = ev.get("CA26TFAC0101", {})
        check("TFAC confirmed by two agreeing sources", "CONFIRMD VNDA VNDB 2",
              f"{t.get('EV-STATUS', '').strip()} {t.get('EV-SOURCE-1', '').strip()} "
              f"{t.get('EV-SOURCE-2', '').strip()} {t.get('EV-SOURCE-CNT')}")
        check("TFAC rate 0.24, regular (no due bill)", "0.24 N",
              f"{N(t.get('EV-RATE', 0))} {t.get('EV-DUE-BILL')}")
        check("BLPK sources disagree -> still ANNOUNCD", "ANNOUNCD",
              ev.get("CA26BLPK0101", {}).get("EV-STATUS", "").strip())
        check("QRVX announced once", "ANNOUNCD 1", f"{ev.get('CA26QRVX0101', {}).get('EV-STATUS', '').strip()} "
                                                  f"{ev.get('CA26QRVX0101', {}).get('EV-SOURCE-CNT')}")
        rj = rejects(work)
        check("CPA-BR-001 BLPK disagreement rejected", True,
              any("CPA-BR-001" in x and "CA26BLPK0101" in x and "SOURCES DISAGREE" in x for x in rj))
        check("CPA-BR-010 QRVX ex != record rejected", True,
              any("CPA-BR-010" in x and "CA26QRVX0101" in x for x in rj))
        r = run("days", "20260318", "20260324")
        check("DAILY 03-18 .. 03-24", 0, r.returncode)
        check("nothing snapped before the record date", "CONFIRMD",
              events(work)["CA26TFAC0101"]["EV-STATUS"].strip())
        bd25 = busdt(work)
        r = run("days", "20260325", "20260325")
        check("DAILY 03-25 (record date)", 0, r.returncode)
        for j in ("JCPARCDT", "JCPAENTL", "JCPAZEVT", "JCPAZHSN", "JCPAZENT"):
            check(f"{j} ran OK", True, f"$HASP395 {j} ENDED - OK" in r.stdout)
        ev = events(work)
        t = ev["CA26TFAC0101"]
        check("TFAC ENTITLED: 4 holders, eligible 2,850", "ENTITLED 4 2850",
              f"{t['EV-STATUS'].strip()} {t['EV-HOLDER-CNT']} {N(t['EV-ELIG-TOTAL'])}")
        check("TFAC gross 684.00, withholding 126.00", "684 126",
              f"{N(t['EV-GROSS-TOTAL'])} {N(t['EV-WHT-TOTAL'])}")
        e = entl(work)
        check("GS-21 AC00004417 1,250 x 0.24 = 300.00, backup 24% = 72.00, net 228.00",
              "1250 300 BKUP 24 72 228 CALC", e.get("AC00004417"))
        check("AC00009010 Canadian treaty 15%", "300 72 TRTY 15 10.8 61.2 CALC", e.get("AC00009010"))
        check("AC00009011 UK without W-8BEN NRA 30%", "600 144 NRA 30 43.2 100.8 CALC", e.get("AC00009011"))
        check("AC00009012 IRA exempt", "700 168 IRA 0 0 168 CALC", e.get("AC00009012"))
        check("QRVX not snapped (unconfirmed)", "ANNOUNCD", ev["CA26QRVX0101"]["EV-STATUS"].strip())
        rj = rejects(work)
        check("CPA-BR-001 at record date for QRVX", True,
              any("CPA-BR-001" in x and "CA26QRVX0101" in x and "NOT CONFIRMED" in x for x in rj))
        cb, recs, _ = ksds(work, "WCL.CPA.HOLDSNAP.KSDS", "CPACHSNP")
        check("4 TFAC holders on HOLDSNAP", 4,
              sum(1 for x in recs if cb.get(x, "HS-EVENT-ID").strip() == "CA26TFAC0101"))
        later = busdt(work)
        busdt(work, bd25)
        r1 = run("job", "JCPARCDT", "--bdate", "20260325")
        r2 = run("job", "JCPAENTL", "--bdate", "20260325")
        busdt(work, later)
        check("rerun on 03-25: JCPARCDT RC 4 (QRVX still unconfirmed), JCPAENTL RC 0", True,
              "JCPARCDT ENDED - OK MAXCC=0004" in r1.stdout and "JCPAENTL ENDED - OK MAXCC=0000" in r2.stdout)
        sp = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*.txt")
                     if "R260325JCPAENTL2" in str(p) or "R260325JCPARCDT2" in str(p))
        check("rerun: snapshot kept, entitlements kept", True,
              "ALREADY SNAPPED 0000001" in sp and "NEW ENTITLEMENTS 0000000" in sp)
        t = events(work)["CA26TFAC0101"]
        check("rerun: totals unchanged", "ENTITLED 4 684 126",
              f"{t['EV-STATUS'].strip()} {t['EV-HOLDER-CNT']} {N(t['EV-GROSS-TOTAL'])} {N(t['EV-WHT-TOTAL'])}")
        check("rerun: 4 entitlements", 4, len(entl(work)))
        gl = glbal(work)
        check("record-date accrual: 1100-00 Dr 684.00, 2280-00 Cr 684.00", "684 684",
              f"{N(gl.get('1100-00', 0))} {N(-gl.get('2280-00', 0))}")

        # ---- pay date 2026-04-01 (JCPAPAYD 06:46 -> CSH credit, GL CPADIVPY)
        r = run("days", "20260326", "20260331")
        check("DAILY 03-26 .. 03-31", 0, r.returncode)
        check("nothing paid before the pay date", "ENTITLED", events(work)["CA26TFAC0101"]["EV-STATUS"].strip())
        bd01 = busdt(work)
        r = run("days", "20260401", "20260401")
        check("DAILY 04-01 (pay date)", 0, r.returncode)
        check("JCPAPAYD ran OK", True, "$HASP395 JCPAPAYD ENDED - OK" in r.stdout)
        t = events(work)["CA26TFAC0101"]
        check("event PAID", "PAID", t["EV-STATUS"].strip())
        e = entl(work)
        check("all 4 entitlements PAID", ["PAID"] * 4, [v.split()[-1] for v in e.values()])
        mv = moves(work, "WCL.CSH.JCPAPAYD.MOVES")
        check("4 CDIV credits to free cash (net)", "AC00004417 228|AC00009010 61.2|AC00009011 100.8|AC00009012 168",
              "|".join(f"{a} {m}" for a, m in sorted(mv)))
        gl = glbal(work)
        check("pay date clears 1100-00 and 2280-00", "0 0", f"{N(gl.get('1100-00', 0))} {N(gl.get('2280-00', 0))}")
        check("2320-00 tax withheld payable Cr 126.00", "126", N(-gl.get("2320-00", 0)))
        later = busdt(work)
        busdt(work, bd01)
        r = run("job", "JCPAPAYD", "--bdate", "20260401")
        busdt(work, later)
        check("rerun JCPAPAYD on 04-01 ends OK", True, "ENDED - OK MAXCC=0000" in r.stdout)
        sp = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*.txt")
                     if "R260401JCPAPAYD2" in str(p))
        check("rerun pays nothing twice (event already PAID)", True, "PAYING 0000000 PAID 0000000" in sp)
        check("rerun: still 4 credits on the first generation", 4, len(moves(work, "WCL.CSH.JCPAPAYD.MOVES", "(-1)")))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
