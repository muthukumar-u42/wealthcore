#!/usr/bin/env python3
"""RSK EOD margin + daily reports and report backups (JRSKMRGN / RSKB1100 + RSKU1110,
JRSKRTRN / RSKR8100, JRSKRDEC / RSKR8200, JRSKZRTN / JRSKZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Synthetic margin (MG) accounts added after init on 2026-03-16; MRGA..MRGD are marginable
common stocks at 50.00, MRGE..MRGH at 34.00 (clones of QRVX):
  AC00030001  500 x MRGA..MRGD = 100,000.00, debit 50,000 (RSK-EX-1): equity 50,000.00,
              Reg T 50,000.00, FINRA 25,000.00, house 30,000.00, excess 20,000.00, OK.
  AC00030002  the same 2,000 shares after the fall to 34.00 (RSK-EX-3 / GS-40): MV 68,000.00,
              equity 18,000.00, house 20,400.00 -> house call 2,400.00, or sell 8,000.00
              (2,400 / 0.30); equity 26.47% >= 25% -> CALL, not liquidation.
  AC00030003  1,000 x MRGE..MRGH = 34,000.00, debit 27,000: equity 7,000.00 = 20.59% < 25%
              -> LIQD, deficiency 3,200.00, sell 10,666.67.
  AC00030004  ZLVG3X 1,000 (3x leveraged ETF, RSK SECREQ factor 3 -> 75%) 25,000.00;
              HLTD 1,000 @ 3.10 (halted, under 5.00 -> non-marginable 100%) 3,100.00;
              NWND31 20,000 face (IG bond 10%) 20,275.00; MRGA 600 = 30,000.00 = 38.28% of the
              long MV -> house 40% (CONC30); short MRGB 300 = 15,000.00 -> max(5.00 x 300,
              30%) = 4,500.00; credit 25,000. Long MV 78,375.00, equity 88,375.00, Reg T
              46,377.50, FINRA 35,877.50, house 40,377.50, excess 47,997.50.
  AC00030005  TOLX 200 @ 50 (SECREQ VOLAT80 house 50% binds over CONC30) + MRGC 400 (66.67%
              -> CONC50): house 5,000.00 + 10,000.00, equity 30,000.00, excess 15,000.00.
  Golden AC00009020: debit 50,000 with no positions -> UNSC (RSK-BR-004 RC 4).
  Cash accounts get no margin row. A rerun of JRSKMRGN changes nothing.
Usage: python3 tests/apps/rsk/test_rskmrgn.py   (exit 0 = all pass)
"""
from __future__ import annotations
import shutil, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402

TRN, DEC = "WCL.RSK.JRSKRTRN.TRNRPT", "WCL.RSK.JRSKRDEC.DECRPT"
JOBS = ("JRSKMRGN", "JRSKRTRN", "JRSKRDEC", "JRSKZRTN", "JRSKZRDC", "JRSKZSRQ", "JRSKZPRQ", "JRSKZMGN")
SECS = {**{s: 50 for s in ("MRGA", "MRGB", "MRGC", "MRGD")}, **{s: 34 for s in ("MRGE", "MRGF", "MRGG", "MRGH")}}
# account: (cash, [(security, long qty, short qty)])
ACCTS = {
    "AC00030001": (-50000, [(s, 500, 0) for s in ("MRGA", "MRGB", "MRGC", "MRGD")]),
    "AC00030002": (-50000, [(s, 500, 0) for s in ("MRGE", "MRGF", "MRGG", "MRGH")]),
    "AC00030003": (-27000, [(s, 250, 0) for s in ("MRGE", "MRGF", "MRGG", "MRGH")]),
    "AC00030004": (25000, [("ZLVG3X", 1000, 0), ("HLTD", 1000, 0), ("NWND31", 20000, 0),
                           ("MRGA", 600, 0), ("MRGB", 0, 300)]),
    "AC00030005": (0, [("TOLX", 200, 0), ("MRGC", 400, 0)]),
}


