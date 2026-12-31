#!/usr/bin/env python3
"""ADV fee-based platform charge scenario (ADVU3400 / JADVPCGR, sort ADVSPCGR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-024: platform = AUM x 0.05% x days/365, deducted from fee credit
before the grid applies. ADV-EX-5: Q2 fee 2,617.81 collected; platform
1,250,000 x 0.05% x 91/365 = 155.82; net 2,461.99 x 40% = 984.80.

Usage: python3 tests/apps/adv/test_advpcgr.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/fee"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
from test_cshjrnl import check, edit, FAILS  # noqa: E402
import test_feebill as FB  # noqa: E402
from test_feepayr import designation  # noqa: E402
from test_advpayc import ksds, fixture as adv_fixture  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
PCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCPCGR.cpy")
PF = ["PC-ADVISOR-ID", "PC-ACCOUNT-NO", "PC-INVOICE-ID", "PC-LEG-NO",
      "PC-PERIOD", "PC-ROLE", "PC-SPLIT-PCT", "PC-CREDIT", "PC-AUM",
      "PC-DAYS", "PC-PLATFORM", "PC-NET", "PC-RATE", "PC-PAYOUT",
      "PC-RESULT", "PC-BUS-DATE"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve("WCL.ADV.JADVPCGR.PLATFORM(0)")[0])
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
        d = {f: PCB.get(r, f) for f in PF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def rows_for(res, acct):
    return [d for d in (res or []) if d["PC-ACCOUNT-NO"] == acct]


def r2(x):
    return D(x).quantize(D("0.01"), rounding=ROUND_HALF_UP)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advpcgr-"))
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
        adv_fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)
        r = run("stream", "DAILY", "--bdate", "20260402")
        out = r.stdout + r.stderr
        check("daily stream 20260402 runs JADVPCGR", True,
              "JADVPCGR ENDED" in out and "ABEND" not in out)
        check("before collection: empty platform result", [], results(work))
        check("framed header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        rb = run("job", "JADVZPCG", "--bdate", "20260402")
        check("backup JADVZPCG before collection", True, "MAXCC=000" in rb.stdout + rb.stderr)

        def bal(cb, rec):
            if cb.get(rec, "CB-ACCOUNT-NO").strip() == "AC00009002":
                cb.put(rec, "CB-SWEEP-BAL", 500)
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal)
        edit(work, "WCL.FEE.PAYACCT.KSDS", "FEECPAYA", lambda cb, rec: None,
             lambda cb, recs: [designation("AC00009002", "AC00009001")])
        while bd() < "20260406":
            run("job", "JREFCALR", "--bdate", bd())
        r = run("stream", "DAILY", "--bdate", "20260406")
        out = r.stdout + r.stderr
        check("daily stream 20260406 runs JADVPCGR", True,
              "JADVPCGR ENDED" in out and "ABEND" not in out)
        res = results(work) or []
        print("INFO", [(d["PC-ADVISOR-ID"], d["PC-ACCOUNT-NO"], d["PC-ROLE"],
                        str(d["PC-SPLIT-PCT"]), str(d["PC-CREDIT"]),
                        str(d["PC-AUM"]), int(d["PC-DAYS"]),
                        str(d["PC-PLATFORM"]), str(d["PC-NET"]),
                        str(d["PC-RATE"]), str(d["PC-PAYOUT"]),
                        d["PC-RESULT"]) for d in res])
        acct = rows_for(res, "AC00004417")
        plat = sum((D(str(d["PC-PLATFORM"])) for d in acct), D(0))
        credit = sum((D(str(d["PC-CREDIT"])) for d in acct), D(0))
        net = sum((D(str(d["PC-NET"])) for d in acct), D(0))
        check("AC00004417 Q2 fee credit 2,617.81", D("2617.81"), credit)
        check("AC00004417 platform 155.82", D("155.82"), plat)
        check("AC00004417 net fee credit 2,461.99", D("2461.99"), net)
        check("AC00004417 AUM 1,250,000 and 91 days", True,
              bool(acct) and all(D(str(d["PC-AUM"])) == D("1250000.00")
                                 and int(d["PC-DAYS"]) == 91 for d in acct))
        whole = r2(D("2461.99") * D("0.40"))
        check("ADV-EX-5 net 2,461.99 x 40% = 984.80", D("984.80"), whole)
        check("split legs are PLAT", True,
              bool(acct) and all(d["PC-RESULT"] == "PLAT" for d in acct))
        for d in acct:
            exp_pay = r2(D(str(d["PC-NET"])) * D(str(d["PC-RATE"])))
            check(f"{d['PC-ADVISOR-ID']} payout is net x grid",
                  exp_pay, D(str(d["PC-PAYOUT"])))

        run("job", "JADVRDEC", "--bdate", "20260406")
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("decision report has the platform section", True,
              has(dec, "FEE-BASED PLATFORM CHARGE (ADVU3400)"))
        rb = run("job", "JADVZPCG", "--bdate", "20260406")
        check("backup JADVZPCG of the platform result", True,
              "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if FAILS:
        print("ADV PLATFORM SCENARIO:", len(FAILS), "FAIL", FAILS)
        return 1
    print("ADV PLATFORM SCENARIO: ALL PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
