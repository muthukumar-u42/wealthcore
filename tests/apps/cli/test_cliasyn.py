#!/usr/bin/env python3
"""CLI account-master sync scenario test (CLIB4200 / JCLIASYN).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Reconciling WCL.CLI.ACCOUNT.KSDS with wcl_cli.cli_account both ways:
  a batch-opened (VSAM-only) account is inserted into Postgres
  an SP-opened (PG-only) account is written to VSAM
  a status mismatch is reported as a BREAK (neither side is auto-repaired)
  a rerun is a no-op (no further inserts, the same BREAK is reported, RC 4)

Requires a running local PG (database/postgres/setup.sh) and DATASRC.
Usage: python3 tests/apps/cli/test_cliasyn.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, re, shutil, subprocess, sys, tempfile
from pathlib import Path

import psycopg2

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.inspect import flat_cluster  # noqa: E402
from wcrt.vsam import Vsam  # noqa: E402

FAILS = []
BATCH_ACCT, SP_ACCT, MIS_ACCT = "AC00019991", "AC50009991", "AC00004417"
DATASRC = os.environ.get("DATASRC", "pgsql://localhost:5433/wealthcore")


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<62} expected {str(expected)[:22]:>22}  actual {str(actual)[:44]}")
    if not ok:
        FAILS.append(name)


def luhn8(acct: str) -> str:
    s = 0
    for pos, ch in enumerate(reversed(acct[2:]), start=1):
        v = int(ch) * (2 if pos % 2 == 1 else 1)
        s += v // 10 + v % 10
    return str((10 - s % 10) % 10)


def spool(work, prefix):
    return "".join(p.read_text(errors="replace") for d in sorted((work / "spool").glob(prefix + "*"))
                   for p in sorted(d.glob("*.txt")))


def pg():
    return psycopg2.connect(host="localhost", port=5433, dbname="wealthcore", user="wcl", password="wcl")


def cleanup_pg():
    with pg() as c, c.cursor() as cur:
        cur.execute("DELETE FROM wcl_cli.cli_restriction WHERE account_no IN (%s, %s)",
                    (BATCH_ACCT, SP_ACCT))
        cur.execute("DELETE FROM wcl_cli.cli_account WHERE account_no IN (%s, %s)",
                    (BATCH_ACCT, SP_ACCT))
        c.commit()


def pg_acct(acct):
    with pg() as c, c.cursor() as cur:
        cur.execute("SELECT account_no, client_id, status, primary_advisor_id, fee_schedule_id "
                    "FROM wcl_cli.cli_account WHERE account_no = %s", (acct,))
        row = cur.fetchone()
        cur.execute("SELECT code FROM wcl_cli.cli_restriction WHERE account_no = %s "
                    "AND (eff_to IS NULL OR eff_to >= DATE '2026-03-16') ORDER BY code", (acct,))
        rsts = [r[0].strip() for r in cur.fetchall()]
    return (None if row is None else {
        "account_no": row[0].strip(), "client_id": row[1].strip(), "status": row[2].strip(),
        "advisor": (row[3] or "").strip(), "fee": (row[4] or "").strip(),
    }, rsts)


def fixture_vsam(work):
    """Add a VSAM-only account and force a status mismatch on a seeded one."""
    cat = Catalog(work)
    e = cat.get("WCL.CLI.ACCOUNT.KSDS")
    cb = Copybook.load(ROOT / "mainframe/copybooks/CLICACCT.cpy")
    vs = Vsam(ROOT, work / "tmp")
    (work / "tmp").mkdir(exist_ok=True)
    recs = [bytearray(r) for r in vs.unload(cat.path("WCL.CLI.ACCOUNT.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])]
    src = next(r for r in recs if cb.get(r, "AC-ACCOUNT-NO").strip() == MIS_ACCT)
    cb.put(src, "AC-STATUS", "CLOSING")
    neu = bytearray(src)
    cb.put(neu, "AC-ACCOUNT-NO", BATCH_ACCT)
    cb.put(neu, "AC-CLIENT-ID", "CL00002201")
    cb.put(neu, "AC-ACCT-TYPE", "CA")
    cb.put(neu, "AC-STATUS", "OPEN")
    cb.put(neu, "AC-ACCT-CHECK", int(luhn8(BATCH_ACCT)))
    cb.put(neu, "AC-PRIMARY-ADV", "ADV10001")
    cb.put(neu, "AC-ADV-FEE-SCHED", "EQ-STD-0")
    cb.put(neu, "AC-RST-CODE", "RST-CIP", occ=1)
    cb.put(neu, "AC-RST-EXPIRY", 99991231, occ=1)
    for i in range(2, 6):
        cb.put(neu, "AC-RST-CODE", "", occ=i)
        cb.put(neu, "AC-RST-EXPIRY", 0, occ=i)
    recs.append(neu)
    vs.load([bytes(r) for r in recs], cat.path("WCL.CLI.ACCOUNT.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])


def insert_sp_account():
    d = luhn8(SP_ACCT)
    with pg() as c, c.cursor() as cur:
        cur.execute(
            "INSERT INTO wcl_cli.cli_account "
            "(account_no, client_id, acct_type, status, open_date, lot_method, sweep_flag, "
            " primary_advisor_id, branch, acct_check, fee_schedule_id, run_id) "
            "VALUES (%s, 'CL00002201', 'CA', 'PENDING', DATE '2026-03-16', 'FIFO', 'Y', "
            "        'ADV10001', 'BOS001', %s, NULL, 'TEST-ASYN')",
            (SP_ACCT, d))
        cur.execute(
            "INSERT INTO wcl_cli.cli_restriction "
            "(restriction_id, account_no, code, reason, eff_from, run_id) "
            "VALUES (%s, %s, 'RST-CIP', 'CIP NOT VERIFIED', DATE '2026-03-16', 'TEST-ASYN')",
            (SP_ACCT + "RST-CIP", SP_ACCT))
        c.commit()


def main() -> int:
    cleanup_pg()
    tmp = Path(tempfile.mkdtemp(prefix="wc-cliasyn-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work), DATASRC=DATASRC,
                   DATASRC_USR="wcl", DATASRC_PWD="wcl")

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a],
                                  env=env, cwd=ROOT, capture_output=True, text=True)

        r = run("init", "--bdate", "20260316")
        check("init", 0, r.returncode)
        if r.returncode:
            print(r.stdout[-2000:], r.stderr[-2000:])
            return 1
        fixture_vsam(work)
        insert_sp_account()

        r1 = run("job", "JCLIASYN", "--bdate", "20260316")
        s1 = spool(work, "R260316JCLIASYN")
        if r1.returncode:
            print(r1.stdout[-2000:], r1.stderr[-2000:], s1[-2000:])
        check("first run process status OK (MAXCC 4 is OK)", 0, r1.returncode)
        check("first run MAXCC 4 (differences remain)", True,
              "MAXCC=0004" in r1.stdout and "CLIB4200 RC 0004" in s1)
        check("INS-PG for batch-opened AC00019991", True, "CLIB4200 INS-PG  AC00019991" in s1)
        check("INS-VS for SP-opened AC50009991", True, "CLIB4200 INS-VS  AC50009991" in s1)
        check("STATUS break on AC00004417 (VSAM CLOSING / PG OPEN)", True,
              "CLIB4200 BREAK   AC00004417 STATUS" in s1
              and "VSAM=CLOSING" in s1 and "PG=OPEN" in s1)

        row, rsts = pg_acct(BATCH_ACCT)
        check("batch-opened account now in Postgres", "CL00002201|OPEN|EQ-STD-0|['RST-CIP']",
              None if row is None else f"{row['client_id']}|{row['status']}|{row['fee']}|{rsts}")
        ac = {x["AC-ACCOUNT-NO"].strip(): x for x in flat_cluster(ROOT, work, "WCL.CLI.ACCOUNT.KSDS")}
        sp = ac.get(SP_ACCT, {})
        rst = [str(sp.get(f"AC-RST-CODE({i})", "")).strip() for i in range(1, 6)
               if str(sp.get(f"AC-RST-CODE({i})", "")).strip()]
        check("SP-opened account now in VSAM", "CL00002201|PENDING|['RST-CIP']|" + luhn8(SP_ACCT),
              f"{str(sp.get('AC-CLIENT-ID','')).strip()}|{str(sp.get('AC-STATUS','')).strip()}|{rst}|"
              f"{str(sp.get('AC-ACCT-CHECK','')).strip()}")
        check("mismatch left unrepaired on VSAM", "CLOSING",
              str(ac.get(MIS_ACCT, {}).get("AC-STATUS", "")).strip())
        prow, _ = pg_acct(MIS_ACCT)
        check("mismatch left unrepaired on Postgres", "OPEN",
              None if prow is None else prow["status"])

        # snapshot for the no-op rerun
        ins_pg = s1.count("CLIB4200 INS-PG")
        vsam_n = len(ac)
        row2_before, _ = pg_acct(BATCH_ACCT)

        r2 = run("job", "JCLIASYN", "--bdate", "20260316")
        s2 = spool(work, "R260316JCLIASYN")
        # second spool dir is a later run-id; take only the last job's text
        jobs = sorted((work / "spool").glob("R260316JCLIASYN*"))
        s2 = "".join(p.read_text(errors="replace") for p in sorted(jobs[-1].glob("*.txt"))) if jobs else s2
        check("rerun process status OK", 0, r2.returncode)
        check("rerun MAXCC still 4", True, "MAXCC=0004" in r2.stdout and "CLIB4200 RC 0004" in s2)
        check("rerun inserts nothing", "0|0",
              f"{s2.count('CLIB4200 INS-PG')}|{s2.count('CLIB4200 INS-VS')}")
        check("rerun reports the same STATUS break", True,
              "CLIB4200 BREAK   AC00004417 STATUS" in s2 and s2.count("CLIB4200 BREAK") >= 1)
        ac2 = {x["AC-ACCOUNT-NO"].strip(): x for x in flat_cluster(ROOT, work, "WCL.CLI.ACCOUNT.KSDS")}
        check("rerun does not add VSAM records", vsam_n, len(ac2))
        row2, rsts2 = pg_acct(BATCH_ACCT)
        check("rerun leaves the batch-opened PG row unchanged",
              None if row2_before is None else (row2_before["status"], "RST-CIP"),
              None if row2 is None else (row2["status"], (rsts2 or [None])[0]))
    finally:
        cleanup_pg()
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CLI ASYN SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
