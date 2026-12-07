#!/usr/bin/env python3
"""RSK house call lifecycle (JRSKCALL / RSKB2100, JRSKCAGE / RSKB2200) and its report sections.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Same margin accounts as test_rskmrgn.py (fixture reused), DAILY 2026-03-16 .. 03-19:
  03-16 JRSKCALL issues house calls (RSK-BR-021), due 2 NYSE business days later (03-18):
        AC00030002 2,400.00 (sell 8,000.00, GS-40), AC00030003 3,200.00 (sell 10,666.67,
        liquidation allowed: equity 20.59% < 25%), golden AC00009020 50,000.00 (no collateral).
  03-17 same-day ACH deposit 2,400 to AC00030002 -> excess 0 -> call MET by CASH (RSK-BR-022),
        aged 1 business day by the 03-17 pre-open JRSKCAGE.
  03-18 same-day ACH deposit 1,000 to AC00030003 -> call partly met, open 2,200.00.
  03-18 pre-open aging: age 2, not yet past due.
  03-19 pre-open aging: AC00030003 and AC00009020 unmet past the 03-18 due date -> LIQ
        (liquidation required, RC 4), age 3.
  A rerun of JRSKCALL issues and meets nothing.
Usage: python3 tests/apps/rsk/test_rskcall.py   (exit 0 = all pass)
"""
from __future__ import annotations
import shutil, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv", "rsk"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from test_cshach import feed, A  # noqa: E402
from test_rskmrgn import fixture, TRN, DEC  # noqa: E402


def inbox(tmp):
    ib = tmp / "inbox"
    shutil.copytree(ROOT / "tests/golden/inbound", ib)
    feed(ib, "20260317", [A("AC2603170301", "AC00030002", "D", 2400, "Y", 93000)])
    feed(ib, "20260318", [A("AC2603180302", "AC00030003", "D", 1000, "Y", 93000)])
    return ib


def calls(work):
    cb, recs, _ = ksds(work, "WCL.RSK.CALLS.KSDS", "RSKCCALL")
    return {(cb.get(r, "MC-ACCOUNT-NO"), cb.get(r, "MC-ISSUE-DATE"), cb.get(r, "MC-SEQ")):
            tuple(str(cb.get(r, f)).strip() for f in ("MC-STATUS", "MC-ORIG-AMT", "MC-OPEN-AMT", "MC-SELL-AMT",
                                                      "MC-DUE-DATE", "MC-LIQ-ALLOWED", "MC-MET-DATE", "MC-MET-BY",
                                                      "MC-AGE-DAYS"))
            for r in recs}


def raw(work):
    cb, recs, _ = ksds(work, "WCL.RSK.CALLS.KSDS", "RSKCCALL")
    out = []
    for r in recs:
        r = bytearray(r)
        cb.put(r, "MC-RUN-ID", "")
        out.append(bytes(r))
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-rskcall-"))
    try:
        work = tmp / "a"
        run = runner(work, inbox(tmp))
        check("init", 0, run("init").returncode)
        fixture(work)
        k2, k3, kg = ("AC00030002", 20260316, 1), ("AC00030003", 20260316, 1), ("AC00009020", 20260316, 1)

        r = run("days", "20260316", "20260316")
        check("DAILY 03-16", 0, r.returncode)
        check("JRSKCALL ran", True, "$HASP395 JRSKCALL ENDED - OK" in r.stdout)
        c = calls(work)
        check("16 three calls", 3, len(c))
        check("16 AC00030002 call (GS-40)", ("OPEN", "2400.00", "2400.00", "8000.00", "20260318", "N", "0", "", "0"),
              c.get(k2))
        check("16 AC00030003 call, liquidation allowed",
              ("OPEN", "3200.00", "3200.00", "10666.67", "20260318", "Y", "0", "", "0"), c.get(k3))
        check("16 AC00009020 unsecured debit call",
              ("OPEN", "50000.00", "50000.00", "0.00", "20260318", "N", "0", "", "0"), c.get(kg))
        _, t = report(work, TRN)
        check("16 TRN call issued line", True,
              has(t, "AC00030002 20260316 01 OPEN 2,400.00 2,400.00 8,000.00 20260318 N"))
        check("16 TRN calls total", True, has(t, "CALLS ISSUED / MET TODAY 3 ISSUED AMOUNT 55,600.00"))
        _, d = report(work, DEC)
        check("16 DEC unmet call", True,
              has(d, "AC00030003 20260316 01 OPEN 3,200.00 10,666.67 20260318 000 Y OPEN - DEPOSIT OR SELL"))
        check("16 DEC call issued event", True,
              has(d, "00 RSK-BR-021 JRSKCALL RSKB2100 AC00030002 20260316 01 HOUSE CALL ISSUED", "2400.00"))

        r = run("days", "20260317", "20260317")
        check("DAILY 03-17", 0, r.returncode)
        c = calls(work)
        check("17 AC00030002 met by cash", ("MET", "2400.00", "0.00", "8000.00", "20260318", "N", "20260317",
                                            "CASH", "1"), c.get(k2))
        check("17 no new call", 3, len(c))
        _, t = report(work, TRN)
        check("17 TRN met line", True, has(t, "AC00030002 20260316 01 MET 2,400.00 0.00 8,000.00 20260318 N CASH"))
        _, d = report(work, DEC)
        check("17 DEC met event", True, has(d, "RSK-BR-022 JRSKCALL RSKB2100 AC00030002", "CALL MET BY CASH DEPOSIT"))
        check("17 DEC AC00030002 off the unmet list", False, has(d, "AC00030002 20260316 01 OPEN"))

        r = run("days", "20260318", "20260318")
        check("DAILY 03-18", 0, r.returncode)
        c = calls(work)
        check("18 AC00030003 partly met", ("OPEN", "3200.00", "2200.00", "10666.67", "20260318", "Y", "0", "", "2"),
              c.get(k3))

        r = run("days", "20260319", "20260319")
        check("DAILY 03-19", 0, r.returncode)
        check("JRSKCAGE RC 4", True, "$HASP395 JRSKCAGE ENDED - OK MAXCC=0004" in r.stdout)
        c = calls(work)
        check("19 AC00030003 past due -> LIQ", ("LIQ", "3200.00", "2200.00", "10666.67", "20260318", "Y", "0", "",
                                               "3"), c.get(k3))
        check("19 AC00009020 past due -> LIQ", "LIQ", (c.get(kg) or ("",))[0])
        check("19 still three calls", 3, len(c))
        _, d = report(work, DEC)
        check("19 DEC liquidation line", True,
              has(d, "AC00030003 20260316 01 LIQ 2,200.00 10,666.67 20260318 003 Y PAST DUE - LIQUIDATE"))
        check("19 DEC aging reject", True,
              has(d, "04 RSK-BR-021 JRSKCAGE RSKB2200 AC00030003 20260316 01 CALL UNMET PAST DUE - LIQUIDATION"))
        check("19 DEC summary", True, has(d, "UNMET MARGIN CALLS 2 OPEN AMOUNT 52,200.00")
              and has(d, "PAST DUE - LIQUIDATE 2"))

        for j in ("JPRTVALU", "JRSKMRGN", "JRSKCALL"):
            check(f"03-20 {j}", True, f"$HASP395 {j} ENDED - OK" in run("job", j, "--bdate", "20260320").stdout)
        s0 = raw(work)
        check("rerun JRSKCALL", True, "$HASP395 JRSKCALL ENDED - OK" in run("job", "JRSKCALL", "--bdate", "20260320").stdout)
        check("rerun issues and meets nothing", True, raw(work) == s0)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
