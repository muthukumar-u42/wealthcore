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
    for t in ("ord_check_result", "ord_sp_request_log", "ord_override"):
        psql(f"DELETE FROM wcl_ord.{t} WHERE order_id IN {ids}")
    psql(f"DELETE FROM wcl_ord.ord_order WHERE entered_by = '{USER}' AND channel = 'CI'")


def main() -> int:
    b = subprocess.run([sys.executable, str(ROOT / "runtime/wcbuild.py"),
                        "ORDO0000", "ORDO0100", "ORDO0200", "ORDO0400",
                        "ORDSP001", "ORDSP002", "ORDSP003", "ORDSP004", "ORDSP005", "ORDSP006"], capture_output=True, text=True)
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
        check("uninstalled screen reported", "PROGRAM ORDO0500 IS NOT INSTALLED", msg())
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
    sys.exit(main())
