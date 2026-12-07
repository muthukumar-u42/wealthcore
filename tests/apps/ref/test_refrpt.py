#!/usr/bin/env python3
"""REF daily reports + report backups (REFR8100 / JREFRTRN, REFR8200 / JREFRDEC, JREFZRTN / JREFZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Uses the REF feeds of test_refdata and runs the REF jobs day by day:
  03-16 transaction: 9 prices (4 OK: NWND31 EVLA, SPRK, TOLX MIDQ, WARR; 5 carried PRIR); master
        maintenance NEWP / SPRK / WARR now ACTIVE. Decision: REF-BR-022 NWND31 winner stands (alt
        102.10), REF-BR-020 carried, REF-BR-025 BLPK rejected; 10 REF rejects (BR-001/002/003, BR-004 x3,
        BR-010, BR-020 x2, BR-025) worst-first.
  03-17 TOLX 58.10 vs 50.00 = +16.20% -> held for review (REF-BR-021), listed as held, prior price used.
  03-18 TOLX MANL 58.10 approved by REFSUP01 -> override approved; BLPK MANL without checker -> manual
        rejected (no checker).
  A decision report before any price load (PRCEXCP not yet catalogued) runs RC 0.
  Report backups for 03-18: DLY copy, BKCTL verified.
Usage: python3 tests/apps/ref/test_refrpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/ref"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
import test_refdata as RD  # noqa: E402
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402

FAILS = []
TRN, DEC = "WCL.REF.JREFRTRN.TRNRPT", "WCL.REF.JREFRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-refrpt-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        def job(name, bd, rc=None):
            r = run("job", name, "--bdate", bd)
            ok = "ENDED - OK" in r.stdout and (rc is None or f"MAXCC={rc}" in r.stdout)
            check(f"{bd} {name} {'MAXCC ' + rc if rc else 'OK'}", True, ok)
        check("init", 0, run("init").returncode)
        # quiet day first: no price load yet, PRCEXCP not catalogued (DISP=MOD creates it empty)
        job("JREFRDEC", "20260316", "0000")
        check("quiet DEC no exceptions", True, has(report(work, DEC)[1], "NONE - NO PRICE EXCEPTIONS TODAY"))
        RD.write_inbox(inbox)

        # ---- 03-16
        for j in ("JREFCACL", "JREFSECL", "JREFPRCL"):
            job(j, "20260316")
        job("JREFRTRN", "20260316", "0000")
        job("JREFRDEC", "20260316", "0000")
        _, t = report(work, TRN)
        check("16 TRN banner", True, has(t, "WEALTHCORE REF DAILY REFERENCE DATA TRANSACTION REPORT",
                                         "BUS DATE 2026-03-16"))
        check("16 TRN NWND31 EVLA accepted", True, has(t, "NWND31 EVLA EVAL 101.500000 101.375000 0.12 OK"))
        check("16 TRN SPRK close + volume", True, has(t, "SPRK XCLS CLOSE 20.000000", "OK 50,000"))
        check("16 TRN prices recorded", True, has(t, "PRICES RECORDED 9"))
        check("16 TRN status OK 4", True, has(t, "STATUS OK 4"))
        check("16 TRN status CF 5", True, has(t, "STATUS CF 5"))
        check("16 TRN source PRIR 5", True, has(t, "SOURCE PRIR 5"))
        check("16 TRN master WARR warrant", True, has(t, "WARR WARR 99Z0DL103 EQ WARRANT ACTIVE"))
        check("16 TRN master maintained 3", True, has(t, "SECURITIES MAINTAINED 3"))
        check("16 TRN master BADC not listed", False, has(t, "BADC BADC"))
        _, d = report(work, DEC)
        check("16 DEC NWND31 winner stands", True, has(d, "NWND31 REF-BR-022 04", "102.100000 WINNER STANDS - XSRC"))
        check("16 DEC QRVX carried", True, has(d, "QRVX REF-BR-020 04", "PRIOR CLOSE CARRIED"))
        check("16 DEC BLPK quote rejected", True, has(d, "BLPK REF-BR-025 04", "QUOTE REJECTED"))
        check("16 DEC no overrides", True, has(d, "NONE - NO OVERRIDES OR HELD PRICES TODAY"))
        check("16 DEC reject BADC check digit", True, has(d, "04 REF-BR-001 JREFSECL REFB1100 BADC",
                                                          "CUSIP CHECK DIGIT INVALID"))
        check("16 DEC reject CA ex-date", True, has(d, "04 REF-BR-010 JREFCACL REFB1700 CA26BLPK0001"))
        check("16 DEC rule BR-004 x3", True, has(d, "REF-BR-004 3 4"))
        check("16 DEC total raised 10", True, has(d, "TOTAL RAISED TODAY 10"))
        check("16 DEC accepted 4 / carried 5", True,
              has(d, "PRICES ACCEPTED 4") and has(d, "PRIOR CLOSE CARRIED FORWARD 5"))
        check("16 DEC exceptions 4", True, has(d, "PRICE EXCEPTIONS RAISED 4"))
        job("JREFCALR", "20260316", "0000")

        # ---- 03-17: tolerance hold
        for j in ("JREFCACL", "JREFPRCL"):
            job(j, "20260317")
        job("JREFRTRN", "20260317", "0000")
        job("JREFRDEC", "20260317", "0000")
        _, t = report(work, TRN)
        check("17 TRN TOLX pending review", True, has(t, "TOLX XCLS CLOSE 58.100000 50.000000 16.20 PR"))
        check("17 TRN no master maintenance", True, has(t, "NONE - NO MASTER MAINTENANCE TODAY"))
        _, d = report(work, DEC)
        check("17 DEC TOLX held (exception)", True, has(d, "TOLX REF-BR-021 04 58.100000 50.000000 16.20",
                                                        "HELD - PENDING REVIEW"))
        check("17 DEC TOLX held (override list)", True, has(d, "TOLX XCLS 58.100000 50.000000 16.20 PR",
                                                            "HELD - PRIOR PRICE USED"))
        check("17 DEC SPRK sub-minimum rejected", True, has(d, "SPRK REF-BR-025", "QUOTE REJECTED"))
        check("17 DEC held 1", True, has(d, "PRICES HELD PENDING REVIEW 1"))
        check("17 DEC 03-16 rejects not repeated", True, has(d, "TOTAL RAISED TODAY 1"))
        job("JREFCALR", "20260317", "0000")

        # ---- 03-18: manual override approved / manual without checker
        for j in ("JREFCACL", "JREFPRCL"):
            job(j, "20260318")
        job("JREFRTRN", "20260318", "0000")
        job("JREFRDEC", "20260318", "0000")
        _, t = report(work, TRN)
        check("18 TRN TOLX manual", True, has(t, "TOLX MANL MANUAL 58.100000", "OK"))
        check("18 TRN source MANL 1", True, has(t, "SOURCE MANL 1"))
        _, d = report(work, DEC)
        check("18 DEC TOLX override approved", True, has(d, "TOLX MANL 58.100000", "OK OVERRIDE APPROVED"))
        check("18 DEC BLPK manual rejected", True, has(d, "BLPK REF-BR-021 04 99.000000",
                                                       "MANUAL REJECTED - NO CHKR"))
        check("18 DEC overrides approved 1", True, has(d, "MANUAL OVERRIDES APPROVED 1"))
        check("18 DEC held 0", True, has(d, "PRICES HELD PENDING REVIEW 0"))

        # ---- report backups
        job("JREFZRTN", "20260318")
        job("JREFZRDC", "20260318")
        for gdg, arch in ((TRN, "WCL.REF.JREFZRTN.TRNRPT"), (DEC, "WCL.REF.JREFZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [r for r in recs if cb.get(r, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(r, "BC-BUS-DATE")) == "20260318"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
