#!/usr/bin/env python3
"""CUS excess margin calculation (CUSB3100 / JCUSEXMG).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
CUS-BR-011. For each margin account, excess = max(0, MV long - 1.40 * debit).
Usage: python3 tests/apps/cus/test_cusexmg.py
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
    tmp = Path(tempfile.mkdtemp(prefix="wc-cusexmg-"))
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

    acb, arecs, _ = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    margin = set()
    for x in arecs:
        if acb.get(x, "AC-ACCT-TYPE").strip() == "MG":
            margin.add(acb.get(x, "AC-ACCOUNT-NO").strip())
    check("margin accounts exist", True, len(margin) > 0)

    vcb, vrecs, _ = ksds(work, "WCL.PRT.ACCTVAL.KSDS", "PRTCAVAL")
    expected = {}
    best = {}
    chosen = {}
    for x in vrecs:
        acct = vcb.get(x, "AV-ACCOUNT-NO").strip()
        day = str(vcb.get(x, "AV-VAL-DATE")).strip()
        if acct in margin and day <= bd and day >= best.get(acct, ""):
            best[acct] = day
            chosen[acct] = x
    for acct, x in chosen.items():
        mv = D(str(vcb.get(x, "AV-MV-TD")))
        debit = D(str(vcb.get(x, "AV-MARGIN-DEBIT")))
        pledge = debit * D("1.40")
        excess = mv - pledge
        if excess < 0:
            excess = D("0")
        expected[acct] = (mv, debit, pledge, excess)

    r = run("job", "JCUSEXMG", "--bdate", bd)
    out = r.stdout + r.stderr
    check("JCUSEXMG ends", True, "JCUSEXMG ENDED" in out)

    gens = sorted((work / "data").glob("WCL.CUS.JCUSEXMG.EXCMRGN.G*"))
    check("excess margin generation written", True, len(gens) > 0)
    cb = Copybook.load(ROOT / "mainframe/copybooks/CUSCEXMG.cpy")
    got = {}
    if gens:
        blob = gens[-1].read_bytes()
        for i in range(0, len(blob), 120):
            rec = blob[i:i+120]
            if len(rec) < 120:
                continue
            if cb.get(rec, "EX-REC-TYPE").strip() != "EM":
                continue
            acct = cb.get(rec, "EX-ACCOUNT-NO").strip()
            got[acct] = (D(str(cb.get(rec, "EX-MV"))), D(str(cb.get(rec, "EX-DEBIT"))),
                         D(str(cb.get(rec, "EX-PLEDGE"))), D(str(cb.get(rec, "EX-EXCESS"))))

    check("one row per valued margin account", sorted(expected), sorted(got))
    mismatches = [a for a in expected if a in got and expected[a] != got[a]]
    check("excess equals max(0, MV - 1.40 * debit)", [], mismatches)
    if expected:
        sample = sorted(expected)[0]
        print("SAMPLE", sample, expected[sample], got.get(sample))

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
