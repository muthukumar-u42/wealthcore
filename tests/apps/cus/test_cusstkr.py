#!/usr/bin/env python3
"""CUS stock-record balance proof (CUSB1200 / JCUSSTKR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
CUS-BR-001: per security, settled long + absolute short = sum of location quantities.
After DAILY 2026-03-16 and 2026-03-17, with AC00009012 TFAC location cut to 1,000,
TFAC ownership 2,850 vs located 2,350, difference 500, result BREAK.
NWND31 balances at 100,000.
Usage: python3 tests/apps/cus/test_cusstkr.py
"""
from __future__ import annotations
import os, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests" / "apps" / "adv"))
from test_advpayc import ksds  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402

FAILS = []


def check(name, expected, actual):
    ok = expected == actual
    print(f"{'PASS' if ok else 'FAIL'} {name}" + ("" if ok else f": expected {expected!r} got {actual!r}"))
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cusstkr-"))
    work = tmp / "work"
    env = dict(os.environ, WC_WORK=str(work))
    for k in ("WC_INBOX_ROOT", "DATASRC", "DATASRC_USR", "DATASRC_PWD"):
        env.pop(k, None)

    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a],
                              env=env, cwd=ROOT, capture_output=True, text=True)

    check("init", 0, run("init").returncode)
    check("DAILY 2026-03-16", 0, run("days", "20260316", "20260316").returncode)
    cb, recs, save = ksds(work, "WCL.CUS.LOCATION.KSDS", "CUSCLOCN")
    for x in recs:
        if (cb.get(x, "CL-ACCOUNT-NO").strip(), cb.get(x, "CL-SECURITY-ID").strip()) == ("AC00009012", "TFAC"):
            cb.put(x, "CL-QTY", D("1000"))
    save(recs)
    check("DAILY 2026-03-17", 0, run("days", "20260317", "20260317").returncode)
    bd = run("bdate").stdout.strip()
    r = run("job", "JCUSSTKR", "--bdate", bd)
    out = r.stdout + r.stderr
    check("JCUSSTKR ends", True, "JCUSSTKR ENDED" in out)
    gens = sorted((work / "data").glob("WCL.CUS.JCUSSTKR.STKPROOF.G*"))
    check("proof generation written", True, len(gens) >= 1)
    rows = {}
    framed = []
    if gens:
        raw = gens[-1].read_bytes()
        cbk = Copybook.load(ROOT / "mainframe" / "copybooks" / "CUSCSTKP.cpy")
        for i in range(0, len(raw), 120):
            rec = raw[i:i+120]
            framed.append(rec[:2])
            if rec[:2] == b"SR":
                rows[cbk.get(rec, "SR-SECURITY-ID").strip()] = (
                    D(str(cbk.get(rec, "SR-OWNERSHIP"))),
                    D(str(cbk.get(rec, "SR-LOCATED"))),
                    D(str(cbk.get(rec, "SR-DIFFERENCE"))),
                    cbk.get(rec, "SR-RESULT").strip(),
                )
    check("proof framed by header and trailer", True, framed[:1] == [b"HD"] and framed[-1:] == [b"TL"])
    check("TFAC break 500", (D("2850"), D("2350"), D("500"), "BREAK"), rows.get("TFAC"))
    check("NWND31 balanced", (D("100000"), D("100000"), D("0"), "BALANCED"), rows.get("NWND31"))
    check("break sets RC 4", True, "MAXCC=0004" in out or r.returncode == 4)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
