#!/usr/bin/env python3
"""ADV monthly payout scenario test (ADVR7200 + ADVU3200 / JADVPAYC; GS-51, ADV-EX-3, ADV-EX-6).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Init on 2026-04-02 (BD 2 of April: the job ends RC 0 without paying), roll to 2026-04-06 (BD+3: Good Friday
04-03 is an NYSE holiday) and pay comp month 2026-03 from accrued legs (status A) planted in WCL.ADV.PROD.KSDS:
  ADV10001 T12 720,000: legs 41,250 + 20,000 at 40% = 24,500.00; deferral 10% x 4,500 = 450.00 (ADV-EX-3)
  ADV10002 T12 492,000: 8,000 + 12,000 at 35% = 7,000 + tier crossing 12,000 x 5% = 600 -> 7,600.00 (GS-51)
  ADV10003: 169.73 at 40% = 67.89 and same-period clawback -67.89 -> net 0.00 (ADV-EX-6 / GS-26)
  ADV10004 new hire (guarantee to 2026-12-31) T12 100,000: 10,000 at 30% + top-up to 40% -> 4,000.00
  ADV10005: only a cross-period clawback -200.00 -> net 0.00, advisor receivable 200.00 (ADV-BR-041)
  ADV10006: a leg still status L (not accrued) -> held, RJ ADV-BR-060, RC 8
Pay date 2026-04-15; legs -> P; an April leg stays A; rerun pays nobody again.
Usage: python3 tests/apps/adv/test_advpayc.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.vsam import Vsam  # noqa: E402

FAILS = []
ADVS = {"ADV10001": (720000, 0), "ADV10002": (492000, 0), "ADV10003": (600000, 0),
        "ADV10004": (100000, 20261231), "ADV10005": (600000, 0), "ADV10006": (600000, 0)}
# advisor, period, trade, leg, source, credit, rate, payout, status, orig period
LEGS = [("ADV10001", 202603, "T0000001", 1, "COMM", "41250.00", "0.40", "16500.00", "A", 0),
        ("ADV10001", 202603, "T0000002", 1, "COMM", "20000.00", "0.40", "8000.00", "A", 0),
        ("ADV10001", 202604, "T0000010", 1, "COMM", "1000.00", "0.40", "400.00", "A", 0),
        ("ADV10002", 202603, "T0000003", 1, "COMM", "8000.00", "0.35", "2800.00", "A", 0),
        ("ADV10002", 202603, "T0000004", 1, "COMM", "12000.00", "0.35", "4200.00", "A", 0),
        ("ADV10003", 202603, "T0000005", 1, "COMM", "169.73", "0.40", "67.89", "A", 0),
        ("ADV10003", 202603, "T0000006", 1, "CLAW", "-169.73", "0.40", "-67.89", "A", 202603),
        ("ADV10004", 202603, "T0000007", 1, "COMM", "10000.00", "0.30", "3000.00", "A", 0),
        ("ADV10005", 202603, "T0000008", 1, "CLAW", "-500.00", "0.40", "-200.00", "A", 202602),
        ("ADV10006", 202603, "T0000009", 1, "COMM", "900.00", "0", "0", "L", 0)]


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def ksds(work, cluster, cpy):
    cat = Catalog(work)
    e = cat.get(cluster)
    (work / "tmp").mkdir(exist_ok=True)
    vs = Vsam(ROOT, work / "tmp")
    cb = Copybook.load(ROOT / f"mainframe/copybooks/{cpy}.cpy")
    p = cat.path(cluster)
    recs = [bytearray(r) for r in vs.unload(p, e["lrecl"], e["keyoff"], e["keylen"])]
    def save(rs):
        rs = sorted(rs, key=lambda r: bytes(r[e["keyoff"]:e["keyoff"] + e["keylen"]]))
        vs.load([bytes(r) for r in rs], p, e["lrecl"], e["keyoff"], e["keylen"])
    return cb, recs, save


def fixture(work):
    cb, recs, save = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
    tmpl = next(r for r in recs if cb.get(r, "AM-ADVISOR-ID").strip() == "ADV10002")
    by = {cb.get(r, "AM-ADVISOR-ID").strip(): r for r in recs}
    for a, (t12, guar) in ADVS.items():
        r = by.get(a) or bytearray(tmpl)
        cb.put(r, "AM-ADVISOR-ID", a)
        if a not in by:
            cb.put(r, "AM-NAME", f"ADVISOR {a} (SYNTHETIC)")
            recs.append(r)
        cb.put(r, "AM-T12-PROD", D(t12))
        cb.put(r, "AM-GUARANTEE-END", guar)
    save(recs)
    cb, recs, save = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
    for a, per, t, leg, src, cr, rate, pay, st, op in LEGS:
        recs.append(cb.new({"PD-ADVISOR-ID": a, "PD-PERIOD": per, "PD-TRADE-ID": t, "PD-LEG-NO": leg,
                            "PD-BUS-DATE": per * 100 + 20, "PD-SOURCE": src, "PD-ROLE": "P",
                            "PD-SPLIT-PCT": D("100"), "PD-CREDIT": D(cr), "PD-TRADE-COMMISSION": D(cr),
                            "PD-DISCOUNT-AMT": D(0), "PD-ORIG-PERIOD": op, "PD-ORIG-RATE": D(rate),
                            "PD-RATE-APPLIED": D(rate), "PD-PAYOUT": D(pay), "PD-STATUS": st}))
    save(recs)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advpayc-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        def spool(day):
            return "".join(p.read_text(errors="replace") for d in (work / "spool").glob(f"*{day}JADVPAYC*")
                           for p in sorted(d.glob("*.txt")))
        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        fixture(work)
        r = run("job", "JADVPAYC", "--bdate", "20260402")
        check("BD 2 of April: MAXCC 0, nothing paid", True,
              "MAXCC=0000" in r.stdout and "NOTHING TO DO" in spool("260402"))
        run("job", "JREFCALR", "--bdate", "20260402")
        check("rolled over Good Friday to 2026-04-06", "20260406", run("bdate").stdout.strip())
        r = run("job", "JADVPAYC", "--bdate", "20260406")
        check("BD+3 payout run MAXCC 8 (one advisor held)", True, "MAXCC=0008" in r.stdout)
        cb, recs, _ = ksds(work, "WCL.ADV.PAYOUT.KSDS", "ADVCPAYO")
        po = {cb.get(x, "PO-ADVISOR-ID").strip(): cb.decode(bytes(x)) for x in recs}
        g = lambda a, f: D(str(po[a][f]))  # noqa: E731
        check("5 advisors paid for 202603", "ADV10001 ADV10002 ADV10003 ADV10004 ADV10005", " ".join(sorted(po)))
        check("ADV-EX-3 ADV10001 gross 24,500.00 deferred 450.00 net",
              "24500.00|450.00|24050.00",
              f"{g('ADV10001', 'PO-GROSS')}|{g('ADV10001', 'PO-DEFERRED')}|{g('ADV10001', 'PO-NET')}")
        check("GS-51 ADV10002 tier crossing 600.00 -> 7,600.00", "600.00|7600.00|0.4000",
              f"{g('ADV10002', 'PO-TIER-ADJ')}|{g('ADV10002', 'PO-GROSS')}|{g('ADV10002', 'PO-RATE-END')}")
        check("ADV-EX-6 ADV10003 67.89 - 67.89 -> net 0.00", "67.89|-67.89|0.00",
              f"{g('ADV10003', 'PO-LEG-PAYOUT')}|{g('ADV10003', 'PO-CLAW-PAYOUT')}|{g('ADV10003', 'PO-NET')}")
        check("ADV-BR-053 ADV10004 guarantee top-up 1,000.00 -> 4,000.00", "1000.00|4000.00",
              f"{g('ADV10004', 'PO-GUAR-ADJ')}|{g('ADV10004', 'PO-NET')}")
        check("ADV-BR-041 ADV10005 net 0.00 receivable 200.00", "0.00|200.00",
              f"{g('ADV10005', 'PO-NET')}|{g('ADV10005', 'PO-RECEIVABLE')}")
        check("pay date 15th 2026-04-15", "20260415", po["ADV10001"]["PO-PAY-DATE"])
        sp = spool("260406")
        check("ADV10006 held: RJ ADV-BR-060", True, "ADV-BR-060" in sp and "ADV10006" in sp)
        cat = Catalog(work)
        rpt = cat.path(cat.resolve("WCL.ADV.JADVPAYC.PAYRPT(0)")[0]).read_bytes().decode("latin-1")
        check("every statement foots (5 x FOOTING OK)", 5, rpt.count("FOOTING OK"))
        check("GS-51 statement shows the tier uplift line", True,
              any("TIER CROSSING UPLIFT" in rpt[i:i + 133] and "600.00" in rpt[i:i + 133]
                  for i in range(0, len(rpt), 133)))
        cb, recs, _ = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
        st = {(cb.get(x, "PD-ADVISOR-ID").strip(), cb.get(x, "PD-TRADE-ID").strip()): cb.get(x, "PD-STATUS")
              for x in recs}
        check("March legs of paid advisors -> P", "PPPPPPPP",
              "".join(st[(a, t)] for a, p_, t, *_ in LEGS if p_ == 202603 and a != "ADV10006"))
        check("April leg stays A; held leg stays L", "A|L",
              f"{st[('ADV10001', 'T0000010')]}|{st[('ADV10006', 'T0000009')]}")
        r = run("job", "JADVPAYC", "--bdate", "20260406", "--sym", "PARM=FORCE")
        sp2 = r.stdout + spool("260406")
        check("forced rerun pays nobody again", True, sp2.count("ALREADY CALCULATED") >= 5)
        cb, recs, _ = ksds(work, "WCL.ADV.PAYOUT.KSDS", "ADVCPAYO")
        check("still 5 payout records, total net 35,650.00", "5|35650.00",
              f"{len(recs)}|{sum(D(str(cb.get(x, 'PO-NET'))) for x in recs)}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV PAYOUT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
