#!/usr/bin/env python3
"""CSH online screens on wc-cicssim.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  menu CS00 (CSHO0000): six options, account / wire id context, unknown selection, not-installed
        targets reported, PF3 ends the session.
  balance inquiry CS03 (CSHO0300 over CSHSP001 / CSHSP002): buckets, available cash, available to
        withdraw; as-of date, no balance before the first date, bad date, unknown account; PF3 menu.
  wire entry CS01 (CSHO0100) and wire verify CS02 (CSHO0200 over CSHSP003): edits, expected call-back /
        checkers, create, no duplicate on PF5 again or re-send, changed wire -> new request, rejects.
  activity browse CS04 (CSHO0400): movements newest first, 10 per page, PF7/PF8, type and date
        filters, PF4 clears, totals, PF2 balance inquiry, PF3 back.
Usage: python3 tests/apps/csh/test_cshonl.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime" / "cicssim"))
USER = "CSHTST01"
FAILS: list[str] = []
ACCT = "AC00004417"


def check(name, exp, got):
    ok = exp == got
    print(f"{'PASS' if ok else 'FAIL'} {name}" + ("" if ok else f": expected {exp!r} got {got!r}"))
    if not ok:
        FAILS.append(name)


def psql(sql: str) -> str:
    env = dict(os.environ, PGPASSWORD="wcl")
    return subprocess.run(["psql", "-h", "localhost", "-p", "5433", "-U", "wcl", "wealthcore", "-Atc", sql],
                          capture_output=True, text=True, env=env, check=True).stdout.strip()


MOVES = [("DEP", 25000, "CSH", "ACH0001", "POSTED"), ("BUY", -12345.67, "TRD", "TRD000123", "POSTED"),
         ("DIV", 312.44, "CPA", "DIV-AAPL", "POSTED"), ("WIRE", -5000, "CSH", "WR0001", "POSTED"),
         ("FEE", -250, "FEE", "FEE202602", "POSTED"), ("JNLC", 1000, "CSH", "JNL0001", "POSTED"),
         ("SELL", 8765.43, "TRD", "TRD000124", "PENDING"), ("INT", 12.5, "CSH", "INT202602", "POSTED"),
         ("DEP", 4000, "CSH", "ACH0002", "POSTED"), ("BUY", -999.99, "TRD", "TRD000125", "POSTED"),
         ("SWEEP", -1500, "CSH", "SWP0001", "POSTED"), ("DEP", 750, "CSH", "CHK0001", "RETURNED")]


BAL0: dict = {}


def snapshot() -> None:
    for row in psql("SELECT account_no || '|' || bus_date || '|' || cash_bal || '|' || sweep_bal "
                    "FROM wcl_csh.csh_balance").splitlines():
        a, d, c, w = row.split("|")
        BAL0[(a, d)] = (c, w)


def cleanup() -> None:
    psql("DELETE FROM wcl_csh.csh_movement WHERE move_id LIKE 'MV9%' OR move_id LIKE 'MV0%'")
    psql("DELETE FROM wcl_csh.csh_wire_req WHERE maker IN ('CSHTST01', 'CSHTST02') OR wire_req_id LIKE 'WR8%'")
    psql("DELETE FROM wcl_csh.csh_movement WHERE source_app = 'CSHO0700'")
    for (a, d), (c, w) in BAL0.items():
        psql(f"UPDATE wcl_csh.csh_balance SET cash_bal = {c}, sweep_bal = {w} "
             f"WHERE account_no = '{a}' AND bus_date = '{d}'")
    psql("UPDATE wcl_cli.cli_account SET acct_type = 'CA' WHERE account_no IN ('AC00004417', 'AC00009010')")
    psql("UPDATE wcl_cli.cli_account SET client_id = 'CL00003002' WHERE account_no = 'AC00003388'")


def seed_moves() -> None:
    cleanup()
    for i, (t, a, app, ref, st) in enumerate(MOVES, 1):
        psql("INSERT INTO wcl_csh.csh_movement (move_id, account_no, type, amount, value_date, source_app, "
             f"source_ref, status, upd_ts, upd_seq) VALUES ('MV9{i:05d}', '{ACCT}', '{t}', {a}, "
             f"'2026-02-{i + 1:02d}', '{app}', '{ref}', '{st}', now(), 1)")


QW = [("AC00006120", 1000.50, "MAKER01", "N", "1"), ("AC00006120", 2000.50, "MAKER01", "Y", "1"),
      ("AC00004417", 3000.50, "MAKER01", "N", "1"), ("AC00006120", 4000.50, "CSHTST01", "Y", "1"),
      ("AC00006120", 5000.50, "MAKER01", "N", "1"), ("AC00004417", 6000.50, "MAKER01", "Y", "1"),
      ("AC00006120", 7000.50, "MAKER01", "N", "1"), ("AC00006120", 8000.50, "CSHTST01", "Y", "1"),
      ("AC00004417", 9000.50, "MAKER01", "N", "1"), ("AC00006120", 10000.50, "MAKER01", "Y", "1"),
      ("AC00006120", 11000.50, "MAKER01", "N", "2"), ("AC00006120", 12000.50, "CSHTST01", "Y", "1")]


def seed_queue() -> None:
    for i, (a, amt, mk, cb, nc) in enumerate(QW, 1):
        st = "AWAIT2" if i == 11 else "PENDING"
        ck = "'CHK00001'" if i == 11 else "NULL"
        psql("INSERT INTO wcl_csh.csh_wire_req (wire_req_id, request_id, account_no, amount, beneficiary_id, "
             "third_party, callback_req, checkers_req, aml_review, maker, checker, callback_done, status, created_ts) "
             f"VALUES ('WR8{i:09d}', 'QTEST{i}', '{a}', {amt}, 'BENE1', 'N', '{cb}', '{nc}', 'N', '{mk}', {ck}, 'N', "
             f"'{st}', timestamp '2026-12-01 09:00' + interval '{i} hours')")


def wstat(w: str) -> str:
    return psql("SELECT status || '|' || COALESCE(checker, '') || '|' || COALESCE(checker2, '') || '|' || "
                f"COALESCE(callback_done, '') FROM wcl_csh.csh_wire_req WHERE wire_req_id = '{w}'")


def cbal(a: str) -> str:
    return psql("SELECT cash_bal || '|' || sweep_bal FROM wcl_csh.csh_balance "
                f"WHERE account_no = '{a}' ORDER BY bus_date DESC LIMIT 1")


def main() -> int:
    b = subprocess.run([sys.executable, str(ROOT / "runtime/wcbuild.py"),
                        "CSHO0000", "CSHO0100", "CSHO0200", "CSHO0300", "CSHO0400", "CSHO0500", "CSHO0600", "CSHO0700", "CSHSP001", "CSHSP002", "CSHSP003", "CSHSP005"],
                       capture_output=True, text=True)
    snapshot()
    check("build maps + shim + programs", 0, b.returncode)
    if b.returncode:
        print(b.stdout + b.stderr)
        print("\n1 FAIL")
        return 1
    import cicssim
    reg = cicssim.Region()
    lines = lambda t: t.screen_text().splitlines()
    head = lambda t: t.screen_text().splitlines()[0][:5].strip()
    msg = lambda t: t.screen_text().splitlines()[21].strip()
    try:
        # ---- menu CS00 -----------------------------------------------------
        t = reg.terminal(USER)
        t.start("CS00")
        check("typed CS00 -> cash menu", ("CS00", True, True),
              (head(t), "1  BALANCE INQUIRY (CS03)" in t.screen_text(),
               "6  JOURNAL BETWEEN ACCOUNTS (CS07)" in t.screen_text()))
        t.key("OPTION", "9").press("ENTER")
        check("unknown selection", "SELECTION MUST BE 1-6", msg(t))
        t.key("OPTION", "4").press("ENTER")
        check("option 4 -> CS05 approval queue", "CS05", t.screen_text()[:5].strip())
        t.press("PF3")
        check("CS05 PF3 -> menu", "CS00", t.screen_text()[:5].strip())
        t.key("OPTION", "1").press("ENTER")
        check("option 1 without account -> CS03 asks for one", ("CS03", "TYPE AN ACCOUNT NUMBER"),
              (head(t), msg(t)))
        t.press("PF3")
        check("CS03 PF3 -> menu", "CS00", head(t))

        # ---- balance inquiry CS03 -----------------------------------------
        t.key("OPTION", "1").key("ACCT", ACCT.lower()).press("ENTER")
        bal = psql("SELECT COALESCE(cash_bal, 0) || '|' || COALESCE(sweep_bal, 0) || '|' || COALESCE(margin_bal, 0) FROM wcl_csh.csh_balance "
                   f"WHERE account_no = '{ACCT}' ORDER BY bus_date DESC LIMIT 1").split("|")
        fmt = lambda v: f"{float(v):,.2f}"
        check("menu account -> CS03 balances (CSHSP001) and client", (ACCT, "CL00002201", fmt(bal[0]), fmt(bal[1]),
              fmt(bal[2]), "2026-03-13"),
              (t.field("ACCT").strip(), t.field("CLID").strip(), t.field("CASH").strip(), t.field("SWEEP").strip(),
               t.field("MARGIN").strip(), t.field("BDATE").strip()))
        check("available to withdraw (CSHSP002), not blocked", (fmt(bal[1]), "N"),
              (t.field("WAVAIL").strip(), t.field("WBLOCK").strip()))
        t.key("ASOF", "20260101").press("ENTER")
        check("as-of before the first balance", f"NO BALANCE FOR {ACCT} ON OR BEFORE 20260101", msg(t))
        t.key("ASOF", "2026-1").press("ENTER")
        check("bad as-of date", "AS OF DATE MUST BE YYYYMMDD", msg(t))
        t.key("ASOF", "20260313").press("ENTER")
        check("as-of on the balance date", ("2026-03-13", fmt(bal[1])),
              (t.field("BDATE").strip(), t.field("SWEEP").strip()))
        t.key("ACCT", "AC00009020").press("ENTER")
        check("margin account shows the margin debit", ("MG", "50,000.00", "0.00"),
              (t.field("ATYPE").strip(), t.field("MARGIN").strip(), t.field("AVAIL").strip()))
        t.key("ACCT", "AC00009999").press("ENTER")
        check("unknown account", "ACCOUNT AC00009999 NOT FOUND", msg(t))
        t.key("ACCT", ACCT).press("ENTER")

        # ---- activity browse CS04 -----------------------------------------
        seed_moves()
        t.press("PF4")
        rows = [l for l in lines(t)[6:16] if l[2:12].strip()]
        check("CS03 PF4 -> CS04 activity, newest first, 10 rows, MORE",
              ("CS04", ACCT, 10, "2026-02-13", "MV900012", "RETURNED", True),
              (head(t), t.field("ACCT").strip(), len(rows), rows[0][2:12], rows[0][66:74].strip(),
               rows[0][57:65].strip(), "MORE" in lines(t)[16]))
        cr = sum(a for _, a, *_ in MOVES if a > 0)
        dr = sum(a for _, a, *_ in MOVES if a < 0)
        check("totals over all movements", f"CREDITS {cr:,.2f}   DEBITS {dr:,.2f}   NET {cr + dr:,.2f}",
              lines(t)[17].strip())
        t.press("PF8")
        rows = [l for l in lines(t)[6:16] if l[2:12].strip()]
        check("PF8 -> page 2 with the last 2 movements", ("2", 2, "MV900001"),
              (lines(t)[16][7:10].strip(), len(rows), rows[-1][66:74].strip()))
        t.press("PF8")
        check("PF8 on the last page", "LAST PAGE", msg(t))
        t.press("PF7")
        check("PF7 -> page 1", "1", lines(t)[16][7:10].strip())
        t.press("PF7")
        check("PF7 on the first page", "FIRST PAGE", msg(t))
        t.key("TYPE", "dep").press("ENTER")
        check("type filter DEP (case-insensitive)", ("DEP", "3", "CREDITS 29,750.00   DEBITS 0.00   NET 29,750.00"),
              (t.field("TYPE").strip(), lines(t)[16][12:20].strip(), lines(t)[17].strip()))
        t.key("FROMDT", "20260205").key("TODT", "20260210").press("ENTER")
        check("date range within the type filter", ("1", "MV900009"),
              (lines(t)[16][12:20].strip(), lines(t)[6][66:74].strip()))
        t.key("FROMDT", "20260210").key("TODT", "20260205").press("ENTER")
        check("from after to refused", "FROM DATE IS AFTER TO DATE", msg(t))
        t.key("FROMDT", "2026-2").press("ENTER")
        check("bad from date refused", "FROM DATE MUST BE YYYYMMDD", msg(t))
        t.press("PF4")
        check("PF4 clears the filters", ("", "", "12"),
              (t.field("TYPE").strip(), t.field("FROMDT").strip(), lines(t)[16][12:20].strip()))
        t.key("TYPE", "XXXX").press("ENTER")
        check("type with no movements", "NO CASH ACTIVITY FOR THIS SELECTION", msg(t))
        t.press("PF4")
        t.key("ACCT", "AC00009999").press("ENTER")
        check("unknown account on activity", "ACCOUNT AC00009999 NOT FOUND", msg(t))
        t.key("ACCT", ACCT).press("ENTER")
        t.press("PF2")
        check("CS04 PF2 -> CS03 balance inquiry", ("CS03", ACCT), (head(t), t.field("ACCT").strip()))
        t.press("PF3")
        check("CS03 PF3 -> CS04 (caller)", "CS04", head(t))
        t.press("PF3")
        check("CS04 PF3 -> CS03 (PF4 on the balance inquiry opened it)", "CS03", head(t))
        t.press("PF3")
        check("CS03 PF3 -> menu", "CS00", head(t))
        t.press("PF3")
        check("CS00 PF3 ends the session", (True, None),
              ("CASH MANAGEMENT SESSION ENDED" in t.screen_text(), t.next_transid))
        # ---- wire entry CS01 + wire verify CS02 ---------------------------
        t = reg.terminal(USER)
        t.start("CS00")
        cleanup()
        wires = lambda: psql("SELECT COUNT(*) || '|' || COALESCE(STRING_AGG(wire_req_id || ':' || amount || ':'"
                             " || status || ':' || callback_req || ':' || checkers_req, ',' ORDER BY wire_req_id), '')"
                             " FROM wcl_csh.csh_wire_req WHERE maker IN ('CSHTST01', 'CSHTST02')")
        t.key("OPTION", "3").key("ACCT", "ac00006120").press("ENTER")
        check("menu option 3 -> CS01 wire entry with the account context", ("CS01", "AC00006120", "DAVID OYELARAN",
              "OPEN", "150,000.00", "N"),
              (t.screen_text()[:5].strip(), t.field("ACCT").strip(), t.field("CNAME").strip(), t.field("ASTAT").strip(),
               t.field("WAVAIL").strip(), t.field("THIRD").strip()))
        t.press("ENTER")
        check("account only -> no wire edits yet", "", msg(t))
        t.key("AMOUNT", "12.5.0").press("ENTER")
        check("amount with two decimal points refused", "AMOUNT MUST BE NUMERIC, E.G. 12,500.00", msg(t))
        t.key("AMOUNT", "0").press("ENTER")
        check("zero amount refused", "CSH-BR-031 WIRE AMOUNT MUST BE POSITIVE", msg(t))
        t.key("AMOUNT", "100").press("ENTER")
        check("beneficiary required", "BENEFICIARY ID REQUIRED", msg(t))
        t.key("BENE", "bene0001").key("BADD", "20260230").press("ENTER")
        check("impossible beneficiary date refused", "BENEFICIARY ADDED DATE MUST BE YYYYMMDD", msg(t))
        t.key("BADD", "20200101").key("THIRD", "X").press("ENTER")
        check("third party must be Y or N", "THIRD PARTY MUST BE Y OR N", msg(t))
        t.key("THIRD", "Y").press("ENTER")
        check("third-party wire without LOA refused (CSH-BR-032)",
              "CSH-BR-032 THIRD-PARTY WIRE NEEDS A SIGNED LOA", msg(t))
        t.key("THIRD", "N").key("AMOUNT", "12,500.00").press("ENTER")
        check("valid wire entry accepted", ("", "12,500.00", "BENE0001"),
              (msg(t), t.field("AMOUNT").strip(), t.field("BENE").strip()))
        t.press("PF5")
        check("CS01 PF5 -> CS02 verify, expected call-back N / 1 checker, nothing created yet",
              ("CS02", "AC00006120", "12,500.00", "BENE0001", "20200101", "CALL-BACK N   CHECKERS 1", "", "0|"),
              (t.screen_text()[:5].strip(), t.field("ACCT").strip(), t.field("AMOUNT").strip(),
               t.field("BENE").strip(), t.field("BADD").strip(), t.field("EXPECT").strip(),
               t.field("WIREID").strip(), wires()))
        t.press("PF5")
        w1 = t.field("WIREID").strip()
        check("CS02 PF5 creates the wire request (CSHSP003)", (True, "PENDING", "N", "1", f"1|{w1}:12500.00:PENDING:N:1"),
              (w1.startswith("WR"), t.field("WSTAT").strip(), t.field("CBREQ").strip(), t.field("NCHK").strip(), wires()))
        check("maker is the signed-on user", True, "CREATED BY CSHTST01" in t.field("RSLT"))
        t.press("PF5")
        check("CS02 PF5 again does not create a second wire", (w1, f"1|{w1}:12500.00:PENDING:N:1",
              f"WIRE {w1} ALREADY CREATED - PF12 TO ENTER ANOTHER"),
              (t.field("WIREID").strip(), wires(), msg(t)))
        t.press("PF6")
        t.press("PF6")
        check("CS02 PF6 -> CS06 wire status of the created wire", ("CS06", w1, "PENDING", "AWAITING CHECKER"),
              (t.screen_text()[:5].strip(), t.field("WIREID").strip(), t.field("WSTAT").strip(),
               t.field("WDESC").strip()))
        t.press("PF3")
        check("CS06 PF3 -> CS02 (caller)", "CS02", t.screen_text()[:5].strip())
        t.press("PF3")
        check("CS02 PF3 -> CS01 wire entry", ("CS01", "LAST WIRE WAS CREATED ALREADY"),
              (t.screen_text()[:5].strip(), lines(t)[22].strip()))
        t.press("PF5")
        check("CS01 PF5 with the same wire -> CS02 shows the created wire", ("CS02", w1,
              f"WIRE {w1} ALREADY CREATED - PF12 TO ENTER ANOTHER"),
              (t.screen_text()[:5].strip(), t.field("WIREID").strip(), msg(t)))
        t.press("PF5")
        check("re-sent wire still not duplicated", f"1|{w1}:12500.00:PENDING:N:1", wires())
        t.press("PF12")
        check("CS02 PF12 -> CS01 to change the wire", "CS01", t.screen_text()[:5].strip())
        t.key("AMOUNT", "60000").press("ENTER")
        t.press("PF5")
        check("changed amount -> new wire to verify, expected call-back Y (> 50,000)",
              ("CS02", "60,000.00", "CALL-BACK Y   CHECKERS 1", ""),
              (t.screen_text()[:5].strip(), t.field("AMOUNT").strip(), t.field("EXPECT").strip(),
               t.field("WIREID").strip()))
        t.press("PF5")
        w2 = t.field("WIREID").strip()
        check("changed wire created as a new request with call-back", (w2 != w1, "Y", 2),
              (True, t.field("CBREQ").strip(), int(wires().split("|")[0])))
        t.press("PF12")
        t.key("AMOUNT", "2000000").press("ENTER")
        t.press("PF5")
        check("2,000,000 wire expects 2 checkers", "CALL-BACK Y   CHECKERS 2", t.field("EXPECT").strip())
        t.press("PF5")
        check("wire above available to withdraw rejected (1422)", (True, "REJECTED 1422", 2),
              (msg(t).startswith("CSHSP003 1422: CSH-BR-030 WIRE"), t.field("RSLT").strip(),
               int(wires().split("|")[0])))
        t.press("PF12")
        t.key("ACCT", "AC00009001").key("AMOUNT", "100").press("ENTER")
        t.press("PF5")
        t.press("PF5")
        check("OFAC-restricted account rejected (1423, CSH-BR-030)", (True, "REJECTED 1423", 2),
              (msg(t).startswith("CSHSP003 1423"), t.field("RSLT").strip(), int(wires().split("|")[0])))
        t.press("PF12")
        t.key("ACCT", "AC00009999").press("ENTER")
        t.press("PF5")
        check("unknown account stays on CS01", ("CS01", "ACCOUNT AC00009999 NOT FOUND"),
              (t.screen_text()[:5].strip(), msg(t)))
        t.press("PF3")
        check("CS01 PF3 -> menu (caller)", "CS00", t.screen_text()[:5].strip())

        # third-party wire with LOA, new beneficiary (undated) -> call-back
        t2 = reg.terminal("CSHTST02")
        t2.start("CS03")
        t2.key("ACCT", "AC00006120").press("ENTER")
        t2.press("PF5")
        check("CS03 PF5 -> CS01 wire entry", ("CS01", "AC00006120"), (t2.screen_text()[:5].strip(), t2.field("ACCT").strip()))
        t2.key("AMOUNT", "750.25").key("BENE", "bene0002").key("THIRD", "y").key("LOA", "loa-77").press("PF5")
        check("PF5 straight from entry with typed fields -> CS02, third party + LOA",
              ("CS02", "750.25", "Y", "LOA-77", "NEW", "CALL-BACK Y   CHECKERS 1"),
              (t2.screen_text()[:5].strip(), t2.field("AMOUNT").strip(), t2.field("THIRD").strip(),
               t2.field("LOA").strip(), t2.field("BADD").strip(), t2.field("EXPECT").strip()))
        t2.press("PF5")
        check("third-party wire created, call-back required for undated beneficiary", ("PENDING", "Y", "CSHTST02"),
              (t2.field("WSTAT").strip(), t2.field("CBREQ").strip(),
               psql("SELECT maker FROM wcl_csh.csh_wire_req WHERE wire_req_id = '" + t2.field("WIREID").strip() + "'")))
        check("LOA stored", "LOA-77", psql("SELECT loa_ref FROM wcl_csh.csh_wire_req WHERE wire_req_id = '"
                                           + t2.field("WIREID").strip() + "'"))
        t2.press("PF3")
        t2.press("PF3")
        check("CS01 PF3 -> CS03 (caller)", "CS03", t2.screen_text()[:5].strip())
        cleanup()
        # ---- approval queue CS05 -------------------------------------------
        cleanup()
        seed_queue()
        q = reg.terminal("CSHCHK01")
        q.start("CS05")
        rows = [l for l in lines(q)[5:15] if l[4:16].strip()]
        check("typed CS05 -> queue oldest first, 10 rows, MORE", ("CS05", 10, "WR8000000001", "WR8000000010",
              "PAGE   1   WIRES     12   MORE"),
              (q.screen_text()[:5].strip(), len(rows), rows[0][4:16], rows[-1][4:16], lines(q)[15].strip()))
        r0 = rows[0]
        check("queue row layout: account, amount, maker, status, call-back, checkers, AML, created",
              ("AC00006120", "1,000.50", "MAKER01", "PENDING", "N", "1", "N", "12-01 10.00"),
              (r0[16:26].strip(), r0[35:40].strip() + r0[40:43], r0[43:51].strip(), r0[51:59].strip(),
               r0[59:61].strip(), r0[61:63].strip(), r0[63:65].strip(), r0[65:76].strip()))
        check("queue totals", "PENDING    11    AWAIT2     1   AMOUNT          78,006.00   CB     6",
              lines(q)[16].strip())
        q.press("PF8")
        rows = [l for l in lines(q)[5:15] if l[4:16].strip()]
        check("PF8 -> page 2 with the last 2 wires, AWAIT2 row", ("PAGE   2   WIRES     12", 2, "WR8000000011",
              "AWAIT2"), (lines(q)[15].strip(), len(rows), rows[0][4:16], rows[0][51:59].strip()))
        q.press("PF8")
        check("PF8 on last page", "LAST PAGE", msg(q))
        q.press("PF7")
        q.press("PF7")
        check("PF7 back to page 1, then first page", ("PAGE   1   WIRES     12   MORE", "FIRST PAGE"),
              (lines(q)[15].strip(), msg(q)))
        q.key("ACCT", "ac00004417").press("ENTER")
        check("account filter", "PAGE   1   WIRES      3", lines(q)[15].strip())
        q.key("QSTAT", "await2").press("ENTER")
        check("account + AWAIT2 filter with no wires", ("PAGE   1   WIRES      0",
              "NO WIRES AWAITING APPROVAL FOR THIS SELECTION"), (lines(q)[15].strip(), msg(q)))
        q.key("QSTAT", "xx").press("ENTER")
        check("bad status filter refused", "STATUS FILTER MUST BE PENDING OR AWAIT2", msg(q))
        q.press("PF4")
        check("PF4 clears filters", ("PAGE   1   WIRES     12   MORE", "", "",
              "FILTERS CLEARED - ALL ACCOUNTS, PENDING AND AWAIT2"),
              (lines(q)[15].strip(), q.field("ACCT").strip(), q.field("QSTAT").strip(), msg(q)))
        q.key("SEL01", "a").press("ENTER")
        check("A approves a wire with no call-back (CSHSP005)", ("CSHSP005: WIRE WR8000000001 APPROVED FOR RELEASE",
              "APPROVED|CSHCHK01||N", "PAGE   1   WIRES     11   MORE"), (msg(q), wstat("WR8000000001"),
              lines(q)[15].strip()))
        q.key("SEL01", "a").press("ENTER")
        check("A on a call-back wire refused (1033)", ("CSHSP005 1033: CSH-BR-031 CALL-BACK CONFIRMATION REQUIRED",
              "PENDING|||N"), (msg(q), wstat("WR8000000002")))
        q.key("SEL01", "c").press("ENTER")
        check("C approves with call-back confirmed", ("CSHSP005: WIRE WR8000000002 APPROVED FOR RELEASE",
              "APPROVED|CSHCHK01||Y"), (msg(q), wstat("WR8000000002")))
        q.key("SEL01", "x").press("ENTER")
        check("unknown row action refused", "ROW ACTION MUST BE S, A OR C", msg(q))
        q.key("SEL01", "a").key("SEL02", "a").press("ENTER")
        check("two rows selected refused", "SELECT ONE ROW AT A TIME", msg(q))
        q.key("QSTAT", "AWAIT2").press("ENTER")
        q.key("SEL05", "a").press("ENTER")
        check("selection beyond the last row refused", "NO WIRE ON THE SELECTED ROW", msg(q))
        q.press("PF4")
        m = reg.terminal("CSHTST01")
        m.start("CS05")
        rows = [l for l in lines(m)[5:15] if l[4:16].strip()]
        check("maker's own wires counted on the queue", (rows[0][4:16],
              "3 WIRE(S) IN THIS QUEUE WERE ENTERED BY YOU - YOU CANNOT APPROVE THEM"),
              (rows[0][4:16], lines(m)[22].strip()))
        own = next(n for n, l in enumerate(rows, 1) if l[4:16] == "WR8000000004")
        m.key(f"SEL{own:02d}", "a").press("ENTER")
        check("maker cannot approve own wire (1030)", ("CSHSP005 1030: CSH-BR-031 MAKER CANNOT APPROVE OWN WIRE",
              "PENDING|||N"), (msg(m), wstat("WR8000000004")))
        m.key("QSTAT", "AWAIT2").press("ENTER")
        m.key("SEL01", "a").press("ENTER")
        check("second checker approves an AWAIT2 wire", ("CSHSP005: WIRE WR8000000011 APPROVED FOR RELEASE",
              "APPROVED|CHK00001|CSHTST01|N"), (msg(m), wstat("WR8000000011")))
        m.press("PF4")
        rows = [l for l in lines(m)[5:15] if l[4:16].strip()]
        m.key("SEL02", "s").press("ENTER")
        check("S on a queue row -> CS06 wire status", ("CS06", rows[1][4:16]),
              (m.screen_text()[:5].strip(), m.field("WIREID").strip()))
        m.press("PF3")
        check("CS06 PF3 -> CS05 queue", "CS05", m.screen_text()[:5].strip())

        # ---- wire status CS06 ----------------------------------------------
        s6 = reg.terminal("CSHCHK01")
        s6.start("CS06")
        check("typed CS06 asks for a wire id", "TYPE A WIRE ID", msg(s6))
        s6.key("WIREID", "wr8000000002").press("ENTER")
        check("approved wire with call-back done", ("WR8000000002", "APPROVED", "APPROVED FOR RELEASE", "AC00006120",
              "DAVID OYELARAN", "2,000.50", "MAKER01", "CSHCHK01", "Y", "Y",
              "APPROVED - READY FOR RELEASE TO THE BANK"),
              tuple(s6.field(f).strip() for f in ("WIREID", "WSTAT", "WDESC", "ACCT", "CNAME", "AMOUNT", "MAKER",
                                                  "CHK1", "CBREQ", "CBDONE", "NEXT")))
        appr_day = psql("SELECT TO_CHAR(CURRENT_DATE, 'YYYY-MM-DD')")
        check("created and approved timestamps", ("2026-12-01 11:00", True),
              (s6.field("CREATED").strip(), s6.field("APPR").strip().startswith(appr_day)))
        s6.key("WIREID", "WR8000000006").press("ENTER")
        check("pending wire needing call-back", ("PENDING", "AWAITING CHECKER", "Y",
              "CALL-BACK TO CLIENT, THEN CHECKER APPROVAL (CS05)"),
              (s6.field("WSTAT").strip(), s6.field("WDESC").strip(), s6.field("CBREQ").strip(),
               s6.field("NEXT").strip()))
        s6.key("WIREID", "WR8000000007").press("ENTER")
        check("pending wire without call-back", "CHECKER APPROVAL ON THE QUEUE (CS05)", s6.field("NEXT").strip())
        s6.key("WIREID", "WR8000000012").press("ENTER")
        check("pending wire needing call-back shows call-back Y", "Y", s6.field("CBREQ").strip())
        s6.key("WIREID", "WR9999").press("ENTER")
        check("unknown wire", ("WIRE WR9999 NOT FOUND", ""), (msg(s6), s6.field("AMOUNT").strip()))
        s6.start("CS00")
        s6.key("OPTION", "5").key("WIREID", "wr8000000006").press("ENTER")
        check("menu option 5 with wire id -> CS06", ("CS06", "WR8000000006"),
              (s6.screen_text()[:5].strip(), s6.field("WIREID").strip()))
        s6.press("PF4")
        check("CS06 PF4 -> CS03 balance of the wire's account", ("CS03", "AC00004417"),
              (s6.screen_text()[:5].strip(), s6.field("ACCT").strip()))
        s6.press("PF3")
        check("CS03 PF3 -> CS06", "CS06", s6.screen_text()[:5].strip())
        s6.press("PF5")
        check("CS06 PF5 -> CS05 queue", "CS05", s6.screen_text()[:5].strip())
        s6.press("PF3")
        s6.press("PF3")
        check("CS06 PF3 -> menu", "CS00", s6.screen_text()[:5].strip())

        # ---- journal CS07 ---------------------------------------------------
        cleanup()
        j = reg.terminal("CSHTST01")
        j.start("CS00")
        j.key("OPTION", "6").key("ACCT", "ac00006120").press("ENTER")
        check("menu option 6 -> CS07 journal, from account context", ("CS07", "AC00006120", "150,000.00",
              "CL00003001 CA OPEN DAVID OYELARAN"),
              (j.screen_text()[:5].strip(), j.field("FACCT").strip(), j.field("FAVAIL").strip(),
               j.field("FINFO").strip()))
        j.press("ENTER")
        check("from account only -> no journal edits yet", "", msg(j))
        j.key("TACCT", "AC00006120").key("AMOUNT", "100").press("ENTER")
        check("to = from refused (CSH-BR-003)", "CSH-BR-003 TO ACCOUNT MISSING OR SAME AS FROM", msg(j))
        j.key("TACCT", "AC00009999").press("ENTER")
        check("unknown to account refused", "CSH-BR-003 TO ACCOUNT AC00009999 NOT FOUND", msg(j))
        j.key("TACCT", "ac00004417").press("ENTER")
        check("different owners without LOA refused (CSH-BR-034)", ("CSH-BR-034 THIRD-PARTY JOURNAL NEEDS A SIGNED LOA",
              "DIFFERENT OWNERS - LOA + MAKER-CHECKER"), (msg(j), j.field("OWNER").strip()))
        j.key("LOA", "loa-5").press("ENTER")
        check("different owners without checker refused", "CSH-BR-034 THIRD-PARTY JOURNAL NEEDS A CHECKER", msg(j))
        j.key("CHECKER", "cshtst01").press("ENTER")
        check("checker = maker refused", "CSH-BR-034 MAKER CANNOT APPROVE OWN JOURNAL", msg(j))
        j.key("CHECKER", "chk00002").key("AMOUNT", "200,000").press("ENTER")
        check("amount above available refused (CSH-BR-030)",
              "CSH-BR-030 JOURNAL 200,000.00 EXCEEDS AVAILABLE 150,000.00", msg(j))
        j.key("AMOUNT", "12.3.4").press("ENTER")
        check("bad amount refused", "AMOUNT MUST BE NUMERIC, E.G. 12,500.00", msg(j))
        j.key("AMOUNT", "1,000.25").press("ENTER")
        check("journal checked, maker-checker approval", ("JOURNAL CHECKED - PF5 TO POST",
              "OK - MKCK APPROVAL - PF5 POSTS", "0.00|150000.00"),
              (msg(j), j.field("RSLT").strip(), cbal("AC00006120")))
        j.press("PF5")
        mv = psql("SELECT STRING_AGG(account_no || ':' || type || ':' || amount, ',' ORDER BY type) "
                  "FROM wcl_csh.csh_movement WHERE source_app = 'CSHO0700'")
        check("PF5 posts the journal: sweep redeemed on from, cash credited on to",
              ("JOURNAL POSTED", "POSTED MKCK 1,000.25 AC00006120 -> AC00004417", "0.00|148999.75", "1000.25|60000.00",
               "AC00004417:JNLC:1000.25,AC00006120:JNLD:-1000.25"),
              (msg(j), j.field("RSLT").strip(), cbal("AC00006120"), cbal("AC00004417"), mv))
        j.press("PF5")
        check("PF5 again does not post twice", ("JOURNAL ALREADY POSTED - CHANGE A FIELD FOR A NEW ONE",
              "1000.25|60000.00"), (msg(j), cbal("AC00004417")))
        j.key("TACCT", "AC00009010").key("AMOUNT", "500").press("ENTER")
        check("changed journal checked again", "JOURNAL CHECKED - PF5 TO POST", msg(j))
        j.press("PF5")
        check("second journal posted", ("JOURNAL POSTED", "1000.25|60000.00", "500.00|90000.00"),
              (msg(j), cbal("AC00004417"), cbal("AC00009010")))
        j.key("FACCT", "AC00009001").key("TACCT", "AC00009002").key("AMOUNT", "10").press("ENTER")
        check("restricted from account refused (CSH-BR-030)",
              "CSH-BR-030 FROM ACCOUNT RESTRICTED (RST-OFAC) - JOURNAL BLOCKED", msg(j))
        psql("UPDATE wcl_cli.cli_account SET client_id = 'CL00002201' WHERE account_no = 'AC00003388'")
        j.key("FACCT", "AC00004417").key("TACCT", "AC00003388").key("AMOUNT", "10").press("ENTER")
        check("same owner -> auto-approved, no LOA needed", ("JOURNAL CHECKED - PF5 TO POST",
              "SAME OWNER - AUTO-APPROVED", "OK - AUTO APPROVAL - PF5 POSTS"),
              (msg(j), j.field("OWNER").strip(), j.field("RSLT").strip()))
        j.press("PF4")
        check("CS07 PF4 -> CS03 balance of the from account", ("CS03", "AC00004417"),
              (j.screen_text()[:5].strip(), j.field("ACCT").strip()))
        j.press("PF3")
        check("CS03 PF3 -> CS07", "CS07", j.screen_text()[:5].strip())
        j.press("PF3")
        check("CS07 PF3 -> menu", "CS00", j.screen_text()[:5].strip())

        # IRA journals (CSH-BR-034): AC00004417 temporarily an IRA, age 52
        psql("UPDATE wcl_cli.cli_account SET acct_type = 'IR' WHERE account_no IN ('AC00004417', 'AC00009010')")
        i = reg.terminal("CSHTST01")
        i.start("CS07")
        i.key("FACCT", "AC00006120").key("TACCT", "AC00004417").key("AMOUNT", "100").key("LOA", "loa-5")\
            .key("CHECKER", "chk00002").press("ENTER")
        check("deposit into an IRA needs a code", "CSH-BR-034 IRA DEPOSIT NEEDS CODE CN, CP OR RO", msg(i))
        i.key("IRACD", "cn").press("ENTER")
        check("CN needs a tax year", "CSH-BR-034 TAX YEAR YYYY REQUIRED FOR CN / CP", msg(i))
        i.key("TAXYR", "2025").press("ENTER")
        check("CN for a prior year refused", True,
              msg(i).startswith("CSH-BR-034 CN CONTRIBUTION MUST BE FOR THE CURRENT") and msg(i).endswith("TAX YEAR"))
        i.key("TAXYR", "2026").press("ENTER")
        check("CN for the current year accepted", "JOURNAL CHECKED - PF5 TO POST", msg(i))
        i.press("PF5")
        check("CN contribution posted with code and year in the reference", "JNL",
              psql("SELECT LEFT(source_ref, 3) FROM wcl_csh.csh_movement WHERE source_app = 'CSHO0700' "
                   "AND type = 'JNLC' AND source_ref LIKE '% CN 2026' LIMIT 1"))
        i.key("AMOUNT", "7800").press("ENTER")
        check("YTD 100 + 7,800 within 7,000 + 1,000 catch-up (age 52)", "JOURNAL CHECKED - PF5 TO POST", msg(i))
        i.key("AMOUNT", "7901").press("ENTER")
        check("over the IRA contribution limit", "CSH-BR-034 IRA CONTRIBUTION LIMIT: ROOM LEFT 7,900.00", msg(i))
        i.key("IRACD", "RO").press("ENTER")
        check("rollover not limited", "JOURNAL CHECKED - PF5 TO POST", msg(i))
        i.key("FACCT", "AC00004417").key("TACCT", "AC00006120").key("IRACD", "").key("AMOUNT", "50").press("ENTER")
        check("IRA distribution needs DN or DE", "CSH-BR-034 IRA DISTRIBUTION NEEDS DN OR DE", msg(i))
        i.key("IRACD", "DN").press("ENTER")
        check("DN before age 60 refused", "CSH-BR-034 DN NORMAL DISTRIBUTION BEFORE AGE 60 - USE DE", msg(i))
        i.key("IRACD", "DE").press("ENTER")
        check("DE distribution accepted", "JOURNAL CHECKED - PF5 TO POST", msg(i))
        i.key("TACCT", "AC00009010").key("IRACD", "TR").press("ENTER")
        check("IRA to IRA between different owners refused", "CSH-BR-034 IRA TO IRA NEEDS CODE TR AND ONE OWNER",
              msg(i))
        cleanup()
        cleanup()
    except Exception as e:  # noqa
        import traceback; traceback.print_exc()
        FAILS.append(f"exception {e}")
        cleanup()
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
