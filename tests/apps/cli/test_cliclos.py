#!/usr/bin/env python3
"""CLI account closure processing scenario test (CLIB3200 / JCLICLOS, CLI-BR-031).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Six accounts are put in CLOSING on WCL.CLI.ACCOUNT.KSDS (bdate 2026-03-16):
  AC00009020  clean, closing since 03-10, branch moved to BR0100 -> CLOSED, letter sorted first
  AC00009001  clean, closing since 03-12 (BR0101)              -> CLOSED, letter second
  AC00004417  one position, closing since 03-01 (15 days)      -> HELD POSITIONS(1)
  AC00003388  position + 5,000.00 cash since 01-05 (70 days)   -> HELD-AGED, CLI-BR-031 reject, RC 4
  AC00009002  open street-side fail added to STL.FAILS         -> HELD FAILS(1)
  AC00009010  unpaid (CALC) entitlement added to CPA.ENTL      -> HELD CPA(1)
A rerun closes nothing more and does not pick the CLOSED accounts up again.

Usage: python3 tests/apps/cli/test_cliclos.py   (exit 0 = all pass)
"""
from __future__ import annotations
import shutil, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

RPT = "WCL.CLI.JCLICLOS.CLOSRPT"
LTR = "WCL.CLI.JCLICLOS.CLOSLTR"
CLOSING = {"AC00009020": 20260310, "AC00009001": 20260312, "AC00004417": 20260301,
           "AC00003388": 20260105, "AC00009002": 20260310, "AC00009010": 20260311}


