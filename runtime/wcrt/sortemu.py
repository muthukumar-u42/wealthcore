"""DFSORT emulation for fixed-length records (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Control statements: SORT FIELDS=(p,l,f,A|D,...) or SORT FIELDS=COPY,
INCLUDE/OMIT COND=(p,l,f,op,constant[,AND|OR,...]) with CH/ZD/PD/BI
formats and C'..', X'..' or numeric constants, SUM FIELDS=NONE,
OUTREC FIELDS=(p,l,...,nX,C'..') and OPTION EQUALS (always stable here).
"""
from __future__ import annotations
import re
from decimal import Decimal
from .copybook import unpack_decimal, unzone
from .jcl import split_operands


class SortError(Exception):
    pass


def _val(rec: bytes, p: int, l: int, f: str):
    b = rec[p - 1:p - 1 + l]
    if f == "CH":
        return b
    if f == "ZD":
        return unzone(b, 0, True)
    if f == "PD":
        return unpack_decimal(b, 0)
    if f in ("BI", "FI"):
        return int.from_bytes(b, "big", signed=(f == "FI"))
    raise SortError(f"ICE114A FORMAT {f} NOT SUPPORTED")


def _const(c: str, f: str):
    if c.startswith("C'"):
        return c[2:-1].encode()
    if c.startswith("X'"):
        return bytes.fromhex(c[2:-1])
    return Decimal(c) if f != "CH" else c.encode()


def parse_control(text: str) -> dict:
    # join continuation lines (a statement continues when the line ends with ,)
    stmts, cur = [], ""
    for line in text.splitlines():
        line = line[:71].rstrip()
        if not line.strip() or line.lstrip().startswith("*"):
            continue
        cur += line.strip()
        if not cur.endswith(","):
            stmts.append(cur); cur = ""
    if cur:
        stmts.append(cur)
    ctl = {"sort": None, "include": None, "omit": None, "sum_none": False, "outrec": None, "copy": False}
    for s in stmts:
        verb, _, rest = s.partition(" ")
        rest = rest.strip()
        if verb == "SORT" or verb == "MERGE":
            m = re.match(r"FIELDS=\((.*)\)", rest)
            if rest.startswith("FIELDS=COPY"):
                ctl["copy"] = True
            elif m:
                ops = split_operands(m.group(1))
                keys = []
                if len(ops) % 4 == 3 or "FORMAT" in m.group(1):
                    raise SortError("ICE007A USE p,l,f,o QUADRUPLES")
                for i in range(0, len(ops), 4):
                    keys.append((int(ops[i]), int(ops[i + 1]), ops[i + 2], ops[i + 3]))
                ctl["sort"] = keys
        elif verb in ("INCLUDE", "OMIT"):
            m = re.match(r"COND=\((.*)\)$", rest)
            ops = split_operands(m.group(1))
            conds, joins = [], []
            i = 0
            while i < len(ops):
                if ops[i] in ("AND", "OR", "&", "|"):
                    joins.append("AND" if ops[i] in ("AND", "&") else "OR"); i += 1; continue
                p, l, f, op, c = ops[i:i + 5]
                conds.append((int(p), int(l), f, op, _const(c, f))); i += 5
            ctl[verb.lower()] = (conds, joins)
        elif verb == "SUM":
            if "NONE" in rest:
                ctl["sum_none"] = True
            else:
                raise SortError("ICE SUM FIELDS ONLY NONE SUPPORTED")
        elif verb in ("OUTREC", "OUTFIL"):
            m = re.match(r"(?:FIELDS|BUILD)=\((.*)\)", rest)
            ctl["outrec"] = split_operands(m.group(1))
        elif verb in ("OPTION", "RECORD", "END"):
            continue
        else:
            raise SortError(f"ICE005A STATEMENT {verb} NOT SUPPORTED")
    return ctl


def _test(rec, cond) -> bool:
    conds, joins = cond
    res = None
    for i, (p, l, f, op, c) in enumerate(conds):
        v = _val(rec, p, l, f)
        r = {"EQ": v == c, "NE": v != c, "GT": v > c, "GE": v >= c, "LT": v < c, "LE": v <= c}[op]
        if res is None:
            res = r
        elif joins[i - 1] == "AND":
            res = res and r
        else:
            res = res or r
    return bool(res)


def run_sort(records: list[bytes], control: str) -> tuple[list[bytes], list[str]]:
    ctl = parse_control(control)
    msgs = [f"ICE143I 0 RECORDS IN {len(records)}"]
    recs = records
    if ctl["include"]:
        recs = [r for r in recs if _test(r, ctl["include"])]
    if ctl["omit"]:
        recs = [r for r in recs if not _test(r, ctl["omit"])]
    if ctl["sort"]:
        for p, l, f, o in reversed(ctl["sort"]):
            recs = sorted(recs, key=lambda r: _val(r, p, l, f), reverse=(o == "D"))
        if ctl["sum_none"]:
            seen, out = set(), []
            for r in recs:
                k = tuple(r[p - 1:p - 1 + l] for p, l, _, _ in ctl["sort"])
                if k not in seen:
                    seen.add(k); out.append(r)
            recs = out
    if ctl["outrec"]:
        out = []
        for r in recs:
            ops, nr, i = ctl["outrec"], b"", 0
            while i < len(ops):
                o = ops[i]
                if re.match(r"^\d+X$", o):
                    nr += b" " * int(o[:-1]); i += 1
                elif o.startswith("C'"):
                    nr += o[2:-1].encode(); i += 1
                else:
                    p, l = int(ops[i]), int(ops[i + 1]); nr += r[p - 1:p - 1 + l]; i += 2
            out.append(nr)
        recs = out
    msgs.append(f"ICE054I 0 RECORDS - IN: {len(records)}, OUT: {len(recs)}")
    return recs, msgs
