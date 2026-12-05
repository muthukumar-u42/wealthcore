#!/usr/bin/env python3
"""CSH ACH batch scenario test (CSHB5200 / JCSHACH, CSH-BR-033 / 030 / 001).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Day 1 (2026-03-16, next business day 03-17), ach.yaml:
  A01 D AC00004417 5,000 same-day 10:30           -> ACCEPTED eff 03-16, cash +5,000
  A02 D AC00004417 2,000 same-day 14:15 (late)    -> SCHEDULED eff 03-17, pending credit +2,000 (not available)
  A03 W AC00006120   800 next-day                 -> ACCEPTED eff 03-17, cash 1,000 -> 200
  A04 W AC00006120 5,000                          -> RJ CSH-BR-030 (above available)
  A05 D AC00003388   300 routing 021000022        -> RJ CSH-BR-033 (ABA check digit)
  A06 D AC00009001   100 (RST-OFAC)               -> RJ CSH-BR-030
  A07 D AC00003388 1,200 same-day 09:00           -> ACCEPTED (returned on day 2)
  NACHA: 1 + (5, 2 x 6, 8) for 03-16 + (5, 2 x 6, 8) for 03-17 + 9; debits 8,200.00, credits 800.00,
  entry hash 17400040.
Day 2 (03-17): A02 matures (pending -> cash); R01 returns A07 (cash -1,200, hold until 03-27);
  A08 D AC00003388 50 -> RJ hold; R03 returns withdrawal A03 (cash +800); R99 on A01 -> RJ; return for
  an unknown entry -> RJ. Rerun of day 2 changes nothing.
Usage: python3 tests/apps/csh/test_cshach.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.inspect import flat_seq  # noqa: E402
from wcrt.vsam import Vsam  # noqa: E402

FAILS = []
BAL = {"AC00004417": 0, "AC00006120": 1000, "AC00003388": 0, "AC00009001": 0}


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def cluster(work, name, cpy):
    cat = Catalog(work)
    e = cat.get(name)
    cb = Copybook.load(ROOT / f"mainframe/copybooks/{cpy}.cpy")
    vs = Vsam(ROOT, work / "tmp")
    (work / "tmp").mkdir(exist_ok=True)
    return cat, e, cb, vs


def fixture(work):
    cat, e, cb, vs = cluster(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    recs = [bytearray(r) for r in vs.unload(cat.path("WCL.CSH.BALANCE.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])]
    for r in recs:
        a = cb.get(r, "CB-ACCOUNT-NO").strip()
        if a in BAL:
            for f in ("CB-SWEEP-BAL", "CB-PENDING-CREDIT", "CB-PENDING-DEBIT", "CB-MARGIN-DEBIT"):
                cb.put(r, f, 0)
            cb.put(r, "CB-CASH-BAL", BAL[a])
    vs.load([bytes(r) for r in recs], cat.path("WCL.CSH.BALANCE.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])


def balances(work):
    cat, e, cb, vs = cluster(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-CASH-BAL"))),
                                                 D(str(cb.get(r, "CB-PENDING-CREDIT"))))
            for r in vs.unload(cat.path("WCL.CSH.BALANCE.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])}


def feed(inbox, bdate, recs):
    d = inbox / bdate
    d.mkdir(parents=True, exist_ok=True)
    doc = {"file_id": "ACH", "copybook": "CSHCACHR", "bus_date": int(bdate),
           "record_type": {"field": "AH-REC-TYPE", "value": "AH"}, "hash_field": "AH-AMOUNT",
           "key_field": "AH-REQUEST-ID", "records": recs}
    (d / "ach.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))


def A(rid, acct, dirn, amt, same="N", t=100000, rtn="021000021"):
    return {"AH-REQUEST-ID": rid, "AH-ACCOUNT-NO": acct, "AH-DIRECTION": dirn, "AH-AMOUNT": amt,
            "AH-SAME-DAY": same, "AH-SUBMIT-TIME": t, "AH-ROUTING": rtn, "AH-BANK-ACCT": "CHK" + rid[-6:],
            "AH-NAME": "CLIENT " + acct}


def R(rid, orig, code):
    return {"AH-REC-TYPE": "AR", "AH-REQUEST-ID": rid, "AH-ORIG-REQ": orig, "AH-RETURN-CODE": code, "AH-AMOUNT": 0}


DAY1 = [A("AC2603160001", "AC00004417", "D", 5000, "Y", 103000),
        A("AC2603160002", "AC00004417", "D", 2000, "Y", 141500, "121000358"),
        A("AC2603160003", "AC00006120", "W", 800),
        A("AC2603160004", "AC00006120", "W", 5000),
        A("AC2603160005", "AC00003388", "D", 300, rtn="021000022"),
        A("AC2603160006", "AC00009001", "D", 100),
        A("AC2603160007", "AC00003388", "D", 1200, "Y", 90000, "011000015")]
DAY2 = [R("AR2603170001", "AC2603160007", "R01"),
        A("AC2603170008", "AC00003388", "D", 50),
        R("AR2603170002", "AC2603160003", "R03"),
        R("AR2603170003", "AC2603160001", "R99"),
        R("AR2603170004", "AC2603169999", "R01")]


def results(work, tag):
    sp = "".join(p.read_text(errors="replace") for d in (work / "spool").glob(f"*{tag}*") for p in d.glob("*.txt"))
    return sp, {f[2]: f[3:5] for f in (ln.split() for ln in sp.splitlines()) if f[:2] == ["CSHB5200", "RESULT"]}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshach-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        fixture(work)
        feed(inbox, "20260316", DAY1)
        feed(inbox, "20260317", DAY2)
        r = run("job", "JCSHACH", "--bdate", "20260316")
        check("day 1 MAXCC 4", True, "MAXCC=0004" in r.stdout)
        sp, res = results(work, "260316JCSHACH")
        exp = {"AC2603160001": ["ACCEPTED", "AC00004417"], "AC2603160002": ["SCHEDULED", "AC00004417"],
               "AC2603160003": ["ACCEPTED", "AC00006120"], "AC2603160004": ["REJECTED", "CSH-BR-030"],
               "AC2603160005": ["REJECTED", "CSH-BR-033"], "AC2603160006": ["REJECTED", "CSH-BR-030"],
               "AC2603160007": ["ACCEPTED", "AC00003388"]}
        for k, v in exp.items():
            check(f"{k} {v[0]}", v, res.get(k))
        check("late same-day deposit effective next business day", True,
              any("AC2603160002" in ln and "EFF 20260317" in ln for ln in sp.splitlines()))
        b = balances(work)
        check("AC00004417 cash 5,000 + pending credit 2,000", (D("5000.00"), D("2000.00")), b["AC00004417"])
        check("AC00006120 cash 200 after the withdrawal", (D("200.00"), D("0.00")), b["AC00006120"])
        check("AC00003388 cash 1,200", (D("1200.00"), D("0.00")), b["AC00003388"])
        cat = Catalog(work)
        raw = cat.path(cat.resolve("WCL.CSH.JCSHACH.NACHA(0)")[0]).read_bytes()
        lines = [raw[i:i + 94].decode() for i in range(0, len(raw), 94)]
        check("NACHA record types 1 5 6 6 8 5 6 6 8 9", "1566856689", "".join(ln[0] for ln in lines))
        check("every NACHA record is 94 bytes", 0, len(raw) % 94)
        fc = lines[-1]
        check("file control: 2 batches, 4 entries", "000002|00000004", f"{fc[1:7]}|{fc[13:21]}")
        check("file control: entry hash 17400040", "0017400040", fc[21:31])
        check("file control: debit 8,200.00 / credit 800.00", "000000820000|000000080000", f"{fc[31:43]}|{fc[43:55]}")
        b1 = [ln for ln in lines if ln[0] == "5"]
        check("batch effective dates 260316 / 260317", "260316|260317", f"{b1[0][69:75]}|{b1[1][69:75]}")
        e6 = [ln for ln in lines if ln[0] == "6"]
        check("withdrawal is txn 22, deposit 27", True, any(ln[1:3] == "22" for ln in e6)
              and sum(1 for ln in e6 if ln[1:3] == "27") == 3)
        check("A01 entry amount 0000500000 cents", True, any(ln[29:39] == "0000500000" for ln in e6))
        check("date roll to 2026-03-17", 0, run("job", "JREFCALR", "--bdate", "20260316").returncode)
        r2 = run("job", "JCSHACH", "--bdate", "20260317")
        check("day 2 MAXCC 4", True, "MAXCC=0004" in r2.stdout)
        sp2, res2 = results(work, "260317JCSHACH")
        check("A02 matured on its effective date", ["MATURED", "AC00004417"], res2.get("AC2603160002"))
        check("R01 return of A07", ["RETURNR01", "AC00003388"], res2.get("AR2603170001"))
        check("A08 deposit held after the return", ["REJECTED", "CSH-BR-033"], res2.get("AC2603170008"))
        check("hold until 2026-03-27 (10 days)", True, "UNTIL 20260327" in sp2)
        check("R03 return of withdrawal A03", ["RETURNR03", "AC00006120"], res2.get("AR2603170002"))
        check("R99 unsupported reason", ["REJECTED", "CSH-BR-033"], res2.get("AR2603170003"))
        check("return for an unknown entry", ["REJECTED", "CSH-BR-033"], res2.get("AR2603170004"))
        b2 = balances(work)
        check("AC00004417 cash 7,000, pending 0", (D("7000.00"), D("0.00")), b2["AC00004417"])
        check("AC00003388 deposit reversed to 0", (D("0.00"), D("0.00")), b2["AC00003388"])
        check("AC00006120 withdrawal re-credited to 1,000", (D("1000.00"), D("0.00")), b2["AC00006120"])
        mv = flat_seq(ROOT, work, "WCL.CSH.JCSHACH.MOVES(0)", "CSHCMOVE", skip_hdr_trl=True)
        got = sorted((x["MV-ACCOUNT-NO"].strip(), x["MV-TYPE"], D(str(x["MV-AMOUNT"]))) for x in mv)
        check("day 2 moves ACHD 2,000 / ACHR -1,200 / ACHR +800",
              sorted([("AC00004417", "ACHD", D("2000.00")), ("AC00003388", "ACHR", D("-1200.00")),
                      ("AC00006120", "ACHR", D("800.00"))]), got)
        r3 = run("job", "JCSHACH", "--bdate", "20260317")
        sp3, res3 = results(work, "260317JCSHACH")
        check("rerun: returns replayed, balances unchanged", True,
              "REPLAY" in sp3 and balances(work) == b2)
        check("rerun writes no movements", 0,
              len(flat_seq(ROOT, work, "WCL.CSH.JCSHACH.MOVES(0)", "CSHCMOVE", skip_hdr_trl=True)))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH ACH SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
