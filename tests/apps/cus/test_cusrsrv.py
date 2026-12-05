#!/usr/bin/env python3
"""CUS customer reserve scenario test (CUSB4100 / JCUSRSRV; CUS-EX-3, CUS-BR-020/021/022).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Init on Friday 2026-03-20; the CSH balance KSDS is replaced by:
  AC00004417 cash 100,000,000 (free credit)        AC00006120 short proceeds 30,000,000 (stored -30,000,000)
  AC00003388 in-transit 20,000,000 + sweep 500,000,000 (sweep excluded, CUS-BR-022)
  AC00009002 margin debit 90,000,000, cash -5,000 (unsecured debit: not a formula debit)
  AC00009011 house account (HO) cash 7,000,000 -> excluded
  AC99999999 not on CLIACCT, margin debit 2,000,000 -> debit ignored, RJ CUS-BR-020 (RC 4)
-> credits 150,000,000; debits 90,000,000 x 0.97 = 87,300,000; requirement 62,700,000; on deposit 60,000,000
   (REF SRBA_ON_DEPOSIT) -> deposit 2,700,000 by Tuesday 2026-03-24 (CUS-EX-3).
Friday 2026-03-27: margin debit 100,000,000 -> requirement 53,000,000; on deposit 62,700,000 -> withdrawal
9,700,000 allowed. A rerun recomputes the same calc date (still 2 records).
Usage: python3 tests/apps/cus/test_cusrsrv.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
from test_advpayc import ksds  # noqa: E402

FAILS = []
BAL = {"AC00004417": {"CB-CASH-BAL": 100000000}, "AC00006120": {"CB-SHORT-BAL": -30000000},
       "AC00003388": {"CB-PENDING-CREDIT": 20000000, "CB-SWEEP-BAL": 500000000},
       "AC00009002": {"CB-MARGIN-DEBIT": 90000000, "CB-CASH-BAL": -5000},
       "AC00009011": {"CB-CASH-BAL": 7000000}, "AC99999999": {"CB-MARGIN-DEBIT": 2000000}}
ZERO = ["CB-CASH-BAL", "CB-SWEEP-BAL", "CB-MARGIN-DEBIT", "CB-SHORT-BAL", "CB-PENDING-CREDIT", "CB-PENDING-DEBIT"]


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def plant(work, bal):
    cb, recs, save = ksds(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    rows = []
    for x in recs:  # the load upserts by key: zero every seeded balance first
        if cb.get(x, "CB-ACCOUNT-NO").strip() not in bal:
            for f in ZERO:
                cb.put(x, f, D(0))
            rows.append(x)
    for acct, vals in bal.items():
        v = {f: D(0) for f in ZERO}
        v.update({k: D(x) for k, x in vals.items()})
        v["CB-ACCOUNT-NO"] = acct
        v["CB-LAST-MOVE-DATE"] = 0
        rows.append(cb.new(v))
    save(rows)


def reserves(work):
    cb, recs, _ = ksds(work, "WCL.CUS.RESERVE.KSDS", "CUSCRSRV")
    return {str(cb.get(x, "RS-CALC-DATE")): cb.decode(bytes(x)) for x in recs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cusrsrv-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init Friday 2026-03-20", 0, run("init", "--bdate", "20260320").returncode)
        cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
        for x in recs:
            if cb.get(x, "AC-ACCOUNT-NO").strip() == "AC00009011":
                cb.put(x, "AC-ACCT-TYPE", "HO")
        save(recs)
        plant(work, BAL)
        r = run("job", "JCUSRSRV", "--bdate", "20260320")
        check("MAXCC 4 (unknown account)", True, "MAXCC=0004" in r.stdout)
        rs = reserves(work)["20260320"]
        g = lambda f: D(str(rs[f]))  # noqa: E731
        check("credits 100M free + 30M short + 20M in transit = 150M",
              "100000000.00|30000000.00|20000000.00|150000000.00",
              f"{g('RS-FREE-CREDITS')}|{g('RS-SHORT-CREDITS')}|{g('RS-INTRANSIT-CREDITS')}|{g('RS-TOTAL-CREDITS')}")
        check("debits 90M x 0.97 = 87.3M (unknown + unsecured excluded)", "90000000.00|87300000.00",
              f"{g('RS-MARGIN-DEBITS')}|{g('RS-NET-DEBITS')}")
        check("CUS-EX-3 requirement 62.7M, on deposit 60M, deposit 2.7M",
              "62700000.00|60000000.00|2700000.00|0.00",
              f"{g('RS-REQUIREMENT')}|{g('RS-ON-DEPOSIT')}|{g('RS-DEPOSIT-REQ')}|{g('RS-WITHDRAW-OK')}")
        check("deposit due Tuesday 2026-03-24 (BD+2)", 20260324, rs["RS-DEADLINE"])
        check("CUS-BR-022 sweep 500M excluded; house 7M excluded", "500000000.00|7000000.00",
              f"{g('RS-SWEEP-EXCLUDED')}|{g('RS-HOUSE-EXCLUDED')}")
        for _ in range(5):
            run("job", "JREFCALR", "--bdate", run("bdate").stdout.strip())
        check("rolled to Friday 2026-03-27", "20260327", run("bdate").stdout.strip())
        b2 = dict(BAL)
        b2["AC00009002"] = {"CB-MARGIN-DEBIT": 100000000, "CB-CASH-BAL": -5000}
        plant(work, b2)
        run("job", "JCUSRSRV", "--bdate", "20260327")
        rs = reserves(work)["20260327"]
        check("week 2: requirement 53M, on deposit 62.7M, withdrawal 9.7M",
              "53000000.00|62700000.00|0.00|9700000.00",
              f"{g('RS-REQUIREMENT')}|{g('RS-ON-DEPOSIT')}|{g('RS-DEPOSIT-REQ')}|{g('RS-WITHDRAW-OK')}")
        run("job", "JCUSRSRV", "--bdate", "20260327")
        allr = reserves(work)
        check("rerun recomputes the same date (2 records, same result)", "2|9700000.00",
              f"{len(allr)}|{D(str(allr['20260327']['RS-WITHDRAW-OK']))}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CUS RESERVE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
