"""Inbound file landing: YAML/JSON messages -> fixed records (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Stands in for the Java gateway / MQ-to-file bridge (03-java-estate.md):
inbound business messages (orders, executions, cancel requests, vendor
files) are authored as YAML and landed as fixed-length records framed by a
WCFILHDR header and trailer with count, amount hash and key hash computed
exactly as WCSU0030 does, so the COBOL control checks are exercised.
Invoked as PGM=WCLAND with DD YAMLIN (PATH=) and DD LANDOUT.
"""
from __future__ import annotations
from decimal import Decimal
from pathlib import Path
import yaml
from .copybook import Copybook

KEY_MOD = 999999999999999989


def key_hash_add(acc: int, key: str) -> int:
    digits = "".join(c for c in key if c.isdigit())[-18:]
    return (acc + int(digits or "0")) % KEY_MOD


def header(fh: Copybook, rtype, file_id, bdate, run_id, job, count=0, hsum=Decimal(0), khash=0, ts=""):
    rec = fh.new()
    fh.put(rec, "FH-REC-TYPE", rtype)
    fh.put(rec, "FH-FILE-ID", file_id)
    fh.put(rec, "FH-BUS-DATE", int(bdate))
    fh.put(rec, "FH-RUN-ID", run_id)
    fh.put(rec, "FH-PRODUCER-JOB", job)
    fh.put(rec, "FH-LAYOUT-VER", 200)
    fh.put(rec, "FH-REC-COUNT", count)
    fh.put(rec, "FH-HASH-TOTAL", hsum)
    fh.put(rec, "FH-KEY-HASH", khash)
    fh.put(rec, "FH-CREATE-TS", ts)
    return bytes(rec)


def land(yaml_path: Path, out_path: Path, copy_dirs: list[Path], bdate: str, run_id: str,
         job: str, ts: str) -> tuple[int, list[str]]:
    doc = yaml.safe_load(Path(yaml_path).read_text())
    cb = Copybook.load(_find(doc["copybook"], copy_dirs))
    fh = Copybook.load(_find("WCFILHDR", copy_dirs))
    lrecl = cb.lrecl
    rt = doc.get("record_type", {})
    hash_field = doc.get("hash_field")
    key_field = doc.get("key_field")
    file_bdate = str(doc.get("bus_date", bdate))
    count, hsum, khash = 0, Decimal(0), 0
    out = bytearray()
    out += header(fh, "HD", doc["file_id"], file_bdate, run_id, job, ts=ts).ljust(lrecl, b" ")[:lrecl]
    for r in doc.get("records", []):
        rec = cb.new()
        if rt:
            cb.put(rec, rt["field"], rt["value"])
        for k, v in r.items():
            cb.put(rec, k, Decimal(str(v)) if isinstance(v, (int, float)) else v)
        out += bytes(rec)
        count += 1
        if hash_field:
            hsum += Decimal(str(r.get(hash_field, 0)))
        if key_field:
            khash = key_hash_add(khash, str(r.get(key_field, "")))
    trailer_count = doc.get("trailer_count_override", count)
    out += header(fh, "TL", doc["file_id"], file_bdate, run_id, job, trailer_count, hsum, khash, ts).ljust(lrecl, b" ")[:lrecl]
    Path(out_path).write_bytes(bytes(out))
    return 0, [f"WCLAND {doc['file_id']} {count} RECORDS LANDED FROM {Path(yaml_path).name} HASH {hsum}"]


def _find(name: str, dirs: list[Path]) -> Path:
    for d in dirs:
        p = Path(d) / f"{name}.cpy"
        if p.exists():
            return p
    raise FileNotFoundError(name)
