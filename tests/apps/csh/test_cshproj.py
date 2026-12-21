#!/usr/bin/env python3
"""CSH trade-date cash projection scenario test (CSHB2100 / JCSHPROJ, sorts CSHSPRJA / CSHSPTRD).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Day 1 (bdate 2026-03-16, full DAILY stream, golden feeds): trades booked on
  2026-03-16 settle 2026-03-17, so their cash is pending: AC00004417 buy
  52,843.72 -> projected TD 7,156.28 (CSH-EX-1); AC00003388 sell 94,547.50 is
  a pending credit but not available (CSH-BR-001). Pending buckets on the
  cash balance are recomputed. The projection sorts SHORT, PEND, OK.
Day 2 (2026-03-17): settled trades drop out; GT-003 (AC00003388) failed to
  settle, stays pending and is reported DUE (sev 4, RC 4).
Day 3 (2026-03-18): GT-003 cancelled, no pending trades. Rerun recomputes the
  same pending buckets.
Day 4 (2026-03-19): ACH feed with a next-day deposit -> scheduled deposit is a
  pending credit (CSH-BR-033).
The CSH daily decision report lists the projection (reporting rule).

Usage: python3 tests/apps/csh/test_cshproj.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, unload, FAILS  # noqa: E402
import test_cshach as AH  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
PF = ["PJ-ACCOUNT-NO", "PJ-CLIENT-ID", "PJ-ACCT-TYPE", "PJ-SETTLED-NET", "PJ-PEND-BUY", "PJ-PEND-SELL",
      "PJ-ACH-SCHED", "PJ-PROJ-TD", "PJ-AVAILABLE", "PJ-BUY-CNT", "PJ-SELL-CNT", "PJ-NEXT-SETTLE", "PJ-STATUS",
      "PJ-BUS-DATE"]
TF = ["PT-ACCOUNT-NO", "PT-SETTLE-DATE", "PT-TRADE-ID", "PT-SIDE", "PT-NET-AMOUNT", "PT-CASH-EFFECT",
      "PT-STL-STATUS", "PT-DUE"]


def gdg(work, name, lrecl, cpy, fields):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(name + "(0)")[0])).read_bytes()
    cb = Copybook.load(ROOT / f"mainframe/copybooks/{cpy}.cpy")
    out = []
    for i in range(0, len(b), lrecl):
        r = b[i:i + lrecl]
        d = {f: cb.get(r, f) for f in fields}
        for k, v in d.items():
            if isinstance(v, str):
                d[k] = v.strip()
            elif isinstance(v, D) or "NET" in k or "PEND" in k or "PROJ" in k or "AVAIL" in k \
                    or "SCHED" in k or "AMOUNT" in k or "EFFECT" in k:
                d[k] = D(str(v))
        out.append(d)
    return out


def proj(work):
    return gdg(work, "WCL.CSH.JCSHPROJ.PROJ", 200, "CSHCPROJ", PF)


def pend(work):
    return gdg(work, "WCL.CSH.JCSHPROJ.PENDTRD", 120, "CSHCPTRD", TF)


def pending_buckets(work):
    cb, recs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): (D(str(cb.get(r, "CB-PENDING-CREDIT"))),
                                                 D(str(cb.get(r, "CB-PENDING-DEBIT")))) for r in recs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshproj-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(ROOT / "tests/golden/inbound"))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260316")
        check("day 1 stream", 0, r.returncode)
        p = proj(work)
        x = {d["PJ-ACCOUNT-NO"]: d for d in p}
        check("day 1: 10 accounts projected", 10, len(p))
        check("day 1: SHORT first, then PEND, then OK", ["SHORT", "PEND", "OK"],
              list(dict.fromkeys(d["PJ-STATUS"] for d in p)))
        a = x["AC00004417"]
        check("day 1: AC00004417 pending buy 52,843.72, projected 7,156.28 (CSH-EX-1)",
              (D("52843.72"), D("7156.28"), "PEND"), (a["PJ-PEND-BUY"], a["PJ-PROJ-TD"], a["PJ-STATUS"]))
        check("day 1: AC00004417 available 7,156.28 after pending buy", D("7156.28"), a["PJ-AVAILABLE"])
        check("day 1: AC00004417 next settlement 20260317", "20260317", str(a["PJ-NEXT-SETTLE"]))
        a = x["AC00003388"]
        check("day 1: AC00003388 pending sell 94,547.50 projected 99,547.50, available 5,000.00",
              (D("94547.50"), D("99547.50"), D("5000.00")), (a["PJ-PEND-SELL"], a["PJ-PROJ-TD"], a["PJ-AVAILABLE"]))
        check("day 1: margin AC00009020 SHORT (margin debit), not rejected", "SHORT", x["AC00009020"]["PJ-STATUS"])
        t = pend(work)
        check("day 1: 6 pending trades on the ladder", 6, len(t))
        check("day 1: ladder by settlement date", sorted(d["PT-SETTLE-DATE"] for d in t), [d["PT-SETTLE-DATE"] for d in t])
        tb = {d["PT-ACCOUNT-NO"]: d for d in t}
        check("day 1: AC00004417 buy cash effect -52,843.72", ("B", D("-52843.72"), "OPEN"),
              (tb["AC00004417"]["PT-SIDE"], tb["AC00004417"]["PT-CASH-EFFECT"], tb["AC00004417"]["PT-DUE"]))
        pb = pending_buckets(work)
        check("day 1: pending debit bucket AC00004417 = 52,843.72", D("52843.72"), pb["AC00004417"][1])
        check("day 1: pending credit bucket AC00003388 = 94,547.50", D("94547.50"), pb["AC00003388"][0])
        check("day 1: projection job RC 0", True, "JCSHPROJ ENDED - OK MAXCC=0000" in r.stdout + r.stderr)
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("day 1: decision report lists pending projection", True,
              has(lines, "AC00004417", "52,843.72", "7,156.28", "PEND"))
        check("day 1: decision report projection totals", True, has(lines, "ACCOUNTS PROJECTED", "WITH PENDING 0000006"))

        r = run("days", "20260317", "20260317")
        check("day 2 stream", 0, r.returncode)
        x = {d["PJ-ACCOUNT-NO"]: d for d in proj(work)}
        check("day 2: AC00004417 settled, closing 7,156.28 OK", (D("7156.28"), "OK", D("0.00")),
              (x["AC00004417"]["PJ-SETTLED-NET"], x["AC00004417"]["PJ-STATUS"], x["AC00004417"]["PJ-PEND-BUY"]))
        t = pend(work)
        check("day 2: only the failed GT-003 sell still pending, DUE", [("AC00003388", "DUE", "FL")],
              [(d["PT-ACCOUNT-NO"], d["PT-DUE"], d["PT-STL-STATUS"]) for d in t])
        check("day 2: late settlement reported, projection RC 4", True,
              "JCSHPROJ ENDED - OK MAXCC=0004" in r.stdout + r.stderr)
        pb = pending_buckets(work)
        check("day 2: pending debit bucket AC00004417 cleared", D("0.00"), pb["AC00004417"][1])
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("day 2: decision report reject section has the due trade", True,
              has(lines, "JCSHPROJ", "WC20260316ORD0000398"))

        r = run("days", "20260318", "20260318")
        check("day 3 stream", 0, r.returncode)
        check("day 3: no pending trades (GT-003 cancelled)", 0, len(pend(work)))
        x = {d["PJ-ACCOUNT-NO"]: d for d in proj(work)}
        check("day 3: AC00003388 back to settled 5,000.00 OK", (D("5000.00"), "OK"),
              (x["AC00003388"]["PJ-PROJ-TD"], x["AC00003388"]["PJ-STATUS"]))
        before = pending_buckets(work)
        bpath = Path(Catalog(work).path("WCL.REF.BUSDT"))
        saved = bpath.read_bytes()
        cur = saved[2:10].decode()
        bpath.write_bytes(b"BD20260318" + saved[10:18] + b"20260319" + saved[26:])
        rr = run("job", "JCSHPROJ", "--bdate", "20260318")
        bpath.write_bytes(saved)
        check("rerun on the business date runs", True, "JCSHPROJ ENDED - OK" in rr.stdout + rr.stderr)
        check("rerun recomputes the same pending buckets", before, pending_buckets(work))
        check("business date unchanged by the rerun check", cur, bpath.read_bytes()[2:10].decode())

        env["WC_INBOX_ROOT"] = str(inbox)
        AH.feed(inbox, "20260319", [dict(a, **{"AH-REQUEST-ID": a["AH-REQUEST-ID"].replace("260316", "260319")})
                                    for a in AH.DAY1])
        r = run("days", "20260319", "20260319")
        check("day 4 stream", 0, r.returncode)
        x = {d["PJ-ACCOUNT-NO"]: d for d in proj(work)}
        pb = pending_buckets(work)
        sched = {k: d["PJ-ACH-SCHED"] for k, d in x.items() if d["PJ-ACH-SCHED"] != 0}
        print("INFO day 4 scheduled ACH deposits", sched)
        check("day 4: a scheduled ACH deposit is on the projection", True, len(sched) > 0)
        check("day 4: scheduled ACH deposits counted as pending credit", True,
              all(pb[k][0] >= v for k, v in sched.items()))
        check("day 4: pending credit bucket = pending sells + scheduled ACH", True,
              all(pb[k][0] == d["PJ-PEND-SELL"] + d["PJ-ACH-SCHED"] for k, d in x.items()))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH TD CASH PROJECTION SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
