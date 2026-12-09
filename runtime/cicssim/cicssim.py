#!/usr/bin/env python3
"""wc-cicssim - pseudo-conversational CICS/BMS simulator (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Programs are translated by cicstran.py and compiled by wcbuild.py to
bin/<PGM>.so; BMS mapsets by bms2cpy.py to bin/maps/<MAPSET>.json. The
driver loads libcob in-process, registers itself behind bin/WCCICS.so and
runs one task per terminal interaction:

  task = PCT[transid] program, called with (DFHEIBLK, COMMAREA)
  XCTL       -> the next program runs in the same task with the new COMMAREA
  LINK       -> the program is CALLed and control comes back (LINKRET)
  RETURN TRANSID(t) COMMAREA(c) -> pseudo-conversation: the next AID key on
                this terminal starts t with c (EIBCALEN = len(c))
  RETURN     -> task and conversation end
Screens are 24x80: field attribute byte at POS, data from POS+1; protected /
unprotected / numeric / bright / dark / IC / FSET (MDT) honoured; RECEIVE MAP
returns only modified fields (L = data length, else L = 0 and low-values),
MAPFAIL (36) when nothing was modified.

Usage:
  cicssim.py term [--user U]            text terminal (stdin commands):
      /TRAN          start a transaction        NAME=value  key a field
      @ENTER @CLEAR @PF1..@PF12                 ?  show screen  .quit
Python API (tests): Region().terminal(user) -> start(), key(), press(),
screen(), field(), message().
"""
from __future__ import annotations
import ctypes, datetime as dt, json, os, struct, sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[2]
BIN = ROOT / "bin"
PCT = Path(__file__).with_name("pct.yaml")

AIDS = {"ENTER": "'", "CLEAR": "_", "PA1": "%", "PA2": ">", "PA3": ",",
        **{f"PF{i}": c for i, c in enumerate("123456789:#@", 1)}}
PROT_ATTR = set("-/0189Y Z%_@'=\"".replace(" ", ""))
BRT_ATTR = set("HIYZ89")
DARK_ATTR = set("<(%@'\"")
MDT_ATTR = set("ABIJZ19(_/\"")
RESP = {"NORMAL": 0, "ITEMERR": 26, "PGMIDERR": 27, "MAPFAIL": 36, "QIDERR": 44, "INVREQ": 16,
        "LENGERR": 22}
# DFHEIBLK offsets (mainframe/copybooks/DFHEIBLK.cpy)
EIB_LEN, EIB_TIME, EIB_DATE, EIB_TRNID, EIB_TASKN, EIB_TRMID = 75, 0, 4, 8, 12, 16
EIB_CPOSN, EIB_CALEN, EIB_AID, EIB_FN, EIB_RESP, EIB_RESP2, EIB_USRID = 22, 24, 26, 27, 59, 63, 67
CA_MAX = 32763


class Abend(Exception):
    def __init__(self, code, msg=""):
        super().__init__(f"{code} {msg}".strip())
        self.code = code


def comp3(n: int, nbytes: int) -> bytes:
    s = str(abs(n)).rjust(nbytes * 2 - 1, "0") + ("C" if n >= 0 else "D")
    return bytes.fromhex(s)


def attr_flags(attrb: list[str]) -> dict:
    return {"prot": "ASKIP" in attrb or "PROT" in attrb, "num": "NUM" in attrb,
            "brt": "BRT" in attrb, "dark": "DRK" in attrb, "ic": "IC" in attrb,
            "fset": "FSET" in attrb}


class Field:
    def __init__(self, d: dict, idx: int | None = None):
        self.name = d["name"] if idx is None else f"{d['name']}({idx + 1})"
        self.base = d["name"]
        self.len = d["len"]
        k = 0 if idx is None else idx
        buf = (d["row"] - 1) * 80 + (d["col"] - 1) + k * (d["len"] + 1)
        self.row, self.col = buf // 80 + 1, buf % 80 + 1
        self.flags0 = attr_flags(d["attrb"])
        self.initial = d.get("initial", "") if idx in (None, 0) else ""
        self.off = None if d.get("off") is None else d["off"] + k * (3 + d["len"])
        self.reset()

    def reset(self):
        self.flags = dict(self.flags0)
        self.value = self.initial.ljust(self.len)[:self.len]
        self.mdt = self.flags["fset"]

    def set_attr(self, a: str):
        self.flags["prot"] = a in PROT_ATTR or a == "0"
        self.flags["brt"] = a in BRT_ATTR
        self.flags["dark"] = a in DARK_ATTR
        self.mdt = a in MDT_ATTR


