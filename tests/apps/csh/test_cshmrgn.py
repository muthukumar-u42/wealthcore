#!/usr/bin/env python3
"""CSH margin debit roll scenario test (CSHB4100 / JCSHMRGN, CSH-BR-002/010/021).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
After `init` the balances and account types are set as a fixture, then JCSHMRGN runs:
  AC00009020 MG+agreement  cash -12,000 debit 50,000             -> MDRL 12,000, debit 62,000, cash 0
  AC00009001 MG+agreement  cash 8,000 sweep 5,000 debit 20,000   -> MPAY 8,000 + MPYS 5,000, debit 7,000
  AC00009002 MG+agreement  sweep 50,000 debit 3,000              -> MPYS 3,000, sweep 47,000, debit 0
  AC00003388 cash account  cash -250                             -> not rolled, reject CSH-BR-002
  AC00009010 MG, no margin agreement, cash -100                  -> not rolled, reject CSH-BR-002
  AC99999999 cash -10, unknown to CLI                            -> reject CSH-BR-003
MAXCC 4; MOVES(+1) trailer count/hash; rerun moves nothing and leaves the balances unchanged.
Usage: python3 tests/apps/csh/test_cshmrgn.py   (exit 0 = all pass)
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
# account -> (cash, sweep, margin debit)
BAL = {"AC00009020": (-12000, 0, 50000), "AC00009001": (8000, 5000, 20000), "AC00009002": (0, 50000, 3000),
       "AC00003388": (-250, 0, 0), "AC00009010": (-100, 0, 0)}
# account -> (type, margin agreement)
ACC = {"AC00009020": ("MG", "Y"), "AC00009001": ("MG", "Y"), "AC00009002": ("MG", "Y"),
       "AC00003388": ("CA", "N"), "AC00009010": ("MG", "N")}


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


def balances(work):
    cat = Catalog(work)
    e = cat.get("WCL.CSH.BALANCE.KSDS")
    cb = Copybook.load(ROOT / "mainframe/copybooks/CSHCBALM.cpy")
    vs = Vsam(ROOT, work / "tmp")
    out = {}
    for r in vs.unload(cat.path("WCL.CSH.BALANCE.KSDS"), e["lrecl"], e["keyoff"], e["keylen"]):
        out[cb.get(r, "CB-ACCOUNT-NO").strip()] = tuple(
            Decimal(str(cb.get(r, f))) for f in ("CB-CASH-BAL", "CB-SWEEP-BAL", "CB-MARGIN-DEBIT"))
    return out


def fixture(work):
    def bal(cb, r):
        a = cb.get(r, "CB-ACCOUNT-NO").strip()
        if a in BAL:
            c, s, m = BAL[a]
            cb.put(r, "CB-CASH-BAL", c)
            cb.put(r, "CB-SWEEP-BAL", s)
            cb.put(r, "CB-MARGIN-DEBIT", m)

    def ghost(cb, recs):
        g = bytearray(recs[0])
        cb.put(g, "CB-ACCOUNT-NO", "AC99999999")
        cb.put(g, "CB-CASH-BAL", -10)
        cb.put(g, "CB-SWEEP-BAL", 0)
        cb.put(g, "CB-MARGIN-DEBIT", 0)
        return [g]
    edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal, ghost)

    def acct(cb, r):
        a = cb.get(r, "AC-ACCOUNT-NO").strip()
        if a in ACC:
            cb.put(r, "AC-ACCT-TYPE", ACC[a][0])
            cb.put(r, "AC-MARGIN-AGREEMENT", ACC[a][1])
    edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshmrgn-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        fixture(work)
        before = balances(work)
        r = run("job", "JCSHMRGN")
        check("JCSHMRGN MAXCC 4 (debits left in non-margin accounts)", True, "MAXCC=0004" in r.stdout)
        b = balances(work)
        D = Decimal
        check("AC00009020 cash debit rolled into margin", (D("0.00"), D("0.00"), D("62000.00")), b["AC00009020"])
        check("AC00009001 paid down by cash then sweep", (D("0.00"), D("0.00"), D("7000.00")), b["AC00009001"])
        check("AC00009002 debit cleared from sweep", (D("0.00"), D("47000.00"), D("0.00")), b["AC00009002"])
        check("AC00003388 cash account debit untouched", (D("-250.00"), D("0.00"), D("0.00")), b["AC00003388"])
        check("AC00009010 no agreement: untouched", (D("-100.00"), D("0.00"), D("0.00")), b["AC00009010"])
        net = lambda x: x[0] + x[1] - x[2]  # noqa: E731
        check("net client balance preserved for every account", True,
              all(net(before[a]) == net(b[a]) for a in before))
        mv = flat_seq(ROOT, work, "WCL.CSH.JCSHMRGN.MOVES(0)", "CSHCMOVE", skip_hdr_trl=True)
        got = sorted((x["MV-ACCOUNT-NO"].strip(), x["MV-TYPE"], Decimal(str(x["MV-AMOUNT"])),
                      Decimal(str(x["MV-SWEEP-REDEEM"])), x["MV-BUCKET"]) for x in mv)
        exp = sorted([("AC00009020", "MDRL", D("12000.00"), D("0.00"), "M"),
                      ("AC00009001", "MPAY", D("-8000.00"), D("0.00"), "M"),
                      ("AC00009001", "MPYS", D("-5000.00"), D("5000.00"), "M"),
                      ("AC00009002", "MPYS", D("-3000.00"), D("3000.00"), "M")])
        check("movements MDRL/MPAY/MPYS", exp, got)
        check("every move carries source CSH + MRGROLL ref (CSH-BR-003)", True,
              all(x["MV-SOURCE-APP"] == "CSH" and x["MV-SOURCE-REF"].startswith("MRGROLL") for x in mv))
        sp = "".join(p.read_text(errors="replace") for d in (work / "spool").glob("*JCSHMRGN*") for p in d.glob("*.txt"))
        check("cash account rejected CSH-BR-002", True, "REJECT CSH-BR-002" in sp and "AC00003388" in sp)
        check("unknown account rejected CSH-BR-003", True, "REJECT CSH-BR-003" in sp and "AC99999999" in sp)
        check("totals rolled 12,000 / paid 16,000 / unrolled 350", True,
              "ROLLED            12000.00" in sp and "PAID              16000.00" in sp
              and "UNROLLED            350.00" in sp)
        r2 = run("job", "JCSHMRGN")
        check("rerun MAXCC 4 (same rejects)", True, "MAXCC=0004" in r2.stdout)
        check("rerun leaves balances unchanged", b, balances(work))
        mv2 = flat_seq(ROOT, work, "WCL.CSH.JCSHMRGN.MOVES(0)", "CSHCMOVE", skip_hdr_trl=True)
        check("rerun writes no movements", 0, len(mv2))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH MARGIN ROLL SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
