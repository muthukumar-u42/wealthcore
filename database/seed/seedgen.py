#!/usr/bin/env python3
"""WealthCore seed generator (VSAM seed files + calendar) (ILLUSTRATIVE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Turns the golden reference YAML (database/seed/golden/*.yaml) and the
generated NYSE/SIFMA calendars into fixed-length sequential seed datasets
WCL.SEED.<NAME> in the local catalog, and writes the IDCAMS REPRO control
member mainframe/vsam/WCLLOAD.idcams that job JWCLINIT runs to load them
into the KSDS clusters. Deterministic: same input -> byte-identical output.
The bulk volume generator of volume 05 §2 (gen_synthetic) extends this.
"""
from __future__ import annotations
import datetime as dt
import sys
from decimal import Decimal
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.catalog import Catalog     # noqa: E402

CPY = ROOT / "mainframe" / "copybooks"


# ------------------------------------------------------------------ calendar
def easter(y: int) -> dt.date:
    a = y % 19; b, c = divmod(y, 100); d, e = divmod(b, 4); f = (b + 8) // 25
    g = (b - f + 1) // 3; h = (19 * a + b - d - g + 15) % 30; i, k = divmod(c, 4)
    l = (32 + 2 * e + 2 * i - h - k) % 7; m = (a + 11 * h + 22 * l) // 451
    month = (h + l - 7 * m + 114) // 31; day = (h + l - 7 * m + 114) % 31 + 1
    return dt.date(y, month, day)


def nth_weekday(y, m, wd, n):
    d = dt.date(y, m, 1)
    d += dt.timedelta(days=(wd - d.weekday()) % 7)
    return d + dt.timedelta(weeks=n - 1)


def last_weekday(y, m, wd):
    d = dt.date(y, m + 1, 1) - dt.timedelta(days=1) if m < 12 else dt.date(y, 12, 31)
    return d - dt.timedelta(days=(d.weekday() - wd) % 7)


def observed(d: dt.date, allow_prev_year=True) -> dt.date | None:
    if d.weekday() == 5:
        o = d - dt.timedelta(days=1)
        return o if (allow_prev_year or o.year == d.year) else None
    if d.weekday() == 6:
        return d + dt.timedelta(days=1)
    return d


def holidays(y: int, cal: str) -> dict[dt.date, str]:
    h = {}
    ny = observed(dt.date(y, 1, 1), allow_prev_year=False)   # NYSE rule 7.2: no Friday Dec 31 closure
    if ny: h[ny] = "NEW YEARS DAY"
    h[nth_weekday(y, 1, 0, 3)] = "MARTIN LUTHER KING JR DAY"
    h[nth_weekday(y, 2, 0, 3)] = "WASHINGTONS BIRTHDAY"
    h[easter(y) - dt.timedelta(days=2)] = "GOOD FRIDAY"
    h[last_weekday(y, 5, 0)] = "MEMORIAL DAY"
    h[observed(dt.date(y, 6, 19))] = "JUNETEENTH"
    h[observed(dt.date(y, 7, 4))] = "INDEPENDENCE DAY"
    h[nth_weekday(y, 9, 0, 1)] = "LABOR DAY"
    h[nth_weekday(y, 11, 3, 4)] = "THANKSGIVING DAY"
    h[observed(dt.date(y, 12, 25))] = "CHRISTMAS DAY"
    if cal == "SIFMA":
        h[nth_weekday(y, 10, 0, 2)] = "COLUMBUS DAY"
        h[observed(dt.date(y, 11, 11))] = "VETERANS DAY"
    return h


def early_closes(y: int) -> set:
    s = {nth_weekday(y, 11, 3, 4) + dt.timedelta(days=1)}
    d = dt.date(y, 12, 24)
    if d.weekday() < 5:
        s.add(d)
    d = dt.date(y, 7, 3)
    if d.weekday() < 5 and observed(dt.date(y, 7, 4)) != d:
        s.add(d)
    return s


