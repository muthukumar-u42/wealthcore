#!/usr/bin/env python3
"""CUS location transfer free/DVP (CUSB1300 / JCUSXFER).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
CUS-BR-002 double entry. A FREE request moves quantity from one location to
another. A DVP request does the same and stores method DVP. A rerun does not
post the same request again. A short from-location and a restricted TRAN
location are rejected.
Usage: python3 tests/apps/cus/test_cusxfer.py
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
    tmp = Path(tempfile.mkdtemp(prefix="wc-cusxfer-"))
    work, inbox = tmp / "work", tmp / "inbox"
    inbox.mkdir()
    env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
    for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
        env.pop(k, None)

    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a],
                              env=env, cwd=ROOT, capture_output=True, text=True)

    def locs():
        cb, recs, _ = ksds(work, "WCL.CUS.LOCATION.KSDS", "CUSCLOCN")
        out = {}
        for x in recs:
            key = (cb.get(x, "CL-ACCOUNT-NO").strip(), cb.get(x, "CL-SECURITY-ID").strip(),
                   cb.get(x, "CL-LOCATION").strip())
            out[key] = (D(str(cb.get(x, "CL-QTY"))), cb.get(x, "CL-RESTRICTED").strip())
        return out

    def moves():
        cb, recs, _ = ksds(work, "WCL.CUS.LOCMOVE.KSDS", "CUSCMOVE")
        out = {}
        for x in recs:
            if cb.get(x, "MV-SOURCE").strip() == "XFER":
                out[cb.get(x, "MV-SOURCE-REF").strip()] = (
                    cb.get(x, "MV-FROM-LOC").strip(), cb.get(x, "MV-TO-LOC").strip(),
                    D(str(cb.get(x, "MV-QTY"))), cb.get(x, "MV-SETTLE-METHOD").strip())
        return out

    def write_reqs(rows):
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
    before = locs()
    dtc = [k for k in before if k[2] == "DTC" and before[k][0] >= 100 and before[k][1] != "Y"]
    check("a DTC location with at least 100 shares", True, len(dtc) > 0)
    acct, sec, _ = dtc[0]
    start = before[(acct, sec, "DTC")][0]

    write_reqs([
        {"XR-REF": "XFERFREE000000000001", "XR-ACCOUNT-NO": acct, "XR-SECURITY-ID": sec,
         "XR-FROM-LOC": "DTC", "XR-TO-LOC": "VLT", "XR-QTY": D("40"), "XR-METHOD": "FREE",
         "XR-BUS-DATE": int(bd)},
        {"XR-REF": "XFERDVP0000000000002", "XR-ACCOUNT-NO": acct, "XR-SECURITY-ID": sec,
         "XR-FROM-LOC": "DTC", "XR-TO-LOC": "SEG", "XR-QTY": D("10"), "XR-METHOD": "DVP",
         "XR-BUS-DATE": int(bd)},
        {"XR-REF": "XFERSHORT00000000003", "XR-ACCOUNT-NO": acct, "XR-SECURITY-ID": sec,
         "XR-FROM-LOC": "DTC", "XR-TO-LOC": "VLT", "XR-QTY": D("999999"), "XR-METHOD": "FREE",
         "XR-BUS-DATE": int(bd)},
    ])
    r = run("job", "JCUSXFER", "--bdate", bd)
    out = r.stdout + r.stderr
    check("JCUSXFER ends", True, "JCUSXFER ENDED" in out)
    after = locs()
    check("FREE transfer reduces DTC by 50", start - D("50"), after[(acct, sec, "DTC")][0])
    check("FREE transfer creates VLT 40", D("40"), after.get((acct, sec, "VLT"), (None,))[0])
    check("DVP transfer creates SEG 10", D("10"), after.get((acct, sec, "SEG"), (None,))[0])
    mv = moves()
    check("FREE movement journalled", ("DTC", "VLT", D("40"), "FREE"), mv.get("XFERFREE000000000001"))
    check("DVP movement journalled", ("DTC", "SEG", D("10"), "DVP"), mv.get("XFERDVP0000000000002"))
    check("short request not journalled", False, "XFERSHORT00000000003" in mv)

    r2 = run("job", "JCUSXFER", "--bdate", bd)
    again = locs()
    check("rerun leaves DTC unchanged", after[(acct, sec, "DTC")][0], again[(acct, sec, "DTC")][0])
    check("rerun leaves VLT unchanged", D("40"), again.get((acct, sec, "VLT"), (None,))[0])

    tran = [k for k in locs() if k[2] == "TRAN" and k[1] == "BLPK"]
    if tran:
        ta, ts, _ = tran[0]
        write_reqs([
            {"XR-REF": "XFERTRAN000000000004", "XR-ACCOUNT-NO": ta, "XR-SECURITY-ID": ts,
             "XR-FROM-LOC": "TRAN", "XR-TO-LOC": "DTC", "XR-QTY": D("1"), "XR-METHOD": "FREE",
             "XR-BUS-DATE": int(bd)},
        ])
        before_tran = locs()[(ta, ts, "TRAN")][0]
        run("job", "JCUSXFER", "--bdate", bd)
        check("restricted TRAN not moved", before_tran, locs()[(ta, ts, "TRAN")][0])
        check("restricted request not journalled", False, "XFERTRAN000000000004" in moves())
    else:
        check("restricted TRAN present", True, False)

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
