#!/usr/bin/env python3
"""ADV payout grid lookup scenario test (ADVU3100 / JADVGLKP, sort ADVSGLKP).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-020 / ADV-BR-021: the rate for the month is the grid rate for T12
at the start of the month. GRID-2026: < 250,000 -> 30%; 250,000-499,999
-> 35%; 500,000-999,999 -> 40%; >= 1,000,000 -> 45%.

Usage: python3 tests/apps/adv/test_advglkp.py   (exit 0 = all pass)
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
GCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCGLKP.cpy")
GF = ["GL-ADVISOR-ID", "GL-GRID-ID", "GL-T12", "GL-FLOOR", "GL-RATE",
      "GL-TIER", "GL-RESULT", "GL-BUS-DATE"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve("WCL.ADV.JADVGLKP.GRIDLOOK(0)")[0])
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
        d = {f: GCB.get(r, f) for f in GF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def advisors(work):
    cb, recs, _ = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
    out = {}
    for x in recs:
        out[cb.get(x, "AM-ADVISOR-ID").strip()] = (
            D(str(cb.get(x, "AM-T12-PROD"))),
            cb.get(x, "AM-GRID-ID").strip(),
        )
    return out


def set_t12(work, adv, amount):
    cb, recs, save = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
    found = False
    for x in recs:
        if cb.get(x, "AM-ADVISOR-ID").strip() == adv:
            cb.put(x, "AM-T12-PROD", D(amount))
            found = True
    if not found:
        raise SystemExit("advisor not found")
    save(recs)


def one(res, adv):
    rows = [d for d in (res or []) if d["GL-ADVISOR-ID"] == adv]
    return rows[0] if rows else None


def rate_ok(d, t12, rate):
    return (d is not None and d["GL-RESULT"] == "RATE"
            and D(str(d["GL-T12"])) == D(t12)
            and D(str(d["GL-RATE"])) == D(rate))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advglkp-"))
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
        check("daily stream 20260402 runs JADVGLKP", True, "JADVGLKP ENDED" in out and "ABEND" not in out)
        res = results(work) or []
        mast = advisors(work)
        print("INFO", [(d["GL-ADVISOR-ID"], str(d["GL-T12"]), str(d["GL-RATE"]), d["GL-TIER"], d["GL-RESULT"]) for d in res])
        check("framed header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("one lookup per advisor", len(mast), len(res))
        expect = {
            "ADV10001": ("720000", "0.40"),
            "ADV10002": ("492000", "0.35"),
            "ADV10003": ("600000", "0.40"),
            "ADV10004": ("100000", "0.30"),
            "ADV10005": ("600000", "0.40"),
        }
        for adv, (t12, rate) in expect.items():
            d = one(res, adv)
            check(f"{adv} T12 {t12} rate {rate}", True, rate_ok(d, t12, rate))
        rb = run("job", "JADVZGLK", "--bdate", "20260402")
        check("backup JADVZGLK", True, "MAXCC=000" in rb.stdout + rb.stderr)

        boundaries = [
            ("249999.99", "0.30"),
            ("250000.00", "0.35"),
            ("499999.99", "0.35"),
            ("500000.00", "0.40"),
            ("999999.99", "0.40"),
            ("1000000.00", "0.45"),
        ]
        for t12, rate in boundaries:
            set_t12(work, "ADV10001", t12)
            r = run("job", "JADVGLKP", "--bdate", "20260402")
            d = one(results(work), "ADV10001")
            check(f"boundary T12 {t12} rate {rate}", True,
                  r.returncode == 0 and rate_ok(d, t12, rate))

        run("job", "JADVRDEC", "--bdate", "20260402")
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("decision report has the grid lookup section", True,
              has(dec, "PAYOUT GRID LOOKUP (ADVU3100)"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if FAILS:
        print("ADV GRID LOOKUP SCENARIO:", len(FAILS), "FAIL", FAILS)
        return 1
    print("ADV GRID LOOKUP SCENARIO: ALL PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
