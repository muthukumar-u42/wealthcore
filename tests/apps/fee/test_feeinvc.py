#!/usr/bin/env python3
"""FEE invoice extract scenario test (FEEB2700 / JFEEINVC, sort FEESINVC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture and Q2 billaum feed; the daily stream bills Q2 and extracts
the invoices issued that day for RPT: AC00004417 2,617.81; AC00006120 1,465.97; AC00003388 1,151.84;
AC00009011 250.00; AC00009012 62.33; AC00009002 1,196.71 (total 6,744.66), kind BILL, with client ids.
Next day: nothing issued, framed empty extract. On 2026-05-11 the off-cycle billing issues the
new-account invoice AC00009010 1,495.89 (bill type N). Advisory closures AC00004417 (2026-05-15) and
AC00009011 (2026-06-29); on 2026-06-30 JFEEPROR issues refund invoices (bill type T, -1,323.29 and
-2.75) which the extract lists as RFND.
The FEE daily decision report lists the invoices issued (reporting rule). Backup JFEEZIVX.

Usage: python3 tests/apps/fee/test_feeinvc.py   (exit 0 = all pass)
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
ICB = Copybook.load(ROOT / "mainframe/copybooks/FEECINVR.cpy")
IF = ["IV-CLIENT-ID", "IV-ACCOUNT-NO", "IV-HOUSEHOLD-ID", "IV-INVOICE-ID", "IV-PERIOD", "IV-BILL-TYPE", "IV-KIND",
      "IV-STATUS", "IV-AMOUNT", "IV-ISSUE-DATE", "IV-PERIOD-START", "IV-PERIOD-END", "IV-BUS-DATE", "IV-SORT-SEQ"]
FRAME: list[bytes] = []
CLOSE = {"AC00004417": 20260515, "AC00009011": 20260629}


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEINVC.INVOICES(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 200):
        r = b[i:i + 200]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: ICB.get(r, f) for f in IF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feeinvc-"))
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

        def day(bdate):
            roll(bdate)
            r = run("stream", "DAILY", "--bdate", bdate)
            check(f"daily stream {bdate} runs JFEEINVC", True, "JFEEINVC ENDED" in r.stdout + r.stderr
                  and "ABEND" not in r.stdout + r.stderr)

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)
        day("20260402")
        res = results(work)
        by = {d["IV-ACCOUNT-NO"]: d for d in res}
        print("INFO 0402", [(d["IV-ACCOUNT-NO"], d["IV-CLIENT-ID"], d["IV-KIND"], str(d["IV-AMOUNT"])) for d in res])
        exp = {"AC00004417": D("2617.81"), "AC00006120": D("1465.97"), "AC00003388": D("1151.84"),
               "AC00009011": D("250.00"), "AC00009012": D("62.33"), "AC00009002": D("1196.71")}
        check("6 Q2 invoices extracted", 6, len(res))
        check("invoice amounts", exp, {k: D(str(v["IV-AMOUNT"])) for k, v in by.items()})
        check("all kind BILL, status IS, bill type Q", True,
              all(d["IV-KIND"] == "BILL" and d["IV-STATUS"] == "IS" and d["IV-BILL-TYPE"] == "Q" for d in res))
        check("client id of AC00004417", "CL00002201", by.get("AC00004417", {}).get("IV-CLIENT-ID"))
        check("period 2026-04-01 .. 2026-06-30", (20260401, 20260630),
              (int(by["AC00004417"]["IV-PERIOD-START"]), int(by["AC00004417"]["IV-PERIOD-END"])))
        check("extract framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("trailer count 6", b"000000006", FRAME[-1][45:54] if len(FRAME) == 2 else FRAME)
        check("trailer amount hash 6,744.66", b"+00000000000674466", FRAME[-1][54:72] if len(FRAME) == 2 else FRAME)
        check("sorted by client", [d["IV-CLIENT-ID"] for d in res], sorted(d["IV-CLIENT-ID"] for d in res))
        run("job", "JFEERDEC", "--bdate", "20260402")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the invoices issued section", True, has(dec, "INVOICES ISSUED TODAY (FEEB2700)"))
        check("decision report lists AC00004417 invoice", True, has(dec, "AC00004417", "2,617.81"))
        check("decision report net amount 6,744.66", True, has(dec, "NET AMOUNT", "6,744.66"))
        rb = run("job", "JFEEZIVX", "--bdate", "20260402")
        check("backup JFEEZIVX of the invoice extract", True, "MAXCC=000" in rb.stdout + rb.stderr)

        day("20260406")
        check("next day: no invoice issued", [], results(work))
        check("next day: extract framed only", [b"HD", b"TL"], [f[:2] for f in FRAME])
        rb = run("job", "JFEEZIVX", "--bdate", "20260406")
        check("backup of an empty (framed) extract", True, "MAXCC=000" in rb.stdout + rb.stderr)

        FB.feed(inbox, "20260511", FB.MAY)
        day("20260511")
        res = results(work)
        print("INFO 0511", [(d["IV-ACCOUNT-NO"], d["IV-BILL-TYPE"], d["IV-KIND"], str(d["IV-AMOUNT"])) for d in res])
        check("off-cycle new-account invoice AC00009010 N 1,495.89", [("AC00009010", "N", "BILL", D("1495.89"))],
              [(d["IV-ACCOUNT-NO"], d["IV-BILL-TYPE"], d["IV-KIND"], D(str(d["IV-AMOUNT"]))) for d in res])

        def acct(cb, r):
            a = cb.get(r, "AC-ACCOUNT-NO").strip()
            if a in CLOSE:
                cb.put(r, "AC-STATUS", "CLOSED")
                cb.put(r, "AC-STATUS-DATE", CLOSE[a])
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)
        day("20260630")
        res = results(work)
        by = {d["IV-ACCOUNT-NO"]: d for d in res}
        print("INFO 0630", [(d["IV-ACCOUNT-NO"], d["IV-BILL-TYPE"], d["IV-KIND"], str(d["IV-AMOUNT"]),
                             str(d["IV-PERIOD-START"])) for d in res])
        check("refund invoices extracted as RFND", ["RFND", "RFND"],
              [by.get(a, {}).get("IV-KIND") for a in ("AC00004417", "AC00009011")])
        check("refund AC00004417 -1,323.29 from 2026-05-16", (D("-1323.29"), 20260516),
              (D(str(by.get("AC00004417", {}).get("IV-AMOUNT", 0))),
               int(by.get("AC00004417", {}).get("IV-PERIOD-START", 0))))
        check("refund AC00009011 -2.75", D("-2.75"), D(str(by.get("AC00009011", {}).get("IV-AMOUNT", 0))))
        check("refunds sorted after bills", [d["IV-SORT-SEQ"] for d in res], sorted(d["IV-SORT-SEQ"] for d in res))
        run("job", "JFEERDEC", "--bdate", "20260630")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report lists the refund invoice", True, has(dec, "RFND", "-1,323.29"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE INVOICE EXTRACT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