def calendar_records(cb: Copybook, years=(2025, 2026, 2027, 2028)) -> list[bytes]:
    out = []
    for cal in ("NYSE", "SIFMA"):
        hol = {}
        for y in years:
            hol.update(holidays(y, cal))
        d, end = dt.date(years[0], 1, 1), dt.date(years[-1], 12, 31)
        days = []
        while d <= end:
            days.append((d, d.weekday() < 5 and d not in hol))
            d += dt.timedelta(days=1)
        bus = [x for x, b in days if b]
        last_in_month = {}
        for x in bus:
            last_in_month[(x.year, x.month)] = x
        seq = 0
        ec = set().union(*(early_closes(y) for y in years))
        for x, b in days:
            if b:
                seq += 1
            me = b and last_in_month[(x.year, x.month)] == x
            rec = cb.new({"CA-CAL-ID": cal, "CA-DATE": int(x.strftime("%Y%m%d")),
                          "CA-IS-BUS-DAY": "Y" if b else "N",
                          "CA-EARLY-CLOSE": "Y" if (b and cal == "NYSE" and x in ec) else "N",
                          "CA-MONTH-END": "Y" if me else "N",
                          "CA-QTR-END": "Y" if me and x.month in (3, 6, 9, 12) else "N",
                          "CA-YEAR-END": "Y" if me and x.month == 12 else "N",
                          "CA-BUS-DAY-SEQ": seq, "CA-HOLIDAY-NAME": hol.get(x, "")})
            out.append(bytes(rec))
    return out


# ------------------------------------------------------------------ YAML
def encode(cb: Copybook, defaults: dict, rec: dict) -> bytes:
    r = cb.new()
    vals = dict(defaults or {})
    vals.update(rec)
    for k, v in vals.items():
        if isinstance(v, list):
            for i, item in enumerate(v, 1):
                if isinstance(item, dict):
                    for kk, vv in item.items():
                        cb.put(r, kk, _v(vv), i)
                else:
                    cb.put(r, k, _v(item), i)
        else:
            cb.put(r, k, _v(v))
    return bytes(r)


def _v(v):
    if isinstance(v, bool):
        return "Y" if v else "N"
    if isinstance(v, (int, float)):
        return Decimal(str(v))
    return v


def main(work: Path) -> list[tuple[str, str, int]]:
    cat = Catalog(work)
    loads = []
    cb = Copybook.load(CPY / "REFCCAL.cpy")
    recs = calendar_records(cb)
    _write(cat, "WCL.SEED.REFCAL", recs, cb.lrecl)
    loads.append(("WCL.SEED.REFCAL", "WCL.REF.CALENDAR.KSDS", len(recs)))
    for y in sorted((ROOT / "database/seed/golden").glob("*.yaml")):
        doc = yaml.safe_load(y.read_text())
        for name, sec in doc.items():
            cb = Copybook.load(CPY / f"{sec['copybook']}.cpy")
            recs = [encode(cb, sec.get("defaults"), r) for r in sec.get("records", [])]
            dsn = f"WCL.SEED.{name}"
            _write(cat, dsn, recs, cb.lrecl)
            loads.append((dsn, sec["cluster"], len(recs)))
    ctl = ["/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 */",
           "/* GENERATED BY DATABASE/SEED/SEEDGEN.PY - LOAD SEED DATA INTO CLUSTERS */", ""]
    for dsn, cl, n in loads:
        ctl.append(f"  REPRO INDATASET({dsn}) -")
        ctl.append(f"        OUTDATASET({cl}) REPLACE")
    (ROOT / "mainframe/vsam/WCLLOAD.idcams").write_text("\n".join(ctl) + "\n")
    return loads


def _write(cat: Catalog, dsn: str, recs: list[bytes], lrecl: int):
    for r in recs:
        assert len(r) == lrecl, (dsn, len(r), lrecl)
    cat.define_ps(dsn, lrecl, create=False)
    cat.path(dsn).write_bytes(b"".join(recs))


if __name__ == "__main__":
    w = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "work"
    for dsn, cl, n in main(w):
        print(f"{dsn:<24} -> {cl:<26} {n:>6} records")
