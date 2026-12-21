#!/usr/bin/env python3
"""CSH check issue scenario test (CSHB5300 / JCSHCHEK, sort CSHSCHKR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Fixture: AC00009012 is an IRA (age 52), AC00009011 an IRA (age 61),
AC00009002 carries AML rating HIGH. Day 1 checks.yaml (bdate 2026-03-16):
  01 AC00003388 owner 1,000.00 (cash 5,000.00)          -> issued OWNR
  02 AC00004417 owner 10,000.00 (sweep 60,000.00)       -> issued, sweep redeemed
  03 AC00004417 third party, no LOA                     -> CSH-BR-032
  04 AC00004417 third party, maker = checker            -> CSH-BR-032
  05 AC00004417 third party, LOA + maker/checker        -> issued MKCK
  06 AC00009001 owner (RST-OFAC)                        -> CSH-BR-030
  07 AC00003388 amount 0                                -> CSH-BR-003
  08 AC99999999 unknown account                         -> CSH-BR-003
  09 AC00003388 no payee name                           -> CSH-BR-003
  10 AC00009020 100.00 (margin debit, nothing available)-> CSH-BR-030
  11 AC00009012 IRA DN before age 60                    -> CSH-BR-034
  12 AC00009011 IRA DN age 61, 1,000.00                 -> issued
  13 AC00009002 third party HIGH AML, no AML review     -> CSH-BR-032
  14 AC00009002 third party HIGH AML, AML review Y      -> issued MKCK
  15 AC00003388 delivery X                              -> CSH-BR-003
Day 2: 01 replayed, one new owner check.

Usage: python3 tests/apps/csh/test_cshchek.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, edit, unload, balances, FAILS  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()


def fixture(work):
    def acct(cb, r):
        a = cb.get(r, "AC-ACCOUNT-NO").strip()
        if a == "AC00009012":
            cb.put(r, "AC-ACCT-TYPE", "IR")
            cb.put(r, "AC-CLIENT-AGE", 52)
        if a == "AC00009011":
            cb.put(r, "AC-ACCT-TYPE", "IR")
            cb.put(r, "AC-CLIENT-AGE", 61)
        if a == "AC00009002":
            cb.put(r, "AC-AML-RATING", "HIGH")
    edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)


def feed(inbox, bdate, recs):
    d = inbox / bdate
    d.mkdir(parents=True, exist_ok=True)
    doc = {"file_id": "CHECKS", "copybook": "CSHCCHEK", "bus_date": int(bdate),
           "record_type": {"field": "CR-REC-TYPE", "value": "CR"}, "hash_field": "CR-AMOUNT",
           "key_field": "CR-REQUEST-ID", "records": recs}
    (d / "checks.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))


def C(rid, acct, amt, payee="OWNER NAME", ptype="O", dlv="M", ira="", loa="", aml="", maker="", checker=""):
    return {"CR-REQUEST-ID": rid, "CR-ACCOUNT-NO": acct, "CR-AMOUNT": amt, "CR-PAYEE-NAME": payee,
            "CR-PAYEE-TYPE": ptype, "CR-DELIVERY": dlv, "CR-IRA-CODE": ira, "CR-LOA-REF": loa,
            "CR-AML-REVIEW": aml, "CR-MAKER": maker, "CR-CHECKER": checker, "CR-MEMO": "SCENARIO " + rid}


DAY1 = [C("CK2603160001", "AC00003388", 1000),
        C("CK2603160002", "AC00004417", 10000),
        C("CK2603160003", "AC00004417", 500, "THIRD PARTY LLC", "T"),
        C("CK2603160004", "AC00004417", 500, "THIRD PARTY LLC", "T", loa="LOA-0004", maker="MK01", checker="MK01"),
        C("CK2603160005", "AC00004417", 2500, "THIRD PARTY LLC", "T", loa="LOA-0005", maker="MK01", checker="CK01"),
        C("CK2603160006", "AC00009001", 100),
        C("CK2603160007", "AC00003388", 0),
        C("CK2603160008", "AC99999999", 100),
        C("CK2603160009", "AC00003388", 100, ""),
        C("CK2603160010", "AC00009020", 100),
        C("CK2603160011", "AC00009012", 100, ira="DN"),
        C("CK2603160012", "AC00009011", 1000, ira="DN"),
        C("CK2603160013", "AC00009002", 300, "THIRD PARTY LLC", "T", loa="LOA-0013", maker="MK01", checker="CK01"),
        C("CK2603160014", "AC00009002", 300, "THIRD PARTY LLC", "T", loa="LOA-0014", maker="MK01", checker="CK01",
          aml="Y"),
        C("CK2603160015", "AC00003388", 100, dlv="X")]
DAY2 = [C("CK2603160001", "AC00003388", 1000),
        C("CK2603170002", "AC00003388", 250)]


def results(work, job="JCSHCHEK"):
    sp = "".join(p.read_text(errors="replace") for d in (work / "spool").glob(f"*{job}*") for p in d.glob("*.txt"))
    res = {}
    for line in sp.splitlines():
        if "CSHB5300 RESULT " in line:
            f = line.split("CSHB5300 RESULT ")[1].split()
            res[f[0]] = f[1] + ("/" + f[3] if f[1] == "ISSUED" else "/" + f[2])
    return res


def register(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.CSH.JCSHCHEK.CHKREG(0)")[0])).read_bytes()
    out = []
    for i in range(0, len(b), 200):
        r = b[i:i + 200]
        out.append((r[0:10].decode(), r[10:20].decode(), r[78:79].decode(), r[81:85].decode()))
    return out


def checklog(work):
    cb, recs = unload(work, "WCL.CSH.CHECKS.KSDS", "CSHCCHKLOG")
    return {cb.get(r, "CK-REQUEST-ID").strip(): (cb.get(r, "CK-STATUS").strip(), int(cb.get(r, "CK-CHECK-NO")))
            for r in recs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshchek-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        fixture(work)
        feed(inbox, "20260316", DAY1)
        feed(inbox, "20260317", DAY2)
        before = balances(work)
        r = run("job", "JCSHCHEK", "--bdate", "20260316")
        o = r.stdout + r.stderr
        check("day 1 MAXCC 4 (rejected requests)", True, "MAXCC=0004" in o)
        res = results(work)
        exp = {"CK2603160001": "ISSUED/OWNR", "CK2603160002": "ISSUED/OWNR",
               "CK2603160003": "REJECTED/CSH-BR-032", "CK2603160004": "REJECTED/CSH-BR-032",
               "CK2603160005": "ISSUED/MKCK", "CK2603160006": "REJECTED/CSH-BR-030",
               "CK2603160007": "REJECTED/CSH-BR-003", "CK2603160008": "REJECTED/CSH-BR-003",
               "CK2603160009": "REJECTED/CSH-BR-003", "CK2603160010": "REJECTED/CSH-BR-030",
               "CK2603160011": "REJECTED/CSH-BR-034", "CK2603160012": "ISSUED/OWNR",
               "CK2603160013": "REJECTED/CSH-BR-032", "CK2603160014": "ISSUED/MKCK",
               "CK2603160015": "REJECTED/CSH-BR-003"}
        for k, v in exp.items():
            check(f"{k} {v}", v, res.get(k))
        after = balances(work)
        check("AC00003388 cash 5,000.00 - 1,000.00", (D("4000.00"), before["AC00003388"][1]), after["AC00003388"])
        check("AC00004417 sweep 60,000.00 - 12,500.00 (cash first, then sweep)",
              (before["AC00004417"][0], D("47500.00")), after["AC00004417"])
        check("AC00009001 OFAC blocked: balance unchanged", before["AC00009001"], after["AC00009001"])
        reg = register(work)
        check("register: 5 issued checks in check number order", (5, sorted(x[0] for x in reg)),
              (len(reg), [x[0] for x in reg]))
        check("register accounts", ["AC00003388", "AC00004417", "AC00004417", "AC00009002", "AC00009011"],
              sorted(x[1] for x in reg))
        log = checklog(work)
        check("check log: 15 requests logged", 15, len(log))
        check("check log: rejected request RJ, no check number", ("RJ", 0), log.get("CK2603160003"))
        check("check log: issued request IS with a check number", ("IS", True),
              (log.get("CK2603160001", ("", 0))[0], log.get("CK2603160001", ("", 0))[1] > 0))

        r = run("days", "20260317", "20260317")
        res = results(work)
        check("day 2 replay of CK2603160001 skipped", "REPLAY/IS", res.get("CK2603160001"))
        after2 = balances(work)
        # overnight the free cash is swept, so compare cash + sweep
        check("day 2 new check 250.00 from AC00003388 (cash + sweep)", D("3750.00"),
              after2["AC00003388"][0] + after2["AC00003388"][1])
        reg = register(work)
        check("day 2 register: 1 check", 1, len(reg))
        check("check log: 16 requests logged", 16, len(checklog(work)))
        run("job", "JCSHRTRN", "--bdate", "20260317")
        _, lines = report(work, "WCL.CSH.JCSHRTRN.TRNRPT")
        check("transaction report: day 2 CHKD movement", True,
              has(lines, "AC00003388", "CHKD", "-250.00", "CK2603170002"))
        run("job", "JCSHRDEC", "--bdate", "20260317")
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("decision report: day 2 check issued to owner", True,
              has(lines, "CK2603170002", "AC00003388", "ISSUED TO OWNER"))
        check("decision report: check summary", True, has(lines, "CHECKS ISSUED TO OWNER", "1"))
        r = run("job", "JCSHZCHK", "--bdate", "20260317")
        check("backup JCSHZCHK of the check log", True, "MAXCC=000" in r.stdout + r.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH CHECK ISSUE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
