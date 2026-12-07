#!/usr/bin/env python3
"""TRD daily reports + report backups (TRDR8100 / JTRDRTRN, TRDR8200 / JTRDRDEC, JTRDZRTN / JTRDZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs the DAILY streams 2026-03-16 .. 2026-03-18 on the golden inbound feeds and checks:
  2026-03-16 blotter: 6 trades (3 buys principal 166,751.00 / net 168,508.37, 3 sells 145,400.00 /
    145,082.64), the NWND31 bond 100,000 @ 101.375 with 1,341.67 accrued, commission 728.66,
    SEC+TAF 4.40, 6 confirms.
  2026-03-16 decisions: no cancels / waivers; TRD-BR-001 unknown execution (sev 4) and the
    severity-0 ORD-BR-003 expiry of day order 504.
  2026-03-18 blotter: the cancel record WC20260318TRD0000052 booked today (trade date 03-16) shown
    negated (-94,720.00) - a cancel is on the blotter of the day it is booked.
  2026-03-18 decisions: trade 398 cancelled by JTRDCXLP after reaching GLX/JP (net 94,547.50), and
    the self-approved request CXR2603180000001 rejected under CTR-BR-020.
  backups: JTRDZRTN / JTRDZRDC ran, DLY copy = report, BKCTL verified for 2026-03-18.
Usage: python3 tests/apps/trd/test_trdrpt.py   (exit 0 = all pass)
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
TRN, DEC = "WCL.TRD.JTRDRTRN.TRNRPT", "WCL.TRD.JTRDRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-trdrpt-"))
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
        for j in ("JTRDRTRN", "JTRDRDEC", "JTRDZRTN", "JTRDZRDC"):
            check(f"{j} ran OK 3 days", 3, r.stdout.count(f"$HASP395 {j} ENDED - OK"))

        _, t = report(work, TRN, "(-2)")
        check("16 TRN banner", True, has(t, "WEALTHCORE TRD DAILY TRADE TRANSACTION REPORT (BLOTTER)",
                                         "BUS DATE 2026-03-16"))
        check("16 TRN bond trade", True, has(t, "WC20260316ORD0000421 AC00006120 B NWND31 100,000.00 101.3750",
                                             "101,375.00 250.00 0.00 102,966.67 POS/LO"))
        check("16 TRN trades 6", True, has(t, "TRADES BOOKED 6") and has(t, "CANCEL RECORDS 0"))
        check("16 TRN buys", True, has(t, "BUYS 3 PRINCIPAL 166,751.00 NET 168,508.37"))
        check("16 TRN sells", True, has(t, "SELLS 3 PRINCIPAL 145,400.00 NET 145,082.64"))
        check("16 TRN asset class CB", True, has(t, "ASSET CLASS CB 1 PRINCIPAL 101,375.00"))
        check("16 TRN accrued / comm / fees", True, has(t, "ACCRUED INTEREST 1,341.67")
              and has(t, "COMMISSION 728.66") and has(t, "SEC + TAF + HANDLING 4.40"))
        check("16 TRN confirms 6", True, has(t, "CONFIRMS ISSUED 6"))

        _, d = report(work, DEC, "(-2)")
        check("16 DEC no cancels", True, has(d, "NONE - NO TRADES CANCELLED TODAY"))
        check("16 DEC unknown execution", True, has(d, "04 TRD-BR-001 JTRDEXLD TRDB1400 E26031600029999",
                                                    "EXECUTION FOR AN UNKNOWN ORDER"))
        check("16 DEC day order expiry", True, has(d, "00 ORD-BR-003 JTRDAVGP TRDB2100 WC20260316ORD0000504"))
        check("16 DEC summary", True, has(d, "TRADES BOOKED TODAY 6") and has(d, "TRD REJECTS / EXCEPTIONS RAISED 2"))

        _, t = report(work, TRN)
        check("18 TRN cancel negated", True, has(t, "WC20260318TRD0000052 AC00003388 S BLPK 800.00 118.4000",
                                                 "-94,720.00 -169.72 -2.78 -94,547.50"))
        check("18 TRN cancel of 398", True, has(t, "CANCEL OF WC20260316ORD0000398 TRADE DATE 20260316"))
        check("18 TRN counts", True, has(t, "TRADES BOOKED 0") and has(t, "CANCEL RECORDS 1"))
        check("18 TRN principal net", True, has(t, "PRINCIPAL -94,720.00"))

        _, d = report(work, DEC)
        check("18 DEC cancel 398", True, has(d, "WC20260316ORD0000398 AC00003388 S BLPK 800.00 20260316",
                                             "94,547.50 GLX/JP JTRDCXLP"))
        check("18 DEC maker-checker reject", True, has(d, "04 CTR-BR-020 JTRDCXLP TRDB6100 CXR2603180000001",
                                                       "MAKER-CHECKER VIOLATION"))
        check("18 DEC summary", True, has(d, "TRADES CANCELLED TODAY 1 NET 94,547.50"))

        for gdg, arch in ((TRN, "WCL.TRD.JTRDZRTN.TRNRPT"), (DEC, "WCL.TRD.JTRDZRDC.DECRPT")):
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
