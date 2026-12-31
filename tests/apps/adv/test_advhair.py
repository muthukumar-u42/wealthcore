#!/usr/bin/env python3
"""ADV discount and small-ticket haircut scenario (ADVU3300 / JADVHAIR).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-016: discount > 30% of the schedule commission reduces the payout
rate by 5 percentage points.
ADV-BR-017: commission < $50 pays the 20% flat rate rather than the grid.
A small-ticket leg is not also haircut.

Usage: python3 tests/apps/adv/test_advhair.py   (exit 0 = all pass)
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
HCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCHAIR.cpy")
HF = ["HC-ADVISOR-ID", "HC-PERIOD", "HC-TRADE-ID", "HC-LEG-NO", "HC-SOURCE",
      "HC-COMMISSION", "HC-DISCOUNT", "HC-DISC-PCT", "HC-GRID-RATE",
      "HC-RATE", "HC-RESULT", "HC-BUS-DATE"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve("WCL.ADV.JADVHAIR.HAIRCUT(0)")[0])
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
        d = {f: HCB.get(r, f) for f in HF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def set_leg(work, adv, trade, commission=None, discount=None):
    cb, recs, save = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
    found = False
    for x in recs:
        if (cb.get(x, "PD-ADVISOR-ID").strip() == adv
                and cb.get(x, "PD-TRADE-ID").strip() == trade):
            if commission is not None:
                cb.put(x, "PD-TRADE-COMMISSION", D(commission))
            if discount is not None:
                cb.put(x, "PD-DISCOUNT-AMT", D(discount))
            found = True
    if not found:
        raise SystemExit(f"leg {adv} {trade} not found")
    save(recs)


def one(res, adv, trade):
    rows = [d for d in (res or [])
            if d["HC-ADVISOR-ID"] == adv and d["HC-TRADE-ID"] == trade]
    return rows[0] if rows else None


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advhair-"))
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
        r = run("stream", "DAILY", "--bdate", "20260402")
        out = r.stdout + r.stderr
        check("daily stream 20260402 runs JADVHAIR", True,
              "JADVHAIR ENDED" in out and "ABEND" not in out)
        check("before fixture: empty haircut result", [], results(work))
        check("framed header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        rb = run("job", "JADVZHAR", "--bdate", "20260402")
        check("backup JADVZHAR before production", True, "MAXCC=000" in rb.stdout + rb.stderr)

        fixture(work)
        r = run("job", "JADVHAIR", "--bdate", "20260402")
        check("JADVHAIR after fixture", True,
              "JADVHAIR ENDED" in r.stdout + r.stderr and "ABEND" not in r.stdout + r.stderr)
        res = results(work) or []
        print("INFO", [(d["HC-ADVISOR-ID"], d["HC-TRADE-ID"], int(d["HC-PERIOD"]),
                        str(d["HC-COMMISSION"]), str(d["HC-GRID-RATE"]),
                        str(d["HC-RATE"]), d["HC-RESULT"]) for d in res])
        check("April leg is not in the March result", True,
              all(int(d["HC-PERIOD"]) == 202603 for d in res) and len(res) > 0)
        d = one(res, "ADV10001", "T0000001")
        check("ADV10001 T0000001 grid 40%", True,
              d is not None and d["HC-RESULT"] == "GRID"
              and D(str(d["HC-RATE"])) == D("0.40"))
        d = one(res, "ADV10002", "T0000003")
        check("ADV10002 T0000003 grid 35%", True,
              d is not None and d["HC-RESULT"] == "GRID"
              and D(str(d["HC-RATE"])) == D("0.35"))

        set_leg(work, "ADV10001", "T0000001", commission="40.00", discount="0")
        set_leg(work, "ADV10001", "T0000002", commission="100.00", discount="50.00")
        set_leg(work, "ADV10002", "T0000003", commission="100.00", discount="40.00")
        set_leg(work, "ADV10004", "T0000007", commission="40.00", discount="30.00")
        r = run("job", "JADVHAIR", "--bdate", "20260402")
        res = results(work) or []
        print("INFO adj", [(d["HC-ADVISOR-ID"], d["HC-TRADE-ID"],
                            str(d["HC-COMMISSION"]), str(d["HC-DISCOUNT"]),
                            str(d["HC-DISC-PCT"]), str(d["HC-RATE"]),
                            d["HC-RESULT"]) for d in res])
        d = one(res, "ADV10001", "T0000001")
        check("small ticket 40.00 pays flat 20%", True,
              d is not None and d["HC-RESULT"] == "SMLL"
              and D(str(d["HC-RATE"])) == D("0.20"))
        d = one(res, "ADV10001", "T0000002")
        check("discount 50 of schedule 150 is haircut 40% to 35%", True,
              d is not None and d["HC-RESULT"] == "HAIR"
              and D(str(d["HC-RATE"])) == D("0.35"))
        d = one(res, "ADV10002", "T0000003")
        check("discount 40 of schedule 140 stays grid 35%", True,
              d is not None and d["HC-RESULT"] == "GRID"
              and D(str(d["HC-RATE"])) == D("0.35"))
        d = one(res, "ADV10004", "T0000007")
        check("small ticket is not also haircut", True,
              d is not None and d["HC-RESULT"] == "SMLL"
              and D(str(d["HC-RATE"])) == D("0.20"))

        run("job", "JADVRDEC", "--bdate", "20260402")
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("decision report has the haircut section", True,
              has(dec, "DISCOUNT AND SMALL-TICKET HAIRCUT (ADVU3300)"))
        rb = run("job", "JADVZHAR", "--bdate", "20260402")
        check("backup JADVZHAR of the haircut result", True,
              "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if FAILS:
        print("ADV HAIRCUT SCENARIO:", len(FAILS), "FAIL", FAILS)
        return 1
    print("ADV HAIRCUT SCENARIO: ALL PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
