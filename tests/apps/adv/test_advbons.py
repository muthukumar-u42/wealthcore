#!/usr/bin/env python3
"""ADV bonus calculation scenario (ADVB3500 / JADVBONS, sort ADVSBONS).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

ADV-BR-031: >= 10 years of service adds 1 percentage point to the grid,
capped at 46%. ADV-BR-030 growth bonus needs net new assets; no source
exists, so the growth bonus is 0.

Usage: python3 tests/apps/adv/test_advbons.py   (exit 0 = all pass)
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
BCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCBONS.cpy")
BF = ["BN-ADVISOR-ID", "BN-SERVICE-YEARS", "BN-T12", "BN-NNA",
      "BN-GRID-RATE", "BN-SERVICE-RATE", "BN-ADJ-RATE",
      "BN-GROWTH-PCT", "BN-GROWTH-BONUS", "BN-RESULT", "BN-BUS-DATE"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve("WCL.ADV.JADVBONS.BONUS(0)")[0])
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
        d = {f: BCB.get(r, f) for f in BF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def set_service(work, adv, years, t12=None):
    cb, recs, save = ksds(work, "WCL.ADV.ADVMAST.KSDS", "ADVCADVM")
    found = False
    for x in recs:
        if cb.get(x, "AM-ADVISOR-ID").strip() == adv:
            cb.put(x, "AM-SERVICE-YEARS", years)
            if t12 is not None:
                cb.put(x, "AM-T12-PROD", D(t12))
            found = True
    if not found:
        raise SystemExit("advisor not found")
    save(recs)


def one(res, adv):
    rows = [d for d in (res or []) if d["BN-ADVISOR-ID"] == adv]
    return rows[0] if rows else None


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advbons-"))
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
        check("daily stream 20260402 runs JADVBONS", True,
              "JADVBONS ENDED" in out and "ABEND" not in out)
        res = results(work) or []
        print("INFO", [(d["BN-ADVISOR-ID"], int(d["BN-SERVICE-YEARS"]),
                        str(d["BN-T12"]), str(d["BN-GRID-RATE"]),
                        str(d["BN-SERVICE-RATE"]), str(d["BN-ADJ-RATE"]),
                        str(d["BN-GROWTH-BONUS"]), d["BN-RESULT"]) for d in res])
        check("framed header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("one bonus row per advisor", True, len(res) >= 6)
        d = one(res, "ADV10001")
        check("ADV10001 under 10 years stays grid 40%", True,
              d is not None and d["BN-RESULT"] == "NONE"
              and D(str(d["BN-GRID-RATE"])) == D("0.40")
              and D(str(d["BN-ADJ-RATE"])) == D("0.40")
              and D(str(d["BN-GROWTH-BONUS"])) == D("0"))
        rb = run("job", "JADVZBNS", "--bdate", "20260402")
        check("backup JADVZBNS", True, "MAXCC=000" in rb.stdout + rb.stderr)

        set_service(work, "ADV10001", 10)
        r = run("job", "JADVBONS", "--bdate", "20260402")
        d = one(results(work), "ADV10001")
        print("INFO serv", None if d is None else (int(d["BN-SERVICE-YEARS"]), str(d["BN-GRID-RATE"]), str(d["BN-SERVICE-RATE"]), str(d["BN-ADJ-RATE"]), d["BN-RESULT"]))
        check("10 years adds 1 point: 40% to 41%", True,
              d is not None and d["BN-RESULT"] == "SERV"
              and D(str(d["BN-SERVICE-RATE"])) == D("0.01")
              and D(str(d["BN-ADJ-RATE"])) == D("0.41"))

        set_service(work, "ADV10001", 12, t12="1000000.00")
        r = run("job", "JADVBONS", "--bdate", "20260402")
        d = one(results(work), "ADV10001")
        print("INFO cap", None if d is None else (str(d["BN-T12"]), str(d["BN-GRID-RATE"]), str(d["BN-SERVICE-RATE"]), str(d["BN-ADJ-RATE"]), d["BN-RESULT"]))
        check("45% grid plus service is capped at 46%", True,
              d is not None and D(str(d["BN-GRID-RATE"])) == D("0.45")
              and D(str(d["BN-ADJ-RATE"])) == D("0.46")
              and D(str(d["BN-SERVICE-RATE"])) == D("0.01")
              and d["BN-RESULT"] == "SERV")
        check("growth bonus is 0 without a net-new-assets source", True,
              d is not None and D(str(d["BN-GROWTH-BONUS"])) == D("0")
              and D(str(d["BN-NNA"])) == D("0"))

        run("job", "JADVRDEC", "--bdate", "20260402")
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("decision report has the bonus section", True,
              has(dec, "BONUS CALCULATION (ADVB3500)"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if FAILS:
        print("ADV BONUS SCENARIO:", len(FAILS), "FAIL", FAILS)
        return 1
    print("ADV BONUS SCENARIO: ALL PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
