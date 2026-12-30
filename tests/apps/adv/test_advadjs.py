#!/usr/bin/env python3
"""ADV production adjustment scenario test (ADVB1400 / JADVADJS, sort ADVSADJS).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Manual production adjustments (AD07 maker, AD08 checker). Only an approved request (status A)
with a checker different from the maker is loaded into WCL.ADV.PROD.KSDS, source ADJS, status L.
The amount is signed. Init 2026-04-06, no feed: empty framed result.
Feed on the next business day:
  ADJ0000000001 ADV10001  500.00 approved, checker differs -> LOAD
  ADJ0000000002 ADV10002 -125.25 approved, checker differs -> LOAD
  ADJ0000000003 ADV10001  100.00 pending -> PEND
  ADJ0000000004 ADV10001   75.00 approved, checker = maker -> REJ
  ADJ0000000005 ADV99999   50.00 approved, unknown advisor -> REJ
  ADJ0000000006 ADV10002    0.00 approved -> REJ
  ADJ0000000007 ADV10001   20.00 approved, dated the prior business day -> STALE
  ADJ0000000008 ADV10002   30.00 checker-rejected -> PEND
Rerun marks the loaded adjustments DUP. Next day without a feed: empty result, rows remain.

Usage: python3 tests/apps/adv/test_advadjs.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
from test_cshjrnl import check, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
ACB = Copybook.load(ROOT / "mainframe/copybooks/ADVCAJRS.cpy")
AF = ["AR-ADVISOR-ID", "AR-PERIOD", "AR-ADJUST-ID", "AR-AMOUNT", "AR-REASON", "AR-MAKER",
      "AR-CHECKER", "AR-STATUS", "AR-RESULT", "AR-REQ-BUS-DATE", "AR-BUS-DATE", "AR-SORT-SEQ"]
FRAME: list[bytes] = []


def results(work, dsn="WCL.ADV.JADVADJS.ADJRES(0)"):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(dsn)[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 160):
        r = b[i:i + 160]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: ACB.get(r, f) for f in AF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def adj_rows(work):
    cb, recs, _ = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
    rows = []
    for x in recs:
        if cb.get(x, "PD-SOURCE") == "ADJS":
            d = {f: cb.get(x, f) for f in ("PD-ADVISOR-ID", "PD-PERIOD", "PD-TRADE-ID", "PD-LEG-NO",
                                           "PD-BUS-DATE", "PD-CREDIT", "PD-STATUS")}
            rows.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return rows


def feed(inbox, bdate, recs):
    d = inbox / bdate
    d.mkdir(parents=True, exist_ok=True)
    doc = {"file_id": "ADJREQ", "copybook": "ADVCAJIN", "bus_date": int(bdate),
           "record_type": {"field": "AJ-REC-TYPE", "value": "AJ"}, "hash_field": "AJ-AMOUNT",
           "key_field": "AJ-ADJUST-ID", "records": recs}
    (d / "adjreq.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))


def A(aid, adv, amt, status="A", maker="MAKER01", checker="CHECK01", bdate=0):
    return {"AJ-ADJUST-ID": aid, "AJ-ADVISOR-ID": adv, "AJ-AMOUNT": amt, "AJ-REASON": "MANL",
            "AJ-MAKER": maker, "AJ-CHECKER": checker, "AJ-STATUS": status, "AJ-BUS-DATE": bdate}


def view(res):
    return sorted((d["AR-ADJUST-ID"], d["AR-ADVISOR-ID"], D(str(d["AR-AMOUNT"])), d["AR-RESULT"]) for d in res)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advadjs-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        def bd():
            return run("bdate").stdout.strip()

        check("init 2026-04-06", 0, run("init", "--bdate", "20260406").returncode)
        r = run("stream", "DAILY", "--bdate", "20260406")
        out = r.stdout + r.stderr
        check("daily stream 20260406 runs JADVADJS", True, "JADVADJS ENDED" in out and "ABEND" not in out)
        check("no adjustment feed: empty result", [], results(work))
        check("result framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("no ADJS production rows", [], adj_rows(work))

        run("job", "JREFCALR", "--bdate", bd())
        day = bd()
        feed(inbox, day, [
            A("ADJ0000000001", "ADV10001", 500.00),
            A("ADJ0000000002", "ADV10002", -125.25),
            A("ADJ0000000003", "ADV10001", 100.00, status="P", checker=""),
            A("ADJ0000000004", "ADV10001", 75.00, checker="MAKER01"),
            A("ADJ0000000005", "ADV99999", 50.00),
            A("ADJ0000000006", "ADV10002", 0.00),
            A("ADJ0000000007", "ADV10001", 20.00, bdate=20260406),
            A("ADJ0000000008", "ADV10002", 30.00, status="R"),
        ])
        r = run("stream", "DAILY", "--bdate", day)
        out = r.stdout + r.stderr
        check("daily stream with adjustment feed runs JADVADJS", True,
              "JADVADJS ENDED" in out and "ABEND" not in out)
        res = results(work)
        print("INFO", day, view(res))
        check("8 adjustment requests reported", 8, len(res))
        check("approved adjustments loaded, others held or rejected", sorted([
            ("ADJ0000000001", "ADV10001", D("500.00"), "LOAD"),
            ("ADJ0000000002", "ADV10002", D("-125.25"), "LOAD"),
            ("ADJ0000000003", "ADV10001", D("100.00"), "PEND"),
            ("ADJ0000000004", "ADV10001", D("75.00"), "REJ"),
            ("ADJ0000000005", "ADV99999", D("50.00"), "REJ"),
            ("ADJ0000000006", "ADV10002", D("0.00"), "REJ"),
            ("ADJ0000000007", "ADV10001", D("20.00"), "STALE"),
            ("ADJ0000000008", "ADV10002", D("30.00"), "PEND"),
        ]), view(res))
        check("result framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("sorted by result, advisor, adjustment",
              sorted(res, key=lambda d: (d["AR-SORT-SEQ"], d["AR-ADVISOR-ID"], d["AR-ADJUST-ID"])), res)
        rows = adj_rows(work)
        print("INFO PROD", rows)
        check("2 ADJS production rows", 2, len(rows))
        check("production rows are the two approved adjustments",
              [("ADV10001", "ADJ0000000001", D("500.00")), ("ADV10002", "ADJ0000000002", D("-125.25"))],
              sorted((x["PD-ADVISOR-ID"], x["PD-TRADE-ID"], D(str(x["PD-CREDIT"]))) for x in rows))
        check("production rows period YYYYMM, dated the business date, status L, leg 1",
              {(int(day[:6]), day, "L", 1)},
              {(int(x["PD-PERIOD"]), str(x["PD-BUS-DATE"]), x["PD-STATUS"], int(x["PD-LEG-NO"])) for x in rows})
        cur = results(work, "WCL.ADV.ADJSCUR")
        check("current copy WCL.ADV.ADJSCUR matches the result", view(res), view(cur))
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("ADV decision report has the production adjustment section", True,
              has(dec, "PRODUCTION ADJUSTMENTS (ADVB1400)"))
        check("decision report lists the loaded adjustments", True,
              has(dec, "ADJ0000000001", "500.00") and has(dec, "ADJ0000000002", "125.25"))
        check("decision report summary adjustment credit loaded 374.75", True,
              has(dec, "ADJUSTMENT CREDIT LOADED", "374.75"))
        rb = run("job", "JADVZADJ", "--bdate", day)
        check("backup JADVZADJ of the adjustment result", True, "MAXCC=000" in rb.stdout + rb.stderr)

        rr = run("job", "JADVADJS", "--bdate", day)
        check("rerun JADVADJS", True, "JADVADJS ENDED" in rr.stdout + rr.stderr)
        again = results(work)
        check("rerun: previously loaded adjustments are DUP", {"DUP"},
              {d["AR-RESULT"] for d in again if d["AR-ADJUST-ID"] in ("ADJ0000000001", "ADJ0000000002")})
        check("rerun: production rows not duplicated", 2, len(adj_rows(work)))

        run("job", "JREFCALR", "--bdate", day)
        r = run("stream", "DAILY", "--bdate", bd())
        out = r.stdout + r.stderr
        check("next business day runs JADVADJS", True, "JADVADJS ENDED" in out and "ABEND" not in out)
        check("next day without a feed: empty result", [], results(work))
        check("next day: framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("next day: adjustment production rows remain", 2, len(adj_rows(work)))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV ADJUSTMENT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
