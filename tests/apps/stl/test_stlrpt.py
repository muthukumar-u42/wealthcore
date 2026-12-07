#!/usr/bin/env python3
"""STL daily reports + report backups (STLR8100 / JSTLRTRN, STLR8200 / JSTLRDEC, JSTLZRTN / JSTLZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs the DAILY streams 2026-03-16 .. 2026-03-19 on the golden inbound feeds and checks:
  03-16 activity: 6 instructions (5 CNS 210,624.34 / 1 DVP NWND31 102,966.67).
  03-17 activity: 5 settlements stamped STL ST (the STLB3100 stamp-order fix: the stamp is taken
    while the status is still PE), buys paid 168,508.37 / sells received 50,535.14, and the
    BLPK sale 398 failed to deliver (RSTR).
  03-17 decisions: 398 NEW FAIL, age 1, Reg SHO deadline 2026-03-20, STL-BR-030 reject.
  03-18 decisions: 398 street leg MOVED TO ERROR ACCOUNT ERR00001 after the client cancel.
  03-19 activity / decisions: 398 BOUGHT IN (B26031900000001, cost 95,280.00, trading-error
    loss -560.00).
  backups: JSTLZRTN / JSTLZRDC ran every day, DLY copy = report, BKCTL verified for 03-19.
Usage: python3 tests/apps/stl/test_stlrpt.py   (exit 0 = all pass)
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
TRN, DEC = "WCL.STL.JSTLRTRN.TRNRPT", "WCL.STL.JSTLRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-stlrpt-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work))
        env.pop("WC_INBOX_ROOT", None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260319")
        check("DAILY 2026-03-16 .. 19", 0, r.returncode)
        for j in ("JSTLRTRN", "JSTLRDEC", "JSTLZRTN", "JSTLZRDC"):
            check(f"{j} ran OK 4 days", 4, r.stdout.count(f"$HASP395 {j} ENDED - OK"))

        _, t = report(work, TRN, "(-3)")
        check("16 banner", True, has(t, "WEALTHCORE STL DAILY SETTLEMENT TRANSACTION REPORT", "BUS DATE 2026-03-16"))
        check("16 bond instructed DVP", True, has(t, "WC20260316ORD0000421 AC00006120 B NWND31 INSTRUCTED",
                                                  "DVP DTCC 20260317 00000000 102,966.67"))
        check("16 instructed 6", True, has(t, "INSTRUCTED 6 NET 313,591.01"))
        check("16 via CNS / DVP", True, has(t, "INSTRUCTED VIA CNS 5 NET 210,624.34")
              and has(t, "INSTRUCTED VIA DVP 1 NET 102,966.67"))

        _, t = report(work, TRN, "(-2)")
        check("17 bond settled", True, has(t, "WC20260316ORD0000421 AC00006120 B NWND31 SETTLED",
                                           "20260317 20260317 102,966.67"))
        check("17 398 failed", True, has(t, "WC20260316ORD0000398 AC00003388 S BLPK FAILED (FD)"))
        check("17 settled 5", True, has(t, "SETTLED 5 NET 219,043.51"))
        check("17 cash paid / received", True, has(t, "SETTLED BUYS - CASH PAID 168,508.37")
              and has(t, "SETTLED SELLS - CASH RECD 50,535.14"))

        _, d = report(work, DEC, "(-2)")
        check("17 new fail", True, has(d, "WC20260316ORD0000398 AC00003388 S BLPK 800 94,720.00 RSTR 20260317 1 1-5",
                                       "20260320 NEW FAIL"))
        check("17 STL-BR-030 reject", True, has(d, "04 STL-BR-030 JSTLSETL STLB3100 WC20260316ORD0000398"))
        check("17 open 1", True, has(d, "FAILS OPEN AT END OF DAY 1 PRINCIPAL 94,720.00"))

        _, d = report(work, DEC, "(-1)")
        check("18 error account move", True, has(d, "WC20260316ORD0000398 ERR00001 S BLPK", "MOVED TO ERROR ACCOUNT"))
        check("18 STL-BR-040 noted", True, has(d, "00 STL-BR-040 JSTLFAIL STLB5200 WC20260316ORD0000398"))

        _, t = report(work, TRN)
        check("19 bought in event", True, has(t, "WC20260316ORD0000398 AC00003388 S BLPK BOUGHT IN"))
        _, d = report(work, DEC)
        check("19 bought in decision", True, has(d, "WC20260316ORD0000398 ERR00001 S BLPK", "3 1-5 20260320 BOUGHT IN"))
        check("19 buy-in cost / loss", True, has(d, "BUY-IN B26031900000001 ON 20260319 SETTLES 20260320 COST 95,280.00",
                                                 "-560.00"))
        check("19 summary", True, has(d, "BOUGHT IN TODAY 1 GAIN/LOSS -560.00"))

        for gdg, arch in ((TRN, "WCL.STL.JSTLZRTN.TRNRPT"), (DEC, "WCL.STL.JSTLZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(x, "BC-BUS-DATE")) == "20260319"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
