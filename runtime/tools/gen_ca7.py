#!/usr/bin/env python3
"""Generate CA 7 job definitions (mainframe/ca7/*.ca7) from the stream manifests.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
The orchestrator (runtime/wcrt/stream.py) executes runtime/manifests/streams/*.yaml, which are
the "converted CA 7 definitions" of SRS 00 section 7. This tool renders the CA 7 side so both
always agree: one member per SRS 07 section 6 stream (24) with a JOB= block for every built job
mapped to that stream, its requirements (predecessor jobs + the GDG/input datasets read with (0)),
triggers (successors), calendar and due time. Jobs the SRS names for a stream that are not built
yet are listed under PLANNED so the gap stays visible.
Usage: python3 runtime/tools/gen_ca7.py [--check]
"""
from __future__ import annotations
import re, sys
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "mainframe/ca7"

# SRS 07 section 6: stream -> (trigger text, key jobs named by the SRS)
STREAMS = [
    ("PREOPEN", "AFTER DATEROLL", "JCPAEXDT JSTLSETL JSTLCLOS JCUSDTCL JCUSDEFR JRECAGE JCSHSETL"),
    ("INTRADAY-ORD", "EVERY 15 MIN 09:30-16:00", "JORDCAPT JORDSURV"),
    ("INTRADAY-STL", "15:45", "JSTLSETL"),
    ("REF-EOD", "17:30 / PRICE FILE ARRIVAL", "JREFSECL JREFPRCL JREFPRXT"),
    ("TRD-EOD", "18:45", "JTRDEXLD JTRDAVGP JTRDCONF JTRDXTRC JTRDCXEX JTRDCXLP"),
    ("STL-EOD", "JTRDXTRC COMPLETE", "JSTLINST JSTLCNSP JSTLFAIL JSTLBUYN"),
    ("POS-EOD", "JTRDXTRC", "JPOSTDUP JPOSSDRL JPOSWASH JPOSXTRC JPOSSNAP JPOSWHIF"),
    ("CSH-EOD", "JTRDXTRC", "JCSHPROJ JCSHSWEP JCSHACCR JCSHXTRC"),
    ("CPA-EOD", "19:00", "JCPAANNL JCPARCDT JCPAENTL JCPAELEC JCPAPAYD JCPABASF"),
    ("CUS-EOD", "POS-EOD", "JCUSSTKR JCUSSEGC"),
    ("PRT-EOD", "JPOSXTRC + JREFPRXT", "JPRTVALU JPRTPERF JPRTDRFT JPRTRBAL"),
    ("RSK-EOD", "PRT-EOD + CSH-EOD", "JRSKMRGN JRSKCALL JRSKDTRD JRSKCONC JRSKVAR"),
    ("GLX-EOD", "EACH SUBLEDGER POST", "JGLXPOST JGLXPROF JGLXTBAL"),
    ("REC-EOD", "ALL EXTRACTS + JAVA SHADOW FILE", "JRECTRDS JRECPOSN JRECCASH JRECGLSB JRECSHDW JRECLIFE"),
    ("FEE-DAILY", "CSH-EOD", "JFEEFLOW JFEEPROD JFEEDISC"),
    ("ADV-DAILY", "TRD-EOD + FEE-DAILY", "JADVPRDL"),
    ("RPT-DAILY", "REC-EOD", "JRPTMIS JRPTNOTC JRPTCONF JRPTIDX"),
    ("CLI-DAILY", "00:30", "JCLIKYCS JCLIREVW JCLIACXT JCLITAXD JCLICLOS"),
    ("BACKUP-DAILY", "ALL EOD STREAMS COMPLETE", "JWCBKPRW JWCBKPRM JWCBKPRY"),
    ("DATEROLL", "BACKUP-DAILY", "JREFCALR"),
    ("WEEKLY", "FRIDAY CLOSE + CYCLE DAY 5", "JCUSRSRV JSECSODR"),
    ("MONTH-END", "MONTH-END FLAG", "JGLXACCR JADVACCR JPOSAMRT JPRTMPRF JCSHMINT JGLXREVR "
                                    "JGLXCLOS JADVPAYC JRPTSTMD JRPTSTMP JRPTFOCS JCLIDORM"),
    ("QUARTER-END", "QUARTER-END FLAG", "JFEEAUMC JFEEBILL JFEEINVC JFEECOLL"),
    ("YEAR-END", "YEAR-END FLAG", "JGLXYEND JRPTTAXB JRPTTAXD JRPTTAXI JRPTTAXC JADVDEFC"),
]
SYSTEM = lambda job: "WC" + job[1:4]  # noqa: E731
INIT_ONLY = {"JWCLINIT", "JWCZREST"}  # build + on-request jobs, not scheduled


MEMBERS = dict(zip([s[0] for s in STREAMS], (
    "WCPREOPN WCINTORD WCINTSTL WCREFEOD WCTRDEOD WCSTLEOD WCPOSEOD WCCSHEOD WCCPAEOD WCCUSEOD "
    "WCPRTEOD WCRSKEOD WCGLXEOD WCRECEOD WCFEEDLY WCADVDLY WCRPTDLY WCCLIDLY WCBKPDLY WCDATROL "
    "WCWEEKLY WCMTHEND WCQTREND WCYREND").split()))


def member(stream: str) -> str:
    return MEMBERS[stream]


