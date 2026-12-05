"""JCL parser with cataloged-procedure expansion (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Supported subset (the subset used by the WealthCore inventory):
  JOB card, // SET, //JCLLIB ORDER=, EXEC PGM= / EXEC proc / EXEC PROC=,
  PARM=, COND=(n,op[,step]) / COND=EVEN / COND=ONLY, symbolic parameters
  (&SYM, &SYM.), DD with DSN/DISP/DCB/LRECL/RECFM/SPACE/UNIT, concatenation,
  DD * and DD DATA in-stream data (ended by /* or the next // card),
  DD DUMMY, DD SYSOUT=, step.dd overrides and additions on proc steps,
  PROC/PEND for in-stream procedures, comments //*.
Unsupported statements raise JclError so a gap is never silent.
"""
from __future__ import annotations
import re
from dataclasses import dataclass, field
from pathlib import Path


class JclError(Exception):
    pass


@dataclass
class DD:
    name: str
    dsn: str | None = None
    disp: tuple = ("SHR", "KEEP", "KEEP")
    lrecl: int | None = None
    recfm: str | None = None
    sysout: str | None = None
    dummy: bool = False
    inline: list[str] | None = None
    params: dict = field(default_factory=dict)


@dataclass
class Step:
    name: str
    pgm: str
    parm: str = ""
    cond: list | str | None = None
    procstep: str | None = None      # outer step name when expanded from a proc
    proc: str | None = None
    dds: dict[str, list[DD]] = field(default_factory=dict)

    @property
    def label(self) -> str:
        return f"{self.procstep}.{self.name}" if self.procstep else self.name


@dataclass
class Job:
    name: str
    accounting: str = ""
    params: dict = field(default_factory=dict)
    steps: list[Step] = field(default_factory=list)


# ---------------------------------------------------------------- lexing
def split_operands(s: str) -> list[str]:
    out, cur, depth, q = [], [], 0, False
    i = 0
    while i < len(s):
        c = s[i]
        if c == "'":
            if q and i + 1 < len(s) and s[i + 1] == "'":
                cur.append("''"); i += 2; continue
            q = not q
        elif not q and c == "(":
            depth += 1
        elif not q and c == ")":
            depth -= 1
        if c == "," and depth == 0 and not q:
            out.append("".join(cur)); cur = []
        else:
            cur.append(c)
        i += 1
    if cur:
        out.append("".join(cur))
    return [o for o in out if o != ""]


def kv(ops: list[str]) -> tuple[list[str], dict]:
    pos, kw = [], {}
    for o in ops:
        m = re.match(r"^([A-Z0-9#@$.]+)=(.*)$", o, re.S)
        if m and not o.startswith("'"):
            kw[m.group(1)] = m.group(2)
        else:
            pos.append(o)
    return pos, kw


def unquote(v: str) -> str:
    v = v.strip()
    if len(v) >= 2 and v[0] == "'" and v[-1] == "'":
        return v[1:-1].replace("''", "'")
    if v.startswith("(") and v.endswith(")") and v[1:2] == "'":
        return unquote(v[1:-1])
    return v


def tuple_of(v: str) -> list[str]:
    v = v.strip()
    if v.startswith("(") and v.endswith(")"):
        v = v[1:-1]
    return [x.strip() for x in split_operands(v)]


def _strip_comment(operands: str) -> str:
    """Operands end at the first blank outside quotes/parentheses."""
    depth, q = 0, False
    for i, c in enumerate(operands):
        if c == "'":
            q = not q
        elif not q and c == "(":
            depth += 1
        elif not q and c == ")":
            depth -= 1
        elif c == " " and not q and depth == 0:
            return operands[:i]
    return operands


def statements(lines: list[str]):
    """Yield (name, op, operands, inline_data_or_None)."""
    i, n = 0, len(lines)
    while i < n:
        raw = lines[i].rstrip("\n")[:72]
        if raw.startswith("//*") or raw.strip() == "" or raw.startswith("/*"):
            i += 1; continue
        if not raw.startswith("//"):
            raise JclError(f"line {i+1}: not a JCL statement: {raw}")
        body = raw[2:]
        name = ""
        if body and body[0] != " ":
            name, _, body = body.partition(" ")
        body = body.lstrip()
        op, _, operands = body.partition(" ")
        operands = operands.strip()
        # continuation: operand field ends with a comma
        ops = _strip_comment(operands)
        while ops.endswith(",") and i + 1 < n and lines[i + 1].startswith("//") \
                and not lines[i + 1].startswith("//*"):
            i += 1
            nxt = lines[i].rstrip("\n")[:72][2:].strip()
            ops += _strip_comment(nxt)
        inline = None
        if op == "DD" and (ops == "*" or ops.startswith("*,") or ops.startswith("DATA")):
            inline = []
            dlm = "/*"
            m = re.search(r"DLM=(\S\S|'\S\S')", ops)
            if m:
                dlm = unquote(m.group(1))
            while i + 1 < n:
                nx = lines[i + 1].rstrip("\n")
                if nx.startswith(dlm) or (dlm == "/*" and nx.startswith("//") and not ops.startswith("DATA")):
                    if nx.startswith(dlm):
                        i += 1
                    break
                inline.append(nx)
                i += 1
        yield name, op, ops, inline
        i += 1


