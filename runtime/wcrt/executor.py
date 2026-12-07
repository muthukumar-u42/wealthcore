"""Job executor: runs parsed JCL steps against the local catalog (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Per step: evaluate COND, allocate DDs (GDG relative generations, NEW/MOD/
SHR/OLD, concatenation, GDG base = all generations, in-stream data,
DUMMY, SYSOUT, PATH=), run the program (GnuCOBOL module via cobcrun with DD_<ddname> variables, or a
built-in utility: IDCAMS, SORT/ICEMAN, IEBGENER, IEFBR14, WCLAND, DSNUTILB,
WCCOMPAR), apply DISP normal/abnormal processing and record the step in
the execution history. An abend is RETURN-CODE 222 with a 'WCABEND Uxxxx'
line on SYSOUT (WCSU0020) or a libcob runtime error (reported as S0C4).
"""
from __future__ import annotations
import datetime as dt
import json, os, re, shutil, subprocess, tempfile, time
from pathlib import Path
from .catalog import Catalog, CatalogError
from .jcl import Job, Step, DD, JclLibrary
from .vsam import Vsam
from .sortemu import run_sort
from .idcams import run_idcams
from . import landing

# Partitioned datasets (control libraries) map onto repository directories.
PDS = {"WCL.VSAM.CNTL": "mainframe/vsam", "WCL.SORT.CNTL": "mainframe/sort",
       "WCL.DB2.CNTL": "mainframe/db2", "WCL.CICS.CNTL": "mainframe/cics",
       "WCL.IFACE.CNTL": "mainframe/interfaces"}

BUILTINS = {"IDCAMS", "SORT", "ICEMAN", "DFSORT", "IEBGENER", "ICEGENER", "IEFBR14",
            "WCLAND", "DSNUTILB", "WCCOMPAR", "IKJEFT01", "IKJEFT1B"}


class StepResult(dict):
    pass


