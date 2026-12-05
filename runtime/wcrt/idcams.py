"""IDCAMS command emulation (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

DEFINE CLUSTER (NAME() INDEXED|NONINDEXED KEYS(len off) RECORDSIZE(avg max))
DEFINE GENERATIONDATAGROUP|GDG (NAME() LIMIT(n) SCRATCH|NOSCRATCH)
DELETE name [CLUSTER|GDG|NONVSAM] [PURGE] [FORCE]
REPRO INDATASET()|INFILE(dd) OUTDATASET()|OUTFILE(dd) [REPLACE]
LISTCAT [LEVEL()|ENTRIES()]
SET MAXCC=n | SET LASTCC=n
"""
from __future__ import annotations
import re
from pathlib import Path
from .catalog import Catalog, CatalogError


def _commands(text: str) -> list[str]:
    cmds, cur = [], ""
    for line in text.splitlines():
        line = re.sub(r"/\*.*?\*/", "", line)
        if line.strip().startswith("/*"):
            continue
        line = line[:72].rstrip()
        if not line.strip():
            continue
        if line.endswith("-") or line.endswith("+"):
            cur += line[:-1] + " "
            continue
        cur += line
        cmds.append(" ".join(cur.split())); cur = ""
    if cur.strip():
        cmds.append(" ".join(cur.split()))
    return cmds


def _arg(cmd: str, kw: str) -> str | None:
    # one level of nesting so INDATASET(WCL.X.Y.DLY(0)) keeps its GDG reference
    m = re.search(rf"\b{kw}\s*\(((?:[^()]|\([^()]*\))*)\)", cmd)
    return m.group(1).strip() if m else None


def run_idcams(text: str, cat: Catalog, vsam, dd_paths: dict, log: list[str]) -> int:
    maxcc = 0
    lastcc = 0
    for cmd in _commands(text):
        log.append(f"  {cmd}")
        verb = cmd.split()[0]
        cc = 0
        try:
            if verb == "DEFINE":
                if re.search(r"\b(GENERATIONDATAGROUP|GDG)\b", cmd):
                    name = _arg(cmd, "NAME")
                    cat.define_gdg(name, int(_arg(cmd, "LIMIT") or 10), "NOSCRATCH" not in cmd)
                    log.append(f"IDC0508I GDG {name} DEFINED")
                elif "CLUSTER" in cmd:
                    name = _arg(cmd, "NAME")
                    if cat.exists(name):
                        log.append(f"IDC3013I DUPLICATE DATA SET NAME {name}"); cc = 12
                    else:
                        rs = (_arg(cmd, "RECORDSIZE") or "80 80").split()
                        lrecl = int(rs[-1])
                        if re.search(r"\bINDEXED\b", cmd):
                            kl, ko = (int(x) for x in _arg(cmd, "KEYS").split())
                            cat.define_cluster(name, "KSDS", lrecl, kl, ko)
                            vsam.create_empty(cat.path(name), "KSDS", lrecl, ko, kl)
                        else:
                            cat.define_cluster(name, "ESDS", lrecl)
                            cat.path(name).write_bytes(b"")
                        log.append(f"IDC0508I DATA ALLOCATION STATUS FOR VOLUME WCL001 IS 0 - {name}")
                else:
                    log.append("IDC3211I KEYWORD NOT SUPPORTED"); cc = 12
            elif verb == "DELETE":
                name = cmd.split()[1]
                try:
                    cat.delete(name)
                    log.append(f"IDC0550I ENTRY {name} DELETED")
                except CatalogError as e:
                    log.append(str(e)); cc = 8
            elif verb == "REPRO":
                src = _arg(cmd, "INDATASET") or _arg(cmd, "IDS")
                dst = _arg(cmd, "OUTDATASET") or _arg(cmd, "ODS")
                sp = Path(dd_paths[_arg(cmd, "INFILE")]) if _arg(cmd, "INFILE") else None
                dp = Path(dd_paths[_arg(cmd, "OUTFILE")]) if _arg(cmd, "OUTFILE") else None
                sdsn, sinfo = cat.resolve(src) if src else (None, dd_paths.get("__info__" + _arg(cmd, "INFILE"), {}))
                ddsn, dinfo = cat.resolve(dst) if dst else (None, dd_paths.get("__info__" + _arg(cmd, "OUTFILE"), {}))
                sp = sp or cat.path(sdsn)
                dp = dp or cat.path(ddsn)
                def _ent(dsn, info):
                    # INDATASET/OUTDATASET resolve through the catalog; INFILE/OUTFILE
                    # DDs carry the allocated DSN (cluster) or GDG base in their info
                    if dsn:
                        return cat.get(info.get("base", dsn) if info.get("type") == "GEN" else dsn)
                    name = info.get("base") or info.get("dsn")
                    return (cat.get(name) or info) if name else info
                sk = _ent(sdsn, sinfo)
                dk = _ent(ddsn, dinfo)
                skind = (sk or {}).get("type", "PS"); dkind = (dk or {}).get("type", "PS")
                skind = "KSDS" if skind == "KSDS" else "PS"; dkind = "KSDS" if dkind == "KSDS" else "PS"
                ref = sk if skind == "KSDS" else dk
                lrecl = (ref or {}).get("lrecl") or (sk or {}).get("lrecl") or (dk or {}).get("lrecl")
                ko, kl = (ref or {}).get("keyoff", 0), (ref or {}).get("keylen", 0)
                if dkind == "PS":
                    mode = "OUTPUT"
                else:
                    mode = "I-O"
                rc, out = vsam.repro(sp, skind, dp, dkind, lrecl, ko, kl, mode=mode, replace="REPLACE" in cmd)
                log.extend("  " + x for x in out.strip().splitlines())
                cc = rc
            elif verb == "LISTCAT":
                lvl = _arg(cmd, "LEVEL") or _arg(cmd, "ENTRIES") or ""
                log.extend(cat.listcat(lvl))
            elif verb == "SET":
                m = re.search(r"(MAXCC|LASTCC)\s*=\s*(\d+)", cmd)
                if m.group(1) == "MAXCC":
                    maxcc = int(m.group(2))
                else:
                    lastcc = int(m.group(2))
                continue
            else:
                log.append(f"IDC3205I COMMAND {verb} NOT SUPPORTED"); cc = 12
        except Exception as e:  # noqa: BLE001 - surfaced in the job log
            log.append(f"IDC3009I {type(e).__name__}: {e}"); cc = 12
        log.append(f"IDC0001I FUNCTION COMPLETED, HIGHEST CONDITION CODE WAS {cc}")
        lastcc = cc
        maxcc = max(maxcc, cc)
    return maxcc
