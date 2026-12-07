#!/usr/bin/env python3
"""CUS daily reports + report backups (CUSR8100 / JCUSRTRN, CUSR8200 / JCUSRDEC, JCUSZRTN / JCUSZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Part A - DAILY 2026-03-16 .. 17 on the golden feeds:
  location report: 5 seeded holdings; AC00003388 BLPK 1,100 at TRAN, restricted (legend) -> not good
    control (CUS-BR-003); totals DTC 4 / 10,700, good control 10,700, not good control 1,100.
  decision report: BLPK 1,100 settled long with 0 in good control -> DEFICIT, resolution = move from TRAN
    on legend removal (CUS-BR-010 / CUS-BR-013); BLPK / QRVX / TFAC stock record balanced (CUS-BR-001).
  backups JCUSZRTN / JCUSZRDC ran each day, DLY copy = report, BKCTL verified for 03-17.
Part B - Friday 2026-03-20 (test_cusrsrv balances, CUS-EX-3) with two planted location changes:
  AC00004417 QRVX DTC 3,200 -> 3,000: deficit 200, recall / buy-in; QRVX break 200;
  AC00004417 TFAC DTC 200 with no position: excess; TFAC break -200.
  JCUSRSRV then JCUSRTRN / JCUSRDEC: requirement 62,700,000.00, on deposit 60,000,000.00 ->
  deposit 2,700,000.00 by 2026-03-24 (open); rolled to Tuesday 03-24 -> DUE TODAY 10:00 ET.
Usage: python3 tests/apps/cus/test_cusrpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("csh", "adv", "cus"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from test_cusrsrv import plant, BAL  # noqa: E402

FAILS = []
TRN, DEC = "WCL.CUS.JCUSRTRN.TRNRPT", "WCL.CUS.JCUSRDEC.DECRPT"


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
    r = run("days", "20260316", "20260317")
    check("A DAILY 2026-03-16 .. 17", 0, r.returncode)
    for j in ("JCUSRTRN", "JCUSRDEC", "JCUSZRTN", "JCUSZRDC"):
        check(f"{j} ran OK 2 days", 2, r.stdout.count(f"$HASP395 {j} ENDED - OK"))
    _, t = report(work, TRN, "(-1)")
    check("16 banner", True, has(t, "WEALTHCORE CUS DAILY CUSTODY LOCATION AND RESERVE REPORT", "BUS DATE 2026-03-16"))
    check("16 restricted TRAN not good control", True,
          has(t, "AC00003388 BLPK TRAN 1,100.0000 Y N RESTRICTIVE LEGEND NOT REMOVED"))
    check("16 DTC good control", True, has(t, "AC00004417 QRVX DTC 3,200.0000 N Y"))
    check("16 totals by location", True, has(t, "TRAN 1 1,100.0000") and has(t, "DTC 4 10,700.0000")
          and has(t, "GOOD CONTROL 4 10,700.0000") and has(t, "NOT GOOD CONTROL 1 1,100.0000"))
    check("16 no reserve yet", True, has(t, "NONE - NO RESERVE COMPUTATION ON FILE"))
    _, d = report(work, DEC, "(-1)")
    check("16 BLPK deficit from TRAN", True,
          has(d, "AC00003388 BLPK 1,100.0000 0.0000 1,100.0000 DEFICIT - MOVE FROM TRAN ON LEGEND REMOVAL"))
    check("16 stock record balanced", True, has(d, "BLPK 1,100.0000 1,100.0000 0.0000 BALANCED")
          and has(d, "QRVX 8,200.0000 8,200.0000 0.0000 BALANCED") and has(d, "TFAC 2,500.0000 2,500.0000"))
    check("16 summary", True, has(d, "CONTROL DEFICITS 1 QTY 1,100.0000") and has(d, "STOCK-RECORD BREAKS 0"))
    for gdg, arch in ((TRN, "WCL.CUS.JCUSZRTN.TRNRPT"), (DEC, "WCL.CUS.JCUSZRDC.DECRPT")):
        src, lines = report(work, gdg)
        check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
        cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
        row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
               and str(cb.get(x, "BC-BUS-DATE")) == "20260317"]
        check(f"{gdg} BKCTL verified", f"V {len(lines)}",
              f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")


def part_b(tmp):
    work = tmp / "b"
    run = runner(work, tmp / "b-inbox")
    check("B init Friday 2026-03-20", 0, run("init", "--bdate", "20260320").returncode)
    cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    for x in recs:
        if cb.get(x, "AC-ACCOUNT-NO").strip() == "AC00009011":
            cb.put(x, "AC-ACCT-TYPE", "HO")
    save(recs)
    plant(work, BAL)
    cb, recs, save = ksds(work, "WCL.CUS.LOCATION.KSDS", "CUSCLOCN")
    for x in recs:
        if (cb.get(x, "CL-ACCOUNT-NO").strip(), cb.get(x, "CL-SECURITY-ID").strip()) == ("AC00004417", "QRVX"):
            cb.put(x, "CL-QTY", D(3000))
    recs.append(cb.new({"CL-ACCOUNT-NO": "AC00004417", "CL-SECURITY-ID": "TFAC", "CL-LOCATION": "DTC ",
                        "CL-QTY": D(200), "CL-RESTRICTED": "N", "CL-REASON": ""}))
    recs.sort(key=lambda x: bytes(x[:26]))
    save(recs)
    check("B JCUSRSRV", True, "$HASP395 JCUSRSRV ENDED" in run("job", "JCUSRSRV", "--bdate", "20260320").stdout)
    for j in ("JCUSRTRN", "JCUSRDEC"):
        check(f"B {j}", True, f"$HASP395 {j} ENDED - OK" in run("job", j, "--bdate", "20260320").stdout)
    _, t = report(work, TRN)
    check("B reserve on the location report", True, has(t, "CALC DATE 20260320")
          and has(t, "TOTAL CREDITS 150,000,000.00") and has(t, "MARGIN DEBITS 90,000,000.00 X 0.97 87,300,000.00")
          and has(t, "REQUIREMENT 62,700,000.00"))
    _, d = report(work, DEC)
    check("B QRVX deficit -> recall / buy-in", True,
          has(d, "AC00004417 QRVX 3,200.0000 3,000.0000 0.0000 DEFICIT - RECALL / BUY-IN BY 10:00 BD+1"))
    check("B TFAC excess", True, has(d, "AC00004417 TFAC 0.0000 200.0000 0.0000 EXCESS - NO SETTLED POSITION"))
    check("B QRVX break +200", True, has(d, "QRVX 8,200.0000 8,000.0000 200.0000 BREAK - STKREC"))
    check("B TFAC break -200", True, has(d, "TFAC 2,500.0000 2,700.0000 -200.0000 BREAK - STKREC"))
    check("B deposit open", True, has(d, "DEPOSIT REQUIRED 2,700,000.00 BY 20260324 OPEN"))
    check("B summary", True, has(d, "CONTROL DEFICITS 2 QTY 1,300.0000") and has(d, "EXCESS LOCATIONS 1")
          and has(d, "STOCK-RECORD BREAKS 2"))
    for day in ("20260320", "20260323"):
        run("job", "JREFCALR", "--bdate", day)
    check("B rolled to Tuesday 03-24", "20260324", run("bdate").stdout.strip())
    run("job", "JCUSRDEC", "--bdate", "20260324")
    _, d = report(work, DEC)
    check("B Tuesday: deposit due today", True, has(d, "DEPOSIT REQUIRED 2,700,000.00 BY 20260324 DUE TODAY 10:00 ET"))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cusrpt-"))
    try:
        part_a(tmp)
        part_b(tmp)
    finally:
        if os.environ.get("KEEP"):
            print("kept", tmp)
        else:
            shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
