#!/usr/bin/env python3
"""FEE termination refund scenario test (FEEB2400 / JFEEPROR, sort FEESPROR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture and Q2 billaum feed, JFEEBILL issues
  the Q2 invoices (AC00004417 2,617.81; AC00009011 250.00; AC00009012 62.33).
Advisory accounts closed in Q2 (status CLOSED, closure date = AC-STATUS-DATE):
  AC00004417 closed 2026-05-15 -> 46 of 91 days left -> refund 1,323.29
  AC00009011 closed 2026-06-29 -> 1 day left -> refund 2.75
  AC00009012 closed 2026-06-30 -> no days left -> ZERO
  AC00009001 closed 2026-05-20, no invoice -> NOIV, reject sev 4
  AC00009002 closed but without an advisory schedule -> not considered
Refund invoices: bill type T, negative amount, period closure + 1 .. quarter end.
A rerun writes no new refund (DUP). The FEE daily decision report lists the
refunds (reporting rule). Backup JFEEZPRN of the result file.

Usage: python3 tests/apps/fee/test_feepror.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/fee"))
from test_cshjrnl import check, unload, edit, FAILS  # noqa: E402
import test_feebill as FB  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
PCB = Copybook.load(ROOT / "mainframe/copybooks/FEECPRON.cpy")
PF = ["PN-ACCOUNT-NO", "PN-BUS-DATE", "PN-HOUSEHOLD-ID", "PN-RESULT", "PN-CLOSE-DATE", "PN-Q-DAYS", "PN-DAYS-LEFT",
      "PN-FEE-Q", "PN-REFUND", "PN-SORT-SEQ"]
CLOSE = {"AC00004417": 20260515, "AC00009011": 20260629, "AC00009012": 20260630, "AC00009001": 20260520,
         "AC00009002": 20260501}


FRAME = []


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEPROR.PRORATE(0)")[0])).read_bytes()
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
    return {(cb.get(r, "FI-ACCOUNT-NO").strip(), cb.get(r, "FI-BILL-TYPE").strip()):
            {f: cb.get(r, f) for f in ("FI-AMOUNT", "FI-STATUS", "FI-PERIOD-START", "FI-PERIOD-END", "FI-PERIOD")}
            for r in rs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feepror-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)
        check("Q2 billing runs", True, "JFEEBILL ENDED" in run("job", "JFEEBILL", "--bdate", "20260402").stdout)

        def acct(cb, r):
            a = cb.get(r, "AC-ACCOUNT-NO").strip()
            if a in CLOSE:
                cb.put(r, "AC-STATUS", "CLOSED")
                cb.put(r, "AC-STATUS-DATE", CLOSE[a])
            if a == "AC00009002":
                cb.put(r, "AC-ADV-FEE-SCHED", "")
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)
        rolls = 0
        while run("bdate").stdout.strip() < "20260630" and rolls < 80:
            run("job", "JREFCALR", "--bdate", run("bdate").stdout.strip())
            rolls += 1
        check("business date rolled to 20260630", "20260630", run("bdate").stdout.strip())
        rr = run("job", "JFEEPROR", "--bdate", "20260630")
        check("JFEEPROR ends", True, "JFEEPROR ENDED" in rr.stdout + rr.stderr)
        res = results(work)
        by = {d["PN-ACCOUNT-NO"]: d for d in res}
        print("INFO results", [(d["PN-ACCOUNT-NO"], d["PN-RESULT"], str(d["PN-DAYS-LEFT"]), str(d["PN-REFUND"]))
                               for d in res])
        check("4 closed advisory accounts considered", 4, len(res))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("trailer count 4", b"000000004", FRAME[-1][45:54] if len(FRAME) == 2 else FRAME)
        check("trailer refund hash 1326.04", b"+00000000000132604", FRAME[-1][54:72] if len(FRAME) == 2 else FRAME)
        check("closed account without advisory schedule ignored", False, "AC00009002" in by)
        check("results sorted by sort sequence", [d["PN-SORT-SEQ"] for d in res],
              sorted(d["PN-SORT-SEQ"] for d in res))
        check("AC00004417 refund result REF", "REF", by.get("AC00004417", {}).get("PN-RESULT"))
        check("AC00004417 46 of 91 days left", (46, 91), (int(by["AC00004417"]["PN-DAYS-LEFT"]),
                                                         int(by["AC00004417"]["PN-Q-DAYS"])))
        check("AC00004417 refund 2,617.81 x 46 / 91 = 1,323.29", D("1323.29"), D(str(by["AC00004417"]["PN-REFUND"])))
        check("AC00009011 refund 250.00 x 1 / 91 = 2.75", D("2.75"), D(str(by["AC00009011"]["PN-REFUND"])))
        check("AC00009012 closed on quarter end -> ZERO", "ZERO", by.get("AC00009012", {}).get("PN-RESULT"))
        check("AC00009001 closed without invoice -> NOIV", "NOIV", by.get("AC00009001", {}).get("PN-RESULT"))
        inv = invoices(work)
        check("refund invoice AC00004417 bill type T -1,323.29", D("-1323.29"),
              D(str(inv.get(("AC00004417", "T"), {}).get("FI-AMOUNT", 0))))
        check("refund period starts the day after closure", 20260516,
              int(inv.get(("AC00004417", "T"), {}).get("FI-PERIOD-START", 0)))
        check("refund invoice AC00009011 -2.75", D("-2.75"),
              D(str(inv.get(("AC00009011", "T"), {}).get("FI-AMOUNT", 0))))
        check("no refund invoice for ZERO / NOIV accounts", True,
              ("AC00009012", "T") not in inv and ("AC00009001", "T") not in inv)
        spool = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*")
                        if p.is_file() and "JFEEPROR" in str(p))
        check("reject closed advisory account without invoice", True, "WITHOUT A QUARTER INVOICE" in spool)
        run("job", "JFEEPROR", "--bdate", "20260630")
        by = {d["PN-ACCOUNT-NO"]: d for d in results(work)}
        check("rerun: refunds already issued -> DUP", ("DUP", "DUP"),
              (by["AC00004417"]["PN-RESULT"], by["AC00009011"]["PN-RESULT"]))
        check("rerun: DUP keeps the refund amount", D("1323.29"), D(str(by["AC00004417"]["PN-REFUND"])))
        inv2 = invoices(work)
        check("rerun: still one refund invoice per account", len(inv) , len(inv2))
        run("job", "JFEERDEC", "--bdate", "20260630")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the termination refund section", True, has(dec, "TERMINATION REFUNDS (FEEB2400)"))
        check("decision report lists AC00004417 refund", True, has(dec, "AC00004417", "1,323.29"))
        check("decision report lists NOIV account", True, has(dec, "AC00009001", "NOIV"))
        rb = run("job", "JFEEZPRN", "--bdate", "20260630")
        check("backup JFEEZPRN of the refund result file", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE TERMINATION REFUND SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
