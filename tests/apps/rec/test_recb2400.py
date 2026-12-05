#!/usr/bin/env python3
"""REC scenario test: RECB2400 GL vs subledger break and auto-resolve (GLX-BR-025, REC-BR-005).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs in its own work directory (never touches work/). Day 2026-03-16 runs the full DAILY stream.
On 2026-03-17 the DAILY jobs run up to the settlement GL post (GLXSTL1), so STLB3100 has
opened the GT-003 fail but the 1220 reclass has not reached the GL; JRECGLSB then runs: 1220-00 GL 0.00 vs STL fails 94,720.00 must open
a GL-SUBL break (RC 4). After JGLXPOST APP=STL, JRECGLSB must match and resolve the break.
Usage: python3 tests/apps/rec/test_recb2400.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, re, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.inspect import flat_cluster  # noqa: E402
from wcrt import stream as wcstream  # noqa: E402

FAILS = []
BD = "20260317"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<48} expected {expected!s:>12}  actual {actual!s}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    work = Path(tempfile.mkdtemp(prefix="wc-rec-"))
    try:
        env = dict(os.environ, WC_WORK=str(work))
        wc = [sys.executable, str(ROOT / "runtime/wcrun.py")]

        def run(*args):
            return subprocess.run(wc + list(args), env=env, cwd=ROOT, capture_output=True, text=True)

        for args in (["init"], ["days", "20260316", "20260316"]):
            r = run(*args)
            if r.returncode != 0:
                print(r.stdout[-2000:], r.stderr[-2000:])
                return 1
        man = wcstream.load("DAILY", ROOT)
        flags = wcstream.busdt_flags(work)
        for j in man["jobs"]:
            if not wcstream._applies(j, BD, flags, ROOT):
                continue
            if j["id"] == "GLXSTL1":
                break
            syms = [f"--sym={k}={v}" for k, v in (j.get("symbols") or {}).items()]
            run("job", j["job"], "--bdate", BD, *syms)

        def proof():
            r = run("job", "JRECGLSB", "--bdate", BD)
            rid = re.search(r"RUN (R\S+)", r.stdout).group(1)
            out = "".join(f.read_text(errors="replace")
                          for f in sorted((work / "spool" / rid).glob("*SYSOUT*")))
            m = re.search(r"RECB2400 PROOF 1220-00 GL\s+(\S+) SUBL\s+(\S+) DIFF\s+(\S+) (\w+)", out)
            return out, m

        out, m = proof()
        check("before GL reclass: 1220 GL", "0.00", m.group(1) if m else None)
        check("before GL reclass: STL fails", "94720.00", m.group(2) if m else None)
        check("before GL reclass: result", "BREAK", m.group(4) if m else None)
        allb = [b for b in flat_cluster(ROOT, work, "WCL.REC.BREAK.KSDS") if b["BK-CATEGORY"] == "GL-SUBL"]
        # 1200-00 and 2200-00 are also out: STL settled the buys (GT-001/002, STL-EX-2 buy) and the
        # STL-EX-2 sells but the GL settlement post has not run yet
        check("GL-SUBL breaks opened (1200 + 2200 + 1220)", "3", len(allb))
        brk = [b for b in allb if b["BK-ITEM-KEY"].strip() == "GL-SUBL 1220-00"]
        check("break owner", "FIN-CTL", brk[0]["BK-OWNER-ROLE"] if brk else None)
        check("break diff", "-94720.00", brk[0]["BK-DIFF"] if brk else None)
        run("job", "JGLXPOST", "--bdate", BD, "--sym=APP=STL")
        out, m = proof()
        check("after GL reclass: result", "MATCH", m.group(4) if m else None)
        check("after GL reclass: nothing out", True, "OUT OF BALANCE         0" in out)
        check("break auto-resolved message", True, "RESOLVED" in out)
        allb = [b for b in flat_cluster(ROOT, work, "WCL.REC.BREAK.KSDS") if b["BK-CATEGORY"] == "GL-SUBL"]
        check("all GL-SUBL breaks resolved", "RS,RS,RS", ",".join(b["BK-STATUS"] for b in allb))
    finally:
        shutil.rmtree(work, ignore_errors=True)
    print("REC GLSB SCENARIO:", "ALL PASS" if not FAILS else f"{len(FAILS)} FAIL")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
