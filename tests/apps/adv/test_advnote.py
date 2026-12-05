#!/usr/bin/env python3
"""ADV forgivable note scenario test (ADVB5200 / JADVNOTE; ADV-EX-8, ADV-BR-051).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Init on 2026-03-31 (month end) with notes planted in WCL.ADV.NOTE.KSDS:
  NOTE000001 ADV10001 120,000 / 60 from 2024-05, 21 instalments done -> March forgives 2,000.00 (22nd),
             balance 76,000.00; ADV10001 terminates 2026-04-15 -> April month end: receivable 76,000.00, T
  NOTE000002 ADV10002 100,000 / 60, 59 done (98,333.53) -> the last instalment takes the rest 1,666.47, F
  NOTE000003 ADV19999 (not on ADVMAST) -> RJ ADV-BR-001, RC 8
  NOTE000004 ADV10002 starts 2026-05 -> untouched
Rerun on 03-31 forgives nothing twice.
Usage: python3 tests/apps/adv/test_advnote.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_advpayc import ksds  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402

FAILS = []
NOTES = [("NOTE000001", "ADV10001", "120000.00", 60, 202405, 21, "42000.00", "78000.00", 202602),
         ("NOTE000002", "ADV10002", "100000.00", 60, 202104, 59, "98333.53", "1666.47", 202602),
         ("NOTE000003", "ADV19999", "50000.00", 50, 202501, 10, "10000.00", "40000.00", 202602),
         ("NOTE000004", "ADV10002", "60000.00", 60, 202605, 0, "0", "60000.00", 0)]


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def notes(work):
    cb, recs, _ = ksds(work, "WCL.ADV.NOTE.KSDS", "ADVCNOTE")
    return {cb.get(r, "NT-NOTE-ID").strip(): cb.decode(bytes(r)) for r in recs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advnote-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init 2026-03-31", 0, run("init", "--bdate", "20260331").returncode)
        cb, recs, save = ksds(work, "WCL.ADV.NOTE.KSDS", "ADVCNOTE")
        for nid, adv, pr, term, start, cnt, fg, bal, last in NOTES:
            recs.append(cb.new({"NT-NOTE-ID": nid, "NT-ADVISOR-ID": adv, "NT-PRINCIPAL": D(pr),
                                "NT-TERM-MONTHS": term, "NT-START-PERIOD": start, "NT-FORGIVEN-CNT": cnt,
                                "NT-FORGIVEN-AMT": D(fg), "NT-BALANCE": D(bal), "NT-LAST-PERIOD": last,
                                "NT-STATUS": "A", "NT-RECEIVABLE": D(0), "NT-TERM-DATE": 0}))
        save(recs)
        r = run("job", "JADVNOTE", "--bdate", "20260331")
        check("March month end MAXCC 8 (unknown advisor note)", True, "MAXCC=0008" in r.stdout)
        n = notes(work)
        check("ADV-EX-8 NOTE000001 22nd instalment 2,000.00 -> balance 76,000.00", "22|44000.00|76000.00|A",
              f"{n['NOTE000001']['NT-FORGIVEN-CNT']}|{D(str(n['NOTE000001']['NT-FORGIVEN-AMT']))}|"
              f"{D(str(n['NOTE000001']['NT-BALANCE']))}|{n['NOTE000001']['NT-STATUS']}")
        check("NOTE000002 last instalment takes the rest -> F", "60|100000.00|0.00|F",
              f"{n['NOTE000002']['NT-FORGIVEN-CNT']}|{D(str(n['NOTE000002']['NT-FORGIVEN-AMT']))}|"
              f"{D(str(n['NOTE000002']['NT-BALANCE']))}|{n['NOTE000002']['NT-STATUS']}")
        check("NOTE000003 unknown advisor untouched", "10|202602",
              f"{n['NOTE000003']['NT-FORGIVEN-CNT']}|{n['NOTE000003']['NT-LAST-PERIOD']}")
        check("NOTE000004 not started untouched", "0|60000.00",
              f"{n['NOTE000004']['NT-FORGIVEN-CNT']}|{D(str(n['NOTE000004']['NT-BALANCE']))}")
        cat = Catalog(work)
        rpt = cat.path(cat.resolve("WCL.ADV.JADVNOTE.NOTERPT(0)")[0]).read_bytes().decode("latin-1")
        check("NOTERPT total forgiven 3,666.47 (taxable comp)", True, "3,666.47" in rpt)
        run("job", "JADVNOTE", "--bdate", "20260331")
        n = notes(work)
        check("rerun forgives nothing twice", "22|76000.00",
              f"{n['NOTE000001']['NT-FORGIVEN-CNT']}|{D(str(n['NOTE000001']['NT-BALANCE']))}")
        cb, recs, save = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
        for x in recs:
            if cb.get(x, "AM-ADVISOR-ID").strip() == "ADV10001":
                cb.put(x, "AM-TERM-DATE", 20260415)
        save(recs)
        rolls = 0
        while run("bdate").stdout.strip() < "20260430" and rolls < 30:
            run("job", "JREFCALR", "--bdate", run("bdate").stdout.strip())
            rolls += 1
        check("rolled to April month end", "20260430", run("bdate").stdout.strip())
        run("job", "JADVNOTE", "--bdate", "20260430")
        n = notes(work)
        check("ADV-EX-8 leaves after 22 months -> receivable 76,000.00", "T|76000.00|0.00|20260415",
              f"{n['NOTE000001']['NT-STATUS']}|{D(str(n['NOTE000001']['NT-RECEIVABLE']))}|"
              f"{D(str(n['NOTE000001']['NT-BALANCE']))}|{n['NOTE000001']['NT-TERM-DATE']}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV NOTE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
