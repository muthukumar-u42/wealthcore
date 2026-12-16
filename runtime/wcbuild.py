#!/usr/bin/env python3
"""wcbuild - compile the COBOL inventory with GnuCOBOL (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

  wcbuild.py all | <PROGRAM> ...    compile to bin/<PROGRAM>.so (-std=ibm)
Checks IBM fixed-format discipline first (code must end by column 72),
precompiles EXEC SQL programs with GixSQL (gixpp) and compiles the
rest with cobc -m -std=ibm -I mainframe/copybooks.
"""
import subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "mainframe"
BIN = ROOT / "bin"


import re
BADSUB = re.compile(r"[A-Z0-9)]\s+-\s+\d+(\.\d+)?\s+\+\s")


def lint(p: Path) -> list[str]:
    errs = []
    for i, line in enumerate(p.read_text().splitlines(), 1):
        if len(line) > 72 and len(line) > 6 and line[6] not in "*/" and line[72:].strip():
            errs.append(f"{p.name}:{i}: code beyond column 72")
        # GnuCOBOL 3.2 mis-evaluates "A - <literal> + B" (the subtraction is
        # dropped after the first evaluation); write "B + A - <literal>".
        if len(line) > 6 and line[6] not in "*/" and BADSUB.search(line[7:72]):
            errs.append(f"{p.name}:{i}: 'X - literal + Y' pattern (GnuCOBOL defect) - reorder")
    return errs


def compile_one(p: Path) -> tuple[bool, str]:
    BIN.mkdir(exist_ok=True)
    errs = lint(p)
    if errs:
        return False, "\n".join(errs)
    so = BIN / f"{p.stem}.so"
    src = p
    text = p.read_text()
    if "EXEC CICS" in text:
        # wc-cicssim: translate EXEC CICS to CALL 'WCCICS' (runtime/cicssim/cicstran.py)
        sys.path.insert(0, str(ROOT / "runtime" / "cicssim"))
        import cicstran
        # keep the program stem: gixpp names cursor-init flags after the file
        (BIN / "cics").mkdir(parents=True, exist_ok=True)
        tr = BIN / "cics" / f"{p.stem}.cbl"
        try:
            tr.write_text(cicstran.translate(text))
        except cicstran.TranslateError as e:
            return False, f"CICSTRAN: {e}"
        src, text = tr, tr.read_text()
    if "EXEC SQL" in text:
        pre = BIN / f"{p.stem}.gix.cbl"
        r = subprocess.run(["gixpp", "-e", "-S", "-I", str(SRC / "copybooks"), "-I", str(SRC / "dclgen"),
                            "-I", "/usr/local/share/gixsql/copy", "-P", "varchar",
                            "-i", str(src), "-o", str(pre), "-p"], capture_output=True, text=True)
        if r.returncode:
            return False, r.stdout + r.stderr
        # gixpp 1.0.21 sometimes expands a COPY / EXEC SQL but leaves the
        # directive line active (line-number collisions between a member
        # and the program, or a COPY right before a section header); cobc
        # then fails with confusing duplicate-name errors, so say so here.
        stale = [f"{n}: {ln.strip()}" for n, ln in enumerate(pre.read_text().splitlines(), 1)
                 if re.match(r"^ {7}\s*(COPY\s+\S+\.|EXEC SQL\s*$)", ln)]
        if stale:
            return False, ("gixpp left directive lines active in " + pre.name + " (shift the"
                           " member by a line or put a data item after the last COPY):\n  "
                           + "\n  ".join(stale))
        src = pre
    cmd = ["cobc", "-m", "-std=ibm", "-I", str(SRC / "copybooks"), "-I", str(SRC / "dclgen"), "-o", str(so), str(src)]
    if "EXEC SQL" in text:
        cmd[1:1] = ["-I", "/usr/local/share/gixsql/copy"]
        cmd += ["-L/usr/local/lib", "-lgixsql"]
    r = subprocess.run(cmd, capture_output=True, text=True)
    out = "\n".join(x for x in (r.stdout + r.stderr).splitlines() if "libxml" not in x)
    return r.returncode == 0, out


def build_cicssim() -> tuple[bool, str]:
    """BMS mapsets -> symbolic maps + screen JSON; the WCCICS command shim."""
    sys.path.insert(0, str(ROOT / "runtime" / "cicssim"))
    import bms2cpy
    msgs = []
    for b in sorted((SRC / "bms").glob("*.bms")):
        msgs.append(f"BMS  {b.name} -> {bms2cpy.build(b)}")
    BIN.mkdir(exist_ok=True)
    r = subprocess.run(["gcc", "-shared", "-fPIC", "-O2", "-o", str(BIN / "WCCICS.so"),
                        str(ROOT / "runtime" / "cicssim" / "WCCICS.c")], capture_output=True, text=True)
    return r.returncode == 0, "\n".join(msgs + [r.stdout + r.stderr]).strip()


def main(args):
    srcs = (sorted((SRC / "cobol").rglob("*.cbl")) + sorted((SRC / "stored-procedures").rglob("*.cbl"))
            + sorted((SRC / "online").rglob("*.cbl")))
    if args and args[0] != "all":
        srcs = [s for s in srcs if s.stem in args]
    bad = 0
    if any("online" in s.parts for s in srcs) or (args and args[0] in ("all", "maps")):
        ok, out = build_cicssim()
        print(f"{'OK  ' if ok else 'FAIL'} wc-cicssim maps + WCCICS.so")
        if not ok:
            print("     " + out.replace("\n", "\n     "))
            bad += 1
    for s in srcs:
        ok, out = compile_one(s)
        print(f"{'OK  ' if ok else 'FAIL'} {s.relative_to(ROOT)}")
        if out.strip():
            print("     " + out.strip().replace("\n", "\n     "))
        bad += not ok
    print(f"{len(srcs) - bad} compiled, {bad} failed")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