# ---------------------------------------------------------------- symbols
def substitute(text: str, sym: dict) -> str:
    def rep(m):
        k = m.group(1)
        return sym[k] if k in sym else m.group(0)
    prev = None
    while prev != text:
        prev = text
        text = re.sub(r"&([A-Z0-9#@$]+)\.?", rep, text)
    return text


def parse_dd(name: str, ops: str, inline) -> DD:
    dd = DD(name=name)
    if inline is not None:
        dd.inline = inline
        return dd
    pos, kw = kv(split_operands(ops))
    if "DUMMY" in pos:
        dd.dummy = True
    for k, v in kw.items():
        if k in ("DSN", "DSNAME"):
            dd.dsn = v
        elif k == "DISP":
            t = tuple_of(v) if v.startswith("(") else [v]
            t = [x or "" for x in t] + ["", "", ""]
            st = t[0] or "NEW"
            normal = t[1] or ("DELETE" if st == "NEW" else "KEEP")
            abn = t[2] or normal
            dd.disp = (st, normal, abn)
        elif k == "SYSOUT":
            dd.sysout = v
        elif k == "DCB":
            for d in tuple_of(v):
                if "=" in d:
                    a, b = d.split("=", 1)
                    if a == "LRECL": dd.lrecl = int(b)
                    if a == "RECFM": dd.recfm = b
        elif k == "LRECL":
            dd.lrecl = int(v)
        elif k == "RECFM":
            dd.recfm = v
        else:
            dd.params[k] = v
    if dd.dsn and "DISP" not in kw:
        dd.disp = ("NEW", "DELETE", "DELETE") if dd.dsn.startswith("&&") else ("SHR", "KEEP", "KEEP")
    return dd