def fixture(work):
    cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    for r in recs:
        a = cb.get(r, "AC-ACCOUNT-NO").strip()
        if a in CLOSING:
            cb.put(r, "AC-STATUS", "CLOSING")
            cb.put(r, "AC-STATUS-DATE", CLOSING[a])
            if a == "AC00009020":
                cb.put(r, "AC-BRANCH", "BR0100")
    save(recs)
    # the two clean accounts: final check paid, margin loan repaid (all balances zero)
    cb, recs, save = ksds(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    for r in recs:
        if cb.get(r, "CB-ACCOUNT-NO").strip() in ("AC00009020", "AC00009001"):
            for f in ("CB-CASH-BAL", "CB-SWEEP-BAL", "CB-MARGIN-DEBIT", "CB-SHORT-BAL",
                      "CB-PENDING-CREDIT", "CB-PENDING-DEBIT"):
                cb.put(r, f, 0)
    save(recs)
    cb, recs, save = ksds(work, "WCL.STL.FAILS.KSDS", "STLCFAIL")
    recs.append(cb.new({"SF-TRADE-ID": "WCT20260313CLOS0001", "SF-INSTR-ID": "IN20260313CL01",
                        "SF-ACCOUNT-NO": "AC00009002", "SF-SECURITY-ID": "US0378331005", "SF-SIDE": "FD",
                        "SF-QTY": 100, "SF-REASON": "INSF", "SF-FAIL-DATE": 20260313, "SF-STATUS": "O"}))
    recs.append(cb.new({"SF-TRADE-ID": "WCT20260302CLOS0002", "SF-INSTR-ID": "IN20260302CL02",
                        "SF-ACCOUNT-NO": "AC00009001", "SF-SECURITY-ID": "US0378331005", "SF-SIDE": "FD",
                        "SF-QTY": 50, "SF-REASON": "INSF", "SF-FAIL-DATE": 20260302, "SF-STATUS": "C"}))
    save(recs)
    cb, recs, save = ksds(work, "WCL.CPA.ENTL.KSDS", "CPACENTL")
    recs.append(cb.new({"EN-EVENT-ID": "CA2026CLOS000001", "EN-ACCOUNT-NO": "AC00009010",
                        "EN-SECURITY-ID": "US0378331005", "EN-PAY-DATE": 20260401, "EN-STATUS": "CALC"}))
    recs.append(cb.new({"EN-EVENT-ID": "CA2026CLOS000002", "EN-ACCOUNT-NO": "AC00009020",
                        "EN-SECURITY-ID": "US0378331005", "EN-PAY-DATE": 20260301, "EN-STATUS": "PAID"}))
    save(recs)


def statuses(work):
    cb, recs, _ = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    return {cb.get(r, "AC-ACCOUNT-NO").strip(): (cb.get(r, "AC-STATUS").strip(), int(cb.get(r, "AC-STATUS-DATE")))
            for r in recs}


def letters(work, gen="(0)"):
    b, _ = report(work, LTR, gen)
    return [b[i:i + 200].decode() for i in range(0, len(b), 200)]


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cliclos-"))
    try:
        work = tmp / "work"
        run = runner(work, tmp / "inbox")
        r = run("init", "--bdate", "20260316")
        check("init", 0, r.returncode)
        if r.returncode:
            print(r.stdout[-2000:], r.stderr[-2000:])
            return 1
        fixture(work)

        r = run("job", "JCLICLOS", "--bdate", "20260316")
        o = r.stdout + r.stderr
        if "MAXCC=0004" not in o:
            print(o[-3000:])
        check("first run MAXCC 4 (one closure aged past 30 days)", True, "MAXCC=0004" in o)
        st = statuses(work)
        check("AC00009020 clean -> CLOSED, status date = bdate", ("CLOSED", 20260316), st["AC00009020"])
        check("AC00009001 clean (its only fail is closed) -> CLOSED", ("CLOSED", 20260316), st["AC00009001"])
        for a in ("AC00004417", "AC00003388", "AC00009002", "AC00009010"):
            check(f"{a} blocked -> stays CLOSING", ("CLOSING", CLOSING[a]), st[a])
        check("untouched OPEN account", "OPEN", st["AC00006120"][0])

        lt = letters(work)
        check("closure letter feed: 2 records sorted by branch (BR0100 before BR0101)",
              ["AC00009020BR0100", "AC00009001BR0101"], [x[0:10] + x[20:26] for x in lt])
        if len(lt) == 2:
            x = lt[0]
            check("letter: closing / closed dates, 6 days, CLSD", "20260310|20260316|0006|CLSD",
                  f"{x[53:61]}|{x[61:69]}|{x[69:73]}|{x[81:85]}")

        _, lines = report(work, RPT)
        check("report title", True, has(lines, "ACCOUNT CLOSURE PROCESSING (CLI-BR-031)"))
        check("report AC00009020 CLOSED", True, has(lines, "AC00009020", "2026/03/10", "6", "CLOSED", "NONE"))
        check("report AC00004417 HELD POSITIONS(1)", True, has(lines, "AC00004417", "15", "HELD", "POSITIONS(1)"))
        check("report AC00003388 HELD-AGED positions + cash", True,
              has(lines, "AC00003388", "70", "HELD-AGED", "POSITIONS(1)", "CASH(5000.00)"))
        check("report AC00009002 HELD FAILS(1)", True, has(lines, "AC00009002", "HELD", "FAILS(1)"))
        check("report AC00009010 HELD CPA(1)", True, has(lines, "AC00009010", "HELD", "CPA(1)"))
        check("report AC00009002 sweep balance is a CASH blocker", True,
              has(lines, "AC00009002", "CASH(50000.00)", "FAILS(1)"))
        check("control: 6 in closing, 2 closed, 3 held, 1 aged", (True, True, True, True),
              (has(lines, "IN CLOSING", "6"), has(lines, "CLOSED THIS RUN", "2"),
               has(lines, "HELD - BLOCKERS OUTSTANDING", "3"), has(lines, "HELD OVER 30 DAYS (REJECTS)", "1")))
        rj, _ = report(work, "WCL.CLI.REJECTS")
        rj = [rj[i:i + 400].decode() for i in range(0, len(rj), 400)]
        check("aged closure reject CLI-BR-031 on AC00003388 from CLIB3200", True,
              any("CLI-BR-031" in x and "AC00003388" in x and "CLIB3200" in x and "70 DAYS" in x for x in rj))

        r = run("job", "JCLICLOS", "--bdate", "20260316")
        o = r.stdout + r.stderr
        check("rerun MAXCC still 4 (aged one still held)", True, "MAXCC=0004" in o)
        _, lines = report(work, RPT)
        check("rerun: 4 in closing, 0 closed", (True, True),
              (has(lines, "IN CLOSING", "4"), has(lines, "CLOSED THIS RUN", "0")))
        check("rerun: no letters", 0, len(letters(work)))
        check("rerun leaves CLOSED accounts as they were", ("CLOSED", 20260316), statuses(work)["AC00009020"])
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CLI CLOSURE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
