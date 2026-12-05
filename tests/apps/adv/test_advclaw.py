#!/usr/bin/env python3
"""ADV cross-period clawback rate test (ADVB3000 / JADVACCR; ADV-EX-7, ADV-BR-040).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Init on 2026-04-06 (comp period 2026-04). ADV10001's T12 has dropped to 200,000 (grid 30%). Planted legs:
  T0000005 March leg, paid at 40% (status P)
  T0000006 April CLAW leg for the March trade: orig period 202603, orig rate 0.40 (as ADVB1100 now carries it)
           -> accrued at the ORIGINAL 40%: -169.73 x 0.40 = -67.89 (ADV-EX-7), not -50.92 at today's 30%
  T0000007 April CLAW leg cancelling an April trade (same period) -> today's grid 30%: -100.00 x 0.30 = -30.00
Usage: python3 tests/apps/adv/test_advclaw.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_advpayc import ksds  # noqa: E402

FAILS = []


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advclaw-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init 2026-04-06", 0, run("init", "--bdate", "20260406").returncode)
        cb, recs, save = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
        for x in recs:
            if cb.get(x, "AM-ADVISOR-ID").strip() == "ADV10001":
                cb.put(x, "AM-T12-PROD", D(200000))
        save(recs)
        cb, recs, save = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
        base = {"PD-ADVISOR-ID": "ADV10001", "PD-LEG-NO": 1, "PD-ROLE": "P", "PD-SPLIT-PCT": D(100),
                "PD-DISCOUNT-AMT": D(0), "PD-PAYOUT": D(0), "PD-RATE-APPLIED": D(0), "PD-ORIG-RATE": D(0),
                "PD-ORIG-PERIOD": 0}
        legs = [dict(base, **{"PD-PERIOD": 202603, "PD-TRADE-ID": "T0000005", "PD-BUS-DATE": 20260318,
                              "PD-SOURCE": "COMM", "PD-CREDIT": D("169.73"), "PD-TRADE-COMMISSION": D("169.73"),
                              "PD-RATE-APPLIED": D("0.40"), "PD-PAYOUT": D("67.89"), "PD-STATUS": "P"}),
                dict(base, **{"PD-PERIOD": 202604, "PD-TRADE-ID": "T0000006", "PD-BUS-DATE": 20260402,
                              "PD-SOURCE": "CLAW", "PD-CREDIT": D("-169.73"), "PD-TRADE-COMMISSION": D("-169.73"),
                              "PD-ORIG-TRADE-ID": "T0000005", "PD-ORIG-PERIOD": 202603,
                              "PD-ORIG-RATE": D("0.40"), "PD-STATUS": "L"}),
                dict(base, **{"PD-PERIOD": 202604, "PD-TRADE-ID": "T0000007", "PD-BUS-DATE": 20260402,
                              "PD-SOURCE": "CLAW", "PD-CREDIT": D("-100.00"), "PD-TRADE-COMMISSION": D("-100.00"),
                              "PD-ORIG-TRADE-ID": "T0000008", "PD-ORIG-PERIOD": 202604, "PD-STATUS": "L"})]
        recs += [cb.new(v) for v in legs]
        save(recs)
        r = run("job", "JADVACCR", "--bdate", "20260406")
        check("JADVACCR MAXCC 0", True, "MAXCC=0000" in r.stdout)
        cb, recs, _ = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
        pd = {cb.get(x, "PD-TRADE-ID").strip(): cb.decode(bytes(x)) for x in recs
              if cb.get(x, "PD-ADVISOR-ID").strip() == "ADV10001"}
        check("ADV-EX-7 cross-period clawback at original 40%: -67.89", "-67.89|0.4000|A",
              f"{D(str(pd['T0000006']['PD-PAYOUT']))}|{D(str(pd['T0000006']['PD-RATE-APPLIED'])):.4f}|"
              f"{pd['T0000006']['PD-STATUS']}")
        check("same-period clawback at today's grid 30%: -30.00", "-30.00|0.3000",
              f"{D(str(pd['T0000007']['PD-PAYOUT']))}|{D(str(pd['T0000007']['PD-RATE-APPLIED'])):.4f}")
        check("paid March leg untouched", "67.89|P",
              f"{D(str(pd['T0000005']['PD-PAYOUT']))}|{pd['T0000005']['PD-STATUS']}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV CLAWBACK SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
