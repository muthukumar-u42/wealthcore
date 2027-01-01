#!/usr/bin/env python3
"""CLI online screens on wc-cicssim.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  search CL01 (CLIO0100): all clients by id, 8 per page, PF8/PF7 paging (TS queue of page keys),
        name-start and client-id search, PF4 all clients, selection rules, PF3 ends the session.
  summary CL02 (CLIO0200): S on a search row -> client master, investment profile, accounts with
        active restrictions; typed client id, unknown client, PF3 back to the search.
  account list CL03 (CLIO0300): A on a search row / PF5 on the summary -> the client's accounts,
        typed client, client without accounts, unknown client, PF2 summary, PF3 back.
  account detail CL04 (CLIO0400 over CLISP006): S on an account -> master, client, CLISP006
        inquiry (check digit, AML, CIP, blocked buys/sells, active restrictions), restriction
        history; typed account, unknown account, PF2 summary, PF3 back.
Usage: python3 tests/apps/cli/test_clionl.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime" / "cicssim"))
USER = "CLITST01"
FAILS: list[str] = []


def check(name, exp, got):
    ok = exp == got
    print(f"{'PASS' if ok else 'FAIL'} {name}" + ("" if ok else f": expected {exp!r} got {got!r}"))
    if not ok:
        FAILS.append(name)


def psql(sql: str) -> str:
    env = dict(os.environ, PGPASSWORD="wcl")
    return subprocess.run(["psql", "-h", "localhost", "-p", "5433", "-U", "wcl", "wealthcore", "-Atc", sql],
                          capture_output=True, text=True, env=env, check=True).stdout.strip()


def cleanup() -> None:
    psql("UPDATE wcl_cli.cli_account SET status = 'OPEN' WHERE account_no = 'AC00009020'")
    psql("DELETE FROM wcl_cli.cli_sp_request_log WHERE request_id LIKE 'CL08%'")
    psql("DELETE FROM wcl_cli.cli_restriction WHERE account_no <> 'AC00009001'")
    psql("DELETE FROM wcl_cli.cli_sp_request_log WHERE request_id LIKE 'CL05%'")
    c = "CL00003001"
    psql(f"UPDATE wcl_cli.cli_invest_profile SET objective = NULL, risk_tolerance = 3, time_horizon = NULL, "
         f"liquidity_need = NULL, liquid_net_worth = 650000 WHERE invest_profile_id = '{c}'")
    psql(f"UPDATE wcl_cli.cli_account SET objective = 'INCOME', risk_tolerance = 3, time_horizon = 10, "
         f"liquidity_need = 'LOW', profile_date = '2025-06-01' WHERE client_id = '{c}'")
    psql(f"UPDATE wcl_cli.cli_client SET risk_rating = 'LOW', pep_flag = 'N', w9_status = 'CERT' WHERE client_id = '{c}'")
    psql("DELETE FROM wcl_cli.cli_kyc_event")
    psql("DELETE FROM wcl_cli.cli_hh_member")
    psql("DELETE FROM wcl_cli.cli_household")


def cli06(reg, head, lines) -> None:
    # ---- profile / KYC update CL06 ---------------------------------------
    c = "CL00003001"
    w = reg.terminal(USER)
    w.start("CL06")
    check("CL06 typed directly asks for a client", "TYPE A CLIENT ID", lines(w)[21].strip())
    w.key("CLID", c.lower()).press("ENTER")
    check("typed client -> profile and KYC attributes", (c, "3", "650000.00", "LOW", "N", "CERT", "2025-06-01"),
          (w.field("CLID").strip(), w.field("RTOL").strip(), w.field("LNW").strip(), w.field("RISK").strip(),
           w.field("PEP").strip(), w.field("W9").strip(), w.field("PDATE").strip()))
    w.key("RTOL", "9").press("PF5")
    check("risk tolerance 9 refused", "RISK TOLERANCE MUST BE 1 TO 5", lines(w)[21].strip())
    w.key("OBJ", "GAMBLE").press("PF5")
    check("unknown objective refused", True, lines(w)[21].strip().startswith("OBJECTIVE:"))
    w.key("THOR", "0").press("PF5")
    check("horizon 0 refused", "TIME HORIZON MUST BE 1 TO 50 YEARS", lines(w)[21].strip())
    w.key("LNW", "12x").press("PF5")
    check("non-numeric liquid net worth refused", "LIQUID NET WORTH MUST BE A NUMBER >= 0", lines(w)[21].strip())
    w.key("W9", "ZZZZ").press("PF5")
    check("unknown W-9 status refused", "W-9 STATUS MUST BE CERT, UNC, MISS OR EXMP", lines(w)[21].strip())
    check("refused saves wrote nothing", "0", psql("SELECT count(*) FROM wcl_cli.cli_kyc_event"))
    w.key("OBJ", "growth").key("RTOL", "4").key("THOR", "15").key("LIQ", "high").key("LNW", "700,000.25") \
        .key("RISK", "med").key("PEP", "y").press("PF5")
    prof = psql(f"SELECT objective || '|' || risk_tolerance || '|' || time_horizon || '|' || liquidity_need || '|' "
                f"|| liquid_net_worth FROM wcl_cli.cli_invest_profile WHERE invest_profile_id = '{c}'")
    acct = psql(f"SELECT objective || '|' || risk_tolerance || '|' || time_horizon || '|' || liquidity_need || '|' "
                f"|| (profile_date = CURRENT_DATE) FROM wcl_cli.cli_account WHERE client_id = '{c}'")
    cli = psql(f"SELECT risk_rating || '|' || pep_flag || '|' || w9_status FROM wcl_cli.cli_client WHERE client_id = '{c}'")
    ev = psql(f"SELECT payload ->> 'user' || '|' || jsonb_array_length(payload -> 'changes') FROM wcl_cli.cli_kyc_event "
              f"WHERE payload ->> 'client_id' = '{c}'")
    check("PF5 saves profile, propagates to the account, updates KYC, writes event",
          ("GROWTH|4|15|HIGH|700000.25", "GROWTH|4|15|HIGH|true", "MED|Y|CERT", f"{USER}|7",
           "SAVED 7 CHANGE(S), PROFILE APPLIED TO  1 ACCOUNT(S)", "15", "700000.25"),
          (prof, acct, cli, ev, lines(w)[21].strip(), w.field("THOR").strip(), w.field("LNW").strip()))
    check("saved changes listed", True, "OBJECTIVE  -> GROWTH" in lines(w)[16] and "CHANGES SAVED" in lines(w)[15])
    w.press("PF5")
    check("PF5 without changes refreshes the profile (CLI-BR-024)",
          ("PROFILE REFRESHED (CLI-BR-024) - NO CHANGES", "2"),
          (lines(w)[21].strip(), psql("SELECT count(*) FROM wcl_cli.cli_kyc_event")))
    w.press("ENTER")
    check("recent events listed newest first", True,
          "RECENT PROFILE / KYC EVENTS" in lines(w)[15] and USER in lines(w)[16])
    w.press("PF2")
    check("CL06 PF2 -> CL02 summary shows the new profile", ("CL02", "GROWTH", "4"),
          (head(w), w.field("OBJ").strip(), w.field("RTOL").strip()))
    w.press("PF9")
    check("CL02 PF9 -> CL06", ("CL06", c), (head(w), w.field("CLID").strip()))
    w.press("PF4")
    check("CL06 PF4 -> CL03 account list", ("CL03", c), (head(w), w.field("CLID").strip()))
    w.press("PF3")
    check("CL03 PF3 -> CL06 (caller)", "CL06", head(w))
    w.press("PF3")
    check("CL06 PF3 -> CL02 summary", "CL02", head(w))
    cleanup()


def cli07(reg, head, lines) -> None:
    # ---- household view CL07 ---------------------------------------------
    cleanup()
    psql("""INSERT INTO wcl_cli.cli_household (household_id, payload, upd_ts, upd_seq)
            VALUES ('HH00000001', '{"name":"WHITFIELD HOUSEHOLD","consent":"Y"}', now(), 1)""")
    for i, (c, role) in enumerate([("CL00002201", "HEAD"), ("CL00003001", "MEMBER"),
                                   ("CL00003002", "MEMBER")], 1):
        psql(f"""INSERT INTO wcl_cli.cli_hh_member (hh_member_id, payload, upd_ts, upd_seq)
                 VALUES ('HH000000010{i}', '{{"household_id":"HH00000001","client_id":"{c}","role":"{role}"}}',
                 now(), 1)""")

    w = reg.terminal(USER)
    w.start("CL07")
    check("CL07 typed directly asks for a client or household", "TYPE A CLIENT ID OR A HOUSEHOLD ID",
          lines(w)[21].strip())
    w.key("CLID", "cl00003001").press("ENTER")
    rows = [l[4:42].rstrip() for l in lines(w)[6:14] if l[4:14].strip()]
    check("client's household: id, name, consent, members with roles",
          ("HH00000001", "WHITFIELD HOUSEHOLD", "CONSENT Y",
           ["CL00002201 HEAD     MARGARET WHITFIELD", "CL00003001 MEMBER   DAVID OYELARAN",
            "CL00003002 MEMBER   KEIKO NAKAMURA"]),
          (w.field("HHID").strip(), w.field("HHNAME").strip(), w.field("CONSENT").strip(), rows))
    check("household totals: 3 members, 3 accounts, 0 advisory", ("3", "3", "0", "WITHIN THE FEE-BR-021 LIMIT"),
          (w.field("TMEM").strip(), w.field("TACCT").strip(), w.field("TADV").strip(), lines(w)[19].strip()))
    w.key("CLID", "CL00003090").press("ENTER")
    check("client not in a household", "CLIENT CL00003090 IS NOT IN A HOUSEHOLD", lines(w)[21].strip())
    w.key("CLID", "CL00009999").press("ENTER")
    check("unknown client on household view", "CLIENT CL00009999 NOT FOUND", lines(w)[21].strip())
    w.key("HHID", "hh00000001").press("ENTER")
    check("typed household id -> household", ("HH00000001", "3"), (w.field("HHID").strip(), w.field("TMEM").strip()))
    w.key("HHID", "HH00009999").press("ENTER")
    check("unknown household", "HOUSEHOLD HH00009999 NOT FOUND", lines(w)[21].strip())
    w.key("HHID", "HH00000001").press("ENTER")
    w.press("PF8")
    check("PF8 on the only page", "LAST PAGE", lines(w)[21].strip())
    w.key("SEL02", "A").press("ENTER")
    check("A on a member -> CL03 account list of that member", ("CL03", "CL00003001"),
          (head(w), w.field("CLID").strip()))
    w.press("PF3")
    check("CL03 PF3 -> CL07 household", ("CL07", "HH00000001"), (head(w), w.field("HHID").strip()))
    w.key("SEL03", "S").press("ENTER")
    check("S on a member -> CL02 summary of that member", ("CL02", "CL00003002"),
          (head(w), w.field("CLID").strip()))
    w.press("PF6")
    check("CL02 PF6 -> CL07 household of the summary client", ("CL07", "CL00003002", "HH00000001"),
          (head(w), w.field("CLID").strip(), w.field("HHID").strip()))
    w.press("PF3")
    check("CL07 PF3 -> CL02 (caller)", "CL02", head(w))
    w.press("PF3")
    check("CL02 PF3 -> CL07 (caller)", "CL07", head(w))
    cleanup()


def cli08(reg, head, lines) -> None:
    # ---- closure request CL08 (CLISP007) ---------------------------------
    cleanup()
    w = reg.terminal(USER)
    w.start("CL01")
    w.key("SEL07", "A").press("ENTER")
    check("A on client row 7 -> account list", ("CL03", "CL00003020"), (head(w), w.field("CLID").strip()))
    w.key("SEL01", "C").press("ENTER")
    m8 = lambda: lines(w)[21].strip()
    check("C on an account -> CL08 closure request, blockers shown",
          ("CL08", "AC00009020", "OPEN", "CLEAR", "READY TO START CLOSING (ACTION C)"),
          (head(w), w.field("ACCT").strip(), w.field("STAT").strip(), lines(w)[8][36:46].strip(),
           lines(w)[12].strip()))
    w.key("ACT", "F").press("PF5")
    check("finalise an OPEN account refused by CLISP007 (1409)", True,
          m8().startswith("CLISP007 1409") and w.field("STAT").strip() == "OPEN")
    w.key("ACT", "X").press("PF5")
    check("bad action refused", "ACTION MUST BE C (START CLOSING) OR F (FINALISE)", m8())
    w.key("ACCT", "AC00004417").press("ENTER")
    check("typed account with cash -> cash blocker", ("AC00004417", "BLOCKING", True),
          (w.field("ACCT").strip(), lines(w)[8][36:46].strip(),
           lines(w)[12].strip().startswith("BLOCKED")))
    w.key("ACT", "C").press("PF5")
    check("start closing refused while cash remains", (True, "BLOCKERS: CASH(60000.00)", "OPEN"),
          (m8().startswith("CLISP007 1409"), lines(w)[18].strip(),
           psql("SELECT status FROM wcl_cli.cli_account WHERE account_no = 'AC00004417'")))
    w.key("ACCT", "AC00009020").press("ENTER")
    w.key("ACT", "c").press("PF5")
    check("PF5 C -> CLISP007 moves OPEN -> CLOSING",
          ("CLOSING", "CLOSING", True, "RESULT 0000  STATUS NOW CLOSING", "READY TO FINALISE (ACTION F)"),
          (w.field("STAT").strip(),
           psql("SELECT status FROM wcl_cli.cli_account WHERE account_no = 'AC00009020'"),
           m8().startswith("CLISP007: ACCOUNT AC00009020 OPEN -> CLOSING"), lines(w)[18].strip(),
           lines(w)[12].strip()))
    w.key("ACT", "F").press("PF5")
    check("PF5 F -> CLISP007 moves CLOSING -> CLOSED",
          ("CLOSED", "CLOSED", "ACCOUNT IS CLOSED"),
          (w.field("STAT").strip(),
           psql("SELECT status FROM wcl_cli.cli_account WHERE account_no = 'AC00009020'"),
           lines(w)[12].strip()))
    w.key("ACT", "C").press("PF5")
    check("closed account refused (1031)", True, m8().startswith("CLISP007 1031"))
    w.press("PF4")
    check("CL08 PF4 -> CL04 account detail shows CLOSED", ("CL04", "AC00009020", "CLOSED"),
          (head(w), w.field("ACCT").strip(), w.field("STAT").strip()))
    w.press("PF6")
    check("CL04 PF6 -> CL08", ("CL08", "AC00009020"), (head(w), w.field("ACCT").strip()))
    w.press("PF3")
    check("CL08 PF3 -> CL04 (caller)", "CL04", head(w))
    w.press("PF3")
    check("CL04 PF3 -> CL08 (caller)", "CL08", head(w))
    w.press("PF3")
    check("CL08 PF3 -> account list", ("CL03", "CL00003020"), (head(w), w.field("CLID").strip()))
    cleanup()


def main() -> int:
    b = subprocess.run([sys.executable, str(ROOT / "runtime/wcbuild.py"),
                        "CLIO0100", "CLIO0200", "CLIO0300", "CLIO0400", "CLIO0500", "CLIO0600", "CLIO0700", "CLIO0800", "CLISP006", "CLISP007", "CLISP009"],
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
    msg = lambda t: t.screen_text().splitlines()[20].strip()
    ids = lambda t: [l[4:14] for l in lines(t)[5:13] if l[4:14].strip()]
    try:
        # ---- client search CL01 ------------------------------------------
        allc = psql("SELECT string_agg(client_id, ',' ORDER BY client_id) FROM wcl_cli.cli_client").split(",")
        t = reg.terminal(USER)
        t.start("CL01")
        check("typed CL01 -> client search, all clients by id", ("CL01", allc[:8], True),
              (head(t), ids(t), "MORE" in lines(t)[14]))
        t.press("PF8")
        check("PF8 -> page 2 with the remaining clients", (allc[8:], True), (ids(t), "PAGE  2" in lines(t)[14]))
        t.press("PF8")
        check("PF8 on the last page refused", "NO MORE CLIENTS", msg(t))
        t.press("PF7")
        check("PF7 -> page 1 again", allc[:8], ids(t))
        t.press("PF7")
        check("PF7 on page 1 refused", "ALREADY AT THE FIRST PAGE", msg(t))
        t.key("SRCHNM", "a").press("ENTER")
        exp = psql("SELECT string_agg(client_id, ',' ORDER BY client_id) FROM wcl_cli.cli_client"
                   " WHERE upper(name) LIKE 'A%'").split(",")
        check("name starts with A (case-insensitive)", (exp, "A"), (ids(t), t.field("SRCHNM").strip()))
        t.press("PF4")
        check("PF4 -> all clients", (allc[:8], "SEARCH CLEARED - ALL CLIENTS"), (ids(t), msg(t)))
        t.key("SRCHID", "cl00003090").press("ENTER")
        check("client id search (lower case)", (["CL00003090"], "CL00003090"), (ids(t), t.field("SRCHID").strip()))
        t.press("PF4")
        t.key("SRCHNM", "ZZZ").press("ENTER")
        check("no match", "NO CLIENT MATCHES THE SEARCH", msg(t))
        t.press("PF4")
        t.key("SEL01", "X").press("ENTER")
        check("invalid selection", "ONLY S (SUMMARY) OR A (ACCOUNTS) IS VALID", msg(t))
        t.key("SEL01", "S").key("SEL02", "S").press("ENTER")
        check("two selections", "SELECT ONE CLIENT AT A TIME", msg(t))
        t.press("PF9")
        check("invalid key", "INVALID KEY - ENTER PF3 PF4 PF7 PF8", msg(t))

        # ---- client summary CL02 -----------------------------------------
        t.key("SEL01", "S").press("ENTER")
        row = psql("SELECT name || '|' || status || '|' || cip_status || '|' || risk_rating FROM wcl_cli.cli_client"
                   f" WHERE client_id = '{allc[0]}'").split("|")
        check("S on a row -> CL02 summary of that client", ("CL02", allc[0], row[0], row[1], row[2], row[3]),
              (head(t), t.field("CLID").strip(), t.field("NAME").strip(), t.field("STAT").strip(),
               t.field("CIP").strip(), t.field("RISK").strip()))
        acct = psql(f"SELECT account_no FROM wcl_cli.cli_account WHERE client_id = '{allc[0]}'")
        check("summary lists the client's account", True, acct in lines(t)[11])
        t.key("CLID", "cl00003090").press("ENTER")
        check("typed client id -> that client, OFAC restriction on its account", ("CL00003090", "HIGH", "Y", True),
              (t.field("CLID").strip(), t.field("RISK").strip(), t.field("PEP").strip(),
               "RST-OFAC" in lines(t)[11]))
        t.key("CLID", "CL00009999").press("ENTER")
        check("unknown client", "CLIENT CL00009999 NOT FOUND", msg(t))
        t.press("PF3")
        check("CL02 PF3 -> back to the search", ("CL01", allc[:8]), (head(t), ids(t)))

        # ---- account list CL03 -------------------------------------------
        t.key("SEL08", "A").press("ENTER")
        check("A on a row -> CL03 account list of that client", ("CL03", allc[7], "AC00009001", True),
              (head(t), t.field("CLID").strip(), lines(t)[5][4:14], "RST-OFAC" in lines(t)[5]))
        t.key("CLID", "CL00003095").press("ENTER")
        check("client without accounts", ("CL00003095", "CLIENT HAS NO ACCOUNTS"), (t.field("CLID").strip(), msg(t)))
        t.key("CLID", "CL00009999").press("ENTER")
        check("unknown client on the account list", "CLIENT CL00009999 NOT FOUND", msg(t))
        t.key("CLID", allc[0]).press("ENTER")
        t.press("PF2")
        check("CL03 PF2 -> CL02 summary", ("CL02", allc[0]), (head(t), t.field("CLID").strip()))
        t.press("PF5")
        check("CL02 PF5 -> CL03 account list", ("CL03", allc[0]), (head(t), t.field("CLID").strip()))
        t.press("PF3")
        check("CL03 PF3 -> back to the summary", ("CL02", allc[0]), (head(t), t.field("CLID").strip()))
        t.press("PF5")
        t.press("PF3")
        check("CL03 PF3 (from summary) -> summary", "CL02", head(t))

        # ---- account detail CL04 -----------------------------------------
        t.press("PF5")
        t.key("SEL01", "S").press("ENTER")
        check("S on an account -> CL04 account detail", ("CL04", acct, allc[0]),
              (head(t), t.field("ACCT").strip(), t.field("CLID").strip()))
        dig = psql(f"SELECT acct_check FROM wcl_cli.cli_account WHERE account_no = '{acct}'")
        check("CLISP006 inquiry: check digit, buys/sells not blocked", (dig, "N", "N", "NONE"),
              (t.field("DIGIT").strip(), t.field("BUYB").strip(), t.field("SELB").strip(), t.field("ARST").strip()))
        t.key("ACCT", "ac00009001").press("ENTER")
        check("typed account -> OFAC: buys and sells blocked, history row ACTIVE",
              ("AC00009001", "Y", "Y", "RST-OFAC", True),
              (t.field("ACCT").strip(), t.field("BUYB").strip(), t.field("SELB").strip(), t.field("ARST").strip(),
               "RST-OFAC" in lines(t)[12] and "ACTIVE" in lines(t)[12]))
        t.key("ACCT", "AC00009999").press("ENTER")
        check("unknown account", "ACCOUNT AC00009999 NOT FOUND", msg(t))
        t.key("ACCT", "AC00009001").press("ENTER")
        t.press("PF2")
        check("CL04 PF2 -> CL02 summary of the account's client", ("CL02", "CL00003090"),
              (head(t), t.field("CLID").strip()))
        t.press("PF3")
        check("CL02 PF3 -> back to CL04", ("CL04", "AC00009001"), (head(t), t.field("ACCT").strip()))
        t.press("PF3")
        check("CL04 PF3 -> account list (the caller)", ("CL03", "CL00003090"), (head(t), t.field("CLID").strip()))
        t.press("PF3")
        check("CL03 PF3 -> summary", "CL02", head(t))
        t.press("PF3")
        check("CL02 PF3 -> account list (CL03 PF2 had opened this summary)", "CL03", head(t))
        t.press("PF3")
        check("CL03 PF3 -> search (A on the search row)", "CL01", head(t))
        t.press("PF3")
        check("CL01 PF3 ends the session", (True, None), ("CLI SESSION ENDED" in t.screen_text(), t.next_transid))
        u = reg.terminal(USER)
        u.start("CL04")
        check("CL04 typed directly asks for an account", "TYPE AN ACCOUNT NUMBER", msg(u))
        u = reg.terminal(USER)
        u.start("CL03")
        check("CL03 typed directly asks for a client", "TYPE A CLIENT ID", msg(u))

        # ---- restriction maintenance CL05 (CLISP009) ---------------------
        cleanup()
        cli06(reg, head, lines)
        cli07(reg, head, lines)
        cli08(reg, head, lines)
        v = reg.terminal(USER)
        v.start("CL01")
        v.key("SEL02", "A").press("ENTER")
        check("A on a middle row -> CL03 account list (not the summary)", ("CL03", allc[1]),
              (head(v), v.field("CLID").strip()))
        acct2 = lines(v)[5][4:14]
        v.key("SEL01", "R").press("ENTER")
        check("R on an account -> CL05 restriction maintenance", ("CL05", acct2, "NONE"),
              (head(v), v.field("ACCT").strip(), v.field("ARST").strip()))
        m5 = lambda: lines(v)[21].strip()
        v.key("ACT", "a").key("CODE", "rst-legl").key("REASON", "court order 12").press("PF5")
        db = psql(f"SELECT code || '|' || eff_to FROM wcl_cli.cli_restriction WHERE account_no = '{acct2}'")
        check("PF5 add RST-LEGL via CLISP009 (open-ended row written)",
              ("RST-LEGL", True, "RST-LEGL|9999-12-31", True),
              (v.field("ARST").strip(), m5().startswith("CLISP009: RST-LEGL ADDED"), db,
               "RST-LEGL  ACTIVE" in lines(v)[7]))
        v.key("ACT", "A").key("CODE", "RST-KYC").key("REASON", "x").press("PF5")
        check("system-owned code refused by CLISP009 (1030), entry kept", ("RST-KYC", True, "A"),
              (v.field("CODE").strip(), m5().startswith("CLISP009 1030"), v.field("ACT").strip()))
        v.key("ACT", "A").key("CODE", "RST-FRZE").press("PF5")
        check("add without a reason refused", "A REASON IS REQUIRED TO ADD A RESTRICTION", m5())
        v.key("ACT", "A").key("CODE", "RST-FRZE").key("REASON", "r").key("EFFTO", "2027-01-01").press("PF5")
        check("bad end date refused", "END DATE MUST BE YYYYMMDD", m5())
        v.key("ACT", "Z").key("CODE", "RST-FRZE").press("PF5")
        check("bad action refused", "ACTION MUST BE A (ADD) OR R (REMOVE)", m5())
        v.key("ACT", "A").key("CODE", "RST-ESCH").key("REASON", "escheat review").key("EFFTO", "20270630").press("PF5")
        db = psql(f"SELECT eff_to FROM wcl_cli.cli_restriction WHERE account_no = '{acct2}' AND code = 'RST-ESCH'")
        check("add RST-ESCH with end date", ("RST-ESCH RST-LEGL", "2027-06-30", True),
              (" ".join(sorted(v.field("ARST").split())), db, "2027-06-30" in lines(v)[7] + lines(v)[8]))
        v.key("ACT", "R").key("CODE", "RST-LEGL").press("ENTER")
        check("ENTER with an entry does not apply it", ("ENTRY NOT APPLIED - PRESS PF5 TO APPLY", "RST-LEGL"),
              (m5(), v.field("CODE").strip()))
        v.key("ACT", "R").key("CODE", "RST-LEGL").press("PF5")
        db = psql(f"SELECT eff_to < CURRENT_DATE FROM wcl_cli.cli_restriction WHERE account_no = '{acct2}' AND code = 'RST-LEGL'")
        check("PF5 remove RST-LEGL: row ended yesterday, history kept",
              ("RST-ESCH", True, "t", True),
              (v.field("ARST").strip(), m5().startswith("CLISP009: RST-LEGL LIFTED"), db,
               any("RST-LEGL  ENDED" in l for l in lines(v)[7:13])))
        v.key("ACT", "R").key("CODE", "RST-LEGL").press("PF5")
        check("remove a code that is not active refused", True, m5().startswith("CLISP009 1404"))
        v.key("ACT", "R").key("CODE", "RST-ESCH").press("PF5")
        v.press("PF4")
        check("CL05 PF4 -> CL04 account detail, no active restriction", ("CL04", acct2, "NONE"),
              (head(v), v.field("ACCT").strip(), v.field("ARST").strip()))
        v.press("PF5")
        check("CL04 PF5 -> CL05", ("CL05", acct2), (head(v), v.field("ACCT").strip()))
        v.press("PF3")
        check("CL05 PF3 -> CL04 (caller)", "CL04", head(v))
        v.press("PF3")
        check("CL04 PF3 -> CL05 (caller)", "CL05", head(v))
        v.press("PF3")
        check("CL05 PF3 -> account list", ("CL03", allc[1]), (head(v), v.field("CLID").strip()))
        cleanup()
    except Exception as e:  # noqa
        import traceback; traceback.print_exc()
        FAILS.append(f"exception {e}")
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
