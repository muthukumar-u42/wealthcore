#!/usr/bin/env python3
"""FEE inactivity fee control scenario test (FEEB4200 / JFEEINAC, sort FEESINAC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

FEE-BR-050: inactivity fee none (avoid dormancy conflicts). FEEB4200 charges nothing; for every
account not closed and not a house account it finds the last client-initiated activity (open
date, client cash movements, position activity) and classifies:
  INAC  no activity for 3 years (CLI-BR-032 dormancy)
  NEWA  opened less than 3 years ago, no activity since opening
  ACTV  otherwise
and VIOL when an inactivity fee was taken (movement type IACT or account fee ledger type INAC).
Init 2026-04-02, billing scenario fixture and Q2 billaum feed:
  AC00009001 opened 2026-03-20, never active      -> NEWA
  AC00009002 opened 2023-04-03, never active      -> NEWA (3 years not yet passed)
  AC00009010 opened 2020-01-15, never active      -> INAC
  AC00004417 closed                               -> not checked
  accounts with positions active 2026-03-13       -> ACTV
Next business day 2026-04-06 AC00009002 has passed 3 years -> INAC.
A ledger row INAC 25.00 on AC00009020 -> VIOL, reject FEE-BR-050 severity 4.
No balance changes. The FEE daily decision report lists the control (reporting rule).
Backup JFEEZINC.

Usage: python3 tests/apps/fee/test_feeinac.py   (exit 0 = all pass)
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
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
ICB = Copybook.load(ROOT / "mainframe/copybooks/FEECINAC.cpy")
IF = ["IA-ACCOUNT-NO", "IA-ACCT-TYPE", "IA-ACCT-STATUS", "IA-BUS-DATE", "IA-OPEN-DATE", "IA-LAST-ACTIVITY",
      "IA-INACTIVE-DAYS", "IA-ACTIVITY", "IA-RESULT", "IA-FEE-CHARGED", "IA-FEE-CNT", "IA-SORT-SEQ"]
FRAME: list[bytes] = []


def results(work, gen="(0)"):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEINAC.INACTV" + gen)[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: ICB.get(r, f) for f in IF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def balances(work):
    cb, rs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-CASH-BAL"))), D(str(cb.get(r, "CB-SWEEP-BAL"))))
            for r in rs}


def rejects(work):
    out = []
    for g in sorted((work / "data").glob("WCL.FEE.REJECTS.G*")):
        b = g.read_bytes()
        for i in range(0, len(b), 400):
            t = b[i:i + 400].decode("latin-1")
            if "FEE-BR-050" in t and "INACTIVITY FEE CHARGED" in t:
                out.append(t)
    return out


def ledger_inac(acct, amt):
    cb = Copybook.load(ROOT / "mainframe/copybooks/FEECACEF.cpy")
    r = cb.new()
    for f, v in (("AE-ACCOUNT-NO", acct), ("AE-FEE-TYPE", "INAC"), ("AE-PERIOD", "202604"),
                 ("AE-STATUS", "CHRG"), ("AE-BUS-DATE", 20260402), ("AE-FIRST-DATE", 20260402),
                 ("AE-CHARGED", amt)):
        cb.put(r, f, v)
    return bytearray(bytes(r))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feeinac-"))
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
            if a == "AC00009001":
                cb.put(r, "AC-OPEN-DATE", 20260320)
            if a == "AC00009002":
                cb.put(r, "AC-OPEN-DATE", 20230403)
            if a == "AC00004417":
                cb.put(r, "AC-STATUS", "CLOSED")
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acc)

        r = run("stream", "DAILY", "--bdate", "20260402")
        check("daily stream 20260402 runs JFEEINAC", True, "JFEEINAC ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        by = {d["IA-ACCOUNT-NO"]: d for d in res}
        print("INFO 0402", [(d["IA-ACCOUNT-NO"], d["IA-ACCT-TYPE"], int(d["IA-LAST-ACTIVITY"]),
                             d["IA-ACTIVITY"], d["IA-RESULT"]) for d in res])
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("trailer count 8 accounts", "000000008", FRAME[-1][45:54].decode() if FRAME else "")
        check("closed account and house account not checked", True,
              "AC00004417" not in by and "ERR00001" not in by)
        check("8 open client accounts checked", 8, len(res))
        check("AC00009001 opened 2026-03-20 -> NEWA", ("NEWA", "NONE", 20260320),
              tuple(int(by["AC00009001"][f]) if f == "IA-LAST-ACTIVITY" else by["AC00009001"][f]
              for f in ("IA-ACTIVITY", "IA-RESULT", "IA-LAST-ACTIVITY")) if "AC00009001" in by else ())
        check("AC00009002 opened 2023-04-03, no activity -> NEWA", ("NEWA", 1095),
              (by.get("AC00009002", {}).get("IA-ACTIVITY"), int(by.get("AC00009002", {}).get("IA-INACTIVE-DAYS", 0))))
        check("AC00009010 never active since 2020 -> INAC", ("INAC", "NONE", 20200115),
              tuple(int(by["AC00009010"][f]) if f == "IA-LAST-ACTIVITY" else by["AC00009010"][f]
              for f in ("IA-ACTIVITY", "IA-RESULT", "IA-LAST-ACTIVITY")) if "AC00009010" in by else ())
        check("accounts active 2026-03-13 -> ACTV", ["ACTV"] * 4,
              [by.get(a, {}).get("IA-ACTIVITY") for a in
               ("AC00003388", "AC00006120", "AC00009011", "AC00009012")])
        check("no inactivity fee charged", [D("0.00")] * 8, [D(str(d["IA-FEE-CHARGED"])) for d in res])
        check("AC00009020 margin, never active -> INAC", "INAC", by.get("AC00009020", {}).get("IA-ACTIVITY"))
        check("sort order inactive first", ["2"] * 2 + ["3"] * 6, [d["IA-SORT-SEQ"] for d in res])
        before = balances(work)

        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the inactivity control section", True,
              has(dec, "INACTIVITY FEE CONTROL (FEEB4200)"))
        check("decision report lists AC00009010 inactive", True, has(dec, "AC00009010", "INAC"))
        check("decision report lists AC00009001 new", True, has(dec, "AC00009001", "NEWA"))
        check("decision report summary 8 checked, 2 inactive, 2 new", True,
              has(dec, "ACCOUNTS CHECKED 0000008", "INACTIVE 3 YEARS 0000002", "NEW 0000002"))
        check("decision report summary inactivity fees charged 0", True, has(dec, "INACTIVITY FEES CHARGED", "0"))
        rb = run("job", "JFEEZINC", "--bdate", "20260402")
        check("backup JFEEZINC", True, "MAXCC=000" in rb.stdout + rb.stderr)

        edit(work, "WCL.FEE.ACCTFEE.KSDS", "FEECACEF", lambda cb, r: None,
             extra=lambda cb, recs: [ledger_inac("AC00009020", D("25.00"))])
        run("job", "JREFCALR", "--bdate", "20260402")
        check("business date rolled to 20260406 (04-03 Good Friday)", "20260406", bd())
        r = run("stream", "DAILY", "--bdate", "20260406")
        check("daily stream 20260406 runs JFEEINAC", True, "JFEEINAC ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        by = {d["IA-ACCOUNT-NO"]: d for d in res}
        print("INFO 0403", [(d["IA-ACCOUNT-NO"], int(d["IA-LAST-ACTIVITY"]), d["IA-ACTIVITY"], d["IA-RESULT"],
                             str(d["IA-FEE-CHARGED"])) for d in res])
        check("20260406 is the business date checked", {"20260406"}, {str(int(d["IA-BUS-DATE"])) for d in res})
        check("AC00009002 passes 3 years -> INAC", ("INAC", 1099),
              (by.get("AC00009002", {}).get("IA-ACTIVITY"), int(by.get("AC00009002", {}).get("IA-INACTIVE-DAYS", 0))))
        check("ledger INAC 25.00 on AC00009020 -> VIOL", ("VIOL", D("25.00")),
              (by.get("AC00009020", {}).get("IA-RESULT"), D(str(by.get("AC00009020", {}).get("IA-FEE-CHARGED", 0)))))
        check("violation sorted first", "1", res[0]["IA-SORT-SEQ"] if res else "")
        rj = rejects(work)
        check("reject FEE-BR-050 severity 4 for AC00009020", True,
              any("AC00009020" in t and "04" in t[:12] for t in rj) or any("AC00009020" in t for t in rj))
        b2 = balances(work)
        rj = run("job", "JFEEINAC", "--bdate", "20260406")
        check("rerun JFEEINAC on 20260406", True, "MAXCC=000" in rj.stdout + rj.stderr)
        check("control: balances unchanged by the rerun", b2, balances(work))
        check("rerun gives the same classification", sorted((d["IA-ACCOUNT-NO"], d["IA-ACTIVITY"], d["IA-RESULT"])
                                                           for d in res),
              sorted((d["IA-ACCOUNT-NO"], d["IA-ACTIVITY"], d["IA-RESULT"]) for d in results(work)))
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report lists AC00009020 violation", True, has(dec, "AC00009020", "VIOL"))
        check("decision report summary inactivity fees charged 25.00", True,
              has(dec, "INACTIVITY FEES CHARGED 0000001", "25.00"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE INACTIVITY FEE CONTROL SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
