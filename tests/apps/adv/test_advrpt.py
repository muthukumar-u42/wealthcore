#!/usr/bin/env python3
"""ADV daily reports + report backups (ADVR8100 / JADVRTRN, ADVR8200 / JADVRDEC, JADVZRTN / JADVZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Part A - DAILY 2026-03-16 .. 18 on the golden feeds:
  03-16 production report: 9 commission legs for ADV10001 (4, 299.54) and ADV10002 (5, 429.12), GT-001
    split 60/40 of 127.72 -> 76.63 / 51.09; total 728.66. Decision report: the three ZLVG trades on the
    AC00009002 house account carry no split legs (ADV-BR-044).
  03-18: cancel of trade 398 -> CLAW leg -169.72 for ADV10001, same comp period (current grid);
    ADV10001 period-to-date 299.54 - 169.72 = 129.82.
  backups JADVZRTN / JADVZRDC ran each day, DLY copy = report, BKCTL verified for 03-18.
Part B - 2026-04-06 payout (test_advpayc fixture, JADVPAYC): 5 advisors paid, net 35,650.00;
  ADV10002 tier crossing 600.00 -> 7,600.00 (GS-51), ADV10004 guarantee top-up 1,000.00,
  ADV10001 deferral 450.00, ADV10005 receivable 200.00; the held ADV10006 reject ADV-BR-060.
Part C - 2026-03-31 notes (test_advnote notes, JADVNOTE): NOTE000001 22/60 instalment, balance 76,000.00;
  NOTE000002 fully forgiven; NOTE000003 unknown advisor reject ADV-BR-001.
Usage: python3 tests/apps/adv/test_advrpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds, fixture  # noqa: E402
from test_advnote import NOTES  # noqa: E402

FAILS = []
TRN, DEC = "WCL.ADV.JADVRTRN.TRNRPT", "WCL.ADV.JADVRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def runner(work, inbox=None):
    env = dict(os.environ, WC_WORK=str(work))
    if inbox:
        inbox.mkdir(parents=True, exist_ok=True)
        env["WC_INBOX_ROOT"] = str(inbox)
    else:
        env.pop("WC_INBOX_ROOT", None)

    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                              capture_output=True, text=True)
    return run


def part_a(tmp):
    work = tmp / "a"
    run = runner(work)
    check("A init", 0, run("init").returncode)
    r = run("days", "20260316", "20260318")
    check("A DAILY 2026-03-16 .. 18", 0, r.returncode)
    for j in ("JADVRTRN", "JADVRDEC", "JADVZRTN", "JADVZRDC"):
        check(f"{j} ran OK 3 days", 3, r.stdout.count(f"$HASP395 {j} ENDED - OK"))
    _, t = report(work, TRN, "(-2)")
    check("16 banner", True, has(t, "WEALTHCORE ADV DAILY ADVISOR PRODUCTION CREDIT REPORT", "BUS DATE 2026-03-16"))
    check("16 advisor header", True, has(t, "ADVISOR ADV10001 ADVISOR ALPHA (SYNTHETIC)", "GRID GRID-STD",
                                         "T12 600,000.00"))
    check("16 GT-001 primary 60%", True, has(t, "WC20260316ORD0000417 1 COMM P 60.0000 127.72 0.00 76.63 202603 L"))
    check("16 GT-001 secondary 40%", True, has(t, "WC20260316ORD0000417 2 COMM S 40.0000 127.72 0.00 51.09"))
    check("16 ADV10001 subtotal", True, has(t, "ADVISOR ADV10001 LEGS 4 CREDIT TODAY 299.54 PERIOD TO DATE 299.54"))
    check("16 ADV10002 subtotal", True, has(t, "ADVISOR ADV10002 LEGS 5 CREDIT TODAY 429.12"))
    check("16 totals", True, has(t, "COMMISSION LEGS 9 CREDIT 728.66") and has(t, "ADVISORS CREDITED 2"))
    _, d = report(work, DEC, "(-2)")
    check("16 house account no credit", True,
          has(d, "WC20260316ORD0000502 AC00009002 B ZLVG", "NO SPLIT LEGS - NO CREDIT ADV-BR-044"))
    check("16 3 trades without credit", True, has(d, "TRADES WITHOUT CREDIT 3"))
    _, t = report(work, TRN)
    check("18 claw leg", True, has(t, "WC20260318TRD0000052 1 CLAW P 100.0000 -169.72 0.00 -169.72 202603"))
    check("18 period to date net of claw", True,
          has(t, "ADVISOR ADV10001 LEGS 1 CREDIT TODAY -169.72 PERIOD TO DATE 129.82"))
    _, d = report(work, DEC)
    check("18 clawback decision", True, has(d, "ADV10001 WC20260318TRD0000052 1 WC20260316ORD0000398 202603",
                                            "GRID -169.72 SAME PERIOD - CURRENT GRID"))
    check("18 summary", True, has(d, "CLAWBACKS SAME PERIOD 1") and has(d, "CLAWBACK CREDIT TODAY -169.72"))
    for gdg, arch in ((TRN, "WCL.ADV.JADVZRTN.TRNRPT"), (DEC, "WCL.ADV.JADVZRDC.DECRPT")):
        src, lines = report(work, gdg)
        check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
        cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
        row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
               and str(cb.get(x, "BC-BUS-DATE")) == "20260318"]
        check(f"{gdg} BKCTL verified", f"V {len(lines)}",
              f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")


def part_b(tmp):
    work = tmp / "b"
    run = runner(work, tmp / "b-inbox")
    check("B init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
    fixture(work)
    run("job", "JREFCALR", "--bdate", "20260402")
    check("B JADVPAYC 04-06", True, "$HASP395 JADVPAYC ENDED" in run("job", "JADVPAYC", "--bdate", "20260406").stdout)
    check("B JADVRDEC", True, "$HASP395 JADVRDEC ENDED - OK" in run("job", "JADVRDEC", "--bdate", "20260406").stdout)
    _, d = report(work, DEC)
    check("B GS-51 tier crossing", True, has(d, "ADV10002 202603 0.3500 0.4000 600.00 0.00 0.00 0.00 7,600.00 20260415"))
    check("B guarantee top-up", True, has(d, "ADV10004 202603", "1,000.00", "4,000.00 20260415"))
    check("B deferral", True, has(d, "ADV10001 202603", "450.00"))
    check("B receivable", True, has(d, "ADV10005 202603", "200.00 0.00 20260415"))
    check("B held reject", True, has(d, "ADV-BR-060", "ADV10006"))
    check("B summary", True, has(d, "ADVISORS PAID TODAY 5 NET 35,650.00") and has(d, "GRID TIER CROSSING 1")
          and has(d, "GUARANTEE TOP-UP 1") and has(d, "ADVISOR RECEIVABLE 1"))


def part_c(tmp):
    work = tmp / "c"
    run = runner(work, tmp / "c-inbox")
    check("C init 2026-03-31", 0, run("init", "--bdate", "20260331").returncode)
    cb, recs, save = ksds(work, "WCL.ADV.NOTE.KSDS", "ADVCNOTE")
    for nid, adv, pr, term, start, cnt, fg, bal, last in NOTES:
        recs.append(cb.new({"NT-NOTE-ID": nid, "NT-ADVISOR-ID": adv, "NT-PRINCIPAL": D(pr),
                            "NT-TERM-MONTHS": term, "NT-START-PERIOD": start, "NT-FORGIVEN-CNT": cnt,
                            "NT-FORGIVEN-AMT": D(fg), "NT-BALANCE": D(bal), "NT-LAST-PERIOD": last,
                            "NT-STATUS": "A", "NT-RECEIVABLE": D(0), "NT-TERM-DATE": 0}))
    save(recs)
    run("job", "JADVNOTE", "--bdate", "20260331")
    check("C JADVRDEC", True, "$HASP395 JADVRDEC ENDED - OK" in run("job", "JADVRDEC", "--bdate", "20260331").stdout)
    _, d = report(work, DEC)
    check("C instalment", True, has(d, "NOTE000001 ADV10001 120,000.00 022/060 44,000.00 76,000.00 0.00",
                                    "INSTALMENT FORGIVEN"))
    check("C fully forgiven", True, has(d, "NOTE000002 ADV10002 100,000.00 060/060 100,000.00 0.00", "FULLY FORGIVEN"))
    check("C untouched notes not shown", False, has(d, "NOTE000004"))
    check("C unknown advisor reject", True, has(d, "ADV-BR-001", "JADVNOTE"))
    check("C summary", True, has(d, "NOTES - INSTALMENT FORGIVEN 1") and has(d, "NOTES - FULLY FORGIVEN 1"))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advrpt-"))
    try:
        part_a(tmp)
        part_b(tmp)
        part_c(tmp)
    finally:
        if os.environ.get("KEEP"):
            print("kept", tmp)
        else:
            shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
