"""Dataset catalog: PS, GDG bases/generations, KSDS/ESDS clusters (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Emulates the z/OS ICF catalog for the local runtime. Every dataset name maps
to one file under <work>/data/<DSN>. GDG generations are <BASE>.GnnnnV00.
Relative references (0), (-1), (+1) resolve against the catalog; a (+1)
created by an earlier step of the same job is referenced again as (+1),
exactly as JES does, and is only rolled into the base when the job ends
(DISP=(NEW,CATLG,...)) or deleted when the step abends (...,DELETE).
"""
from __future__ import annotations
import json, os, re, shutil
from pathlib import Path

GDG_RE = re.compile(r"^(?P<base>[A-Z0-9#@$.]+)\((?P<rel>[+-]?\d+)\)$")


class CatalogError(Exception):
    pass


class Catalog:
    def __init__(self, work: Path):
        self.work = Path(work)
        self.data = self.work / "data"
        self.data.mkdir(parents=True, exist_ok=True)
        self.file = self.work / "catalog" / "catalog.json"
        self.file.parent.mkdir(parents=True, exist_ok=True)
        self.entries: dict = json.loads(self.file.read_text()) if self.file.exists() else {}

    # ------------------------------------------------------------------
    def save(self):
        tmp = self.file.with_suffix(".tmp")
        tmp.write_text(json.dumps(self.entries, indent=1, sort_keys=True))
        tmp.replace(self.file)

    def path(self, dsn: str) -> Path:
        return self.data / dsn

    def get(self, dsn: str) -> dict | None:
        return self.entries.get(dsn)

    def exists(self, dsn: str) -> bool:
        return dsn in self.entries

    # ------------------------------------------------------------------
    def define_ps(self, dsn: str, lrecl: int, recfm: str = "FB", create=True):
        self.entries[dsn] = {"type": "PS", "lrecl": lrecl, "recfm": recfm}
        if create and not self.path(dsn).exists():
            self.path(dsn).write_bytes(b"")
        self.save()

    def define_gdg(self, base: str, limit: int, scratch=True):
        e = self.entries.get(base)
        if e and e["type"] == "GDG":
            e["limit"] = limit
        else:
            self.entries[base] = {"type": "GDG", "limit": limit, "gens": [], "scratch": scratch}
        self.save()

    def define_cluster(self, dsn: str, kind: str, lrecl: int, keylen=0, keyoff=0):
        self.entries[dsn] = {"type": kind, "lrecl": lrecl, "keylen": keylen, "keyoff": keyoff}
        self.save()

    def delete(self, dsn: str):
        e = self.entries.pop(dsn, None)
        if e is None:
            raise CatalogError(f"IDC3012I ENTRY {dsn} NOT FOUND")
        if e["type"] == "GDG":
            for g in e["gens"]:
                self._unlink(self.path(self.gen_name(dsn, g)))
        else:
            self._unlink(self.path(dsn))
        self.save()

    @staticmethod
    def _unlink(p: Path):
        if p.is_dir():
            shutil.rmtree(p)
        elif p.exists():
            p.unlink()

    # ------------------------------------------------------------------ GDG
    @staticmethod
    def gen_name(base: str, gen: int) -> str:
        return f"{base}.G{gen:04d}V00"

    def resolve(self, ref: str, pending: dict | None = None) -> tuple[str, dict]:
        """Return (absolute dsn, info). pending maps base -> new gen for (+1)."""
        m = GDG_RE.match(ref)
        if not m:
            e = self.entries.get(ref)
            return ref, (e or {})
        base, rel = m.group("base"), int(m.group("rel"))
        e = self.entries.get(base)
        if not e or e["type"] != "GDG":
            raise CatalogError(f"IGD17101I GDG BASE {base} NOT DEFINED")
        gens = e["gens"]
        if rel > 0:
            # relative numbers are fixed for the whole job: pending keeps the
            # job's anchor (current generation at first reference), so (+1)
            # and (+2) in the same job name different new generations.
            if pending is not None and base in pending:
                anchor = pending[base]
            else:
                anchor = gens[-1] if gens else 0
                if pending is not None:
                    pending[base] = anchor
            g = anchor + rel
            if g > 9999:
                g -= 9999
            return self.gen_name(base, g), {"type": "GEN", "base": base, "gen": g, "new": True}
        if not gens or len(gens) < 1 - rel:
            raise CatalogError(f"IEF212I {ref} - GENERATION NOT CATALOGED")
        g = gens[len(gens) - 1 + rel]
        return self.gen_name(base, g), {"type": "GEN", "base": base, "gen": g, "new": False}

    def all_gens(self, base: str) -> list[str]:
        e = self.entries[base]
        return [self.gen_name(base, g) for g in e["gens"]]

    def roll_in(self, base: str, gen: int, lrecl: int):
        """Catalog a new generation and apply the GDG LIMIT (SCRATCH)."""
        e = self.entries[base]
        if gen not in e["gens"]:
            e["gens"].append(gen)
        e.setdefault("lrecl", lrecl)
        while len(e["gens"]) > e["limit"]:
            old = e["gens"].pop(0)
            self._unlink(self.path(self.gen_name(base, old)))
        self.save()

    def listcat(self, prefix: str = "") -> list[str]:
        out = []
        for k in sorted(self.entries):
            if not k.startswith(prefix):
                continue
            e = self.entries[k]
            if e["type"] == "GDG":
                out.append(f"GDG BASE ------ {k}  LIMIT({e['limit']})")
                for g in e["gens"]:
                    p = self.path(self.gen_name(k, g))
                    out.append(f"   NONVSAM ---- {self.gen_name(k, g)}  {p.stat().st_size if p.exists() else 0} BYTES")
            else:
                p = self.path(k)
                out.append(f"{e['type']:<7} ------ {k}  LRECL({e.get('lrecl')})  {p.stat().st_size if p.exists() else 0} BYTES")
        return out
