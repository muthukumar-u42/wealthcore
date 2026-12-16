#!/usr/bin/env python3
"""CSH online screens on wc-cicssim.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  menu CS00 (CSHO0000): six options, account / wire id context, unknown selection, not-installed
        targets reported, PF3 ends the session.
  balance inquiry CS03 (CSHO0300 over CSHSP001 / CSHSP002): buckets, available cash, available to
        withdraw; as-of date, no balance before the first date, bad date, unknown account; PF3 menu.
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


def cleanup() -> None:
    psql("DELETE FROM wcl_csh.csh_movement WHERE move_id LIKE 'MV9%' OR move_id LIKE 'MV0%'")


def seed_moves() -> None:
    cleanup()
    for i, (t, a, app, ref, st) in enumerate(MOVES, 1):
        psql("INSERT INTO wcl_csh.csh_movement (move_id, account_no, type, amount, value_date, source_app, "
             f"source_ref, status, upd_ts, upd_seq) VALUES ('MV9{i:05d}', '{ACCT}', '{t}', {a}, "
             f"'2026-02-{i + 1:02d}', '{app}', '{ref}', '{st}', now(), 1)")


def main() -> int:
    b = subprocess.run([sys.executable, str(ROOT / "runtime/wcbuild.py"),
                        "CSHO0000", "CSHO0300", "CSHO0400", "CSHSP001", "CSHSP002"],
                       capture_output=True, text=True)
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
        t.key("OPTION", "3").press("ENTER")
        check("option for a screen not built yet reported", "PROGRAM CSHO0100 IS NOT INSTALLED", msg(t))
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
        cleanup()
    except Exception as e:  # noqa
        import traceback; traceback.print_exc()
        FAILS.append(f"exception {e}")
        cleanup()
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
