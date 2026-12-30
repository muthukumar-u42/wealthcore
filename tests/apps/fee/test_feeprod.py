#!/usr/bin/env python3
"""FEE fee-based production credit to ADV scenario test (FEEB7100 / JFEEPROD, sort FEESPROD).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-011: fee-based credit = collected advisory fee, on collection, allocated by the account's
split agreement (non-primary legs rounded half-up, primary leg takes the residual, TRD-BR-041).
Init 2026-04-02, billing scenario fixture and Q2 billaum feed; the daily stream bills Q2. Nothing is
collected on the issue date, so the production extract is empty (framed).
Before the collection day (2026-04-06) AC00009002 is short (sweep 500) and has a designated paying
account AC00009001, so FEEB3200 collects it (PPAY).
  AC00003388 1,151.84 R1000102 -> ADV10001 100%
  AC00004417 2,617.81 R1000101 -> ADV10001 60% 1,570.69 / ADV10002 40% 1,047.12
  AC00006120 1,465.97 R1000201 -> ADV10002 100%
  AC00009002 1,196.71 R1000102 -> ADV10001 100% (source PAYR)
  AC00009011   250.00 R1000101 -> ADV10001 60% 150.00 / ADV10002 40% 100.00
  AC00009012    62.33 R1000201 -> ADV10002 100%
Total credit 6,744.66 in 8 legs. Next business day nothing new is collected: empty extract.
A rerun of JFEEPROD gives the same extract. The FEE daily decision report lists the production
legs (reporting rule). Backup JFEEZPRD.

Usage: python3 tests/apps/fee/test_feeprod.py   (exit 0 = all pass)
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
from test_feepayr import designation  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
PCB = Copybook.load(ROOT / "mainframe/copybooks/FEECPROD.cpy")
PF = ["FP-ADVISOR-ID", "FP-ACCOUNT-NO", "FP-REP-CODE", "FP-INVOICE-ID", "FP-PERIOD", "FP-BILL-TYPE", "FP-SOURCE",
      "FP-LEG-NO", "FP-ROLE", "FP-SPLIT-PCT", "FP-COLLECTED", "FP-CREDIT", "FP-BUS-DATE", "FP-RESULT", "FP-SORT-SEQ"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEPROD.FEEPROD(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 200):
        r = b[i:i + 200]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: PCB.get(r, f) for f in PF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def legs(res):
    return sorted((d["FP-ADVISOR-ID"], d["FP-ACCOUNT-NO"], d["FP-SOURCE"], D(str(d["FP-CREDIT"]))) for d in res)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feeprod-"))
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
        check("daily stream 20260402 runs JFEEPROD", True, "JFEEPROD ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        check("issue date: no fee collected, no production", [], results(work))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])

        def bal(cb, r):
            if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00009002":
                cb.put(r, "CB-SWEEP-BAL", 500)
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal)
        edit(work, "WCL.FEE.PAYACCT.KSDS", "FEECPAYA", lambda cb, r: None,
             lambda cb, recs: [designation("AC00009002", "AC00009001")])
        while bd() < "20260406":
            run("job", "JREFCALR", "--bdate", bd())
        r = run("stream", "DAILY", "--bdate", "20260406")
        check("daily stream 20260406 runs JFEEPROD", True, "JFEEPROD ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        print("INFO 0406", legs(res))
        exp = sorted([
            ("ADV10001", "AC00003388", "COLL", D("1151.84")),
            ("ADV10001", "AC00004417", "COLL", D("1570.69")),
            ("ADV10002", "AC00004417", "COLL", D("1047.12")),
            ("ADV10002", "AC00006120", "COLL", D("1465.97")),
            ("ADV10001", "AC00009002", "PAYR", D("1196.71")),
            ("ADV10001", "AC00009011", "COLL", D("150.00")),
            ("ADV10002", "AC00009011", "COLL", D("100.00")),
            ("ADV10002", "AC00009012", "COLL", D("62.33")),
        ])
        check("8 production legs for the 6 collected invoices", 8, len(res))
        check("legs split by the account split agreement", exp, legs(res))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("total fee-based credit 6,744.66", D("6744.66"), sum((D(str(d["FP-CREDIT"])) for d in res), D("0")))
        check("split legs of an invoice sum to the collected fee", True,
              all(sum((D(str(d["FP-CREDIT"])) for d in res if d["FP-ACCOUNT-NO"] == a), D("0"))
                  == D(str(next(d["FP-COLLECTED"] for d in res if d["FP-ACCOUNT-NO"] == a)))
                  for a in {d["FP-ACCOUNT-NO"] for d in res}))
        check("every leg dated the business date, CRED", {("20260406", "CRED")},
              {(str(d["FP-BUS-DATE"]), d["FP-RESULT"]) for d in res})
        check("sorted by advisor then account", sorted(res, key=lambda d: (d["FP-ADVISOR-ID"], d["FP-ACCOUNT-NO"])),
              res)
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the fee-based production section", True,
              has(dec, "FEE-BASED PRODUCTION TO ADV (FEEB7100)"))
        check("decision report lists AC00004417 split legs", True,
              has(dec, "ADV10002 AC00004417", "1,047.12") and has(dec, "ADV10001 AC00004417", "1,570.69"))
        check("decision report lists AC00009002 paid by paying account", True, has(dec, "AC00009002", "PAYR"))
        check("decision report summary legs 8 credit 6,744.66", True,
              has(dec, "PRODUCTION LEGS 0000008", "BY SPLIT AGREEMENT 0000008"))
        check("decision report summary fee-based production credit 6,744.66", True,
              has(dec, "FEE-BASED PRODUCTION CREDIT", "6,744.66"))
        rb = run("job", "JFEEZPRD", "--bdate", "20260406")
        check("backup JFEEZPRD of the production extract", True, "MAXCC=000" in rb.stdout + rb.stderr)

        before = legs(res)
        rr = run("job", "JFEEPROD", "--bdate", "20260406")
        check("rerun JFEEPROD", True, "JFEEPROD ENDED" in rr.stdout + rr.stderr)
        check("rerun: same production legs", before, legs(results(work)))

        run("job", "JREFCALR", "--bdate", "20260406")
        r = run("stream", "DAILY", "--bdate", bd())
        check("next business day runs JFEEPROD", True, "JFEEPROD ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        check("next business day: nothing newly collected, empty extract", [], results(work))
        check("next day: framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE PRODUCTION TO ADV SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