def fixture(work):
    cb, recs, save = ksds(work, "WCL.REF.SECMAST.KSDS", "REFCSECM")
    base = next(r for r in recs if cb.get(r, "SM-SECURITY-ID").strip() == "QRVX")
    for i, (s, p) in enumerate(SECS.items()):
        r = bytearray(base)
        for k, v in {"SM-SECURITY-ID": s, "SM-SYMBOL": s, "SM-CUSIP": f"99Z9M{i}A10",
                     "SM-ISSUER-ID": f"MRG00{i}", "SM-DESCRIPTION": f"MARGIN TEST CO {s} (SYNTHETIC)",
                     "SM-LAST-PRICE": p, "SM-PREV-PRICE": p, "SM-MARGINABLE": "Y"}.items():
            cb.put(r, k, v)
        recs.append(r)
    save(recs)
    cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    base = next(r for r in recs if cb.get(r, "AC-ACCOUNT-NO").strip() == "AC00004417")
    for a in ACCTS:
        r = bytearray(base)
        cb.put(r, "AC-ACCOUNT-NO", a)
        cb.put(r, "AC-ACCT-TYPE", "MG")
        recs.append(r)
    save(recs)
    cb, recs, save = ksds(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    base = next(r for r in recs if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00004417")
    for a, (cash, _) in ACCTS.items():
        r = bytearray(base)
        for k, v in {"CB-ACCOUNT-NO": a, "CB-CASH-BAL": cash, "CB-SWEEP-BAL": 0, "CB-PENDING-CREDIT": 0,
                     "CB-PENDING-DEBIT": 0, "CB-MARGIN-DEBIT": 0}.items():
            cb.put(r, k, v)
        recs.append(r)
    save(recs)
    cb, recs, save = ksds(work, "WCL.POS.POSMAST.KSDS", "POSCPOSM")
    base = recs[0]
    for a, (_, pos) in ACCTS.items():
        for s, q, sh in pos:
            r = bytearray(base)
            for k, v in {"PM-ACCOUNT-NO": a, "PM-SECURITY-ID": s, "PM-TD-QTY": q, "PM-SD-QTY": q,
                         "PM-PENDING-BUY": 0, "PM-PENDING-SELL": 0, "PM-SHORT-QTY": sh,
                         "PM-TOTAL-BASIS": 0, "PM-OPEN-LOT-CNT": 1, "PM-LAST-ACTIVITY": 20260313,
                         "PM-LAST-TRADE-ID": "SEED"}.items():
                cb.put(r, k, v)
            recs.append(r)
    save(recs)


def mgn(work, acct, d=20260316):
    cb, recs, _ = ksds(work, "WCL.RSK.ACCTMGN.KSDS", "RSKCAMGN")
    r = next((x for x in recs if cb.get(x, "MG-ACCOUNT-NO") == acct and cb.get(x, "MG-DATE") == d), None)
    if r is None:
        return None
    return tuple(str(cb.get(r, f)) for f in ("MG-MV-LONG", "MG-MV-SHORT", "MG-EQUITY", "MG-REGT-REQ",
                                               "MG-MAINT-REQ", "MG-HOUSE-REQ", "MG-EXCESS", "MG-EQUITY-PCT",
                                               "MG-DEFICIENCY", "MG-SELL-AMT", "MG-STATUS"))


def preq(work, acct, sec, side="L", d=20260316):
    cb, recs, _ = ksds(work, "WCL.RSK.POSREQ.KSDS", "RSKCPREQ")
    r = next((x for x in recs if cb.get(x, "PQ-ACCOUNT-NO") == acct and cb.get(x, "PQ-SECURITY-ID").strip() == sec
              and cb.get(x, "PQ-SIDE") == side and cb.get(x, "PQ-DATE") == d), None)
    if r is None:
        return None
    return tuple(str(cb.get(r, f)) for f in ("PQ-MV", "PQ-CONC-PCT", "PQ-INIT-PCT", "PQ-MAINT-PCT",
                                               "PQ-APPLIED-PCT", "PQ-REGT-REQ", "PQ-MAINT-REQ",
                                               "PQ-HOUSE-REQ")) + (cb.get(r, "PQ-REASON").strip(),)


def state(work):
    out = []
    for cl, cpy, f in (("WCL.RSK.ACCTMGN.KSDS", "RSKCAMGN", "MG-RUN-ID"), ("WCL.RSK.POSREQ.KSDS", "RSKCPREQ", "PQ-RUN-ID")):
        cb, recs, _ = ksds(work, cl, cpy)
        for r in recs:
            r = bytearray(r)
            cb.put(r, f, "")
            out.append(bytes(r))
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-rskmrgn-"))
    try:
        work = tmp / "a"
        run = runner(work, ROOT / "tests/golden/inbound")
        check("init", 0, run("init").returncode)
        fixture(work)
        r = run("days", "20260316", "20260316")
        check("DAILY 03-16", 0, r.returncode)
        for j in JOBS:
            check(f"{j} ran", True, f"$HASP395 {j} ENDED - OK" in r.stdout)
        check("JRSKMRGN RC 4 (call / liquidation are warnings)", True, "$HASP395 JRSKMRGN ENDED - OK MAXCC=0004" in r.stdout)

        check("RSK-EX-1 AC00030001", ("100000.00", "0.00", "50000.00", "50000.00", "25000.00", "30000.00",
                                      "20000.00", "50.00", "0.00", "0.00", "OK  "), mgn(work, "AC00030001"))
        check("RSK-EX-3 AC00030002 call 2,400 / sell 8,000",
              ("68000.00", "0.00", "18000.00", "34000.00", "17000.00", "20400.00", "-2400.00", "26.47",
               "2400.00", "8000.00", "CALL"), mgn(work, "AC00030002"))
        check("AC00030003 liquidation", ("34000.00", "0.00", "7000.00", "17000.00", "8500.00", "10200.00",
                                         "-3200.00", "20.59", "3200.00", "10666.67", "LIQD"),
              mgn(work, "AC00030003"))
        check("AC00030004 mixed book", ("78375.00", "15000.00", "88375.00", "46377.50", "35877.50", "40377.50",
                                        "47997.50", "112.76", "0.00", "0.00", "OK  "), mgn(work, "AC00030004"))
        check("AC00030005 override + CONC50", ("30000.00", "0.00", "30000.00", "15000.00", "7500.00", "15000.00",
                                               "15000.00", "100.00", "0.00", "0.00", "OK  "), mgn(work, "AC00030005"))
        check("golden AC00009020 UNSC", ("0.00", "0.00", "-50000.00", "0.00", "0.00", "0.00", "-50000.00", "0.00",
                                         "50000.00", "0.00", "UNSC"), mgn(work, "AC00009020"))
        check("cash account has no margin row", None, mgn(work, "AC00004417"))
        check("ZLVG3X leveraged 75%", ("25000.00", "31.90", "75.00", "75.00", "75.00", "18750.00", "18750.00",
                                       "18750.00", "LEVETF"), preq(work, "AC00030004", "ZLVG3X"))
        check("HLTD non-marginable 100%", ("3100.00", "3.96", "100.00", "100.00", "100.00", "3100.00", "3100.00",
                                           "3100.00", "NONMRG"), preq(work, "AC00030004", "HLTD"))
        check("NWND31 IG bond 10%", ("20275.00", "25.87", "10.00", "10.00", "10.00", "2027.50", "2027.50",
                                     "2027.50", "IGBOND"), preq(work, "AC00030004", "NWND31"))
        check("MRGA concentration 40%", ("30000.00", "38.28", "50.00", "25.00", "40.00", "15000.00", "7500.00",
                                         "12000.00", "CONC30"), preq(work, "AC00030004", "MRGA"))
        check("MRGB short max(5.00/sh, 30%)", ("15000.00", "0.00", "50.00", "30.00", "30.00", "7500.00", "4500.00",
                                               "4500.00", "SHORT"), preq(work, "AC00030004", "MRGB", "S"))
        check("TOLX override binds", ("10000.00", "33.33", "50.00", "25.00", "50.00", "5000.00", "2500.00",
                                      "5000.00", "VOLAT80"), preq(work, "AC00030005", "TOLX"))
        check("MRGC CONC50", ("20000.00", "66.67", "50.00", "25.00", "50.00", "10000.00", "5000.00",
                              "10000.00", "CONC50"), preq(work, "AC00030005", "MRGC"))

        _, t = report(work, TRN)
        check("TRN AC00030002 line", True, has(
            t, "AC00030002 68,000.00 0.00 -50,000.00 18,000.00 17,000.00 20,400.00 -2,400.00 26.47 CALL"))
        check("TRN AC00030004 MRGA position", True, has(
            t, "AC00030004 MRGA EQ L 600.0000 50.0000 30,000.00 38.28 50.00 25.00 40.00 12,000.00 CONC30"))
        check("TRN totals", True, has(t, "MARGIN ACCOUNTS 6 MV LONG 310,375.00")
              and has(t, "ACCOUNTS IN DEFICIENCY 3 DEFICIENCY 55,600.00"))
        _, d = report(work, DEC)
        check("DEC call decision", True, has(
            d, "AC00030002 CALL 18,000.00 20,400.00 -2,400.00 2,400.00 8,000.00 26.47 HOUSE CALL - DEPOSIT OR SELL"))
        check("DEC liquidation decision", True, has(
            d, "AC00030003 LIQD 7,000.00 10,200.00 -3,200.00 3,200.00 10,666.67 20.59 EQUITY < 25% OF MV"))
        check("DEC unsecured debit", True, has(d, "AC00009020 UNSC -50,000.00", "UNSECURED DEBIT - COLLECT CASH"))
        check("DEC house decisions", True, has(d, "AC00030004 HLTD L 3,100.00", "NONMRG NOT MARGINABLE")
              and has(d, "AC00030005 TOLX L", "VOLAT80 RISK MANAGER OVERRIDE")
              and has(d, "AC00030004 ZLVG3X L", "LEVETF LEVERAGED ETF"))
        check("DEC rejects listed", True,
              has(d, "04 RSK-BR-021 JRSKMRGN RSKB1100 AC00030003", "EQUITY BELOW 25% OF MV - LIQUIDATION ALLOWED")
              and has(d, "04 RSK-BR-021 JRSKMRGN RSKB1100 AC00030002", "MAINTENANCE DEFICIENCY - HOUSE CALL"))
        check("DEC summary", True, has(d, "ACCOUNTS NOT IN GOOD STANDING 3") and has(d, "HOUSE CALL 1")
              and has(d, "LIQUIDATION ALLOWED 1") and has(d, "UNSECURED DEBIT 1")
              and has(d, "TOTAL DEFICIENCY 55,600.00"))
        check("DEC no base-rate positions listed", False, has(d, "AC00030001 MRGA L"))

        # restart: value and margin the next business date, then run the margin step again
        for j in ("JPRTVALU", "JRSKMRGN"):
            check(f"03-17 {j}", True, f"$HASP395 {j} ENDED - OK" in run("job", j, "--bdate", "20260317").stdout)
        s0 = state(work)
        check("rerun JRSKMRGN", True, "$HASP395 JRSKMRGN ENDED - OK" in run("job", "JRSKMRGN", "--bdate", "20260317").stdout)
        check("rerun changes nothing", True, state(work) == s0)
        check("03-17 AC00030002 still in call", "CALL", (mgn(work, "AC00030002", 20260317) or ("",) * 11)[10])

        for gdg, arch in ((TRN, "WCL.RSK.JRSKZRTN.TRNRPT"), (DEC, "WCL.RSK.JRSKZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(x, "BC-BUS-DATE")) == "20260316"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
        if "-v" in sys.argv:
            print("\n".join(t + d))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
