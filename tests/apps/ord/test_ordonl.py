#!/usr/bin/env python3
"""ORD online screens on wc-cicssim (OE00 menu ORDO0000 / OE01 ticket ORDO0100).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Builds the BMS maps, the WCCICS shim and the two programs (EXEC CICS translated by cicstran),
then drives a 3270 conversation through the simulator against the local PostgreSQL:
  menu: fresh map, selection edit, MAPFAIL on an empty ENTER, option 3 needs an order id,
        an uninstalled target (ORDO0500 supervisor queue) is reported (PGMIDERR with RESP), CLEAR ends.
  ticket (XCTL from menu, account carried in ORDCOMM): field edit with the cursor on the bad
        field, ORDSP004 what-if -> VERIFIED with fields protected, PF12 unlock, an ORDSP004
        reject (unknown account, ORD-BR-010), PF5 -> ORDSP001 order id persisted in ord_order,
        PF4 new ticket, PF3 back to the menu with the context intact.
  translator: a command without RESP() is flagged so a failure abends (AEI9 etc.); RETURN/XCTL
        leave the program; HANDLE CONDITION is refused.
  blotter OE03 (ORDO0400 over ORDSP006): 12 more orders entered by the test user (13 with the
        ticket flow's), scope U -> page 1 holds the 10 newest (MORE), PF8 -> the 3 oldest, PF8 at the end refused, PF7 back to the
        identical page 1 (TS queue of page keys), selection rules (one row, S only, empty line),
        bad status filter (ORDSP006 1001),
        scope A from the menu account, row-table REDEFINES offset = generated map, PF3 -> menu
        deletes the page-key queue.
  detail OE02 (ORDO0200 over ORDSP005/002/003): S on a blotter row opens the order, amend edits
        (nothing typed, non-numeric, reason required with the cursor on it), ORDSP002 amend lands
        in ord_order, PF11 arms / another key disarms / PF11 twice cancels (CX, fields protected),
        PF3 back to the same blotter page; menu option 3, unknown order, OE02 typed directly.
  warnings OE06 (ORDO0600 + ORDSP007): held orders submitted by the test user are listed newest first
        (account, solicited flag, open-warning count), S opens the order's warnings, A on one warning
        records the client ack (C), PF5 acknowledges the rest (order WH -> WA, leaves the list), a solicited
        order needs the advisor rationale (R) and is rejected without its text, a PA order has nothing to
        acknowledge; PF6 on a HELD ticket and on OE02 opens the order's warnings and PF3 returns there.
Orders the test creates (entered_by ORDTST01, channel CI) are deleted at the end.
Usage: python3 tests/apps/ord/test_ordonl.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime" / "cicssim"))
USER = "ORDTST01"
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


def cleanup():
    ids = f"(SELECT order_id FROM wcl_ord.ord_order WHERE entered_by = '{USER}' AND channel = 'CI')"
    psql("UPDATE wcl_cli.cli_account SET purchases_12m = 300000 WHERE account_no = 'AC00004417'")
    for t in ("ord_check_result", "ord_sp_request_log", "ord_override"):
        psql(f"DELETE FROM wcl_ord.{t} WHERE order_id IN {ids}")
    psql(f"DELETE FROM wcl_ord.ord_order WHERE entered_by = '{USER}' AND channel = 'CI'")


def main() -> int:
    b = subprocess.run([sys.executable, str(ROOT / "runtime/wcbuild.py"),
                        "ORDO0000", "ORDO0100", "ORDO0200", "ORDO0400", "ORDO0500", "ORDO0600",
                        "ORDSP001", "ORDSP002", "ORDSP003", "ORDSP004", "ORDSP005", "ORDSP006", "ORDSP007"], capture_output=True, text=True)
    check("build maps + shim + programs", 0, b.returncode)
    if b.returncode:
        print(b.stdout + b.stderr)
        print("\n1 FAIL")
        return 1
    import cicssim
    cleanup()
    reg = cicssim.Region()
    t = reg.terminal(USER)
    msg = lambda: t.screen_text().splitlines()[21].strip()   # ORDM0000 MSG row 22
    tmsg = lambda: t.screen_text().splitlines()[20].strip()  # ORDM0100 MSG row 21
    head = lambda: t.screen_text().splitlines()[0][:5].strip()
    try:
        # ---- menu ------------------------------------------------------
        t.start("OE00")
        check("menu title", True, t.has("WEALTHCORE ORDER ENTRY - MENU"))
        check("menu user id", USER, t.field("USERID").strip())
        t.press("ENTER")
        check("empty ENTER -> MAPFAIL message", "ENTER A SELECTION (1-5)", msg())
        t.key("OPTION", "9").press("ENTER")
        check("bad selection", "SELECTION MUST BE 1-5", msg())
        t.key("OPTION", "3").press("ENTER")
        check("option 3 needs order id", "OPTION 3 NEEDS AN ORDER ID", msg())
        t.key("OPTION", "5").key("ACCT", "ac00004417").press("ENTER")
        check("option 5 -> supervisor queue OE04", ("OE04", "OE04"),
              (t.screen_text().splitlines()[0][:5].strip(), t.next_transid))
        t.press("PF3")
        check("OE04 PF3 -> menu", "OE00", t.screen_text().splitlines()[0][:5].strip())
        check("account kept + upper-cased", "AC00004417", t.field("ACCT").strip())
        check("pseudo-conversation continues", "OE00", t.next_transid)
        # ---- ticket via XCTL --------------------------------------------
        t.key("OPTION", "1").press("ENTER")
        check("XCTL to ticket", "OE01", head())
        check("ticket next transid", "OE01", t.next_transid)
        check("ORDCOMM is the fixed 600 bytes", 600, len(t.commarea))
        check("account carried in COMMAREA", "AC00004417", t.field("ACCT").strip())
        check("TIF default", "DAY", t.field("TIF").strip())
        t.key("SIDE", "B").key("SECID", "TFAC").key("QTY", "12x").key("OTYPE", "LM").press("ENTER")
        check("non-numeric quantity", "QUANTITY IS NOT NUMERIC", tmsg())
        check("cursor on quantity", (7 - 1) * 80 + 26, t.screen.cursor)
        check("raw input redisplayed", "12x", t.field("QTY").strip())
        t.key("QTY", "25").press("ENTER")
        check("limit order without price rejected by ORDSP004", True, tmsg().startswith("REJECTED 1"))
        check("still editing", "ENTRY", t.field("MODE").strip())
        t.key("LIMIT", "42.25").press("ENTER")
        check("ORDSP004 pass", "ORDSP004 ALL PRE-TRADE CHECKS PASSED", tmsg())
        check("verified mode", "VERIFIED", t.field("MODE").strip())
        check("quantity normalised", "25.0000", t.field("QTY").strip())
        check("limit normalised", "42.250000", t.field("LIMIT").strip())
        try:
            t.key("QTY", "99")
            check("verified fields protected", "refused", "typed")
        except Exception:
            check("verified fields protected", True, True)
        t.press("PF12")
        check("PF12 unlocks", ("TICKET UNLOCKED FOR CHANGE", "ENTRY"), (tmsg(), t.field("MODE").strip()))
        t.key("ACCT", "AC99999999").press("ENTER")
        check("unknown account rejected (ORD-BR-010)", True, "ORD-BR-010" in t.screen_text())
        t.key("ACCT", "AC00004417").press("ENTER")
        t.press("PF5")
        oid = t.field("ORDID").strip()
        check("submitted mode", "SUBMITTED", t.field("MODE").strip())
        check("order id shape", True, len(oid) == 16 and oid.startswith("O"))
        check("ORDSP001 message", True, tmsg().startswith(f"ORDER {oid} ACCEPTED"))
        row = psql(f"SELECT account_no, side, channel, entered_by FROM wcl_ord.ord_order WHERE order_id = '{oid}'")
        check("order persisted", f"AC00004417|B|CI|{USER}", row)
        t.press("ENTER")
        check("submitted ENTER hint", "ORDER SUBMITTED - PF4 NEW TICKET, PF3 MENU", tmsg())
        t.press("PF4")
        check("PF4 new ticket keeps account", ("", "AC00004417", "ENTRY"),
              (t.field("SIDE").strip(), t.field("ACCT").strip(), t.field("MODE").strip()))
        t.press("PF3")
        check("PF3 back to menu", "OE00", head())
        check("menu shows carried account", "AC00004417", t.field("ACCT").strip())
        t.press("CLEAR")
        check("CLEAR ends the conversation", (True, None), (t.has("ORDER ENTRY SESSION ENDED"), t.next_transid))
        # ---- blotter ----------------------------------------------------------
        import json
        md = json.loads((ROOT / "bin/maps/ORDM0400.json").read_text())["maps"]["ORDM04A"]
        offs = {f["name"]: f["off"] for f in md["fields"] if f.get("name")}
        check("row table REDEFINES offset/stride", (45, 78), (offs["SEL01"], offs["SEL02"] - offs["SEL01"]))
        b = reg.terminal(USER)
        b.start("OE01").key("ACCT", "AC00004417").key("SIDE", "B").key("SECID", "TFAC").key("OTYPE", "MK")
        for q in range(1, 13):
            b.key("QTY", str(q)).press("ENTER").press("PF5")
            ok = b.field("MODE").strip() == "SUBMITTED"
            if not ok:
                break
            b.press("PF4").key("SIDE", "B").key("SECID", "TFAC").key("OTYPE", "MK")
        check("12 more orders entered (13 with the ticket flow's)", "13", psql(f"SELECT count(*) FROM wcl_ord.ord_order WHERE entered_by = '{USER}'"))
        b.press("PF3")                                  # menu, account AC00004417 carried
        b.key("ACCT", " ").key("OPTION", "2")
        b.press("ENTER")
        row = lambda n: b.field("LIN%02d" % n)
        qty = lambda n: row(n)[33:48].strip()
        check("blotter reached", "OE03", b.screen_text().splitlines()[0][:5].strip())
        check("scope from menu account", ("A", "AC00004417"), (b.field("SCOPE").strip(), b.field("SCVAL").strip()))
        b.key("SCOPE", "U").key("SCVAL", USER).press("ENTER")
        check("page 1 newest first", ("12.0000", "3.0000"), (qty(1), qty(10)))
        check("page 1 more flag", True, "MORE" in b.field("PAGE"))
        check("page-key queue item 1", [b" " * 16], b.tsq.get("OE03" + b.termid)[:1])
        first = row(1)
        b.press("PF8")
        check("page 2 = the 3 oldest", ("2.0000", "1.0000", "25.0000", ""), (qty(1), qty(2), qty(3), row(4).strip()))
        check("page 2 header, no more", ("PAGE    2  ROWS  3", False),
              (b.field("PAGE").strip()[:18], "MORE" in b.field("PAGE")))
        b.press("PF8")
        check("PF8 at end refused", "NO MORE ORDERS", b.screen_text().splitlines()[21].strip())
        b.press("PF7")
        check("PF7 back to identical page 1", first, row(1))
        b.press("PF7")
        check("PF7 at first page refused", "ALREADY AT THE FIRST PAGE", b.screen_text().splitlines()[21].strip())
        b.key("SEL01", "S").key("SEL02", "S").press("ENTER")
        check("one selection at a time", "SELECT ONE ORDER AT A TIME", b.screen_text().splitlines()[21].strip())
        b.key("SEL03", "X").press("ENTER")
        check("only S is valid", "ONLY S (SELECT) IS VALID", b.screen_text().splitlines()[21].strip())
        oid2 = row(2)[:16]
        b.key("SEL02", "s").press("ENTER")
        dm = lambda: b.screen_text().splitlines()[20].strip()       # ORDM0200 MSG row 21
        check("S -> OE02 detail of the selected order", ("OE02", oid2, "NW", "11.0000"),
              (b.screen_text().splitlines()[0][:5].strip(), b.field("ORDID"), b.field("STAT"),
               b.field("QTY").strip()))
        check("OE02 status text", "NEW - AWAITING PRE-TRADE CHECKS", b.field("STDESC").strip())
        b.press("PF5")
        check("amend with nothing typed", "NOTHING TO AMEND - ENTER A NEW QTY, LIMIT OR TIF", dm())
        b.key("NQTY", "1x").press("PF5")
        check("amend qty not numeric", ("NEW QUANTITY IS NOT NUMERIC", "1x"), (dm(), b.field("NQTY").strip()))
        b.key("NQTY", "15").press("PF5")
        check("amend needs a reason", ("A REASON IS REQUIRED FOR AN AMENDMENT", (18 - 1) * 80 + 20),
              (dm(), b.screen.cursor))
        b.key("NQTY", "15").key("REASON", "CLIENT CALLED").press("PF5")
        check("ORDSP002 amend applied", ("15.0000", "NW", ""), (b.field("QTY").strip(), b.field("STAT"),
                                                              b.field("NQTY").strip()))
        check("amend audit (ord_order qty)", "15.0000",
              psql(f"SELECT qty FROM wcl_ord.ord_order WHERE order_id = '{oid2}'"))
        b.press("PF11")
        check("PF11 arms the cancel", f"PRESS PF11 AGAIN TO CANCEL ORDER {oid2}", dm())
        b.press("ENTER")
        check("other key disarms", ("CANCEL NOT CONFIRMED", "NW"), (dm(), b.field("STAT")))
        b.press("PF11").press("PF11")
        check("PF11 twice -> ORDSP003 cancel", ("CX", "CANCELLED (FINAL)"),
              (b.field("STAT"), b.field("STDESC").strip()))
        try:
            b.key("NQTY", "9")
            check("final order: amend fields protected", "refused", "typed")
        except Exception:
            check("final order: amend fields protected", True, True)
        b.press("PF11")
        check("final order: no second cancel", "CX", b.field("STAT"))
        b.press("PF3")
        check("PF3 -> blotter, same page, row shows CX", ("OE03", first[:16], "CX"),
              (b.screen_text().splitlines()[0][:5].strip(), row(1)[:16], row(2)[65:67]))
        b.key("STAT", "ZZ").press("ENTER")
        check("bad status filter -> ORDSP006 1001", True, b.screen_text().splitlines()[21].strip().startswith("1001"))
        b.key("STAT", "NW").press("ENTER")
        check("status NW filter keeps the test orders", "12.0000", qty(1))
        b.press("PF3")
        check("PF3 -> menu, page-key queue deleted", ("OE00", None),
              (b.screen_text().splitlines()[0][:5].strip(), b.tsq.get("OE03" + b.termid)))
        # ---- OE02 from the menu (option 3) and typed directly -------------------
        b.key("OPTION", "3").key("ORDID", oid2.lower()).press("ENTER")
        check("menu option 3 -> OE02", ("OE02", oid2, "CX"),
              (b.screen_text().splitlines()[0][:5].strip(), b.field("ORDID"), b.field("STAT")))
        b.press("PF3")
        check("OE02 PF3 -> back to the menu", "OE00", b.screen_text().splitlines()[0][:5].strip())
        d = reg.terminal(USER)
        d.start("OE02")
        check("OE02 without an order -> menu with a hint", ("OE00", "OE02 NEEDS AN ORDER ID - USE OPTION 3"),
              (d.screen_text().splitlines()[0][:5].strip(), d.screen_text().splitlines()[21].strip()))
        d.key("OPTION", "3").key("ORDID", "O000000000000000").press("ENTER")
        check("OE02 unknown order", "ORDER O000000000000000 NOT FOUND", d.screen_text().splitlines()[20].strip())
        # ---- suitability warnings OE06 (ORDO0600 / ORDSP007) ------------------------
        wm = lambda: w.screen_text().splitlines()[20].strip()
        w = reg.terminal(USER)
        w.start("OE00")
        w.key("OPTION", "1").key("ACCT", "AC00009002").press("ENTER")
        for f, v in (("SIDE", "B"), ("SECID", "ZLVG3X"), ("QTY", "100"), ("OTYPE", "MK"), ("SOLIC", "U")):
            w.key(f, v)
        w.press("ENTER").press("PF5")
        held_u = w.field("ORDID").strip()
        check("held ticket shows HELD and PF6", ("HELD", "PF6=ACKNOWLEDGE WARNINGS  PF4=NEW TICKET  PF3=MENU"),
              (w.screen_text().splitlines()[0][60:70].strip(), w.screen_text().splitlines()[23].strip()))
        w.press("PF6")
        check("ticket PF6 -> OE06 warnings of the held order", ("OE06", held_u, "WH", "HELD - CLIENT ACKNOWLEDGEMENT (C)"),
              (w.screen_text().splitlines()[0][:5].strip(), w.field("ORDID").strip(), w.field("SUIT").strip(),
               w.field("MODE").strip()))
        lines = w.screen_text().splitlines()
        check("two open warnings ORD-BR-030 / ORD-BR-032", True,
              "ORD-BR-030" in lines[6] and "OPEN" in lines[6] and "ORD-BR-032" in lines[7] and "OPEN" in lines[7])
        check("ack type defaulted to C", "C", w.field("ACKTYPE").strip())
        w.key("SEL01", "A").press("ENTER")
        check("A on ORD-BR-030 -> ORDSP007 client ack", (True, "WH", "ORD-BR-030:C"),
              (wm().startswith(f"ORDER {held_u} 1 WARNING(S) ACKNOWLEDGED"), w.field("SUIT").strip(),
               psql(f"SELECT c.rule_id || ':' || COALESCE(c.ack_type, '-') FROM wcl_ord.ord_check_result c"
                    f" WHERE order_id = '{held_u}' AND rule_id = 'ORD-BR-030'")))
        check("SEL01 acknowledged -> C by user, SEL02 still open", (True, True),
              ("C ORDTST" in w.screen_text().splitlines()[6], "OPEN" in w.screen_text().splitlines()[7]))
        check("ack stored (ack_type C, order still WH)", "C|WH",
              psql(f"SELECT c.ack_type || '|' || o.suit_result FROM wcl_ord.ord_check_result c JOIN wcl_ord.ord_order o"
                   f" USING (order_id) WHERE c.order_id = '{held_u}' AND c.rule_id = 'ORD-BR-030'"))
        w.press("PF5")
        check("PF5 -> remaining warning acknowledged, order WA", ("WA", "WARNED AND ACKNOWLEDGED"),
              (w.field("SUIT").strip(), w.field("MODE").strip()))
        w.press("PF3")
        check("OE06 PF3 -> back to the ticket", "OE01", w.screen_text().splitlines()[0][:5].strip())

        # solicited held order: advisor rationale with text
        held_s = psql("SELECT order_id FROM wcl_ord.ord_order WHERE entered_by = 'ORDTST01' LIMIT 0")
        w2 = reg.terminal(USER)
        w2.start("OE00")
        w2.key("OPTION", "1").key("ACCT", "AC00004417").press("ENTER")
        for f, v in (("SIDE", "B"), ("SECID", "ZLVG3X"), ("QTY", "10"), ("OTYPE", "MK"), ("SOLIC", "S")):
            w2.key(f, v)
        w2.press("ENTER").press("PF5")
        held_s = w2.field("ORDID").strip()
        w2.press("PF6")
        wm2 = lambda: w2.screen_text().splitlines()[20].strip()
        check("solicited held order: rationale (R) default", ("HELD - ADVISOR RATIONALE (R)", "R"),
              (w2.field("MODE").strip(), w2.field("ACKTYPE").strip()))
        w2.press("PF5")
        check("rationale without text rejected by ORDSP007", True, wm2().startswith("REJECTED 1001"))
        w2.key("ACKTEXT", "CLIENT WANTS LEVERAGED EXPOSURE").press("PF5")
        check("rationale with text -> WA", ("WA", "R|CLIENT WANTS LEVERAGED EXPOSURE"),
              (w2.field("SUIT").strip(),
               psql(f"SELECT ack_type || '|' || ack_text FROM wcl_ord.ord_check_result WHERE order_id = '{held_s}'"
                    " AND rule_id = 'ORD-BR-030'")))
        w2.press("PF4")
        check("PF4 -> held-order list without the acknowledged orders", True,
              "HELD-ORDER LIST" in w2.screen_text() and held_u not in w2.screen_text()
              and held_s not in w2.screen_text())
        w2.key("ORDID", held_u.lower()).press("ENTER")
        check("order id typed on the list -> its warnings (acknowledged)", ("WARNED AND ACKNOWLEDGED", held_u),
              (w2.field("MODE").strip(), w2.field("ORDID").strip()))
        w2.key("ORDID", "O000000000000000").press("ENTER")
        check("unknown order id", "ORDER O000000000000000 NOT FOUND", wm2())
        w2.press("PF3")
        check("OE06 PF3 -> back to the ticket it came from", "OE01", w2.screen_text().splitlines()[0][:5].strip())

        # held-order list (typed OE06): the new held order is listed, S opens it
        w4 = reg.terminal(USER)
        w4.start("OE00")
        w4.key("OPTION", "1").key("ACCT", "AC00009002").press("ENTER")
        for f, v in (("SIDE", "B"), ("SECID", "ZLVG3X"), ("QTY", "100"), ("OTYPE", "MK"), ("SOLIC", "U")):
            w4.key(f, v)
        w4.press("ENTER").press("PF5")
        held_l = w4.field("ORDID").strip()
        w5 = reg.terminal(USER)
        w5.start("OE06")
        ls = w5.screen_text()
        row = [l for l in ls.splitlines() if held_l in l]
        check("typed OE06 -> held-order list with the new order (2 open)", True,
              "HELD-ORDER LIST" in ls and len(row) == 1 and "AC00009002" in row[0]
              and row[0].rstrip().endswith(" 2") and "NO" not in row[0][33:40])
        check("list header ends in WA", True, ls.splitlines()[5].rstrip().endswith("WA"))
        r0 = [i for i, l in enumerate(ls.splitlines()) if held_l in l][0] - 5
        w5.key(f"SEL{r0:02d}", "X").press("ENTER")
        check("invalid list selection", True,
              w5.screen_text().splitlines()[20].strip() == "ONLY S (SELECT) IS VALID")
        w5.key(f"SEL{r0:02d}", "S").press("ENTER")
        check("S on the row -> its warnings", ("HELD - CLIENT ACKNOWLEDGEMENT (C)", held_l),
              (w5.field("MODE").strip(), w5.field("ORDID").strip()))
        w5.key("SEL02", "A").press("ENTER")
        check("A on ORD-BR-032 -> acknowledged, suit still WH", (True, "WH"),
              ("1 STILL OPEN" in w5.screen_text().splitlines()[20], w5.field("SUIT").strip()))
        w5.key("ACKTYPE", "R").press("PF5")
        check("wrong ack type for an unsolicited order rejected", ("WH", True),
              (w5.field("SUIT").strip(), w5.screen_text().splitlines()[20].strip().startswith("REJECTED")))
        w5.key("ACKTYPE", "C").press("PF5")
        check("PF5 with C -> all acknowledged", "WA", w5.field("SUIT").strip())
        # OE02 PF6 -> warnings -> PF3 back to OE02
        w3 = reg.terminal(USER)
        w3.start("OE00")
        w3.key("OPTION", "3").key("ORDID", held_u).press("ENTER")
        w3.press("PF6")
        check("OE02 PF6 -> OE06", ("OE06", held_u), (w3.screen_text().splitlines()[0][:5].strip(), w3.field("ORDID").strip()))
        w3.press("PF3")
        check("PF3 -> back to OE02", ("OE02", held_u), (w3.screen_text().splitlines()[0][:5].strip(), w3.field("ORDID").strip()))
        # held-order list paging and menu option 4
        w6 = reg.terminal(USER)
        for _ in range(9):
            w6.start("OE00")
            w6.key("OPTION", "1").key("ACCT", "AC00009002").press("ENTER")
            for f, v in (("SIDE", "B"), ("SECID", "ZLVG3X"), ("QTY", "100"), ("OTYPE", "MK"), ("SOLIC", "U")):
                w6.key(f, v)
            w6.press("ENTER").press("PF5")
        held_ids = psql(f"SELECT string_agg(order_id, ',' ORDER BY order_id DESC) FROM wcl_ord.ord_order"
                        f" WHERE entered_by = '{USER}' AND channel = 'CI' AND status = 'NW'"
                        " AND suit_result = 'WH'").split(",")
        w7 = reg.terminal(USER)
        w7.start("OE00")
        w7.key("OPTION", "4").press("ENTER")
        p1 = [w7.screen_text().splitlines()[i][4:20] for i in range(6, 14)]
        check("menu option 4 -> OE06 held-order list page 1 (8 newest, MORE)", (held_ids[:8], True, True),
              (p1, "PAGE  1" in w7.screen_text().splitlines()[14] and "MORE" in w7.screen_text().splitlines()[14],
               len(held_ids) >= 9))
        w7.press("PF8")
        check("PF8 -> page 2 starts with the 9th held order", (held_ids[8], True),
              (w7.screen_text().splitlines()[6][4:20], "PAGE  2" in w7.screen_text().splitlines()[14]))
        w7.press("PF8")
        check("PF8 on the last page refused", True, "NO MORE HELD ORDERS" in w7.screen_text().splitlines()[20])
        w7.press("PF7")
        check("PF7 -> page 1 again", held_ids[:8], [w7.screen_text().splitlines()[i][4:20] for i in range(6, 14)])
        w7.press("PF7")
        check("PF7 on page 1 refused", True, "ALREADY AT THE FIRST PAGE" in w7.screen_text().splitlines()[20])
        w7.press("PF3")
        check("OE06 PF3 from the menu -> menu", "OE00", w7.screen_text().splitlines()[0][:5].strip())
        # account scope: menu account limits the list to that account
        w8 = reg.terminal(USER)
        w8.start("OE00")
        w8.key("OPTION", "4").key("ACCT", "AC00004417").press("ENTER")
        rows8 = [w8.screen_text().splitlines()[i] for i in range(6, 14) if w8.screen_text().splitlines()[i].strip()]
        check("menu option 4 with an account -> only that account's held orders", True,
              "ACCOUNT AC00004417" in w8.screen_text() and all("AC00004417" in r for r in rows8))
        # ---- supervisor review queue OE04 (ORDO0500) -----------------------
        psql("UPDATE wcl_cli.cli_account SET purchases_12m = 1840000 WHERE account_no = 'AC00004417'")
        rv = []
        q = reg.terminal(USER)
        for _ in range(2):
            q.start("OE00")
            q.key("OPTION", "1").key("ACCT", "AC00004417").press("ENTER")
            for f, v in (("SIDE", "B"), ("SECID", "QRVX"), ("QTY", "10"), ("OTYPE", "MK"), ("SOLIC", "U")):
                q.key(f, v)
            q.press("ENTER").press("PF5")
            rv.append(q.field("ORDID").strip())
        qm = lambda t: t.screen_text().splitlines()[20].strip()
        sup = reg.terminal("ORDSUP01")
        sup.start("OE00")
        sup.key("OPTION", "5").press("ENTER")
        qs = sup.screen_text().splitlines()
        rows = [l for l in qs[6:14] if l.strip()]
        check("menu option 5 -> OE04 review queue: ORD-BR-036 orders PENDING", True,
              qs[0][:5].strip() == "OE04" and len(rows) == 2
              and all(r.rstrip().endswith("PENDING") and "AC00004417" in r for r in rows)
              and rv[0] in rows[1] and rv[1] in rows[0])
        ent = reg.terminal(USER)
        ent.start("OE04")
        ent.key("SEL01", "S").press("ENTER")
        check("S -> review detail, pending, ORD-BR-036 hit", ("PENDING SUPERVISOR REVIEW BR-036", rv[1], True),
              (ent.field("MODE").strip(), ent.field("ORDID").strip(), "ORD-BR-036" in ent.screen_text().splitlines()[6]))
        ent.key("RSNCODE", "RVOK").key("REASON", "SELF REVIEW").press("PF5")
        check("SOD-03: the entering user cannot review own order", (True, "0"),
              (qm(ent).startswith(f"SOD-03 {USER} ENTERED ORDER {rv[1]}"),
               psql(f"SELECT count(*) FROM wcl_ord.ord_override WHERE order_id = '{rv[1]}'")))
        sup.key("SEL01", "S").press("ENTER")
        sup.press("PF5")
        check("PF5 without a review code rejected", "REVIEW CODE MUST BE RVOK OR RVES", qm(sup))
        sup.key("RSNCODE", "RVOK").press("PF5")
        check("PF5 without a reason text rejected", "REVIEW NEEDS A REASON TEXT", qm(sup))
        sup.key("RSNCODE", "rves").key("REASON", "REFER TO COMPLIANCE").press("PF5")
        check("supervisor records RVES -> ORD_OVERRIDE", (f"ORDER {rv[1]} REVIEW RVES RECORDED BY ORDSUP01",
              "REVIEWED BY ORDSUP01", "ORDSUP01|RVES REFER TO COMPLIANCE", "REVIEW: RVES REFER TO COMPLIANCE"),
              (qm(sup), sup.field("MODE").strip(),
               psql(f"SELECT approver || '|' || reason FROM wcl_ord.ord_override WHERE order_id = '{rv[1]}'"
                    " AND rule_id = 'ORD-BR-036'"),
               sup.screen_text().splitlines()[21].strip()))
        sup.press("PF5")
        check("second review refused", (f"ORDER {rv[1]} ALREADY REVIEWED BY ORDSUP01", "1"),
              (qm(sup), psql(f"SELECT count(*) FROM wcl_ord.ord_override WHERE order_id = '{rv[1]}'")))
        sup.press("PF6")
        check("OE04 PF6 -> OE06 warnings of the order", ("OE06", rv[1], True),
              (sup.screen_text().splitlines()[0][:5].strip(), sup.field("ORDID").strip(),
               "ORD-BR-036" in sup.screen_text().splitlines()[6]))
        sup.press("PF3")
        check("OE06 PF3 -> back to OE04", ("OE04", rv[1]), (sup.screen_text().splitlines()[0][:5].strip(), sup.field("ORDID").strip()))
        sup.press("PF2")
        check("OE04 PF2 -> OE02", ("OE02", rv[1]), (sup.screen_text().splitlines()[0][:5].strip(), sup.field("ORDID").strip()))
        sup.press("PF3")
        check("OE02 PF3 -> back to OE04", "OE04", sup.screen_text().splitlines()[0][:5].strip())
        sup.press("PF4")
        rows = [l for l in sup.screen_text().splitlines()[6:14] if l.strip()]
        check("PF4 -> queue shows REVIEWED / PENDING", (True, True),
              (rv[1] in rows[0] and rows[0].rstrip().endswith("REVIEWED"),
               rv[0] in rows[1] and rows[1].rstrip().endswith("PENDING")))
        sup.key("ORDID", rv[0].lower()).press("ENTER")
        check("order id typed on the queue -> its review", ("PENDING SUPERVISOR REVIEW BR-036", rv[0]),
              (sup.field("MODE").strip(), sup.field("ORDID").strip()))
        sup.key("ORDID", rv[0]).press("ENTER")
        sup.key("RSNCODE", "RVOK").key("REASON", "TURNOVER EXPLAINED").press("PF5")
        check("second order reviewed RVOK", "ORDSUP01|RVOK TURNOVER EXPLAINED",
              psql(f"SELECT approver || '|' || reason FROM wcl_ord.ord_override WHERE order_id = '{rv[0]}'"))
        sup.key("ORDID", "O000000000000000").press("ENTER")
        check("unknown order id", "ORDER O000000000000000 NOT FOUND", qm(sup))
        sup.press("PF3")
        check("OE04 PF3 -> menu", "OE00", sup.screen_text().splitlines()[0][:5].strip())
        psql("UPDATE wcl_cli.cli_account SET purchases_12m = 300000 WHERE account_no = 'AC00004417'")
        # ---- translator contract ------------------------------------------
        import cicstran
        cbl = lambda body: cicstran.translate_cmd(body)
        check("no RESP -> abend flag", True, any("MOVE -1 TO WCB-RESP2" in x for x in cbl("RECEIVE MAP('M') MAPSET('S')")))
        check("RESP -> no abend flag", False, any("WCB-RESP2" in x and "-1" in x
                                                  for x in cbl("RECEIVE MAP('M') RESP(R)")))
        check("RETURN leaves the program", "GOBACK", cbl("RETURN TRANSID('OE00')")[-1].strip())
        try:
            cbl("HANDLE CONDITION MAPFAIL(X)")
            check("HANDLE CONDITION refused", "error", "translated")
        except cicstran.TranslateError:
            check("HANDLE CONDITION refused", True, True)
    finally:
        cleanup()
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
