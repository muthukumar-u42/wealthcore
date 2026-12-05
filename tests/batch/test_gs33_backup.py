#!/usr/bin/env python3
"""GS-33 backup rotation + BO-BK-03 restore test (SRS 07, AC-08).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
An isolated work directory is initialised at 2026-03-02 with the backup epoch
(WC_BK_EPOCH) set to the same day, then JPOSZLOT (lot master backup pair) runs on
20 consecutive NYSE business days (2026-03-02 .. 2026-03-27) with JREFCALR rolling
the date. Expected archive state (BO-BK-04, cycle 5/4/13): DLY 10 (GDG limit),
WKY 4 (days 5,10,15,20), MTH 1 (day 20), YRL 0, every verification VERIFIED.
Restore: the lot master cluster is deleted (simulated loss), JWCZREST reloads it
from DLY(0) and the verifier proves count + LM-QTY-OPEN hash; the unload must be
identical to the pre-loss unload.
Usage: python3 tests/batch/test_gs33_backup.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.catalog import Catalog  # noqa: E402

FAILS = []


def check(name, expected, actual):
    ok = expected == actual
    print(f"{'PASS' if ok else 'FAIL'}  {name:<52} expected {str(expected)[:14]:>14}  actual {str(actual)[:50]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    work = Path(tempfile.mkdtemp(prefix="wc_gs33_"))
    env = dict(os.environ, WC_WORK=str(work), WC_BK_EPOCH="20260302")

    def wc(*args, ok_rc=(0,)):
        r = subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *args],
                           cwd=ROOT, env=env, capture_output=True, text=True)
        return r

    r = wc("init", "--bdate", "20260302")
    check("init at 20260302", 0, r.returncode)
    rcs = []
    for _ in range(20):
        rcs.append(wc("job", "JPOSZLOT").returncode)
        wc("job", "JREFCALR")
    check("20 JPOSZLOT runs all RC 0", [0] * 20, rcs)
    cat = Catalog(work)
    for lvl, exp in (("DLY", 10), ("WKY", 4), ("MTH", 1), ("YRL", 0)):
        e = cat.get(f"WCL.POS.JPOSZLOT.LOTMAST.{lvl}") or {}
        check(f"{lvl} generations catalogued", exp, len(e.get("gens", [])))
    spool = "\n".join(p.read_text() for p in (work / "spool").rglob("*.SYSOUT.txt")
                      if "JPOSZLOT" in str(p))
    check("verifier VERIFIED lines", 20, spool.count("WCL.POS.LOTMAST.KSDS") and
          sum(1 for ln in spool.splitlines() if "POSU9900" in ln and "VERIFIED" in ln))
    check("no MISMATCH", 0, spool.count("MISMATCH"))

    before = wc("unload", "WCL.POS.LOTMAST.KSDS", "POSCLOTM").stdout
    check("lot master has rows before loss", True, before.count("\n") > 3)
    cat = Catalog(work)
    cat.delete("WCL.POS.LOTMAST.KSDS")
    cat.save()
    check("cluster gone after simulated loss", False, Catalog(work).exists("WCL.POS.LOTMAST.KSDS"))
    r = wc("job", "JWCZREST", "--sym", "APP=POS", "--sym", "ABC=LOT", "--sym", "DD=LOTMAST")
    check("JWCZREST RC", 0, r.returncode)
    after = wc("unload", "WCL.POS.LOTMAST.KSDS", "POSCLOTM").stdout
    check("restored unload identical", before, after)
    print(f"\nGS-33: {'ALL PASS' if not FAILS else 'FAILURES: ' + ', '.join(FAILS)}  (work {work})")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
