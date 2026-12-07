#!/usr/bin/env python3
"""CPA daily reports + report backups (CPAR8100 / JCPARTRN, CPAR8200 / JCPARDEC, JCPAZRTN / JCPAZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Same vendor calendar and tax set-up as test_cpaentl.py (TFAC 0.24 confirmed by VNDA + VNDB, BLPK
sources disagree, QRVX single source), DAILY 2026-03-16 .. 2026-04-01, and checks:
  03-17 activity: TFAC moved to CONFIRMD with both sources; open calendar of 3 events.
  03-17 decisions: TFAC "CONFIRMED - TWO SOURCES AGREE", BLPK / QRVX awaiting a second source,
        the CPA-BR-001 disagreement reject from JCPAANNL.
  03-25 activity: the 4 TFAC entitlements (gross 684.00, wht 126.00).
  03-25 decisions: one withholding decision per account with its reason and totals per code
        (BKUP / TRTY / NRA / IRA); BLPK / QRVX not done at the record date (JCPARCDT CPA-BR-001).
  04-01 activity: 4 distributions paid, net 558.00 / wht 126.00; TFAC leaves the open calendar.
  04-01 decisions: no overdue distribution.
  backups: JCPAZRTN / JCPAZRDC ran every day, DLY copy = report, BKCTL verified for 04-01.
Usage: python3 tests/apps/cpa/test_cparpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import shutil, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, inbox, set_tax, check, FAILS  # noqa: E402
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402

TRN, DEC = "WCL.CPA.JCPARTRN.TRNRPT", "WCL.CPA.JCPARDEC.DECRPT"
JOBS = ("JCPARTRN", "JCPARDEC", "JCPAZRTN", "JCPAZRDC")


def ran(r, label):
    for j in JOBS:
        check(f"{label} {j} ran OK", True, f"$HASP395 {j} ENDED - OK MAXCC=0000" in r.stdout)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cparpt-"))
    try:
        work = tmp / "a"
        run = runner(work, inbox(tmp))
        check("init", 0, run("init").returncode)
        set_tax(work)

        r = run("days", "20260316", "20260317")
        check("DAILY 03-16 .. 03-17", 0, r.returncode)
        ran(r, "03-17")
        _, t = report(work, TRN)
        check("17 TFAC confirmed today", True,
              has(t, "CA26TFAC0101 CDIV TFAC 20260325 20260325 20260401 0.240000 CONFIRMD VNDA VNDB"))
        check("17 nothing calculated / paid", True, has(t, "NONE - NO ENTITLEMENT CALCULATED TODAY")
              and has(t, "NONE - NO DISTRIBUTION PAID TODAY"))
        check("17 open calendar", True, has(t, "CA26BLPK0101 CDIV BLPK ANNOUNCD RECORD 20260325")
              and has(t, "OPEN EVENTS 3"))
        _, d = report(work, DEC)
        check("17 TFAC confirmation decision", True,
              has(d, "CA26TFAC0101", "VNDA VNDB", "CONFIRMED - TWO SOURCES AGREE"))
        check("17 BLPK awaiting second source", True,
              has(d, "CA26BLPK0101", "AWAITING AGREEING SECOND SOURCE"))
        check("17 CPA-BR-001 reject listed", True,
              has(d, "04 CPA-BR-001 JCPAANNL CPAB1200 CA26BLPK0101 SOURCES DISAGREE ON TERMS"))
        check("17 summary awaiting 2nd source", True, has(d, "AWAITING SECOND SOURCE 2"))

        r = run("days", "20260318", "20260325")
        check("DAILY 03-18 .. 03-25", 0, r.returncode)
        ran(r, "03-25")
        _, t = report(work, TRN)
        for row in ("AC00004417 1,250.0000 300.00 BKUP 24.00 72.00 228.00",
                    "AC00009010 300.0000 72.00 TRTY 15.00 10.80 61.20",
                    "AC00009011 600.0000 144.00 NRA 30.00 43.20 100.80",
                    "AC00009012 700.0000 168.00 IRA 0.00 0.00 168.00"):
            check(f"25 entitlement {row[:10]}", True, has(t, "CA26TFAC0101 " + row))
        check("25 totals", True, has(t, "ENTITLEMENTS CALCULATED 4 GROSS 684.00 WHT 126.00"))
        check("25 TFAC ENTITLED, 4 holders", True, has(t, "CA26TFAC0101 CDIV TFAC ENTITLED RECORD 20260325 0.240000 4"))
        _, d = report(work, DEC)
        check("25 BKUP reason", True, has(d, "AC00004417 BKUP", "NO CERTIFIED W-9 / TAX STATUS - BACKUP"))
        check("25 TRTY reason", True, has(d, "AC00009010 TRTY", "VALID W-8BEN - TREATY RATE OF RESIDENCE"))
        check("25 NRA reason", True, has(d, "AC00009011 NRA", "NON-US WITHOUT VALID W-8BEN / TREATY - NRA"))
        check("25 IRA reason", True, has(d, "AC00009012 IRA", "IRA ACCOUNT - EXEMPT"))
        check("25 totals per code", True, has(d, "TOTAL BKUP 1 GROSS 300.00 WITHHELD 72.00")
              and has(d, "TOTAL TRTY 1 GROSS 72.00 WITHHELD 10.80")
              and has(d, "TOTAL NRA 1 GROSS 144.00 WITHHELD 43.20")
              and has(d, "TOTAL IRA 1 GROSS 168.00 WITHHELD 0.00"))
        check("25 QRVX not done at record date", True,
              has(d, "CA26QRVX0101", "RECORD DATE REACHED UNCONFIRMED - NOT DONE"))
        check("25 JCPARCDT CPA-BR-001 rejects", True,
              has(d, "04 CPA-BR-001 JCPARCDT CPAB1600 CA26QRVX0101 RECORD DATE REACHED, EVENT NOT CONFIRMED"))
        check("25 TFAC awaiting pay date", True, has(d, "CA26TFAC0101", "ENTITLED - AWAITING PAY DATE"))

        r = run("days", "20260326", "20260401")
        check("DAILY 03-26 .. 04-01", 0, r.returncode)
        ran(r, "04-01")
        _, t = report(work, TRN)
        check("01 TFAC PAID today", True, has(t, "CA26TFAC0101 CDIV TFAC", "PAID VNDA VNDB"))
        check("01 distribution AC00004417", True,
              has(t, "CA26TFAC0101 AC00004417 1,250.0000 300.00 BKUP 24.00 72.00 228.00"))
        check("01 paid totals", True, has(t, "DISTRIBUTIONS PAID 4 NET 558.00 WHT 126.00"))
        check("01 TFAC off the open calendar", False, has(t, "CA26TFAC0101 CDIV TFAC ENTITLED"))
        _, d = report(work, DEC)
        check("01 nothing overdue", True, has(d, "NONE - EVERY DUE DISTRIBUTION IS PAID"))

        for gdg, arch in ((TRN, "WCL.CPA.JCPAZRTN.TRNRPT"), (DEC, "WCL.CPA.JCPAZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(x, "BC-BUS-DATE")) == "20260401"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
