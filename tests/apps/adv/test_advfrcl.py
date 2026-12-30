#!/usr/bin/env python3
"""ADV fee-refund clawback scenario test (ADVB4300 / JADVFRCL, sort ADVSFRCL).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-042: an advisory fee refund on termination claws back the advisor's
production on the refunded amount, split like the original fee credit.
Init 2026-04-02, Q2 billing fixture, accounts closed in Q2. On 2026-06-30
FEEB3300 credits the AC00009011 termination refund 2.75. JADVFRCL writes one
CLAW leg per original fee-based production leg of that account's Q2 bill.

Usage: python3 tests/apps/adv/test_advfrcl.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
sys.path.insert(0, str(ROOT / "tests/apps/fee"))
from test_cshjrnl import check, edit, unload, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402
import test_feebill as FB  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
CCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCFCLW.cpy")
CF = ["FC-ADVISOR-ID", "FC-ACCOUNT-NO", "FC-REFUND-INV", "FC-ORIG-INV", "FC-PERIOD",
      "FC-ORIG-PERIOD", "FC-LEG-NO", "FC-ROLE", "FC-SPLIT-PCT", "FC-REFUND",
      "FC-CREDIT", "FC-ORIG-RATE", "FC-BUS-DATE", "FC-RESULT"]
FRAME: list[bytes] = []
CLOSE = {"AC00004417": 20260515, "AC00009011": 20260629, "AC00009012": 20260630,
         "AC00009001": 20260520, "AC00009002": 20260501}


def results(work, dsn="WCL.ADV.JADVFRCL.FRCLAW(0)"):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve(dsn)[0])
    except Exception:
        FRAME.clear()
        return None
    b = Path(path).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 180):
        r = b[i:i + 180]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: CCB.get(r, f) for f in CF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def prod(work):
    cb, recs, _ = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
    out = []
    for x in recs:
        out.append({
            "adv": cb.get(x, "PD-ADVISOR-ID").strip(),
            "period": int(cb.get(x, "PD-PERIOD")),
            "trade": cb.get(x, "PD-TRADE-ID").strip(),
            "leg": int(cb.get(x, "PD-LEG-NO")),
            "src": cb.get(x, "PD-SOURCE").strip(),
            "role": cb.get(x, "PD-ROLE").strip(),
            "pct": D(str(cb.get(x, "PD-SPLIT-PCT"))),
            "credit": D(str(cb.get(x, "PD-CREDIT"))),
            "orig": cb.get(x, "PD-ORIG-TRADE-ID").strip(),
            "origp": int(cb.get(x, "PD-ORIG-PERIOD")),
            "orate": D(str(cb.get(x, "PD-ORIG-RATE"))),
            "status": cb.get(x, "PD-STATUS").strip(),
            "bdate": int(cb.get(x, "PD-BUS-DATE")),
        })
    return out


def invoices(work):
    cb, rs = unload(work, "WCL.FEE.INVOICE.KSDS", "FEECINVC")
    out = {}
    for r in rs:
        out[(cb.get(r, "FI-ACCOUNT-NO").strip(), cb.get(r, "FI-PERIOD").strip(),
             cb.get(r, "FI-BILL-TYPE").strip())] = (
            cb.get(r, "FI-INVOICE-ID").strip(), cb.get(r, "FI-STATUS").strip(),
            D(str(cb.get(r, "FI-AMOUNT"))))
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advfrcl-"))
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

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)
        r = run("stream", "DAILY", "--bdate", "20260402")
        out = r.stdout + r.stderr
        check("daily stream 20260402 runs JADVFRCL", True,
              "JADVFRCL ENDED" in out and "ABEND" not in out)
        check("no fee refund clawback on the billing day", [], results(work))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])

        def cl(cb, rec):
            a = cb.get(rec, "AC-ACCOUNT-NO").strip()
            if a in CLOSE:
                cb.put(rec, "AC-STATUS", "CLOSED")
                cb.put(rec, "AC-STATUS-DATE", CLOSE[a])
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", cl)
        check("daily streams 20260403 .. 20260629", 0, run("days", "20260403", "20260629").returncode)
        check("business date 20260630", "20260630", bd())
        r = run("stream", "DAILY", "--bdate", "20260630")
        out = r.stdout + r.stderr
        check("daily stream 20260630 runs JADVFRCL", True,
              "JADVFRCL ENDED" in out and "ABEND" not in out)
        res = results(work) or []
        print("INFO 0630", [(d["FC-ADVISOR-ID"], d["FC-ACCOUNT-NO"], d["FC-REFUND-INV"],
                             d["FC-ORIG-INV"], d["FC-LEG-NO"], d["FC-ROLE"],
                             str(d["FC-SPLIT-PCT"]), str(d["FC-REFUND"]), str(d["FC-CREDIT"]),
                             str(d["FC-ORIG-RATE"]), d["FC-ORIG-PERIOD"], d["FC-RESULT"]) for d in res])
        inv = invoices(work)
        refunds = {k: v for k, v in inv.items() if k[2] == "T"}
        print("INFO refund invoices", {k: (v[0], v[1], str(v[2])) for k, v in refunds.items()})
        fee = [p for p in prod(work) if p["src"] == "FEE"]
        claw = [p for p in prod(work) if p["src"] == "CLAW" and p["bdate"] == 20260630]
        print("INFO fee legs", [(p["adv"], p["period"], p["trade"], p["leg"], p["role"], str(p["pct"]), str(p["credit"]), p["status"]) for p in fee])
        print("INFO claw legs", claw)

        loaded = [d for d in res if d["FC-RESULT"] == "LOAD"]
        check("06-30 clawback legs loaded", True, len(loaded) >= 1)
        check("06-30 clawback is for AC00009011", {"AC00009011"}, {d["FC-ACCOUNT-NO"] for d in loaded})
        check("clawback credit sums to -2.75", D("-2.75"),
              sum((D(str(d["FC-CREDIT"])) for d in loaded), D(0)))
        check("production CLAW rows match loaded legs", len(loaded), len(claw))
        check("CLAW rows are negative", True,
              all(p["credit"] < 0 and p["status"] in ("L", "A", "P") for p in claw))
        check("CLAW key uses the refunded account, not the non-unique refund invoice id", True,
              all(p["trade"] == "AC00009011" for p in claw))
        check("CLAW rows point at the original fee invoice", True,
              all(p["orig"] and p["orig"] == next(d["FC-ORIG-INV"] for d in loaded if d["FC-ADVISOR-ID"] == p["adv"] and int(d["FC-LEG-NO"]) == p["leg"]) for p in claw) if claw and loaded else False)
        check("result framed", [b"HD", b"TL"], [f[:2] for f in FRAME])
        allclaw = [p for p in prod(work) if p["src"] == "CLAW"]
        print("INFO all claw", [(p["adv"], p["period"], p["trade"], p["leg"], str(p["credit"]), p["orig"], p["bdate"]) for p in allclaw])
        by_acct = {}
        for p in allclaw:
            by_acct.setdefault(p["trade"], D(0))
            by_acct[p["trade"]] += p["credit"]
        check("AC00009002 refund 789.04 clawed back", D("-789.04"), by_acct.get("AC00009002"))
        check("AC00004417 refund 1323.29 clawed back despite reused refund invoice id", D("-1323.29"), by_acct.get("AC00004417"))
        check("AC00009011 refund 2.75 clawed back", D("-2.75"), by_acct.get("AC00009011"))

        before = sorted((p["adv"], p["trade"], p["leg"], str(p["credit"])) for p in claw)
        rr = run("job", "JADVFRCL", "--bdate", "20260630")
        check("rerun JADVFRCL", True, "JADVFRCL ENDED" in rr.stdout + rr.stderr)
        again = results(work) or []
        print("INFO rerun", [(d["FC-ADVISOR-ID"], d["FC-RESULT"], str(d["FC-CREDIT"])) for d in again])
        check("rerun: legs already loaded", {"DUP"}, {d["FC-RESULT"] for d in again} if again else set())
        after = sorted((p["adv"], p["trade"], p["leg"], str(p["credit"])) for p in prod(work)
                       if p["src"] == "CLAW" and p["bdate"] == 20260630)
        check("rerun: clawback rows unchanged", before, after)

        run("job", "JADVRDEC", "--bdate", "20260630")
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("ADV decision report has the fee-refund clawback section", True,
              has(dec, "FEE-REFUND CLAWBACK (ADVB4300)"))
        rb = run("job", "JADVZFRC", "--bdate", "20260630")
        check("backup JADVZFRC of the clawback result", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV FEE REFUND CLAWBACK SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
