#!/usr/bin/env python3
"""CSH withdrawal limit checks scenario test (CSHB5500 / JCSHWDLM, sorts CSHSWDLM / CSHSWDLR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Day 1 (bdate 2026-03-16, full DAILY stream) with the ACH, journal and check
scenario feeds:
  ACH   AC00004417 deposit 5,000; AC00006120 withdrawal 800; AC00003388 deposit 1,200
  JRNL  AC00004417 -> IRA AC00009012 6,000 + 2,000 + 1,500; AC00004417 -> AC00003388
        1,500 (other owner, maker-checker); IRA AC00009011 -> AC00006120 3,000
  CHEK  AC00003388 1,000; AC00004417 10,000 + third party 2,500; AC00009002 third
        party 300; IRA AC00009011 1,000
  review: AC00003388 OK (limit 1,700 + 1,000); AC00004417 withdrawals 22,000, third
  party 4,000 < 90% of the 5,000 deposit -> OK; AC00006120 ACH 800 OK; AC00009002
  OK; AC00009011 3,000 + 1,000 OK.
Day 2 (2026-03-17, jobs run one by one): ACH deposit 1,000 to AC00009002; checks
  AC00003388 250, margin AC00009020 1,000 (sweep set to 3,000, RSK margin of 03-16
  SMA 2,000 / excess 2,500 -> cap 2,000), AC00009002 third party 950; then RST-LEGL
  is placed on AC00003388 before JCSHWDLM:
  AC00003388 EXCP RST-LEGL; AC00009002 REVW RAPID (SV-05); AC00009020 OK (cap 2,000).
Day 3 (2026-03-18): check AC00009020 1,500 (available 2,000) -> above the margin cap
  1,000 (SMA lowered) -> EXCP OVERLM; check AC00004417 1,000, then pending debit 60,000 -> cash
  available negative -> EXCP OVERLM.

Usage: python3 tests/apps/csh/test_cshwdlm.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, edit, unload, balances, FAILS, J  # noqa: E402
import test_cshjrnl as JR  # noqa: E402
import test_cshach as AH  # noqa: E402
import test_cshchek as CK  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()


def review(work, gen="(0)"):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(f"WCL.CSH.JCSHWDLM.WDLREV{gen}")[0])).read_bytes()
    from wcrt.copybook import Copybook
    cb = Copybook.load(ROOT / "mainframe/copybooks/CSHCWDLM.cpy")
    out = {}
    for i in range(0, len(b), 250):
        r = b[i:i + 250]
        g = lambda f: cb.get(r, f)
        out[str(g("WL-ACCOUNT-NO")).strip()] = dict(
            res=str(g("WL-RESULT")).strip(), why=str(g("WL-REASON")).strip(),
            wd=D(str(g("WL-TOTAL-WD"))), lim=D(str(g("WL-LIMIT"))), cap=D(str(g("WL-MARGIN-CAP"))),
            third=D(str(g("WL-THIRD-AMT"))), dep=D(str(g("WL-DEPOSIT-AMT"))), typ=str(g("WL-ACCT-TYPE")).strip(),
            cash=D(str(g("WL-CASH-AVAIL"))), jr=D(str(g("WL-JRNL-AMT"))), ach=D(str(g("WL-ACH-AMT"))))
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshwdlm-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        JR.fixture(work)
        CK.fixture(work)
        AH.feed(inbox, "20260316", AH.DAY1)
        JR.feed(inbox, "20260316", JR.DAY1)
        CK.feed(inbox, "20260316", CK.DAY1)
        r = run("days", "20260316", "20260316")
        check("day 1 stream", True, "CSHWDLM" in r.stdout + r.stderr)
        rv = review(work)
        check("day 1: 5 accounts reviewed", 5, len(rv))
        check("AC00003388 check 1,000 within limit 2,700 -> OK", ("OK", "", D("1000.00"), D("2700.00")),
              tuple(rv.get("AC00003388", {}).get(k) for k in ("res", "why", "wd", "lim")))
        check("day 1: journal debits of AC00004417 counted", D("9500.00"), rv.get("AC00004417", {}).get("jr"))
        check("day 1: ACH withdrawal of AC00006120 counted", D("800.00"), rv.get("AC00006120", {}).get("ach"))
        check("AC00004417 withdrawals 22,000 (checks 12,500 + journals 9,500)", D("22000.00"),
              rv.get("AC00004417", {}).get("wd"))
        check("AC00004417 third-party 4,000 (check 2,500 + journal 1,500)", D("4000.00"),
              rv.get("AC00004417", {}).get("third"))
        check("AC00004417 deposit 5,000 same day, 4,000 < 90% -> OK", ("OK", D("5000.00")),
              (rv.get("AC00004417", {}).get("res"), rv.get("AC00004417", {}).get("dep")))
        check("AC00006120 ACH withdrawal 800 -> OK", ("OK", D("800.00")),
              (rv.get("AC00006120", {}).get("res"), rv.get("AC00006120", {}).get("wd")))
        check("AC00009011 IRA journal 3,000 + check 1,000 -> OK", ("OK", D("4000.00")),
              (rv.get("AC00009011", {}).get("res"), rv.get("AC00009011", {}).get("wd")))

        def mg(cb, r):
            if cb.get(r, "MG-ACCOUNT-NO").strip() == "AC00009020":
                cb.put(r, "MG-SMA", D("2000.00"))
                cb.put(r, "MG-EXCESS", D("2500.00"))

        def bal(cb, r):
            if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00009020":
                cb.put(r, "CB-SWEEP-BAL", D("3000.00"))
                cb.put(r, "CB-MARGIN-DEBIT", D("0"))
        # day 2: checks are paid first, then a legal restriction is placed on
        # AC00003388; the margin account AC00009020 gets 3,000 sweep and the
        # RSK margin of 03-16 is set to SMA 2,000 / excess 2,500 (cap 2,000)
        CK.feed(inbox, "20260317", [CK.C("CK2603170002", "AC00003388", 250),
                                    CK.C("CK2603170003", "AC00009020", 1000),
                                    CK.C("CK2603170004", "AC00009002", 950, "THIRD PARTY LLC", "T",
                                         loa="LOA-D2", maker="MK01", checker="CK01")])
        AH.feed(inbox, "20260317", [AH.A("AC2603170010", "AC00009002", "D", 1000, "Y", 100000)])
        edit(work, "WCL.RSK.ACCTMGN.KSDS", "RSKCAMGN", mg)
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal)

        def rst(cb, r):
            if cb.get(r, "AC-ACCOUNT-NO").strip() == "AC00003388":
                cb.put(r, "AC-RST-CODE", "RST-LEGL", 1)
        for j in ("JCSHACH", "JCSHCHEK", "JCSHSWEP", "JCSHMRGN", "JCSHACCR"):
            run("job", j, "--bdate", "20260317")
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", rst)
        for j in ("JRSKMRGN", "JCSHWDLM"):
            r = run("job", j, "--bdate", "20260317")
            if j == "JCSHWDLM":
                check("day 2 JCSHWDLM MAXCC 4 (exception)", True, "MAXCC=0004" in r.stdout + r.stderr)
        rv = review(work)
        run("job", "JCSHRDEC", "--bdate", "20260317")
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("decision report: withdrawal review section", True, has(lines, "WITHDRAWAL LIMIT REVIEW (CSHB5500)"))
        check("decision report: RST-LEGL exception listed", True, has(lines, "AC00003388", "EXCP", "RST-LEGL"))
        check("decision report: rapid movement review listed", True, has(lines, "AC00009002", "REVW", "RAPID"))
        check("day 2: margin AC00009020 check 1,000 within cap 2,000 -> OK", ("OK", D("2000.00"), "MG"),
              tuple(rv.get("AC00009020", {}).get(k) for k in ("res", "cap", "typ")))

        # day 3: over the margin cap, and available taken by a later pending debit
        run("job", "JREFCALR", "--bdate", "20260317")
        CK.feed(inbox, "20260318", [CK.C("CK2603180005", "AC00009020", 1500),
                                    CK.C("CK2603180006", "AC00004417", 1000)])
        run("job", "JCSHCHEK", "--bdate", "20260318")

        def pend(cb, r):
            if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00004417":
                cb.put(r, "CB-PENDING-DEBIT", D("60000.00"))
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", pend)
        def mg2(cb, r):
            if cb.get(r, "MG-ACCOUNT-NO").strip() == "AC00009020":
                cb.put(r, "MG-SMA", D("1000.00"))
                cb.put(r, "MG-EXCESS", D("1200.00"))
        edit(work, "WCL.RSK.ACCTMGN.KSDS", "RSKCAMGN", mg2)
        run("job", "JCSHWDLM", "--bdate", "20260318")
        rv = review(work)
        check("day 3: margin AC00009020 check 1,500 above the margin cap 1,000 -> EXCP OVERLM",
              ("EXCP", "OVERLM", D("1000.00")),
              tuple(rv.get("AC00009020", {}).get(k) for k in ("res", "why", "lim")))
        check("day 3: AC00004417 available taken by pending debit 60,000 -> EXCP OVERLM",
              ("EXCP", "OVERLM", D("-10000.00")),
              tuple(rv.get("AC00004417", {}).get(k) for k in ("res", "why", "lim")))
        run("job", "JCSHRDEC", "--bdate", "20260318")
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("decision report day 3: both over-limit exceptions", 2,
              sum(1 for l in lines if "EXCP" in l and "OVERLM" in l and "JCSHWDLM" not in l))
        check("decision report day 3: summary exceptions 2", True, has(lines, "WITHDRAWAL REVIEW OK", "EXCEPTIONS", "2"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH WITHDRAWAL LIMIT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
