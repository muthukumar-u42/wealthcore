#!/usr/bin/env python3
"""ADV trail (12b-1) credit load scenario test (ADVB1300 / JADVTRAL, sort ADVSTRAL).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-012: trails (12b-1, illustrative) credited on receipt. Each receipt is allocated by the
account's split agreement (TRD-BR-040); no agreement -> 100% to the primary advisor. Non-primary
legs rounded half-up, primary leg takes the residual cent (TRD-BR-041).
Init 2026-04-06. No trail feed: JADVTRAL lands an empty file and writes an empty framed result.
Feed on 2026-04-07:
  TR0000000001 AC00004417 1,000.01 R1000101 -> ADV10001 60% 600.01 / ADV10002 40% 400.00
  TR0000000002 AC00003388   250.00
  TR0000000003 AC00006120   125.55
  TR0000000004 AC99999999    10.00 unknown account, rejected
  TR0000000005 AC00003388     0.00 amount not positive, rejected
  TR0000000006 AC00006120    40.00 receipt date 20260406, stale
Rerun marks the loaded legs DUP. Next business day without a feed: empty result, rows remain.

Usage: python3 tests/apps/adv/test_advtral.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D, ROUND_HALF_UP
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
TCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCTRLD.cpy")
TF = ["TL-ADVISOR-ID", "TL-PERIOD", "TL-RECEIPT-ID", "TL-LEG-NO", "TL-ACCOUNT-NO", "TL-FUND-ID",
      "TL-ROLE", "TL-SPLIT-PCT", "TL-RECEIVED", "TL-CREDIT", "TL-ALLOC", "TL-RESULT",
      "TL-RECEIPT-DATE", "TL-BUS-DATE", "TL-SORT-SEQ"]
FRAME: list[bytes] = []


def results(work, dsn="WCL.ADV.JADVTRAL.TRAILLD(0)"):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(dsn)[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 180):
        r = b[i:i + 180]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: TCB.get(r, f) for f in TF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def trail_rows(work):
    cb, recs, _ = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
    rows = []
    for x in recs:
        if cb.get(x, "PD-SOURCE") == "TRAL":
            d = {f: cb.get(x, f) for f in ("PD-ADVISOR-ID", "PD-PERIOD", "PD-TRADE-ID", "PD-LEG-NO",
                                           "PD-BUS-DATE", "PD-CREDIT", "PD-STATUS")}
            rows.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return rows


def accounts(work):
    cb, recs, _ = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    return {cb.get(x, "AC-ACCOUNT-NO").strip(): (cb.get(x, "AC-REP-CODE").strip(),
                                                 cb.get(x, "AC-PRIMARY-ADV").strip()) for x in recs}


def splits(work):
    cb, recs, _ = ksds(work, "WCL.ADV.SPLIT.KSDS", "ADVCSPLT")
    out = {}
    for x in recs:
        if cb.get(x, "SA-STATUS").strip() != "ACTIVE":
            continue
        legs = []
        for i in range(1, int(cb.get(x, "SA-LEG-CNT")) + 1):
            legs.append((cb.get(x, "SA-LEG-ADV", i).strip(), cb.get(x, "SA-LEG-ROLE", i).strip(),
                         D(str(cb.get(x, "SA-LEG-PCT", i)))))
        out[cb.get(x, "SA-REP-CODE").strip()] = legs
    return out


def expected_legs(acct_map, split_map, receipts):
    exp = []
    for rid, acct, amt in receipts:
        rep, primary = acct_map[acct]
        legs = split_map.get(rep)
        if not legs:
            exp.append((primary, rid, acct, D(amt), "DFLT", "LOAD"))
            continue
        others = D("0")
        prim = next(l for l in legs if l[1] == "P")
        for adv, role, pct in legs:
            if role == "P":
                continue
            part = (D(amt) * pct / 100).quantize(D("0.01"), rounding=ROUND_HALF_UP)
            others += part
            exp.append((adv, rid, acct, part, "CRED", "LOAD"))
        exp.append((prim[0], rid, acct, D(amt) - others, "CRED", "LOAD"))
    return sorted(exp)


def feed(inbox, bdate, recs):
    d = inbox / bdate
    d.mkdir(parents=True, exist_ok=True)
    doc = {"file_id": "TRAILIN", "copybook": "ADVCTRAI", "bus_date": int(bdate),
           "record_type": {"field": "TI-REC-TYPE", "value": "TI"}, "hash_field": "TI-AMOUNT",
           "key_field": "TI-RECEIPT-ID", "records": recs}
    (d / "trails.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))


def T(rid, acct, amt, fund="FUND0001", rdate=0):
    return {"TI-RECEIPT-ID": rid, "TI-ACCOUNT-NO": acct, "TI-FUND-ID": fund,
            "TI-AMOUNT": amt, "TI-RECEIPT-DATE": rdate}


def view(res):
    return sorted((d["TL-ADVISOR-ID"], d["TL-RECEIPT-ID"], d["TL-ACCOUNT-NO"],
                   D(str(d["TL-CREDIT"])), d["TL-ALLOC"], d["TL-RESULT"]) for d in res)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advtral-"))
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
        check("daily stream 20260406 runs JADVTRAL", True, "JADVTRAL ENDED" in out and "ABEND" not in out)
        check("no trail feed: empty result", [], results(work))
        check("result framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("no TRAL production rows", [], trail_rows(work))

        acct_map = accounts(work)
        split_map = splits(work)
        print("INFO ACCTS", {a: acct_map.get(a) for a in ("AC00004417", "AC00003388", "AC00006120")})
        print("INFO SPLITS", split_map)

        run("job", "JREFCALR", "--bdate", bd())
        day = bd()
        feed(inbox, day, [
            T("TR0000000001", "AC00004417", 1000.01),
            T("TR0000000002", "AC00003388", 250.00),
            T("TR0000000003", "AC00006120", 125.55),
            T("TR0000000004", "AC99999999", 10.00),
            T("TR0000000005", "AC00003388", 0.00),
            T("TR0000000006", "AC00006120", 40.00, rdate=20260406),
        ])
        r = run("stream", "DAILY", "--bdate", day)
        out = r.stdout + r.stderr
        check("daily stream with trail feed runs JADVTRAL", True, "JADVTRAL ENDED" in out and "ABEND" not in out)
        res = results(work)
        print("INFO", day, view(res))
        exp = expected_legs(acct_map, split_map, [
            ("TR0000000001", "AC00004417", "1000.01"),
            ("TR0000000002", "AC00003388", "250.00"),
            ("TR0000000003", "AC00006120", "125.55"),
        ])
        loaded = [v for v in view(res) if v[5] == "LOAD"]
        check("loaded legs follow the split agreement", exp, loaded)
        split = [v for v in loaded if v[1] == "TR0000000001"]
        check("AC00004417 1,000.01 split 60/40 with residual on primary",
              [("ADV10001", D("600.01")), ("ADV10002", D("400.00"))],
              sorted((v[0], v[3]) for v in split))
        bad = sorted((d["TL-RECEIPT-ID"], d["TL-RESULT"]) for d in res if d["TL-RESULT"] != "LOAD")
        check("unknown account and zero amount rejected, prior-day receipt stale",
              [("TR0000000004", "REJ"), ("TR0000000005", "REJ"), ("TR0000000006", "STALE")], bad)
        check("result framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        rows = trail_rows(work)
        check("TRAL production rows equal loaded legs", len(exp), len(rows))
        check("production credit equals loaded credit",
              sum((v[3] for v in exp), D("0")),
              sum((D(str(x["PD-CREDIT"])) for x in rows), D("0")))
        check("production rows period YYYYMM, dated the business date, status L",
              {(int(day[:6]), day, "L")},
              {(int(x["PD-PERIOD"]), str(x["PD-BUS-DATE"]), x["PD-STATUS"]) for x in rows})
        cur = results(work, "WCL.ADV.TRLLCUR")
        check("current copy WCL.ADV.TRLLCUR matches the result", view(res), view(cur))
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("ADV decision report has the trail credit section", True, has(dec, "TRAIL CREDIT LOAD (ADVB1300)"))
        check("decision report lists the AC00004417 trail split", True,
              has(dec, "ADV10001", "TR0000000001", "600.01") and has(dec, "ADV10002", "TR0000000001", "400.00"))
        total = sum((v[3] for v in exp), D("0"))
        shown = f"{total:,.2f}"
        check("decision report summary trail credit loaded", True, has(dec, "TRAIL CREDIT LOADED", shown))
        rb = run("job", "JADVZTRL", "--bdate", day)
        check("backup JADVZTRL of the trail load result", True, "MAXCC=000" in rb.stdout + rb.stderr)

        rr = run("job", "JADVTRAL", "--bdate", day)
        check("rerun JADVTRAL", True, "JADVTRAL ENDED" in rr.stdout + rr.stderr)
        again = results(work)
        check("rerun: previously loaded legs are DUP", {"DUP"},
              {d["TL-RESULT"] for d in again if d["TL-RECEIPT-ID"] in
               ("TR0000000001", "TR0000000002", "TR0000000003")})
        check("rerun: production rows not duplicated", len(exp), len(trail_rows(work)))

        run("job", "JREFCALR", "--bdate", day)
        r = run("stream", "DAILY", "--bdate", bd())
        out = r.stdout + r.stderr
        check("next business day runs JADVTRAL", True, "JADVTRAL ENDED" in out and "ABEND" not in out)
        check("next day without a feed: empty result", [], results(work))
        check("next day: framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("next day: trail production rows remain", len(exp), len(trail_rows(work)))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV TRAIL CREDIT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