class Screen:
    def __init__(self):
        self.mapset = self.map = None
        self.fields: list[Field] = []
        self.text: list[str] | None = [" " * 80 for _ in range(24)]
        self.cursor = 0

    def load(self, mapdef: dict, mapset: str):
        self.mapset, self.map, self.text = mapset, mapdef["name"], None
        self.fields = []
        for d in mapdef["fields"]:
            occ = d.get("occurs", 1)
            self.fields += [Field(d)] if occ == 1 else [Field(d, i) for i in range(occ)]
        ic = [f for f in self.fields if f.flags["ic"]]
        self.cursor = ((ic[0].row - 1) * 80 + ic[0].col) if ic else 0

    def named(self):
        return [f for f in self.fields if f.off is not None]

    def render(self) -> list[str]:
        if self.text is not None:
            return list(self.text)
        grid = [[" "] * 80 for _ in range(24)]
        for f in self.fields:
            if f.flags["dark"]:
                continue
            p = (f.row - 1) * 80 + f.col           # attribute at POS, data after it
            for i, ch in enumerate(f.value):
                q = p + i
                if q < 24 * 80:
                    grid[q // 80][q % 80] = ch if " " <= ch <= "~" else " "
        return ["".join(r) for r in grid]


class Terminal:
    def __init__(self, region: "Region", user: str, termid: str):
        self.region, self.user, self.termid = region, user, termid
        self.screen = Screen()
        self.next_transid: str | None = None
        self.commarea = b""
        self.tsq: dict[str, list[bytes]] = {}
        self.log: list[str] = []

    # ---- operator actions ------------------------------------------------
    def start(self, transid: str) -> "Terminal":
        self.next_transid, self.commarea = None, b""
        self.region.run_task(self, transid.upper(), AIDS["ENTER"], b"")
        return self

    def key(self, name: str, value: str) -> "Terminal":
        f = self.field_obj(name)
        if f.flags["prot"]:
            raise ValueError(f"field {name} is protected")
        if f.flags["num"] and value.strip() and not value.strip().replace(".", "", 1).replace("-", "", 1).isdigit():
            raise ValueError(f"field {name} is numeric-only")
        f.value, f.mdt = value[:f.len].ljust(f.len), True
        return self

    def press(self, aid: str = "ENTER") -> "Terminal":
        aid = aid.upper()
        if self.next_transid is None:
            raise Abend("NOTR", "no transaction is waiting on this terminal (type /TRAN)")
        t, ca = self.next_transid, self.commarea
        self.next_transid, self.commarea = None, b""
        self.region.run_task(self, t, AIDS[aid], ca)
        return self

    # ---- inspection ------------------------------------------------------
    def field_obj(self, name: str) -> Field:
        for f in self.screen.fields:
            if f.name == name.upper():
                return f
        raise KeyError(f"no field {name} on map {self.screen.map}")

    def field(self, name: str) -> str:
        return self.field_obj(name).value.rstrip()

    def screen_text(self) -> str:
        return "\n".join(self.screen.render())

    def has(self, text: str) -> bool:
        return text in self.screen_text()


_EXIT = {"installed": False, "code": 0}


def _install_exit_guard(libcob):
    """libcob/GixSQL C teardown faults when it runs after CPython has
    finalised the ctypes objects it was driven through. Finish libcob
    (cob_tidy) from atexit, then leave with os._exit, keeping the exit status
    the script asked for: sys.exit(n) is recorded, an uncaught exception = 1."""
    if _EXIT["installed"]:
        return
    import atexit
    _EXIT["installed"] = True
    real_exit, real_hook = sys.exit, sys.excepthook

    def rec_exit(code=0):
        _EXIT["code"] = code if isinstance(code, int) else (0 if code is None else 1)
        if not isinstance(code, (int, type(None))):
            print(code, file=sys.stderr)
        real_exit(code)

    def rec_hook(*a):
        _EXIT["code"] = 1
        real_hook(*a)

    def leave():
        libcob.cob_tidy()
        sys.stdout.flush()
        sys.stderr.flush()
        os._exit(_EXIT["code"])

    sys.exit, sys.excepthook = rec_exit, rec_hook
    atexit.register(leave)


class Region:
    """One simulated CICS region: PCT, loaded modules, the WCCICS handler."""

    def __init__(self, now: dt.datetime | None = None):
        os.environ.setdefault("COB_LIBRARY_PATH", str(BIN))
        # SP modules CALLed from screens open their own connection (WCSPPROC)
        # and own their unit of work (COMMIT/ROLLBACK), as under spbridge:
        # without GIXSQL_AUTOCOMMIT=OFF their cursors fail (SQLCODE -10007)
        for k, v in (("DATASRC", "pgsql://localhost:5433/wealthcore"),
                     ("DATASRC_USR", "wcl"), ("DATASRC_PWD", "wcl"),
                     ("GIXSQL_AUTOCOMMIT", "OFF")):
            if not os.environ.get(k):
                os.environ[k] = v
        self.pct = yaml.safe_load(PCT.read_text())["transactions"]
        self.now = now
        self.libcob = ctypes.CDLL("libcob.so.4", mode=ctypes.RTLD_GLOBAL)
        self.libcob.cob_init(0, None)
        _install_exit_guard(self.libcob)
        self.shim = ctypes.CDLL(str(BIN / "WCCICS.so"), mode=ctypes.RTLD_GLOBAL)
        CB = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)
        self._cb = CB(self._handler)
        self.shim.wccics_register(self._cb)
        self.maps: dict[str, dict] = {}
        self.mods: dict[str, ctypes.CDLL] = {}
        self.taskn = 0
        self.term: Terminal | None = None
        self.terms = 0

    def terminal(self, user: str = "WCUSER01") -> Terminal:
        self.terms += 1
        return Terminal(self, user.upper()[:8], f"T{self.terms:03d}")

    def mapdef(self, mapset: str, mapname: str) -> dict:
        if mapset not in self.maps:
            p = BIN / "maps" / f"{mapset}.json"
            if not p.exists():
                raise Abend("APCT", f"mapset {mapset} not built (bms2cpy)")
            self.maps[mapset] = json.loads(p.read_text())
        try:
            return self.maps[mapset]["maps"][mapname]
        except KeyError:
            raise Abend("AEI9", f"map {mapname} not in mapset {mapset}") from None

    def module(self, pgm: str):
        if pgm not in self.mods:
            so = BIN / f"{pgm}.so"
            if not so.exists():
                return None
            self.mods[pgm] = ctypes.CDLL(str(so), mode=ctypes.RTLD_GLOBAL)
        return getattr(self.mods[pgm], pgm)

    # ---- task loop -------------------------------------------------------
    def run_task(self, term: Terminal, transid: str, aid: str, commarea: bytes):
        tx = self.pct.get(transid)
        if tx is None:
            term.screen.text = [f"DFHAC2001 TRANSACTION '{transid}' IS NOT RECOGNIZED".ljust(80)] + \
                [" " * 80] * 23
            return
        allowed = tx.get("users")
        if allowed and term.user not in allowed and "*" not in allowed:
            term.screen.text = [f"DFHAC2033 USER {term.user} IS NOT AUTHORIZED FOR {transid}".ljust(80)] + \
                [" " * 80] * 23
            return
        self.taskn += 1
        self.term = term
        now = self.now or dt.datetime.now()
        eib = ctypes.create_string_buffer(EIB_LEN)
        eib[EIB_TIME:EIB_TIME + 4] = comp3(int(now.strftime("%H%M%S")), 4)
        eib[EIB_DATE:EIB_DATE + 4] = comp3(int(now.strftime("%y%j")) + 100000, 4)
        eib[EIB_TRNID:EIB_TRNID + 4] = transid.ljust(4).encode()
        eib[EIB_TASKN:EIB_TASKN + 4] = comp3(self.taskn, 4)
        eib[EIB_TRMID:EIB_TRMID + 4] = term.termid.encode()
        eib[EIB_CPOSN:EIB_CPOSN + 2] = struct.pack(">h", term.screen.cursor)
        eib[EIB_AID:EIB_AID + 1] = aid.encode()
        eib[EIB_USRID:EIB_USRID + 8] = term.user.ljust(8).encode()
        pgm, ca = tx["program"], commarea
        self.depth, hops = 0, 0
        while pgm:
            fn = self.module(pgm)
            if fn is None:
                raise Abend("APCT", f"program {pgm} not built")
            cabuf = ctypes.create_string_buffer(ca.ljust(max(len(ca), 1), b"\0"), max(len(ca), 1) + CA_MAX)
            eib[EIB_CALEN:EIB_CALEN + 2] = struct.pack(">h", len(ca))
            self.xctl = None
            self.returned = False
            term.log.append(f"{transid} {pgm} CALEN {len(ca)} AID {aid}")
            fn.restype = ctypes.c_int
            fn(eib, cabuf)
            if self.abend:
                code, self.abend = self.abend, None
                term.screen.text = [f"DFHAC2206 TRANSACTION {transid} ABEND {code} IN {pgm}".ljust(80)] + \
                    [" " * 80] * 23
                term.next_transid = None
                return
            if self.xctl:
                pgm, ca = self.xctl
                hops += 1
                if hops > 50:
                    raise Abend("AXCT", "XCTL loop")
                continue
            pgm = None
        self.term = None

    abend: str | None = None
    xctl = None
    depth = 0

    # ---- EXEC CICS commands ---------------------------------------------
    # a command that fails without RESP() abends the task, as CICS does
    RESP_ABEND = {36: "AEI9", 27: "AEI0", 44: "AEYH", 22: "AEIV", 16: "AEIP"}

    def _handler(self, blk, eib, area) -> int:
        if self.abend:
            return 12
        try:
            rc = self._dispatch(blk, eib, area)
            b = ctypes.string_at(blk, 64)
            resp, resp2_in = struct.unpack(">i", b[56:60])[0], self._resp2_in
            if resp and resp2_in == -1:
                raise Abend(self.RESP_ABEND.get(resp, "AEIR"), f"{b[0:8].decode().strip()} RESP {resp}")
            return rc
        except Abend as e:
            self.abend = e.code
            if self.term:
                self.term.log.append(f"ABEND {e}")
            return 12

    _resp2_in = 0

    def _dispatch(self, blk, eib, area) -> int:
        b = ctypes.string_at(blk, 114)
        self._resp2_in = struct.unpack(">i", b[60:64])[0]
        func = b[0:8].decode().strip()
        mapn, mapset = b[8:16].decode().strip(), b[16:24].decode().strip()
        prog, transid = b[24:32].decode().strip(), b[32:36].decode().strip()
        opts = set(b[36:52].decode().split())
        length = struct.unpack(">i", b[52:56])[0]
        item = struct.unpack(">h", b[64:66])[0]
        qname = b[66:82].decode().strip()
        term, resp = self.term, 0
        scr = term.screen

        def put(offset, data):
            ctypes.memmove(blk + offset, data, len(data))

        if func == "SENDMAP":
            md = self.mapdef(mapset, mapn)
            if "DATAONLY" not in opts and (scr.map != mapn or scr.mapset != mapset or "ERASE" in opts
                                            or scr.text is not None):
                scr.load(md, mapset)
            elif "ERASE" in opts:
                scr.load(md, mapset)
            if "MAPONLY" not in opts:
                data = ctypes.string_at(area, md["symlen"])
                cursor_set = False
                for f in scr.named():
                    ln = struct.unpack(">h", data[f.off:f.off + 2])[0]
                    a = data[f.off + 2:f.off + 3]
                    o = data[f.off + 3:f.off + 3 + f.len]
                    if a not in (b"\0", b""):
                        f.set_attr(a.decode("latin-1"))
                    if o.strip(b"\0"):
                        f.value = o.decode("latin-1").replace("\0", " ")[:f.len].ljust(f.len)
                    if ln == -1 and "CURSOR" in opts and not cursor_set:
                        scr.cursor, cursor_set = (f.row - 1) * 80 + f.col, True
        elif func == "RECVMAP":
            md = self.mapdef(mapset, mapn)
            out = bytearray(ctypes.string_at(area, md["symlen"]))
            got = 0
            if scr.map == mapn and scr.mapset == mapset:
                for f in scr.named():
                    if f.mdt and not f.flags["prot"]:
                        v = f.value.rstrip().encode("latin-1")
                        out[f.off:f.off + 2] = struct.pack(">h", len(v))
                        out[f.off + 2:f.off + 3] = b"\0"
                        out[f.off + 3:f.off + 3 + f.len] = v.ljust(f.len, b" ")
                        got += 1
                    elif f.mdt:
                        v = f.value.rstrip().encode("latin-1")
                        out[f.off:f.off + 2] = struct.pack(">h", len(v))
                        out[f.off + 3:f.off + 3 + f.len] = v.ljust(f.len, b" ")
                        got += 1
                    else:
                        out[f.off:f.off + 2] = b"\0\0"
                        out[f.off + 2:f.off + 3] = b"\0"
                        out[f.off + 3:f.off + 3 + f.len] = b"\0" * f.len
            ctypes.memmove(area, bytes(out), len(out))
            aid = ctypes.string_at(eib + EIB_AID, 1).decode()
            if got == 0 or aid in (AIDS["CLEAR"], AIDS["PA1"], AIDS["PA2"], AIDS["PA3"]):
                resp = RESP["MAPFAIL"]
        elif func == "SENDTEXT":
            txt = ctypes.string_at(area, max(length, 0)).decode("latin-1").replace("\0", " ")
            rows = [txt[i:i + 80].ljust(80) for i in range(0, min(len(txt), 1920), 80)]
            scr.mapset = scr.map = None
            scr.fields = []
            scr.text = (rows + [" " * 80] * 24)[:24]
        elif func == "RETURN":
            if self.depth == 0:
                if transid:
                    if length > CA_MAX:
                        raise Abend("AEIV", "COMMAREA over 32K")
                    term.next_transid = transid
                    term.commarea = ctypes.string_at(area, length) if length > 0 else b""
                else:
                    term.next_transid, term.commarea = None, b""
            self.returned = True
        elif func == "XCTL":
            if self.module(prog) is None:
                resp = RESP["PGMIDERR"]
            else:
                self.xctl = (prog, ctypes.string_at(area, length) if length > 0 else b"")
        elif func == "LINK":
            if self.module(prog) is None:
                resp = RESP["PGMIDERR"]
            else:
                self.depth += 1
        elif func == "LINKRET":
            self.depth -= 1
        elif func in ("ASKTIME", "FMTTIME"):
            now = self.now or dt.datetime.now()
            abst = int((now - dt.datetime(1900, 1, 1)).total_seconds() * 1000)
            if func == "ASKTIME" and area:
                ctypes.memmove(area, comp3(abst, 8), 8)
            if func == "FMTTIME":
                put(82, (now.strftime("%Y%m%d") + now.strftime("%H%M%S")).encode())
        elif func == "ASSIGN":
            ctypes.memmove(area, term.user.ljust(8).encode(), 8)
        elif func == "WRITEQTS":
            q = term.tsq.setdefault(qname, [])
            data = ctypes.string_at(area, length)
            if "REWRITE" in opts:
                if not 1 <= item <= len(q):
                    resp = RESP["ITEMERR"]
                else:
                    q[item - 1] = data
            else:
                q.append(data)
                put(64, struct.pack(">h", len(q)))
        elif func == "READQTS":
            q = term.tsq.get(qname)
            if q is None:
                resp = RESP["QIDERR"]
            elif not 1 <= item <= len(q):
                resp = RESP["ITEMERR"]
            else:
                data = q[item - 1]
                ctypes.memmove(area, data[:length], min(len(data), length))
                if len(data) > length:
                    resp = RESP["LENGERR"]
        elif func == "DELETETS":
            if term.tsq.pop(qname, None) is None:
                resp = RESP["QIDERR"]
        elif func == "SYNCPT":
            pass
        elif func == "ABEND":
            raise Abend(b[82:86].decode().strip() or "WCAB", "EXEC CICS ABEND")
        else:
            raise Abend("AEY9", f"unsupported function {func}")
        put(56, struct.pack(">i", resp) + struct.pack(">i", 0))
        ctypes.memmove(eib + EIB_RESP, struct.pack(">i", resp), 4)
        return 0


def repl(user: str):
    reg = Region()
    t = reg.terminal(user)
    print("wc-cicssim terminal - /TRAN, NAME=value, @ENTER/@PF3/..., ?, .quit")
    while True:
        try:
            line = input("> ").strip()
        except EOFError:
            break
        if not line:
            continue
        try:
            if line == ".quit":
                break
            elif line == "?":
                pass
            elif line.startswith("/"):
                t.start(line[1:5])
            elif line.startswith("@"):
                t.press(line[1:])
            elif "=" in line:
                k, v = line.split("=", 1)
                t.key(k.strip(), v)
                continue
            print("+" + "-" * 80 + "+")
            for r in t.screen.render():
                print("|" + r + "|")
            print("+" + "-" * 80 + "+")
        except (Abend, KeyError, ValueError) as e:
            print(f"** {e}")
    return 0


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["term"]:
        u = a[a.index("--user") + 1] if "--user" in a else "WCUSER01"
        sys.exit(repl(u))
    print(__doc__)
