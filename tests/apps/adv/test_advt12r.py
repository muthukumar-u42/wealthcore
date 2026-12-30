#!/usr/bin/env python3
"""ADV T12 roll scenario test (ADVB1500 / JADVT12R, sort ADVST12R).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-013: T12 = production credit of the 12 completed months before the payout month.
On the first business day of month M the window ends at M-1.
Seed advisors are as-of 202602. On 2026-04-01 the month leaving the window is on or before
the conversion period, so T12 is kept and the as-of advances to 202603.
A rerun is DONE. A day that is not the first business day writes an empty framed result.
On 2027-04-01, with as-of 202702, the month leaving the window is 202703-12 = 202603,
which is after conversion, so T12 = old + production of 202703 - production of 202603.

Usage: python3 tests/apps/adv/test_advt12r.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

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
TCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCT12R.cpy")
TF = ["T2-ADVISOR-ID", "T2-PAY-PERIOD", "T2-ASOF-BEFORE", "T2-ASOF-AFTER", "T2-OLD-T12",
      "T2-ADDED", "T2-DROPPED", "T2-NEW-T12", "T2-RESULT", "T2-BUS-DATE"]
FRAME: list[bytes] = []


def results(work, dsn="WCL.ADV.JADVT12R.T12ROLL(0)"):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve(dsn)[0])
    except Exception:
        FRAME.clear()
        return None
    b = Path(path).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: TCB.get(r, f) for f in TF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def masters(work):
    cb, recs, _ = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
    out = {}
    for x in recs:
        out[cb.get(x, "AM-ADVISOR-ID").strip()] = (D(str(cb.get(x, "AM-T12-PROD"))),
                                                   int(cb.get(x, "AM-T12-ASOF-PERIOD")))
    return out


def set_master(work, adv, t12=None, asof=None):
    cb, recs, save = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
    for x in recs:
        if cb.get(x, "AM-ADVISOR-ID").strip() == adv:
            if t12 is not None:
                cb.put(x, "AM-T12-PROD", D(t12))
            if asof is not None:
                cb.put(x, "AM-T12-ASOF-PERIOD", asof)
    save(recs)


def add_prod(work, adv, period, trade, credit):
    cb, recs, save = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
    recs.append(cb.new({"PD-ADVISOR-ID": adv, "PD-PERIOD": period, "PD-TRADE-ID": trade,
                        "PD-LEG-NO": 1, "PD-BUS-DATE": period * 100 + 15, "PD-SOURCE": "COMM",
                        "PD-ROLE": "P", "PD-SPLIT-PCT": D(100), "PD-CREDIT": D(credit),
                        "PD-TRADE-COMMISSION": D(credit), "PD-DISCOUNT-AMT": D(0),
                        "PD-STATUS": "L"}))
    save(recs)


def view(res):
    return sorted((d["T2-ADVISOR-ID"], int(d["T2-ASOF-BEFORE"]), int(d["T2-ASOF-AFTER"]),
                   D(str(d["T2-OLD-T12"])), D(str(d["T2-ADDED"])), D(str(d["T2-DROPPED"])),
                   D(str(d["T2-NEW-T12"])), d["T2-RESULT"]) for d in res)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advt12r-"))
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

        check("init 2026-04-01", 0, run("init", "--bdate", "20260401").returncode)
        before = masters(work)
        print("INFO MASTER", before)
        r = run("stream", "DAILY", "--bdate", "20260401")
        out = r.stdout + r.stderr
        check("first business day stream runs JADVT12R", True, "JADVT12R ENDED" in out and "ABEND" not in out)
        res = results(work)
        print("INFO 0401", None if res is None else view(res))
        check("one T12 result per advisor", len(before), 0 if res is None else len(res))
        check("conversion history: every advisor KEEP", {"KEEP"}, {d["T2-RESULT"] for d in res})
        check("as-of advanced from 202602 to 202603", {(202602, 202603)},
              {(int(d["T2-ASOF-BEFORE"]), int(d["T2-ASOF-AFTER"])) for d in res})
        after = masters(work)
        check("KEEP leaves T12 unchanged", {a: before[a][0] for a in before}, {a: after[a][0] for a in after})
        check("master as-of advanced to 202603", {202603}, {after[a][1] for a in after})
        check("result framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("ADV decision report has the T12 roll section", True, has(dec, "T12 ROLL (ADVB1500)"))
        check("decision report lists ADV10001 kept", True, has(dec, "ADV10001", "KEEP"))
        rb = run("job", "JADVZT12", "--bdate", "20260401")
        check("backup JADVZT12 of the T12 roll result", True, "MAXCC=000" in rb.stdout + rb.stderr)

        rr = run("job", "JADVT12R", "--bdate", "20260401")
        check("rerun JADVT12R", True, "JADVT12R ENDED" in rr.stdout + rr.stderr)
        again = results(work)
        check("rerun: already rolled, DONE", {"DONE"}, {d["T2-RESULT"] for d in again})
        check("rerun: T12 unchanged", {a: before[a][0] for a in before},
              {a: masters(work)[a][0] for a in before})

        run("job", "JREFCALR", "--bdate", bd())
        day = bd()
        r = run("stream", "DAILY", "--bdate", day)
        out = r.stdout + r.stderr
        check("next day runs JADVT12R (rolls only on the first business day)", True,
              "JADVT12R ENDED" in out and "ABEND" not in out)
        rb2 = run("job", "JADVZT12", "--bdate", day)
        check("backup JADVZT12 on a day that is not the first business day", True,
              "MAXCC=000" in rb2.stdout + rb2.stderr)
        rr = run("job", "JADVT12R", "--bdate", day)
        check("manual JADVT12R on a later day", True, "JADVT12R ENDED" in rr.stdout + rr.stderr)
        check("not first business day: empty result", [], results(work))
        check("not first business day: framed", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("not first business day: master unchanged", after, masters(work))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    tmp = Path(tempfile.mkdtemp(prefix="wc-advt12r2-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        check("init 2027-04-01", 0, run("init", "--bdate", "20270401").returncode)
        set_master(work, "ADV10001", t12="1000.00", asof=202702)
        set_master(work, "ADV10002", t12="500.00", asof=202702)
        add_prod(work, "ADV10001", 202703, "T12ADD01", "200.00")
        add_prod(work, "ADV10001", 202603, "T12DROP1", "50.00")
        add_prod(work, "ADV10002", 202703, "T12ADD02", "80.00")
        r = run("job", "JADVT12R", "--bdate", "20270401")
        check("JADVT12R on 2027-04-01", True, "JADVT12R ENDED" in r.stdout + r.stderr)
        res = results(work) or []
        print("INFO 20270401", view(res))
        got = {d["T2-ADVISOR-ID"]: d for d in res}
        check("ADV10001 rolled: 1000 + 200 - 50 = 1150", True,
              "ADV10001" in got and got["ADV10001"]["T2-RESULT"] == "ROLL"
              and D(str(got["ADV10001"]["T2-ADDED"])) == D("200.00")
              and D(str(got["ADV10001"]["T2-DROPPED"])) == D("50.00")
              and D(str(got["ADV10001"]["T2-NEW-T12"])) == D("1150.00"))
        check("ADV10002 rolled: 500 + 80 - 0 = 580", True,
              "ADV10002" in got and got["ADV10002"]["T2-RESULT"] == "ROLL"
              and D(str(got["ADV10002"]["T2-NEW-T12"])) == D("580.00"))
        m = masters(work)
        check("master T12 updated", (D("1150.00"), 202703), m.get("ADV10001"))
        check("master T12 updated for ADV10002", (D("580.00"), 202703), m.get("ADV10002"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print(f"ADV T12 ROLL SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
