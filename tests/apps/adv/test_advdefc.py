#!/usr/bin/env python3
"""ADV deferral and vesting scenario test (ADVB5100 / JADVDEFC, sort ADVSDFC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-050: 10% of monthly payout above 20,000 is deferred, vesting 3 years
cliff from the end of the plan year. ADV10001 March gross 24,500.00 defers 450.00.
Before BD+3 no payout is stored, so the result is empty. On 2026-04-06 the
March payout is stored and the deferred balance is unvested, vest date 2029-12-31.

Usage: python3 tests/apps/adv/test_advdefc.py   (exit 0 = all pass)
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
from test_advpayc import fixture  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
DCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCDEFR.cpy")
DF = ["DF-ADVISOR-ID", "DF-PLAN-YEAR", "DF-DEFERRED", "DF-VEST-DATE",
      "DF-TERM-DATE", "DF-RESULT", "DF-BUS-DATE"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve("WCL.ADV.JADVDEFC.DEFERRAL(0)")[0])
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
        d = {f: DCB.get(r, f) for f in DF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advdefc-"))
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
        check("daily stream 20260402 runs JADVDEFC", True, "JADVDEFC ENDED" in out and "ABEND" not in out)
        check("before payout: empty deferral result", [], results(work))
        check("framed header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        rb = run("job", "JADVZDFC", "--bdate", "20260402")
        check("backup JADVZDFC before payout exists", True, "MAXCC=000" in rb.stdout + rb.stderr)

        run("job", "JREFCALR", "--bdate", "20260402")
        check("rolled to 2026-04-06", "20260406", run("bdate").stdout.strip())
        r = run("job", "JADVPAYC", "--bdate", "20260406")
        check("BD+3 payout run", True, "JADVPAYC ENDED" in r.stdout + r.stderr)
        r = run("job", "JADVDEFC", "--bdate", "20260406")
        check("JADVDEFC after payout", True, "JADVDEFC ENDED" in r.stdout + r.stderr and "ABEND" not in r.stdout + r.stderr)
        res = results(work) or []
        print("INFO deferral", [(d["DF-ADVISOR-ID"], d["DF-PLAN-YEAR"], str(d["DF-DEFERRED"]),
                                 d["DF-VEST-DATE"], d["DF-TERM-DATE"], d["DF-RESULT"]) for d in res])
        got = {d["DF-ADVISOR-ID"]: d for d in res}
        check("ADV10001 deferred 450.00 for plan year 2026", True,
              "ADV10001" in got and D(str(got["ADV10001"]["DF-DEFERRED"])) == D("450.00")
              and int(got["ADV10001"]["DF-PLAN-YEAR"]) == 2026)
        check("vest date 2029-12-31 and unvested", True,
              "ADV10001" in got and int(got["ADV10001"]["DF-VEST-DATE"]) == 20291231
              and got["ADV10001"]["DF-RESULT"] == "UNVS")
        check("only advisors with deferred compensation", ["ADV10001"], sorted(got))
        check("framed", [b"HD", b"TL"], [f[:2] for f in FRAME])
        rr = run("job", "JADVDEFC", "--bdate", "20260406")
        check("rerun JADVDEFC", True, "JADVDEFC ENDED" in rr.stdout + rr.stderr)
        again = results(work) or []
        check("rerun same balance", [(d["DF-ADVISOR-ID"], str(d["DF-DEFERRED"]), d["DF-RESULT"]) for d in res],
              [(d["DF-ADVISOR-ID"], str(d["DF-DEFERRED"]), d["DF-RESULT"]) for d in again])
        run("job", "JADVRDEC", "--bdate", "20260406")
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("decision report has the deferral section", True, has(dec, "DEFERRAL AND VESTING (ADVB5100)"))
        check("decision report lists ADV10001 deferred", True, has(dec, "ADV10001", "450.00", "UNVS"))
        rb = run("job", "JADVZDFC", "--bdate", "20260406")
        check("backup JADVZDFC of the deferral result", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV DEFERRAL SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
