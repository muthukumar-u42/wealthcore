#!/usr/bin/env python3
"""FEE IRA custodial fee scenario test (FEEB4100 / JFEEIRAF, sort FEESIRAC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture and Q2 billaum feed. IRA accounts (type IR):
  AC00009010 household AUM 250,000 -> WAIV (household AUM >= 100,000, FEE-BR-050)
  AC00003388 household AUM set to 50,000 -> CHRG 50.00 from sweep
  AC00006120 household AUM set to 50,000 -> CHRG 50.00 from sweep
  AC00009020 household AUM set to 20,000, sweep set to 20.00 -> INSF, retried on later days;
             sweep topped up to 500.00 -> CHRG on the next business day
Nothing is assessed before the last business day of the year (2026-12-31). A rerun on that day
does not charge again (DUP). The FEE daily decision report lists the IRA fee decisions
(reporting rule). Backups JFEEZIRC and JFEEZACF.

Usage: python3 tests/apps/fee/test_feeiraf.py   (exit 0 = all pass)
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
AF = ["AR-ACCOUNT-NO", "AR-FEE-TYPE", "AR-PERIOD", "AR-BUS-DATE", "AR-RESULT", "AR-HH-AUM", "AR-FEE",
      "AR-FROM-CASH", "AR-FROM-SWEEP", "AR-AVAILABLE", "AR-MOVE-ID", "AR-SORT-SEQ"]
FRAME: list[bytes] = []
IRAS = ("AC00009010", "AC00003388", "AC00006120", "AC00009020")
HHAUM = {"AC00003388": 50000, "AC00006120": 50000, "AC00009020": 20000}


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEIRAF.IRACFEE(0)")[0])).read_bytes()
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
    return {(cb.get(r, "AE-ACCOUNT-NO").strip(), cb.get(r, "AE-FEE-TYPE").strip()):
            (cb.get(r, "AE-STATUS").strip(), D(str(cb.get(r, "AE-CHARGED"))), int(cb.get(r, "AE-BUS-DATE")))
            for r in rs if cb.get(r, "AE-FEE-TYPE").strip() == "IRAC"}


def balances(work):
    cb, rs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-CASH-BAL"))), D(str(cb.get(r, "CB-SWEEP-BAL"))))
            for r in rs}


def fee_moves(work):
    out = []
    for g in sorted((work / "data").glob("WCL.CSH.JFEEIRAF.MOVES.G*")):
        out += [x for x in flat_seq(ROOT, work, g.name, "CSHCMOVE")]
    return [x for x in out if x["MV-TYPE"].strip() == "AFEE"]


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feeiraf-"))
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
            a = cb.get(r, "AC-ACCOUNT-NO").strip()
            if a in IRAS:
                cb.put(r, "AC-ACCT-TYPE", "IR")
            if a in HHAUM:
                cb.put(r, "AC-HH-AUM", HHAUM[a])
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acc)

        def low(cb, r):
            if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00009020":
                cb.put(r, "CB-SWEEP-BAL", 20)
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", low)

        r = run("stream", "DAILY", "--bdate", "20260402")
        check("daily stream 20260402 runs JFEEIRAF", True, "JFEEIRAF ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        check("not year end: no IRA fee decision", [], results(work))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("daily streams 20260403 .. 20261230", 0, run("days", "20260403", "20261230").returncode)
        check("business date 20261231", "20261231", bd())
        check("no ledger entry before year end", {}, ledger(work))
        before = balances(work)
        r = run("stream", "DAILY", "--bdate", "20261231")
        check("daily stream 20261231 runs JFEEIRAF", True, "JFEEIRAF ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        by = {d["AR-ACCOUNT-NO"]: d for d in res}
        print("INFO 1231", [(d["AR-ACCOUNT-NO"], d["AR-RESULT"], str(d["AR-HH-AUM"]), str(d["AR-AVAILABLE"]))
                            for d in res])
        check("year end: 4 open IRAs decided", sorted(IRAS), sorted(by))
        check("AC00009010 household AUM 250,000 -> WAIV", "WAIV", by.get("AC00009010", {}).get("AR-RESULT"))
        check("AC00003388 charged 50.00", ("CHRG", D("50.00")),
              (by.get("AC00003388", {}).get("AR-RESULT"), D(str(by.get("AC00003388", {}).get("AR-FROM-SWEEP", 0)))))
        check("AC00006120 charged 50.00", "CHRG", by.get("AC00006120", {}).get("AR-RESULT"))
        check("AC00009020 sweep 20.00 -> INSF", "INSF", by.get("AC00009020", {}).get("AR-RESULT"))
        after = balances(work)
        check("AC00003388 sweep reduced by 50.00", before["AC00003388"][1] - D("50"), after["AC00003388"][1])
        check("AC00006120 sweep reduced by 50.00", before["AC00006120"][1] - D("50"), after["AC00006120"][1])
        check("AC00009010 waived: balance unchanged", before["AC00009010"], after["AC00009010"])
        check("AC00009020 not debited", before["AC00009020"], after["AC00009020"])
        led = ledger(work)
        check("ledger: CHRG / CHRG / WAIV / INSF", ("CHRG", "CHRG", "WAIV", "INSF"),
              tuple(led.get((a, "IRAC"), ("",))[0] for a in ("AC00003388", "AC00006120", "AC00009010", "AC00009020")))
        mv = fee_moves(work)
        check("two AFEE movements -50.00 on year end", [("AC00003388", D("-50.00")), ("AC00006120", D("-50.00"))],
              sorted((x["MV-ACCOUNT-NO"].strip(), D(str(x["MV-AMOUNT"]))) for x in mv
                     if str(x["MV-VALUE-DATE"]).strip() == "20261231"))
        run("job", "JFEERDEC", "--bdate", "20261231")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the IRA custodial fee section", True, has(dec, "IRA CUSTODIAL FEE (FEEB4100)"))
        check("decision report lists AC00003388 charged", True, has(dec, "AC00003388", "CHRG"))
        check("decision report lists AC00009010 waived", True, has(dec, "AC00009010", "WAIV"))
        check("decision report lists AC00009020 not enough", True, has(dec, "AC00009020", "INSF"))
        check("decision report summary charged 100.00", True, has(dec, "IRA CUSTODIAL FEES CHARGED", "100.00"))
        for job in ("JFEEZIRC", "JFEEZACF"):
            rb = run("job", job, "--bdate", "20261231")
            check(f"backup {job}", True, "MAXCC=000" in rb.stdout + rb.stderr)

        bal_before = balances(work)
        run("job", "JFEEIRAF", "--bdate", "20261231")
        res = results(work)
        check("rerun: charged / waived IRAs DUP, INSF tried again",
              [("AC00003388", "DUP"), ("AC00006120", "DUP"), ("AC00009010", "DUP"), ("AC00009020", "INSF")],
              sorted((d["AR-ACCOUNT-NO"], d["AR-RESULT"]) for d in res))
        check("rerun: balances unchanged", bal_before, balances(work))

        run("job", "JREFCALR", "--bdate", "20261231")
        check("business date rolled to 20270104", "20270104", bd())

        def top(cb, r):
            if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00009020":
                cb.put(r, "CB-SWEEP-BAL", 500)
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", top)
        r = run("stream", "DAILY", "--bdate", "20270104")
        check("daily stream 20270104 runs JFEEIRAF", True, "JFEEIRAF ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        check("next business day: only the uncollected IRA retried, CHRG", [("AC00009020", "CHRG", "202600")],
              [(d["AR-ACCOUNT-NO"], d["AR-RESULT"], d["AR-PERIOD"]) for d in res])
        mv = fee_moves(work)
        check("AFEE movement -50.00 on AC00009020 on 20270104", [("AC00009020", D("-50.00"), "IRAC2026")],
              [(x["MV-ACCOUNT-NO"].strip(), D(str(x["MV-AMOUNT"])), x["MV-SOURCE-REF"].strip()) for x in mv
               if str(x["MV-VALUE-DATE"]).strip() == "20270104"])
        check("AC00009020 fee taken from its topped-up balance", True,
              sum(balances(work)["AC00009020"]) <= D("450.00"))
        check("ledger AC00009020 CHRG", "CHRG", ledger(work).get(("AC00009020", "IRAC"), ("",))[0])
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE IRA CUSTODIAL FEE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
