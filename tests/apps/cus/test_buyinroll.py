#!/usr/bin/env python3
"""Buy-in close rolls through SETTLED (STLB3100 -> POSB1150 / CUSB1100).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Trade WC20260316ORD0000398 (AC00003388 sells 800 BLPK) is cancelled on 03-18 after the customer's
shares were found restricted at TRAN; STL moves the open delivery to the fail account ERR00001
and JSTLBYIN executes buy-in B26031900000001 on 03-19 (settle 03-20).
DAILY 2026-03-16 .. 2026-03-20:
  STLB3100 closes the fail on 03-20 and now writes a SETTLED(+1) copy on ERR00001, method BYIN.
  POSB1150 journals the close on SDROLL with a zero delta (receipt = delivery; no position needed).
  CUSB1100 posts two LOCMOVE legs on ERR00001: 1 STRT -> DTC 800, 2 DTC -> STRT 800 (net zero).
  The customer is untouched: AC00003388 BLPK SD 1,100, TRAN location 1,100.
Rerun of JCUSLOCP and JPOSSDRL on 03-20 posts / rolls nothing twice.
Usage: python3 tests/apps/cus/test_buyinroll.py   (exit 0 = all pass)
"""
from __future__ import annotations
import shutil, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cus", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cuslocp import N, check, runner, locs, sd, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402

TID = "WC20260316ORD0000398"


def busdt(work, data=None):
    """Read (or put back) the business-date record, so a job can be rerun on the date it ran."""
    p = Path(Catalog(work).path("WCL.REF.BUSDT"))
    if data is None:
        return p.read_bytes()
    p.write_bytes(data)


def settled(work):
    cat = Catalog(work)
    cb = Copybook.load(ROOT / "mainframe/copybooks/WCTRDREC.cpy")
    b = Path(cat.path(cat.resolve("WCL.STL.JSTLSETL.SETTLED(0)")[0])).read_bytes()
    n = cb.lrecl
    out = []
    for i in range(0, len(b), n):
        r = b[i:i + n]
        if r[:2] in (b"HD", b"TL"):
            continue
        out.append((cb.get(r, "TR-TRADE-ID").strip(), cb.get(r, "TR-ACCOUNT-NO").strip(),
                    cb.get(r, "TR-SETTLE-METHOD").strip(), N(cb.get(r, "TR-FILLED-QTY"))))
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-buyinroll-"))
    try:
        work = tmp / "a"
        run = runner(work)
        check("init", 0, run("init").returncode)
        r = run("days", "20260316", "20260319")
        check("DAILY 2026-03-16 .. 03-19", 0, r.returncode)
        check("03-19: customer BLPK SD 1,100", "1100", sd(work).get(("AC00003388", "BLPK")))
        bd20 = busdt(work)
        r = run("days", "20260320", "20260320")
        check("DAILY 2026-03-20", 0, r.returncode)
        for j in ("JSTLSETL", "JCUSLOCP", "JPOSSDRL"):
            check(f"{j} ran OK", True, f"$HASP395 {j} ENDED - OK" in r.stdout)
        st = [x for x in settled(work) if x[0] == TID]
        check("SETTLED(0) carries 398 once", 1, len(st))
        check("on the fail account, method BYIN, 800", f"{TID} ERR00001 BYIN 800",
              " ".join(st[0]) if st else "")
        s = sd(work)
        check("customer AC00003388 BLPK SD unchanged", "1100", s.get(("AC00003388", "BLPK")))
        check("no ERR00001 BLPK position created", None, s.get(("ERR00001", "BLPK")))
        lc = locs(work)
        check("customer BLPK TRAN location unchanged", "1100", lc.get(("AC00003388", "BLPK", "TRAN")))
        check("ERR00001 BLPK DTC nets to 0", "0", lc.get(("ERR00001", "BLPK", "DTC"), "0"))
        cb, recs, _ = ksds(work, "WCL.CUS.LOCMOVE.KSDS", "CUSCMOVE")
        legs = sorted((int(cb.get(x, "MV-LEG")), cb.get(x, "MV-ACCOUNT-NO").strip(),
                       cb.get(x, "MV-FROM-LOC").strip(), cb.get(x, "MV-TO-LOC").strip(),
                       N(cb.get(x, "MV-QTY")), cb.get(x, "MV-SOURCE").strip())
                      for x in recs if cb.get(x, "MV-SOURCE-REF").strip() == TID)
        check("2 LOCMOVE legs for 398", 2, len(legs))
        check("leg 1 receipt STRT -> DTC 800 BYIN", "1 ERR00001 STRT DTC 800 BYIN",
              " ".join(map(str, legs[0])) if legs else "")
        check("leg 2 delivery DTC -> STRT 800 BYIN", "2 ERR00001 DTC STRT 800 BYIN",
              " ".join(map(str, legs[1])) if len(legs) > 1 else "")
        cb, recs, _ = ksds(work, "WCL.POS.SDROLL.KSDS", "POSCSDRL")
        sr = [x for x in recs if cb.get(x, "SR-TRADE-ID").strip() == TID]
        check("SDROLL journals 398 with delta 0", "ERR00001 0",
              f"{cb.get(sr[0], 'SR-ACCOUNT-NO').strip()} {N(cb.get(sr[0], 'SR-QTY-DELTA'))}" if sr else "")
        later = busdt(work)
        busdt(work, bd20)
        r1 = run("job", "JCUSLOCP", "--bdate", "20260320")
        r2 = run("job", "JPOSSDRL", "--bdate", "20260320")
        busdt(work, later)
        check("rerun on 03-20 ends OK RC 0", True, "JCUSLOCP ENDED - OK MAXCC=0000" in r1.stdout
              and "JPOSSDRL ENDED - OK MAXCC=0000" in r2.stdout)
        sp = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*.txt")
                     if "R260320JCUSLOCP2" in str(p) or "R260320JPOSSDRL2" in str(p))
        check("rerun posts / rolls nothing again", True, "POSTED 0000000" in sp and "ROLLED 0000000" in sp)
        cb, recs, _ = ksds(work, "WCL.CUS.LOCMOVE.KSDS", "CUSCMOVE")
        check("rerun: still 2 legs for 398", 2,
              sum(1 for x in recs if cb.get(x, "MV-SOURCE-REF").strip() == TID))
        check("rerun: ERR00001 BLPK DTC still 0", "0",
              locs(work).get(("ERR00001", "BLPK", "DTC"), "0"))
        check("rerun: customer SD still 1,100", "1100", sd(work).get(("AC00003388", "BLPK")))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
