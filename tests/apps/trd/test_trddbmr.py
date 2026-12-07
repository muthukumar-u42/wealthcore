#!/usr/bin/env python3
"""TRD booked-trade DB2 mirror (JTRDDBMR / TRDB2900) and its backup (JTRDZDBM).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  03-16/03-17 golden days without DATASRC: control report only (sync NOT RUN), totals by status
             equal TRDMAST; the backup job runs.
  03-18 run with DATASRC (date rolled): every filled trade upserted to WCL_TRD.TRD_TRADE with the TRDMAST
             values (GT-001 TRD-EX-1, GT-003 TRD-EX-4), charge rows COMM always + SEC/TAF on sells;
             a rerun rewrites the same values (UPD_SEQ 2) without duplicating charges.
  unreachable DATASRC database: RC 8, report says ROLLED BACK, TRD-SYNC reject; nothing written.
The test's PG rows are removed at the end. Requires a running local PG (database/postgres/setup.sh).
Usage: python3 tests/apps/trd/test_trddbmr.py   (exit 0 = all pass)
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
from test_cshrpt import report, has  # noqa: E402
import psycopg2  # noqa: E402

PG = dict(host="localhost", port=5433, dbname="wealthcore", user="wcl", password="wcl")
RPT = "WCL.TRD.JTRDDBMR.CTLRPT"
RUN = "R260318JTRDDBMR%"


def pg(sql, *args):
    with psycopg2.connect(**PG) as c, c.cursor() as cur:
        cur.execute(sql, args)
        return cur.fetchall() if cur.description else cur.rowcount


def cleanup():
    pg("DELETE FROM wcl_trd.trd_charge WHERE run_id LIKE %s", RUN)
    pg("DELETE FROM wcl_trd.trd_trade WHERE run_id LIKE %s", RUN)


def money(v) -> str:
    return f"{Decimal(str(v)):,.2f}"


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-trddbmr-"))
    saved = {k: os.environ.pop(k, None) for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD")}
    try:
        cleanup()
        work = tmp / "a"
        run = runner(work, ROOT / "tests/golden/inbound")
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260317")
        check("DAILY 03-16..17", 0, r.returncode)
        check("JTRDDBMR ran both days", 2, r.stdout.count("$HASP395 JTRDDBMR ENDED - OK"))
        check("JTRDZDBM backup ran", True, "$HASP395 JTRDZDBM ENDED - OK" in r.stdout)
        cb, recs, _ = ksds(work, "WCL.TRD.TRDMAST.KSDS", "WCTRDREC")
        filled = [t for t in recs if Decimal(str(cb.get(t, "TR-FILLED-QTY"))) != 0]
        check("golden has filled trades", True, len(filled) >= 3)
        _, lines = report(work, RPT)
        check("report title", True, has(lines, "BOOKED TRADE DB2 MIRROR - CONTROL REPORT", "2026-03-17"))
        check("report: sync not run", True, has(lines, "SYNC OUTCOME", "NOT RUN (NO DATASRC)"))
        check("report: trades with fills", True, has(lines, "TRADES WITH FILLS", str(len(filled))))
        check("report: records read", True, has(lines, "TRDMAST RECORDS READ", str(len(recs))))
        by_st: dict[str, list] = {}
        for t in filled:
            by_st.setdefault(cb.get(t, "TR-CURR-STATUS").strip(), []).append(t)
        for st, ts in by_st.items():
            prin = sum(Decimal(str(cb.get(t, "TR-PRINCIPAL"))) for t in ts)
            net = sum(Decimal(str(cb.get(t, "TR-NET-AMOUNT"))) for t in ts)
            check(f"report: status {st} count / principal / net", True,
                  has(lines, st, str(len(ts)), money(prin), money(net)))
        tot_net = sum(Decimal(str(cb.get(t, "TR-NET-AMOUNT"))) for t in filled)
        check("report: total net", True, has(lines, "TOTAL", str(len(filled)), money(tot_net)))
        check("report: control line", True, has(lines, "*** END OF REPORT TRDB2900"))
        check("no PG rows without DATASRC", 0, len(pg("SELECT 1 FROM wcl_trd.trd_trade WHERE run_id LIKE %s", RUN)))

        os.environ.update(DATASRC="pgsql://localhost:5433/wealthcore", DATASRC_USR="wcl", DATASRC_PWD="wcl")
        run = runner(work, ROOT / "tests/golden/inbound")
        r = run("job", "JTRDDBMR", "--bdate", "20260318")
        o = r.stdout + r.stderr
        if r.returncode or "MAXCC=0000" not in o:
            print(o[-1500:])
        check("18 JTRDDBMR with DATASRC: OK, MAXCC 0", (0, True), (r.returncode, "MAXCC=0000" in o))
        rows = pg("SELECT trade_id, account_no, side, security_id, filled_qty, avg_price, principal, commission, "
                  "sec_fee, taf_fee, net_amount, status, stage, upd_seq FROM wcl_trd.trd_trade "
                  "WHERE run_id LIKE %s ORDER BY 1", RUN)
        check("18 one TRD_TRADE row per filled trade", len(filled), len(rows))
        byid = {x[0]: x for x in rows}
        ok = True
        for t in filled:
            x = byid.get(cb.get(t, "TR-TRADE-ID").strip())
            want = (cb.get(t, "TR-ACCOUNT-NO").strip(), cb.get(t, "TR-SIDE").strip(),
                    cb.get(t, "TR-SECURITY-ID").strip(), Decimal(str(cb.get(t, "TR-FILLED-QTY"))),
                    Decimal(str(cb.get(t, "TR-AVG-PRICE"))), Decimal(str(cb.get(t, "TR-PRINCIPAL"))),
                    Decimal(str(cb.get(t, "TR-COMMISSION"))), Decimal(str(cb.get(t, "TR-SEC-FEE"))),
                    Decimal(str(cb.get(t, "TR-TAF-FEE"))), Decimal(str(cb.get(t, "TR-NET-AMOUNT"))),
                    cb.get(t, "TR-CURR-STATUS").strip(), cb.get(t, "TR-CURR-STAGE").strip())
            if x is None or tuple(x[1:13]) != want:
                ok = False
                print("  mismatch", cb.get(t, "TR-TRADE-ID"), x, want)
        check("18 PG values = TRDMAST values", True, ok)
        gt1 = [x for x in rows if x[1] == "AC00004417" and x[3] == "TFAC"]
        check("18 GT-001 (TRD-EX-1) principal / commission / net",
              [(Decimal("52716.00"), Decimal("127.72"), Decimal("52843.72"))],
              [(x[6], x[7], x[10]) for x in gt1])
        gt3 = [x for x in rows if x[1] == "AC00003388"]
        check("18 GT-003 (TRD-EX-4) sell: SEC / TAF / net",
              [(Decimal("2.64"), Decimal("0.14"), Decimal("94547.50"))], [(x[8], x[9], x[10]) for x in gt3])
        ch = pg("SELECT trade_id, charge_type, amount FROM wcl_trd.trd_charge WHERE run_id LIKE %s", RUN)
        comm = {c[0] for c in ch if c[1] == "COMM"}
        check("18 COMM row for every trade", sorted(byid), sorted(comm))
        sells = {x[0] for x in rows if x[2] == "S"}
        check("18 SEC + TAF rows exactly on sells", (sells, sells),
              ({c[0] for c in ch if c[1] == "SEC"}, {c[0] for c in ch if c[1] == "TAF"}))
        sums: dict[str, Decimal] = {}
        for c in ch:
            sums[c[0]] = sums.get(c[0], Decimal(0)) + c[2]
        check("18 charge rows sum to commission + SEC + TAF + other", True,
              all(sums[x[0]] == x[7] + x[8] + x[9] for x in rows))
        _, lines = report(work, RPT)
        check("18 report: committed, rows upserted", True,
              has(lines, "SYNC OUTCOME", "COMMITTED") and has(lines, "TRD_TRADE ROWS UPSERTED", str(len(filled))))
        check("18 report: charge rows", True, has(lines, "TRD_CHARGE ROWS WRITTEN", str(len(ch))))

        r = run("job", "JTRDDBMR", "--bdate", "20260318")
        check("18 rerun OK, MAXCC 0", (0, True), (r.returncode, "MAXCC=0000" in r.stdout + r.stderr))
        rows2 = pg("SELECT trade_id, principal, net_amount, upd_seq FROM wcl_trd.trd_trade WHERE run_id LIKE %s "
                   "ORDER BY 1", RUN)
        check("18 rerun same values", [(x[0], x[6], x[10]) for x in rows], [x[:3] for x in rows2])
        check("18 rerun UPD_SEQ 2", {2}, {x[3] for x in rows2})
        check("18 rerun does not duplicate charges", len(ch),
              len(pg("SELECT 1 FROM wcl_trd.trd_charge WHERE run_id LIKE %s", RUN)))

        cleanup()
        # an unreachable database (the local PG may trust any password)
        os.environ["DATASRC"] = "pgsql://localhost:5433/wc_no_such_db"
        run = runner(work, ROOT / "tests/golden/inbound")
        r = run("job", "JTRDDBMR", "--bdate", "20260318")
        o = r.stdout + r.stderr
        check("bad datasource: MAXCC 8", True, "MAXCC=0008" in o)
        _, lines = report(work, RPT)
        check("bad datasource: report says ROLLED BACK", True, has(lines, "SYNC OUTCOME", "ROLLED BACK"))
        check("bad datasource: nothing written", 0,
              len(pg("SELECT 1 FROM wcl_trd.trd_trade WHERE run_id LIKE %s", RUN)))
    finally:
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            os.environ.pop(k, None)
        for k, v in saved.items():
            if v is not None:
                os.environ[k] = v
        try:
            cleanup()
        except Exception as e:  # noqa: BLE001
            print("cleanup:", e)
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
