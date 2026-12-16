#!/usr/bin/env python3
"""RPT monthly / quarterly client statement composer (JRPTSTMP / RPTR1800).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Golden calendar through 2026-03-31 (business date 2026-04-01). March 2026 is a quarter end, so the
default cycle is quarterly (RPT-BR-001):
  quarterly: 8 accounts with March activity + AC00009020 (margin debit, quarterly position) = 9 statements;
             3 accounts opened 2026-03-18 without position or balance are not due; ERR00001 (house) excluded.
  monthly M202603: the 8 activity accounts only.
  value-change summary foots (RPT-BR-002, GS-46): AC00003388 134,947.50 - 147.50 = 134,800.00.
  holdings (RPT-BR-003): TFAC of AC00004417 MV 52,716.00 basis 52,843.72 unrealised -127.72 covered.
  activity: the cancelled BLPK sale and its rebooking on AC00003388.
  index (RPT-BR-061): STMTQ / STMTM entries, class 17A4B, hot until 2028-04-01, retain until 2032-04-01.
  rerun publishes nothing new; REPRINT adds sequence 02; bad PARMs end RC 12.
  part 2: realised gains from POS.RELIEF (AC00009011 TFAC long-term 2,236.80; the reversed BLPK reliefs of
  AC00003388 are shown but excluded), asset allocation, tax lot detail, trade confirmation details (capacity,
  solicited, accrued interest on the NWND31 purchase 1,341.67), income year to date, account notices
  (AC00009001 OFAC restriction), household summary on the control report.
Usage: python3 tests/apps/rpt/test_rptstmt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import re, shutil, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
sys.path.insert(0, str(ROOT / "tests/apps/rsk"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from test_rskcall import inbox  # noqa: E402

STMT, CTL = "WCL.RPT.JRPTSTMP.STATEMENTS", "WCL.RPT.JRPTSTMP.STMTCTL"


def docs(work):
    cb, recs, _ = ksds(work, "WCL.RPT.DOCINDX.KSDS", "RPTCDIDX")
    out = {}
    for r in recs:
        t = str(cb.get(r, "DX-DOC-TYPE")).strip()
        if t.startswith("STMT"):
            k = (t, str(cb.get(r, "DX-ACCOUNT-NO")).strip(), int(cb.get(r, "DX-SEQ")))
            out[k] = tuple(str(cb.get(r, f)).strip() for f in
                           ("DX-PERIOD", "DX-DELIVERY", "DX-STATUS", "DX-RET-CLASS", "DX-HOT-UNTIL",
                            "DX-RETAIN-UNTIL", "DX-AMOUNT"))
    return out


def statements(lines):
    """Split the print stream into {account: [lines]}."""
    out, cur = {}, None
    for ln in lines:
        if ln.startswith(" ACCOUNT "):
            cur = ln.split()[1]
            out.setdefault(cur, [])
        if cur:
            out[cur].append(ln)
    return out


def job(run, parm=None):
    """Run JRPTSTMP; returns the step condition code from the job log."""
    args = ["job", "JRPTSTMP"]
    if parm is not None:
        args += ["--sym", "SPARM=" + parm]
    out = run(*args).stdout
    m = re.search(r"RPTR1800\s+- STEP WAS EXECUTED - COND CODE (\d+)", out)
    if m:
        return int(m.group(1))
    return 16 if "ABEND" in out else -1


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-rptstmt-"))
    try:
        work = tmp / "a"
        run = runner(work, inbox(tmp))
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260331")
        check("DAILY 03-16..03-31", 0, r.returncode)

        r = job(run)
        check("JRPTSTMP default (quarter end -> quarterly)", 0, r)
        _, lines = report(work, STMT)
        st = statements(lines)
        check("quarterly statements", ["AC00003388", "AC00004417", "AC00006120", "AC00009001",
                                       "AC00009002", "AC00009010", "AC00009011", "AC00009012",
                                       "AC00009020"], sorted(st))
        check("stream header", True, "HDR WCL.RPT.STATEMENTS" in lines[0])
        check("stream trailer", True, has([lines[-1]], "TRL STATEMENTS", "9", "PAGES", "63"))
        a = st.get("AC00003388", [])
        check("AC00003388 beginning", True, has(a, "BEGINNING VALUE 2026-03-16", "134,947.50"))
        check("AC00003388 change in MV", True, has(a, "CHANGE IN MARKET VALUE", "-147.50"))
        check("AC00003388 ending", True, has(a, "ENDING VALUE 2026-03-31", "134,800.00"))
        check("AC00003388 cancelled trade", True, has(a, "2026-03-16", "CANCELLED S BLPK"))
        check("AC00003388 rebooked trade", True, has(a, "REBOOKED S BLPK", "94,547.50"))
        b = st.get("AC00004417", [])
        check("AC00004417 TFAC holding", True,
              has(b, "TFAC", "1,250.0000", "42.1728", "52,716.00", "52,843.72", "C", "-127.72"))
        check("AC00004417 QRVX holding", True, has(b, "QRVX", "3,200.0000", "352,000.00", "288,000.00"))
        check("AC00004417 buy", True, has(b, "BOUGHT TFAC", "-52,843.72"))
        check("AC00004417 sweep", True, has(b, "SWEEP / FREE CREDIT BALANCE", "7,156.28"))
        check("disclosures SIPC", True, has(b, "MEMBER OF SIPC"))
        check("disclosures sweep banks", True, has(b, "HUDSON VALLEY TRUST BANK"))
        check("cost basis method", True, has(b, "FIRST IN, FIRST OUT (FIFO)"))
        c = st.get("AC00006120", [])
        check("bond holding", True, has(c, "NWND31", "100,000.0000", "101,375.00", "101,625.00"))
        check("bond accrued interest", True, has(c, "ACCRUED INTEREST ON BONDS"))
        check("bond estimated income", True, has(c, "NWND31", "5,250.00"))
        m = st.get("AC00009020", [])
        check("margin debit", True, has(m, "MARGIN DEBIT", "-50,000.00"))
        _, ctl = report(work, CTL)
        check("control produced", True, has(ctl, "STATEMENTS PRODUCED", "9"))
        check("control quarterly", True, has(ctl, "SELECTED - QUARTERLY POSITION", "1"))
        check("control house", True, has(ctl, "HOUSE ACCOUNTS EXCLUDED", "1"))
        check("control not due", True, has(ctl, "NOT DUE THIS CYCLE", "3"))
        check("control footing", True, has(ctl, "CONTROL FOOTING DIFFERENCE", "0.00"))
        check("control totals", True, has(ctl, "TOTAL ENDING VALUE", "1,503,394.25"))
        # ---- part 2: realised gains, allocation, lot detail, confirmations, notices, households
        e = st.get("AC00009011", [])
        check("AC00009011 realised sale", True,
              has(e, "2026-03-16 TFAC", "2024-03-05", "400.0000", "16,836.80", "14,600.00", "2,236.80", "FIFO"))
        check("AC00009011 realised total", True,
              has(e, "TOTAL (EXCLUDING REVERSED)", "16,836.80", "14,600.00", "2,236.80"))
        check("AC00009011 long-term gain", True, has(e, "LONG-TERM GAIN/LOSS THIS PERIOD", "2,236.80"))
        check("AC00009011 lot detail", True,
              has(e, "TFAC", "2024-03-05", "L", "C", "600.0000", "21,900.00", "36.5000", "3,403.68"))
        check("AC00009011 allocation equities", True, has(e, "EQUITIES", "25,303.68", "53.68"))
        check("AC00009011 allocation cash", True, has(e, "CASH AND SWEEP", "21,836.80", "46.32"))
        check("AC00003388 reversed reliefs shown", True,
              has(a, "BLPK", "2024-02-12", "11,007.19", "REVERSED")
              and has(a, "BLPK", "2025-11-03", "4,162.81", "REVERSED"))
        check("AC00003388 reversed excluded from total", True,
              has(a, "TOTAL (EXCLUDING REVERSED)", "0.00"))
        check("AC00003388 reversed count", True, has(a, "REVERSED LOT RELIEFS (CANCELLED SALES):", "2"))
        check("AC00006120 allocation bonds", True, has(c, "CORPORATE BONDS", "101,375.00", "14.52"))
        check("AC00006120 lot detail bond", True,
              has(c, "NWND31", "2026-03-16", "S", "100,000.0000", "101,625.00", "-250.00"))
        check("AC00006120 confirmation accrued interest", True,
              has(c, "TRADE CONFIRMATION DETAILS") and has(c, "NWND31", "AGT", "UNS", "2026-03-17", "1,341.67", "250.00"))
        check("AC00006120 accrued interest on trades", True, has(c, "ACCRUED INTEREST ON TRADES", "1,341.67"))
        check("AC00003388 confirmation cancelled", True, has(a, "BLPK", "AGT", "CANCELLED"))
        check("AC00006120 income year to date", True, has(c, "INCOME CREDITED YEAR TO DATE"))
        n = st.get("AC00009001", [])
        check("AC00009001 OFAC notice", True, has(n, "RESTRICTION: SANCTIONS REVIEW (OFAC)"))
        check("AC00009011 no notices", True, has(e, "ACCOUNT NOTICES") and not has(e, "RESTRICTION:"))
        check("control household summary", True, has(ctl, "HOUSEHOLD SUMMARY (STATEMENTS PRODUCED)"))
        check("control household line", True, has(ctl, "HH00003002", "1", "134,947.50", "134,800.00"))
        check("control household total", True, has(ctl, "HOUSEHOLD ENDING VALUE TOTAL", "1,503,394.25"))
        check("seven pages per statement", True, has(b, "PAGE 7") and not has(b, "PAGE 8"))

        d = docs(work)
        check("indexed statements", 9, len(d))
        check("index entry", ("20260331", "EDEL", "PUBL", "17A4B", "20280401", "20320401", "411872.28"),
              d.get(("STMTQ", "AC00004417", 1)))

        r = job(run)
        check("rerun RC", 0, r)
        check("rerun indexes nothing new", 9, len(docs(work)))
        _, lines = report(work, STMT)
        check("rerun stream empty", True, has([lines[-1]], "TRL STATEMENTS", "0"))

        r = job(run, "M202603")
        check("monthly cycle RC", 0, r)
        _, lines = report(work, STMT)
        st = statements(lines)
        check("monthly statements", 8, len(st))
        check("monthly excludes margin account", False, "AC00009020" in st)
        check("monthly heading", True, has(st.get("AC00004417", []), "MONTHLY STATEMENT"))
        check("monthly indexed separately", 17, len(docs(work)))

        r = job(run, "Q202603/REPRINT/AC00004417")
        check("reprint RC", 0, r)
        _, lines = report(work, STMT)
        st = statements(lines)
        check("reprint one account", ["AC00004417"], sorted(st))
        check("reprint marked", True, has(st.get("AC00004417", []), "REPRINT"))
        check("reprint sequence 02", True, ("STMTQ", "AC00004417", 2) in docs(work))

        r = job(run, "X202603")
        check("unknown token RC 12", 12, r)
        r = job(run, "Q202602")
        check("quarterly non quarter-end RC 12", 12, r)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print("ALL PASS" if not FAILS else f"{len(FAILS)} FAILED: {FAILS}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
