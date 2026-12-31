#!/usr/bin/env python3
"""ADV advisor receivable scenario test (ADVB4200 / JADVRECV, sort ADVSRCV).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-041: a negative net payout is zero and the shortfall is an advisor
receivable, recovered over at most 3 months in equal instalments.
The payout fixture leaves ADV10005 with a March 2026 receivable of 200.00.
On 2026-04-06 that receivable is NEW. Moving its origin period back shows
one, two and three months of recovery: 66.67, 133.33, and the remainder 66.66.

Usage: python3 tests/apps/adv/test_advrecv.py   (exit 0 = all pass)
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
from test_advpayc import ksds, fixture  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
RCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCRECV.cpy")
RF = ["RV-ADVISOR-ID", "RV-ORIG-PERIOD", "RV-ASOF-PERIOD", "RV-RECEIVABLE",
      "RV-INSTALMENT", "RV-RECOVERED", "RV-REMAINING", "RV-MONTHS", "RV-RESULT",
      "RV-BUS-DATE"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve("WCL.ADV.JADVRECV.RECEIV(0)")[0])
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
        d = {f: RCB.get(r, f) for f in RF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def set_origin(work, adv, period):
    """Move the receivable to another origin period.

    VSAM load merges by key, so changing PO-PERIOD in place leaves the old key.
    Zero the current receivable and write a copy under the new period.
    """
    cb, recs, save = ksds(work, "WCL.ADV.PAYOUT.KSDS", "ADVCPAYO")
    src = None
    for x in recs:
        if cb.get(x, "PO-ADVISOR-ID").strip() == adv and D(str(cb.get(x, "PO-RECEIVABLE"))) > 0:
            src = bytearray(x)
            cb.put(x, "PO-RECEIVABLE", D(0))
    if src is None:
        raise SystemExit("receivable not found")
    cb.put(src, "PO-PERIOD", period)
    cb.put(src, "PO-RECEIVABLE", D("200.00"))
    recs.append(src)
    save(recs)


def one(res, adv="ADV10005"):
    rows = [d for d in (res or []) if d["RV-ADVISOR-ID"] == adv]
    return rows[0] if rows else None


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advrecv-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        fixture(work)
        r = run("stream", "DAILY", "--bdate", "20260402")
        out = r.stdout + r.stderr
        check("daily stream 20260402 runs JADVRECV", True, "JADVRECV ENDED" in out and "ABEND" not in out)
        check("before payout: empty receivable result", [], results(work))
        check("framed header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        rb = run("job", "JADVZRCV", "--bdate", "20260402")
        check("backup JADVZRCV before payout exists", True, "MAXCC=000" in rb.stdout + rb.stderr)

        run("job", "JREFCALR", "--bdate", "20260402")
        check("rolled to 2026-04-06", "20260406", run("bdate").stdout.strip())
        r = run("job", "JADVPAYC", "--bdate", "20260406")
        check("BD+3 payout run", True, "JADVPAYC ENDED" in r.stdout + r.stderr)
        r = run("job", "JADVRECV", "--bdate", "20260406")
        check("JADVRECV after payout", True, "JADVRECV ENDED" in r.stdout + r.stderr and "ABEND" not in r.stdout + r.stderr)
        res = results(work) or []
        print("INFO new", [(d["RV-ADVISOR-ID"], d["RV-ORIG-PERIOD"], d["RV-ASOF-PERIOD"],
                            str(d["RV-RECEIVABLE"]), str(d["RV-RECOVERED"]), str(d["RV-REMAINING"]),
                            d["RV-MONTHS"], d["RV-RESULT"]) for d in res])
        d = one(res)
        check("ADV10005 March receivable 200.00 is NEW", True,
              d is not None and D(str(d["RV-RECEIVABLE"])) == D("200.00")
              and int(d["RV-ORIG-PERIOD"]) == 202603 and int(d["RV-ASOF-PERIOD"]) == 202603
              and d["RV-RESULT"] == "NEW" and D(str(d["RV-REMAINING"])) == D("200.00")
              and D(str(d["RV-RECOVERED"])) == D("0.00"))
        check("framed", [b"HD", b"TL"], [f[:2] for f in FRAME])

        set_origin(work, "ADV10005", 202602)
        run("job", "JADVRECV", "--bdate", "20260406")
        d = one(results(work))
        print("INFO month1", None if d is None else (d["RV-ORIG-PERIOD"], str(d["RV-RECEIVABLE"]), str(d["RV-INSTALMENT"]), str(d["RV-RECOVERED"]), str(d["RV-REMAINING"]), d["RV-MONTHS"], d["RV-RESULT"]))
        check("one month later: RECV 66.67 recovered, 133.33 remaining", True,
              d is not None and d["RV-RESULT"] == "RECV" and int(d["RV-MONTHS"]) == 1
              and D(str(d["RV-INSTALMENT"])) == D("66.67")
              and D(str(d["RV-RECOVERED"])) == D("66.67")
              and D(str(d["RV-REMAINING"])) == D("133.33"))

        set_origin(work, "ADV10005", 202601)
        run("job", "JADVRECV", "--bdate", "20260406")
        d = one(results(work))
        print("INFO month2", None if d is None else (str(d["RV-RECOVERED"]), str(d["RV-REMAINING"]), d["RV-MONTHS"], d["RV-RESULT"]))
        check("two months later: RECV 133.34 recovered, 66.66 remaining", True,
              d is not None and d["RV-RESULT"] == "RECV" and int(d["RV-MONTHS"]) == 2
              and D(str(d["RV-RECOVERED"])) == D("133.34")
              and D(str(d["RV-REMAINING"])) == D("66.66"))

        set_origin(work, "ADV10005", 202512)
        run("job", "JADVRECV", "--bdate", "20260406")
        d = one(results(work))
        print("INFO month3", None if d is None else (str(d["RV-RECEIVABLE"]), str(d["RV-INSTALMENT"]), str(d["RV-RECOVERED"]), str(d["RV-REMAINING"]), d["RV-MONTHS"], d["RV-RESULT"]))
        check("three months later: DONE, remainder instalment 66.66", True,
              d is not None and d["RV-RESULT"] == "DONE" and int(d["RV-MONTHS"]) == 3
              and D(str(d["RV-INSTALMENT"])) == D("66.66")
              and D(str(d["RV-RECOVERED"])) == D("200.00")
              and D(str(d["RV-REMAINING"])) == D("0.00"))

        run("job", "JADVRDEC", "--bdate", "20260406")
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("decision report has the receivable section", True, has(dec, "ADVISOR RECEIVABLE (ADVB4200)"))
        rb = run("job", "JADVZRCV", "--bdate", "20260406")
        check("backup JADVZRCV of the receivable result", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV RECEIVABLE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
