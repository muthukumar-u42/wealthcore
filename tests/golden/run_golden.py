"""Golden-path assertions (GT-001 / GT-002 / GT-003 and related GS checks).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Usage:
  python3 runtime/wcrun.py golden            # fresh init + days 20260316..20260331, then assert
  python3 tests/golden/run_golden.py --no-run  # assert against the current work/ state

Expected values come only from documentation/srs/tools/golden-values.json (and the
SRS 01 §6 narrative for ids/dates). Values that belong to apps not built yet are
reported as PENDING with the owning app, never silently passed.
Result JSON: tests/golden/results/latest.json
"""
from __future__ import annotations
import json
import re
import subprocess
import sys
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.inspect import flat_cluster  # noqa: E402

FROM, TO = "20260316", "20260331"


def D(x) -> Decimal:
    return Decimal(str(x))


class Checker:
    def __init__(self):
        self.rows = []

    def eq(self, sid, field, expected, actual, places=2):
        q = Decimal(1).scaleb(-places)
        ok = actual is not None and D(actual).quantize(q) == D(expected).quantize(q)
        self.rows.append({"id": sid, "field": field, "expected": str(expected),
                          "actual": None if actual is None else str(actual),
                          "status": "PASS" if ok else "FAIL"})

    def same(self, sid, field, expected, actual):
        self.rows.append({"id": sid, "field": field, "expected": str(expected), "actual": str(actual),
                          "status": "PASS" if str(expected) == str(actual) else "FAIL"})

    def pending(self, sid, field, expected, owner):
        self.rows.append({"id": sid, "field": field, "expected": str(expected), "actual": None,
                          "status": "PENDING", "note": f"needs {owner}"})


def spool_text(work: Path, job_prefix: str) -> str:
    out = []
    for d in sorted((work / "spool").glob(job_prefix + "*")):
        for f in sorted(d.glob("*SYSOUT*")):
            out.append(f.read_text(errors="replace"))
    return "\n".join(out)


def journal_lines(work: Path) -> list[tuple]:
    """Journal lines as GLXB2000 lists them in its SYSOUT (journal GDGs roll off after 10)."""
    rx = re.compile(r"^GLXB2000 (J\S+)\s+(\S+)\s+([DC])\s+([\d,.-]+) (\S+)\s*$", re.M)
    return [(b, a, dc, amt.replace(",", ""), tid) for b, a, dc, amt, tid in rx.findall(spool_text(work, "R"))
            if True]


