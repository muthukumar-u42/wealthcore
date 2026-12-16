#!/usr/bin/env python3
"""TRD multi-asset trade enrichment check and cancel/rebill engine (JTRDENRC / TRDB3000).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  ENRICH on golden data at business date 2026-03-18: 6 booked trades re-derived, all match the
             booked values (principal 312,219.00, AI 1,341.67, commission 728.66, net 313,591.01).
  BOTH with six cancel / rebill requests:
             rebill 0417 quantity 1,200 (cancel 0052 + rebill 0053, net 50,732.97),
             cancel 0612, cancel 0613 maker = checker (CTR-BR-020 reject),
             rebill 0611 without a correction (CTR-BR-022 reject), cancel 0398,
             rebill 0421 price 101.50 to account AC00004417 (net 103,091.67, 60/40 split).
             RC 4 (two rejects). Request log and rebill economics on the control report.
  ENRICH for one account (ACCT=AC00004417) selects only that account's trades.
Usage: python3 tests/apps/trd/test_trdenrc.py   (exit 0 = all pass)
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
from wcrt.copybook import Copybook  # noqa: E402

CTL = "WCL.TRD.JTRDENRC.ENRCTL"
CXLOUT = "WCL.TRD.JTRDENRC.CXLOUT"


def comp3(value, digits, scale, nbytes):
    d = Decimal(str(value)).quantize(Decimal(1).scaleb(-scale))
    n = int(abs(d) * (10 ** scale))
    s = str(n).rjust(digits, "0") + ("D" if d < 0 else "C")
    if len(s) % 2:
        s = "0" + s
    return bytes.fromhex(s).rjust(nbytes, b"\x00")


def req(rid, tid, typ, maker="TOPS0012", checker="TSUP0003", qty=0, price=0, acct="", date=20260318):
    cb = Copybook.load(ROOT / "mainframe/copybooks/TRDCCXLR.cpy")
    r = bytearray(cb.new())
    for k, v in {"CX-REC-TYPE": "CX", "CX-REQUEST-ID": rid, "CX-TRADE-ID": tid, "CX-TYPE": typ,
                 "CX-MAKER": maker, "CX-MAKER-ROLE": "TRD-OPS", "CX-CHECKER": checker,
                 "CX-CHECKER-ROLE": "TRD-SUP", "CX-REASON-CD": "ERRP", "CX-REASON-TEXT": "TEST REQUEST",
                 "CX-REQUEST-DATE": date}.items():
        cb.put(r, k, v)
    r[143:152] = comp3(qty, 17, 4, 9)
    r[152:160] = comp3(price, 15, 6, 8)
    r[160:170] = acct.ljust(10).encode()
    return bytes(r)


REQUESTS = [
    req("RBQ2604010000001", "WC20260316ORD0000417", "R", qty=1200),
    req("CXL2604010000002", "WC20260316ORD0000612", "C"),
    req("CXL2604010000003", "WC20260316ORD0000613", "C", checker="TOPS0012"),
    req("RBQ2604010000004", "WC20260316ORD0000611", "R"),
    req("CXL2604010000005", "WC20260316ORD0000398", "C"),
    req("RBQ2604010000006", "WC20260316ORD0000421", "R", price="101.50", acct="AC00004417"),
]


def spool(work, r):
    """Program displays of the newest JTRDENRC run."""
    runs = sorted((Path(work) / "spool").iterdir(), key=lambda p: p.stat().st_mtime)
    for d in reversed(runs):
        f = d / "ENRC.TR010.SYSOUT.txt"
        if f.exists():
            return f.read_text()
    return ""


def put_requests(work, rows):
    c = Catalog(work)
    gens = c.all_gens("WCL.TRD.IN.CXLREQ")
    n = max([int(g.split(".G")[-1][:4]) for g in gens] or [0]) + 1
    c.roll_in("WCL.TRD.IN.CXLREQ", n, 200)
    Path(c.path(c.gen_name("WCL.TRD.IN.CXLREQ", n))).write_bytes(b"".join(rows))
    c.save()


def trades(work):
    cb, recs, _ = ksds(work, "WCL.TRD.TRDMAST.KSDS", "WCTRDREC")
    out = {}
    for r in recs:
        out[cb.get(r, "TR-TRADE-ID").strip()] = {f: str(cb.get(r, f)).strip() for f in (
            "TR-CURR-STATUS", "TR-REVERSAL-IND", "TR-ORIG-TRADE-ID", "TR-ACCOUNT-NO",
            "TR-FILLED-QTY", "TR-AVG-PRICE", "TR-PRINCIPAL", "TR-COMMISSION", "TR-NET-AMOUNT")}
    return out


def gdg_records(work, gdg, lrecl):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(gdg + "(0)")[0])).read_bytes()
    return [b[i:i + lrecl] for i in range(0, len(b), lrecl)]


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-trdenrc-"))
    try:
        work = tmp / "a"
        run = runner(work, ROOT / "tests/golden/inbound")
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260317")
        check("DAILY 03-16..17", 0, r.returncode)
        before = trades(work)
        # no cancel feed landed yet on 03-18: give the optional CXLREQ input an empty generation
        put_requests(work, [])

        r = run("job", "JTRDENRC", "--sym", "SPARM=ENRICH")
        o = r.stdout + spool(work, r)
        check("ENRICH 03-18 RC 0", True, "$HASP395 JTRDENRC ENDED - OK MAXCC=0000" in o)
        check("ENRICH counts", True,
              "TRDB3000 ENRICHED +0000000006 MATCHED +0000000006 DIFFER +0000000000 NOT BOOKED +0000000003" in o)
        check("ENRICH does not rewrite TRDMAST", before, trades(work))
        _, c = report(work, CTL)
        check("control title", True, has(c, "TRD MULTI-ASSET ENRICHMENT AND CANCEL/REBILL CONTROL"))
        check("summary", True, has(c, "TRADES ENRICHED", "6") and has(c, "MATCHED BOOKED VALUES", "6")
              and has(c, "DIFFER FROM BOOKED VALUES", "0"))
        check("derived totals", True, has(c, "PRINCIPAL", "312,151.00") and has(c, "ACCRUED INTEREST", "1,341.67")
              and has(c, "NET AMOUNT DERIVED", "313,591.01") and has(c, "NET DIFFERENCE", "0.00"))
        check("bond detail", True, has(c, "WC20260316ORD0000421", "NWND31", "101,375.00", "92", "1,341.67",
                                       "4.9474", "YTM"))
        check("charge detail totals", True, has(c, "TOTALS", "728.66", "0.00", "728.66"))
        check("execution profile multi venue", True, has(c, "VENUES XNYS,XNAS"))
        check("account summary page not split", True,
              any("BY ACCOUNT" in x for x in c) and
              not any(x.startswith("1") and "PAGE" in x for x in
                      c[next(i for i, x in enumerate(c) if "BY ACCOUNT" in x) + 1:
                        next(i for i, x in enumerate(c) if "BY ACCOUNT" in x) + 3]))

        r = run("job", "JTRDENRC", "--sym", "SPARM=ENRICH/ACCT=AC00004417")
        o = r.stdout + spool(work, r)
        check("ENRICH account selection", True, "MATCHED +0000000001" in o or "ENRICHED +0000000001" in o)

        put_requests(work, REQUESTS)
        r = run("job", "JTRDENRC", "--sym", "SPARM=BOTH")
        o = r.stdout + spool(work, r)
        check("BOTH RC 4 (two rejects)", True, "$HASP395 JTRDENRC ENDED - OK MAXCC=0004" in o)
        check("request counts", True,
              "TRDB3000 REQUESTS +0000000006 CANCELS +0000000004 REBILLS +0000000002 REJECTED +0000000002" in o)
        check("maker-checker reject", True, "REQUEST CXL2604010000003 WC20260316ORD0000613 REJECTED CTR-BR-020" in o)
        check("rebill without correction reject", True,
              "REQUEST RBQ2604010000004 WC20260316ORD0000611 REJECTED CTR-BR-022" in o)
        t = trades(work)
        check("0417 original cancelled", "CX", t["WC20260316ORD0000417"]["TR-CURR-STATUS"])
        check("0613 untouched by rejected request", "JP", t["WC20260316ORD0000613"]["TR-CURR-STATUS"])
        check("0611 untouched by rejected rebill", before["WC20260316ORD0000611"], t["WC20260316ORD0000611"])
        rb = t.get("WC20260318TRD0000053", {})
        check("rebill 0417", ("R", "WC20260316ORD0000417", "1200.0000", "50607.36", "125.61", "50732.97"),
              tuple(rb.get(f) for f in ("TR-REVERSAL-IND", "TR-ORIG-TRADE-ID", "TR-FILLED-QTY", "TR-PRINCIPAL",
                                        "TR-COMMISSION", "TR-NET-AMOUNT")))
        rb = t.get("WC20260318TRD0000057", {})
        check("bond rebill 0421 to new account", ("R", "AC00004417", "101.500000", "101500.00", "103091.67"),
              tuple(rb.get(f) for f in ("TR-REVERSAL-IND", "TR-ACCOUNT-NO", "TR-AVG-PRICE", "TR-PRINCIPAL",
                                        "TR-NET-AMOUNT")))
        for cid in ("WC20260318TRD0000052", "WC20260318TRD0000054", "WC20260318TRD0000055", "WC20260318TRD0000056"):
            check(f"cancel record {cid}", "C", t.get(cid, {}).get("TR-REVERSAL-IND"))
        cb = Copybook.load(ROOT / "mainframe/copybooks/WCTRDREC.cpy")
        out = gdg_records(work, CXLOUT, 3000)
        check("CXLOUT holds cancels and rebills (+ header/trailer)", 8, len(out))
        _, c = report(work, CTL)
        check("cancel/rebill summary", True, has(c, "CANCELS APPLIED", "4") and has(c, "REBILLS APPLIED", "2")
              and has(c, "REQUESTS REJECTED", "2") and has(c, "STREET LEG TO ERROR ACCOUNT", "4"))
        check("request log rebill", True,
              has(c, "RBQ2604010000001 R WC20260316ORD0000417", "RBIL", "WC20260318TRD0000052",
                  "WC20260318TRD0000053"))
        check("request log reject", True, has(c, "CXL2604010000003 C WC20260316ORD0000613 TOPS0012 TOPS0012", "REJ"))
        check("rebill economics 0417", True,
              has(c, "WC20260316ORD0000417 WC20260318TRD0000053", "52,843.72", "50,732.97", "-2,110.75"))
        check("rebill economics 0421 account change", True,
              has(c, "WC20260316ORD0000421 WC20260318TRD0000057", "102,966.67", "103,091.67", "125.00",
                  "AC00006120 > AC00004417"))
        check("net change from rebills", True, has(c, "NET CHANGE FROM REBILLS", "-1,985.75"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
