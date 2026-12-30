#!/usr/bin/env python3
"""ADV fee-based production credit load scenario test (ADVB1200 / JADVFEEB, sort ADVSFEEB).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-011: fee-based credit = collected advisory fee, on collection, allocated by the account's
split agreement. FEEB7100 writes the advisor legs; ADVB1200 loads the legs of the business date into
WCL.ADV.PROD.KSDS, key advisor + YYYYMM of the business date + invoice id + leg, source 'FEE ', status L.
Init 2026-04-02, billing scenario fixture and Q2 billaum feed. Nothing is collected on the issue date.
Before the collection day (2026-04-06) AC00009002 is short and is collected from its paying account.
Collection day: 8 legs, credit 6,744.66, all LOAD. A rerun of JADVFEEB marks them DUP and adds nothing.
Next business day nothing new is collected: empty framed result.

Usage: python3 tests/apps/adv/test_advfeeb.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/fee"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
from test_cshjrnl import check, edit, FAILS  # noqa: E402
import test_feebill as FB  # noqa: E402
from test_feepayr import designation  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
FCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCFLDC.cpy")
FF = ["FL-ADVISOR-ID", "FL-PERIOD", "FL-INVOICE-ID", "FL-LEG-NO", "FL-ACCOUNT-NO", "FL-ROLE",
      "FL-SPLIT-PCT", "FL-COLLECTED", "FL-CREDIT", "FL-FEE-SOURCE", "FL-RESULT",
      "FL-LEG-BUS-DATE", "FL-BUS-DATE", "FL-SORT-SEQ"]
FRAME: list[bytes] = []


def results(work, dsn="WCL.ADV.JADVFEEB.FEELOAD(0)"):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(dsn)[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: FCB.get(r, f) for f in FF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def fee_rows(work):
    cb, recs, _ = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
    rows = []
    for x in recs:
        if cb.get(x, "PD-SOURCE") == "FEE ":
            rows.append({f: cb.get(x, f) for f in (
                "PD-ADVISOR-ID", "PD-PERIOD", "PD-TRADE-ID", "PD-LEG-NO", "PD-BUS-DATE",
                "PD-ROLE", "PD-CREDIT", "PD-STATUS")})
            rows[-1] = {k: (v.strip() if isinstance(v, str) else v) for k, v in rows[-1].items()}
    return rows


def legs(res):
    return sorted((d["FL-ADVISOR-ID"], d["FL-ACCOUNT-NO"], d["FL-FEE-SOURCE"],
                   D(str(d["FL-CREDIT"])), d["FL-RESULT"]) for d in res)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advfeeb-"))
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

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)
        r = run("stream", "DAILY", "--bdate", "20260402")
        out = r.stdout + r.stderr
        check("daily stream 20260402 runs JADVFEEB", True, "JADVFEEB ENDED" in out and "ABEND" not in out)
        check("issue date: no fee leg loaded", [], results(work))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("issue date: no FEE production rows", [], fee_rows(work))

        def bal(cb, r):
            if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00009002":
                cb.put(r, "CB-SWEEP-BAL", 500)
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal)
        edit(work, "WCL.FEE.PAYACCT.KSDS", "FEECPAYA", lambda cb, r: None,
             lambda cb, recs: [designation("AC00009002", "AC00009001")])
        while bd() < "20260406":
            run("job", "JREFCALR", "--bdate", bd())
        r = run("stream", "DAILY", "--bdate", "20260406")
        out = r.stdout + r.stderr
        check("daily stream 20260406 runs JADVFEEB", True, "JADVFEEB ENDED" in out and "ABEND" not in out)
        res = results(work)
        print("INFO 0406", legs(res))
        exp = sorted([
            ("ADV10001", "AC00003388", "COLL", D("1151.84"), "LOAD"),
            ("ADV10001", "AC00004417", "COLL", D("1570.69"), "LOAD"),
            ("ADV10002", "AC00004417", "COLL", D("1047.12"), "LOAD"),
            ("ADV10002", "AC00006120", "COLL", D("1465.97"), "LOAD"),
            ("ADV10001", "AC00009002", "PAYR", D("1196.71"), "LOAD"),
            ("ADV10001", "AC00009011", "COLL", D("150.00"), "LOAD"),
            ("ADV10002", "AC00009011", "COLL", D("100.00"), "LOAD"),
            ("ADV10002", "AC00009012", "COLL", D("62.33"), "LOAD"),
        ])
        check("8 fee legs loaded", 8, len(res))
        check("legs match FEEB7100 split credits, all LOAD", exp, legs(res))
        check("result framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("total credit loaded 6,744.66", D("6744.66"),
              sum((D(str(d["FL-CREDIT"])) for d in res), D("0")))
        check("period is YYYYMM of the business date", {202604}, {int(d["FL-PERIOD"]) for d in res})
        check("legs dated the business date", {"20260406"}, {str(d["FL-BUS-DATE"]) for d in res})
        check("sorted by advisor, invoice, leg",
              sorted(res, key=lambda d: (d["FL-ADVISOR-ID"], d["FL-INVOICE-ID"], str(d["FL-LEG-NO"]))), res)
        rows = fee_rows(work)
        print("INFO PROD", sorted((r["PD-ADVISOR-ID"], r["PD-TRADE-ID"].strip(), str(r["PD-LEG-NO"]),
                                   str(D(str(r["PD-CREDIT"]))), r["PD-STATUS"]) for r in rows))
        check("8 FEE rows in WCL.ADV.PROD.KSDS", 8, len(rows))
        check("production rows period 202604, dated 20260406, status L",
              {(202604, "20260406", "L")},
              {(int(r["PD-PERIOD"]), str(r["PD-BUS-DATE"]), r["PD-STATUS"]) for r in rows})
        check("production credit 6,744.66", D("6744.66"),
              sum((D(str(r["PD-CREDIT"])) for r in rows), D("0")))
        check("invoice id stored in PD-TRADE-ID matches the load result",
              sorted(d["FL-INVOICE-ID"] for d in res),
              sorted(r["PD-TRADE-ID"].strip() for r in rows))
        cur = results(work, "WCL.ADV.FEELCUR")
        check("current copy WCL.ADV.FEELCUR has the same 8 legs", legs(res), legs(cur))
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("ADV decision report has the fee-based credit load section", True,
              has(dec, "FEE-BASED PRODUCTION CREDIT LOAD (ADVB1200)"))
        check("decision report lists AC00004417 split legs", True,
              has(dec, "ADV10002", "AC00004417", "1,047.12") and has(dec, "ADV10001", "AC00004417", "1,570.69"))
        check("decision report totals loaded 8 credit 6,744.66", True,
              has(dec, "FEE LEGS 0000008", "LOADED 0000008", "6,744.66"))
        check("decision report summary fee-based credit loaded 6,744.66", True,
              has(dec, "FEE-BASED CREDIT LOADED", "6,744.66"))
        rb = run("job", "JADVZFEB", "--bdate", "20260406")
        check("backup JADVZFEB of the fee load result", True, "MAXCC=000" in rb.stdout + rb.stderr)

        rr = run("job", "JADVFEEB", "--bdate", "20260406")
        check("rerun JADVFEEB", True, "JADVFEEB ENDED" in rr.stdout + rr.stderr)
        again = results(work)
        check("rerun: same 8 legs, all DUP", {"DUP"}, {d["FL-RESULT"] for d in again})
        check("rerun: still 8 legs", 8, len(again))
        check("rerun: production rows not duplicated", 8, len(fee_rows(work)))

        run("job", "JREFCALR", "--bdate", "20260406")
        r = run("stream", "DAILY", "--bdate", bd())
        out = r.stdout + r.stderr
        check("next business day runs JADVFEEB", True, "JADVFEEB ENDED" in out and "ABEND" not in out)
        check("next business day: nothing newly collected, empty result", [], results(work))
        check("next day: framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("next day: the 8 FEE rows remain", 8, len(fee_rows(work)))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV FEE CREDIT LOAD SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
