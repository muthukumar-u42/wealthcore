#!/usr/bin/env python3
"""CUS Fed book-entry statement load (CUSB2200 / JCUSFEDL).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Loads optional inbox file fedstmt.dat into WCL.CUS.FEDSTMT.KSDS, keyed by
business date and security. A rerun replaces that date's statement. A blank
security is rejected. A missing statement file leaves the dataset unchanged.
Usage: python3 tests/apps/cus/test_cusfedl.py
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
    tmp = Path(tempfile.mkdtemp(prefix="wc-cusfedl-"))
    work, inbox = tmp / "work", tmp / "inbox"
    inbox.mkdir()
    env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
    for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
        env.pop(k, None)

    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a],
                              env=env, cwd=ROOT, capture_output=True, text=True)

    def stmts():
        cb, recs, _ = ksds(work, "WCL.CUS.FEDSTMT.KSDS", "CUSCDTCS")
        out = {}
        for x in recs:
            key = (str(cb.get(x, "DS-BUS-DATE")).strip(), cb.get(x, "DS-SECURITY-ID").strip())
            out[key] = (D(str(cb.get(x, "DS-QTY"))), cb.get(x, "DS-LOCATION").strip())
        return out

    def write_stmt(rows):
        cb = Copybook.load(ROOT / "mainframe/copybooks/CUSCDTCS.cpy")
        blob = bytearray()
        for row in rows:
            rec = bytearray(80)
            for k, v in row.items():
                cb.put(rec, k, v)
            blob += rec
        day = inbox / bd
        day.mkdir(parents=True, exist_ok=True)
        (day / "fedstmt.dat").write_bytes(blob)

    check("init", 0, run("init", "--bdate", "20260316").returncode)
    bd = run("bdate").stdout.strip()

    r0 = run("job", "JCUSFEDL", "--bdate", bd)
    check("missing statement file ends", True, "JCUSFEDL ENDED" in (r0.stdout + r0.stderr))
    check("missing statement loads nothing", 0, len(stmts()))

    write_stmt([
        {"DS-SECURITY-ID": "TFAC", "DS-QTY": D("2850")},
        {"DS-SECURITY-ID": "QRVX", "DS-QTY": D("8200")},
        {"DS-SECURITY-ID": "NWND31", "DS-QTY": D("100000")},
        {"DS-SECURITY-ID": "", "DS-QTY": D("1")},
    ])
    r = run("job", "JCUSFEDL", "--bdate", bd)
    check("JCUSFEDL ends", True, "JCUSFEDL ENDED" in (r.stdout + r.stderr))
    got = stmts()
    check("three securities loaded", 3, len(got))
    check("TFAC FED statement", (D("2850"), "FED"), got.get((bd, "TFAC")))
    check("QRVX FED statement", (D("8200"), "FED"), got.get((bd, "QRVX")))
    check("NWND31 FED statement", (D("100000"), "FED"), got.get((bd, "NWND31")))

    run("job", "JCUSFEDL", "--bdate", bd)
    check("rerun keeps three securities", 3, len(stmts()))
    check("rerun keeps TFAC quantity", (D("2850"), "FED"), stmts().get((bd, "TFAC")))

    write_stmt([
        {"DS-SECURITY-ID": "TFAC", "DS-QTY": D("2350")},
    ])
    run("job", "JCUSFEDL", "--bdate", bd)
    got = stmts()
    check("reload replaces the date", 1, len(got))
    check("reload stores new TFAC quantity", (D("2350"), "FED"), got.get((bd, "TFAC")))
    check("reload drops securities absent from the file", False, (bd, "QRVX") in got)

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
