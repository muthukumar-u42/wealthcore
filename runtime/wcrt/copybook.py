"""COBOL copybook parser and fixed-record codec (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Supports PIC X / 9 / S9 with V, USAGE DISPLAY, COMP/BINARY/COMP-4/COMP-5
(big-endian, IBM sizes), COMP-3/PACKED-DECIMAL, OCCURS n (fixed), FILLER,
REDEFINES (kept as an alternative view, not encoded), and 88-levels (ignored).
Signed DISPLAY uses the GnuCOBOL ASCII trailing-overpunch convention.
Used by: seed generators, DSNUTILB LOAD emulation, golden assertions,
REC extract comparison and the Java mapper generator (shared grammar).
"""
from __future__ import annotations
import re
from dataclasses import dataclass, field
from decimal import Decimal
from pathlib import Path
from typing import Any

_PIC_RE = re.compile(r"PIC(?:TURE)?\s+(?:IS\s+)?(\S+)", re.I)
_OCC_RE = re.compile(r"OCCURS\s+(\d+)(?:\s+TIMES)?", re.I)
_RED_RE = re.compile(r"REDEFINES\s+(\S+)", re.I)


@dataclass
class Field:
    level: int
    name: str
    pic: str | None = None
    usage: str = "DISPLAY"
    occurs: int = 1
    redefines: str | None = None
    children: list["Field"] = field(default_factory=list)
    offset: int = 0          # 0-based, of occurrence 1
    length: int = 0          # one occurrence
    # derived for elementary items
    kind: str = ""           # X, 9
    signed: bool = False
    digits: int = 0
    scale: int = 0
    sign_sep: str | None = None   # 'L' or 'T' for SIGN ... SEPARATE

    @property
    def is_group(self) -> bool:
        return self.pic is None

    def walk(self, prefix_off: int = 0):
        for c in self.children:
            yield c
            yield from c.walk()


def _expand_pic(pic: str) -> str:
    return re.sub(r"(.)\((\d+)\)", lambda m: m.group(1) * int(m.group(2)), pic.upper())


def _analyse_pic(f: Field) -> None:
    p = _expand_pic(f.pic.rstrip("."))
    f.signed = p.startswith("S")
    p = p.lstrip("S")
    if "X" in p or "A" in p:
        f.kind, f.digits, f.scale = "X", len(p), 0
    else:
        f.kind = "9"
        ip, _, dp = p.partition("V")
        f.digits = ip.count("9") + dp.count("9")
        f.scale = dp.count("9")
    u = f.usage
    if f.kind == "X":
        f.length = f.digits
    elif u in ("COMP-3", "PACKED-DECIMAL"):
        f.length = f.digits // 2 + 1
    elif u in ("COMP", "BINARY", "COMP-4", "COMP-5"):
        f.length = 2 if f.digits <= 4 else 4 if f.digits <= 9 else 8
    else:
        f.length = f.digits + (1 if f.sign_sep else 0)


def _statements(text: str) -> list[str]:
    buf, out = [], []
    for raw in text.splitlines():
        line = raw.rstrip("\n")
        if len(line) >= 7 and line[6] in "*/":
            continue
        body = line[7:72] if len(line) > 7 else ""
        if "*>" in body:
            body = body.split("*>")[0]
        if not body.strip():
            continue
        buf.append(body.strip())
        if body.strip().endswith("."):
            out.append(" ".join(buf)[:-1])
            buf = []
    if buf:
        out.append(" ".join(buf))
    return out


