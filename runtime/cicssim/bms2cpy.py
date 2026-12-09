#!/usr/bin/env python3
"""bms2cpy - BMS mapset macros -> symbolic map copybook + JSON screen definition.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

  bms2cpy.py mainframe/bms/ORDM0100.bms ...   (or: bms2cpy.py all)
writes mainframe/copybooks/<MAPSET>.cpy (same layout as the BMS assembler's
COBOL symbolic map, TIOAPFX=YES: 12-byte prefix; per named field L (S9(4)
COMP), F/A, I; output map O REDEFINES I with FILLER X(3) + O) and
bin/maps/<MAPSET>.json, which the wc-cicssim driver uses to paint the 24x80
screen and to move data between the screen and the symbolic map.

Supported: DFHMSD (TYPE=FINAL ends), DFHMDI SIZE/LINE/COLUMN, DFHMDF POS,
LENGTH, ATTRB (ASKIP PROT UNPROT NUM BRT NORM DRK IC FSET), INITIAL (quoted,
'' = '), PICIN, PICOUT, OCCURS (repeated fields consecutive in the buffer, so
LENGTH=79 at column 1 gives one field per line). POS is the attribute byte;
data starts one column to the right, as on a real 3270.
"""
from __future__ import annotations
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BMS = ROOT / "mainframe/bms"
CPY = ROOT / "mainframe/copybooks"
OUT = ROOT / "bin/maps"


def statements(text: str):
    """Yield (label, op, operands) with column-72 continuation joined.
    Assembler rules: a statement is coded through column 71; a non-blank
    column 72 continues it on the next line from column 16. A quoted
    literal that is open at column 71 continues verbatim (spaces count)."""
    cur = None
    for raw in text.splitlines():
        if cur is None and (not raw.strip() or raw.startswith("*")):
            continue
        cont = len(raw) > 71 and raw[71] not in " "
        if cur is None:
            line = raw[:71]
            label = line[:9].strip() if not line.startswith(" ") else ""
            rest = line[len(label):].strip() if label else line.strip()
            op, _, opnds = rest.partition(" ")
            cur = [label, op, opnds.lstrip()]
            if not (cont and cur[2].count("'") % 2):
                cur[2] = cur[2].rstrip()
            elif len(line) < 71:
                cur[2] += " " * (71 - len(line))
        else:
            seg = raw[15:71].ljust(56)
            cur[2] += seg if cur[2].count("'") % 2 else seg.lstrip()
            if not (cont and cur[2].count("'") % 2):
                cur[2] = cur[2].rstrip()
        if not cont:
            yield tuple(cur)
            cur = None
    if cur:
        yield tuple(cur)


def split_operands(s: str) -> dict:
    out, depth, q, tok = {}, 0, False, ""
    parts = []
    i = 0
    while i < len(s):
        ch = s[i]
        if ch == "'":
            if q and i + 1 < len(s) and s[i + 1] == "'":
                tok += "''"
                i += 2
                continue
            q = not q
        elif not q and ch == "(":
            depth += 1
        elif not q and ch == ")":
            depth -= 1
        elif not q and depth == 0 and ch == ",":
            parts.append(tok)
            tok = ""
            i += 1
            continue
        elif not q and depth == 0 and ch == " ":
            break                       # remarks after the operands
        tok += ch
        i += 1
    if tok:
        parts.append(tok)
    for p in parts:
        k, _, v = p.partition("=")
        out[k.strip().upper()] = v.strip()
    return out


def unq(v: str) -> str:
    v = v.strip()
    if v.startswith("'") and v.endswith("'"):
        return v[1:-1].replace("''", "'")
    return v


def tup(v: str) -> list:
    v = v.strip()
    if v.startswith("("):
        v = v[1:-1]
    return [x.strip() for x in v.split(",") if x.strip()]


def pic_len(pic: str) -> int:
    n = 0
    for m in re.finditer(r"([A-Z9Z,.\-+/*$BV0])(\((\d+)\))?", pic.upper()):
        if m.group(1) == "V":
            continue
        n += int(m.group(3)) if m.group(3) else 1
    return n


