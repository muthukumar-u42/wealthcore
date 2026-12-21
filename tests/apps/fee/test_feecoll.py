#!/usr/bin/env python3
"""FEE fee debit / collection scenario test (FEEB3100 / JFEECOLL, sort FEESCOLL).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture and Q2 billaum feed; the daily stream bills Q2 (6 invoices,
6,744.66, status IS). Nothing is collected on the issue date. On the next business day (2026-04-06)
JFEECOLL debits each invoice from the billed account: cash first, then sweep (FEE-BR-040 (1)).
  AC00003388 1,151.84; AC00004417 2,617.81; AC00006120 1,465.97; AC00009002 1,196.71;
  AC00009011 250.00; AC00009012 62.33. Movement AFEE (negative) per invoice; invoice status PD.
  AC00009002 sweep is set to 500.00 before collection -> not enough: LIQD, shortfall 696.71,
  invoice stays IS.
A rerun collects nothing twice. The FEE daily decision report lists the collection (reporting rule).
Backup JFEEZCOL. The cash balance roll reconciles (fee movements counted in the day net).

Usage: python3 tests/apps/fee/test_feecoll.py   (exit 0 = all pass)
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
CCB = Copybook.load(ROOT / "mainframe/copybooks/FEECCOLL.cpy")
CF = ["CL-ACCOUNT-NO", "CL-BILL-TYPE", "CL-INVOICE-ID", "CL-BUS-DATE", "CL-AGE-DAYS", "CL-RESULT", "CL-AMOUNT",
      "CL-FROM-CASH", "CL-FROM-SWEEP", "CL-AVAILABLE", "CL-SHORTFALL", "CL-MOVE-ID", "CL-SORT-SEQ"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEECOLL.COLLECT(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: CCB.get(r, f) for f in CF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def invoices(work):
    cb, rs = unload(work, "WCL.FEE.INVOICE.KSDS", "FEECINVC")
    return {cb.get(r, "FI-ACCOUNT-NO").strip(): cb.get(r, "FI-STATUS").strip() for r in rs}


def balances(work):
    cb, rs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-CASH-BAL"))), D(str(cb.get(r, "CB-SWEEP-BAL"))))
            for r in rs}


def fee_moves(work):
    out = []
    for g in sorted((work / "data").glob("WCL.CSH.JFEECOLL.MOVES.G*")):
        out += [x for x in flat_seq(ROOT, work, g.name, "CSHCMOVE")]
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feecoll-"))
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
        r = run("stream", "DAILY", "--bdate", "20260402")
        check("daily stream 20260402 runs JFEECOLL", True, "JFEECOLL ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        check("issue date: nothing collected", [], results(work))
        check("issue date: 6 invoices open", {"IS"}, set(invoices(work).values()))
        before = balances(work)

        def bal(cb, r):
            if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00009002":
                cb.put(r, "CB-CASH-BAL", 0)
                cb.put(r, "CB-SWEEP-BAL", 500)
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal)

        def rctl(cb, r):
            if cb.get(r, "RL-ACCOUNT-NO").strip() == "AC00009002":
                cb.put(r, "RL-CLOSE-NET", 500)
        edit(work, "WCL.CSH.ROLLCTL.KSDS", "CSHCROLL", rctl)
        n = 0
        while bd() < "20260406" and n < 10:
            run("job", "JREFCALR", "--bdate", bd())
            n += 1
        r = run("stream", "DAILY", "--bdate", "20260406")
        check("daily stream 20260406 runs JFEECOLL", True, "JFEECOLL ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        by = {d["CL-ACCOUNT-NO"]: d for d in res}
        print("INFO 0406", [(d["CL-ACCOUNT-NO"], d["CL-RESULT"], str(d["CL-AMOUNT"]), str(d["CL-FROM-SWEEP"]),
                             str(d["CL-SHORTFALL"])) for d in res])
        check("6 invoices due for collection", 6, len(res))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("trailer count 6", b"000000006", FRAME[-1][45:54] if len(FRAME) == 2 else FRAME)
        exp = {"AC00003388": D("1151.84"), "AC00004417": D("2617.81"), "AC00006120": D("1465.97"),
               "AC00009011": D("250.00"), "AC00009012": D("62.33")}
        check("five invoices collected (PAID)", {k: "PAID" for k in exp},
              {k: by.get(k, {}).get("CL-RESULT") for k in exp})
        check("collected from sweep (cash was 0)", exp, {k: D(str(by[k]["CL-FROM-SWEEP"])) for k in exp if k in by})
        a = by.get("AC00009002", {})
        check("AC00009002 not enough cash / sweep -> LIQD", "LIQD", a.get("CL-RESULT"))
        check("AC00009002 shortfall 1,196.71 - 500.00 = 696.71", D("696.71"), D(str(a.get("CL-SHORTFALL", 0))))
        st = invoices(work)
        check("collected invoices status PD", {"PD"}, {st.get(k) for k in exp})
        check("AC00009002 invoice stays IS", "IS", st.get("AC00009002"))
        after = balances(work)
        check("sweep reduced by the fee", {k: before[k][1] - v for k, v in exp.items()},
              {k: after[k][1] for k in exp})
        check("AC00009002 balance unchanged", (D("0.00"), D("500.00")), after["AC00009002"])
        mv = fee_moves(work)
        check("5 AFEE movements, total -5,547.95", (5, D("-5547.95")),
              (sum(1 for x in mv if x["MV-TYPE"].strip() == "AFEE"),
               sum((D(str(x["MV-AMOUNT"])) for x in mv if x["MV-TYPE"].strip() == "AFEE"), D("0"))))
        roll = "".join(p.read_text(errors="replace") for p in (work / "spool").glob("*JCSHROLL*")
                       for p in p.glob("*BR020*"))
        check("cash balance roll: no reconciliation break", (2, 2),
              (roll.count("BREAKS "), roll.count("BREAKS 0000000")))
        run("job", "JFEERDEC", "--bdate", "20260406")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the fee collection section", True, has(dec, "FEE COLLECTION (FEEB3100)"))
        check("decision report lists AC00004417 collected", True, has(dec, "AC00004417", "2,617.81", "PAID"))
        check("decision report lists AC00009002 liquidation", True, has(dec, "AC00009002", "696.71", "LIQD"))
        check("decision report summary collected 5,547.95", True, has(dec, "FEES COLLECTED TODAY", "5,547.95"))
        rb = run("job", "JFEEZCOL", "--bdate", "20260406")
        check("backup JFEEZCOL of the collection result file", True, "MAXCC=000" in rb.stdout + rb.stderr)

        bal_before = balances(work)
        run("job", "JFEECOLL", "--bdate", "20260406")
        res = results(work)
        check("rerun: paid invoices not debited again", [], [d for d in res if d["CL-RESULT"] == "PAID"])
        check("rerun: AC00009002 still LIQD", ["LIQD"], [d["CL-RESULT"] for d in res])
        check("rerun: balances unchanged", bal_before, balances(work))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE COLLECTION SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
