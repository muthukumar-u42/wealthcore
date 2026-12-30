#!/usr/bin/env python3
"""FEE billing extract to RPT scenario test (FEEB7200 / JFEEBILX, sort FEESBILX).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture and Q2 billaum feed; the daily stream bills Q2 and extracts
the invoices issued that day with their billing detail for RPT (fee disclosure, RPT-BR-004):
  AC00004417 AUM 1,250,000 gross 2,617.81 net 2,617.81
  AC00006120 / AC00003388 household 1,250,000 allocated 5,880.00 / 4,620.00 annual, net 1,465.97 / 1,151.84
  AC00009011 minimum applied: gross 124.66, min adj 125.34, net 250.00
  AC00009012 minimum then cap: gross 24.93, min adj 225.07, cap adj -187.67, net 62.33
  AC00009002 1,196.71
Next day: nothing issued, framed empty extract. On 2026-05-11 the off-cycle billing issues the
new-account invoice AC00009010 1,495.89 (bill type N) with its detail. Advisory closures AC00004417
(2026-05-15) and AC00009011 (2026-06-29); on 2026-06-30 JFEEPROR issues refund invoices (bill type T,
-1,323.29 and -2.75) which the extract lists as RFND.
The FEE daily decision report lists the billing extract (reporting rule). Backup JFEEZBLX.

Usage: python3 tests/apps/fee/test_feebilx.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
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
BCB = Copybook.load(ROOT / "mainframe/copybooks/FEECBLRX.cpy")
BF = ["BX-CLIENT-ID", "BX-ACCOUNT-NO", "BX-HOUSEHOLD-ID", "BX-INVOICE-ID", "BX-PERIOD", "BX-BILL-TYPE", "BX-KIND",
      "BX-STATUS", "BX-SCHED-ID", "BX-RESULT", "BX-BILLABLE-AUM", "BX-HH-AUM", "BX-ANNUAL-ALLOC", "BX-DAYS",
      "BX-YEAR-DAYS", "BX-GROSS-FEE", "BX-MIN-ADJ", "BX-CAP-ADJ", "BX-NET-FEE", "BX-AMOUNT", "BX-ISSUE-DATE",
      "BX-PERIOD-START", "BX-BUS-DATE", "BX-SORT-SEQ"]
FRAME: list[bytes] = []
CLOSE = {"AC00004417": 20260515, "AC00009011": 20260629}


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEBILX.BILLEXTR(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 250):
        r = b[i:i + 250]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: BCB.get(r, f) for f in BF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def dec(d, f):
    return D(str(d.get(f, 0)))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feebilx-"))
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
            while bd() < to and n < 80:
                run("job", "JREFCALR", "--bdate", bd())
                n += 1
            return bd()

        def day(bdate, job="JFEEBILX"):
            roll(bdate)
            r = run("stream", "DAILY", "--bdate", bdate)
            check(f"daily stream {bdate} runs {job}", True, f"{job} ENDED" in r.stdout + r.stderr
                  and "ABEND" not in r.stdout + r.stderr)

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)
        day("20260402")
        res = results(work)
        by = {d["BX-ACCOUNT-NO"]: d for d in res}
        print("INFO 0402", [(d["BX-ACCOUNT-NO"], d["BX-KIND"], d["BX-RESULT"], str(d["BX-BILLABLE-AUM"]),
                             str(d["BX-GROSS-FEE"]), str(d["BX-MIN-ADJ"]), str(d["BX-CAP-ADJ"]),
                             str(d["BX-NET-FEE"]), str(d["BX-AMOUNT"])) for d in res])
        exp = {"AC00004417": D("2617.81"), "AC00006120": D("1465.97"), "AC00003388": D("1151.84"),
               "AC00009011": D("250.00"), "AC00009012": D("62.33"), "AC00009002": D("1196.71")}
        check("6 Q2 bills extracted", 6, len(res))
        check("invoice amounts", exp, {k: dec(v, "BX-AMOUNT") for k, v in by.items()})
        check("all kind BILL, result DETL, bill type Q", True,
              all(d["BX-KIND"] == "BILL" and d["BX-RESULT"] == "DETL" and d["BX-BILL-TYPE"] == "Q" for d in res))
        check("net fee of the detail = invoice amount", True, all(dec(d, "BX-NET-FEE") == dec(d, "BX-AMOUNT") for d in res))
        a = by.get("AC00004417", {})
        check("AC00004417 AUM 1,250,000, gross = net 2,617.81, 91/365 days",
              (D("1250000.00"), D("2617.81"), 91, 365),
              (dec(a, "BX-BILLABLE-AUM"), dec(a, "BX-GROSS-FEE"), int(a.get("BX-DAYS", 0)), int(a.get("BX-YEAR-DAYS", 0))))
        check("household GS44 annual allocation 5,880.00 / 4,620.00", (D("5880.00"), D("4620.00")),
              (dec(by.get("AC00006120", {}), "BX-ANNUAL-ALLOC"), dec(by.get("AC00003388", {}), "BX-ANNUAL-ALLOC")))
        m = by.get("AC00009011", {})
        check("AC00009011 minimum: gross 124.66 + min adj 125.34 = 250.00",
              (D("124.66"), D("125.34"), D("250.00")), (dec(m, "BX-GROSS-FEE"), dec(m, "BX-MIN-ADJ"), dec(m, "BX-NET-FEE")))
        c = by.get("AC00009012", {})
        check("AC00009012 minimum then cap: 24.93 + 225.07 - 187.67 = 62.33",
              (D("24.93"), D("225.07"), D("-187.67"), D("62.33")),
              (dec(c, "BX-GROSS-FEE"), dec(c, "BX-MIN-ADJ"), dec(c, "BX-CAP-ADJ"), dec(c, "BX-NET-FEE")))
        check("client id of AC00004417", "CL00002201", a.get("BX-CLIENT-ID"))
        check("extract framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("trailer count 6", b"000000006", FRAME[-1][45:54] if len(FRAME) == 2 else FRAME)
        check("sorted by client", [d["BX-CLIENT-ID"] for d in res], sorted(d["BX-CLIENT-ID"] for d in res))
        _, decr = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the billing extract section", True, has(decr, "BILLING EXTRACT TO RPT (FEEB7200)"))
        check("decision report lists AC00009012 cap adjustment", True, has(decr, "AC00009012", "-187.67", "DETL"))
        check("decision report summary 6 records, 6 bills", True,
              has(decr, "BILLING EXTRACT RECORDS 0000006", "BILLS 0000006"))
        check("decision report summary billing extract net 6,744.66", True, has(decr, "BILLING EXTRACT TO RPT ", "6,744.66"))
        rb = run("job", "JFEEZBLX", "--bdate", "20260402")
        check("backup JFEEZBLX of the billing extract", True, "MAXCC=000" in rb.stdout + rb.stderr)

        day("20260406")
        check("next day: no invoice issued", [], results(work))
        check("next day: extract framed only", [b"HD", b"TL"], [f[:2] for f in FRAME])

        FB.feed(inbox, "20260511", FB.MAY)
        day("20260511")
        res = results(work)
        print("INFO 0511", [(d["BX-ACCOUNT-NO"], d["BX-BILL-TYPE"], d["BX-KIND"], d["BX-RESULT"], str(d["BX-AMOUNT"]),
                             str(d["BX-DAYS"])) for d in res])
        check("off-cycle new-account invoice AC00009010 N 1,495.89 with detail",
              [("AC00009010", "N", "BILL", "DETL", D("1495.89"))],
              [(d["BX-ACCOUNT-NO"], d["BX-BILL-TYPE"], d["BX-KIND"], d["BX-RESULT"], dec(d, "BX-AMOUNT")) for d in res])

        def acct(cb, r):
            x = cb.get(r, "AC-ACCOUNT-NO").strip()
            if x in CLOSE:
                cb.put(r, "AC-STATUS", "CLOSED")
                cb.put(r, "AC-STATUS-DATE", CLOSE[x])
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)
        day("20260630")
        res = results(work)
        by = {d["BX-ACCOUNT-NO"]: d for d in res}
        print("INFO 0630", [(d["BX-ACCOUNT-NO"], d["BX-BILL-TYPE"], d["BX-KIND"], d["BX-RESULT"], str(d["BX-AMOUNT"]))
                            for d in res])
        check("refund invoices extracted as RFND", ["RFND", "RFND"],
              [by.get(x, {}).get("BX-KIND") for x in ("AC00004417", "AC00009011")])
        check("refund AC00004417 -1,323.29 from 2026-05-16", (D("-1323.29"), 20260516),
              (dec(by.get("AC00004417", {}), "BX-AMOUNT"), int(by.get("AC00004417", {}).get("BX-PERIOD-START", 0))))
        check("refund AC00009011 -2.75", D("-2.75"), dec(by.get("AC00009011", {}), "BX-AMOUNT"))
        check("refunds carry no billing detail (NA)", {"NA"},
              {by.get(x, {}).get("BX-RESULT") for x in ("AC00004417", "AC00009011")})
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE BILLING EXTRACT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
