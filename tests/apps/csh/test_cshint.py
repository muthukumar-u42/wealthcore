#!/usr/bin/env python3
"""CSH sweep + interest scenario test (CSH-BR-010..012, 020/021; GS-24, GS-25).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
A  Golden days 2026-03-16..2026-04-01 in an isolated work directory, then:
   - GS-24: JCSHMINT (first business day) credits AC00004417 13.16 to the sweep (move SINT),
     accrual marked P; GS-25: AC00009020 charged 387.50 (move MINT), debit 50,387.50;
   - April accrues on the compounded debit (50,387.50 x 9.00% / 360 = 12.596875 for 04-01);
   - GL journal J260401CSH00001 (CSHSWINT 1050/2250, CSHMGINT 1250/4100), trial balance Dr = Cr;
   - a JCSHMINT rerun (next day) posts nothing: March is marked P, April still open;
   - CSHB3100 swept AC00003388's 5,000.00 free credit on 03-16 (CSH-BR-010);
   - AC00006120 fell below the 100,000 tier: the 1.50% segment (150,000 x 16 days) closed at
     98.630137 and the rest accrued at 0.45% (CSH-BR-011, non-blended).
B  Month-end window: init at Fri 2026-07-31 -> JCSHACCR accrues 07-31 into July and 08-01..02
   into a new August record (CSH-BR-012 split).
C  Leap year: init at 2028-02-29 -> Act/366 (60,000 x 0.45% / 366 = 0.737705).
Usage: python3 tests/apps/csh/test_cshint.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, re, shutil, subprocess, sys, tempfile
from decimal import Decimal
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.inspect import read_cluster  # noqa: E402

FAILS = []


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:16]:>16}  actual {str(actual)[:40]}")
    if not ok:
        FAILS.append(name)


def flat(work, cluster, cb):
    out = []
    for d in read_cluster(ROOT, work, cluster, cb):
        f = {}

        def walk(x):
            for k, v in x.items():
                if isinstance(v, dict):
                    walk(v)
                else:
                    f[k] = v.strip() if isinstance(v, str) else v
        walk(d)
        out.append(f)
    return out


def runner(work):
    env = dict(os.environ, WC_WORK=str(work))

    def run(*args):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *args],
                              env=env, cwd=ROOT, capture_output=True, text=True)
    return run


def spool(work, prefix):
    return "".join(p.read_text(errors="replace") for d in sorted((work / "spool").glob(prefix + "*"))
                   for p in sorted(d.glob("*.txt")))


def accruals(work):
    return {(r["CA-ACCOUNT-NO"], r["CA-TYPE"], int(r["CA-PERIOD"])): r
            for r in flat(work, "WCL.CSH.ACCRUAL.KSDS", "CSHCACCR")}


def bal(work, acct):
    return next((r for r in flat(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM") if r["CB-ACCOUNT-NO"] == acct), {})


def part_a(tmp):
    work = tmp / "a"
    run = runner(work)
    check("A init", 0, run("init").returncode)
    r = run("days", "20260316", "20260401")
    check("A days 03-16..04-01", 0, r.returncode)
    acc = accruals(work)
    sw = acc.get(("AC00004417", "SW", 202603), {})
    check("GS-24 accrual status posted", "P", sw.get("CA-STATUS"))
    check("GS-24 posted amount", "13.16", sw.get("CA-POSTED-AMT"))
    check("GS-24 credited 2026-04-01", 20260401, int(sw.get("CA-POST-DATE", 0)))
    mint = spool(work, "R260401JCSHMINT")
    check("GS-24 SINT move logged", True, bool(re.search(r"CSHB3300 AC00004417 SW 202603 MTD\s+13\.159038 POSTED\s+13\.16 M260401", mint)))
    mi = acc.get(("AC00009020", "MI", 202603), {})
    check("GS-25 margin interest posted", "387.50", mi.get("CA-POSTED-AMT"))
    check("GS-25 debit compounded", "50387.50", bal(work, "AC00009020").get("CB-MARGIN-DEBIT"))
    apr = acc.get(("AC00009020", "MI", 202604), {})
    check("April accrues on compounded debit", "12.596875", apr.get("CA-MTD-ACCR"))
    gl = spool(work, "R260401JGLXPOST")
    lines = re.findall(r"J260401CSH00001\s+(\d{4}-\d\d)\s+([DC])\s+([\d.]+)", gl)
    tot = {}
    for a, dc, amt in lines:
        tot[(a, dc)] = tot.get((a, dc), Decimal(0)) + Decimal(amt)
    sw_total = sum(Decimal(str(r["CA-POSTED-AMT"])) for k, r in acc.items() if k[1] == "SW" and k[2] == 202603)
    check("GL 1050 Dr = sweep interest posted", sw_total, tot.get(("1050-00", "D")))
    check("GL 2250 Cr = sweep interest posted", sw_total, tot.get(("2250-00", "C")))
    check("GL 1250 Dr margin interest", "387.50", tot.get(("1250-00", "D")))
    check("GL 4100 Cr margin interest", "387.50", tot.get(("4100-00", "C")))
    check("trial balance 202604 Dr = Cr", True, "TRIAL BALANCE 202604 DR = CR" in spool(work, "R260401JGLXTBAL"))
    before = bal(work, "AC00004417").get("CB-SWEEP-BAL")
    r = run("job", "JCSHMINT", "--bdate", "20260402")  # BUSDT has rolled to 04-02
    rid = re.search(r"RUN (R\S+)", r.stdout).group(1)
    rr = spool(work, rid)
    check("JCSHMINT rerun RC", 0, r.returncode)
    check("JCSHMINT rerun posts nothing", 2, len(re.findall(r"WRITTEN\s+0\b", rr)))
    check("sweep balance unchanged by rerun", before, bal(work, "AC00004417").get("CB-SWEEP-BAL"))
    sweep = spool(work, "R260316JCSHSWEP")
    check("CSH-BR-010 AC00003388 5,000 swept 03-16", True, bool(re.search(r"CSHB3100 AC00003388 SWPI \S+\s+AMT\s+5000\.00", sweep)))
    check("AC00003388 sweep accrual from 03-16", 20260316, int(acc.get(("AC00003388", "SW", 202603), {}).get("CA-FIRST-ACCR-DATE", 0)))
    t = acc.get(("AC00006120", "SW", 202603), {})
    check("CSH-BR-011 1.50% segment closed", "98.630137", t.get("CA-CLOSED-ACCR"))
    check("CSH-BR-011 later days at 0.45%", "0.450000", t.get("CA-SEG-RATE"))


def single_day(tmp, name, bdate):
    work = tmp / name
    run = runner(work)
    check(f"{name} init {bdate}", 0, run("init", "--bdate", bdate).returncode)
    r = run("job", "JCSHACCR", "--bdate", bdate)
    check(f"{name} JCSHACCR RC", 0, r.returncode)
    return accruals(work)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshint-"))
    try:
        part_a(tmp)
        acc = single_day(tmp, "B", "20260731")
        jul = acc.get(("AC00004417", "SW", 202607), {})
        aug = acc.get(("AC00004417", "SW", 202608), {})
        check("B July record: 07-31 only", 1, int(jul.get("CA-DAYS", -1)))
        check("B August record: 08-01..08-02", "1.479452", aug.get("CA-MTD-ACCR"))
        check("B August first accrual date", 20260801, int(aug.get("CA-FIRST-ACCR-DATE", 0)))
        acc = single_day(tmp, "C", "20280229")
        feb = acc.get(("AC00004417", "SW", 202802), {})
        check("C leap-year basis 366", 366, int(feb.get("CA-SEG-BASIS", 0)))
        check("C 60,000 x 0.45% / 366", "0.737705", feb.get("CA-MTD-ACCR"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\nCSH INTEREST SCENARIO: {'ALL PASS' if not FAILS else 'FAILURES: ' + ', '.join(FAILS)}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
