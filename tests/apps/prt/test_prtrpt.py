#!/usr/bin/env python3
"""PRT valuation, TWR, model drift + daily reports and report backups.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Jobs: JPRTVALU (PRTB1100), JPRTPERF (PRTB2100), JPRTDRFT (PRTB3200), JPRTRTRN (PRTR8100),
JPRTRDEC (PRTR8200), JPRTZRTN / JPRTZRDC (report backups).
Synthetic advisory (AD) accounts added on top of the golden data after init (golden prices:
ZLVG3X ET 25.00, NWND31 CB 101.375 per 100 face):
  AC00020001 BAL60355  ZLVG3X 26,000 = 650,000.00, NWND31 300,000 face = 304,125.00,
                       cash 20,000 + sweep 25,875 -> AV 1,000,000.00; EQ 65% (+5.00 = band,
                       not beyond), FI 30.4125% (-4.5875), CA 4.5875% -> IN-BAND (PRT-EX-4).
  AC00020002 BAL6035T  same holdings, 4-point band -> EQ out -> QUEUED; target trades
                       EQ -50,000.00, FI +45,875.00, CA +4,125.00 (PRT-BR-021, DRIFTOUT to ORD).
  AC00020003 BAL6035T  ZLVG3X 700 = 17,500.00, NWND31 6,000 = 6,082.50, cash 417.50 ->
                       AV 24,000.00 < model minimum 25,000 -> BELOWMIN.
  AC00020004 BAL6035T  same as AC00020002 + a next-day ACH deposit of 20,000 accepted on 03-16
                       (pending credit) -> DEFERRED; 03-17 the deposit clears (start-of-day flow,
                       day 7,800 / 1,020,000 = +0.7647%) -> QUEUED.
  AC00003388 BAL60355  not advisory (CA) -> PRT-BR-021 RC 4 reject, no drift row.
  AC00020005 (no model) ZLVG3X 40,000 = 1,000,000.00 on 03-16 (inception); 03-17 ZLVG3X 25.30
                       -> 1,012,000.00, day +1.2000%; 03-18 same-day ACH deposit 100,000 and
                       ZLVG3X 25.6325 -> EMV 1,125,300.00, day (1,125,300 - 1,012,000 - 100,000)
                       / 1,112,000 = +1.1960% (9.88% of BMV: not a large flow); MTD 2.4104% (PRT-EX-1).
  AC00020003 also gets a same-day ACH deposit of 5,000 on 03-17: EMV 29,210.00, day
                       210 / 29,000 = +0.7241%, a large flow (20.8333% of BMV > 10%, PRT-BR-013).
  AC00020006 (no model) TOLX 200: 03-17 TOLX close +16.2% is PENDING-REVIEW (REF-EX-5) -> valued at the
                       prior approved 50.00 = 10,000.00, PRC-HELD price decision (PRT-BR-002).
Golden: AC00009020 (margin, AV -50,000) -> no positive base (PRT-BR-010 RC 4).
Rerun of JPRTVALU / JPRTPERF / JPRTDRFT (03-19) changes no value, return or drift.
Backups: JPRTZRTN / JPRTZRDC DLY copy = report, BKCTL verified for 03-18.
Usage: python3 tests/apps/prt/test_prtrpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, sys, tempfile
from decimal import Decimal as D
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from test_cshach import feed, A  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402

TRN, DEC = "WCL.PRT.JPRTRTRN.TRNRPT", "WCL.PRT.JPRTRDEC.DECRPT"
JOBS = ("JPRTVALU", "JPRTPERF", "JPRTDRFT", "JPRTRTRN", "JPRTRDEC", "JPRTZRTN", "JPRTZRDC")
# account: (ZLVG3X shares, NWND31 face, cash, sweep, model)
ACCTS = {"AC00020001": (26000, 300000, 20000, 25875, "BAL60355"),
         "AC00020002": (26000, 300000, 45875, 0, "BAL6035T"),
         "AC00020003": (700, 6000, D("417.50"), 0, "BAL6035T"),
         "AC00020004": (26000, 300000, 45875, 0, "BAL6035T"),
         "AC00020005": (40000, 0, 0, 0, None),
         "AC00020006": (0, 0, 0, 0, None)}


def px(sec, d, p):
    return [{"PI-SECURITY-ID": sec, "PI-SOURCE": s, "PI-PRICE-DATE": int(d), "PI-PRICE": p,
             "PI-VOLUME": 900000} for s in ("XCLS", "CONS")]


def inbox(tmp):
    ib = tmp / "inbox"
    shutil.copytree(ROOT / "tests/golden/inbound", ib)
    p = ib / "20260317/prices.yaml"
    doc = yaml.safe_load(p.read_text())
    doc["records"] += px("ZLVG3X", "20260317", 25.30)
    p.write_text(yaml.safe_dump(doc, sort_keys=False))
    doc = dict(doc, records=px("ZLVG3X", "20260318", 25.6325))
    (ib / "20260318/prices.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))
    feed(ib, "20260316", [A("AC2603160401", "AC00020004", "D", 20000)])
    feed(ib, "20260317", [A("AC2603170403", "AC00020003", "D", 5000, "Y", 93000)])
    feed(ib, "20260318", [A("AC2603180405", "AC00020005", "D", 100000, "Y", 93000)])
    return ib


def clone(work, cluster, cpy, keyf, src, mods):
    """Copy the src record once per account in mods, applying each field dict."""
    cb, recs, save = ksds(work, cluster, cpy)
    base = next(r for r in recs if cb.get(r, keyf).strip() == src)
    for acct, f in mods.items():
        r = bytearray(base)
        cb.put(r, keyf, acct)
        for k, v in f.items():
            cb.put(r, k, v)
        recs.append(r)
    save(recs)


def fixture(work):
    clone(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", "AC-ACCOUNT-NO", "AC00004417",
          {a: {"AC-ACCT-TYPE": "AD"} for a in ACCTS})
    z = {"CB-SWEEP-BAL": 0, "CB-PENDING-CREDIT": 0, "CB-PENDING-DEBIT": 0, "CB-MARGIN-DEBIT": 0}
    clone(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", "CB-ACCOUNT-NO", "AC00004417",
          {a: dict(z, **{"CB-CASH-BAL": v[2], "CB-SWEEP-BAL": v[3]}) for a, v in ACCTS.items()})
    cb, recs, save = ksds(work, "WCL.POS.POSMAST.KSDS", "POSCPOSM")
    base = recs[0]
    for a, (sh, face, *_rest) in ACCTS.items():
        for sec, q, basis in (("ZLVG3X", sh, sh * 25), ("NWND31", face, D(face) * D("1.01375"))):
            if not q:
                continue
            r = bytearray(base)
            for k, v in {"PM-ACCOUNT-NO": a, "PM-SECURITY-ID": sec, "PM-TD-QTY": q, "PM-SD-QTY": q,
                         "PM-PENDING-BUY": 0, "PM-PENDING-SELL": 0, "PM-SHORT-QTY": 0,
                         "PM-TOTAL-BASIS": basis, "PM-OPEN-LOT-CNT": 1, "PM-LAST-ACTIVITY": 20260313,
                         "PM-LAST-TRADE-ID": "SEED"}.items():
                cb.put(r, k, v)
            recs.append(r)
    r = bytearray(recs[-1])
    for k, v in {"PM-ACCOUNT-NO": "AC00020006", "PM-SECURITY-ID": "TOLX", "PM-TD-QTY": 200,
                 "PM-SD-QTY": 200, "PM-TOTAL-BASIS": 9800}.items():
        cb.put(r, k, v)
    recs.append(r)
    save(recs)
    cb, recs, save = ksds(work, "WCL.PRT.ACCTMDL.KSDS", "PRTCAMDL")
    for a, m in [(a, v[4]) for a, v in ACCTS.items() if v[4]] + [("AC00003388", "BAL60355")]:
        recs.append(cb.new({"MA-ACCOUNT-NO": a, "MA-MODEL-ID": m, "MA-STATUS": "A",
                            "MA-EFF-DATE": 20260301, "MA-ASSIGNED-BY": "ADVSR001"}))
    save(recs)


def ran(r, label):
    for j in JOBS:
        check(f"{label} {j} ran", True, f"$HASP395 {j} ENDED" in r.stdout)


def drift_rows(lines, acct):
    i = next(n for n, x in enumerate(lines) if x.startswith(" " + acct + " MODEL"))
    return [" ".join(x.split()) for x in lines[i:i + 4]]


def av(work, acct, d):
    cb, recs, _ = ksds(work, "WCL.PRT.ACCTVAL.KSDS", "PRTCAVAL")
    r = next(x for x in recs if cb.get(x, "AV-ACCOUNT-NO") == acct and cb.get(x, "AV-VAL-DATE") == d)
    return tuple(str(cb.get(r, f)) for f in ("AV-ACCT-VALUE", "AV-BMV", "AV-RET-NET", "AV-MTD-NET",
                                               "AV-YTD-NET", "AV-PERF-STATUS"))


def state(work):
    out = []
    for cl, cpy, run_f in (("WCL.PRT.ACCTVAL.KSDS", "PRTCAVAL", ("AV-VALUE-RUN-ID", "AV-PERF-RUN-ID")),
                           ("WCL.PRT.RETURNS.KSDS", "PRTCRETN", ("PF-RUN-ID",)),
                           ("WCL.PRT.DRIFT.KSDS", "PRTCDRFT", ("DR-RUN-ID",)),
                           ("WCL.PRT.VALDLY.KSDS", "PRTCVALD", ("VD-RUN-ID",))):
        cb, recs, _ = ksds(work, cl, cpy)
        for r in recs:
            r = bytearray(r)
            for f in run_f:
                cb.put(r, f, "")
            out.append(bytes(r))
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-prtrpt-"))
    keep = os.environ.get("KEEP")
    try:
        work = tmp / "a"
        run = runner(work, inbox(tmp))
        check("init", 0, run("init").returncode)
        fixture(work)

        r = run("days", "20260316", "20260316")
        check("DAILY 03-16", 0, r.returncode)
        ran(r, "03-16")
        _, t = report(work, TRN)
        check("16 AC00020001 value, inception", True, has(
            t, "AC00020001 00002 954,125.00 45,875.00 0.00 1,000,000.00 0.00 0.0000 0.0000 0.0000 INCP"))
        check("16 AC00020003 value", True, has(t, "AC00020003 00002 23,582.50 417.50 0.00 24,000.00"))
        check("16 NWND31 clean MV + AI", True,
              has(t, "AC00020001 NWND31 CB FI 300,000.0000 101.375000 304,125.00 3,981.25 0.00"))
        check("16 ZLVG3X EQ bucket", True,
              has(t, "AC00020005 ZLVG3X ET EQ 40,000.0000 25.000000 1,000,000.00 0.00 0.00"))
        check("16 accounts valued", True, has(t, "ACCOUNTS VALUED 16"))
        _, d = report(work, DEC)
        check("16 AC00020001 IN-BAND (5.00 = band)", [
            "AC00020001 MODEL BAL60355 VALUE 1,000,000.00 IN-BAND IN BAND - NO REBALANCE",
            "EQ 65.0000 60.00 5.0000 8.33 5.00 / 25.00 N -50,000.00",
            "FI 30.4125 35.00 -4.5875 13.11 5.00 / 25.00 N 45,875.00",
            "CA 4.5875 5.00 -0.4125 8.25 5.00 / 25.00 N 4,125.00"], drift_rows(d, "AC00020001"))
        check("16 AC00020002 QUEUED + target trades", [
            "AC00020002 MODEL BAL6035T VALUE 1,000,000.00 QUEUED OUT OF BAND - QUEUED FOR REBALANCE (ORD)",
            "EQ 65.0000 60.00 5.0000 8.33 4.00 / 25.00 Y -50,000.00",
            "FI 30.4125 35.00 -4.5875 13.11 4.00 / 25.00 Y 45,875.00",
            "CA 4.5875 5.00 -0.4125 8.25 4.00 / 25.00 N 4,125.00"], drift_rows(d, "AC00020002"))
        check("16 AC00020003 BELOWMIN", True,
              has(d, "AC00020003 MODEL BAL6035T VALUE 24,000.00 BELOWMIN OUT OF BAND - BELOW MODEL MINIMUM"))
        check("16 AC00020003 EQ drift", True, has(d, "EQ 72.9167 60.00 12.9167 21.53 4.00 / 25.00 Y -3,100.00"))
        check("16 AC00020004 DEFERRED", True,
              has(d, "AC00020004 MODEL BAL6035T VALUE 1,000,000.00 DEFERRED OUT OF BAND - DEFERRED, CASH FLOW"))
        check("16 PRT-BR-021 non-advisory reject", True,
              has(d, "04 PRT-BR-021 JPRTDRFT PRTB3200 AC00003388 MODEL ON A NON-ADVISORY ACCOUNT - NO DRIFT"))
        check("16 inceptions", True, has(d, "PERFORMANCE INCEPTIONS 16"))
        check("16 drift summary", True, has(d, "MODELLED ACCOUNTS 4") and has(d, "IN BAND 1")
              and has(d, "QUEUED FOR REBALANCE 1") and has(d, "DEFERRED (PENDING FLOW) 1")
              and has(d, "BELOW MODEL MINIMUM 1"))
        cat = Catalog(work)
        b = Path(cat.path(cat.resolve("WCL.PRT.JPRTDRFT.DRIFT(0)")[0])).read_bytes()
        recs = [b[i:i + 300] for i in range(0, len(b), 300)]
        check("16 DRIFTOUT to ORD = HD + AC00020002 + TL",
              ["HDPRTDRIFT", "AC00020002", "TLPRTDRIFT"], [x[:10].decode() for x in recs])

        r = run("days", "20260317", "20260317")
        check("DAILY 03-17", 0, r.returncode)
        _, t = report(work, TRN)
        check("17 AC00020005 day +1.2000%", True, has(
            t, "AC00020005 00001 1,012,000.00 0.00 0.00 1,012,000.00 0.00 1.2000 1.2000 1.2000 CALC"))
        check("17 AC00020003 day with the 5,000 deposit", True,
              has(t, "AC00020003 00002", "29,210.00 5,000.00 0.7241"))
        _, d = report(work, DEC)
        check("17 TOLX prior price held", True, has(
            d, "AC00020006 TOLX PRC-HELD 50.000000", "10,000.00 PRIOR APPROVED PRICE HELD - REF REVIEW"))
        check("17 large flow AC00020003", True, has(
            d, "AC00020003 CALC 24,000.00 5,000.00 29,210.00 LARGE FLOW 20.8333% OF BMV"))
        check("17 no-positive-base AC00009020", True,
              has(d, "AC00009020 ZERO -50,000.00 0.00 -50,000.00 NO POSITIVE BASE - NO RETURN"))
        check("17 PRT-BR-002 reject listed", True,
              has(d, "PRT-BR-002", "JPRTVALU PRTB1100", "PRICE PENDING REVIEW - PRIOR PRICE HELD"))
        check("17 AC00020004 deposit cleared -> QUEUED", True,
              has(d, "AC00020004 MODEL BAL6035T VALUE 1,027,800.00 QUEUED"))
        check("17 AC00020004 flow at start of day", True,
              has(t, "AC00020004 00002", "1,027,800.00 20,000.00 0.7647"))
        check("17 summary", True, has(d, "PRIOR PRICE HELD 1") and has(d, "LARGE EXTERNAL FLOWS 1"))

        r = run("days", "20260318", "20260318")
        check("DAILY 03-18", 0, r.returncode)
        ran(r, "03-18")
        _, t = report(work, TRN)
        check("18 PRT-EX-1 day 1.1960 / MTD 2.4104", True, has(
            t, "AC00020005 00001 1,025,300.00 100,000.00 0.00 1,125,300.00 100,000.00 1.1960 2.4104 2.4104 CALC"))
        before = av(work, "AC00020005", 20260318)
        check("18 ACCTVAL AC00020005", ("1125300.00", "1012000.00", "0.0119604317", "0.0241039569",
                                        "0.0241039569", "CALC"), before)
        cb, recs, _ = ksds(work, "WCL.PRT.RETURNS.KSDS", "PRTCRETN")
        m = [x for x in recs if cb.get(x, "PF-ACCOUNT-NO") == "AC00020005" and cb.get(x, "PF-PERIOD-TYPE") == "M"]
        check("18 RETURNS M row TWR / flows", ("0.0241039569", "100000.00"),
              (str(cb.get(m[0], "PF-TWR-NET")), str(cb.get(m[0], "PF-FLOWS"))) if m else None)
        # restart: run the PRT chain for the next business date, then run it again
        for n in (1, 2):
            for j in ("JPRTVALU", "JPRTPERF", "JPRTDRFT"):
                r = run("job", j, "--bdate", "20260319")
                check(f"03-19 {j} run {n}", True, f"$HASP395 {j} ENDED - OK" in r.stdout)
            if n == 1:
                s0 = state(work)
        check("rerun changes no value / return / drift", True, state(work) == s0)
        check("rerun keeps 03-18 AC00020005", before, av(work, "AC00020005", 20260318))

        for gdg, arch in ((TRN, "WCL.PRT.JPRTZRTN.TRNRPT"), (DEC, "WCL.PRT.JPRTZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [x for x in recs if cb.get(x, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(x, "BC-BUS-DATE")) == "20260318"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
        if keep:
            for g in (TRN, DEC):
                print("\n".join(report(work, g)[1]))
    finally:
        if keep:
            print("WORK", tmp)
        else:
            shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
