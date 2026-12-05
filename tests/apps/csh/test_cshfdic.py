#!/usr/bin/env python3
"""CSH FDIC bank allocation scenario test (CSHB3400 / JCSHFDIC, CSH-BR-013).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
After `init` the sweep balances are set as a fixture, then JCSHFDIC runs once:
  CL00002201 SGL 600,000 (AC00004417)      -> BNKHUDSN 246,000 + BNKPRARI 246,000 + MMF 108,000
     (BNKCOAST is suspended, so it gets nothing)
  CL00002201 IRA 300,000 (AC00009012 -> IR) -> separate category: BNKHUDSN 246,000 + BNKPRARI 54,000
  CL00003001 SGL 150,000 (AC00006120)       -> one bank
  AC99999999 sweep on an account unknown to CLI -> reject CSH-BR-013, RC 4
Checks totals (insured + overflow = sweep), sort order (CSHSBALC) and rerun = same snapshot.
Usage: python3 tests/apps/csh/test_cshfdic.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.inspect import flat_seq  # noqa: E402
from wcrt.vsam import Vsam  # noqa: E402

FAILS = []


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def edit(work, cluster, cpy, fn, extra=None):
    cat = Catalog(work)
    e = cat.get(cluster)
    cb = Copybook.load(ROOT / f"mainframe/copybooks/{cpy}.cpy")
    vs = Vsam(ROOT, work / "tmp")
    (work / "tmp").mkdir(exist_ok=True)
    recs = [bytearray(r) for r in vs.unload(cat.path(cluster), e["lrecl"], e["keyoff"], e["keylen"])]
    for r in recs:
        fn(cb, r)
    if extra:
        recs += extra(cb, recs)
    vs.load([bytes(r) for r in recs], cat.path(cluster), e["lrecl"], e["keyoff"], e["keylen"])


def fixture(work):
    sweep = {"AC00004417": 600000, "AC00009012": 300000, "AC00006120": 150000}

    def bal(cb, r):
        a = cb.get(r, "CB-ACCOUNT-NO").strip()
        cb.put(r, "CB-SWEEP-BAL", sweep.get(a, 0))

    def ghost(cb, recs):
        g = bytearray(recs[0])
        cb.put(g, "CB-ACCOUNT-NO", "AC99999999")
        cb.put(g, "CB-SWEEP-BAL", 10)
        return [g]
    edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal, ghost)

    def acct(cb, r):
        if cb.get(r, "AC-ACCOUNT-NO").strip() == "AC00009012":
            cb.put(r, "AC-CLIENT-ID", "CL00002201")
            cb.put(r, "AC-ACCT-TYPE", "IR")
    edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshfdic-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        fixture(work)
        r = run("job", "JCSHFDIC")
        check("JCSHFDIC MAXCC 4 (unknown sweep account)", True, "MAXCC=0004" in r.stdout)
        recs = flat_seq(ROOT, work, "WCL.CSH.JCSHFDIC.BANKALOC(0)", "CSHCBALC", skip_hdr_trl=False)
        got = [(x["BA-CLIENT-ID"].strip(), x["BA-CATEGORY"].strip(), x["BA-BANK-ID"].strip(),
                x["BA-INSURED"], Decimal(str(x["BA-AMOUNT"]))) for x in recs]
        exp = [("CL00002201", "IRA", "BNKHUDSN", "Y", Decimal("246000.00")),
               ("CL00002201", "IRA", "BNKPRARI", "Y", Decimal("54000.00")),
               ("CL00002201", "SGL", "BNKHUDSN", "Y", Decimal("246000.00")),
               ("CL00002201", "SGL", "BNKPRARI", "Y", Decimal("246000.00")),
               ("CL00002201", "SGL", "MMF-OVFL", "N", Decimal("108000.00")),
               ("CL00003001", "SGL", "BNKHUDSN", "Y", Decimal("150000.00"))]
        check("allocation rows (sorted client/category/bank seq)", exp, got)
        check("suspended BNKCOAST receives nothing", 0, sum(1 for g in got if g[2] == "BNKCOAST"))
        tot = sum(g[4] for g in got)
        ins = sum(g[4] for g in got if g[3] == "Y")
        check("insured 942,000 + overflow 108,000 = sweep", "1050000.00|942000.00", f"{tot}|{ins}")
        sp = "".join(p.read_text(errors="replace") for d in (work / "spool").glob("*JCSHFDIC*") for p in d.glob("*.txt"))
        check("unknown account rejected CSH-BR-013", True, "REJECT CSH-BR-013" in sp and "AC99999999" in sp)
        check("control totals line", True, "CSHB3400 TOTALS SWEEP" in sp and "1050000.00" in sp)
        r2 = run("job", "JCSHFDIC")
        recs2 = flat_seq(ROOT, work, "WCL.CSH.JCSHFDIC.BANKALOC(0)", "CSHCBALC", skip_hdr_trl=False)
        got2 = [(x["BA-CLIENT-ID"].strip(), x["BA-CATEGORY"].strip(), x["BA-BANK-ID"].strip(),
                 x["BA-INSURED"], Decimal(str(x["BA-AMOUNT"]))) for x in recs2]
        check("rerun produces the same snapshot", got, got2)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH FDIC SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
