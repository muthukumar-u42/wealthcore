#!/usr/bin/env python3
"""FEE daily reports + report backups (FEER8100 / JFEERTRN, FEER8200 / JFEERDEC, JFEEZRTN / JFEEZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Part A - DAILY 2026-03-16 .. 17 on the golden feeds plus tests/apps/fee/inbound/20260316/waivers.yaml:
  03-16 transaction report: 6 trades fee-stamped, GT-001 commission 76.63 after the 51.09 RL discount
    (127.72 x 40%), total commission 677.57; no invoices.
  03-16 decision report: FWR..001 APPLIED (BR-MGR in the 30-60% band), FWR..002 REJECTED FEE-BR-002
    (70% needs regional), FWR..003 REJECTED CTR-BR-020 (maker = checker); both rejects in the reject
    section; no billing run.
  03-17: nothing fee-stamped, nothing decided; backups JFEEZRTN / JFEEZRDC, DLY copy = report, BKCTL V.
Part B - 2026-04-02 Q2 billing (test_feebill fixture): JFEEBILL, then JFEERTRN / JFEERDEC:
  6 invoices issued for 2026Q2 totalling 6,744.66; AC00009011 minimum +125.34 -> 250.00,
  AC00009012 cap -187.67 -> 62.33 (cap wins, FEE-BR-013); 6 accounts billed.
Usage: python3 tests/apps/fee/test_feerpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("csh", "adv", "fee"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from test_feebill import fixture, feed, Q2  # noqa: E402

FAILS = []
TRN, DEC = "WCL.FEE.JFEERTRN.TRNRPT", "WCL.FEE.JFEERDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def runner(env):
    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                              capture_output=True, text=True)
    return run


def part_a(tmp):
    work, inbox = tmp / "a-work", tmp / "a-inbox"
    for d in (ROOT / "tests/golden/inbound").iterdir():
        shutil.copytree(d, inbox / d.name)
    shutil.copy(ROOT / "tests/apps/fee/inbound/20260316/waivers.yaml", inbox / "20260316")
    run = runner(dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox)))
    check("A init", 0, run("init").returncode)
    r = run("days", "20260316", "20260317")
    check("A DAILY 2026-03-16 .. 17", True, r.returncode in (0, 4))
    for j in ("JFEERTRN", "JFEERDEC", "JFEEZRTN", "JFEEZRDC"):
        check(f"{j} ran OK 2 days", 2, r.stdout.count(f"$HASP395 {j} ENDED - OK"))

    _, t = report(work, TRN, "(-1)")
    check("16 banner", True, has(t, "WEALTHCORE FEE DAILY FEE AND COMMISSION TRANSACTION REPORT",
                                 "BUS DATE 2026-03-16"))
    check("16 GT-001 discounted commission", True,
          has(t, "WC20260316ORD0000417 AC00004417 B TFAC EQ-STD-0 76.63 51.09 RL"))
    check("16 GT-003 schedule commission", True, has(t, "WC20260316ORD0000398 AC00003388 S BLPK EQ-STD-0 169.72 0.00"))
    check("16 fixed income schedule", True, has(t, "WC20260316ORD0000421 AC00006120 B NWND31 FI-STD-0 250.00"))
    check("16 totals", True, has(t, "TRADES FEE-STAMPED 6 COMMISSION 677.57")
          and has(t, "DISCOUNTED / WAIVED 1 DISCOUNT 51.09"))
    check("16 no invoices", True, has(t, "NONE - NO INVOICES ISSUED TODAY"))

    _, d = report(work, DEC, "(-1)")
    check("16 applied 40%", True, has(d, "FWR2603160000001 WC20260316ORD0000417 D 40.00 ADV10001 BRM00101 BR-MGR",
                                      "127.72 51.09 APPLIED"))
    check("16 rejected band", True, has(d, "FWR2603160000002 WC20260316ORD0000398 D 70.00", "REJECTED FEE-BR-002"))
    check("16 rejected maker-checker", True, has(d, "FWR2603160000003", "ADV10002 ADV10002", "REJECTED CTR-BR-020"))
    check("16 reject section", True, has(d, "04 CTR-BR-020 JFEEDISC FEEB1300 WC20260316ORD0000421")
          and has(d, "04 FEE-BR-002 JFEEDISC FEEB1300 WC20260316ORD0000398"))
    check("16 no billing", True, has(d, "NONE - EVERY ACCOUNT BILLED AT SCHEDULE"))
    check("16 summary", True, has(d, "DISCOUNTS / WAIVERS APPLIED 1 DISCOUNT 51.09")
          and has(d, "DISCOUNTS / WAIVERS REJECTED 2") and has(d, "FEE REJECTS / EXCEPTIONS 2"))
    _, t = report(work, TRN)
    check("17 nothing fee-stamped", True, has(t, "NONE - NO TRADES FEE-STAMPED TODAY"))
    _, d = report(work, DEC)
    check("17 nothing decided", True, has(d, "NONE - NO DISCOUNT OR WAIVER DECIDED TODAY"))

    for gdg, arch in ((TRN, "WCL.FEE.JFEEZRTN.TRNRPT"), (DEC, "WCL.FEE.JFEEZRDC.DECRPT")):
        src, lines = report(work, gdg)
        check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
        cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
        row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
               and str(cb.get(x, "BC-BUS-DATE")) == "20260317"]
        check(f"{gdg} BKCTL verified", f"V {len(lines)}",
              f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")


def part_b(tmp):
    work, inbox = tmp / "b-work", tmp / "b-inbox"
    run = runner(dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox)))
    check("B init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
    fixture(work)
    feed(inbox, "20260402", Q2)
    check("B JFEEBILL", True, "$HASP395 JFEEBILL ENDED - OK" in run("job", "JFEEBILL", "--bdate", "20260402").stdout)
    for j in ("JFEERTRN", "JFEERDEC"):
        check(f"B {j}", True, f"$HASP395 {j} ENDED - OK" in run("job", j, "--bdate", "20260402").stdout)
    _, t = report(work, TRN)
    check("B invoice GS-42", True, has(t, "AC00004417 2026Q2 Q", "HHGS42 20260401 20260630 IS 2,617.81"))
    check("B invoices total", True, has(t, "INVOICES ISSUED 6 BILLED 6,744.66"))
    _, d = report(work, DEC)
    check("B minimum applied", True, has(d, "AC00009011 HHMIN ADVTIERA Q 50,000.00 124.66 125.34 0.00 250.00",
                                         "MINIMUM APPLIED FEE-BR-013"))
    check("B cap wins", True, has(d, "AC00009012 HHCAP ADVTIERA Q 10,000.00", "-187.67 62.33 CAP APPLIED FEE-BR-013"))
    check("B summary", True, has(d, "ACCOUNTS BILLED TODAY 6") and has(d, "MINIMUM FEE APPLIED 1 ADJUST 125.34")
          and has(d, "CAP APPLIED 1 ADJUST -187.67"))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feerpt-"))
    try:
        part_a(tmp)
        part_b(tmp)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
