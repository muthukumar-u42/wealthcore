#!/usr/bin/env python3
"""REC scenario test: trade vs street matcher (JRECTRDS: RECB2100 -> RECB1100 -> RECB3400).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs in its own work directory (never touches work/).
1. Unit: RECU1120 REC-EX-2 (cash 7156.28 vs 7156.27, tol 0.01 -> in), REC-EX-3 (price 42.30 vs 42.10 ->
   0.473% in; vs 42.00 -> 0.709% out); RECU1110 folds BC into B; unknown key type -> RC 8.
2. 2026-03-16: the DAILY jobs run up to (not including) JSTLCNSP, so there is no CNS projection.
   JRECTRDS must match GT-002 (DVP, pass 1) and raise MISSING-B breaks for the 5 CNS trades (RC 4).
3. A rerun refreshes the same 5 breaks (no duplicates).
4. JSTLCNSP then JRECTRDS: TFAC matches on pass 3, BLPK on pass 4, and RECB3400 resolves all 5 breaks
   (REC-BR-005) keeping their first-seen date.
Usage: python3 tests/apps/rec/test_recb1100.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, re, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.inspect import flat_cluster  # noqa: E402
from wcrt import stream as wcstream  # noqa: E402

FAILS = []
BD = "20260316"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<52} expected {expected!s:>12}  actual {actual!s}")
    if not ok:
        FAILS.append(name)


def unit(tmp: Path):
    exe = tmp / "tstu1120"
    r = subprocess.run(["cobc", "-x", "-std=ibm", "-I", str(ROOT / "mainframe/copybooks"), "-o", str(exe),
                        str(ROOT / "tests/cobol/TSTU1120.cbl")], capture_output=True, text=True)
    if r.returncode != 0:
        check("unit driver compiles", "0", r.stderr[-300:])
        return
    out = subprocess.run([str(exe)], capture_output=True, text=True,
                         env=dict(os.environ, COB_LIBRARY_PATH=str(ROOT / "bin"))).stdout
    v = dict(l.split(" ", 1) for l in out.strip().splitlines())
    check("REC-EX-2 cash diff 0.01 within tolerance", "Y", v.get("EX2"))
    check("REC-EX-3 42.30 vs 42.10 (pct, in)", "Y  0.473", v.get("EX3A"))
    check("REC-EX-3 42.30 vs 42.00 (pct, out)", "N  0.709", v.get("EX3B"))
    check("RECU1110 BC folds to B in TS key", "Y", v.get("KEYFOLD"))
    check("RECU1110 unknown key type RC", "08", v.get("BADTYPE"))


def main() -> int:
    work = Path(tempfile.mkdtemp(prefix="wc-rect-"))
    try:
        unit(work)
        env = dict(os.environ, WC_WORK=str(work))
        wc = [sys.executable, str(ROOT / "runtime/wcrun.py")]

        def run(*args):
            return subprocess.run(wc + list(args), env=env, cwd=ROOT, capture_output=True, text=True)

        r = run("init")
        if r.returncode != 0:
            print(r.stdout[-2000:], r.stderr[-2000:])
            return 1
        man = wcstream.load("DAILY", ROOT)
        flags = wcstream.busdt_flags(work)
        for j in man["jobs"]:
            if not wcstream._applies(j, BD, flags, ROOT):
                continue
            if j["id"] == "STLCNSP":
                break
            syms = [f"--sym={k}={v}" for k, v in (j.get("symbols") or {}).items()]
            run("job", j["job"], "--bdate", BD, *syms)

        def trds():
            r = run("job", "JRECTRDS", "--bdate", BD)
            rid = re.search(r"RUN (R\S+)", r.stdout).group(1)
            out = "".join(f.read_text(errors="replace") for f in sorted((work / "spool" / rid).glob("*SYSOUT*")))
            rc = re.search(r"MATCH\.RM020\S*\s+RECB1100\s+RC\s*(\d+)|RM020.*?RC[= ](\d+)", r.stdout)
            brks = [b for b in flat_cluster(ROOT, work, "WCL.REC.BREAK.KSDS") if b["BK-RECON-ID"].strip() == "TRDSTRT"]
            return r, out, brks

        r, out, brks = trds()
        m = re.search(r"TRDSTRT\s+PASS 1 GROUPS\s+(\d+)", out)
        check("no CNS: GT-002 DVP still matches on pass 1", "1", m.group(1) if m else None)
        check("no CNS: MISSING-B breaks for the 5 CNS trades", "5",
              sum(1 for b in brks if b["BK-CATEGORY"].strip() == "MISSING-B" and b["BK-STATUS"] == "OP"))
        check("break owner from definition", "STL-OPS", brks[0]["BK-OWNER-ROLE"].strip() if brks else None)
        check("break item key for GT-001", True,
              any(b["BK-ITEM-KEY"].strip() == "TS WC20260316ORD0000417" for b in brks))
        check("break diff = side A street money (GT-001 pays 52716.00)", "-52716.00",
              next((str(b["BK-DIFF"]) for b in brks if b["BK-ITEM-KEY"].strip().endswith("0417")), None))

        r, out, brks = trds()
        check("rerun: breaks refreshed, not duplicated", "5", len(brks))
        check("rerun: REFRESHED lines", "5", len(re.findall(r"RECB1100 TRDSTRT\s+BREAK \S+ REFRESHED", out)))

        run("job", "JSTLCNSP", "--bdate", BD)
        r, out, brks = trds()
        check("after CNS: TFAC pass 3 one-to-many", True, bool(re.search(r"PASS 3 ONE-MANY TFAC", out)))
        check("after CNS: BLPK pass 4 aggregate", True, bool(re.search(r"PASS 4 AGG-MATCH BLPK", out)))
        check("RECB3400 resolved all 5", "RS,RS,RS,RS,RS", ",".join(sorted(b["BK-STATUS"] for b in brks)))
        check("first-seen kept on resolution", "20260316",
              ",".join(sorted({str(int(b["BK-FIRST-SEEN"])) for b in brks})))
    finally:
        shutil.rmtree(work, ignore_errors=True)
    print(f"REC TRDSTRT SCENARIO: {'ALL PASS' if not FAILS else f'{len(FAILS)} FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