def parse(path: Path) -> dict:
    ms = {"mapset": None, "source": path.name, "maps": {}}
    cur = None
    for label, op, opnds in statements(path.read_text()):
        o = split_operands(opnds) if opnds else {}
        if op == "DFHMSD":
            if o.get("TYPE") == "FINAL":
                break
            ms["mapset"] = label
            ms["ctrl"] = tup(o.get("CTRL", ""))
        elif op == "DFHMDI":
            size = [int(x) for x in tup(o.get("SIZE", "(24,80)"))]
            cur = {"name": label, "size": size, "line": int(o.get("LINE", 1)),
                   "column": int(o.get("COLUMN", 1)), "fields": []}
            ms["maps"][label] = cur
        elif op == "DFHMDF":
            if cur is None:
                raise SystemExit(f"{path.name}: DFHMDF before DFHMDI")
            r, c = [int(x) for x in tup(o["POS"])]
            ln = int(o.get("LENGTH", 1))
            attrb = [a.upper() for a in tup(o.get("ATTRB", "(ASKIP,NORM)"))]
            f = {"name": label or None, "row": r, "col": c, "len": ln, "attrb": attrb,
                 "initial": unq(o["INITIAL"]) if "INITIAL" in o else "",
                 "occurs": int(o.get("OCCURS", 1))}
            for k in ("PICIN", "PICOUT"):
                if k in o:
                    f[k.lower()] = unq(o[k])
                    if pic_len(f[k.lower()]) != ln:
                        raise SystemExit(f"{path.name}: {label} {k} {f[k.lower()]} != LENGTH {ln}")
            if len(f["initial"]) > ln:
                raise SystemExit(f"{path.name}: INITIAL longer than LENGTH at POS=({r},{c})")
            cur["fields"].append(f)
    if not ms["mapset"]:
        raise SystemExit(f"{path.name}: no DFHMSD")
    for m in ms["maps"].values():
        off = 12
        for f in m["fields"]:
            if not f["name"]:
                continue
            if len(f["name"]) > 7:
                raise SystemExit(f"{path.name}: field name {f['name']} longer than 7")
            f["off"] = off                  # L at off, F/A at off+2, I/O at off+3
            off += (3 + f["len"]) * f["occurs"]
        m["symlen"] = off
    return ms


def cobol(ms: dict) -> str:
    L = ["      *" + "=" * 64 + "*",
         f"      * {(ms['mapset'] + ' - BMS SYMBOLIC MAP (GENERATED BY BMS2CPY FROM'):<63}*",
         f"      * {('MAINFRAME/BMS/' + ms['source'] + '). DO NOT EDIT.'):<63}*",
         "      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.",
         "      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.",
         "      *" + "=" * 64 + "*"]
    for m in ms["maps"].values():
        n = m["name"]
        L.append(f"       01  {n}I.")
        L.append("           02  FILLER                   PIC X(12).")
        for f in m["fields"]:
            if not f["name"]:
                continue
            fn, pin = f["name"], f.get("picin", f"X({f['len']})")
            if f["occurs"] > 1:
                L.append(f"           02  {fn}D OCCURS {f['occurs']} TIMES.")
                L += [f"               03  {fn}L{' ' * (18 - len(fn))}PIC S9(4) COMP.",
                      f"               03  {fn}F{' ' * (18 - len(fn))}PIC X.",
                      f"               03  {fn}I{' ' * (18 - len(fn))}PIC {pin}."]
            else:
                L += [f"           02  {fn}L{' ' * (22 - len(fn))}PIC S9(4) COMP.",
                      f"           02  {fn}F{' ' * (22 - len(fn))}PIC X.",
                      f"           02  FILLER REDEFINES {fn}F.",
                      f"               03  {fn}A{' ' * (18 - len(fn))}PIC X.",
                      f"           02  {fn}I{' ' * (22 - len(fn))}PIC {pin}."]
        L.append(f"       01  {n}O REDEFINES {n}I.")
        L.append("           02  FILLER                   PIC X(12).")
        for f in m["fields"]:
            if not f["name"]:
                continue
            fn, pout = f["name"], f.get("picout", f"X({f['len']})")
            if f["occurs"] > 1:
                L.append(f"           02  {fn}G OCCURS {f['occurs']} TIMES.")
                L += ["               03  FILLER                   PIC X(2).",
                      f"               03  {fn}C{' ' * (18 - len(fn))}PIC X.",
                      f"               03  {fn}O{' ' * (18 - len(fn))}PIC {pout}."]
            else:
                L += ["           02  FILLER                   PIC X(2).",
                      f"           02  {fn}C{' ' * (22 - len(fn))}PIC X.",
                      f"           02  {fn}O{' ' * (22 - len(fn))}PIC {pout}."]
    for ln in L:
        if len(ln) > 72:
            raise SystemExit(f"generated line too long: {ln}")
    return "\n".join(L) + "\n"


def build(path: Path) -> str:
    ms = parse(path)
    (CPY / f"{ms['mapset']}.cpy").write_text(cobol(ms))
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{ms['mapset']}.json").write_text(json.dumps(ms, indent=1))
    return ms["mapset"]


def main(args):
    paths = sorted(BMS.glob("*.bms")) if not args or args == ["all"] else [Path(a) for a in args]
    for p in paths:
        print(f"BMS  {p.name} -> {build(p)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
