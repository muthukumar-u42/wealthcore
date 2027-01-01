#!/usr/bin/env python3
"""CUS deficit resolution (CUSB3300 / JCUSDEFR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
CUS-BR-013. Each segregation deficit gets an instruction in order:
move from FTR, release from bank loan, recall from stock loan, buy-in
for an open FTD older than 30 business days. Restricted shares at TRAN
are instructed as TRAN until the legend is removed.
Usage: python3 tests/apps/cus/test_cusdefr.py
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
    tmp = Path(tempfile.mkdtemp(prefix="wc-cusdefr-"))
    work = tmp / "work"
    env = dict(os.environ, WC_WORK=str(work))
    for k in ("WC_INBOX_ROOT", "DATASRC", "DATASRC_USR", "DATASRC_PWD"):
        env.pop(k, None)

    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a],
                              env=env, cwd=ROOT, capture_output=True, text=True)

    check("init", 0, run("init", "--bdate", "20260316").returncode)
    d = run("days", "20260316", "20260316")
    check("DAILY 2026-03-16", 0, d.returncode)
    bd = run("bdate").stdout.strip()
    seg = run("job", "JCUSSEGC", "--bdate", bd)
    check("JCUSSEGC ends", True, "JCUSSEGC ENDED" in (seg.stdout + seg.stderr))

    scb, srecs, _ = ksds(work, "WCL.CUS.SEGREQ.KSDS", "CUSCSEGR")
    deficits = {}
    for x in srecs:
        qty = D(str(scb.get(x, "SQ-DEFICIT")))
        if qty > 0:
            key = (scb.get(x, "SQ-ACCOUNT-NO").strip(), scb.get(x, "SQ-SECURITY-ID").strip())
            deficits[key] = qty
    check("segregation deficit exists", True, len(deficits) > 0)

    lcb, lrecs, _ = ksds(work, "WCL.CUS.LOCATION.KSDS", "CUSCLOCN")
    locs = {}
    for x in lrecs:
        key = (lcb.get(x, "CL-ACCOUNT-NO").strip(), lcb.get(x, "CL-SECURITY-ID").strip(),
               lcb.get(x, "CL-LOCATION").strip())
        locs[key] = locs.get(key, D(0)) + D(str(lcb.get(x, "CL-QTY")))

    fcb, frecs, _ = ksds(work, "WCL.STL.FAILS.KSDS", "STLCFAIL")
    fails = []
    for x in frecs:
        fails.append({
            "acct": fcb.get(x, "SF-ACCOUNT-NO").strip(),
            "sec": fcb.get(x, "SF-SECURITY-ID").strip(),
            "side": fcb.get(x, "SF-SIDE").strip(),
            "qty": D(str(fcb.get(x, "SF-QTY"))),
            "age": int(str(fcb.get(x, "SF-AGE-BD"))),
            "status": fcb.get(x, "SF-STATUS").strip(),
        })

    expected = {}
    for (acct, sec), deficit in deficits.items():
        remain = deficit
        rows = []
        old = any(f["acct"] == acct and f["sec"] == sec and f["status"] == "O" and f["age"] > 30 for f in fails)
        for loc, action in (("FTR", "FTR"), ("BNKL", "BNKL"), ("STKL", "STKL")):
            if remain <= 0:
                break
            avail = locs.get((acct, sec, loc), D(0))
            if avail <= 0:
                continue
            take = min(avail, remain)
            remain -= take
            rows.append((action, take, "Y" if old else "N"))
        ftd = sum((f["qty"] for f in fails if f["acct"] == acct and f["sec"] == sec
                   and f["status"] == "O" and f["age"] > 30 and f["side"] in ("S", "SS")), D(0))
        if remain > 0 and ftd > 0:
            take = min(ftd, remain)
            remain -= take
            rows.append(("BUYI", take, "Y" if old else "N"))
        if remain > 0:
            action = "TRAN" if locs.get((acct, sec, "TRAN"), D(0)) > 0 else "NONE"
            rows.append((action, remain, "Y" if old else "N"))
        expected[(acct, sec)] = rows

    r = run("job", "JCUSDEFR", "--bdate", bd)
    out = r.stdout + r.stderr
    check("JCUSDEFR ends", True, "JCUSDEFR ENDED" in out)
    if "JCUSDEFR ENDED" not in out:
        print(out[-2500:])

    gens = sorted((work / "data").glob("WCL.CUS.JCUSDEFR.DEFINST.G*"))
    check("deficit instruction generation written", True, len(gens) > 0)
    cb = Copybook.load(ROOT / "mainframe/copybooks/CUSCDEFR.cpy")
    got = {}
    types = []
    if gens:
        blob = gens[-1].read_bytes()
        for i in range(0, len(blob), 140):
            rec = blob[i:i+140]
            if len(rec) < 140:
                continue
            rt = cb.get(rec, "DR-REC-TYPE").strip()
            types.append(rt)
            if rt != "DI":
                continue
            key = (cb.get(rec, "DR-ACCOUNT-NO").strip(), cb.get(rec, "DR-SECURITY-ID").strip())
            got.setdefault(key, []).append((cb.get(rec, "DR-ACTION").strip(),
                                            D(str(cb.get(rec, "DR-QTY"))),
                                            cb.get(rec, "DR-ESCALATE").strip()))
    check("instruction file framed", True, types[:1] == ["HD"] and types[-1:] == ["TL"])
    check("one instruction set per deficit", sorted(expected), sorted(got))
    bad = [k for k in expected if k in got and expected[k] != got[k]]
    check("resolution order and quantities match", [], bad)
    print("EXPECTED", expected)
    print("GOT", got)

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