class Executor:
    def __init__(self, root: Path, work: Path, bdate: str, log=print):
        self.root = Path(root)
        self.work = Path(work)
        self.bdate = bdate
        self.cat = Catalog(self.work)
        self.vsam = Vsam(self.root, self.work / "tmp")
        (self.work / "tmp").mkdir(parents=True, exist_ok=True)
        self.bin = self.root / "bin"
        self.copy_dirs = [self.root / "mainframe" / "copybooks"]
        self.log = log
        self.hist = self.work / "history"
        self.hist.mkdir(parents=True, exist_ok=True)

    # ------------------------------------------------------------ run id
    def new_run_id(self, job: str) -> str:
        f = self.hist / "runids.json"
        d = json.loads(f.read_text()) if f.exists() else {}
        k = f"{self.bdate}:{job}"
        d[k] = d.get(k, 0) + 1
        f.write_text(json.dumps(d, indent=1))
        seq = d[k]
        ch = str(seq) if seq < 10 else chr(ord("A") + seq - 10)
        return f"R{self.bdate[2:]}{job:<8.8}{ch}".replace(" ", "#")

    # ------------------------------------------------------------ job
    def run_job(self, job: Job, sched_time="18:00:00", restart: str | None = None,
                run_id: str | None = None, env_extra: dict | None = None) -> dict:
        run_id = run_id or self.new_run_id(job.name)
        spool = self.work / "spool" / run_id
        spool.mkdir(parents=True, exist_ok=True)
        pending: dict[str, int] = {}     # GDG base -> (+1) generation in this job
        # BO-CR-05 / BO-GDG-01: a restart under the same run ID keeps the original
        # run's relative-generation anchors, so (+1) catalogued by an earlier step of
        # the abended run is the same generation for the restarted steps.
        anchors = self.hist / "anchors" / f"{run_id}.json"
        if restart and anchors.exists():
            pending.update({k: int(v) for k, v in json.loads(anchors.read_text()).items()})
        snapshot = {b: list(e["gens"]) for b, e in self.cat.entries.items() if e["type"] == "GDG"}
        started = not restart
        results, maxcc, abended = [], 0, None
        t0 = time.time()
        self.log(f"$HASP373 {job.name} STARTED - RUN {run_id} BDATE {self.bdate}")
        for idx, st in enumerate(job.steps, 1):
            if not started:
                if restart in (st.label, st.name, st.procstep):
                    started = True
                else:
                    results.append(StepResult(step=st.label, pgm=st.pgm, rc=None, status="SKIPPED-RESTART"))
                    continue
            if self._bypass(st, results, abended):
                results.append(StepResult(step=st.label, pgm=st.pgm, rc=None, status="FLUSH"))
                self.log(f"IEF202I {job.name} {st.label} - STEP WAS NOT RUN BECAUSE OF CONDITION CODES")
                continue
            ts = self._timestamp(sched_time, idx)
            r = self._run_step(job, st, run_id, ts, spool, pending, snapshot, env_extra or {})
            results.append(r)
            anchors.parent.mkdir(parents=True, exist_ok=True)
            anchors.write_text(json.dumps(pending))
            if r["status"] == "ABEND":
                abended = r
                self.log(f"IEF450I {job.name} {st.label} - ABEND={r['abend']} REASON={r.get('reason','')}")
            else:
                maxcc = max(maxcc, r["rc"])
                self.log(f"IEF142I {job.name} {st.label} {st.pgm:<8} - STEP WAS EXECUTED - COND CODE {r['rc']:04d}")
        status = "ABEND" if abended else ("OK" if maxcc <= 4 else "RC")
        summary = {"run_id": run_id, "job": job.name, "bdate": self.bdate, "status": status,
                   "maxcc": maxcc, "abend": abended["abend"] if abended else None,
                   "elapsed_s": round(time.time() - t0, 2), "steps": results,
                   "restart_from": restart}
        with open(self.hist / "runs.jsonl", "a") as f:
            f.write(json.dumps(summary) + "\n")
        self.log(f"$HASP395 {job.name} ENDED - {status} MAXCC={maxcc:04d}" +
                 (f" ABEND={abended['abend']}" if abended else ""))
        return summary

    def _timestamp(self, sched_time: str, idx: int) -> str:
        d = dt.datetime.strptime(self.bdate + sched_time, "%Y%m%d%H:%M:%S") + dt.timedelta(seconds=idx)
        return d.strftime("%Y-%m-%d-%H.%M.%S.000000")

    @staticmethod
    def _bypass(st: Step, prior: list, abended) -> bool:
        ran = [p for p in prior if p.get("rc") is not None]
        if abended:
            return st.cond not in ("EVEN", "ONLY")
        if st.cond == "ONLY":
            return True
        if not st.cond or st.cond == "EVEN":
            return False
        for c in st.cond:
            code, op = int(c[0]), c[1]
            targets = [p for p in ran if len(c) < 3 or p["step"].endswith(c[2])]
            for p in targets:
                rc = p["rc"]
                if {"GT": code > rc, "GE": code >= rc, "EQ": code == rc, "LT": code < rc,
                        "LE": code <= rc, "NE": code != rc}[op]:
                    return True
        return False

    # ------------------------------------------------------------ DDs
    def _alloc(self, dd: DD, spool: Path, st: Step, pending, snapshot, newly: list) -> tuple[str, dict]:
        if dd.dummy:
            return os.devnull, {"dummy": True}
        if dd.sysout:
            p = spool / f"{st.label}.{dd.name}.txt"
            return str(p), {"sysout": True}
        if dd.inline is not None:
            p = spool / f"{st.label}.{dd.name}.instream"
            p.write_text("\n".join(dd.inline) + "\n")
            return str(p), {"inline": True}
        if "PATH" in dd.params:
            p = Path(dd.params["PATH"].strip("'"))
            if not p.is_absolute():
                p = self.root / p
            return str(p), {"path": True}
        dsn = dd.dsn
        pm = re.match(r"^([A-Z0-9.#@$]+)\(([A-Z#@$][A-Z0-9#@$]{0,7})\)$", dsn)
        if pm and pm.group(1) in PDS:
            d = self.root / PDS[pm.group(1)]
            hits = sorted(d.glob(pm.group(2) + ".*")) + sorted(d.glob(pm.group(2)))
            if not hits:
                raise CatalogError(f"IEC141I 013-18 MEMBER {pm.group(2)} NOT FOUND IN {pm.group(1)}")
            return str(hits[0]), {"pds": True}
        if dsn.startswith("&&"):
            p = spool / f"TEMP.{dsn[2:]}"
            if dd.disp[0] == "NEW":
                p.write_bytes(b"")
            return str(p), {"temp": True, "lrecl": dd.lrecl}
        ge = self.cat.entries.get(dsn)
        if ge and ge.get("type") == "GDG" and dd.disp[0] != "NEW":
            # z/OS: a GDG base name without a relative number allocates every
            # catalogued generation as one concatenation, oldest first (an
            # empty base gives an empty input here, so quiet days still run)
            gens = snapshot.get(dsn, ge.get("gens", []))
            p = spool / f"{st.label}.{dd.name}.{dsn}.gdgall"  # unique per concatenated DD
            with open(p, "wb") as out:
                for g in gens:
                    gp = self.cat.path(self.cat.gen_name(dsn, g))
                    if gp.exists():
                        out.write(gp.read_bytes())
            return str(p), {"dsn": dsn, "base": dsn, "all_gens": list(gens), "lrecl": ge.get("lrecl")}
        m = re.match(r"^(.*)\(([+-]?\d+)\)$", dsn)
        if m and int(m.group(2)) <= 0:
            base, rel = m.group(1), int(m.group(2))
            gens = snapshot.get(base, self.cat.entries.get(base, {}).get("gens", []))
            if not gens or len(gens) < 1 - rel:
                raise CatalogError(f"IEF212I {st.label} {dd.name} - DATA SET {dsn} NOT FOUND")
            name = self.cat.gen_name(base, gens[len(gens) - 1 + rel])
            return str(self.cat.path(name)), {"dsn": name, "base": base, "lrecl": self.cat.entries[base].get("lrecl")}
        if m:
            name, info = self.cat.resolve(dsn, pending)
            p = self.cat.path(name)
            if dd.disp[0] == "NEW":
                p.write_bytes(b"")
                newly.append((dd.name, name, info, dd))
            elif not p.exists():
                raise CatalogError(f"IEF212I {st.label} {dd.name} - DATA SET {dsn} NOT FOUND")
            return str(p), {"dsn": name, "base": info["base"], "gen": info["gen"], "lrecl": dd.lrecl or
                            self.cat.entries[info["base"]].get("lrecl")}
        e = self.cat.get(dsn)
        p = self.cat.path(dsn)
        if dd.disp[0] == "NEW":
            if e:
                raise CatalogError(f"IGD17101I DATA SET {dsn} NOT ALLOCATED, DUPLICATE NAME")
            p.write_bytes(b"")
            newly.append((dd.name, dsn, {"type": "PS"}, dd))
            return str(p), {"dsn": dsn, "lrecl": dd.lrecl}
        if not e:
            if dd.disp[0] == "MOD":
                self.cat.define_ps(dsn, dd.lrecl or 0)
                e = self.cat.get(dsn)
            else:
                raise CatalogError(f"IEF212I {st.label} {dd.name} - DATA SET {dsn} NOT FOUND")
        return str(p), {"dsn": dsn, "lrecl": e.get("lrecl"), "kind": e["type"]}

    def _allocate_all(self, st, spool, pending, snapshot, newly):
        paths, infos = {}, {}
        for ddn, chain in st.dds.items():
            allocs = [self._alloc(dd, spool, st, pending, snapshot, newly) for dd in chain]
            if len(allocs) == 1:
                paths[ddn], infos[ddn] = allocs[0]
            else:
                cp = spool / f"{st.label}.{ddn}.concat"
                with open(cp, "wb") as out:
                    for p, _ in allocs:
                        if os.path.exists(p):
                            out.write(Path(p).read_bytes())
                paths[ddn], infos[ddn] = str(cp), dict(allocs[0][1], concat=[a[1] for a in allocs])
        return paths, infos

    # ------------------------------------------------------------ step
    def _run_step(self, job, st: Step, run_id, ts, spool, pending, snapshot, env_extra) -> StepResult:
        newly: list = []
        sysout = spool / f"{st.label}.SYSOUT.txt"
        res = StepResult(step=st.label, pgm=st.pgm, rc=0, status="OK", start=ts)
        try:
            paths, infos = self._allocate_all(st, spool, pending, snapshot, newly)
        except CatalogError as e:
            res.update(status="ABEND", abend="S213", reason=str(e), rc=None)
            sysout.write_text(str(e) + "\n")
            return res
        env = dict(os.environ)
        env.update({f"DD_{k}": v for k, v in paths.items()})
        env.update({"COB_LIBRARY_PATH": str(self.bin), "WC_BDATE": self.bdate, "WC_JOB": job.name,
                    "WC_STEP": st.name, "WC_RUN_ID": run_id, "WC_PARM": st.parm, "WC_TIMESTAMP": ts,
                    "COB_SET_TRACE": "N",
                    # batch EXEC SQL (CLIB4200): DECLARE CURSOR and a final COMMIT
                    # need a real transaction; the SP bridge already sets this.
                    "GIXSQL_AUTOCOMMIT": env.get("GIXSQL_AUTOCOMMIT", "OFF")})
        env.update(env_extra)
        lines: list[str] = []
        pgm = st.pgm.upper()
        try:
            if pgm in BUILTINS:
                rc = self._builtin(pgm, st, paths, infos, lines, env, run_id, ts)
                out = "\n".join(lines) + "\n"
            else:
                if not (self.bin / f"{pgm}.so").exists():
                    res.update(status="ABEND", abend="S806", reason=f"MODULE {pgm} NOT FOUND", rc=None)
                    sysout.write_text(f"CSV003I REQUESTED MODULE {pgm} NOT FOUND\n")
                    self._disp(newly, ok=False)
                    return res
                # z/OS DISP=MOD positions at end of data even for OPEN OUTPUT;
                # GnuCOBOL truncates, so keep what an earlier step wrote
                # (e.g. REJECTS(+1),DISP=MOD in a second step of the job)
                kept = {}
                for ddn, chain in st.dds.items():
                    if (len(chain) == 1 and chain[0].disp[0] == "MOD" and not infos[ddn].get("sysout")
                            and os.path.isfile(paths[ddn]) and os.path.getsize(paths[ddn]) > 0):
                        kept[ddn] = Path(paths[ddn]).read_bytes()
                p = subprocess.run(["cobcrun", pgm], env=env, capture_output=True, text=True,
                                   cwd=str(self.work / "tmp"))
                rc = p.returncode
                for ddn, old in kept.items():
                    cur = Path(paths[ddn]).read_bytes() if os.path.exists(paths[ddn]) else b""
                    if not cur.startswith(old):
                        Path(paths[ddn]).write_bytes(old + cur)
                err = "\n".join(x for x in p.stderr.splitlines() if "compiled against libxml" not in x)
                out = p.stdout + (("\n" + err) if err.strip() else "")
        except Exception as e:  # noqa: BLE001
            rc, out = 999, f"WCRT INTERNAL ERROR {type(e).__name__}: {e}\n"
        sysout.write_text(out)
        if "SYSOUT" in paths and paths["SYSOUT"] != str(sysout) and os.path.exists(paths["SYSOUT"]):
            pass
        m = re.search(r"WCABEND (\S+) (\S+) ?(.*)", out)
        if rc == 222 and m:
            res.update(status="ABEND", abend=m.group(1), reason=m.group(3).strip(), rc=None)
        elif "libcob: error" in out or rc == 999 or rc < 0:
            res.update(status="ABEND", abend="S0C4", reason=out.strip().splitlines()[-1][:120], rc=None)
        else:
            res["rc"] = rc
        self._disp(newly, ok=res["status"] != "ABEND")
        return res

    def _disp(self, newly, ok: bool):
        for ddn, name, info, dd in newly:
            action = dd.disp[1] if ok else dd.disp[2]
            p = self.cat.path(name)
            if action == "DELETE":
                if p.exists():
                    p.unlink()
                continue
            if action in ("CATLG", "KEEP", "PASS"):
                if info.get("type") == "GEN":
                    lrecl = dd.lrecl or self.cat.entries[info["base"]].get("lrecl") or 0
                    self.cat.roll_in(info["base"], info["gen"], lrecl)
                elif not self.cat.exists(name):
                    self.cat.define_ps(name, dd.lrecl or 0, dd.recfm or "FB", create=False)

    # ------------------------------------------------------------ utilities
    def _read_records(self, path, lrecl) -> list[bytes]:
        b = Path(path).read_bytes() if os.path.exists(path) else b""
        if not lrecl:
            raise ValueError(f"LRECL UNKNOWN FOR {path}")
        return [b[i:i + lrecl] for i in range(0, len(b), lrecl)]

    def _lrecl(self, info: dict, dd_default=None):
        if info.get("lrecl"):
            return info["lrecl"]
        if info.get("base"):
            return self.cat.entries[info["base"]].get("lrecl")
        if info.get("dsn") and self.cat.get(info["dsn"]):
            return self.cat.get(info["dsn"]).get("lrecl")
        return dd_default

    def _builtin(self, pgm, st, paths, infos, lines, env, run_id, ts) -> int:
        ctl = Path(paths["SYSIN"]).read_text() if "SYSIN" in paths and os.path.exists(paths["SYSIN"]) else ""
        if pgm == "IEFBR14":
            return 0
        if pgm == "IDCAMS":
            dd_paths = dict(paths)
            dd_paths.update({"__info__" + k: v for k, v in infos.items()})
            return run_idcams(ctl, self.cat, self.vsam, dd_paths, lines)
        if pgm in ("SORT", "ICEMAN", "DFSORT"):
            lrecl = self._lrecl(infos["SORTIN"]) or self._lrecl(infos.get("SORTOUT", {}))
            recs = self._read_records(paths["SORTIN"], lrecl)
            out, msgs = run_sort(recs, ctl)
            Path(paths["SORTOUT"]).write_bytes(b"".join(out))
            lines.extend(msgs)
            return 0
        if pgm in ("IEBGENER", "ICEGENER"):
            shutil.copyfile(paths["SYSUT1"], paths["SYSUT2"])
            lines.append("IEB352I COPY COMPLETE")
            return 0
        if pgm == "WCLAND":
            # PARM='OPTIONAL': a feed that may not arrive today lands as an empty dataset
            if (st.parm or "").upper().startswith("OPTIONAL") and not os.path.exists(paths["YAMLIN"]):
                Path(paths["LANDOUT"]).write_bytes(b"")
                lines.append(f"WCLAND NO FEED {Path(paths['YAMLIN']).name} - EMPTY DATASET (PARM=OPTIONAL)")
                return 0
            rc, msgs = landing.land(Path(paths["YAMLIN"]), Path(paths["LANDOUT"]), self.copy_dirs,
                                    self.bdate, run_id, env["WC_JOB"], ts)
            lines.extend(msgs)
            return rc
        if pgm == "DSNUTILB":
            from .dsnutil import run_load
            return run_load(ctl, paths, infos, self, lines, st.parm)
        if pgm in ("IKJEFT01", "IKJEFT1B"):
            tsin = Path(paths["SYSTSIN"]).read_text()
            m = re.search(r"RUN\s+PROGRAM\((\w+)\)", tsin)
            if not m:
                lines.append("IKJ56500I COMMAND NOT FOUND"); return 12
            pm = re.search(r"PARMS\('([^']*)'\)", tsin)
            env["WC_PARM"] = pm.group(1) if pm else ""
            p = subprocess.run(["cobcrun", m.group(1)], env=env, capture_output=True, text=True,
                               cwd=str(self.work / "tmp"))
            lines.append("DSN SYSTEM(DB2W) - RUN PROGRAM(" + m.group(1) + ") PLAN(WCLPLAN)")
            lines.append(p.stdout + p.stderr)
            return p.returncode
        if pgm == "WCCOMPAR":
            a = Path(paths["FILEA"]).read_bytes(); b = Path(paths["FILEB"]).read_bytes()
            lines.append(f"WCCOMPAR A={len(a)} B={len(b)} {'EQUAL' if a == b else 'DIFFERENT'}")
            return 0 if a == b else 4
        raise ValueError(pgm)
