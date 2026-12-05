"""Read KSDS clusters and GDG generations as decoded records (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Used by golden assertions, wcrun unload and the DSNUTILB LOAD emulation.
"""
from __future__ import annotations
from pathlib import Path
import yaml
from .catalog import Catalog
from .copybook import Copybook
from .vsam import Vsam


def _manifest(root: Path) -> dict:
    return yaml.safe_load((root / "runtime/manifests/datasets.yaml").read_text())


def cluster_copybook(root: Path, cluster: str) -> str:
    for c in _manifest(root)["clusters"]:
        if c["name"] == cluster:
            return c["copybook"]
    raise KeyError(cluster)


def read_cluster(root: Path, work: Path, cluster: str, copybook: str | None = None) -> list[dict]:
    cat = Catalog(work)
    e = cat.get(cluster)
    cb = Copybook.load(root / "mainframe/copybooks" / f"{copybook or cluster_copybook(root, cluster)}.cpy")
    recs = Vsam(root, work / "tmp").unload(cat.path(cluster), e["lrecl"], e["keyoff"], e["keylen"])
    return [cb.decode(r) for r in recs]


def read_seq(root: Path, work: Path, dsn: str, copybook: str, skip_hdr_trl=True) -> list[dict]:
    cat = Catalog(work)
    name, info = cat.resolve(dsn)
    cb = Copybook.load(root / "mainframe/copybooks" / f"{copybook}.cpy")
    b = cat.path(name).read_bytes()
    L = cb.lrecl
    recs = [b[i:i + L] for i in range(0, len(b), L)]
    if skip_hdr_trl:
        recs = [r for r in recs if r[:2] not in (b"HD", b"TL")]
    return [cb.decode(r) for r in recs]


def dump_cluster(root, work, cluster, copybook=None):
    for d in read_cluster(Path(root), Path(work), cluster, copybook):
        yield {k: v for k, v in _flat(d).items() if v not in ("", None) and str(v).strip() not in ("", "0", "0.00")}


def _flat(d, prefix=""):
    out = {}
    if isinstance(d, dict):
        for k, v in d.items():
            out.update(_flat(v, k))
    elif isinstance(d, list):
        for i, v in enumerate(d, 1):
            for k, vv in _flat(v, prefix).items():
                out[f"{k}({i})"] = vv
    else:
        out[prefix] = d.strip() if isinstance(d, str) else d
    return out


def flat_cluster(root, work, cluster, copybook=None) -> list[dict]:
    """Records of a cluster as flat dicts: elementary name -> value, OCCURS as NAME(i)."""
    return [_flat(d) for d in read_cluster(Path(root), Path(work), cluster, copybook)]


def flat_seq(root, work, dsn, copybook, skip_hdr_trl=True) -> list[dict]:
    return [_flat(d) for d in read_seq(Path(root), Path(work), dsn, copybook, skip_hdr_trl)]