class JclLibrary:
    def __init__(self, job_dirs: list[Path], proc_dirs: list[Path]):
        self.job_dirs = [Path(p) for p in job_dirs]
        self.proc_dirs = [Path(p) for p in proc_dirs]

    def _find(self, dirs, name, exts):
        for d in dirs:
            for e in exts:
                p = d / f"{name}{e}"
                if p.exists():
                    return p
        return None

    def job_path(self, name: str) -> Path:
        p = self._find(self.job_dirs, name, (".jcl", ""))
        if not p:
            raise JclError(f"JOB {name} NOT FOUND IN {self.job_dirs}")
        return p

    def proc_lines(self, name: str) -> list[str]:
        p = self._find(self.proc_dirs, name, (".prc", ".proc", ""))
        if not p:
            raise JclError(f"IEFC612I PROCEDURE {name} WAS NOT FOUND")
        return p.read_text().splitlines()

    # ------------------------------------------------------------------
    def parse_job(self, name: str, overrides: dict | None = None) -> Job:
        return self.parse_text(self.job_path(name).read_text(), overrides)

    def parse_text(self, text: str, overrides: dict | None = None) -> Job:
        lines = text.splitlines()
        job = None
        sym: dict = {}
        instream: dict[str, list[str]] = {}
        cur_proc = None
        last_step: Step | None = None
        last_dd: tuple | None = None
        pending_overrides: list = []
        for name, op, ops, inline in statements(lines):
            if cur_proc is not None:
                if op == "PEND":
                    cur_proc = None
                else:
                    instream[cur_proc].append(self._reconstruct(name, op, ops, inline))
                continue
            if op == "JOB":
                pos, kw = kv(split_operands(ops))
                job = Job(name=name, accounting=pos[0] if pos else "", params=kw)
                continue
            if job is None:
                raise JclError("FIRST STATEMENT MUST BE A JOB CARD")
            if op == "SET":
                for k, v in kv(split_operands(ops))[1].items():
                    sym[k] = unquote(v)
                continue
            if overrides:
                sym.update(overrides)
            if op == "JCLLIB":
                for d in tuple_of(kv(split_operands(ops))[1].get("ORDER", "")):
                    self.proc_dirs.insert(0, Path(unquote(d)))
                continue
            if op == "PROC":
                cur_proc = name
                instream[name] = [f"//{name} PROC {ops}"]
                continue
            if op == "EXEC":
                ops = substitute(ops, sym)
                pos, kw = kv(split_operands(ops))
                if "PGM" in kw:
                    st = Step(name=name, pgm=kw["PGM"], parm=unquote(kw.get("PARM", "")),
                              cond=self._cond(kw.get("COND")))
                    job.steps.append(st)
                    last_step = st
                else:
                    pname = kw.pop("PROC", None) or pos[0]
                    plines = instream.get(pname) or self.proc_lines(pname)
                    psteps = self._expand_proc(pname, plines, kw, sym, outer=name)
                    job.steps.extend(psteps)
                    last_step = None
                    pending_overrides.append(name)
                last_dd = None
                continue
            if op == "DD":
                ops2 = substitute(ops, sym)
                if "." in name:            # stepname.procstep.ddname override
                    pstep, ddn = name.split(".", 1)
                    target = [s for s in job.steps if s.name == pstep and s.procstep == pending_overrides[-1]] \
                        if pending_overrides else []
                    if not target:
                        raise JclError(f"IEF686I OVERRIDE {name} DOES NOT MATCH A PROC STEP")
                    dd = parse_dd(ddn, ops2, inline)
                    target[0].dds[ddn] = [dd]
                    last_dd = (target[0], ddn)
                    continue
                if name:
                    if last_step is None:
                        raise JclError(f"DD {name} OUTSIDE A STEP")
                    last_step.dds[name] = [parse_dd(name, ops2, inline)]
                    last_dd = (last_step, name)
                else:
                    if not last_dd:
                        raise JclError("CONCATENATED DD WITHOUT A PRECEDING DD")
                    st, ddn = last_dd
                    st.dds[ddn].append(parse_dd(ddn, ops2, inline))
                continue
            if op in ("IF", "ENDIF", "ELSE", "INCLUDE", "OUTPUT"):
                raise JclError(f"STATEMENT {op} NOT SUPPORTED BY WCRT (USE COND=)")
            raise JclError(f"UNKNOWN JCL OPERATION {op}")
        if job is None:
            raise JclError("NO JOB CARD")
        return job

    @staticmethod
    def _reconstruct(name, op, ops, inline):
        s = f"//{name} {op} {ops}"
        if inline is not None:
            s += "\n" + "\n".join(inline) + "\n/*"
        return s

    @staticmethod
    def _cond(v):
        if not v:
            return None
        if v in ("EVEN", "ONLY"):
            return v
        t = tuple_of(v)
        if t and t[0].startswith("("):
            return [tuple_of(x) for x in t]
        return [t]

    def _expand_proc(self, pname, plines, actual: dict, sym: dict, outer: str) -> list[Step]:
        text = "\n".join(plines)
        lines = text.splitlines()
        defaults: dict = {}
        steps: list[Step] = []
        last = None
        last_dd = None
        cond_override = actual.pop("COND", None)
        parm_override = {k.split(".", 1)[1]: v for k, v in list(actual.items()) if k.startswith("PARM.")}
        for k in list(actual):
            if k.startswith("PARM."):
                actual.pop(k)
        for name, op, ops, inline in statements(lines):
            if op == "PROC":
                for k, v in kv(split_operands(ops))[1].items():
                    defaults[k] = unquote(v)
                continue
            if op == "PEND":
                continue
            local = dict(sym)
            local.update(defaults)
            local.update({k: unquote(v) for k, v in actual.items()})
            ops = substitute(ops, local)
            if inline is not None:
                inline = [substitute(x, local) for x in inline]
            if op == "EXEC":
                pos, kw = kv(split_operands(ops))
                if "PGM" not in kw:
                    raise JclError("NESTED PROCEDURES ARE NOT USED IN WEALTHCORE")
                parm = unquote(parm_override.get(name, kw.get("PARM", "")))
                st = Step(name=name, pgm=kw["PGM"], parm=parm,
                          cond=self._cond(cond_override or kw.get("COND")), procstep=outer, proc=pname)
                steps.append(st)
                last = st
            elif op == "DD":
                if name:
                    last.dds[name] = [parse_dd(name, ops, inline)]
                    last_dd = name
                else:
                    last.dds[last_dd].append(parse_dd(last_dd, ops, inline))
            else:
                raise JclError(f"{op} NOT ALLOWED IN A PROCEDURE")
        return steps
