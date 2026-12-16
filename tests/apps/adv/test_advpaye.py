#!/usr/bin/env python3
"""ADV month-end advisor payout engine (ADVB3800 / JADVPAYE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
A. Golden data at 2026-04-06 (BD+3): comp month 2026-03 recomputed from the accrued legs.
   ADV10001 47.37 (small ticket 0611 at 20%, GT-003 same-period clawback -67.89), ADV10002 147.91,
   total net 195.28; leg audit matches the accrual; PAYOUT / PROD masters unchanged.
B. Payout scenario of test_advpayc (JADVPAYC first, then the engine with FORCE):
   ADV-EX-3 24,050.00 net after 450.00 deferral, GS-51 tier uplift 600.00 -> 7,600.00,
   ADV-EX-6 net 0.00, ADV-BR-053 guarantee top-up 1,000.00 -> 4,000.00, ADV-BR-041 receivable 200.00,
   ADV10006 unaccrued leg -> held. Reconciliation 5 matched, 0 different. Without FORCE on BD 2 the
   engine does nothing.
Usage: python3 tests/apps/adv/test_advpaye.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_advpayc import ksds, fixture  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

CTL, STMT = "WCL.ADV.JADVPAYE.PAYCTL", "WCL.ADV.JADVPAYE.PAYSTMT"


def spool(work):
    runs = sorted((Path(work) / "spool").iterdir(), key=lambda p: p.stat().st_mtime)
    for d in reversed(runs):
        f = d / "PAYE.AE010.SYSOUT.txt"
        if f.exists():
            return f.read_text(errors="replace")
    return ""


def snapshot(work):
    out = {}
    for cl, cpy in (("WCL.ADV.PAYOUT.KSDS", "ADVCPAYO"), ("WCL.ADV.PROD.KSDS", "ADVCPROD"),
                    ("WCL.ADV.NOTE.KSDS", "ADVCNOTE"), ("WCL.ADV.SUNSET.KSDS", "ADVCSUNS")):
        _, recs, _ = ksds(work, cl, cpy)
        out[cl] = [bytes(r) for r in recs]
    return out


def golden_part(tmp):
    work = tmp / "g"
    run = runner(work, ROOT / "tests/golden/inbound")
    check("A init", 0, run("init").returncode)
    check("A golden days", 0, run("days", "20260316", "20260331").returncode)
    run("days", "20260401", "20260402")
    before = snapshot(work)
    r = run("job", "JADVPAYE")
    o = r.stdout + spool(work)
    check("A BD+3 run OK", True, "$HASP395 JADVPAYE ENDED - OK MAXCC=0000" in r.stdout)
    check("A period and BD", True, "PERIOD 202603 BD OF MONTH +00003" in o)
    check("A two advisors", True, "ADVISORS +0000000002 PAID +0000000002 HELD +0000000000" in o)
    check("A net 195.28", True, "CONTROL AMOUNT            195.28" in o)
    check("A masters unchanged", before, snapshot(work))
    _, c = report(work, CTL)
    check("A control title", True, has(c, "ADV MONTH-END ADVISOR PAYOUT ENGINE - CONTROL REPORT")
          and has(c, "COMP MONTH 202603", "PAY DATE 20260415"))
    check("A register", True, has(c, "ADV10001 BR0101", "47.37") and has(c, "ADV10002 BR0101", "147.91"))
    check("A clawback total", True, has(c, "CLAWBACK PAYOUT", "-67.89"))
    check("A leg audit", True, has(c, "RATE AND PAYOUT MATCH ACCRUAL", "10"))
    check("A gross footing", True, has(c, "GROSS FOOTING OK") and has(c, "PAYROLL EXTRACT FOOTS TO NET PAY"))
    check("A grid listing", True, has(c, "PAYOUT GRIDS USED") and has(c, "GRID-STD", "TIERS 4")
          and has(c, "FROM T12", "500,000.00", "RATE 0.4000"))
    _, s = report(work, STMT)
    check("A statement small ticket", True, has(s, "WC20260316ORD0000611", "0.2000", "4.56", "S"))
    check("A statement GT-003 clawback", True, has(s, "WC20260318TRD0000052", "SC", "-169.72", "-67.89"))
    check("A statement GT-001 legs", True, has(s, "WC20260316ORD0000417", "76.63", "30.65")
          and has(s, "WC20260316ORD0000417", "51.09", "17.88"))
    check("A statement footing", 2, sum("FOOTING OK" in x for x in s))


def scenario_part(tmp):
    work, inbox = tmp / "s", tmp / "inbox"
    inbox.mkdir()
    run = runner(work, inbox)
    check("B init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
    fixture(work)
    r = run("job", "JADVPAYE", "--bdate", "20260402")
    check("B BD 2 without FORCE: nothing to do", True,
          "MAXCC=0000" in r.stdout and "NOT BD+3" in spool(work))
    run("job", "JREFCALR", "--bdate", "20260402")
    check("B rolled to 2026-04-06", "20260406", run("bdate").stdout.strip())
    run("job", "JADVPAYC", "--bdate", "20260406")
    before = snapshot(work)
    r = run("job", "JADVPAYE", "--sym", "PARM=FORCE")
    o = r.stdout + spool(work)
    check("B engine RC 4 (held advisor, clawback without original)", True, "MAXCC=0004" in r.stdout)
    check("B masters unchanged", before, snapshot(work))
    check("B counts", True, "PAID +0000000005 HELD +0000000001" in o)
    check("B reconciliation", True, "RECON MATCH +0000000005 DIFF +0000000000" in o)
    _, s = report(work, STMT)
    check("B ADV-EX-3 deferral", True, has(s, "DEFERRED COMPENSATION", "-450.00") and has(s, "NET PAY", "24,050.00"))
    check("B GS-51 tier uplift", True, has(s, "TIER CROSSING UPLIFT", "600.00") and has(s, "NET PAY", "7,600.00"))
    check("B guarantee top-up", True, has(s, "GUARANTEE TOP-UP", "1,000.00") and has(s, "NET PAY", "4,000.00"))
    check("B receivable", True, has(s, "ADVISOR RECEIVABLE CARRIED FORWARD", "200.00"))
    check("B held advisor", True, has(s, "ADV10006") and has(s, "ADVISOR HELD - NO PAYOUT CALCULATED"))
    _, c = report(work, CTL)
    check("B totals", True, has(c, "NET PAY", "35,650.00") and has(c, "STORED PAYOUT NET", "35,650.00"))
    check("B ranking", True, has(c, "ADVISOR RANKING BY NET PAY") and has(c, "1 ADV10001", "24,050.00", "67.4614"))
    check("B deferred balances", True, has(c, "ADV10001", "450.00", "2029", "UNVESTED"))
    check("B exceptions", True, has(c, "ADV10005 RECV", "200.00") and has(c, "ADV10006 HELD"))
    check("B payroll check", True, has(c, "PAYROLL DETAIL RECORDS", "5")
          and has(c, "PAYROLL EXTRACT AGREES WITH THE PAYOUT RUN"))
    r = run("job", "JADVPAYE", "--sym", "PARM=FORCE/ADV=ADV10002")
    _, c = report(work, CTL)
    check("B advisor selection", True, has(c, "ADVISORS IN THE PAYOUT", "1") and has(c, "NET PAY", "7,600.00"))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advpaye-"))
    try:
        golden_part(tmp)
        scenario_part(tmp)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
