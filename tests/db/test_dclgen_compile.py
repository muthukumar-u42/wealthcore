#!/usr/bin/env python3
"""Compile every DCLGEN member (mainframe/dclgen) in one program through gixpp + cobc.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Also checks that the members are current with the DDL (gen_dclgen.py --check).
Note: gixpp 1.0.21dev skips an EXEC SQL INCLUDE that is the last WORKING-STORAGE entry, so
the test program ends WORKING-STORAGE with a plain data item.
Usage: python3 tests/db/test_dclgen_compile.py   (exit 0 = pass)
"""
import subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
W = ROOT / "mainframe"


def main() -> int:
    chk = subprocess.run([sys.executable, str(ROOT / "database/tools/gen_dclgen.py"), "--check"],
                         capture_output=True, text=True)
    print(chk.stdout.strip())
    mems = sorted(p.stem for p in (W / "dclgen").glob("D*.cpy"))
    inc = "\n".join(f"           EXEC SQL INCLUDE {m} END-EXEC." for m in mems)
    src = (f"       IDENTIFICATION DIVISION.\n       PROGRAM-ID. DCLTEST.\n       DATA DIVISION.\n"
           f"       WORKING-STORAGE SECTION.\n           EXEC SQL INCLUDE SQLCA END-EXEC.\n{inc}\n"
           f"       01  WS-END PIC X.\n       PROCEDURE DIVISION.\n           GOBACK.\n")
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        (d / "DCLTEST.cbl").write_text(src)
        inc_args = ["-I", str(W / "copybooks"), "-I", str(W / "dclgen"), "-I", "/usr/local/share/gixsql/copy"]
        r = subprocess.run(["gixpp", "-e", "-S", *inc_args, "-P", "varchar", "-i", str(d / "DCLTEST.cbl"),
                            "-o", str(d / "DCLTEST.gix.cbl"), "-p"], capture_output=True, text=True)
        r2 = subprocess.run(["cobc", "-m", "-std=ibm", *inc_args, "-o", str(d / "DCLTEST.so"),
                             str(d / "DCLTEST.gix.cbl")], capture_output=True, text=True)
        ok = r.returncode == 0 and r2.returncode == 0 and (d / "DCLTEST.so").exists()
        if not ok:
            print(r.stdout[-1500:], r.stderr[-1500:], r2.stderr[-1500:])
    print(f"DCLGEN COMPILE: {len(mems)} members", "PASS" if ok else "FAIL")
    return 0 if ok and chk.returncode == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
