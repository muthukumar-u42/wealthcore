#!/usr/bin/env python3
"""CUS transfer agent / DRS confirmations (CUSB2300 / JCUSTACF).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
CUS-BR-003. A legend-removal or DRS confirmation moves restricted shares
from TRAN to DTC. A rerun does not post the same confirmation again.
A short confirmation and an unrestricted DTC location are rejected.
Usage: python3 tests/apps/cus/test_custacf.py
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
    tmp = Path(tempfile.mkdtemp(prefix="wc-custacf-"))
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
            if cb.get(x, "MV-SOURCE").strip() == "TACF":
                out[cb.get(x, "MV-SOURCE-REF").strip()] = (
                    cb.get(x, "MV-FROM-LOC").strip(), cb.get(x, "MV-TO-LOC").strip(),
                    D(str(cb.get(x, "MV-QTY"))), cb.get(x, "MV-SETTLE-METHOD").strip())
        return out

    def write_reqs(rows):
        cb = Copybook.load(ROOT / "mainframe/copybooks/CUSCTACF.cpy")
        blob = bytearray()
        for row in rows:
            rec = bytearray(100)
            for k, v in row.items():
                cb.put(rec, k, v)
            blob += rec
        day = inbox / bd
        day.mkdir(parents=True, exist_ok=True)
        (day / "taconf.dat").write_bytes(blob)

    check("init", 0, run("init", "--bdate", "20260316").returncode)
    bd = run("bdate").stdout.strip()
    before = locs()
    tran = [k for k in before if k[2] == "TRAN" and before[k][1] == "Y" and before[k][0] >= 100]
    check("restricted TRAN with at least 100 shares", True, len(tran) > 0)
    acct, sec, _ = tran[0]
    start_tran = before[(acct, sec, "TRAN")][0]
    start_dtc = before.get((acct, sec, "DTC"), (D("0"), "N"))[0]

    write_reqs([
        {"TC-REF": "TACFLGRM000000000001", "TC-ACCOUNT-NO": acct, "TC-SECURITY-ID": sec,
         "TC-TYPE": "LGRM", "TC-QTY": D("40"), "TC-BUS-DATE": int(bd)},
        {"TC-REF": "TACFDRS0000000000002", "TC-ACCOUNT-NO": acct, "TC-SECURITY-ID": sec,
         "TC-TYPE": "DRS", "TC-QTY": D("10"), "TC-BUS-DATE": int(bd)},
        {"TC-REF": "TACFSHORT00000000003", "TC-ACCOUNT-NO": acct, "TC-SECURITY-ID": sec,
         "TC-TYPE": "LGRM", "TC-QTY": D("999999"), "TC-BUS-DATE": int(bd)},
    ])
    r = run("job", "JCUSTACF", "--bdate", bd)
    check("JCUSTACF ends", True, "JCUSTACF ENDED" in (r.stdout + r.stderr))
    after = locs()
    check("confirmations reduce TRAN by 50", start_tran - D("50"), after[(acct, sec, "TRAN")][0])
    check("TRAN remains restricted", "Y", after[(acct, sec, "TRAN")][1])
    check("confirmations increase DTC by 50", start_dtc + D("50"), after.get((acct, sec, "DTC"), (None,))[0])
    check("DTC is unrestricted", "N", after.get((acct, sec, "DTC"), (None, None))[1])
    mv = moves()
    check("legend removal journalled", ("TRAN", "DTC", D("40"), "LGRM"), mv.get("TACFLGRM000000000001"))
    check("DRS confirmation journalled", ("TRAN", "DTC", D("10"), "DRS"), mv.get("TACFDRS0000000000002"))
    check("short confirmation not journalled", False, "TACFSHORT00000000003" in mv)

    run("job", "JCUSTACF", "--bdate", bd)
    again = locs()
    check("rerun leaves TRAN unchanged", after[(acct, sec, "TRAN")][0], again[(acct, sec, "TRAN")][0])
    check("rerun leaves DTC unchanged", after[(acct, sec, "DTC")][0], again[(acct, sec, "DTC")][0])

    dtc = [k for k in locs() if k[2] == "DTC" and locs()[k][1] != "Y" and k[0] != acct]
    if dtc:
        da, ds, _ = dtc[0]
        write_reqs([
            {"TC-REF": "TACFDTC0000000000004", "TC-ACCOUNT-NO": da, "TC-SECURITY-ID": ds,
             "TC-TYPE": "LGRM", "TC-QTY": D("1"), "TC-BUS-DATE": int(bd)},
        ])
        before_dtc = locs()[(da, ds, "DTC")][0]
        run("job", "JCUSTACF", "--bdate", bd)
        check("account without restricted TRAN not moved", before_dtc, locs()[(da, ds, "DTC")][0])
        check("missing TRAN confirmation not journalled", False, "TACFDTC0000000000004" in moves())
    else:
        check("unrestricted DTC present", True, False)

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
