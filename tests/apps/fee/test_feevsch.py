#!/usr/bin/env python3
"""FEE schedule validation scenario test (FEEB1200 / JFEEVSCH, sort FEESVSCH).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Days 1-3 (2026-03-16..18, full DAILY stream, golden feeds): the five seeded
  schedules (ADVCLIFA, ADVTIERA, EQ-STD-0, FI-STD-0, HOUSE-00) are valid;
  FS-TIER-SIZE is the width of a tier slice, so equal widths are valid.
Then schedules are edited and JFEEVSCH rerun on 2026-03-18:
  EQ-STD-0 maximum below minimum -> ERR; FI-STD-0 per-1000 0 -> ERR;
  HOUSE-00 carries a minimum -> ERR; ADVTIERA tier rate 0 -> ERR;
  ADVCLIFA effective-to 2026-02-30 invalid -> ERR; new UST-STD0 with a
  minimum above 5% of its first tier -> WARN (FEE-BR-003).
  Required FI-STD-01 / HOUSE-00 present. Sorted file: status, schedule.
The FEE daily decision report lists the validation (reporting rule).
Backup JFEEZVSC of the report.

Usage: python3 tests/apps/fee/test_feevsch.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, edit, FAILS  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
VCB = Copybook.load(ROOT / "mainframe/copybooks/FEECVSCH.cpy")
VF = ["VS-SCHED-ID", "VS-BUS-DATE", "VS-METHOD", "VS-STATUS", "VS-ERR-CNT", "VS-WARN-CNT", "VS-FIRST-RULE",
      "VS-FIRST-MSG", "VS-SORT-SEQ"]


def results(work, current=False):
    cat = Catalog(work)
    p = cat.path("WCL.FEE.VSCHCUR") if current else cat.path(cat.resolve("WCL.FEE.JFEEVSCH.VSCHED(0)")[0])
    b = Path(p).read_bytes()
    out = []
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        d = {f: VCB.get(r, f) for f in VF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def status(work):
    return {d["VS-SCHED-ID"]: d["VS-STATUS"] for d in results(work)}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feevsch-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(ROOT / "tests/golden/inbound"))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        check("days 1-3 stream", 0, run("days", "20260316", "20260318").returncode)
        st = status(work)
        check("day 3: five seeded schedules", 5, len(st))
        check("day 3: every seeded schedule valid (equal slice widths are valid)", True,
              all(v == "OK" for v in st.values()))
        rs = results(work)
        check("day 3: results dated 20260318", True, all(str(d["VS-BUS-DATE"]) == "20260318" for d in rs))
        check("current file holds the same results", sorted(d["VS-SCHED-ID"] for d in rs),
              sorted(d["VS-SCHED-ID"] for d in results(work, current=True)))
        _, rpt = report(work, "WCL.FEE.JFEEVSCH.VSCRPT")
        check("validation report: no findings", True, has(rpt, "NONE - EVERY SCHEDULE VALID"))
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("day 3: FEE decision report has the schedule validation section", True,
              has(dec, "SCHEDULE VALIDATION (FEEB1200)"))
        check("day 3: FEE decision report counts 5 valid", True, has(dec, "SCHEDULES 0000005 VALID 0000005"))

        def sched(cb, r):
            s = cb.get(r, "FS-SCHED-ID").strip()
            if s == "EQ-STD-0":
                cb.put(r, "FS-MAX", 10)
            if s == "FI-STD-0":
                cb.put(r, "FS-PER-1000", 0)
            if s == "HOUSE-00":
                cb.put(r, "FS-MIN", 5)
            if s == "ADVTIERA":
                cb.put(r, "FS-TIER-RATE", 0, 2)
            if s == "ADVCLIFA":
                cb.put(r, "FS-EFF-TO", 20260230)

        def extra(cb, recs):
            src = [r for r in recs if cb.get(r, "FS-SCHED-ID").strip() == "FI-STD-0"][0]
            g = bytearray(src)
            cb.put(g, "FS-SCHED-ID", "UST-STD0")
            cb.put(g, "FS-METHOD", "TIER")
            cb.put(g, "FS-TIER-CNT", 2)
            cb.put(g, "FS-TIER-SIZE", 1000, 1)
            cb.put(g, "FS-TIER-RATE", "0.002", 1)
            cb.put(g, "FS-TIER-SIZE", 0, 2)
            cb.put(g, "FS-TIER-RATE", "0.001", 2)
            cb.put(g, "FS-PER-1000", 0)
            cb.put(g, "FS-MIN", 60)
            cb.put(g, "FS-MAX", 0)
            return [g]
        edit(work, "WCL.FEE.SCHED.KSDS", "FEECSCHD", sched, extra)
        bpath = Path(Catalog(work).path("WCL.REF.BUSDT"))
        saved = bpath.read_bytes()
        bpath.write_bytes(b"BD20260318" + saved[10:18] + b"20260319" + saved[26:])
        rr = run("job", "JFEEVSCH", "--bdate", "20260318")
        out = rr.stdout + rr.stderr
        check("rerun JFEEVSCH on 20260318 ends", True, "JFEEVSCH ENDED" in out)
        check("rerun RC 4 (errors)", True, "MAXCC=0004" in out)
        st = status(work)
        rs = {d["VS-SCHED-ID"]: d for d in results(work)}
        print("INFO status", st)
        check("EQ-STD-0 maximum below minimum -> ERR", "ERR", st.get("EQ-STD-0"))
        check("EQ-STD-0 finding", "MAXIMUM BELOW MINIMUM", rs.get("EQ-STD-0", {}).get("VS-FIRST-MSG"))
        check("FI-STD-0 per-1000 0 -> ERR", "ERR", st.get("FI-STD-0"))
        check("HOUSE-00 with a minimum -> ERR", "ERR", st.get("HOUSE-00"))
        check("ADVTIERA tier rate 0 -> ERR", "ERR", st.get("ADVTIERA"))
        check("ADVCLIFA effective-to 2026-02-30 invalid -> ERR", "ERR", st.get("ADVCLIFA"))
        check("UST-STD0 minimum above 5% of first tier -> WARN", "WARN", st.get("UST-STD0"))
        check("UST-STD0 warning rule FEE-BR-003", "FEE-BR-003", rs.get("UST-STD0", {}).get("VS-FIRST-RULE"))
        order = [d["VS-SORT-SEQ"] for d in results(work)]
        check("sorted file: ERR before WARN before OK", order, sorted(order))
        _, rpt = report(work, "WCL.FEE.JFEEVSCH.VSCRPT")
        check("report findings list the errors", True, has(rpt, "EQ-STD-0", "E", "MAXIMUM BELOW MINIMUM"))
        run("job", "JFEERDEC", "--bdate", "20260318")
        bpath.write_bytes(saved)
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report lists EQ-STD-0 ERR", True, has(dec, "EQ-STD-0", "ERR", "MAXIMUM BELOW MINIMUM"))
        check("decision report lists UST-STD0 WARN", True, has(dec, "UST-STD0", "WARN"))
        check("decision report summary: 5 schedules with errors", True,
              has(dec, "SCHEDULES WITH ERRORS", "5"))
        rb = run("job", "JFEEZVSC", "--bdate", "20260318")
        check("backup JFEEZVSC of the validation report", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE SCHEDULE VALIDATION SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
