#!/usr/bin/env python3
"""CSH beneficiary OFAC re-screen scenario test (CSHB5600 / JCSHOFAC, sort CSHSOFCR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Mirror WCL.CLI.BENEF.KSDS loaded with:
  AC00003388B01 JANE Q PUBLIC          P  -> CLR
  AC00004417B01 BORIS KALENTYEV        P  exact watch list name -> HIT (JW)
  AC00004417B02 BORIS KALENTYEVV       K  near name             -> HIT (JW)
  AC00003388B02 HELIOS MARITIME TRADING P entity               -> HIT
  AC00006120B01 LEILA MARCHAND         P  list entry inactive   -> CLR
  AC00009001B01 IVAN Q DRAKOVIC        P  account RST-OFAC      -> HIT RSTOFAC
  AC00003388B03 MIRKO VASHENKO         K  REMOVED               -> not screened
  AC99999999B01 SOME BODY              P  account not on CLI    -> reject CSH-BR-003
Day 2: the day-1 hit is RVW (still open, sev 2); rerun keeps the first hit date.
DB2 refresh (DATASRC set): CLI_BENEFICIARY rows replace the mirror, a row gone
from DB2 is deleted, screen history is kept.

Usage: python3 tests/apps/csh/test_cshofac.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

import psycopg2

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, edit, unload, FAILS  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
DATASRC = "pgsql://localhost:5433/wealthcore"


def B(bid, acct, tier, name, rel="SPOUSE", dob=0, share="50.00", status="ACTIVE"):
    return dict(bid=bid, acct=acct, tier=tier, name=name, rel=rel, dob=dob, share=share, status=status)


BENEF = [B("AC00003388B01", "AC00003388", "P", "JANE Q PUBLIC", dob=19800101),
         B("AC00004417B01", "AC00004417", "P", "BORIS KALENTYEV", dob=19610304),
         B("AC00004417B02", "AC00004417", "K", "BORIS KALENTYEVV", "CHILD"),
         B("AC00003388B02", "AC00003388", "P", "HELIOS MARITIME TRADING", "TRUST"),
         B("AC00006120B01", "AC00006120", "P", "LEILA MARCHAND", dob=19830707),
         B("AC00009001B01", "AC00009001", "P", "IVAN Q DRAKOVIC", dob=19720412),
         B("AC00003388B03", "AC00003388", "K", "MIRKO VASHENKO", "CHILD", status="REMOVED"),
         B("AC99999999B01", "AC99999999", "P", "SOME BODY", "OTHER")]


def load_benef(work, rows):
    def extra(cb, recs):
        out = []
        for b in rows:
            r = cb.new()
            cb.put(r, "BN-BENEF-ID", b["bid"])
            cb.put(r, "BN-ACCOUNT-NO", b["acct"])
            cb.put(r, "BN-TIER", b["tier"])
            cb.put(r, "BN-NAME", b["name"])
            cb.put(r, "BN-RELATION", b["rel"])
            cb.put(r, "BN-DOB", b["dob"])
            cb.put(r, "BN-SHARE", D(b["share"]))
            cb.put(r, "BN-STATUS", b["status"])
            cb.put(r, "BN-ADDED-ON", 20260301)
            out.append(r)
        return out
    edit(work, "WCL.CLI.BENEF.KSDS", "CLICBENF", lambda cb, r: None, extra)


def mirror(work):
    cb, recs = unload(work, "WCL.CLI.BENEF.KSDS", "CLICBENF")
    return {cb.get(r, "BN-BENEF-ID").strip(): dict(
        res=str(cb.get(r, "BN-SCREEN-RES")).strip(), entry=str(cb.get(r, "BN-WATCH-ENTRY")).strip(),
        hit=int(cb.get(r, "BN-HIT-DATE")), scr=int(cb.get(r, "BN-SCREEN-DATE")),
        status=str(cb.get(r, "BN-STATUS")).strip(), name=str(cb.get(r, "BN-NAME")).strip()) for r in recs}


def results(work, gen="(0)"):
    from wcrt.copybook import Copybook
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(f"WCL.CSH.JCSHOFAC.OFACRES{gen}")[0])).read_bytes()
    cb = Copybook.load(ROOT / "mainframe/copybooks/CSHCOFAC.cpy")
    out = []
    for i in range(0, len(b), 200):
        r = b[i:i + 200]
        out.append(dict(id=str(cb.get(r, "OF-BENEF-ID")).strip(), res=str(cb.get(r, "OF-RESULT")).strip(),
                        entry=str(cb.get(r, "OF-WATCH-ENTRY")).strip(),
                        match=str(cb.get(r, "OF-MATCH-TYPE")).strip(),
                        action=str(cb.get(r, "OF-ACCT-ACTION")).strip(),
                        client=str(cb.get(r, "OF-CLIENT-ID")).strip()))
    return out


def spool(work, job="JCSHOFAC"):
    return "".join(p.read_text(errors="replace") for d in (work / "spool").glob(f"*{job}*")
                   for p in d.glob("*.txt"))


def pg():
    return psycopg2.connect(host="localhost", port=5433, dbname="wealthcore", user="wcl", password="wcl")


def pg_rows(rows):
    import json
    with pg() as c, c.cursor() as cur:
        cur.execute("DELETE FROM wcl_cli.cli_beneficiary WHERE beneficiary_id LIKE 'AC0000%B__' "
                    "OR beneficiary_id LIKE 'AC9999%B__'")
        for b in rows:
            dob = None
            if b["dob"]:
                s = str(b["dob"])
                dob = f"{s[0:4]}-{s[4:6]}-{s[6:8]}"
            payload = {"account_no": b["acct"], "tier": b["tier"], "name": b["name"], "relation": b["rel"],
                       "dob": dob, "share": float(b["share"]), "status": b["status"], "added_on": "2026-03-01"}
            cur.execute("INSERT INTO wcl_cli.cli_beneficiary (beneficiary_id, payload) VALUES (%s, %s)",
                        (b["bid"], json.dumps(payload)))


def pg_clean():
    with pg() as c, c.cursor() as cur:
        cur.execute("DELETE FROM wcl_cli.cli_beneficiary WHERE beneficiary_id LIKE 'AC0000%B__' "
                    "OR beneficiary_id LIKE 'AC9999%B__'")


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshofac-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        env.pop("DATASRC", None)

        def run(*a, db=False):
            e = dict(env)
            if db:
                e.update(DATASRC=DATASRC, DATASRC_USR="wcl", DATASRC_PWD="wcl")
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=e, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        load_benef(work, BENEF)
        r = run("job", "JCSHOFAC", "--bdate", "20260316")
        o = r.stdout + r.stderr
        check("day 1 MAXCC 4 (new hits)", True, "MAXCC=0004" in o)
        res = results(work)
        byid = {x["id"]: x for x in res}
        check("7 active beneficiaries screened (removed one skipped)", 7, len(res))
        check("results sorted hits first", ["HIT", "HIT", "HIT", "HIT"], [x["res"] for x in res[:4]])
        check("JANE Q PUBLIC clear", "CLR", byid.get("AC00003388B01", {}).get("res"))
        check("BORIS KALENTYEV exact -> HIT WL00000001", ("HIT", "WL00000001", "JW"),
              tuple(byid.get("AC00004417B01", {}).get(k) for k in ("res", "entry", "match")))
        check("BORIS KALENTYEVV near name -> HIT WL00000001", ("HIT", "WL00000001"),
              tuple(byid.get("AC00004417B02", {}).get(k) for k in ("res", "entry")))
        check("HELIOS MARITIME TRADING entity -> HIT WL00000005", ("HIT", "WL00000005"),
              tuple(byid.get("AC00003388B02", {}).get(k) for k in ("res", "entry")))
        check("LEILA MARCHAND (inactive list entry) -> CLR", "CLR", byid.get("AC00006120B01", {}).get("res"))
        check("IVAN Q DRAKOVIC on RST-OFAC account -> HIT, action RSTOFAC", ("HIT", "RSTOFAC"),
              tuple(byid.get("AC00009001B01", {}).get(k) for k in ("res", "action")))
        check("removed MIRKO VASHENKO not screened", False, "AC00003388B03" in byid)
        check("unknown account screened and rejected", True, "AC99999999B01" in byid)
        sp = spool(work)
        check("reject: beneficiary account not on CLI", True, "BENEFICIARY ACCOUNT NOT ON CLI.ACCOUNT" in sp)
        m = mirror(work)
        check("mirror keeps hit entry and first hit date", ("HIT", "WL00000001", 20260316),
              tuple(m["AC00004417B01"][k] for k in ("res", "entry", "hit")))
        check("mirror: removed beneficiary untouched", "", m["AC00003388B03"]["res"])

        run("job", "JCSHRDEC", "--bdate", "20260316")
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("decision report: OFAC section", True, has(lines, "BENEFICIARY OFAC RE-SCREEN (CSHB5600)"))
        check("decision report: hit listed", True, has(lines, "AC00004417B01", "BORIS KALENTYEV", "HIT", "WL00000001"))
        check("decision report: new hits 4", True, has(lines, "BENEFICIARIES CLEAR", "NEW HITS", "4"))

        # day 2: hits already reported stay open (RVW)
        r = run("days", "20260317", "20260317")
        res = {x["id"]: x for x in results(work)}
        check("day 2: earlier hit still open -> RVW", "RVW", res.get("AC00004417B01", {}).get("res"))
        check("day 2: clear stays clear", "CLR", res.get("AC00003388B01", {}).get("res"))
        m = mirror(work)
        check("day 2: first hit date kept", (20260316, 20260317),
              (m["AC00004417B01"]["hit"], m["AC00004417B01"]["scr"]))
        run("job", "JCSHRDEC", "--bdate", "20260317")
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("decision report day 2: open hit listed", True, has(lines, "AC00004417B01", "RVW"))

        # DB2 refresh
        rows = [dict(b) for b in BENEF if b["bid"] != "AC00003388B02"]
        rows.append(B("AC00006120B02", "AC00006120", "K", "MIRKO VASHENKO", "SIBLING", dob=19681230))
        for b in rows:
            if b["bid"] == "AC00003388B01":
                b["name"] = "JANE Q PUBLIC-SMITH"
        pg_rows(rows)
        r = run("job", "JCSHOFAC", "--bdate", "20260318", db=True)
        m = mirror(work)
        check("DB2 refresh: row gone from DB2 deleted from mirror", False, "AC00003388B02" in m)
        check("DB2 refresh: new DB2 beneficiary added", "MIRKO VASHENKO", m.get("AC00006120B02", {}).get("name"))
        check("DB2 refresh: changed name updated", "JANE Q PUBLIC-SMITH", m["AC00003388B01"]["name"])
        check("DB2 refresh: screen history kept", ("RVW", 20260316),
              (m["AC00004417B01"]["res"], m["AC00004417B01"]["hit"]))
        res = {x["id"]: x for x in results(work)}
        check("DB2 refresh: new beneficiary MIRKO VASHENKO -> HIT (token/JW)", "HIT",
              res.get("AC00006120B02", {}).get("res"))
        check("DB2 refresh: deleted beneficiary not in results", False, "AC00003388B02" in res)
        pg_clean()
        rb = run("job", "JCLIZBEN", "--bdate", "20260318")
        check("backup JCLIZBEN of the beneficiary mirror", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        try:
            pg_clean()
        except Exception:
            pass
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH BENEFICIARY OFAC SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
