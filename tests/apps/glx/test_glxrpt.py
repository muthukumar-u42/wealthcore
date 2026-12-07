#!/usr/bin/env python3
"""GLX daily reports + report backups (GLXR8100 / JGLXRTRN, GLXR8200 / JGLXRDEC, JGLXZRTN / JGLXZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs the DAILY streams 2026-03-16 .. 2026-03-18 on the golden inbound feeds and checks:
  03-16 journal report: journal J260316TRD00041, 24 lines, the NWND31 bond buy (1200-00 Dr
    102,966.67 / 2215-00 Cr 102,716.67 / 4000-00 Cr 250.00), account activity with COA names,
    Dr = Cr 313,908.37 balanced.
  03-17: STL + CSH settlement journal (22 lines, 532,536.18 balanced), 1220-00 FAILS TO DELIVER
    Dr 94,720.00; decision report shows the two posted batches and the empty FEE run.
  03-18 decision: the trade-cancel error journal J260318TRD00042 batch accepted (6 batches incl.
  the empty CPA accrual + pay-date runs); suspense clear.
  backups: JGLXZRTN / JGLXZRDC ran every day, DLY copy = report, BKCTL verified for 03-18.
Usage: python3 tests/apps/glx/test_glxrpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402

FAILS = []
TRN, DEC = "WCL.GLX.JGLXRTRN.TRNRPT", "WCL.GLX.JGLXRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-glxrpt-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work))
        env.pop("WC_INBOX_ROOT", None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260318")
        check("DAILY 2026-03-16 .. 18", 0, r.returncode)
        for j in ("JGLXRTRN", "JGLXRDEC", "JGLXZRTN", "JGLXZRDC"):
            check(f"{j} ran OK 3 days", 3, r.stdout.count(f"$HASP395 {j} ENDED - OK"))

        _, t = report(work, TRN, "(-2)")
        check("16 banner", True, has(t, "WEALTHCORE GLX DAILY GENERAL LEDGER JOURNAL REPORT", "BUS DATE 2026-03-16"))
        check("16 bond Dr", True, has(t, "J260316TRD00041 009 TRD TPL-FI-BUY-AGY WC20260316ORD0000421 1200-00",
                                      "102,966.67 0.00"))
        check("16 bond Cr contra", True, has(t, "J260316TRD00041 010 TRD TPL-FI-BUY-AGY WC20260316ORD0000421 2215-00",
                                             "0.00 102,716.67"))
        check("16 by app", True, has(t, "TRD JOURNALS 1 DEBITS 313,908.37 CREDITS 313,908.37"))
        check("16 COA name", True, has(t, "4000-00 COMMISSION REVENUE 0.00 728.66 -728.66"))
        check("16 lines 24", True, has(t, "JOURNAL LINES 24"))
        check("16 proof", True, has(t, "PROOF: BALANCED - DEBITS = CREDITS"))

        _, t = report(work, TRN, "(-1)")
        check("17 FTD reclass", True, has(t, "1220-00 FAILS TO DELIVER 94,720.00 0.00 94,720.00"))
        check("17 debits", True, has(t, "TOTAL DEBITS 532,536.18") and has(t, "TOTAL CREDITS 532,536.18"))
        _, d = report(work, DEC, "(-1)")
        check("17 STL batch", True, has(d, "R260317JSTLSETL1 GLPOSTIN J260317STL00012 6 ACCEPTED - POSTED"))
        check("17 empty FEE run", True, has(d, "R260317JFEEDISC1 GLPOSTIN (NO JOURNAL) 0 ACCEPTED - EMPTY RUN"))

        _, d = report(work, DEC)
        check("18 cancel batch", True, has(d, "R260318JTRDCXLP1 GLPOSTIN J260318TRD00042 1 ACCEPTED - POSTED"))
        check("18 suspense clear", True, has(d, "NONE - NOTHING POSTED TO SUSPENSE TODAY")
              and has(d, "NONE - SUSPENSE IS CLEAR"))
        check("18 summary", True, has(d, "BATCHES ACCEPTED AND POSTED 6"))  # incl. 2 empty CPA runs

        for gdg, arch in ((TRN, "WCL.GLX.JGLXZRTN.TRNRPT"), (DEC, "WCL.GLX.JGLXZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(x, "BC-BUS-DATE")) == "20260318"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
