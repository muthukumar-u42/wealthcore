#!/usr/bin/env python3
"""REF daily price extract and PG price sync (JREFPRXT / REFB2600) and its backup (JREFZPXT).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  03-16 no prices.yaml -> extract HD / TL only, count 0.
  03-17 golden prices -> one DT per PRICEDLY row of the day, TL count and hash total, USABLE Y.
  03-18 (fixture: the 03-17 rows cloned to 03-18, one set PENDING-REVIEW) with DATASRC set:
        WCL_REF.REF_PRICE upserted (status text, usable N for the pending price, rank, stale flag);
        a rerun rewrites the same values (UPD_SEQ 2). The test's PG rows are removed at the end.
Requires a running local PG (database/postgres/setup.sh) for the sync part.
Usage: python3 tests/apps/ref/test_refprxt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, sys, tempfile
from decimal import Decimal
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
import psycopg2  # noqa: E402

PG = dict(host="localhost", port=5433, dbname="wealthcore", user="wcl", password="wcl")
XT = Copybook.load(ROOT / "mainframe/copybooks/REFCPXT.cpy")


def extract(work):
    cat = Catalog(work)
    p = cat.path(cat.resolve("WCL.REF.JREFPRXT.PRICEXT(0)")[0])
    raw = Path(p).read_bytes()
    return [raw[i:i + 120] for i in range(0, len(raw), 120)]


def g(r, f):
    v = XT.get(r, f)
    return v.strip() if isinstance(v, str) else v


def pg_rows():
    with psycopg2.connect(**PG) as c, c.cursor() as cur:
        cur.execute("SELECT security_id, price, status, usable, source_rank, prev_price, upd_seq "
                    "FROM wcl_ref.ref_price WHERE price_date = DATE '2026-03-18' AND run_id LIKE 'R260318JREFPRXT%' "
                    "ORDER BY 1")
        return cur.fetchall()


def pg_cleanup():
    with psycopg2.connect(**PG) as c, c.cursor() as cur:
        cur.execute("DELETE FROM wcl_ref.ref_price WHERE price_date = DATE '2026-03-18' "
                    "AND run_id LIKE 'R260318JREFPRXT%'")


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-refprxt-"))
    try:
        work = tmp / "a"
        run = runner(work, ROOT / "tests/golden/inbound")
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260316")
        check("DAILY 03-16", 0, r.returncode)
        check("JREFPRXT ran on a no-price day", True, "$HASP395 JREFPRXT ENDED - OK" in r.stdout)
        x = extract(work)
        check("16 HD / TL only", ["HD", "TL"], [g(z, "PX-REC-TYPE") for z in x])
        check("16 header", ("REFPRICEXT", 20260316), (g(x[0], "PX-FILE-ID"), int(g(x[0], "PX-BUS-DATE"))))
        check("16 trailer count 0", 0, g(x[-1], "PX-TL-COUNT"))

        r = run("days", "20260317", "20260317")
        check("DAILY 03-17", 0, r.returncode)
        check("JREFZPXT backup ran", True, "$HASP395 JREFZPXT ENDED - OK" in r.stdout)
        cb, recs, save = ksds(work, "WCL.REF.PRICEDLY.KSDS", "REFCPRIC")
        today = [p for p in recs if cb.get(p, "PR-PRICE-DATE") == 20260317]
        x = extract(work)
        dt = [z for z in x if g(z, "PX-REC-TYPE") == "DT"]
        check("17 one DT per price of the day", len(today), len(dt))
        check("17 prices present", True, len(dt) > 0)
        check("17 trailer count", len(today), g(x[-1], "PX-TL-COUNT"))
        check("17 trailer hash", sum(Decimal(str(cb.get(p, "PR-PRICE"))) for p in today), g(x[-1], "PX-TL-HASH"))
        pv = {cb.get(p, "PR-SECURITY-ID").strip(): p for p in today}
        z = dt[0]
        p = pv[g(z, "PX-SECURITY-ID")]
        check("17 DT carries the PRICEDLY values",
              (cb.get(p, "PR-PRICE"), cb.get(p, "PR-PREV-PRICE"), cb.get(p, "PR-SOURCE").strip(),
               cb.get(p, "PR-STATUS").strip()),
              (g(z, "PX-PRICE"), g(z, "PX-PREV-PRICE"), g(z, "PX-SOURCE"), g(z, "PX-STATUS")))
        check("17 usable unless pending review", True,
              all(g(z, "PX-USABLE") == ("N" if g(z, "PX-STATUS") == "PR" else "Y") for z in dt))

        # fixture: the 03-17 prices again on 03-18, the first one pending review (REF-BR-021)
        first = sorted(pv)[0]
        for i, p in enumerate(sorted(today, key=lambda q: cb.get(q, "PR-SECURITY-ID"))):
            q = bytearray(p)
            cb.put(q, "PR-PRICE-DATE", 20260318)
            cb.put(q, "PR-STATUS", "PR" if i == 0 else "OK")
            recs.append(q)
        save(recs)
        pg_cleanup()
        env = dict(DATASRC="pgsql://localhost:5433/wealthcore", DATASRC_USR="wcl", DATASRC_PWD="wcl")
        os.environ.update(env)
        run = runner(work, ROOT / "tests/golden/inbound")
        r = run("job", "JREFPRXT", "--bdate", "20260318")
        o = r.stdout + r.stderr
        if r.returncode or "MAXCC=0000" not in o:
            print(o[-1500:])
        check("18 JREFPRXT with DATASRC: OK, MAXCC 0", (0, True), (r.returncode, "MAXCC=0000" in o))
        rows = pg_rows()
        check("18 every price upserted", len(today), len(rows))
        byid = {r[0]: r for r in rows}
        p0 = pv[first]
        check("18 pending price: status / usable", ("PENDING-REVIEW", "N"), byid[first][2:4])
        check("18 PG price = VSAM price", Decimal(str(cb.get(p0, "PR-PRICE"))), byid[first][1])
        check("18 PG prev / rank", (Decimal(str(cb.get(p0, "PR-PREV-PRICE"))), int(cb.get(p0, "PR-SOURCE-RANK"))),
              (byid[first][5], byid[first][4]))
        others = [r for r in rows if r[0] != first]
        check("18 others VALID / usable", True, all(r[2:4] == ("VALID", "Y") for r in others))
        r = run("job", "JREFPRXT", "--bdate", "20260318")
        check("18 rerun OK, MAXCC 0", (0, True), (r.returncode, "MAXCC=0000" in r.stdout + r.stderr))
        rows2 = pg_rows()
        check("18 rerun same values", [r[:6] for r in rows], [r[:6] for r in rows2])
        check("18 rerun UPD_SEQ 2", {2}, {r[6] for r in rows2})
    finally:
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            os.environ.pop(k, None)
        try:
            pg_cleanup()
        except Exception as e:  # noqa: BLE001
            print("cleanup:", e)
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
