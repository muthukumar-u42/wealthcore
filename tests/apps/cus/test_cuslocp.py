#!/usr/bin/env python3
"""CUS location posting + POS SD roll from settlements (CUSB1100 / JCUSLOCP, POSB1150 / JPOSSDRL).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
DAILY 2026-03-16, then AC00009012's TFAC DTC location is cut from 1,500 to 1,000 (an unexplained
shortfall), then DAILY 2026-03-17 - JSTLSETL settles the five 03-16 trades (CNS / DVP, T+1):
  POS-BR-001 SD roll: AC00004417 TFAC +1,250 (new position: SD 1,250), AC00009010 TFAC +300,
    AC00009011 TFAC -400 -> 600, AC00009012 TFAC -800 -> 700, AC00006120 NWND31 +100,000.
  CUS-BR-002 double-entry movements on LOCMOVE: buys STRT -> DTC, sells DTC -> STRT, run id stamped;
    locations: AC00004417 TFAC DTC 1,250 (new), AC00009011 600, AC00009010 300, NWND31 100,000 (DVP at DTC).
  AC00009012 delivers 800 from 1,000 located -> 200 left, no reject; but the stock record now shows TFAC
    ownership 2,850 vs located 2,350 -> CUSR8200 BREAK 500 and the AC00009012 deficit 500 (recall / buy-in).
  CUS-EX-5: the other securities balance (NWND31 100,000 = 100,000).
Rerun of JCUSLOCP and JPOSSDRL on the same SETTLED generation posts and rolls nothing twice.
A delivery larger than the location (AC00009011 cut to 300 on a second scenario) raises CUS-BR-001 RC 4.
Usage: python3 tests/apps/cus/test_cuslocp.py   (exit 0 = all pass)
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
from test_advpayc import ksds  # noqa: E402

FAILS = []


def N(x):
    return format(D(str(x)).normalize(), 'f')


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def runner(work):
    env = dict(os.environ, WC_WORK=str(work))
    env.pop("WC_INBOX_ROOT", None)

    def run(*a):
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                              capture_output=True, text=True)
    return run


def set_loc(work, acct, sec, qty):
    cb, recs, save = ksds(work, "WCL.CUS.LOCATION.KSDS", "CUSCLOCN")
    for x in recs:
        if (cb.get(x, "CL-ACCOUNT-NO").strip(), cb.get(x, "CL-SECURITY-ID").strip()) == (acct, sec):
            cb.put(x, "CL-QTY", D(qty))
    save(recs)


def locs(work):
    cb, recs, _ = ksds(work, "WCL.CUS.LOCATION.KSDS", "CUSCLOCN")
    return {(cb.get(x, "CL-ACCOUNT-NO").strip(), cb.get(x, "CL-SECURITY-ID").strip(),
             cb.get(x, "CL-LOCATION").strip()): N(cb.get(x, "CL-QTY")) for x in recs}


def sd(work):
    cb, recs, _ = ksds(work, "WCL.POS.POSMAST.KSDS", "POSCPOSM")
    return {(cb.get(x, "PM-ACCOUNT-NO").strip(), cb.get(x, "PM-SECURITY-ID").strip()):
            N(cb.get(x, "PM-SD-QTY")) for x in recs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cuslocp-"))
    try:
        work = tmp / "a"
        run = runner(work)
        check("init", 0, run("init").returncode)
        check("DAILY 2026-03-16", 0, run("days", "20260316", "20260316").returncode)
        check("03-16: nothing settled, TFAC SD of AC00004417 not yet rolled", "0",
              sd(work).get(("AC00004417", "TFAC"), "0"))
        set_loc(work, "AC00009012", "TFAC", 1000)
        r = run("days", "20260317", "20260317")
        check("DAILY 2026-03-17", 0, r.returncode)
        for j in ("JCUSLOCP", "JPOSSDRL", "JCUSZMOV", "JPOSZSDR"):
            check(f"{j} ran OK", True, f"$HASP395 {j} ENDED - OK" in r.stdout)
        s = sd(work)
        check("SD roll AC00004417 TFAC +1,250", "1250", str(s[("AC00004417", "TFAC")]))
        check("SD roll AC00009011 TFAC 1,000 - 400", "600", str(s[("AC00009011", "TFAC")]))
        check("SD roll AC00009012 TFAC 1,500 - 800", "700", str(s[("AC00009012", "TFAC")]))
        check("SD roll AC00006120 NWND31 DVP", "100000", s[("AC00006120", "NWND31")])
        lc = locs(work)
        check("location AC00004417 TFAC DTC new 1,250", "1250", str(lc.get(("AC00004417", "TFAC", "DTC"))))
        check("location AC00009010 TFAC DTC new 300", "300", str(lc.get(("AC00009010", "TFAC", "DTC"))))
        check("location AC00009011 TFAC DTC 1,000 - 400", "600", str(lc.get(("AC00009011", "TFAC", "DTC"))))
        check("location AC00009012 TFAC DTC 1,000 - 800", "200", str(lc.get(("AC00009012", "TFAC", "DTC"))))
        check("restricted BLPK at TRAN untouched", "1100", str(lc.get(("AC00003388", "BLPK", "TRAN"))))
        cb, recs, _ = ksds(work, "WCL.CUS.LOCMOVE.KSDS", "CUSCMOVE")
        mv = {cb.get(x, "MV-SOURCE-REF").strip(): x for x in recs}
        check("5 movements journalled", 5, len(mv))
        b, sl = mv["WC20260316ORD0000417"], mv["WC20260316ORD0000612"]
        check("buy STRT -> DTC 1,250 CNS run-stamped", "STRT DTC 1250 CNS R260317JCUSLOCP1",
              f"{cb.get(b, 'MV-FROM-LOC').strip()} {cb.get(b, 'MV-TO-LOC').strip()} "
              f"{N(cb.get(b, 'MV-QTY'))} {cb.get(b, 'MV-SETTLE-METHOD').strip()} "
              f"{cb.get(b, 'MV-RUN-ID').strip()}")
        check("sell DTC -> STRT 400", "DTC STRT 400",
              f"{cb.get(sl, 'MV-FROM-LOC').strip()} {cb.get(sl, 'MV-TO-LOC').strip()} "
              f"{N(cb.get(sl, 'MV-QTY'))}")
        _, d = report(work, "WCL.CUS.JCUSRDEC.DECRPT")
        check("TFAC stock-record break 500", True, has(d, "TFAC 2,850.0000 2,350.0000 500.0000 BREAK - STKREC"))
        check("AC00009012 deficit 500 -> recall / buy-in", True,
              has(d, "AC00009012 TFAC 700.0000 200.0000 0.0000 DEFICIT - RECALL / BUY-IN"))
        check("CUS-EX-5 NWND31 balanced", True, has(d, "NWND31 100,000.0000 100,000.0000 0.0000 BALANCED"))
        bd = run("bdate").stdout.strip()
        r1 = run("job", "JCUSLOCP", "--bdate", bd)
        r2 = run("job", "JPOSSDRL", "--bdate", bd)
        sp = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*.txt")
                     if f"{bd[2:]}JCUSLOCP" in str(p) or f"{bd[2:]}JPOSSDRL" in str(p))
        check("rerun posts nothing (5 already posted)", True, "POSTED 0000000 ALREADY POSTED 0000005" in sp)
        check("rerun rolls nothing (5 already rolled)", True, "ROLLED 0000000 ALREADY ROLLED 0000005" in sp)
        check("rerun jobs RC 0", True, "MAXCC=0000" in r1.stdout and "MAXCC=0000" in r2.stdout)
        check("SD unchanged after rerun", "1250|600", f"{sd(work)[('AC00004417', 'TFAC')]}|"
                                                     f"{sd(work)[('AC00009011', 'TFAC')]}")
        check("location unchanged after rerun", "1250", str(locs(work).get(("AC00004417", "TFAC", "DTC"))))

        work = tmp / "b"
        run = runner(work)
        run("init")
        run("days", "20260316", "20260316")
        set_loc(work, "AC00009011", "TFAC", 300)
        r = run("days", "20260317", "20260317")
        check("B delivery 400 from 300 located: JCUSLOCP RC 4", True,
              "$HASP395 JCUSLOCP ENDED - OK MAXCC=0004" in r.stdout)
        check("B location goes to -100 (posted, STL delivered)", "-100",
              str(locs(work).get(("AC00009011", "TFAC", "DTC"))))
        _, d = report(work, "WCL.CUS.JCUSRDEC.DECRPT")
        check("B CUS-BR-001 reject on the decision report", True,
              has(d, "04 CUS-BR-001 JCUSLOCP CUSB1100 WC20260316ORD0000612", "DELIVERY EXCEEDS LOCATED QTY"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
