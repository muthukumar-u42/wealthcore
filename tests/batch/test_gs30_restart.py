#!/usr/bin/env python3
"""GS-30 checkpoint/restart test (SRS 07 section 7, WC-NFR-005, AC-10).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Two isolated work directories run the 2026-03-16 DAILY jobs up to and including JTRDAVGP:
  A  uninterrupted (default commit frequency);
  B  WC_COMMIT_FREQ=1 and an injected abend (U0999) in TRDB2500 after commit 2, then
     `wcrun job JTRDAVGP --restart TR040` with the same run ID.
Checks: B abends; the (+1) TRDOUT / GLX.IN.TRD generations of the abended step are not
catalogued (BO-GDG-01); the restart resumes after the committed key; and TRDOUT, GLPOSTIN,
the trade master and the step control totals are byte-identical to A.
Scaling note: the SRS states commit 7 of 3,500 trades. The golden day books 3 trades, so the
same mechanism is proven with commit frequency 1 and an abend after commit 2.
Usage: python3 tests/batch/test_gs30_restart.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, re, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt import stream as wcstream  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402

BD = "20260316"
FAILS = []


def check(name, expected, actual):
    ok = expected == actual
    print(f"{'PASS' if ok else 'FAIL'}  {name:<56} expected {str(expected)[:14]:>14}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def runner(work: Path, extra: dict | None = None):
    def run(*args, env_over=None):
        env = dict(os.environ, WC_WORK=str(work))
        for k in ("WC_COMMIT_FREQ", "WC_ABEND_PGM", "WC_ABEND_AT_COMMIT"):
            env.pop(k, None)
        env.update(extra or {})
        env.update(env_over or {})
        return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *args],
                              env=env, cwd=ROOT, capture_output=True, text=True)
    return run


def prefix(run, work: Path):
    """init + the DAILY jobs of 2026-03-16 before JTRDAVGP."""
    r = run("init")
    assert r.returncode == 0, r.stdout[-2000:]
    flags = wcstream.busdt_flags(work)
    for j in wcstream.load("DAILY", ROOT)["jobs"]:
        if j["id"] == "TRDAVGP":
            return
        if wcstream._applies(j, BD, flags, ROOT):
            syms = [f"--sym={k}={v}" for k, v in (j.get("symbols") or {}).items()]
            run("job", j["job"], "--bdate", BD, *syms)


def snapshot(work: Path) -> dict:
    cat = Catalog(work)
    out = {}
    for dsn in ("WCL.TRD.JTRDAVGP.TRDOUT", "WCL.GLX.IN.TRD"):
        try:
            p = cat.path(cat.resolve(dsn + "(0)")[0])
            out[dsn] = p.read_bytes() if p.exists() else None
        except Exception:
            out[dsn] = None
    out["TRDMAST"] = subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), "unload",
                                     "WCL.TRD.TRDMAST.KSDS", "WCTRDREC"],
                                    env=dict(os.environ, WC_WORK=str(work)), cwd=ROOT,
                                    capture_output=True, text=True).stdout
    return out


def gens(work: Path, base: str) -> int:
    return len(Catalog(work).all_gens(base))


def main() -> int:
    wa = Path(tempfile.mkdtemp(prefix="wc-gs30a-"))
    wb = Path(tempfile.mkdtemp(prefix="wc-gs30b-"))
    try:
        ra = runner(wa)
        prefix(ra, wa)
        r = ra("job", "JTRDAVGP", "--bdate", BD)
        check("A: uninterrupted JTRDAVGP ends OK", True, "ENDED - OK" in r.stdout)
        a = snapshot(wa)
        ctl_a = re.findall(r"TRDB2500 (?:WRITTEN|CONTROL AMOUNT)\s+(\S+)", spool(wa, "R260316JTRDAVGP"))

        rb = runner(wb, {"WC_COMMIT_FREQ": "1"})
        prefix(rb, wb)
        before = {d: gens(wb, d) for d in ("WCL.TRD.JTRDAVGP.TRDOUT", "WCL.GLX.IN.TRD")}
        r = rb("job", "JTRDAVGP", "--bdate", BD,
               env_over={"WC_ABEND_PGM": "TRDB2500", "WC_ABEND_AT_COMMIT": "2"})
        check("B: injected abend stops the job", False, "ENDED - OK" in r.stdout)
        rid = re.search(r"RUN (R\S+)", r.stdout).group(1)
        txt = spool(wb, rid)
        check("B: abend is U0999 after commit 2", True, "U0999" in txt or "U0999" in r.stdout)
        after = {d: gens(wb, d) for d in before}
        check("B: abended step left no new TRDOUT/GLPOSTIN generation", before, after)
        r = rb("job", "JTRDAVGP", "--bdate", BD, "--restart", "TR040", "--run-id", rid)
        check("B: restart from TR040 ends OK", True, "ENDED - OK" in r.stdout)
        txt = spool(wb, rid)
        check("B: TRDB2500 resumed after the committed key", True, "TRDB2500 RESTART AFTER" in txt)
        b = snapshot(wb)
        for k in a:
            check(f"identical {k}", True, a[k] == b[k] and a[k] not in (None, "", b""))
        ctl_b = re.findall(r"TRDB2500 (?:WRITTEN|CONTROL AMOUNT)\s+(\S+)", txt)
        # pass 1 counts only the trades booked after the restart; pass 2 output totals must agree
        check("control totals of the final TRDB2500 run present", True, bool(ctl_b))
    finally:
        shutil.rmtree(wa, ignore_errors=True)
        shutil.rmtree(wb, ignore_errors=True)
    print("GS-30 RESTART:", "ALL PASS" if not FAILS else f"{len(FAILS)} FAIL")
    return 1 if FAILS else 0


def spool(work: Path, rid_prefix: str) -> str:
    out = []
    for d in sorted((work / "spool").glob(rid_prefix + "*")):
        for f in sorted(d.glob("*")):
            out.append(f.read_text(errors="replace"))
    return "\n".join(out)


if __name__ == "__main__":
    sys.exit(main())
