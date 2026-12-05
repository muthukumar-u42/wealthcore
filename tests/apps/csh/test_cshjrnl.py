#!/usr/bin/env python3
"""CSH cash journal scenario test (CSHB5400 / JCSHJRNL, CSH-BR-034 / 030 / 003).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Fixture after `init` (bus date 2026-03-16): AC00009012 becomes an IRA of CL00002201 (age 52 -> limit
7,000 + 1,000 catch-up), AC00009011 an IRA of CL00003001 (age 61). Day 1 journal.yaml:
  J01 AC00004417 -> IRA AC00009012 6,000 CN 2026   same owner AUTO; 5,000 cash + 1,000 sweep redeemed  PO
  J02 same 2,500 CN 2026                            6,000 + 2,500 > 8,000                               RJ CSH-BR-034
  J03 same 2,000 CP 2025                            prior year before 15 April, own 2025 limit          PO
  J04 AC00004417 -> AC00003388 1,000 no LOA          third party                                         RJ CSH-BR-034
  J05 same with LOA, maker = checker                                                                     RJ CSH-BR-034
  J06 same 1,500 LOA + maker MK01 / checker CK01                                                         PO MKCK
  J07 AC00009001 (RST-OFAC) -> AC00004417 100                                                            RJ CSH-BR-030
  J08 AC00006120 (available 1,000) -> AC00004417 5,000                                                   RJ CSH-BR-030
  J09 IRA AC00009011 (age 61) -> AC00006120 3,000 DN same owner                                          PO
  J10 IRA AC00009011 -> AC00006120 100 without a code                                                    RJ CSH-BR-034
  J11 AC00004417 -> AC00004417                                                                           RJ CSH-BR-003
  J12 AC00004417 -> AC99999999                                                                           RJ CSH-BR-003
Rerun of the same file: every request replayed, nothing moves, MAXCC 0.
Day 2 (2026-03-17): J20 2,000 CN 2026 fills the 8,000 limit exactly (YTD rebuilt from the journal log) PO;
J21 0.01 more -> RJ (room 0.00).
Usage: python3 tests/apps/csh/test_cshjrnl.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.inspect import flat_seq  # noqa: E402
from wcrt.vsam import Vsam  # noqa: E402

FAILS = []
BAL = {"AC00004417": (5000, 60000), "AC00009012": (0, 0), "AC00003388": (0, 0), "AC00006120": (1000, 0),
       "AC00009011": (20000, 0), "AC00009001": (10000, 0)}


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
    recs.sort(key=lambda r: bytes(r[e["keyoff"]:e["keyoff"] + e["keylen"]]))
    vs.load([bytes(r) for r in recs], cat.path(cluster), e["lrecl"], e["keyoff"], e["keylen"])


def unload(work, cluster, cpy):
    cat = Catalog(work)
    e = cat.get(cluster)
    cb = Copybook.load(ROOT / f"mainframe/copybooks/{cpy}.cpy")
    vs = Vsam(ROOT, work / "tmp")
    return cb, list(vs.unload(cat.path(cluster), e["lrecl"], e["keyoff"], e["keylen"]))


def balances(work):
    cb, recs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-CASH-BAL"))), D(str(cb.get(r, "CB-SWEEP-BAL"))))
            for r in recs}


def fixture(work):
    def bal(cb, r):
        a = cb.get(r, "CB-ACCOUNT-NO").strip()
        if a in BAL:
            cb.put(r, "CB-CASH-BAL", BAL[a][0])
            cb.put(r, "CB-SWEEP-BAL", BAL[a][1])
            cb.put(r, "CB-PENDING-DEBIT", 0)

    def missing(cb, recs):
        have = {cb.get(r, "CB-ACCOUNT-NO").strip() for r in recs}
        out = []
        for a, (c, s) in BAL.items():
            if a not in have:
                g = bytearray(cb.new())
                cb.put(g, "CB-ACCOUNT-NO", a)
                for f in ("CB-CASH-BAL", "CB-SWEEP-BAL", "CB-MARGIN-DEBIT", "CB-SHORT-BAL", "CB-PENDING-CREDIT",
                          "CB-PENDING-DEBIT"):
                    cb.put(g, f, 0)
                cb.put(g, "CB-LAST-MOVE-DATE", 0)
                cb.put(g, "CB-CASH-BAL", c)
                cb.put(g, "CB-SWEEP-BAL", s)
                out.append(g)
        return out
    edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal, missing)

    def acct(cb, r):
        a = cb.get(r, "AC-ACCOUNT-NO").strip()
        if a == "AC00009012":
            cb.put(r, "AC-CLIENT-ID", "CL00002201")
            cb.put(r, "AC-ACCT-TYPE", "IR")
            cb.put(r, "AC-CLIENT-AGE", 52)
        if a == "AC00009011":
            cb.put(r, "AC-CLIENT-ID", "CL00003001")
            cb.put(r, "AC-ACCT-TYPE", "IR")
            cb.put(r, "AC-CLIENT-AGE", 61)
        if a == "AC00006120":
            cb.put(r, "AC-CLIENT-AGE", 61)
    edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)


def feed(inbox, bdate, recs):
    d = inbox / bdate
    d.mkdir(parents=True, exist_ok=True)
    doc = {"file_id": "JOURNAL", "copybook": "CSHCJRNL", "bus_date": int(bdate),
           "record_type": {"field": "JR-REC-TYPE", "value": "JR"}, "hash_field": "JR-AMOUNT",
           "key_field": "JR-REQUEST-ID", "records": recs}
    (d / "journal.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))


def J(rid, frm, to, amt, code="", year=0, loa="", maker="", checker=""):
    return {"JR-REQUEST-ID": rid, "JR-FROM-ACCT": frm, "JR-TO-ACCT": to, "JR-AMOUNT": amt, "JR-IRA-CODE": code,
            "JR-TAX-YEAR": year, "JR-LOA-REF": loa, "JR-MAKER": maker, "JR-CHECKER": checker,
            "JR-MEMO": "SCENARIO " + rid}


DAY1 = [J("JR2603160001", "AC00004417", "AC00009012", 6000, "CN", 2026),
        J("JR2603160002", "AC00004417", "AC00009012", 2500, "CN", 2026),
        J("JR2603160003", "AC00004417", "AC00009012", 2000, "CP", 2025),
        J("JR2603160004", "AC00004417", "AC00003388", 1000),
        J("JR2603160005", "AC00004417", "AC00003388", 1000, loa="LOA-0005", maker="MK01", checker="MK01"),
        J("JR2603160006", "AC00004417", "AC00003388", 1500, loa="LOA-0006", maker="MK01", checker="CK01"),
        J("JR2603160007", "AC00009001", "AC00004417", 100),
        J("JR2603160008", "AC00006120", "AC00004417", 5000, loa="LOA-0008", maker="MK01", checker="CK01"),
        J("JR2603160009", "AC00009011", "AC00006120", 3000, "DN"),
        J("JR2603160010", "AC00009011", "AC00006120", 100),
        J("JR2603160011", "AC00004417", "AC00004417", 10),
        J("JR2603160012", "AC00004417", "AC99999999", 10)]
DAY2 = [J("JR2603170020", "AC00004417", "AC00009012", 2000, "CN", 2026),
        J("JR2603170021", "AC00004417", "AC00009012", 0.01, "CN", 2026)]


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshjrnl-"))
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
        r = run("job", "JCSHJRNL", "--bdate", "20260316")
        check("day 1 MAXCC 4 (rejected requests)", True, "MAXCC=0004" in r.stdout)
        sp = "".join(p.read_text(errors="replace") for d in (work / "spool").glob("*JCSHJRNL*") for p in d.glob("*.txt"))
        res = {}
        for line in sp.splitlines():
            if line.startswith("CSHB5400 RESULT "):
                f = line.split()
                res[f[2]] = f[3] + ("/" + f[4] if f[3] in ("REJECTED", "POSTED") else "")
        exp = {"JR2603160001": "POSTED/AUTO", "JR2603160002": "REJECTED/CSH-BR-034",
               "JR2603160003": "POSTED/AUTO", "JR2603160004": "REJECTED/CSH-BR-034",
               "JR2603160005": "REJECTED/CSH-BR-034", "JR2603160006": "POSTED/MKCK",
               "JR2603160007": "REJECTED/CSH-BR-030", "JR2603160008": "REJECTED/CSH-BR-030",
               "JR2603160009": "POSTED/AUTO", "JR2603160010": "REJECTED/CSH-BR-034",
               "JR2603160011": "REJECTED/CSH-BR-003", "JR2603160012": "REJECTED/CSH-BR-003"}
        for k, v in exp.items():
            check(f"{k} {v}", v, res.get(k))
        check("J02 message shows 2,000 room left", True, "ROOM LEFT" in sp and "2000.00" in sp)
        check("J07 blocked by RST-OFAC", True, "RST-OFAC" in sp)
        b = balances(work)
        check("AC00004417 cash 0 / sweep 55,500 (cash first, then sweep)", (D("0.00"), D("55500.00")), b["AC00004417"])
        check("IRA AC00009012 credited 8,000", (D("8000.00"), D("0.00")), b["AC00009012"])
        check("AC00003388 credited 1,500", (D("1500.00"), D("0.00")), b["AC00003388"])
        check("AC00006120 1,000 + 3,000 distribution", (D("4000.00"), D("0.00")), b["AC00006120"])
        check("IRA AC00009011 20,000 - 3,000", (D("17000.00"), D("0.00")), b["AC00009011"])
        check("AC00009001 restricted: untouched", (D("10000.00"), D("0.00")), b["AC00009001"])
        mv = flat_seq(ROOT, work, "WCL.CSH.JCSHJRNL.MOVES(0)", "CSHCMOVE", skip_hdr_trl=True)
        check("8 movements (4 journals x 2 legs), net zero", "8|0.00",
              f"{len(mv)}|{sum(D(str(x['MV-AMOUNT'])) for x in mv)}")
        j1 = [x for x in mv if x["MV-SOURCE-REF"].strip() == "JNL JR2603160001"]
        check("J01 debit leg redeems 1,000 sweep", "JNLD|-6000.00|1000.00",
              "|".join(str(v) for v in (j1[0]["MV-TYPE"], D(str(j1[0]["MV-AMOUNT"])), D(str(j1[0]["MV-SWEEP-REDEEM"])))))
        cb, logs = unload(work, "WCL.CSH.JOURNAL.KSDS", "CSHCJLOG")
        st = {cb.get(r, "JL-REQUEST-ID").strip(): cb.get(r, "JL-STATUS") for r in logs}
        check("journal log has all 12 (4 PO / 8 RJ)", "12|4|8",
              f"{len(st)}|{sum(1 for v in st.values() if v == 'PO')}|{sum(1 for v in st.values() if v == 'RJ')}")
        r2 = run("job", "JCSHJRNL", "--bdate", "20260316")
        check("rerun MAXCC 0 (all replayed)", True, "MAXCC=0000" in r2.stdout)
        check("rerun leaves balances unchanged", b, balances(work))
        check("rerun writes no movements", 0,
              len(flat_seq(ROOT, work, "WCL.CSH.JCSHJRNL.MOVES(0)", "CSHCMOVE", skip_hdr_trl=True)))
        check("date roll to 2026-03-17", 0, run("job", "JREFCALR", "--bdate", "20260316").returncode)
        r3 = run("job", "JCSHJRNL", "--bdate", "20260317")
        check("day 2 MAXCC 4", True, "MAXCC=0004" in r3.stdout)
        sp3 = "".join(p.read_text(errors="replace") for d in (work / "spool").glob("*260317JCSHJRNL*")
                      for p in d.glob("*.txt"))
        res3 = {f[2]: f[3:5] for f in (ln.split() for ln in sp3.splitlines()) if f[:2] == ["CSHB5400", "RESULT"]}
        check("J20 fills the 8,000 limit (YTD from log)", ["POSTED", "AUTO"], res3.get("JR2603170020"))
        check("J21 over the limit, room 0.00", True, res3.get("JR2603170021") == ["REJECTED", "CSH-BR-034"]
              and "ROOM LEFT             0.00" in sp3)
        check("IRA AC00009012 at 10,000 (8,000 CN 2026 + 2,000 CP 2025)", D("10000.00"), balances(work)["AC00009012"][0])
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH JOURNAL SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
