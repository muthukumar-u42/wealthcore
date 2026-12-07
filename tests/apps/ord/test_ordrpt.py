#!/usr/bin/env python3
"""ORD daily reports + report backups (ORDR8100 / JORDRTRN, ORDR8200 / JORDRDEC, JORDZRTN / JORDZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs the full DAILY stream for 2026-03-16 on the golden inbound feeds (the report jobs and their
backups are scheduled in it) and checks:
  blotter: 9 orders (6 buys 101,910 / 3 sells 2,000), all channel AP; end-of-day status
    POS/LR 3, POS/LO 3, ORD/SR 2, ORD/CX 1; the bond order NWND31 100,000 @ 101.375.
  decisions: ZLVG orders 502 / 503 rejected (ORDBR030 + ORDBR032), 504 supervisor override by
    SUP20001 at 7.00% concentration; 4 ORD rejects of the day (BR-010 OFAC, BR-012 halted,
    BR-030 x2) - the capture-step rejects survive the routing step's REJECTS(+1),DISP=MOD
    (executor DISP=MOD emulation).
  backups: JORDZRTN / JORDZRDC ran in BACKUP-DAILY, DLY copy = report, BKCTL verified.
Usage: python3 tests/apps/ord/test_ordrpt.py   (exit 0 = all pass)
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
TRN, DEC = "WCL.ORD.JORDRTRN.TRNRPT", "WCL.ORD.JORDRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-ordrpt-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work))
        env.pop("WC_INBOX_ROOT", None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        r = run("stream", "DAILY", "--bdate", "20260316")
        check("DAILY 2026-03-16 stream", 0, r.returncode)
        for j in ("JORDRTRN", "JORDRDEC", "JORDZRTN", "JORDZRDC"):
            check(f"{j} ran OK", True, f"$HASP395 {j} ENDED - OK" in r.stdout)

        _, t = report(work, TRN)
        check("TRN banner", True, has(t, "WEALTHCORE ORD DAILY ORDER TRANSACTION REPORT (BLOTTER)", "BUS DATE 2026-03-16"))
        check("TRN bond order", True, has(t, "O260316000000421 AC00006120 B NWND31 CB LM 100,000.0000 101.3750 DAY AP"))
        check("TRN override order cancelled later", True, has(t, "O260316000000504 AC00009002 B ZLVG ET", "ORD/CX"))
        check("TRN orders 9", True, has(t, "ORDERS ENTERED 9"))
        check("TRN buys", True, has(t, "BUY ORDERS 6 QUANTITY 101,910.0000"))
        check("TRN sells", True, has(t, "SELL ORDERS 3 QUANTITY 2,000.0000"))
        check("TRN channel AP 9", True, has(t, "CHANNEL AP 9"))
        check("TRN asset class ET 3", True, has(t, "ASSET CLASS ET 3"))
        check("TRN now POS/LO 3 / ORD/SR 2", True, has(t, "NOW AT POS/LO 3") and has(t, "NOW AT ORD/SR 2"))

        _, d = report(work, DEC)
        check("DEC 502 rejected", True, has(d, "O260316000000502 AC00009002 B ZLVG 100.00 FA REJECTED - NOT ROUTED",
                                            "ORDBR030 ORDBR032"))
        check("DEC 504 override approver", True, has(d, "O260316000000504", "OV SUPERVISOR OVERRIDE 7.00 SUP20001"))
        check("DEC passed 6", True, has(d, "SUITABILITY PASSED (PA) 6"))
        check("DEC override 1 / rejected 2", True,
              has(d, "SUPERVISOR OVERRIDE (OV) 1") and has(d, "REJECTED (FA) 2"))
        check("DEC reject OFAC (capture step)", True, has(d, "04 ORD-BR-010 JORDCAPT ORDB1000 O260316000000501",
                                                          "RESTRICTION RST-OFAC BLOCKS SIDE B"))
        check("DEC reject halted", True, has(d, "04 ORD-BR-012 JORDCAPT ORDB1000 O260316000000505"))
        check("DEC rejects 4", True, has(d, "TOTAL RAISED TODAY 4"))

        for gdg, arch in ((TRN, "WCL.ORD.JORDZRTN.TRNRPT"), (DEC, "WCL.ORD.JORDZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(x, "BC-BUS-DATE")) == "20260316"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
