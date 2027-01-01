#!/usr/bin/env python3
"""CUS segregation requirement (CUSB3200 / JCUSSEGC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
CUS-BR-010 fully paid settled long must be 100% segregated.
CUS-BR-012 margin excess is allocated by descending market value,
whole shares rounded up. Deficit = max(0, required - good control).
Usage: python3 tests/apps/cus/test_cussegc.py
"""
from __future__ import annotations
import math
import os, subprocess, sys, tempfile
from decimal import Decimal as D, ROUND_CEILING
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests" / "apps" / "adv"))
from test_advpayc import ksds  # noqa: E402

FAILS = []
GOOD = {"DTC", "FED", "VLT", "SEG", "SEGR"}


def check(name, expected, actual):
    ok = expected == actual
    print(f"{'PASS' if ok else 'FAIL'} {name}" + ("" if ok else f": expected {expected!r} got {actual!r}"))
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cussegc-"))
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

    ex = run("job", "JCUSEXMG", "--bdate", bd)
    check("JCUSEXMG ends", True, "JCUSEXMG ENDED" in (ex.stdout + ex.stderr))

    r = run("job", "JCUSSEGC", "--bdate", bd)
    out = r.stdout + r.stderr
    check("JCUSSEGC ends", True, "JCUSSEGC ENDED" in out)
    if "JCUSSEGC ENDED" not in out:
        print(out[-2000:])

    acb, arecs, _ = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    types = {}
    for x in arecs:
        types[acb.get(x, "AC-ACCOUNT-NO").strip()] = acb.get(x, "AC-ACCT-TYPE").strip()

    excess = {}
    debit = {}
    gens = sorted((work / "data").glob("WCL.CUS.JCUSEXMG.EXCMRGN.G*"))
    check("excess margin generation present", True, len(gens) > 0)
    from wcrt.copybook import Copybook
    ecb = Copybook.load(ROOT / "mainframe/copybooks/CUSCEXMG.cpy")
    if gens:
        blob = gens[-1].read_bytes()
        for i in range(0, len(blob), 120):
            rec = blob[i:i+120]
            if len(rec) < 120 or ecb.get(rec, "EX-REC-TYPE").strip() != "EM":
                continue
            acct = ecb.get(rec, "EX-ACCOUNT-NO").strip()
            excess[acct] = D(str(ecb.get(rec, "EX-EXCESS")))
            debit[acct] = D(str(ecb.get(rec, "EX-DEBIT")))

    pcb, precs, _ = ksds(work, "WCL.REF.PRICEDLY.KSDS", "REFCPRIC")
    prices = {}
    best = {}
    for x in precs:
        sec = pcb.get(x, "PR-SECURITY-ID").strip()
        day = str(pcb.get(x, "PR-PRICE-DATE")).strip()
        if day <= bd and day >= best.get(sec, ""):
            best[sec] = day
            prices[sec] = D(str(pcb.get(x, "PR-PRICE")))

    posb, posrecs, _ = ksds(work, "WCL.POS.POSMAST.KSDS", "POSCPOSM")
    by_acct = {}
    for x in posrecs:
        acct = posb.get(x, "PM-ACCOUNT-NO").strip()
        sec = posb.get(x, "PM-SECURITY-ID").strip()
        qty = D(str(posb.get(x, "PM-SD-QTY")))
        if qty <= 0:
            continue
        if types.get(acct) == "HO":
            continue
        px = prices.get(sec, D(0))
        by_acct.setdefault(acct, []).append([sec, qty, qty * px, px, D(0)])

    lcb, lrecs, _ = ksds(work, "WCL.CUS.LOCATION.KSDS", "CUSCLOCN")
    seg = {}
    for x in lrecs:
        if lcb.get(x, "CL-RESTRICTED").strip() == "Y":
            continue
        loc = lcb.get(x, "CL-LOCATION").strip()
        if loc not in GOOD:
            continue
        key = (lcb.get(x, "CL-ACCOUNT-NO").strip(), lcb.get(x, "CL-SECURITY-ID").strip())
        seg[key] = seg.get(key, D(0)) + D(str(lcb.get(x, "CL-QTY")))

    expected = {}
    for acct, rows in by_acct.items():
        margin_debit = types.get(acct) == "MG" and debit.get(acct, D(0)) > 0
        if margin_debit:
            rows.sort(key=lambda z: (-z[2], z[0]))
            remain = excess.get(acct, D(0))
            basis = "EXCS"
            for row in rows:
                req = D(0)
                if remain > 0:
                    if row[3] <= 0:
                        req = row[1]
                    else:
                        need = remain / row[3]
                        whole = need.to_integral_value(rounding=ROUND_CEILING)
                        req = min(row[1], whole)
                        remain -= req * row[3]
                row[4] = req
        else:
            basis = "FULL"
            for row in rows:
                row[4] = row[1]
        for sec, qty, mv, px, req in rows:
            segregated = seg.get((acct, sec), D(0))
            deficit = req - segregated
            if deficit < 0:
                deficit = D(0)
            expected[(acct, sec)] = (req, segregated, deficit, basis)

    try:
        scb, srecs, _ = ksds(work, "WCL.CUS.SEGREQ.KSDS", "CUSCSEGR")
    except Exception as e:
        print("SEGREQ read failed", e)
        srecs = []
        scb = None
    got = {}
    for x in srecs:
        key = (scb.get(x, "SQ-ACCOUNT-NO").strip(), scb.get(x, "SQ-SECURITY-ID").strip())
        got[key] = (D(str(scb.get(x, "SQ-QTY-REQUIRED"))),
                    D(str(scb.get(x, "SQ-QTY-SEGREGATED"))),
                    D(str(scb.get(x, "SQ-DEFICIT"))),
                    scb.get(x, "SQ-BASIS").strip())

    check("segregation rows written", True, len(got) > 0)
    check("one row per customer settled long", sorted(expected), sorted(got))
    bad = [k for k in expected if k in got and expected[k] != got[k]]
    check("required, segregated, deficit and basis match", [], bad[:8])
    bases = sorted({v[3] for v in got.values()})
    print("BASES", bases, "ROWS", len(got), "DEFICITS", sum(1 for v in got.values() if v[2] > 0))
    if got:
        k = sorted(got)[0]
        print("SAMPLE", k, expected.get(k), got[k])

    again = run("job", "JCUSSEGC", "--bdate", bd)
    check("rerun JCUSSEGC ends", True, "JCUSSEGC ENDED" in (again.stdout + again.stderr))
    scb, srecs, _ = ksds(work, "WCL.CUS.SEGREQ.KSDS", "CUSCSEGR")
    check("rerun replaces rather than duplicates", len(got), len(srecs))

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
