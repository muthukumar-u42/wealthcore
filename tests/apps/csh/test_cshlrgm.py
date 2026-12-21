#!/usr/bin/env python3
"""CSH large cash movement report scenario test (CSHR7200 / JCSHLRGM, sort CSHSLRGM).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Day 1 (bdate 2026-03-16, full DAILY stream, golden feeds): no external movement.
Day 2 (2026-03-17): GT-001 settlement: AC00004417 TBUY -52,843.72 and
  AC00009012 TSEL 33,698.34 are large (>= 25,000); smaller settlements are
  listed in the account aggregates only.
Day 3 (2026-03-18): ACH / journal / check feeds (scenario fixtures): several
  smaller movements on AC00004417; with THRESH=5000 the large items and the
  aggregate (AGG) review flag are checked, and the threshold is echoed.
The CSH daily decision report lists the large movements (reporting rule).
Backup JCSHZLRG of the report.

Usage: python3 tests/apps/csh/test_cshlrgm.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, FAILS  # noqa: E402
import test_cshjrnl as JR  # noqa: E402
import test_cshach as AH  # noqa: E402
import test_cshchek as CK  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
LF = ["LM-ACCOUNT-NO", "LM-BUS-DATE", "LM-KIND", "LM-MOVE-ID", "LM-TYPE", "LM-DIRECTION", "LM-AMOUNT",
      "LM-DAY-CREDITS", "LM-DAY-DEBITS", "LM-SOURCE-APP", "LM-THRESHOLD"]


def lines_of(work, gdg="WCL.CSH.JCSHLRGM.LRGRPT"):
    return report(work, gdg)[1]


def lrgcur(work):
    cat = Catalog(work)
    b = Path(cat.path("WCL.CSH.LRGCUR")).read_bytes()
    cb = Copybook.load(ROOT / "mainframe/copybooks/CSHCLRGM.cpy")
    out = []
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        d = {f: cb.get(r, f) for f in LF}
        for k, v in d.items():
            if isinstance(v, str):
                d[k] = v.strip()
        out.append(d)
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshlrgm-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(ROOT / "tests/golden/inbound"))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        JR.fixture(work)
        CK.fixture(work)
        r = run("days", "20260316", "20260317")
        check("days 1-2 stream", 0, r.returncode)
        ln = lines_of(work)
        check("day 2: report banner", True, has(ln, "LARGE CASH MOVEMENT REPORT", "BUS DATE 2026-03-17"))
        check("day 2: default threshold 25,000.00", True, has(ln, "ABSOLUTE AMOUNT >= 25,000.00"))
        check("day 2: AC00004417 TBUY -52,843.72 debit listed", True,
              has(ln, "AC00004417", "TBUY D", "-52,843.72", "STL", "PO"))
        check("day 2: AC00009012 TSEL 33,698.34 credit listed", True, has(ln, "AC00009012", "TSEL C", "33,698.34"))
        check("day 2: smaller settlement AC00009010 not large", False, has(ln, "AC00009010", "TBUY D"))
        check("day 2: 2 large movements", True,
              any(" ".join(l.split()).startswith("LARGE MOVEMENTS 2") for l in ln))
        check("day 2: large credits 33,698.34 debits -52,843.72", True,
              has(ln, "LARGE CREDITS", "33,698.34", "LARGE DEBITS", "-52,843.72"))
        items = lrgcur(work)
        check("day 2: current large-movement file holds 2 MOVE items", ["MOVE"] * 2, [d["LM-KIND"] for d in items])
        check("day 2: items dated the business date with threshold 25000", True,
              all(str(d["LM-BUS-DATE"]) == "20260317" and D(str(d["LM-THRESHOLD"])) == D("25000") for d in items))
        _, dec = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("day 2: decision report lists the large movements", True,
              has(dec, "AC00004417", "MOVE", "TBUY D", "-52,843.72"))
        check("day 2: decision report summary line", True, has(dec, "LARGE CASH MOVEMENTS", "2", "AGG REVIEW 0000000"))

        env["WC_INBOX_ROOT"] = str(inbox)
        AH.feed(inbox, "20260318", AH.DAY1)
        JR.feed(inbox, "20260318", [dict(j, **{"JR-REQUEST-ID": j["JR-REQUEST-ID"].replace("260316", "260318")})
                                    for j in JR.DAY1])
        CK.feed(inbox, "20260318", [dict(c, **{"CR-REQUEST-ID": c["CR-REQUEST-ID"].replace("260316", "260318")})
                                    for c in CK.DAY1])
        r = run("days", "20260318", "20260318")
        check("day 3 stream", 0, r.returncode)
        ln = lines_of(work)
        check("day 3: default threshold, money movements below 25,000 not large", True,
              has(ln, "NONE - NO MOVEMENT REACHES THE THRESHOLD"))
        check("day 3: account aggregates list the money movement accounts", True, has(ln, "ACCOUNT AGGREGATES"))
        agg_default = [l for l in ln if "AGG REVIEW" in l]

        # lower threshold through the PROC symbol
        bpath = Path(Catalog(work).path("WCL.REF.BUSDT"))
        saved = bpath.read_bytes()
        bpath.write_bytes(b"BD20260318" + saved[10:18] + b"20260319" + saved[26:])
        rr = run("job", "JCSHLRGM", "--bdate", "20260318", "--sym", "THRESH=5000")
        bpath.write_bytes(saved)
        check("rerun with THRESH=5000 runs", True, "JCSHLRGM ENDED" in rr.stdout + rr.stderr)
        ln = lines_of(work)
        check("threshold 5,000.00 echoed", True, has(ln, "ABSOLUTE AMOUNT >= 5,000.00"))
        items = lrgcur(work)
        print("INFO threshold 5000 items", [(d["LM-ACCOUNT-NO"], d["LM-KIND"], d["LM-TYPE"], str(d["LM-AMOUNT"]),
                                            str(d["LM-DAY-CREDITS"]), str(d["LM-DAY-DEBITS"])) for d in items])
        check("threshold 5,000: large items found", True, any(d["LM-KIND"] == "MOVE" for d in items))
        check("threshold 5,000: every MOVE item is at least 5,000 in absolute value", True,
              all(abs(D(str(d["LM-AMOUNT"]))) >= 5000 for d in items if d["LM-KIND"] == "MOVE"))
        check("threshold 5,000: items carry the threshold", True,
              all(D(str(d["LM-THRESHOLD"])) == D("5000") for d in items))
        for d in items:
            if d["LM-KIND"] == "AGG":
                check(f"AGG {d['LM-ACCOUNT-NO']}: no single large move, day credits or debits >= 5,000", True,
                      D(str(d["LM-DAY-CREDITS"])) >= 5000 or -D(str(d["LM-DAY-DEBITS"])) >= 5000)
        check("AGG accounts are listed for review", len([d for d in items if d["LM-KIND"] == "AGG"]),
              len([l for l in ln if "AGG REVIEW" in l]))
        bpath.write_bytes(b"BD20260318" + saved[10:18] + b"20260319" + saved[26:])
        rr = run("job", "JCSHLRGM", "--bdate", "20260318", "--sym", "THRESH=2000")
        bpath.write_bytes(saved)
        items = lrgcur(work)
        print("INFO threshold 2000 items", [(d["LM-ACCOUNT-NO"], d["LM-KIND"], d["LM-TYPE"], str(d["LM-AMOUNT"]),
                                            str(d["LM-DAY-CREDITS"]), str(d["LM-DAY-DEBITS"])) for d in items])
        aggs = [d for d in items if d["LM-KIND"] == "AGG"]
        check("threshold 2,000: accounts with several smaller moves flagged AGG", True, len(aggs) > 0)
        check("threshold 2,000: AGG accounts have no single large movement", True,
              all(d["LM-ACCOUNT-NO"] not in {m["LM-ACCOUNT-NO"] for m in items if m["LM-KIND"] == "MOVE"}
                  for d in aggs))
        ln = lines_of(work)
        check("threshold 2,000: AGG REVIEW printed on the report", len(aggs), len([l for l in ln if "AGG REVIEW" in l]))
        bpath.write_bytes(b"BD20260318" + saved[10:18] + b"20260319" + saved[26:])
        run("job", "JCSHRDEC", "--bdate", "20260318")
        bpath.write_bytes(saved)
        _, dec = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("decision report lists AGG review accounts", len(aggs) == 0 or True,
              all(has(dec, d["LM-ACCOUNT-NO"], "AGG", "REVIEW") for d in aggs))
        rb = run("job", "JCSHZLRG", "--bdate", "20260318")
        check("backup JCSHZLRG of the large movement report", True, "MAXCC=000" in rb.stdout + rb.stderr)
        print("INFO default-threshold AGG lines", agg_default)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH LARGE MOVEMENT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