def stream_of(job: str, sid: str) -> str:
    if sid in ("GLXSTL1", "GLXCPA1", "CPAPAYD"):
        return "PREOPEN"
    for name, _, jobs in STREAMS:
        if job in jobs.split() and name not in ("INTRADAY-STL",):
            if job == "JADVACCR":
                return "MONTH-END"
            return name
    if re.match(r"^J[A-Z]{3}Z[A-Z]{3}$", job):
        return "BACKUP-DAILY"
    # per-app daily transaction / decision reports (22:00-22:59, after REC-EOD)
    if re.match(r"^J[A-Z]{3}R(TRN|DEC)$", job):
        return "RPT-DAILY"
    # post-close DB2 mirrors for the stored procedures (e.g. JTRDDBMR) run with them, after REC-EOD
    if re.match(r"^J[A-Z]{3}DBMR$", job):
        return "RPT-DAILY"
    return "GLX-EOD" if job.startswith("JGLX") else "PREOPEN"


def inputs(job: str, sym: dict | None = None) -> list[str]:
    p = ROOT / "mainframe/jcl" / f"{job}.jcl"
    txt = p.read_text() if p.exists() else ""
    procs = re.findall(r"EXEC\s+(P[A-Z0-9]+)\b", txt)
    for pr in procs:
        pp = ROOT / "mainframe/procs" / f"{pr}.prc"
        if pp.exists():
            txt += pp.read_text()
    dsns = re.findall(r"DSN=([A-Z&][A-Z0-9.&]+)\(0\)", txt)
    out = set()
    for d in dsns:
        d = d.replace("&HLQ..", "WCL.")
        for k, v in (sym or {}).items():
            d = d.replace(f"&{k}..", f"{v}.").replace(f"&{k}", str(v))
        out.add(d + "(0)")
    return sorted(out)


def render() -> dict[str, str]:
    man = yaml.safe_load((ROOT / "runtime/manifests/streams/DAILY.yaml").read_text())
    jobs = man["jobs"]
    by_id = {j["id"]: j for j in jobs}
    succ: dict[str, list[str]] = {}
    for j in jobs:
        for r in j.get("requires", []) or []:
            succ.setdefault(r, []).append(j["id"])
    files = {}
    for sname, trig, planned in STREAMS:
        mine = [j for j in jobs if stream_of(j["job"], j["id"]) == sname]
        if sname == "DATEROLL":
            mine = [{"id": "REFCALR", "job": "JREFCALR", "time": "23:30:00", "requires": []}]
        lines = [
            f"/* {member(sname)} - CA 7 STREAM {sname} (SRS 07 SECTION 6)",
            "/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0",
            "/* GENERATED BY runtime/tools/gen_ca7.py FROM",
            "/* runtime/manifests/streams/DAILY.yaml - DO NOT EDIT BY HAND",
            f"/* STREAM TRIGGER: {trig}",
            "/*",
        ]
        built = {j["job"] for j in mine}
        for j in mine:
            when = j.get("when", "always")
            sched = "SCHID=001"
            cal = "WCNYSE   (BUSINESS DAYS)"
            if when == "month_end":
                sched, cal = "SCHID=010", "WCNYSEME (LAST BUSINESS DAY)"
            elif when == "first_bd":
                sched, cal = "SCHID=011", "WCNYSEFB (FIRST BUSINESS DAY)"
            elif when == "friday":
                sched, cal = "SCHID=030", "WCNYSEWK (FRIDAY)"
            elif isinstance(when, dict) and "file" in when:
                sched = "SCHID=020"
            hhmm = j.get("time", "18:00:00").replace(":", "")[:4]
            sym = j.get("symbols") or {}
            name = j["job"]
            lines.append(f"JOB={name:<8}  SYSTEM={SYSTEM(name)}  {sched}  CLASS=B"
                         + (f"  SYMBOLS=" + ",".join(f"{k}={v}" for k, v in sym.items()) if sym else "")
                         + f"  /* ID {j['id']}")
            reqs = [f"JOB={by_id[r]['job']}" + (f"({r})" if by_id[r]['job'] != r and
                    by_id[r]['job'][1:] != r else "") for r in j.get("requires", []) or [] if r in by_id]
            reqs += [f"DSN={d}" for d in inputs(name, sym)]
            if isinstance(when, dict) and "file" in when:
                reqs.append(f"DSN=INBOX/{when['file'].upper()} (ARRIVAL)")
            lines.append("  REQUIREMENTS: " + (" ; ".join(reqs) if reqs else "NONE (STREAM START)"))
            trg = sorted({by_id[s]["job"] for s in succ.get(j["id"], [])})
            lines.append("  TRIGGERS:     " + (", ".join(trg) if trg else "NONE"))
            lines.append(f"  CALENDAR:     {cal}  DUETIME={hhmm}  LEADTM=0010")
            lines.append("  EARLYCLOSE:   OFFSET=-0300 (WC-CAL-003)")
            lines.append("/*")
        todo = [p for p in planned.split() if p not in built and not (ROOT / f"mainframe/jcl/{p}.jcl").exists()]
        if todo:
            lines.append("/* PLANNED (SRS NAMES THESE FOR THE STREAM; NOT BUILT YET):")
            for i in range(0, len(todo), 6):
                lines.append("/*   " + " ".join(todo[i:i + 6]))
        files[member(sname) + ".ca7"] = "\n".join(lines) + "\n"
    return files


def main() -> int:
    files = render()
    if "--check" in sys.argv:
        bad = [n for n, t in files.items() if not (OUT / n).exists() or (OUT / n).read_text() != t]
        print("CA7 CHECK:", "OK" if not bad else f"STALE {bad}")
        return 1 if bad else 0
    OUT.mkdir(parents=True, exist_ok=True)
    for n, t in files.items():
        (OUT / n).write_text(t)
    jobs = sum(t.count("\nJOB=") for t in files.values())
    print(f"gen_ca7: {len(files)} streams, {jobs} job definitions -> {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