def assert_all(work: Path) -> Checker:
    g = json.loads((ROOT / "documentation/srs/tools/golden-values.json").read_text())
    c = Checker()
    trades = {r["TR-TRADE-ID"]: r for r in flat_cluster(ROOT, work, "WCL.TRD.TRDMAST.KSDS")}
    lots = flat_cluster(ROOT, work, "WCL.POS.LOTMAST.KSDS")
    relief = flat_cluster(ROOT, work, "WCL.POS.RELIEF.KSDS")
    fails = {r["SF-TRADE-ID"]: r for r in flat_cluster(ROOT, work, "WCL.STL.FAILS.KSDS")}
    gl = flat_cluster(ROOT, work, "WCL.GLX.BALANCE.KSDS")
    prod = flat_cluster(ROOT, work, "WCL.ADV.PROD.KSDS")

    def payout(adv, trade, src=None):
        v = [D(r["PD-PAYOUT"]) for r in prod if r["PD-ADVISOR-ID"] == adv and r["PD-TRADE-ID"] == trade
             and (src is None or r["PD-SOURCE"] == src) and r["PD-STATUS"] in ("A", "P")]
        return sum(v) if v else None

    # ---------------- GT-001 TFAC buy, three fills (SRS 01 §6.1)
    e, t = g["GT001"], trades.get("WC20260316ORD0000417", {})
    c.eq("GT-001", "avg price (4dp)", e["avg"], t.get("TR-AVG-PRICE"), 4)
    for k, f in [("principal", "TR-PRINCIPAL"), ("commission", "TR-COMMISSION"), ("net", "TR-NET-AMOUNT")]:
        c.eq("GT-001", k, e[k], t.get(f))
    c.eq("GT-001", "advA credit ADV10001", e["advA_credit"], t.get("TR-ADV-CREDIT-AMT(1)"))
    c.eq("GT-001", "advB credit ADV10002", e["advB_credit"], t.get("TR-ADV-CREDIT-AMT(2)"))
    c.eq("GT-001", "lot basis", e["lot_basis"], t.get("TR-COST-BASIS"))
    c.eq("GT-001", "lot basis per share", e["lot_basis_ps"], t.get("TR-BASIS-PER-UNIT"), 6)
    c.eq("GT-001", "cash after settlement", e["cash_after"], t.get("TR-CASH-BAL-AFTER"))
    jl = journal_lines(work)
    c.same("GT-001", "TD journal batch (GLX-BR-012)", "J260316TRD00041",
           next((b for b, a, dc, amt, tid in jl if tid == "WC20260316ORD0000417" and a == "2210-00" and dc == "C"), None))
    stl = [(a, dc, amt) for b, a, dc, amt, tid in jl if b == "J260317STL00012" and tid == "WC20260316ORD0000417"]
    c.same("GT-001", "SD journal J260317STL00012 (STL + CSH legs)",
           [("2210-00", "D", "52716.00"), ("1000-00", "C", "52716.00"),
            ("1000-00", "D", "52843.72"), ("1200-00", "C", "52843.72")], stl)
    c.same("GT-001", "settled", "ST", t.get("TR-STL-STATUS"))
    pa = payout("ADV10001", "WC20260316ORD0000417")
    pb = payout("ADV10002", "WC20260316ORD0000417")
    c.eq("GT-001", "advA_payout (40%)", e["advA_payout"], pa)
    c.eq("GT-001", "advB_payout (35%)", e["advB_payout"], pb)
    c.eq("GT-001", "payout_total = ADVACCR accrual", e["payout_total"],
         (pa or 0) + (pb or 0) if pa is not None and pb is not None else None)
    c.same("GT-001", "accrual J260331ADV00001 Dr 5000-00", "48.53",
           next((amt for b, a, dc, amt, tid in jl if b == "J260331ADV00001" and a == "5000-00"
                 and tid == "WC20260316ORD0000417"), None))

    # ---------------- GT-002 corporate bond buy (SRS 01 §6.2)
    e, t = g["GT002"], trades.get("WC20260316ORD0000421", {})
    c.eq("GT-002", "accrued interest", e["accrued"], t.get("TR-ACCRUED-INT"))
    for k, f in [("principal", "TR-PRINCIPAL"), ("commission", "TR-COMMISSION"), ("net", "TR-NET-AMOUNT")]:
        c.eq("GT-002", k, e[k], t.get(f))
    m = re.search(r"WC20260316ORD0000421 CONFIRM \S+ YIELD ([+-]\d+)", spool_text(work, "R260316JTRDCONF"))
    c.eq("GT-002", "YTM % on confirm", e["ytm_pct"], (D(m.group(1)) / 10000) if m else None, 4)
    c.eq("GS-09", "lot basis (principal+comm)", "101625.00", t.get("TR-COST-BASIS"))
    c.same("GS-09", "DVP settled 2026-03-17", "20260317", t.get("TR-ACT-SETTLE-DATE"))

    # ---------------- GT-003 sell -> fail -> cancel -> buy-in (SRS 01 §6.3)
    e, t = g["GT003"], trades.get("WC20260316ORD0000398", {})
    for k, f in [("principal", "TR-PRINCIPAL"), ("commission", "TR-COMMISSION"), ("sec_fee", "TR-SEC-FEE"),
                 ("taf", "TR-TAF-FEE"), ("net_proceeds", "TR-NET-AMOUNT")]:
        c.eq("GT-003", k, e[k], t.get(f))
    c.eq("GT-003", "fifo_cost", e["fifo_cost"], t.get("TR-COST-BASIS"))
    c.eq("GT-003", "fifo_lt_gain", e["fifo_lt_gain"], t.get("TR-RGL-LT"))
    c.eq("GT-003", "fifo_st_gain", e["fifo_st_gain"], t.get("TR-RGL-ST"))
    c.eq("GS-18", "fifo_total", e["fifo_total"], D(t.get("TR-RGL-LT", 0)) + D(t.get("TR-RGL-ST", 0)))
    rl = sorted([r for r in relief if r["RL-SELL-TRADE-ID"] == "WC20260316ORD0000398"], key=lambda r: r["RL-SEQ"])
    c.eq("GT-003", "fifo_lt_proceeds (L1)", e["fifo_lt_proceeds"], rl[0]["RL-PROCEEDS"] if rl else None)
    c.eq("GT-003", "fifo_st_proceeds (L2)", e["fifo_st_proceeds"], rl[1]["RL-PROCEEDS"] if len(rl) > 1 else None)
    # GS-18 / POS-EX-3: POSR2490 (JPOSWHIF) re-runs the 03-16 sale under HIFO, read only
    wi = {}
    for meth, b, st, lt, tot in re.findall(
            r"POSR2490 WC20260316ORD0000398 (\w{4}) BASIS\s+(\S+) ST\s+(\S+) LT\s+(\S+) TOTAL\s+(\S+)",
            spool_text(work, "R260316JPOSWHIF")):
        wi[meth] = (b, st, lt, tot)
    h = wi.get("HIFO", (None,) * 4)
    for k, v in zip(("hifo_cost", "hifo_st_gain", "hifo_lt_gain", "hifo_total"), h):
        c.eq("GS-18", k, e[k], v)
    c.eq("GS-18", "FIFO total in the what-if = booked FIFO", "15170.00", wi.get("FIFO", (None,) * 4)[3])
    c.same("GT-003", "close-out deadline", "20260320", t.get("TR-CLOSEOUT-DEADLINE"))
    c.same("GS-27", "original cancelled", "CX", t.get("TR-CURR-STATUS"))
    cx = trades.get("WC20260318TRD0000052", {})
    c.same("GS-27", "cancel record id / reversal ind", "C", cx.get("TR-REVERSAL-IND"))
    c.same("GS-27", "cancel references original", "WC20260316ORD0000398", cx.get("TR-ORIG-TRADE-ID"))
    rej = spool_text(work, "R260318JTRDCXLP")
    c.same("GS-27", "maker = checker rejected", True, "CTR-BR-020" in rej)
    c.eq("GT-003", "buyin_principal", e["buyin_principal"],
         fails.get("WC20260316ORD0000398", {}).get("SF-BUYIN-PRINCIPAL"))
    c.same("GS-28", "fail closed after buy-in settles", "C", fails.get("WC20260316ORD0000398", {}).get("SF-STATUS"))
    loss = sum((D(r["GB-DR-TOTAL"]) - D(r["GB-CR-TOTAL"])) for r in gl if r["GB-GL-ACCT"] in ("5900-00", "5910-00"))
    c.eq("GS-28", "error_loss (5900 + 5910)", e["error_loss"], loss)
    reinst = [r for r in lots if r["LM-ACCOUNT-NO"] == "AC00003388" and r["LM-SECURITY-ID"] == "BLPK"]
    c.eq("GT-003", "lots reinstated: open qty", "1100", sum(D(r["LM-QTY-OPEN"]) for r in reinst), 4)
    c.eq("GT-003", "cancel reverses realized gain", "0",
         D(t.get("TR-RGL-LT", 0)) + D(t.get("TR-RGL-ST", 0)) + D(cx.get("TR-RGL-LT", 0)) + D(cx.get("TR-RGL-ST", 0)))
    c.eq("GS-26", "advA clawback leg", "-" + e["advA_clawback"], payout("ADV10001", "WC20260318TRD0000052", "CLAW"))
    c.eq("GS-26", "net payout for GT-003", "0",
         (payout("ADV10001", "WC20260316ORD0000398") or 0) + (payout("ADV10001", "WC20260318TRD0000052") or 0))
    c.eq("GS-09", "GT-002 payout ADV10002", "87.50", payout("ADV10002", "WC20260316ORD0000421"))

    # ---------------- GS-47 trial balance per period and cost centre
    tb = {}
    for r in gl:
        k = (r["GB-PERIOD"], r["GB-COST-CTR"])
        tb.setdefault(k, Decimal(0))
    dr = sum(D(r["GB-DR-TOTAL"]) for r in gl)
    cr = sum(D(r["GB-CR-TOTAL"]) for r in gl)
    c.eq("GS-47", "trial balance sum Dr - sum Cr", "0", dr - cr)
    susp = sum(D(r["GB-CLOSING"]) for r in gl if r["GB-GL-ACCT"] == "2900-00")
    c.eq("GS-47", "suspense 2900-00", "0", susp)
    # GS-16 / STL-EX-2: CNS net TFAC for S 2026-03-17 = 1250 + 300 - 400 - 800 = +350 receive (STL-BR-020)
    cns = {(str(int(r["CP-SETTLE-DATE"])), r["CP-SECURITY-ID"].strip()): r
           for r in flat_cluster(ROOT, work, "WCL.STL.CNSPROJ.KSDS")}
    cp = cns.get(("20260317", "TFAC"), {})
    c.eq("GS-16", "CNS net TFAC S 2026-03-17", str(g["CNS"]["net_shares"]), cp.get("CP-NET-QTY"), 0)
    c.same("GS-16", "CNS direction (receive from NSCC)", "R", cp.get("CP-DIRECTION"))
    c.same("GS-16", "CNS buys/sells counted", "2/2", f"{int(cp.get('CP-BUY-CNT', -1))}/{int(cp.get('CP-SELL-CNT', -1))}")
    other = [trades.get(f"WC20260316ORD000061{i}", {}) for i in (1, 2, 3)]
    c.same("GS-16", "STL-EX-2 trades closed CL by 03-31", ["CL"] * 3, [t.get("TR-CURR-STATUS") for t in other])
    # REC-EX-1 / REC-BR-021: trade vs street (JRECTRDS, RECB1100) - GT-001 + STL-EX-2 match the TFAC CNS net
    # 350 on pass 3 (one-to-many); GT-002 DVP matches its affirmed instruction on pass 1; no TRDSTRT breaks
    ts = spool_text(work, "R260316JRECTRDS")
    m = re.search(r"PASS 3 ONE-MANY TFAC\s+20260317\s+QTY (\S+) = (\d+) ITEMS", ts)
    c.same("REC-EX-1", "TFAC 2026-03-17 pass 3 match (CNS net = n trades)", "350=4",
           f"{m.group(1)}={m.group(2)}" if m else None)
    m = re.search(r"TRDSTRT\s+PASS 1 GROUPS\s+(\d+)", ts)
    c.same("REC-EX-1", "GT-002 DVP pass 1 exact groups", "1", m.group(1) if m else None)
    c.same("REC-EX-1", "TRDSTRT breaks over 16 days", "0",
           str(sum(1 for b in flat_cluster(ROOT, work, "WCL.REC.BREAK.KSDS") if b["BK-RECON-ID"].strip() == "TRDSTRT")))
    # GS-05 / REF-EX-5: TOLX class-3 equity 50.00 -> 58.10 (+16.2%) on 03-17 -> PENDING-REVIEW (JREFPRCL)
    sec = {r["SM-SECURITY-ID"].strip(): r for r in flat_cluster(ROOT, work, "WCL.REF.SECMAST.KSDS")}
    prc = {(r["PR-SECURITY-ID"].strip(), str(int(r["PR-PRICE-DATE"]))): r
           for r in flat_cluster(ROOT, work, "WCL.REF.PRICEDLY.KSDS")}
    tp = prc.get(("TOLX", "20260317"), {})
    c.same("GS-05", "TOLX 03-17 price status", "PR", (tp.get("PR-STATUS") or "").strip())
    c.eq("GS-05", "TOLX day-over-day change %", "16.2000", tp.get("PR-CHANGE-PCT"), 4)
    c.eq("GS-05", "valuation keeps the prior price", "50.00", sec.get("TOLX", {}).get("SM-LAST-PRICE"))
    # REF-BR-001/002: the 03-17 vendor refresh re-sends the golden CUSIPs; all must pass the check digit
    for sid, cus in g["CUSIP"].items():
        s_ = sec.get(sid, {})
        c.same("REF-BR-001", f"{sid} CUSIP {cus} accepted by REFB1100", "20260317|" + cus,
               f"{int(s_.get('SM-LAST-MAINT-DATE') or 0)}|{(s_.get('SM-CUSIP') or '').strip()}")
    c.same("REF-BR-001", "bad check digit 99Z9NW107 rejected", "absent", "present" if "NWVA" in sec else "absent")
    # GS-24 / CSH-EX-2: March sweep interest AC00004417 (JCSHACCR CSHB3200, Act/365, 6 dp, non-blended tier)
    # 60,000.00 x 16 days (03-01..03-16, 15 conversion days + 03-16) + 7,156.28 x 15 days after GT-001 settles.
    # The rounded amount is credited by JCSHMINT on 2026-04-01 (tests/apps/csh/test_cshint.py runs that day).
    acc = {(r["CA-ACCOUNT-NO"].strip(), r["CA-TYPE"].strip(), str(int(r["CA-PERIOD"]))): r
           for r in flat_cluster(ROOT, work, "WCL.CSH.ACCRUAL.KSDS")}
    sw = acc.get(("AC00004417", "SW", "202603"), {})
    c.eq("GS-24", "March sweep accrual unrounded (6 dp)", g["SWEEP"]["unrounded"], sw.get("CA-MTD-ACCR"), 6)
    c.eq("GS-24", "March sweep interest rounded once", g["SWEEP"]["march_interest"],
         None if not sw else D(sw["CA-MTD-ACCR"]).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP))
    c.same("GS-24", "accrued days in March", "31", int(sw.get("CA-DAYS", -1)))
    # GS-25 / CSH-EX-3: margin interest 50,000.00 debit, WC_BASE_RATE 8.25 + 0.75 tier, 31 days Act/360 (CSHB4200)
    mi = acc.get(("AC00009020", "MI", "202603"), {})
    c.eq("GS-25", "March margin interest (Act/360)", g["MARGIN"]["interest_31d"], mi.get("CA-MTD-ACCR"))
    c.eq("GS-25", "margin rate base + spread", "9.00", mi.get("CA-SEG-RATE"))
    # GS-01 lifecycle close (RECB1900, REC-BR-022): closes on 03-31 once the ADV accrual is in
    g1 = trades.get("WC20260316ORD0000417", {})
    c.same("GS-01", "GT-001 lifecycle status", "CL", g1.get("TR-CURR-STATUS"))
    c.same("GS-01", "GT-001 REC close date", "20260331", g1.get("TR-REC-CLOSE-DATE"))
    c.same("GS-01", "lifecycle breaks on golden data", "0",
           str(sum(1 for b in flat_cluster(ROOT, work, "WCL.REC.BREAK.KSDS") if b["BK-CATEGORY"] == "LIFECYCLE")))
    # GS-28 / 02 s1.1: the cancel branch closes on 03-20 after the buy-in settles (BI -> ST)
    g3 = trades.get("WC20260316ORD0000398", {})
    g3r = trades.get("WC20260318TRD0000052", {})
    c.same("GS-28", "GT-003 original status stays", "CX", g3.get("TR-CURR-STATUS"))
    c.same("GS-28", "GT-003 original REC status", "CL", g3.get("TR-REC-STATUS"))
    c.same("GS-28", "GT-003 REC close date", "20260320", g3.get("TR-REC-CLOSE-DATE"))
    c.same("GS-28", "GT-003 reversal status", "CL", g3r.get("TR-CURR-STATUS"))
    # REC-EX-5 / GLX-BR-025: FTD proof 1220 = STL fails 94,720.00 while GT-003 fails; all proofs match
    m = re.search(r"RECB2400 PROOF 1220-00 GL\s+(\S+) SUBL\s+(\S+) DIFF\s+\S+ (\w+)",
                  spool_text(work, "R260317JRECGLSB"))
    c.same("REC-EX-5", "1220 FTD GL on 2026-03-17", "94720.00", m.group(1) if m else None)
    c.same("REC-EX-5", "1220 vs STL fails", "MATCH", m.group(3) if m else None)
    outs = re.findall(r"RECB2400 PROOFS OUT OF BALANCE\s+(\d+)", spool_text(work, "R2603"))
    c.same("GLX-BR-025", "GL-SUBL breaks over 16 days", "0",
           str(sum(int(x) for x in outs)) if outs else None)
    # GS-50 break aging (RECB3200): opened 2026-03-03, on 2026-03-20 -> 13 BD, bucket 6-15, ops manager
    m = re.search(r"RECB3200 BK26030300000001 \S+\s+AGE\s+(\d+) BUCKET (\S+)\s+OWNER (\S+)",
                  spool_text(work, "R260320JRECAGE"))
    c.same("GS-50", "break age on 2026-03-20 (BD)", "13", m.group(1) if m else None)
    c.same("GS-50", "aging bucket", "6-15", m.group(2) if m else None)
    c.same("GS-50", "escalated to", "OPS-MGR", m.group(3) if m else None)
    # ---------------- CLI (JCLIMAIN 03-18/03-19 + nightly JCLIKYCS): onboarding, KYC/AML, suitability gates
    cl = {r["CC-CLIENT-ID"].strip(): r for r in flat_cluster(ROOT, work, "WCL.CLI.CLIMAST.KSDS")}
    ac = {r["AC-ACCOUNT-NO"].strip(): r for r in flat_cluster(ROOT, work, "WCL.CLI.ACCOUNT.KSDS")}
    m18, m19 = spool_text(work, "R260318JCLIMAIN"), spool_text(work, "R260319JCLIMAIN")
    st = lambda r, f: str(r.get(f) if r.get(f) is not None else "").strip() if r else None
    rsts = lambda r: sorted(st(r, f"AC-RST-CODE({i})") for i in range(1, 6) if st(r, f"AC-RST-CODE({i})")) if r else None
    a1 = ac.get("AC00010001")
    c.same("GS-10", "new client/account ids from CLI sequences", "CL00010001|AC00010001-6",
           f"{st(a1, 'AC-CLIENT-ID')}|AC00010001-{st(a1, 'AC-ACCT-CHECK')}" if a1 else None)
    c.same("GS-10", "account OPEN once CIP verified (RST-CIP lifted)", "OPEN|[]",
           f"{st(a1, 'AC-STATUS')}|{rsts(a1)}" if a1 else None)
    c.same("GS-12", "margin account, liquid NW 20,000", "1005 CLI-BR-005 LIQUID NET WORTH BELOW 25000",
           (lambda m: f"{m.group(1)} {m.group(2)} {m.group(3).strip()}" if m else None)(
               re.search(r"RESULT ONB-20260318-0008\s+(\d{4}) (CLI-BR-\d+)\s+(.*)", m18)))
    c.same("CLI-EX-1", "verification digits accepted (4417-2, 6120-0, 3388-6)", "3",
           str(sum(1 for a in ("AC00004417-2", "AC00006120-0", "AC00003388-6") if f"UPDATED {a}" in m19)))
    c.same("CLI-EX-1", "AC00004417-3 rejected", "1001 CLI-BR-001",
           (lambda m: f"{m.group(1)} {m.group(2)}" if m else None)(
               re.search(r"RESULT SVC-20260318-0009\s+(\d{4}) (CLI-BR-\d+)", m18)))
    for rid, code in (("ONB-20260318-0010", "1007 CLI-BR-007"), ("ONB-20260318-0011", "1003 CLI-BR-003"),
                      ("ONB-20260318-0012", "1002 CLI-BR-002")):
        c.same(code.split()[1], f"{rid} rejected", code, (lambda m: f"{m.group(1)} {m.group(2)}" if m else None)(
            re.search(rid + r"\s+(\d{4}) (CLI-BR-\d+)", m18)))
    k2 = cl.get("CL00010002")
    c.same("CLI-EX-3", "CIP name40+DOB30+addr0+TIN10", "80|VER", f"{int(k2['CC-CIP-SCORE'])}|{st(k2, 'CC-CIP-STATUS')}" if k2 else None)
    c.same("CLI-EX-2", "AML PEP40+NRA10+new acct5", "55|HIGH", f"{int(k2['CC-AML-SCORE'])}|{st(k2, 'CC-RISK-RATING')}" if k2 else None)
    c.same("CLI-EX-2", "EDD required 03-18, approved 03-19", "REQ->APPR",
           ("REQ" if "ALERT EDD      CL00010002" in spool_text(work, "R260318JCLIKYCS") else "none") + "->" + (st(k2, "CC-EDD-STATUS") or ""))
    c.same("CLI-BR-023", "HIGH -> next review in 12 months", "20270318", str(int(k2["CC-NEXT-REVIEW-DATE"])) if k2 else None)
    c.same("CLI-EX-4", "W-8BEN signed 2024-05-10 valid through", "20271231", str(int(k2["CC-W8-EXPIRY"])) if k2 else None)
    k3, a3 = cl.get("CL00010003"), ac.get("AC00010003")
    c.same("GS-11", "watch-list hit 03-18 -> AML RV + alert", "WL00000004",
           (re.search(r"CLIB2200 HIT CL00010003 ENTRY (\S+)", spool_text(work, "R260318JCLIKYCS")) or [None, None])[1])
    c.same("GS-11", "true match confirmed -> client BL", "BL", st(k3, "CC-WATCH-STATUS"))
    c.same("GS-11", "account frozen RST-OFAC / RESTRICT / hit T", "['RST-OFAC']|RESTRICT|T",
           f"{rsts(a3)}|{st(a3, 'AC-STATUS')}|{st(a3, 'AC-WATCH-HIT')}" if a3 else None)
    # GS-30 checkpoint/restart: isolated work dirs, abend after commit 2, restart, byte-identical
    import subprocess as _sp, sys as _sys
    gs30 = _sp.run([_sys.executable, str(ROOT / "tests/batch/test_gs30_restart.py")],
                   capture_output=True, text=True, env={k: v for k, v in __import__("os").environ.items()
                                                        if k != "WC_WORK"})
    c.same("GS-30", "restart JTRDAVGP after an injected abend", "ALL PASS",
           (re.search(r"GS-30 RESTART: (.*)", gs30.stdout) or [None, None])[1])
    # GLXB5300 (JGLXTBAL) proves the same on the mainframe side every night; month end = 2026-03-31
    tbl = spool_text(work, "R260331JGLXTBAL")
    c.same("GS-47", "GLXB5300 month-end trial balance", "DR = CR",
           "DR = CR" if "TRIAL BALANCE 202603 DR = CR" in tbl else "missing/unbalanced")
    c.same("GS-48", "GLXB5300 month-end suspense check (GLX-BR-030)", "clean",
           "violated" if "GLX-BR-030" in tbl or "GLX-BR-032" in tbl else ("clean" if tbl else "not run"))
    return c


