#!/usr/bin/env python3
"""FEE refund payment scenario test (FEEB3300 / JFEEFREF, sort FEESRFND).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture and Q2 billaum feed; daily streams bill and collect Q2.
Advisory accounts closed in Q2; JFEEPROR writes termination refund invoices (bill type T, negative,
FEE-BR-031): AC00004417 closed 2026-05-15 -> -1,323.29; AC00009002 closed 2026-05-01 -> -789.04;
AC00009011 closed 2026-06-29 -> -2.75. JFEEFREF credits each refund to the account sweep on the
first business day after it was issued (AFEE movement, positive), refund invoice -> PD.
Then AC00009011 refund and its Q2 bill are set back to IS: the refund is HOLD while the quarter
bill is not paid; once the bill is PD the refund is credited. A rerun credits nothing twice.
The FEE daily decision report lists the refunds (reporting rule). Backup JFEEZRFD.

Usage: python3 tests/apps/fee/test_feerfnd.py   (exit 0 = all pass)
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
RCB = Copybook.load(ROOT / "mainframe/copybooks/FEECRFND.cpy")
RF = ["RF-ACCOUNT-NO", "RF-BILL-TYPE", "RF-INVOICE-ID", "RF-BUS-DATE", "RF-RESULT", "RF-ACCT-STATUS",
      "RF-ORIG-STATUS", "RF-AMOUNT", "RF-REFUND", "RF-SWEEP-AFTER", "RF-MOVE-ID", "RF-SORT-SEQ"]
FRAME: list[bytes] = []
CLOSE = {"AC00004417": 20260515, "AC00009011": 20260629, "AC00009012": 20260630, "AC00009001": 20260520,
         "AC00009002": 20260501}


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEFREF.REFUND(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: RCB.get(r, f) for f in RF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def invoices(work):
    cb, rs = unload(work, "WCL.FEE.INVOICE.KSDS", "FEECINVC")
    return {(cb.get(r, "FI-ACCOUNT-NO").strip(), cb.get(r, "FI-BILL-TYPE").strip()):
            (cb.get(r, "FI-STATUS").strip(), D(str(cb.get(r, "FI-AMOUNT"))), int(cb.get(r, "FI-ISSUE-DATE")))
            for r in rs}


def balances(work):
    cb, rs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-CASH-BAL"))), D(str(cb.get(r, "CB-SWEEP-BAL"))))
            for r in rs}


def refund_moves(work):
    out = []
    for g in sorted((work / "data").glob("WCL.CSH.JFEEFREF.MOVES.G*")):
        out += [x for x in flat_seq(ROOT, work, g.name, "CSHCMOVE")]
    return [x for x in out if x["MV-TYPE"].strip() == "AFEE"]


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feerfnd-"))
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
        check("daily stream 20260402 runs JFEEFREF", True, "JFEEFREF ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        check("no refund due on the billing day", [], results(work))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])

        def cl(cb, r):
            a = cb.get(r, "AC-ACCOUNT-NO").strip()
            if a in CLOSE:
                cb.put(r, "AC-STATUS", "CLOSED")
                cb.put(r, "AC-STATUS-DATE", CLOSE[a])
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", cl)
        check("daily streams 20260403 .. 20260629", 0, run("days", "20260403", "20260629").returncode)
        check("business date 20260630", "20260630", bd())
        run("job", "JFEEPROR", "--bdate", "20260630")
        inv = invoices(work)
        refunds = {k[0]: v for k, v in inv.items() if k[1] == "T"}
        print("INFO refunds", {k: (v[0], str(v[1]), v[2]) for k, v in refunds.items()})
        check("termination refund invoices written", True, len(refunds) >= 2)
        run("job", "JFEEFREF", "--bdate", "20260630")
        res = results(work)
        print("INFO 0630", [(d["RF-ACCOUNT-NO"], d["RF-RESULT"], str(d["RF-REFUND"])) for d in res])
        check("06-30: AC00009011 refund 2.75 credited", [("AC00009011", "RFND", D("2.75"))],
              [(d["RF-ACCOUNT-NO"], d["RF-RESULT"], D(str(d["RF-REFUND"]))) for d in res])
        check("06-30: refund of a closed account", "CLOSED", res[0]["RF-ACCT-STATUS"] if res else "")
        check("06-30: sort sequence byte 1 for RFND", "1", res[0]["RF-SORT-SEQ"] if res else "")
        check("06-30: trailer count 1", b"000000001", FRAME[-1][45:54] if len(FRAME) == 2 else FRAME)
        inv = invoices(work)
        paid_t = {k[0]: v[0] for k, v in inv.items() if k[1] == "T"}
        check("all termination refunds credited (PD)", {"PD"}, set(paid_t.values()))
        mv = refund_moves(work)
        check("06-30 AFEE refund movement +2.75 on AC00009011", [("AC00009011", D("2.75"), "RF2026Q2T000001")],
              [(x["MV-ACCOUNT-NO"].strip(), D(str(x["MV-AMOUNT"])), x["MV-SOURCE-REF"].strip())
               for x in mv if str(x["MV-VALUE-DATE"]).strip() == "20260630"])
        roll = "".join(p.read_text(errors="replace") for p in (work / "spool").glob("*JCSHROLL*") for p in p.glob("*BR020*"))
        check("cash balance roll: no reconciliation break", roll.count("BREAKS "), roll.count("BREAKS 0000000"))
        run("job", "JFEERDEC", "--bdate", "20260630")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the fee refunds section", True, has(dec, "FEE REFUNDS (FEEB3300)"))
        check("decision report lists AC00009011 refund credited", True, has(dec, "AC00009011", "2.75", "RFND"))
        check("decision report summary refunded 2.75", True, has(dec, "FEES REFUNDED TODAY", "2.75"))
        rb = run("job", "JFEEZRFD", "--bdate", "20260630")
        check("backup JFEEZRFD of the refund result file", True, "MAXCC=000" in rb.stdout + rb.stderr)

        def reopen(cb, r):
            if cb.get(r, "FI-ACCOUNT-NO").strip() == "AC00009011" and cb.get(r, "FI-BILL-TYPE").strip() in ("Q", "T"):
                cb.put(r, "FI-STATUS", "IS")
        edit(work, "WCL.FEE.INVOICE.KSDS", "FEECINVC", reopen)
        run("job", "JREFCALR", "--bdate", "20260630")
        check("business date 20260701", "20260701", bd())
        before = balances(work)
        run("job", "JFEEFREF", "--bdate", "20260701")
        res = results(work)
        check("quarter bill not paid -> refund HOLD", [("AC00009011", "HOLD")],
              [(d["RF-ACCOUNT-NO"], d["RF-RESULT"]) for d in res])
        check("HOLD: balance unchanged", before, balances(work))
        check("HOLD: refund invoice stays IS", "IS", invoices(work)[("AC00009011", "T")][0])

        def pay(cb, r):
            if cb.get(r, "FI-ACCOUNT-NO").strip() == "AC00009011" and cb.get(r, "FI-BILL-TYPE").strip() == "Q":
                cb.put(r, "FI-STATUS", "PD")
        edit(work, "WCL.FEE.INVOICE.KSDS", "FEECINVC", pay)
        run("job", "JFEEFREF", "--bdate", "20260701")
        res = results(work)
        check("quarter bill paid -> held refund credited", [("AC00009011", "RFND", D("2.75"))],
              [(d["RF-ACCOUNT-NO"], d["RF-RESULT"], D(str(d["RF-REFUND"]))) for d in res])
        check("sweep credited by 2.75", before["AC00009011"][1] + D("2.75"), balances(work)["AC00009011"][1])
        after = balances(work)
        run("job", "JFEEFREF", "--bdate", "20260701")
        check("rerun: credited refund not paid again", [], results(work))
        check("rerun: balances unchanged", after, balances(work))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE REFUND PAYMENT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
