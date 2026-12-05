#!/usr/bin/env python3
"""wc-spbridge - run a GnuCOBOL stored-procedure module with DB2-style parameters (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

SRS 04 §6: a PostgreSQL procedure with the DB2 name and parameters calls this
bridge, which loads the COBOL module through libcob, marshals the parameters
into the linkage section (PARAMETER STYLE GENERAL), runs it and returns the OUT
parameters. It runs as a separate process so a module abend cannot take down the
database backend.

  echo '{"p_request_id": "...", ...}' | spbridge.py ORDSP001   -> JSON of OUT params
  spbridge.py --sql ORDSP001     -> CREATE PROCEDURE text for the PostgreSQL wrapper
Env: WC_ROOT (repo root), DATASRC / DATASRC_USR / DATASRC_PWD (GixSQL connection).
"""
from __future__ import annotations
import ctypes
import json
import os
import re
import sys
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

import yaml

ROOT = Path(os.environ.get("WC_ROOT", Path(__file__).resolve().parents[2]))
MANIFEST = yaml.safe_load((Path(__file__).parent / "procs.yaml").read_text())
TYPE_RX = re.compile(r"(char)\((\d+)\)|(num)\((\d+),(\d+)\)")


def ptype(t: str):
    m = TYPE_RX.fullmatch(t)
    if m.group(1):
        return ("char", int(m.group(2)), 0)
    return ("num", int(m.group(4)), int(m.group(5)))


def encode(val, t) -> bytes:
    kind, a, b = ptype(t)
    if kind == "char":
        s = "" if val is None else str(val)
        return s.encode("latin-1")[:a].ljust(a, b" ")
    d = Decimal(str(val if val not in (None, "") else 0)).quantize(Decimal(1).scaleb(-b), ROUND_HALF_UP)
    sign = "-" if d < 0 else "+"
    digits = str(abs(d)).replace(".", "").rjust(a + b, "0")
    if len(digits) > a + b:
        raise ValueError(f"value {val} overflows {t}")
    return (sign + digits).encode()


def decode(raw: bytes, t):
    kind, a, b = ptype(t)
    if kind == "char":
        return raw.decode("latin-1").rstrip()
    s = raw.decode()
    d = Decimal(s[1:]).scaleb(-b)
    return str(-d if s[0] == "-" else d)


def size(t) -> int:
    kind, a, b = ptype(t)
    return a if kind == "char" else a + b + 1


def call(proc: str, args: dict) -> dict:
    spec = MANIFEST[proc]
    # the module owns one unit of work: nothing is visible unless it COMMITs
    os.environ.setdefault("GIXSQL_AUTOCOMMIT", "OFF")
    # dynamic CALLs from an SP (e.g. REFSP015 -> REFU0150) resolve in bin/
    os.environ.setdefault("COB_LIBRARY_PATH", str(ROOT / "bin"))
    libcob = ctypes.CDLL("libcob.so.4", mode=ctypes.RTLD_GLOBAL)
    libcob.cob_init(0, None)
    mod = ctypes.CDLL(str(ROOT / "bin" / f"{spec['module']}.so"), mode=ctypes.RTLD_GLOBAL)
    bufs = []
    for p in spec["params"]:
        v = args.get(p["name"]) if p["mode"] != "out" else None
        bufs.append(ctypes.create_string_buffer(encode(v, p["type"]), size(p["type"])))
    fn = getattr(mod, spec["module"])
    fn.restype = ctypes.c_int
    fn(*[ctypes.cast(b, ctypes.c_void_p) for b in bufs])
    out = {}
    for p, b in zip(spec["params"], bufs):
        if p["mode"] in ("out", "inout"):
            out[p["name"]] = decode(b.raw[:size(p["type"])], p["type"])
    return out


def sql_type(t: str) -> str:
    kind, a, b = ptype(t)
    return f"char({a})" if kind == "char" else f"numeric({a + b},{b})"


def create_sql(proc: str) -> str:
    """PostgreSQL procedure with the DB2 name/parameters; body = plpython3u shim calling this bridge."""
    spec = MANIFEST[proc]
    plist = ",\n    ".join(f"{'INOUT' if p['mode'] != 'in' else 'IN'} {p['name']} {sql_type(p['type'])}"
                           + (" DEFAULT NULL" if p["mode"] != "in" else "") for p in spec["params"])
    ins = ", ".join(f"'{p['name']}': {p['name']}" for p in spec["params"] if p["mode"] != "out")
    outs = [p["name"] for p in spec["params"] if p["mode"] != "in"]
    ret = ", ".join(f"r['{o}']" for o in outs)
    return f"""-- {spec['schema']}.{proc.lower()}: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL {spec['module']}
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql {proc})
CREATE OR REPLACE PROCEDURE {spec['schema']}.{proc.lower()}(
    {plist})
LANGUAGE plpython3u AS $$
import json, os, subprocess
env = dict(os.environ)
cfg = plpy.execute("SELECT current_setting('wc.root', true) AS root, current_setting('wc.datasrc', true) AS ds, "
                   "current_setting('wc.datasrc_usr', true) AS u, current_setting('wc.datasrc_pwd', true) AS p")[0]
root = cfg['root'] or '{ROOT}'
env.update(WC_ROOT=root, DATASRC=cfg['ds'] or 'pgsql://localhost:5433/wealthcore',
           DATASRC_USR=cfg['u'] or 'wcl', DATASRC_PWD=cfg['p'] or 'wcl',
           GIXSQL_AUTOCOMMIT='OFF', LD_LIBRARY_PATH='/usr/local/lib:' + env.get('LD_LIBRARY_PATH', ''))
args = {{{ins}}}
args = {{k: (str(v) if v is not None else None) for k, v in args.items()}}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', '{proc}'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE {proc}: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return ({ret}{',' if len(outs) == 1 else ''})
$$;
"""


def main(argv):
    if argv[0] == "--sql":
        print(create_sql(argv[1])); return 0
    args = json.loads(sys.stdin.read() or "{}")
    out = call(argv[0], args)
    print(json.dumps(out), flush=True)
    # skip interpreter teardown: libcob/GixSQL atexit handlers can fault after a
    # ctypes-hosted run; the module has already committed or rolled back.
    os._exit(0)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
