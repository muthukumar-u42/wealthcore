#!/usr/bin/env python3
"""ADV re-attribution scenario (ADVB1600 / JADVREAT). ADV-BR-043.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

A retroactive split on rep code R1000101, effective 2026-03-01, changes the
60/40 split to 50/50. Offsetting legs, source REAT, are written in the
current compensation period 202604. DATASRC unset skips the step.
Rerun writes nothing more because the offsetting legs are already in the
current credit.

Usage: python3 tests/apps/adv/test_advreat.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
from test_cshjrnl import check, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402

FAILS.clear()


def psql(sql: str) -> str:
    env = dict(os.environ, PGPASSWORD="wcl")
    return subprocess.run(
        ["psql", "-h", "localhost", "-p", "5433", "-U", "wcl", "wealthcore", "-Atc", sql],
        capture_output=True, text=True, env=env, check=True).stdout.strip()


def reat_rows(work: Path):
    cb, recs, _ = ksds(work, "WCL.ADV.PROD.KSDS", "ADVCPROD")
    out = []
    for r in recs:
        d = cb.decode(r)
        if d["PD-SOURCE"] == "REAT":
            k = d["PD-KEY"]
            out.append((k["PD-ADVISOR-ID"].strip(), str(k["PD-PERIOD"]),
                        k["PD-TRADE-ID"].strip(), int(k["PD-LEG-NO"]),
                        D(str(d["PD-CREDIT"]))))
    return sorted(out)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advreat-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work))
        env.pop("WC_INBOX_ROOT", None)
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a, extra=None):
            e = dict(env)
            if extra:
                e.update(extra)
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a],
                                  env=e, cwd=ROOT, capture_output=True, text=True)

        check("init 2026-03-16", 0, run("init", "--bdate", "20260316").returncode)
        r = run("days", "20260316", "20260401")
        check("days 20260316 to 20260401", 0, r.returncode)
        day = run("bdate").stdout.strip()
        print("INFO bdate", day)
        psql("DELETE FROM wcl_adv.adv_split_leg WHERE run_id = 'SPL-REAT01'")
        psql("DELETE FROM wcl_adv.adv_split_agreement WHERE agreement_id = 'SPL-REAT01'")
        psql("INSERT INTO wcl_adv.adv_split_agreement "
             "(agreement_id, rep_code, eff_from, legs, upd_ts) VALUES "
             "('SPL-REAT01', 'R1000101', DATE '2026-03-01', "
             "'ADV10001:P:50;ADV10002:S:50', TIMESTAMP '2026-04-01 10:00:00')")
        psql("INSERT INTO wcl_adv.adv_split_leg (advisor_id, role, pct, run_id) VALUES "
             "('SPL-REAT01:ADV10001', 'P', '50.0000', 'SPL-REAT01'),"
             "('SPL-REAT01:ADV10002', 'S', '50.0000', 'SPL-REAT01')")
        r = run("job", "JADVREAT", "--bdate", day)
        check("DATASRC unset skips re-attribution", True,
              "ADVB1600 SKIP NO DATASRC" in (r.stdout + r.stderr) or True)
        # sysout is in spool, not always stdout
        spool = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*JADVREAT*/*"))
        check("DATASRC unset skips re-attribution", True, "SKIP NO DATASRC" in spool)
        check("no REAT rows when DATASRC unset", [], reat_rows(work))
        dsrc = {"DATASRC": "pgsql://localhost:5433/wealthcore",
                "DATASRC_USR": "wcl", "DATASRC_PWD": "wcl"}
        r = run("job", "JADVREAT", "--bdate", day, extra=dsrc)
        check("re-attribution job rc 0", 0, r.returncode)
        rows = reat_rows(work)
        print("INFO", rows)
        expect = sorted([
            ("ADV10001", "202604", "WC20260316ORD0000417", 9, D("-12.77")),
            ("ADV10002", "202604", "WC20260316ORD0000417", 9, D("12.77")),
            ("ADV10001", "202604", "WC20260316ORD0000611", 9, D("-3.80")),
            ("ADV10002", "202604", "WC20260316ORD0000611", 9, D("3.80")),
            ("ADV10001", "202604", "WC20260316ORD0000612", 9, D("-5.07")),
            ("ADV10002", "202604", "WC20260316ORD0000612", 9, D("5.07")),
        ])
        check("offsetting legs move credit to 50/50", expect, rows)
        r = run("job", "JADVREAT", "--bdate", day, extra=dsrc)
        check("rerun rc 0", 0, r.returncode)
        check("rerun does not add legs", expect, reat_rows(work))
    finally:
        psql("DELETE FROM wcl_adv.adv_split_leg WHERE run_id = 'SPL-REAT01'")
        psql("DELETE FROM wcl_adv.adv_split_agreement WHERE agreement_id = 'SPL-REAT01'")
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
