#!/usr/bin/env python3
"""FEE deferred revenue to GLX scenario test (FEEB7300 / JFEEDEFR, sort FEESDEFR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

GLX-BR-021: advisory fees billed in advance are deferred and recognised daily by actual days of the
billing period; recognised to date = round(fee x days elapsed / days in period), the last day takes
the remainder.
Init 2026-04-02, billing scenario fixture and Q2 billaum feed; the daily stream bills Q2 (6 bills,
6,744.66, service period 2026-04-01 .. 2026-06-30 = 91 days).
  2026-04-02: 2 days elapsed; AC00004417 2,617.81 -> to date 57.53, today 28.76, deferred 2,560.28.
  2026-04-30: 30 days; AC00004417 recognised to date / month to date 863.01 (GS-48 April),
              deferred 1,754.80.
  2026-05-01: AC00004417 month to date = today.
  2026-06-30: last day, every bill fully recognised, deferred 0.
Advisory closures AC00004417 (2026-05-15) and AC00009011 (2026-06-29): termination refunds (bill
type T) issued 2026-06-30 are listed as RFND on 2026-06-30 and fully recognised that day.
The FEE daily decision report lists the deferrals (reporting rule). Backup JFEEZDFR.

Usage: python3 tests/apps/fee/test_feedefr.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/fee"))
from test_cshjrnl import check, edit, FAILS  # noqa: E402
import test_feebill as FB  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
DCB = Copybook.load(ROOT / "mainframe/copybooks/FEECDEFR.cpy")
DF = ["DR-ACCOUNT-NO", "DR-PERIOD", "DR-BILL-TYPE", "DR-INVOICE-ID", "DR-KIND", "DR-STATUS", "DR-FEE",
      "DR-PERIOD-START", "DR-PERIOD-END", "DR-PERIOD-DAYS", "DR-DAYS-ELAPSED", "DR-RECOG-TO-DATE",
      "DR-RECOG-TODAY", "DR-RECOG-MTD", "DR-DEFERRED", "DR-ISSUE-DATE", "DR-BUS-DATE", "DR-SORT-SEQ"]
FRAME: list[bytes] = []
CLOSE = {"AC00004417": 20260515, "AC00009011": 20260629}


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEDEFR.DEFREV(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 200):
        r = b[i:i + 200]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: DCB.get(r, f) for f in DF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def dec(d, f):
    return D(str(d.get(f, 0)))


def recog(fee, elapsed, days):
    if elapsed <= 0:
        return D("0.00")
    if elapsed >= days:
        return fee
    return (fee * elapsed / days).quantize(D("0.01"), rounding=ROUND_HALF_UP)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feedefr-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        def bd():
            return run("bdate").stdout.strip()

        def roll(to):
            n = 0
            while bd() < to and n < 120:
                run("job", "JREFCALR", "--bdate", bd())
                n += 1
            return bd()

        def day(bdate):
            roll(bdate)
            r = run("stream", "DAILY", "--bdate", bdate)
            check(f"daily stream {bdate} runs JFEEDEFR", True, "JFEEDEFR ENDED" in r.stdout + r.stderr
                  and "ABEND" not in r.stdout + r.stderr)

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)
        day("20260402")
        res = results(work)
        by = {(d["DR-ACCOUNT-NO"], d["DR-BILL-TYPE"]): d for d in res}
        print("INFO 0402", [(d["DR-ACCOUNT-NO"], d["DR-KIND"], str(d["DR-FEE"]), d["DR-DAYS-ELAPSED"],
                             str(d["DR-RECOG-TO-DATE"]), str(d["DR-RECOG-TODAY"]), str(d["DR-RECOG-MTD"]),
                             str(d["DR-DEFERRED"])) for d in res])
        check("6 Q2 bills in deferral", 6, len(res))
        check("extract framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("period 91 days, 2 elapsed", {(91, 2)},
              {(int(d["DR-PERIOD-DAYS"]), int(d["DR-DAYS-ELAPSED"])) for d in res})
        a = by.get(("AC00004417", "Q"), {})
        check("AC00004417 2,617.81: to date 57.53, today 28.76, deferred 2,560.28",
              (D("2617.81"), D("57.53"), D("28.76"), D("2560.28")),
              (dec(a, "DR-FEE"), dec(a, "DR-RECOG-TO-DATE"), dec(a, "DR-RECOG-TODAY"), dec(a, "DR-DEFERRED")))
        check("recognised to date = round(fee x elapsed / days) for every bill", True,
              all(dec(d, "DR-RECOG-TO-DATE") == recog(dec(d, "DR-FEE"), int(d["DR-DAYS-ELAPSED"]),
                                                      int(d["DR-PERIOD-DAYS"])) for d in res))
        check("deferred = fee - recognised to date", True,
              all(dec(d, "DR-DEFERRED") == dec(d, "DR-FEE") - dec(d, "DR-RECOG-TO-DATE") for d in res))
        check("total fees in deferral 6,744.66", D("6744.66"), sum((dec(d, "DR-FEE") for d in res), D("0")))
        _, decr = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the deferred revenue section", True,
              has(decr, "DEFERRED REVENUE TO GLX (FEEB7300)"))
        check("decision report lists AC00004417", True, has(decr, "AC00004417 2026Q2 Q BILL", "2,560.28"))
        check("decision report summary deferrals 6", True, has(decr, "DEFERRALS 0000006", "BILLS 0000006"))
        rb = run("job", "JFEEZDFR", "--bdate", "20260402")
        check("backup JFEEZDFR of the deferred revenue file", True, "MAXCC=000" in rb.stdout + rb.stderr)

        day("20260430")
        res = results(work)
        by = {(d["DR-ACCOUNT-NO"], d["DR-BILL-TYPE"]): d for d in res}
        a = by.get(("AC00004417", "Q"), {})
        print("INFO 0430", [(d["DR-ACCOUNT-NO"], d["DR-KIND"], d["DR-DAYS-ELAPSED"], str(d["DR-RECOG-TO-DATE"]),
                             str(d["DR-RECOG-MTD"]), str(d["DR-DEFERRED"])) for d in res])
        check("April 30: 30 days elapsed", 30, int(a.get("DR-DAYS-ELAPSED", 0)))
        check("April 30: AC00004417 April recognition 863.01 (GS-48)", (D("863.01"), D("863.01")),
              (dec(a, "DR-RECOG-TO-DATE"), dec(a, "DR-RECOG-MTD")))
        check("April 30: AC00004417 deferred 1,754.80", D("1754.80"), dec(a, "DR-DEFERRED"))

        day("20260501")
        res = results(work)
        by = {(d["DR-ACCOUNT-NO"], d["DR-BILL-TYPE"]): d for d in res}
        a = by.get(("AC00004417", "Q"), {})
        print("INFO 0501", [(d["DR-ACCOUNT-NO"], d["DR-KIND"], d["DR-DAYS-ELAPSED"], str(d["DR-RECOG-TO-DATE"]),
                             str(d["DR-RECOG-TODAY"]), str(d["DR-RECOG-MTD"])) for d in res])
        check("May 1: month to date = recognised today", dec(a, "DR-RECOG-TODAY"), dec(a, "DR-RECOG-MTD"))
        check("May 1: 31 days elapsed", 31, int(a.get("DR-DAYS-ELAPSED", 0)))

        FB.feed(inbox, "20260511", FB.MAY)

        def acct(cb, r):
            x = cb.get(r, "AC-ACCOUNT-NO").strip()
            if x in CLOSE:
                cb.put(r, "AC-STATUS", "CLOSED")
                cb.put(r, "AC-STATUS-DATE", CLOSE[x])
        roll("20260514")
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)
        day("20260630")
        res = results(work)
        print("INFO 0630", [(d["DR-ACCOUNT-NO"], d["DR-BILL-TYPE"], d["DR-KIND"], str(d["DR-FEE"]),
                             str(d["DR-PERIOD-START"]), d["DR-PERIOD-DAYS"], d["DR-DAYS-ELAPSED"],
                             str(d["DR-RECOG-TO-DATE"]), str(d["DR-RECOG-TODAY"]), str(d["DR-DEFERRED"]))
                            for d in res])
        bills = [d for d in res if d["DR-KIND"] == "BILL"]
        rfnd = [d for d in res if d["DR-KIND"] == "RFND"]
        check("quarter end: bills fully recognised, deferred 0", True,
              len(bills) >= 6 and all(dec(d, "DR-DEFERRED") == 0 and dec(d, "DR-RECOG-TO-DATE") == dec(d, "DR-FEE")
                                      for d in bills))
        check("quarter end: termination refunds listed as RFND", ["AC00004417", "AC00009011"],
              sorted(d["DR-ACCOUNT-NO"] for d in rfnd))
        check("refunds negative and fully recognised on the last day", True,
              all(dec(d, "DR-FEE") < 0 and dec(d, "DR-DEFERRED") == 0 for d in rfnd))
        rb = run("job", "JFEEDEFR", "--bdate", "20260630")
        check("rerun JFEEDEFR", True, "JFEEDEFR ENDED" in rb.stdout + rb.stderr)
        check("rerun: same deferrals", len(res), len(results(work)))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE DEFERRED REVENUE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
