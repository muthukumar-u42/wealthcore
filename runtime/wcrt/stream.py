"""Daily stream controller: CA-7 style schedule from YAML manifests (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

A stream manifest (runtime/manifests/streams/<NAME>.yaml) lists jobs with
a schedule time, predecessors (requirements), day conditions (always,
month_end, first_bd, friday, dates: [...]) and per-job symbol overrides. Jobs run in
dependency order; a job whose predecessor failed is held (not run) and the
stream reports it, as CA-7 would leave it in the request queue.
"""
from __future__ import annotations
import os
from pathlib import Path
import yaml


def _applies(job: dict, bdate: str, busdt_flags: dict, root: Path | None = None) -> bool:
    when = job.get("when", "always")
    if when == "always":
        return True
    if when == "month_end":
        return busdt_flags.get("month_end") == "Y"
    if when == "first_bd":
        return busdt_flags.get("first_bd") == "Y"
    if when == "friday":
        # weekly as-of-Friday jobs (e.g. CUS reserve computation); a Friday holiday skips the week
        import datetime
        return datetime.date(int(bdate[:4]), int(bdate[4:6]), int(bdate[6:8])).weekday() == 4
    if isinstance(when, dict) and "dates" in when:
        return bdate in [str(d) for d in when["dates"]]
    if isinstance(when, dict) and "file" in when:
        # same inbox root as wcrun's &INBOX symbol (WC_INBOX_ROOT overrides the golden feeds)
        inbox_root = os.environ.get("WC_INBOX_ROOT") or (str(root / "tests/golden/inbound") if root else None)
        inbox = busdt_flags.get("inbox") or (Path(inbox_root) / bdate if inbox_root else None)
        return bool(inbox) and (Path(inbox) / when["file"]).exists()
    return False


def busdt_flags(work: Path) -> dict:
    """Month-end / first-business-day flags from WCL.REF.BUSDT (WCBUSDT layout)."""
    from .catalog import Catalog
    p = Catalog(work).path("WCL.REF.BUSDT")
    if not p.exists():
        return {}
    b = p.read_bytes()[:80].decode("latin-1")
    return {"month_end": b[26:27], "first_bd": b[30:31]}


def load(name: str, root: Path) -> dict:
    return yaml.safe_load((root / "runtime/manifests/streams" / f"{name}.yaml").read_text())


def run_stream(name: str, bdate: str, run_job, root: Path, flags: dict | None = None) -> bool:
    man = load(name, root)
    flags = flags or {}
    done, failed, held = {}, set(), []
    for j in man["jobs"]:
        j.setdefault("id", j["job"])
    jobs = [j for j in man["jobs"] if _applies(j, bdate, flags, root)]
    ids = {x["id"] for x in jobs}
    held_ids: set = set()
    pending = list(jobs)
    while pending:
        progressed = False
        for j in list(pending):
            # a predecessor that does not run today (condition false) is satisfied
            reqs = [r for r in j.get("requires", []) if r in ids]
            if any(r in failed or r in held_ids for r in reqs):
                held.append(j); held_ids.add(j["id"]); pending.remove(j); progressed = True
                print(f"CA7 {j['id']} ({j['job']}) HELD - PREDECESSOR FAILED"); continue
            if all(r in done for r in reqs):
                print(f"CA7 {bdate} SUBMIT {j['id']} ({j['job']})")
                r = run_job(j["job"], bdate, sym=j.get("symbols"), sched=j.get("time", "18:00:00"))
                done[j["id"]] = r
                if r["status"] not in ("OK",):
                    failed.add(j["id"])
                pending.remove(j); progressed = True
        if not progressed:
            raise RuntimeError(f"STREAM {name}: DEPENDENCY CYCLE {[p['job'] for p in pending]}")
    return not failed and not held


def run_days(frm: str, to: str, run_job, root: Path, current_bdate) -> bool:
    ok = True
    while True:
        bd = current_bdate()
        if bd > to:
            break
        if bd >= frm:
            from .catalog import Catalog  # noqa: F401
            work = Path(__import__("os").environ.get("WC_WORK", root / "work"))
            ok = run_stream("DAILY", bd, run_job, root, busdt_flags(work)) and ok
        r = run_job("JREFCALR", bd)
        if r["status"] != "OK":
            return False
    return ok
