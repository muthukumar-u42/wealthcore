#!/usr/bin/env python3
"""ADV sunset split scenario test (ADVB5300, JADVPAYC step AP020; ADV-EX-9, ADV-BR-052).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Init on 2026-04-06 (BD+3), comp month 2026-03. Legs accrued at 40% (status A) + trades in TRDMAST:
  ADV10002 (successor, T12 600,000): T0000021 AC00004417 8,000.00, T0000022 AC00006120 4,000.00,
           T0000023 AC00003388 2,000.00 (not transitioned) -> gross 14,000.00
  SUNSET0001 retiring ADV10009 -> ADV10002, start 2026-01-05 (year 1, 50%), accounts AC00004417 AC00006120
           -> 12,000.00 x 50% = 6,000.00 to ADV10009 (new payout record), ADV10002 net 8,000.00 (ADV-EX-9)
  ADV10001 (successor, T12 600,000): T0000024 AC00009002 400.00
  SUNSET0002 retiring ADV10008 -> ADV10001, start 2025-01-15 (year 2, 30%), account AC00009002 -> 120.00
  SUNSET0003 inactive -> ignored
Forced rerun splits nothing twice.
Usage: python3 tests/apps/adv/test_advsunset.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_advpayc import ksds  # noqa: E402

FAILS = []
LEGS = [("ADV10002", "T0000021", "AC00004417", "20000.00", "8000.00"),
        ("ADV10002", "T0000022", "AC00006120", "10000.00", "4000.00"),
        ("ADV10002", "T0000023", "AC00003388", "5000.00", "2000.00"),
        ("ADV10001", "T0000024", "AC00009002", "1000.00", "400.00")]
SUNS = [("SUNSET0001", "ADV10009", "ADV10002", 20260105, "A", ["AC00004417", "AC00006120"]),
        ("SUNSET0002", "ADV10008", "ADV10001", 20250115, "A", ["AC00009002"]),
        ("SUNSET0003", "ADV10007", "ADV10002", 20260105, "X", ["AC00003388"])]


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def payouts(work):
    cb, recs, _ = ksds(work, "WCL.ADV.PAYOUT.KSDS", "ADVCPAYO")
    return {cb.get(x, "PO-ADVISOR-ID").strip(): cb.decode(bytes(x)) for x in recs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advsun-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init 2026-04-06", 0, run("init", "--bdate", "20260406").returncode)
        cb, recs, save = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
        for x in recs:
            if cb.get(x, "AM-ADVISOR-ID").strip() in ("ADV10001", "ADV10002"):
                cb.put(x, "AM-T12-PROD", D(600000))
        save(recs)
        cb, recs, save = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
        for adv, t, _acct, cr, pay in LEGS:
            recs.append(cb.new({"PD-ADVISOR-ID": adv, "PD-PERIOD": 202603, "PD-TRADE-ID": t, "PD-LEG-NO": 1,
                                "PD-BUS-DATE": 20260320, "PD-SOURCE": "COMM", "PD-ROLE": "P",
                                "PD-SPLIT-PCT": D(100), "PD-CREDIT": D(cr), "PD-TRADE-COMMISSION": D(cr),
                                "PD-DISCOUNT-AMT": D(0), "PD-ORIG-PERIOD": 0, "PD-ORIG-RATE": D(0),
                                "PD-RATE-APPLIED": D("0.40"), "PD-PAYOUT": D(pay), "PD-STATUS": "A"}))
        save(recs)
        cb, recs, save = ksds(work, "WCL.TRD.TRDMAST.KSDS", "WCTRDREC")
        for _adv, t, acct, _cr, _pay in LEGS:
            recs.append(cb.new({"TR-TRADE-ID": t, "TR-ACCOUNT-NO": acct}))
        save(recs)
        cb, recs, save = ksds(work, "WCL.ADV.SUNSET.KSDS", "ADVCSUNS")
        for sid, ret, suc, start, st, accts in SUNS:
            r = cb.new({"SS-AGREEMENT-ID": sid, "SS-RETIRING-ADV": ret, "SS-SUCCESSOR-ADV": suc,
                        "SS-START-DATE": start, "SS-STATUS": st, "SS-ACCT-CNT": len(accts),
                        "SS-LAST-PERIOD": 202602, "SS-PAID-TOTAL": D(0)})
            for i, a in enumerate(accts, 1):
                cb.put(r, "SS-ACCOUNT", a, i)
            recs.append(r)
        save(recs)
        r = run("job", "JADVPAYC", "--bdate", "20260406")
        check("JADVPAYC MAXCC 0", True, "MAXCC=0000" in r.stdout)
        po = payouts(work)
        g = lambda a, f: D(str(po[a][f]))  # noqa: E731
        check("ADV-EX-9 successor ADV10002 gross 14,000 sunset -6,000 net 8,000", "14000.00|-6000.00|8000.00",
              f"{g('ADV10002', 'PO-GROSS')}|{g('ADV10002', 'PO-SUNSET-ADJ')}|{g('ADV10002', 'PO-NET')}")
        check("ADV-EX-9 retiring ADV10009 new payout record net 6,000.00", "6000.00|6000.00|20260415",
              f"{g('ADV10009', 'PO-SUNSET-ADJ')}|{g('ADV10009', 'PO-NET')}|{po['ADV10009']['PO-PAY-DATE']}")
        check("year 2 at 30%: ADV10008 120.00, ADV10001 net 280.00", "120.00|280.00",
              f"{g('ADV10008', 'PO-NET')}|{g('ADV10001', 'PO-NET')}")
        check("inactive agreement ignored (no ADV10007 payout)", False, "ADV10007" in po)
        cb, recs, _ = ksds(work, "WCL.ADV.SUNSET.KSDS", "ADVCSUNS")
        ss = {cb.get(x, "SS-AGREEMENT-ID").strip(): cb.decode(bytes(x)) for x in recs}
        check("agreements stamped 202603, paid totals 6,000.00 / 120.00", "202603|6000.00|202603|120.00|202602",
              f"{ss['SUNSET0001']['SS-LAST-PERIOD']}|{D(str(ss['SUNSET0001']['SS-PAID-TOTAL']))}|"
              f"{ss['SUNSET0002']['SS-LAST-PERIOD']}|{D(str(ss['SUNSET0002']['SS-PAID-TOTAL']))}|"
              f"{ss['SUNSET0003']['SS-LAST-PERIOD']}")
        run("job", "JADVPAYC", "--bdate", "20260406", "--sym", "PARM=FORCE")
        po = payouts(work)
        check("forced rerun splits nothing twice", "8000.00|6000.00|120.00",
              f"{g('ADV10002', 'PO-NET')}|{g('ADV10009', 'PO-NET')}|{g('ADV10008', 'PO-NET')}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV SUNSET SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
