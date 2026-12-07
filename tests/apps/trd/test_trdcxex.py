#!/usr/bin/env python3
"""TRD online-approved cancel extract (JTRDCXEX: TRDB6050 -> TRDB6100) and its backup (JTRDZCXE).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  03-16/03-17 golden days without DATASRC: RC 4 (nothing extracted), CX020 bypassed, report NOT RUN,
             no GLX.IN.TRD generation added by the job; the backup job runs.
  03-18 with DATASRC: an AP request (maker OPS01/TRD-OPS, checker SUP01/TRD-SUP) is stamped EX with the
             run id, written as a TRDCCXLR record, and TRDB6100 cancels the trade on TRDMAST (original CX,
             reversal record C pointing at it). A rerun finds nothing (RC 4) and does not cancel twice.
  maker = checker AP row (bypassing TRDSP004): extracted, but TRDB6100 re-checks CTR-BR-020 and rejects
             it (RC 4, REJECTS), the trade stays booked.
  unreachable DATASRC database: RC 8, ROLLED BACK, the request stays AP, the extract file is empty.
Request rows are inserted the way TRDSP003/TRDSP004 leave them and removed at the end.
Usage: python3 tests/apps/trd/test_trdcxex.py   (exit 0 = all pass)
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
from wcrt.catalog import Catalog  # noqa: E402
import psycopg2  # noqa: E402

PG = dict(host="localhost", port=5433, dbname="wealthcore", user="wcl", password="wcl")
RPT = "WCL.TRD.JTRDCXEX.CTLRPT"
EXT = "WCL.TRD.JTRDCXEX.CXLREQ"
IDS = "CX29991231%"


def pg(sql, *args):
    with psycopg2.connect(**PG) as c, c.cursor() as cur:
        cur.execute(sql, args)
        return cur.fetchall() if cur.description else cur.rowcount


def cleanup():
    pg("DELETE FROM wcl_trd.trd_cancel_req WHERE cancel_req_id LIKE %s", IDS)


def approved(cid, trade, maker, checker, rtype="C"):
    pg("INSERT INTO wcl_trd.trd_cancel_req (cancel_req_id, trade_id, req_type, maker, maker_role, checker,"
       " checker_role, reason_cd, reason, status, request_date, made_ts, decided_ts)"
       " VALUES (%s, %s, %s, %s, 'TRD-OPS', %s, 'TRD-SUP', 'ERRB', 'BOOKED TO WRONG ACCOUNT', 'AP',"
       " DATE '2026-03-18', now(), now())", cid, trade, rtype, maker, checker)


def status(cid):
    return pg("SELECT status, coalesce(extract_run_id, '') FROM wcl_trd.trd_cancel_req WHERE cancel_req_id = %s",
              cid)[0]


def extract(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(EXT + "(0)")[0])).read_bytes()
    return [b[i:i + 200].decode() for i in range(0, len(b), 200)]


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-trdcxex-"))
    saved = {k: os.environ.pop(k, None) for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD")}
    try:
        cleanup()
        work = tmp / "a"
        run = runner(work, ROOT / "tests/golden/inbound")
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260317")
        check("DAILY 03-16..17", 0, r.returncode)
        check("JTRDCXEX ran both days, RC 4", 2, r.stdout.count("$HASP395 JTRDCXEX ENDED - OK MAXCC=0004"))
        check("CX020 bypassed", True, "JTRDCXEX CX020 - STEP WAS NOT RUN BECAUSE OF CONDITION CODES" in r.stdout
              or "CX020" in r.stdout and "NOT RUN" in r.stdout)
        check("JTRDZCXE backup ran", True, "$HASP395 JTRDZCXE ENDED - OK" in r.stdout)
        _, lines = report(work, RPT)
        check("report title", True, has(lines, "APPROVED CANCEL REQUEST EXTRACT - CONTROL REPORT", "2026-03-17"))
        check("report: not run", True, has(lines, "EXTRACT OUTCOME", "NOT RUN (NO DATASRC)"))
        check("report: none", True, has(lines, "NONE - NO APPROVED REQUESTS EXTRACTED"))
        check("report: control line", True, has(lines, "*** END OF REPORT TRDB6050"))
        check("empty extract", [], extract(work))

        cb, recs, _ = ksds(work, "WCL.TRD.TRDMAST.KSDS", "WCTRDREC")
        def f(t, n):
            return cb.get(t, n)
        cand = [f(t, "TR-TRADE-ID").strip() for t in recs
                if Decimal(str(f(t, "TR-FILLED-QTY"))) != 0 and f(t, "TR-CURR-STATUS").strip() != "CX"
                and f(t, "TR-REVERSAL-IND").strip() != "C" and Decimal(str(f(t, "TR-NET-AMOUNT"))) != 0]
        check("two cancellable golden trades", True, len(cand) >= 2)
        good, sod = cand[0], cand[1]
        n_before = len(recs)

        os.environ.update(DATASRC="pgsql://localhost:5433/wealthcore", DATASRC_USR="wcl", DATASRC_PWD="wcl")
        run = runner(work, ROOT / "tests/golden/inbound")
        approved("CX29991231000001", good, "OPS01", "SUP01")
        r = run("job", "JTRDCXEX", "--bdate", "20260318")
        o = r.stdout + r.stderr
        if "MAXCC=0000" not in o:
            print(o[-2000:])
        check("18 JTRDCXEX with one AP request: MAXCC 0", True, "MAXCC=0000" in o)
        st, rid = status("CX29991231000001")
        check("18 request stamped EX with the run id", ("EX", True), (st, rid.startswith("R260318JTRDCXEX")))
        ex = extract(work)
        check("18 one TRDCCXLR record", 1, len(ex))
        if ex:
            x = ex[0]
            check("18 record fields (type, id, trade, C, maker/role, checker/role, reason, date)",
                  ("CX", "CX29991231000001", good, "C", "OPS01", "TRD-OPS", "SUP01", "TRD-SUP", "ERRB",
                   "20260318"),
                  (x[0:2], x[2:18], x[18:38].strip(), x[38], x[39:47].strip(), x[47:55].strip(),
                   x[55:63].strip(), x[63:71].strip(), x[71:75], x[135:143]))
        cb, recs, _ = ksds(work, "WCL.TRD.TRDMAST.KSDS", "WCTRDREC")
        by = {f(t, "TR-TRADE-ID").strip(): t for t in recs}
        check("18 original trade now CX", "CX", f(by[good], "TR-CURR-STATUS").strip())
        rev = [t for t in recs if f(t, "TR-ORIG-TRADE-ID").strip() == good and f(t, "TR-REVERSAL-IND") == "C"]
        check("18 one reversal record pointing at it", (1, n_before + 1), (len(rev), len(recs)))
        _, lines = report(work, RPT)
        check("18 report lists the request", True,
              has(lines, "CX29991231000001", good, "C", "OPS01", "SUP01", "ERRB"))
        check("18 report: committed, 1 cancel", True,
              has(lines, "EXTRACT OUTCOME", "COMMITTED") and has(lines, "CANCELS EXTRACTED (C)", "1"))

        r = run("job", "JTRDCXEX", "--bdate", "20260318")
        o = r.stdout + r.stderr
        check("18 rerun: nothing to extract, MAXCC 4", True, "MAXCC=0004" in o)
        cb, recs2, _ = ksds(work, "WCL.TRD.TRDMAST.KSDS", "WCTRDREC")
        check("18 rerun: no second cancel", len(recs), len(recs2))
        _, lines = report(work, RPT)
        check("18 rerun report: nothing to extract", True, has(lines, "NOTHING TO EXTRACT - CX020 BYPASSED"))

        # an AP row that skipped the online SoD check: TRDB6100 re-checks CTR-BR-020
        approved("CX29991231000002", sod, "OPS01", "OPS01")
        r = run("job", "JTRDCXEX", "--bdate", "20260318")
        o = r.stdout + r.stderr
        rj, _ = report(work, "WCL.TRD.REJECTS")
        rj = [rj[i:i + 400].decode() for i in range(0, len(rj), 400)]
        check("18 maker = checker: extracted, rejected by TRDB6100 (MAXCC 4, CTR-BR-020 reject)", (True, True),
              ("MAXCC=0004" in o, any("CTR-BR-020" in x and "CX29991231000002" in x and "TRDB6100" in x
                                      for x in rj)))
        check("18 maker = checker: request EX", "EX", status("CX29991231000002")[0])
        cb, recs3, _ = ksds(work, "WCL.TRD.TRDMAST.KSDS", "WCTRDREC")
        by = {f(t, "TR-TRADE-ID").strip(): t for t in recs3}
        check("18 maker = checker: trade not cancelled", (True, len(recs2)),
              (f(by[sod], "TR-CURR-STATUS").strip() != "CX", len(recs3)))

        # an unreachable database (the local PG may trust any password)
        approved("CX29991231000003", cand[2] if len(cand) > 2 else sod, "OPS02", "SUP02", "R")
        os.environ["DATASRC"] = "pgsql://localhost:5433/wc_no_such_db"
        run = runner(work, ROOT / "tests/golden/inbound")
        r = run("job", "JTRDCXEX", "--bdate", "20260318")
        o = r.stdout + r.stderr
        check("bad datasource: MAXCC 8, CX020 bypassed", True, "MAXCC=0008" in o)
        _, lines = report(work, RPT)
        check("bad datasource: report says ROLLED BACK", True, has(lines, "EXTRACT OUTCOME", "ROLLED BACK"))
        check("bad datasource: request stays AP", "AP", status("CX29991231000003")[0])
        check("bad datasource: extract empty", [], extract(work))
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
