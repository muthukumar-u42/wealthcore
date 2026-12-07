#!/usr/bin/env python3
"""REC daily reports + report backups (RECR8100 / JRECRTRN, RECR8200 / JRECRDEC, JRECZRTN / JRECZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs the DAILY streams 2026-03-16 .. 2026-03-17 on the golden inbound feeds and checks:
  03-16 matching report: TRDSTRT matched 9 items in 3 groups - the NWND31 DVP leg EXACT (pass 1),
    the TFAC CNS net ONE-MANY against 4 trades (pass 3, net -14,696.00 both sides), BLPK
    AGG-MATCH (pass 4); recon description read from RECDEFN.
  03-16 / 03-17 decision report: the seeded CASHRECN AMOUNT break BK26030300000001 carried
    forward, aged 9 then 10 business days, bucket 6-15, escalated to OPS-MGR (REC-BR-032);
    nothing raised or resolved; summary by category.
  backups: JRECZRTN / JRECZRDC ran each day, DLY copy = report, BKCTL verified for 03-17.
Usage: python3 tests/apps/rec/test_recrpt.py   (exit 0 = all pass)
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
TRN, DEC = "WCL.REC.JRECRTRN.TRNRPT", "WCL.REC.JRECRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-recrpt-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work))
        env.pop("WC_INBOX_ROOT", None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260317")
        check("DAILY 2026-03-16 .. 17", 0, r.returncode)
        for j in ("JRECRTRN", "JRECRDEC", "JRECZRTN", "JRECZRDC"):
            check(f"{j} ran OK 2 days", 2, r.stdout.count(f"$HASP395 {j} ENDED - OK"))

        _, t = report(work, TRN, "(-1)")
        check("16 banner", True, has(t, "WEALTHCORE REC DAILY RECONCILIATION MATCHING REPORT", "BUS DATE 2026-03-16"))
        check("16 exact DVP", True, has(t, "TRDSTRT 1 1 EXACT B DTCS260316D0000421 NWND31",
                                        "100,000.0000 -102,716.67"))
        check("16 one-many CNS net", True, has(t, "TRDSTRT 2 3 ONE-MANY B CNS20260317TFAC TFAC",
                                               "350.0000 -14,696.00"))
        check("16 sell qty signed", True, has(t, "TRDSTRT 2 3 ONE-MANY A WC20260316ORD0000612", "-400.0000 16,888.00"))
        check("16 recon description", True, has(t, "RECON TRDSTRT - TRADE VS STREET"))
        check("16 one-many totals", True, has(t, "ONE-MANY GROUPS 1 ITEMS 5 SIDE A -14,696.00 SIDE B -14,696.00"))
        check("16 items 9 / groups 3", True, has(t, "ITEMS MATCHED TODAY 9") and has(t, "MATCH GROUPS TODAY 3"))

        _, d = report(work, DEC, "(-1)")
        check("16 carried break", True, has(d, "BK26030300000001 CASHRECN AMOUNT AC00007731",
                                            "25.00 20260303 9 6-15 OPS-MGR OPS MANAGER"))
        check("16 nothing raised", True, has(d, "BREAKS RAISED TODAY 0") and has(d, "BREAKS RESOLVED TODAY 0"))
        check("16 by category", True, has(d, "AMOUNT 1 NET DIFF 25.00"))
        _, d = report(work, DEC)
        check("17 aged to 10", True, has(d, "BK26030300000001", "20260303 10 6-15 OPS-MGR"))
        _, t = report(work, TRN)
        check("17 no matches", True, has(t, "NONE - NO ITEMS MATCHED TODAY"))

        for gdg, arch in ((TRN, "WCL.REC.JRECZRTN.TRNRPT"), (DEC, "WCL.REC.JRECZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(x, "BC-BUS-DATE")) == "20260317"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
