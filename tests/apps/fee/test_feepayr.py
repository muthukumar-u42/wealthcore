#!/usr/bin/env python3
"""FEE third-party paying account scenario test (FEEB3200 / JFEEPAYR, sort FEESPAYR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture and Q2 billaum feed; the daily stream bills Q2 (6 invoices).
Before the collection day (2026-04-06) three billed accounts are short of cash / sweep, so FEEB3100
leaves them LIQD:
  AC00009002 1,196.71 (sweep 500)  designated payer AC00009001 (same household, consent Y)
                                  -> PPAY 1,196.71 from the payer sweep; invoice PD.
  AC00009012    62.33 (sweep 0)    designated payer AC00009010 without written consent -> NOCN.
  AC00009011   250.00 (sweep 100)  IRA (type IR), designated payer AC00009010 -> BLKI (FEE-BR-041).
A rerun does not debit the payer again (invoice no longer open -> DONE). The FEE daily decision
report lists the paying account results (reporting rule). Backups JFEEZPYA and JFEEZPYR.

Usage: python3 tests/apps/fee/test_feepayr.py   (exit 0 = all pass)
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
PCB = Copybook.load(ROOT / "mainframe/copybooks/FEECPAYR.cpy")
PF = ["PR-ACCOUNT-NO", "PR-PAYER-ACCT", "PR-BUS-DATE", "PR-COLL-RESULT", "PR-RESULT", "PR-AMOUNT",
      "PR-FROM-CASH", "PR-FROM-SWEEP", "PR-PAYER-AVAIL", "PR-MOVE-ID", "PR-SORT-SEQ"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEPAYR.PAYRES(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: PCB.get(r, f) for f in PF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def invoices(work):
    cb, rs = unload(work, "WCL.FEE.INVOICE.KSDS", "FEECINVC")
    return {cb.get(r, "FI-ACCOUNT-NO").strip(): cb.get(r, "FI-STATUS").strip() for r in rs}


def balances(work):
    cb, rs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-CASH-BAL"))), D(str(cb.get(r, "CB-SWEEP-BAL"))))
            for r in rs}


def payer_moves(work):
    out = []
    for g in sorted((work / "data").glob("WCL.CSH.JFEEPAYR.MOVES.G*")):
        out += [x for x in flat_seq(ROOT, work, g.name, "CSHCMOVE")]
    return out


def designation(billed, payer, consent="Y"):
    cb = Copybook.load(ROOT / "mainframe/copybooks/FEECPAYA.cpy")
    r = cb.new()
    for f, v in (("PA-ACCOUNT-NO", billed), ("PA-PAYER-ACCT", payer), ("PA-CONSENT", consent),
                 ("PA-CONSENT-REF", "CONSENT-2026-001"), ("PA-EFF-DATE", 20260101), ("PA-END-DATE", 0),
                 ("PA-STATUS", "A"), ("PA-MAKER", "ADV00001"), ("PA-CHECKER", "MGR00001")):
        cb.put(r, f, v)
    return bytearray(bytes(r))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feepayr-"))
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
        check("daily stream 20260402 runs JFEEPAYR", True, "JFEEPAYR ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        check("issue date: no paying account result", [], results(work))
        check("issue date: result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])

        low = {"AC00009002": 500, "AC00009012": 0, "AC00009011": 100}

        def bal(cb, r):
            a = cb.get(r, "CB-ACCOUNT-NO").strip()
            if a in low:
                cb.put(r, "CB-SWEEP-BAL", low[a])
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal)

        def acc(cb, r):
            a = cb.get(r, "AC-ACCOUNT-NO").strip()
            if a == "AC00009001":
                cb.put(r, "AC-HOUSEHOLD-ID", "HHCLIF")
            if a == "AC00009011":
                cb.put(r, "AC-ACCT-TYPE", "IR")
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acc)
        edit(work, "WCL.FEE.PAYACCT.KSDS", "FEECPAYA", lambda cb, r: None,
             lambda cb, recs: [designation("AC00009002", "AC00009001"),
                               designation("AC00009012", "AC00009010", "N"),
                               designation("AC00009011", "AC00009010")])
        before = balances(work)
        while bd() < "20260406":
            run("job", "JREFCALR", "--bdate", bd())
        r = run("stream", "DAILY", "--bdate", "20260406")
        check("daily stream 20260406 runs JFEEPAYR", True, "JFEEPAYR ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        by = {d["PR-ACCOUNT-NO"]: d for d in res}
        print("INFO 0406", [(d["PR-ACCOUNT-NO"], d["PR-PAYER-ACCT"], d["PR-RESULT"], str(d["PR-AMOUNT"])) for d in res])
        check("3 uncollected invoices tried on a paying account", 3, len(res))
        check("AC00009002 paid by designated payer AC00009001", ("PPAY", "AC00009001"),
              (by.get("AC00009002", {}).get("PR-RESULT"), by.get("AC00009002", {}).get("PR-PAYER-ACCT")))
        check("payer debit from sweep 1,196.71", D("1196.71"), D(str(by.get("AC00009002", {}).get("PR-FROM-SWEEP", 0))))
        check("AC00009012 designation without consent -> NOCN", "NOCN", by.get("AC00009012", {}).get("PR-RESULT"))
        check("AC00009011 IRA billed account -> BLKI (FEE-BR-041)", "BLKI", by.get("AC00009011", {}).get("PR-RESULT"))
        st = invoices(work)
        check("AC00009002 invoice PD", "PD", st.get("AC00009002"))
        check("AC00009011 and AC00009012 invoices stay IS", ("IS", "IS"), (st.get("AC00009011"), st.get("AC00009012")))
        after = balances(work)
        check("payer AC00009001 sweep 50,000.00 - 1,196.71", before["AC00009001"][1] - D("1196.71"),
              after["AC00009001"][1])
        check("billed AC00009002 balance unchanged by the payer step", before["AC00009002"], after["AC00009002"])
        check("AC00009010 not debited (rejected designations)", before["AC00009010"], after["AC00009010"])
        mv = payer_moves(work)
        check("one AFEE movement on the payer, -1,196.71", [("AC00009001", D("-1196.71"))],
              [(x["MV-ACCOUNT-NO"].strip(), D(str(x["MV-AMOUNT"]))) for x in mv if x["MV-TYPE"].strip() == "AFEE"])
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the paying account section", True, has(dec, "PAYING ACCOUNT (FEEB3200)"))
        check("decision report lists AC00009002 paid by payer", True,
              has(dec, "AC00009002", "AC00009001", "1,196.71", "PPAY"))
        check("decision report lists IRA block and missing consent", True,
              has(dec, "AC00009011", "BLKI") and has(dec, "AC00009012", "NOCN"))
        check("decision report summary paid by paying account 1,196.71", True,
              has(dec, "FEES PAID BY PAYING ACCOUNT", "1,196.71"))
        for job in ("JFEEZPYA", "JFEEZPYR"):
            rb = run("job", job, "--bdate", "20260406")
            check(f"backup {job}", True, "MAXCC=000" in rb.stdout + rb.stderr)

        bal_before = balances(work)
        run("job", "JFEEPAYR", "--bdate", "20260406")
        res = results(work)
        check("rerun: payer not debited again (paid invoice DONE)", ["DONE"],
              [d["PR-RESULT"] for d in res if d["PR-ACCOUNT-NO"] == "AC00009002"])
        check("rerun: balances unchanged", bal_before, balances(work))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE PAYING ACCOUNT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
