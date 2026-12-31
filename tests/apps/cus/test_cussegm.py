#!/usr/bin/env python3
"""CUS memo segregation (CUSB1400 / JCUSSEGM).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
CUS-BR-002 double entry. Action S moves quantity from a location to SEGR.
Action R releases quantity from SEGR back to that location. A rerun does
not post the same request again. A short request and a restricted TRAN
location are rejected. The stock-record total for the security is unchanged.
Usage: python3 tests/apps/cus/test_cussegm.py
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
    tmp = Path(tempfile.mkdtemp(prefix="wc-cussegm-"))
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
            if cb.get(x, "MV-SOURCE").strip() == "MSEG":
                out[cb.get(x, "MV-SOURCE-REF").strip()] = (
                    cb.get(x, "MV-FROM-LOC").strip(), cb.get(x, "MV-TO-LOC").strip(),
                    D(str(cb.get(x, "MV-QTY"))), cb.get(x, "MV-SETTLE-METHOD").strip())
        return out

    def write_reqs(rows):
        cb = Copybook.load(ROOT / "mainframe/copybooks/CUSCSEGM.cpy")
        blob = bytearray()
        for row in rows:
            rec = bytearray(100)
            for k, v in row.items():
                cb.put(rec, k, v)
            blob += rec
        day = inbox / bd
        day.mkdir(parents=True, exist_ok=True)
        (day / "segmemo.dat").write_bytes(blob)

    def total(rows, acct, sec):
        return sum(v[0] for k, v in rows.items() if k[0] == acct and k[1] == sec)

    check("init", 0, run("init", "--bdate", "20260316").returncode)
    bd = run("bdate").stdout.strip()
    before = locs()
    dtc = [k for k in before if k[2] == "DTC" and before[k][0] >= 100 and before[k][1] != "Y"]
    check("a DTC location with at least 100 shares", True, len(dtc) > 0)
    acct, sec, _ = dtc[0]
    start = before[(acct, sec, "DTC")][0]
    start_total = total(before, acct, sec)

    write_reqs([
        {"MS-REF": "MSEGSEG0000000000001", "MS-ACCOUNT-NO": acct, "MS-SECURITY-ID": sec,
         "MS-LOCATION": "DTC", "MS-ACTION": "S", "MS-QTY": D("40"), "MS-BUS-DATE": int(bd)},
        {"MS-REF": "MSEGRELS000000000002", "MS-ACCOUNT-NO": acct, "MS-SECURITY-ID": sec,
         "MS-LOCATION": "DTC", "MS-ACTION": "R", "MS-QTY": D("15"), "MS-BUS-DATE": int(bd)},
        {"MS-REF": "MSEGSHORT00000000003", "MS-ACCOUNT-NO": acct, "MS-SECURITY-ID": sec,
         "MS-LOCATION": "DTC", "MS-ACTION": "S", "MS-QTY": D("999999"), "MS-BUS-DATE": int(bd)},
    ])
    r = run("job", "JCUSSEGM", "--bdate", bd)
    out = r.stdout + r.stderr
    check("JCUSSEGM ends", True, "JCUSSEGM ENDED" in out)
    after = locs()
    check("memo seg net reduces DTC by 25", start - D("25"), after[(acct, sec, "DTC")][0])
    check("memo seg leaves SEGR 25", D("25"), after.get((acct, sec, "SEGR"), (None,))[0])
    check("stock-record total unchanged", start_total, total(after, acct, sec))
    mv = moves()
    check("segregation journalled", ("DTC", "SEGR", D("40"), "MEMO"), mv.get("MSEGSEG0000000000001"))
    check("release journalled", ("SEGR", "DTC", D("15"), "MEMO"), mv.get("MSEGRELS000000000002"))
    check("short request not journalled", False, "MSEGSHORT00000000003" in mv)

    run("job", "JCUSSEGM", "--bdate", bd)
    again = locs()
    check("rerun leaves DTC unchanged", after[(acct, sec, "DTC")][0], again[(acct, sec, "DTC")][0])
    check("rerun leaves SEGR unchanged", D("25"), again.get((acct, sec, "SEGR"), (None,))[0])

    tran = [k for k in locs() if k[2] == "TRAN" and k[1] == "BLPK"]
    if tran:
        ta, ts, _ = tran[0]
        write_reqs([
            {"MS-REF": "MSEGTRAN000000000004", "MS-ACCOUNT-NO": ta, "MS-SECURITY-ID": ts,
             "MS-LOCATION": "TRAN", "MS-ACTION": "S", "MS-QTY": D("1"), "MS-BUS-DATE": int(bd)},
        ])
        before_tran = locs()[(ta, ts, "TRAN")][0]
        run("job", "JCUSSEGM", "--bdate", bd)
        check("restricted TRAN not memo segregated", before_tran, locs()[(ta, ts, "TRAN")][0])
        check("restricted request not journalled", False, "MSEGTRAN000000000004" in moves())
    else:
        check("restricted TRAN present", True, False)

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
