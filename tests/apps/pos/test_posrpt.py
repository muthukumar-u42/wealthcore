#!/usr/bin/env python3
"""POS daily reports + report backups (POSR8100 / JPOSRTRN, POSR8200 / JPOSRDEC, JPOSZRTN / JPOSZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs the DAILY streams 2026-03-16 .. 2026-03-18 on the golden inbound feeds and checks:
  03-16 activity: 3 lots opened (basis 167,166.70, the NWND31 bond lot 101,625.00 = principal +
    commission, accrued excluded), 3 sales relieved (basis 124,377.50), ST gain 4,162.81 / LT
    16,542.33; 6 positions touched.
  03-16 decisions: 4 FIFO relief rows - BLPK sale 398 takes lot L240212AC3388001 (500, long term,
    gain 11,007.19) then L251103AC3388001 (300, short term, 4,162.81); no breaks, no rejects.
  03-18 activity / decisions: cancel WC20260318TRD0000052 reinstates the 398 lots (basis
    79,377.50, gains reversed -15,170.00); BLPK back to 1,100 with 2 lots.
  backups: JPOSZRTN / JPOSZRDC ran every day, DLY copy = report, BKCTL verified for 03-18.
Usage: python3 tests/apps/pos/test_posrpt.py   (exit 0 = all pass)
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
TRN, DEC = "WCL.POS.JPOSRTRN.TRNRPT", "WCL.POS.JPOSRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-posrpt-"))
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
        for j in ("JPOSRTRN", "JPOSRDEC", "JPOSZRTN", "JPOSZRDC"):
            check(f"{j} ran OK 3 days", 3, r.stdout.count(f"$HASP395 {j} ENDED - OK"))

        _, t = report(work, TRN, "(-2)")
        check("16 banner", True, has(t, "WEALTHCORE POS DAILY POSITION / TAX-LOT TRANSACTION REPORT",
                                     "BUS DATE 2026-03-16"))
        check("16 bond lot opened", True, has(t, "WC20260316ORD0000421 AC00006120 B NWND31 LOT OPENED 100,000.00",
                                              "101,625.00 0.00 0.00 0.00 100,000.00"))
        check("16 398 relieved", True, has(t, "WC20260316ORD0000398 AC00003388 S BLPK LOTS RELVD 800.00 79,377.50",
                                           "4,162.81 11,007.19 0.00 300.00"))
        check("16 opened 3", True, has(t, "LOT OPENED 3 BASIS 167,166.70"))
        check("16 relieved 3", True, has(t, "LOTS RELVD 3 BASIS 124,377.50"))
        check("16 gains", True, has(t, "REALISED GAIN SHORT TERM 4,162.81")
              and has(t, "REALISED GAIN LONG TERM 16,542.33"))
        check("16 positions 6", True, has(t, "POSITIONS WITH ACTIVITY 6"))

        _, d = report(work, DEC, "(-2)")
        check("16 relief lot 1 LT", True, has(d, "WC20260316ORD0000398 01 BLPK L240212AC3388001 20240212 500.00",
                                              "48,085.00 59,092.19 11,007.19 L FIFO A"))
        check("16 relief lot 2 ST", True, has(d, "WC20260316ORD0000398 02 BLPK L251103AC3388001 20251103 300.00",
                                              "4,162.81 S FIFO A"))
        check("16 FIFO 4", True, has(d, "LOT RELIEFS TODAY 4") and has(d, "FIFO 4"))
        check("16 no breaks", True, has(d, "NONE - EVERY POSITION AGREES WITH ITS LOTS"))

        _, t = report(work, TRN)
        check("18 reinstated", True, has(t, "WC20260318TRD0000052 AC00003388 S BLPK REINSTATED 800.00 79,377.50",
                                         "-4,162.81 -11,007.19 0.00 1,100.00"))
        check("18 BLPK position", True, has(t, "AC00003388 BLPK 1,100.00 1,100.00 0.00 110,670.00 2"))
        _, d = report(work, DEC)
        check("18 cancel undone", True, has(d, "WC20260318TRD0000052 WC20260316ORD0000398 AC00003388 S BLPK 800.00",
                                            "-15,170.00 SALE UNDONE - LOTS REINSTATED"))
        check("18 summary", True, has(d, "CANCELS UNDONE 1") and has(d, "POSITION BREAKS 0"))

        for gdg, arch in ((TRN, "WCL.POS.JPOSZRTN.TRNRPT"), (DEC, "WCL.POS.JPOSZRDC.DECRPT")):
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
