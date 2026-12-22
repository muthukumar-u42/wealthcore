#!/usr/bin/env python3
"""FEE paper statement fee scenario test (FEEB4300 / JFEEPAPR, sort FEESPAPR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

FEE-BR-050: paper-statement fee $2/month without e-delivery. Init 2026-04-02, billing scenario
fixture and Q2 billaum feed. Paper statements (AC-EDELIVERY N):
  AC00009001  charged 2.00 from sweep at each month end
  AC00009002  charged 2.00; sweep lowered to 1.00 before 2026-04-30 -> INSF for April,
              topped up -> April fee collected on a later day (May)
  AC00009010  IRA, charged 2.00 from the IRA itself
Other open accounts have e-delivery -> EDEL (no fee). Nothing is assessed before the last
business day of the month. A rerun on month end does not charge again (DUP). The FEE daily
decision report lists the paper fee decisions (reporting rule). Backup JFEEZPPR.

Usage: python3 tests/apps/fee/test_feepapr.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/fee"))
from test_cshjrnl import check, edit, unload, FAILS  # noqa: E402
import test_feebill as FB  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.inspect import flat_seq  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
ACB = Copybook.load(ROOT / "mainframe/copybooks/FEECACFR.cpy")
AF = ["AR-ACCOUNT-NO", "AR-FEE-TYPE", "AR-PERIOD", "AR-BUS-DATE", "AR-RESULT", "AR-FEE",
      "AR-FROM-CASH", "AR-FROM-SWEEP", "AR-SORT-SEQ"]
FRAME: list[bytes] = []
PAPER = ("AC00009001", "AC00009002", "AC00009010")


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEPAPR.PAPRFEE(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: ACB.get(r, f) for f in AF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def ledger(work):
    cb, rs = unload(work, "WCL.FEE.ACCTFEE.KSDS", "FEECACEF")
    return {(cb.get(r, "AE-ACCOUNT-NO").strip(), cb.get(r, "AE-PERIOD").strip()):
            (cb.get(r, "AE-STATUS").strip(), D(str(cb.get(r, "AE-CHARGED"))))
            for r in rs if cb.get(r, "AE-FEE-TYPE").strip() == "PAPR"}


def balances(work):
    cb, rs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-CASH-BAL"))), D(str(cb.get(r, "CB-SWEEP-BAL"))))
            for r in rs}


def set_sweep(work, acct, amt):
    def fn(cb, r):
        if cb.get(r, "CB-ACCOUNT-NO").strip() == acct:
            cb.put(r, "CB-SWEEP-BAL", amt)
    edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", fn)


def fee_moves(work):
    out = []
    for g in sorted((work / "data").glob("WCL.CSH.JFEEPAPR.MOVES.G*")):
        out += [x for x in flat_seq(ROOT, work, g.name, "CSHCMOVE")]
    return [x for x in out if x["MV-TYPE"].strip() == "AFEE"]


def res_of(res):
    return sorted((d["AR-ACCOUNT-NO"], d["AR-PERIOD"], d["AR-RESULT"]) for d in res)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feepapr-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        def bd():
            return run("bdate").stdout.strip()

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)

        def acc(cb, r):
            if cb.get(r, "AC-ACCOUNT-NO").strip() in PAPER:
                cb.put(r, "AC-EDELIVERY", "N")
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acc)

        r = run("stream", "DAILY", "--bdate", "20260402")
        check("daily stream 20260402 runs JFEEPAPR", True, "JFEEPAPR ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        check("not month end: no paper fee decision", [], results(work))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("daily streams 20260403 .. 20260429", 0, run("days", "20260403", "20260429").returncode)
        check("business date 20260430", "20260430", bd())
        check("no paper fee ledger entry before month end", {}, ledger(work))

        set_sweep(work, "AC00009002", 1)
        before = balances(work)
        r = run("stream", "DAILY", "--bdate", "20260430")
        check("daily stream 20260430 runs JFEEPAPR", True, "JFEEPAPR ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        print("INFO 0430", res_of(res))
        check("month end: 9 open client accounts decided", 9, len(res))
        check("AC00009001 / AC00009010 CHRG, AC00009002 INSF",
              [("AC00009001", "202604", "CHRG"), ("AC00009002", "202604", "INSF"),
               ("AC00009010", "202604", "CHRG")],
              [x for x in res_of(res) if x[0] in PAPER])
        check("6 e-delivery accounts EDEL", 6, sum(1 for d in res if d["AR-RESULT"] == "EDEL"))
        check("charged from sweep", [D("2.00"), D("2.00")],
              sorted(D(str(d["AR-FROM-SWEEP"])) for d in res if d["AR-RESULT"] == "CHRG"))
        after = balances(work)
        check("AC00009001 sweep reduced by 2.00", before["AC00009001"][1] - D("2"), after["AC00009001"][1])
        check("AC00009010 IRA sweep reduced by 2.00", before["AC00009010"][1] - D("2"), after["AC00009010"][1])
        check("AC00009002 not debited", before["AC00009002"], after["AC00009002"])
        check("e-delivery account balance unchanged", before["AC00009011"], after["AC00009011"])
        led = ledger(work)
        print("INFO LEDGER", sorted((k, v[0], str(v[1])) for k, v in led.items()))
        check("ledger April CHRG / INSF / CHRG", (("CHRG", D("2.00")), ("INSF", D("0.00")), ("CHRG", D("2.00"))),
              tuple(led.get((a, "202604"), ("", D(0))) for a in PAPER))
        mv = fee_moves(work)
        check("two AFEE movements -2.00 on month end", [("AC00009001", D("-2.00"), "PAPR202604"),
                                                        ("AC00009010", D("-2.00"), "PAPR202604")],
              sorted((x["MV-ACCOUNT-NO"].strip(), D(str(x["MV-AMOUNT"])), x["MV-SOURCE-REF"].strip())
                     for x in mv if str(x["MV-VALUE-DATE"]).strip() == "20260430"))
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the paper statement fee section", True,
              has(dec, "PAPER STATEMENT FEE (FEEB4300)"))
        check("decision report lists AC00009001 charged", True, has(dec, "AC00009001 PAPR 202604", "CHRG"))
        check("decision report lists AC00009002 not enough", True, has(dec, "AC00009002 PAPR 202604", "INSF"))
        check("decision report summary charged 2, e-delivery 6", True,
              has(dec, "PAPER FEE DECISIONS 0000009", "CHARGED 0000002", "E-DELIVERY 0000006"))
        check("decision report summary paper fees charged 4.00", True,
              has(dec, "PAPER STATEMENT FEES CHARGED", "4.00"))
        rb = run("job", "JFEEZPPR", "--bdate", "20260430")
        check("backup JFEEZPPR", True, "MAXCC=000" in rb.stdout + rb.stderr)

        bal_before = balances(work)
        run("job", "JFEEPAPR", "--bdate", "20260430")
        res = results(work)
        print("INFO RERUN", res_of(res))
        check("rerun on month end: decided accounts DUP, INSF tried again",
              sorted([("AC00009002", "202604", "INSF")] + [
                  (a, "202604", "DUP") for a in
                  ("AC00003388", "AC00004417", "AC00006120", "AC00009001", "AC00009010",
                   "AC00009011", "AC00009012", "AC00009020")]),
              res_of(res))
        check("rerun: balances unchanged", bal_before, balances(work))

        run("job", "JREFCALR", "--bdate", "20260430")
        check("business date rolled to 20260501", "20260501", bd())
        set_sweep(work, "AC00009002", 500)
        r = run("stream", "DAILY", "--bdate", "20260501")
        check("daily stream 20260501 runs JFEEPAPR", True, "JFEEPAPR ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        print("INFO 0501", res_of(res))
        check("next business day: only the uncollected April fee retried, CHRG",
              [("AC00009002", "202604", "CHRG")], res_of(res))
        check("ledger April AC00009002 CHRG", ("CHRG", D("2.00")), ledger(work).get(("AC00009002", "202604")))
        mv = fee_moves(work)
        check("AFEE movement -2.00 on AC00009002 for April", [("AC00009002", D("-2.00"), "PAPR202604")],
              [(x["MV-ACCOUNT-NO"].strip(), D(str(x["MV-AMOUNT"])), x["MV-SOURCE-REF"].strip()) for x in mv
               if x["MV-ACCOUNT-NO"].strip() == "AC00009002"])

        check("daily streams 20260504 .. 20260528", 0, run("days", "20260504", "20260528").returncode)
        check("business date 20260529 (month end)", "20260529", bd())
        r = run("stream", "DAILY", "--bdate", "20260529")
        check("daily stream 20260529 runs JFEEPAPR", True, "JFEEPAPR ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        print("INFO 0529", res_of(res))
        check("May month end: paper accounts charged for May",
              [(a, "202605", "CHRG") for a in PAPER], [x for x in res_of(res) if x[0] in PAPER])
        check("ledger May paper accounts CHRG", ["CHRG"] * 3,
              [ledger(work).get((a, "202605"), ("",))[0] for a in PAPER])
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE PAPER STATEMENT FEE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
