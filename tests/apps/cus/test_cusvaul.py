#!/usr/bin/env python3
"""CUS vault inventory (CUSB2400 / JCUSVAUL).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Loads optional inbox file vault.dat into WCL.CUS.VAULT.KSDS. The counted
vault quantity is compared with the sum of location VLT for that security.
Equal is BALANCED. Otherwise BREAK and RC 4. A reload replaces that date.
Usage: python3 tests/apps/cus/test_cusvaul.py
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
    tmp = Path(tempfile.mkdtemp(prefix="wc-cusvaul-"))
    work, inbox = tmp / "work", tmp / "inbox"
    inbox.mkdir()
    env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
    for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
        env.pop(k, None)

    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a],
                              env=env, cwd=ROOT, capture_output=True, text=True)

    def vaults():
        cb, recs, _ = ksds(work, "WCL.CUS.VAULT.KSDS", "CUSCVAUL")
        out = {}
        for x in recs:
            key = (str(cb.get(x, "VT-BUS-DATE")).strip(), cb.get(x, "VT-SECURITY-ID").strip())
            out[key] = (D(str(cb.get(x, "VT-QTY"))), D(str(cb.get(x, "VT-LOC-QTY"))),
                        cb.get(x, "VT-STATUS").strip(), cb.get(x, "VT-LOCATION").strip())
        return out

    def locs():
        cb, recs, _ = ksds(work, "WCL.CUS.LOCATION.KSDS", "CUSCLOCN")
        out = {}
        for x in recs:
            key = (cb.get(x, "CL-ACCOUNT-NO").strip(), cb.get(x, "CL-SECURITY-ID").strip(),
                   cb.get(x, "CL-LOCATION").strip())
            out[key] = D(str(cb.get(x, "CL-QTY")))
        return out

    def write_vault(rows):
        cb = Copybook.load(ROOT / "mainframe/copybooks/CUSCVAUL.cpy")
        blob = bytearray()
        for row in rows:
            rec = bytearray(80)
            for k, v in row.items():
                cb.put(rec, k, v)
            blob += rec
        day = inbox / bd
        day.mkdir(parents=True, exist_ok=True)
        (day / "vault.dat").write_bytes(blob)

    def write_xfer(rows):
        cb = Copybook.load(ROOT / "mainframe/copybooks/CUSCXFER.cpy")
        blob = bytearray()
        for row in rows:
            rec = bytearray(100)
            for k, v in row.items():
                cb.put(rec, k, v)
            blob += rec
        day = inbox / bd
        day.mkdir(parents=True, exist_ok=True)
        (day / "xfer.dat").write_bytes(blob)

    check("init", 0, run("init", "--bdate", "20260316").returncode)
    bd = run("bdate").stdout.strip()

    r0 = run("job", "JCUSVAUL", "--bdate", bd)
    check("missing inventory file ends", True, "JCUSVAUL ENDED" in (r0.stdout + r0.stderr))
    check("missing inventory loads nothing", 0, len(vaults()))

    write_vault([
        {"VT-SECURITY-ID": "TFAC", "VT-QTY": D("0")},
        {"VT-SECURITY-ID": "QRVX", "VT-QTY": D("25")},
        {"VT-SECURITY-ID": "", "VT-QTY": D("1")},
    ])
    r = run("job", "JCUSVAUL", "--bdate", bd)
    check("vault break sets RC 4", True, "MAXCC=0004" in (r.stdout + r.stderr) or r.returncode == 4)
    got = vaults()
    check("two securities loaded", 2, len(got))
    check("TFAC zero vault balanced", (D("0"), D("0"), "BALANCED", "VLT"), got.get((bd, "TFAC")))
    check("QRVX vault count without VLT is break", (D("25"), D("0"), "BREAK", "VLT"), got.get((bd, "QRVX")))

    before = locs()
    dtc = [k for k in before if k[1] == "QRVX" and k[2] == "DTC" and before[k] >= 25]
    check("QRVX DTC location with at least 25", True, len(dtc) > 0)
    acct = dtc[0][0]
    write_xfer([
        {"XR-REF": "XFERVAULT00000000001", "XR-ACCOUNT-NO": acct, "XR-SECURITY-ID": "QRVX",
         "XR-FROM-LOC": "DTC", "XR-TO-LOC": "VLT", "XR-QTY": D("25"), "XR-METHOD": "FREE",
         "XR-BUS-DATE": int(bd)},
    ])
    xr = run("job", "JCUSXFER", "--bdate", bd)
    check("move 25 QRVX DTC to VLT", 0, xr.returncode)
    vlt = sum(q for k, q in locs().items() if k[1] == "QRVX" and k[2] == "VLT")
    check("QRVX VLT quantity is 25", D("25"), vlt)

    write_vault([
        {"VT-SECURITY-ID": "QRVX", "VT-QTY": D("25")},
    ])
    r2 = run("job", "JCUSVAUL", "--bdate", bd)
    check("matching vault count ends RC 0", True, r2.returncode == 0 and "MAXCC=0004" not in (r2.stdout + r2.stderr))
    got = vaults()
    check("reload replaces the date", 1, len(got))
    check("QRVX vault matches VLT", (D("25"), D("25"), "BALANCED", "VLT"), got.get((bd, "QRVX")))

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