class Copybook:
    def __init__(self, root: Field):
        self.root = root
        self.index: dict[str, Field] = {}
        self.stride: dict[str, int] = {}
        def mark(f, stride):
            for c in f.children:
                st = c.length if c.occurs > 1 else stride
                if c.name not in self.index:
                    self.index[c.name] = c
                    self.stride[c.name] = st
                mark(c, st)
        mark(root, 0)
        self.index[root.name] = root

    # ---------------------------------------------------------------- parse
    @classmethod
    def parse(cls, text: str, replacing: dict[str, str] | None = None) -> "Copybook":
        if replacing:
            for a, b in replacing.items():
                text = text.replace(a, b)
        stack: list[Field] = []
        roots: list[Field] = []
        for st in _statements(text):
            toks = st.split()
            if not toks or not toks[0].isdigit():
                continue
            lvl = int(toks[0])
            if lvl == 88 or lvl == 66:
                continue
            name = toks[1] if len(toks) > 1 else "FILLER"
            if name.upper() in ("PIC", "PICTURE", "OCCURS", "COMP", "COMP-3"):
                name = "FILLER"
            f = Field(lvl, name.upper())
            m = _PIC_RE.search(st)
            if m:
                f.pic = m.group(1)
            if re.search(r"\b(COMP-3|PACKED-DECIMAL)\b", st, re.I):
                f.usage = "COMP-3"
            elif re.search(r"\b(COMP-5|COMP-4|COMP|BINARY)\b", st, re.I):
                f.usage = "COMP"
            ms = re.search(r"SIGN\s+(?:IS\s+)?(LEADING|TRAILING)\s+SEPARATE", st, re.I)
            if ms:
                f.sign_sep = ms.group(1)[0].upper()
            m = _OCC_RE.search(st)
            if m:
                f.occurs = int(m.group(1))
            m = _RED_RE.search(st)
            if m:
                f.redefines = m.group(1).upper()
            if lvl == 1 or lvl == 77 or not stack:
                roots.append(f)
                stack = [f]
                continue
            while stack and stack[-1].level >= lvl:
                stack.pop()
            stack[-1].children.append(f)
            stack.append(f)
        if len(roots) == 1:
            root = roots[0]
        else:
            root = Field(1, "RECORD", children=roots)
        cls._layout(root, 0)
        return cls(root)

    @classmethod
    def _layout(cls, f: Field, off: int) -> int:
        f.offset = off
        if not f.is_group:
            _analyse_pic(f)
            return f.length * f.occurs
        pos = off
        last_off = {}
        for c in f.children:
            if c.redefines:
                base = next((x for x in f.children if x.name == c.redefines), None)
                cls._layout(c, base.offset if base else pos)
                continue
            last_off[c.name] = pos
            pos += cls._layout(c, pos)
        f.length = pos - off
        return f.length * f.occurs

    @classmethod
    def load(cls, path: str | Path, replacing=None) -> "Copybook":
        return cls.parse(Path(path).read_text(), replacing)

    @property
    def lrecl(self) -> int:
        return self.root.length

    def field(self, name: str) -> Field:
        return self.index[name.upper()]

    def flat(self):
        """Yield (name, field) for elementary items (occurrence 1 offsets)."""
        for f in self.root.walk():
            if not f.is_group:
                yield f.name, f

    # ---------------------------------------------------------------- codec
    @staticmethod
    def decode_elem(f: Field, b: bytes) -> Any:
        if f.kind == "X":
            return b.decode("latin-1")
        if f.usage == "COMP-3":
            return unpack_decimal(b, f.scale)
        if f.usage == "COMP":
            v = int.from_bytes(b, "big", signed=True)
            return Decimal(v).scaleb(-f.scale) if f.scale else v
        if f.sign_sep:
            sg, body = (b[:1], b[1:]) if f.sign_sep == "L" else (b[-1:], b[:-1])
            v = unzone(body, f.scale, False)
            return -v if sg == b"-" else v
        return unzone(b, f.scale, f.signed)

    @staticmethod
    def encode_elem(f: Field, v: Any) -> bytes:
        if f.kind == "X":
            s = "" if v is None else str(v)
            return s.encode("latin-1")[: f.length].ljust(f.length, b" ")
        v = Decimal(0) if v in (None, "") else Decimal(str(v))
        if f.usage == "COMP-3":
            return pack_decimal(v, f.digits, f.scale, signed=f.signed)
        if f.usage == "COMP":
            iv = int(v.scaleb(f.scale))
            return iv.to_bytes(f.length, "big", signed=True)
        if f.sign_sep:
            body = zone(abs(v), f.digits, f.scale, False)
            sg = b"-" if v < 0 else b"+"
            return sg + body if f.sign_sep == "L" else body + sg
        return zone(v, f.digits, f.scale, f.signed)

    def _dec(self, f: Field, rec: bytes, base: int):
        def one(o):
            if f.is_group:
                d = {}
                for c in f.children:
                    if c.redefines:
                        continue
                    d[c.name] = self._dec(c, rec, o + (c.offset - f.offset))
                return d
            return self.decode_elem(f, rec[o:o + f.length])
        if f.occurs > 1:
            return [one(base + i * f.length) for i in range(f.occurs)]
        return one(base)

    def decode(self, rec: bytes) -> dict:
        return self._dec(self.root, rec, 0)

    def _occ_off(self, name: str, occ: int) -> tuple[Field, int]:
        f = self.field(name)
        return f, f.offset + (occ - 1) * self.stride.get(f.name, f.length)

    def get(self, rec: bytes, name: str, occ: int = 1):
        f, o = self._occ_off(name, occ)
        return self.decode_elem(f, rec[o:o + f.length])

    def put(self, rec: bytearray, name: str, value, occ: int = 1) -> None:
        f, o = self._occ_off(name, occ)
        rec[o:o + f.length] = self.encode_elem(f, value)

    def new(self, values: dict | None = None) -> bytearray:
        """Blank record: X fields = spaces, numeric = zero; then apply values."""
        rec = bytearray(b" " * self.lrecl)
        for _, f in self.flat():
            for i in range(f.occurs if True else 1):
                pass
        for f in self.root.walk():
            if f.is_group:
                continue
            # number of occurrences of all containing groups
            for o in _occ_offsets(self.root, f):
                rec[o:o + f.length] = self.encode_elem(f, None)
        for k, v in (values or {}).items():
            if isinstance(v, (list, tuple)):
                for i, x in enumerate(v, 1):
                    self.put(rec, k, x, i)
            else:
                self.put(rec, k, v)
        return rec


