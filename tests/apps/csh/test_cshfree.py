#!/usr/bin/env python3
"""CSH 15c3-3 free-credit file scenario test (CSHB7300 / JCSHFREE, sort CSHSFREE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Day 1 (bdate 2026-03-16, full DAILY stream, golden feeds): trades booked
  2026-03-16 settle later, so unsettled sale proceeds are in-transit credits
  (CUS-BR-020); customer cash sits in the sweep at the program banks
  (excluded, CUS-BR-022); the house account ERR00001 is class HOUS with a
  zero credit total.
Day 2 (2026-03-17): GT-003 failed to settle, its proceeds stay in-transit.
Day 3 (2026-03-18): no pending trades.
Then the balances are edited (credit cash, short-sale proceeds, negative
  sweep, a balance without a CLI account) and JCSHFREE rerun on 2026-03-18:
  free credits and short credits computed, rejects sev 4.
The file is framed (HD / TL) and sorted header, class, client, account,
  trailer; the trailer count and hash equal the data records.
The CSH daily decision report lists the free-credit file (reporting rule).
Backup JCSHZFRE of the file.

Usage: python3 tests/apps/csh/test_cshfree.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, unload, edit, FAILS  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
FF = ["FC-REC-TYPE", "FC-ACCOUNT-NO", "FC-BUS-DATE", "FC-CLIENT-ID", "FC-ACCT-TYPE", "FC-CLASS", "FC-CASH-BAL",
      "FC-SWEEP-BAL", "FC-MARGIN-DEBIT", "FC-SHORT-BAL", "FC-PENDING-CREDIT", "FC-FREE-CREDIT", "FC-SHORT-CREDIT",
      "FC-INTRANSIT", "FC-CREDIT-TOTAL", "FC-SWEEP-EXCL"]
MONEY = {"FC-CASH-BAL", "FC-SWEEP-BAL", "FC-MARGIN-DEBIT", "FC-SHORT-BAL", "FC-PENDING-CREDIT", "FC-FREE-CREDIT",
         "FC-SHORT-CREDIT", "FC-INTRANSIT", "FC-CREDIT-TOTAL", "FC-SWEEP-EXCL"}
FCB = Copybook.load(ROOT / "mainframe/copybooks/CSHCFREE.cpy")
HCB = Copybook.load(ROOT / "mainframe/copybooks/WCFILHDR.cpy")


def raw_file(work, current=False):
    cat = Catalog(work)
    p = cat.path("WCL.CSH.FREECUR") if current else cat.path(cat.resolve("WCL.CSH.JCSHFREE.FREECRED(0)")[0])
    b = Path(p).read_bytes()
    return [b[i:i + 200] for i in range(0, len(b), 200)]


def recs(work, current=False):
    out = []
    for r in raw_file(work, current):
        if r[:2] != b"FC":
            continue
        d = {f: FCB.get(r, f) for f in FF}
        for k, v in d.items():
            if isinstance(v, str):
                d[k] = v.strip()
            if k in MONEY:
                d[k] = D(str(v))
        out.append(d)
    return out


def by_acct(work):
    return {d["FC-ACCOUNT-NO"]: d for d in recs(work)}


def balances(work):
    cb, rs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): {f: D(str(cb.get(r, f))) for f in
            ("CB-CASH-BAL", "CB-SWEEP-BAL", "CB-SHORT-BAL", "CB-PENDING-CREDIT")} for r in rs}


def trailer(work):
    tl = [r for r in raw_file(work) if r[:2] == b"TL"][0]
    return int(HCB.get(tl, "FH-REC-COUNT")), D(str(HCB.get(tl, "FH-HASH-TOTAL")))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshfree-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(ROOT / "tests/golden/inbound"))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260318")
        check("days 1-3 stream", 0, r.returncode)

        raw = raw_file(work)
        check("file framed by HD and TL", ("HD", "TL"), (raw[0][:2].decode(), raw[-1][:2].decode()))
        check("sort sequence header 1, data 2, trailer 3", [b"1"] + [b"2"] * (len(raw) - 2) + [b"3"],
              [x[199:200] for x in raw])
        rs = recs(work)
        check("class then client then account order", True,
              [(d["FC-CLASS"], d["FC-CLIENT-ID"], d["FC-ACCOUNT-NO"]) for d in rs]
              == sorted((d["FC-CLASS"], d["FC-CLIENT-ID"], d["FC-ACCOUNT-NO"]) for d in rs))
        check("current copy equals the sorted-generation content (same records)",
              sorted(x[:199] for x in raw), sorted(x[:199] for x in raw_file(work, current=True)))
        cnt, hsh = trailer(work)
        check("trailer count = data records", len(rs), cnt)
        check("trailer hash = sum of credit totals", sum(d["FC-CREDIT-TOTAL"] for d in rs), hsh)

        bl = balances(work)
        f = by_acct(work)
        check("one record per cash balance account", sorted(bl), sorted(f))
        check("day 3: dated 20260318", True, all(str(d["FC-BUS-DATE"]) == "20260318" for d in rs))
        check("day 3: no pending trades, in-transit 0", True, all(d["FC-INTRANSIT"] == 0 for d in rs))
        house = f.get("ERR00001")
        check("house account ERR00001 class HOUS", "HOUS", house and house["FC-CLASS"])
        check("house account credit total 0", D("0.00"), house and house["FC-CREDIT-TOTAL"])
        check("customer accounts class CUST", True,
              all(d["FC-CLASS"] == "CUST" for d in rs if d["FC-ACCOUNT-NO"] != "ERR00001"))
        check("sweep excluded = sweep balance", True,
              all(d["FC-SWEEP-EXCL"] == bl[a]["CB-SWEEP-BAL"] for a, d in f.items()))
        check("sweep balances are excluded from the credit total", True,
              all(d["FC-CREDIT-TOTAL"] == d["FC-FREE-CREDIT"] + d["FC-SHORT-CREDIT"] + d["FC-INTRANSIT"]
                  for d in rs))
        _, dec = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("day 3: decision report has the free-credit section", True, has(dec, "15C3-3 FREE-CREDIT FILE (CSHB7300)"))
        check("day 3: decision report summary line", True, has(dec, "15C3-3 CUSTOMER CREDIT TOTAL"))

        # edit the balances: credit cash, short proceeds, negative sweep, balance without CLI account
        def bal(cb, r):
            a = cb.get(r, "CB-ACCOUNT-NO").strip()
            if a == "AC00009001":
                cb.put(r, "CB-CASH-BAL", D("12500.40"))
            if a == "AC00009002":
                cb.put(r, "CB-SHORT-BAL", D("-3200.10"))
            if a == "AC00009010":
                cb.put(r, "CB-SWEEP-BAL", D("-50"))
            if a == "ERR00001":
                cb.put(r, "CB-CASH-BAL", D("999.99"))

        def orphan(cb, rs0):
            g = bytearray(cb.new())
            cb.put(g, "CB-ACCOUNT-NO", "AC00009999")
            for k in ("CB-CASH-BAL", "CB-SWEEP-BAL", "CB-MARGIN-DEBIT", "CB-SHORT-BAL", "CB-PENDING-CREDIT",
                      "CB-PENDING-DEBIT"):
                cb.put(g, k, 0)
            cb.put(g, "CB-CASH-BAL", D("700"))
            cb.put(g, "CB-LAST-MOVE-DATE", 0)
            return [g]
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal, orphan)
        bpath = Path(Catalog(work).path("WCL.REF.BUSDT"))
        saved = bpath.read_bytes()
        bpath.write_bytes(b"BD20260318" + saved[10:18] + b"20260319" + saved[26:])
        rr = run("job", "JCSHFREE", "--bdate", "20260318")
        out = rr.stdout + rr.stderr
        check("rerun JCSHFREE on 20260318 ends", True, "JCSHFREE ENDED" in out)
        check("rerun RC 4 (rejects)", True, "MAXCC=0004" in out)
        f = by_acct(work)
        rs = recs(work)
        check("AC00009001 free credit 12,500.40", D("12500.40"), f["AC00009001"]["FC-FREE-CREDIT"])
        check("AC00009002 short credit 3,200.10 (absolute short bucket)", D("3200.10"),
              f["AC00009002"]["FC-SHORT-CREDIT"])
        check("orphan balance AC00009999 class NOCL", "NOCL", f["AC00009999"]["FC-CLASS"])
        check("orphan balance counted as a customer credit", D("700.00"), f["AC00009999"]["FC-CREDIT-TOTAL"])
        check("house credit cash excluded (credit total 0)", D("0.00"), f["ERR00001"]["FC-CREDIT-TOTAL"])
        cust = [d for d in rs if d["FC-CLASS"] != "HOUS"]
        check("customer credit total = free + short + in-transit",
              sum(d["FC-FREE-CREDIT"] + d["FC-SHORT-CREDIT"] + d["FC-INTRANSIT"] for d in cust),
              sum(d["FC-CREDIT-TOTAL"] for d in cust))
        cnt, hsh = trailer(work)
        check("rerun trailer count", len(rs), cnt)
        check("rerun trailer hash", sum(d["FC-CREDIT-TOTAL"] for d in rs), hsh)
        raw = raw_file(work)
        check("NOCL sorted after HOUS and CUST classes", True,
              [x[40:44] for x in raw if x[:2] == b"FC"] == sorted([x[40:44] for x in raw if x[:2] == b"FC"],
                                                                 key=lambda c: (c != b"CUST", c)))
        spool = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*") if p.is_file()
                        and "JCSHFREE" in str(p))
        check("reject: negative sweep balance", True, "NEGATIVE SWEEP BALANCE" in spool)
        check("reject: balance without a CLI account", True, "WITHOUT A CLI ACCOUNT" in spool)
        run("job", "JCSHRDEC", "--bdate", "20260318")
        bpath.write_bytes(saved)
        _, dec = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("decision report lists AC00009001 free credit", True, has(dec, "AC00009001", "12,500.40"))
        check("decision report lists AC00009002 short credit", True, has(dec, "AC00009002", "3,200.10"))
        check("decision report lists the orphan balance", True, has(dec, "AC00009999", "NOCL"))
        check("decision report does not list the house account", False, has(dec, "ERR00001", "HOUS"))
        tot = sum(d["FC-CREDIT-TOTAL"] for d in rs if d["FC-CLASS"] != "HOUS")
        check("decision report customer credit total", True,
              has(dec, "15C3-3 CUSTOMER CREDIT TOTAL", f"{tot:,.2f}"))
        check("decision report rejects list the free-credit rejects", True,
              has(dec, "CSHB7300", "AC00009010") and has(dec, "CSHB7300", "AC00009999"))
        rb = run("job", "JCSHZFRE", "--bdate", "20260318")
        check("backup JCSHZFRE of the free-credit file", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH FREE CREDIT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