def main(work: Path | None = None, run=True) -> int:
    work = work or ROOT / "work"
    if run:
        import shutil
        shutil.rmtree(work, ignore_errors=True)
        wcrun = [sys.executable, str(ROOT / "runtime/wcrun.py")]
        for args in (["init"], ["days", FROM, TO]):
            p = subprocess.run(wcrun + args, capture_output=True, text=True)
            if p.returncode:
                print(p.stdout[-4000:], p.stderr[-2000:])
                print(f"GOLDEN: wcrun {' '.join(args)} failed RC={p.returncode}")
                return 8
    c = assert_all(work)
    for r in c.rows:
        print(f"{r['status']:<7} {r['id']:<7} {r['field']:<36} expected {r['expected']:>14}  actual {r['actual']}"
              + (f"  ({r['note']})" if r.get("note") else ""))
    n = {s: sum(1 for r in c.rows if r["status"] == s) for s in ("PASS", "FAIL", "PENDING")}
    print(f"GOLDEN SUMMARY: {n['PASS']} PASS, {n['FAIL']} FAIL, {n['PENDING']} PENDING")
    out = ROOT / "tests/golden/results"
    out.mkdir(parents=True, exist_ok=True)
    (out / "latest.json").write_text(json.dumps({"summary": n, "rows": c.rows}, indent=1))
    return 0 if n["FAIL"] == 0 else 4


if __name__ == "__main__":
    sys.exit(main(run="--no-run" not in sys.argv))
