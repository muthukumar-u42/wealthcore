#!/usr/bin/env python3
"""wcrun - WealthCore local batch runtime CLI (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

  wcrun.py init [--bdate D]          seed + JWCLINIT (delete/define/load, WCBUSDT)
  wcrun.py job NAME [--restart STEP] [--run-id RID] [--sym K=V ...]
  wcrun.py stream NAME [--bdate D]   run a daily stream manifest (CA-7 style)
  wcrun.py days FROM TO              run the golden calendar between two dates
  wcrun.py golden                    init + full golden run + assertions
  wcrun.py bdate                     show the current WCBUSDT business date
  wcrun.py listcat [PREFIX] | history [N] | unload CLUSTER [COPYBOOK]
"""
from __future__ import annotations
import argparse, json, os, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.catalog import Catalog            # noqa: E402
from wcrt.executor import Executor          # noqa: E402
from wcrt.jcl import JclLibrary             # noqa: E402
from wcrt import stream as wcstream         # noqa: E402

WORK = Path(os.environ.get("WC_WORK", ROOT / "work"))


def library() -> JclLibrary:
    return JclLibrary([ROOT / "mainframe/jcl"], [ROOT / "mainframe/procs"])


def current_bdate() -> str:
    cat = Catalog(WORK)
    p = cat.path("WCL.REF.BUSDT")
    if p.exists() and p.stat().st_size >= 80:
        return p.read_bytes()[2:10].decode()
    return ""


def run_job(name: str, bdate: str | None = None, restart=None, run_id=None, sym=None,
            sched="18:00:00", quiet=False, env_extra=None) -> dict:
    bdate = bdate or current_bdate() or "20260316"
    ex = Executor(ROOT, WORK, bdate, log=(lambda *a: None) if quiet else print)
    inbox_root = Path(os.environ.get("WC_INBOX_ROOT", ROOT / "tests/golden/inbound"))
    s = {"BDATE": bdate, "INBOX": str(inbox_root / bdate)}
    s.update(sym or {})
    job = library().parse_job(name, s)
    return ex.run_job(job, sched_time=sched, restart=restart, run_id=run_id, env_extra=env_extra)


def cmd_init(bdate: str):
    # IDCAMS cards are regenerated from datasets.yaml so they never drift from the manifest
    sys.path.insert(0, str(ROOT / "runtime/tools"))
    import gen_vsam
    gen_vsam.main()
    sys.path.insert(0, str(ROOT / "database/seed"))
    import seedgen
    for dsn, cl, n in seedgen.main(WORK):
        print(f"SEED {dsn:<24} -> {cl:<26} {n:>6}")
    r = run_job("JWCLINIT", bdate, sym={"BDATE": bdate}, sched="06:00:00")
    return r


def main(argv=None):
    ap = argparse.ArgumentParser(prog="wcrun")
    sub = ap.add_subparsers(dest="cmd", required=True)
    a = sub.add_parser("init"); a.add_argument("--bdate", default="20260316")
    a = sub.add_parser("job"); a.add_argument("name"); a.add_argument("--restart")
    a.add_argument("--run-id"); a.add_argument("--bdate"); a.add_argument("--sym", action="append", default=[])
    a = sub.add_parser("stream"); a.add_argument("name"); a.add_argument("--bdate")
    a = sub.add_parser("days"); a.add_argument("frm"); a.add_argument("to")
    sub.add_parser("golden")
    sub.add_parser("bdate")
    a = sub.add_parser("listcat"); a.add_argument("prefix", nargs="?", default="")
    a = sub.add_parser("history"); a.add_argument("n", nargs="?", type=int, default=20)
    a = sub.add_parser("unload"); a.add_argument("cluster"); a.add_argument("copybook", nargs="?")
    ns = ap.parse_args(argv)
    if ns.cmd == "init":
        r = cmd_init(ns.bdate)
        return 0 if r["status"] == "OK" else 8
    if ns.cmd == "job":
        sym = dict(x.split("=", 1) for x in ns.sym)
        r = run_job(ns.name, ns.bdate, ns.restart, ns.run_id, sym)
        return 0 if r["status"] == "OK" else (16 if r["status"] == "ABEND" else 8)
    if ns.cmd == "stream":
        ok = wcstream.run_stream(ns.name, ns.bdate or current_bdate(), run_job, ROOT,
                                 wcstream.busdt_flags(WORK))
        return 0 if ok else 8
    if ns.cmd == "days":
        ok = wcstream.run_days(ns.frm, ns.to, run_job, ROOT, current_bdate)
        return 0 if ok else 8
    if ns.cmd == "golden":
        sys.path.insert(0, str(ROOT / "tests/golden"))
        import run_golden
        return run_golden.main(WORK)
    if ns.cmd == "bdate":
        print(current_bdate()); return 0
    if ns.cmd == "listcat":
        print("\n".join(Catalog(WORK).listcat(ns.prefix))); return 0
    if ns.cmd == "history":
        f = WORK / "history/runs.jsonl"
        for line in (f.read_text().splitlines()[-ns.n:] if f.exists() else []):
            r = json.loads(line)
            print(f"{r['run_id']:<17} {r['bdate']} {r['job']:<8} {r['status']:<5} MAXCC={r['maxcc']:04d} "
                  f"{r['abend'] or ''}")
        return 0
    if ns.cmd == "unload":
        from wcrt.inspect import dump_cluster
        for row in dump_cluster(ROOT, WORK, ns.cluster, ns.copybook):
            print(row)
        return 0


if __name__ == "__main__":
    sys.exit(main())
