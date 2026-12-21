#!/usr/bin/env python3
"""CLI CAT customer extract scenario test (CLIB5300 / JCLICATX, sort CLISCATX).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Golden seed (bdate 2026-03-16): header, 11 customers (all IND, natural
persons), 9 FDIDs (the house account ERR00001 has no customer), trailer
11 / 9 / 22 / 0. Then:
  CL00003010  created on the business date                 -> action A
  CL00003011  maintained on the business date              -> action U
  CL00003012  DOB cleared                                  -> CLI-BR-002 reject
  CL00003020  TIN hash cleared                             -> CLI-BR-002 reject
  CL00003002  client type XXXX                             -> CLI-BR-002 reject
  CL00003001  type TRST                                    -> customer type E
  AC00009002  client CL99999999 not on CLIMAST             -> CLI-BR-002, no FDID

Usage: python3 tests/apps/cli/test_clicatx.py   (exit 0 = all pass)
"""
from __future__ import annotations
import shutil, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402

OUT = "WCL.CLI.JCLICATX.CATCUST"


def records(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(OUT + "(0)")[0])).read_bytes()
    return [b[i:i + 400].decode("latin-1") for i in range(0, len(b), 400)]


def customers(recs):
    out = {}
    for r in recs:
        if r[1] == "C":
            out[r[2:12]] = {"type": r[12], "ctype": r[13:17].strip(), "last": r[17:47].strip(),
                            "dob": r[77:85], "yob": r[85:89], "tin": r[93:109].strip(),
                            "status": r[185:193].strip(), "fdids": r[197:201], "action": r[201]}
    return out


def fdids(recs):
    return {r[12:22]: {"cust": r[2:12], "type": r[22:24], "status": r[32:40].strip(), "role": r[62:66].strip()}
            for r in recs if r[1] == "A"}


def trailer(recs):
    r = recs[-1]
    return (r[0:2], r[18:26], r[26:34], r[34:42], r[42:50])


def rejects(work):
    cat = Catalog(work)
    try:
        b = Path(cat.path(cat.resolve("WCL.CLI.REJECTS(0)")[0])).read_bytes()
    except Exception:
        return []
    return [b[i:i + 400].decode() for i in range(0, len(b), 400) if b"CLIB5300" in b[i:i + 400]]


def fixture(work):
    cb, recs, save = ksds(work, "WCL.CLI.CLIMAST.KSDS", "CLICCLNT")
    for r in recs:
        c = str(cb.get(r, "CC-CLIENT-ID")).strip()
        if c == "CL00003010":
            cb.put(r, "CC-CREATED-DATE", 20260316)
        elif c == "CL00003011":
            cb.put(r, "CC-LAST-MAINT-DATE", 20260316)
        elif c == "CL00003012":
            cb.put(r, "CC-DOB", 0)
        elif c == "CL00003020":
            cb.put(r, "CC-TAX-ID-HASH", "")
        elif c == "CL00003002":
            cb.put(r, "CC-CLIENT-TYPE", "XXXX")
        elif c == "CL00003001":
            cb.put(r, "CC-CLIENT-TYPE", "TRST")
    save(recs)
    cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    for r in recs:
        if str(cb.get(r, "AC-ACCOUNT-NO")).strip() == "AC00009002":
            cb.put(r, "AC-CLIENT-ID", "CL99999999")
    save(recs)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-clicatx-"))
    try:
        work = tmp / "work"
        run = runner(work, tmp / "inbox")
        check("init", 0, run("init", "--bdate", "20260316").returncode)
        r = run("job", "JCLICATX", "--bdate", "20260316")
        check("golden run MAXCC 0", True, "MAXCC=0000" in r.stdout + r.stderr)
        recs = records(work)
        check("22 records: header + 11 customers + 9 FDIDs + trailer", 22, len(recs))
        check("header first: firm TFSIM001, CATCUST, business date", ("1H", "TFSIM001", "CATCUST", "20260316"),
              (recs[0][0:2], recs[0][2:10], recs[0][10:18].strip(), recs[0][18:26]))
        groups = [r[0] for r in recs]
        check("sorted header, customers, FDIDs, trailer (CLISCATX)", sorted(groups), groups)
        cust = [r[2:12] for r in recs if r[1] == "C"]
        check("customers in customer id order", sorted(cust), cust)
        cu = customers(recs)
        c = cu["CL00002201"]
        check("CL00002201 natural person, DOB 19731104, year 1973, TIN hash", ("N", "IND", "19731104", "1973",
              "H7A1C2201F00D001", "0001", " "),
              (c["type"], c["ctype"], c["dob"], c["yob"], c["tin"], c["fdids"], c["action"]))
        check("clients without accounts have FDID count 0", ("0000", "0000"),
              (cu["CL00003095"]["fdids"], cu["CL00003096"]["fdids"]))
        fd = fdids(recs)
        check("FDID AC00004417 -> customer CL00002201, role OWN", ("CL00002201", "CA", "OPEN", "OWN"),
              tuple(fd["AC00004417"][k] for k in ("cust", "type", "status", "role")))
        check("house account ERR00001 not reported", False, "ERR00001" in fd)
        check("trailer 11 customers, 9 FDIDs, 22 records, 0 rejects",
              ("4T", "00000011", "00000009", "00000022", "00000000"), trailer(recs))
        check("no rejects on the golden seed", 0, len(rejects(work)))

        fixture(work)
        r = run("job", "JCLICATX", "--bdate", "20260316")
        check("changed run MAXCC 4 (severity 4 rejects)", True, "MAXCC=0004" in r.stdout + r.stderr)
        recs = records(work)
        cu = customers(recs)
        check("CL00003010 created today -> action A", "A", cu["CL00003010"]["action"])
        check("CL00003011 maintained today -> action U", "U", cu["CL00003011"]["action"])
        check("CL00003001 trust -> legal entity E, no year of birth", ("E", "TRST"),
              (cu["CL00003001"]["type"], cu["CL00003001"]["ctype"]))
        check("CL00003002 unknown type -> ?", "?", cu["CL00003002"]["type"])
        fd = fdids(recs)
        check("AC00009002 with unknown client not reported", False, "AC00009002" in fd)
        check("trailer 11 customers, 8 FDIDs, 21 records, 4 rejects",
              ("4T", "00000011", "00000008", "00000021", "00000004"), trailer(recs))
        rj = rejects(work)
        for cid, text in (("CL00003012", "DATE OF BIRTH MISSING"), ("CL00003020", "TIN HASH MISSING"),
                          ("CL00003002", "UNKNOWN CLIENT TYPE"), ("AC00009002", "ACCOUNT CLIENT NOT ON CLIMAST")):
            check(f"reject CLI-BR-002 {cid}: {text}", True,
                  any("CLI-BR-002" in x and cid in x and text in x for x in rj))

        r = run("job", "JCLIZCAT", "--bdate", "20260316")
        check("backup JCLIZCAT of the CAT customer file", True, "MAXCC=000" in r.stdout + r.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CLI CAT CUSTOMER EXTRACT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