def _occ_offsets(root: Field, target: Field) -> list[int]:
    path = []
    def find(f, trail):
        if f is target:
            path.extend(trail + [f]); return True
        return any(find(c, trail + [f]) for c in f.children)
    find(root, [])
    offs = [target.offset]
    for anc in path[:-1] + [target]:
        if anc.occurs > 1:
            offs = [o + i * anc.length for o in offs for i in range(anc.occurs)]
    return offs


# ------------------------------------------------------------- numeric codecs
def pack_decimal(v: Decimal, digits: int, scale: int, signed: bool = True) -> bytes:
    iv = int((v.scaleb(scale)).to_integral_value())
    neg = iv < 0
    s = str(abs(iv)).rjust(digits, "0")[-digits:]
    if len(s) % 2 == 0:
        s = "0" + s
    nib = [int(c) for c in s] + [0xD if (neg and signed) else (0xC if signed else 0xF)]
    return bytes((nib[i] << 4) | nib[i + 1] for i in range(0, len(nib), 2))


def unpack_decimal(b: bytes, scale: int) -> Decimal:
    nib = []
    for x in b:
        nib += [x >> 4, x & 0xF]
    sign = nib.pop()
    digs = "".join(str(n) if n < 10 else "0" for n in nib) or "0"
    v = Decimal(int(digs)).scaleb(-scale)
    return -v if sign in (0xB, 0xD) else v


def zone(v: Decimal, digits: int, scale: int, signed: bool) -> bytes:
    iv = int(v.scaleb(scale).to_integral_value())
    s = str(abs(iv)).rjust(digits, "0")[-digits:]
    b = bytearray(s.encode())
    if signed and iv < 0:
        b[-1] = b[-1] - 0x30 + 0x70  # GnuCOBOL ASCII negative overpunch p..y
    return bytes(b)


def unzone(b: bytes, scale: int, signed: bool) -> Decimal:
    bb = bytearray(b)
    neg = False
    if bb and 0x70 <= bb[-1] <= 0x79:
        neg = True
        bb[-1] = bb[-1] - 0x70 + 0x30
    s = bb.decode("latin-1").replace(" ", "0")
    try:
        v = Decimal(int(s)).scaleb(-scale) if s.strip("0") else Decimal(0).scaleb(-scale)
    except ValueError:
        return Decimal(0)
    return -v if neg else v


def find_copybook(name: str, dirs: list[Path]) -> Path:
    for d in dirs:
        for ext in (".cpy", ".CPY", ""):
            p = Path(d) / f"{name}{ext}"
            if p.exists():
                return p
    raise FileNotFoundError(name)
