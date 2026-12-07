#!/usr/bin/env python3
"""RPT margin call / liquidation notices (JRPTNOTC / RPTR6100), document index and retention
(RPT-BR-061), JRPTRTRN / JRPTRDEC reports and backups.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Scenario of test_rskcall.py (house calls 03-16, AC00030002 met 03-17, AC00030003 partly met
03-18, AC00030003 / AC00009020 past due 03-19), plus:
  AC00030002 / AC00009020 paper delivery (AC00030003 keeps e-delivery), AC00009020's client CL00003020 with no mailing address.
  03-16 three MCALL notices: AC00030002 MAIL, AC00030003 EDEL, AC00009020 HOLD (RC 4,
        RPT-BR-063 proposal). Index: class 17A4B, hot tier to 2028-03-16, retain to 2032-03-16.
  03-17 / 03-18 no notice (no call issued, none past due).
  03-19 two MLIQN liquidation notices (AC00030003 open 2,200.00, AC00009020 held).
  03-20 JRPTNOTC run twice publishes nothing new.
  Retention decisions with aged index dates: cold tier, deletion, legal hold wins.
Usage: python3 tests/apps/rpt/test_rptnotc.py   (exit 0 = all pass)
"""
from __future__ import annotations
import shutil, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv", "rsk"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from test_rskmrgn import fixture  # noqa: E402
from test_rskcall import inbox  # noqa: E402

TRN, DEC, NTC = "WCL.RPT.JRPTRTRN.TRNRPT", "WCL.RPT.JRPTRDEC.DECRPT", "WCL.RPT.JRPTNOTC.NOTICES"
FLDS = ("DX-CLIENT-ID", "DX-CREATE-DATE", "DX-DELIVERY", "DX-STATUS", "DX-AMOUNT", "DX-RET-CLASS",
        "DX-HOT-UNTIL", "DX-RETAIN-UNTIL", "DX-LEGAL-HOLD", "DX-SOURCE-JOB", "DX-OBJECT-KEY")


def key(cb, r):
    return (str(cb.get(r, "DX-DOC-TYPE")).strip() + str(cb.get(r, "DX-ACCOUNT-NO")).strip()
            + f"{int(cb.get(r, 'DX-PERIOD')):08d}{int(cb.get(r, 'DX-SEQ')):02d}")


def docs(work):
    cb, recs, _ = ksds(work, "WCL.RPT.DOCINDX.KSDS", "RPTCDIDX")
    return {key(cb, r): tuple(str(cb.get(r, f)).strip() for f in FLDS) for r in recs}


def edit_docs(work, changes):
    cb, recs, save = ksds(work, "WCL.RPT.DOCINDX.KSDS", "RPTCDIDX")
    for r in recs:
        for k, v in changes.get(key(cb, r), {}).items():
            cb.put(r, k, v)
    save(recs)


def setup(work):
    fixture(work)
    cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    for r in recs:
        a = cb.get(r, "AC-ACCOUNT-NO").strip()
        if a in ("AC00030002", "AC00009020"):
            cb.put(r, "AC-EDELIVERY", "N")
    save(recs)
    cb, recs, save = ksds(work, "WCL.CLI.CLIMAST.KSDS", "CLICCLNT")
    for r in recs:
        if cb.get(r, "CC-CLIENT-ID").strip() == "CL00003020":
            cb.put(r, "CC-ADDR-LINE1", "")
    save(recs)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-rptnotc-"))
    try:
        work = tmp / "a"
        run = runner(work, inbox(tmp))
        check("init", 0, run("init").returncode)
        setup(work)
        m2, m3, mg = "MCALLAC0003000220260316" "01", "MCALLAC0003000320260316" "01", "MCALLAC0000902020260316" "01"
        l3, lg = "MLIQNAC0003000320260316" "01", "MLIQNAC0000902020260316" "01"

        r = run("days", "20260316", "20260316")
        check("DAILY 03-16", 0, r.returncode)
        check("JRPTNOTC RC 4 (held notice)", True, "$HASP395 JRPTNOTC ENDED - OK MAXCC=0004" in r.stdout)
        for j in ("JRPTRTRN", "JRPTRDEC", "JRPTZDIX", "JRPTZNTC", "JRPTZRTN", "JRPTZRDC"):
            check(f"{j} ran", True, f"$HASP395 {j} ENDED - OK" in r.stdout)
        d = docs(work)
        check("16 three notices indexed", 3, len(d))
        check("16 AC00030002 notice mailed",
              ("CL00002201", "20260316", "MAIL", "PUBL", "2400.00", "17A4B", "20280316", "20320316", "N",
               "JRPTNOTC", "NOTICES/MCALL/AC00030002/20260316-01"), d.get(m2))
        check("16 AC00030003 notice e-delivered", ("EDEL", "PUBL", "3200.00"), (d.get(m3) or ("",) * 5)[2:5])
        check("16 AC00009020 notice held", ("CL00003020", "HOLD", "HELD", "50000.00"),
              tuple((d.get(mg) or ("",) * 5)[i] for i in (0, 2, 3, 4)))
        _, n = report(work, NTC)
        check("16 notice heading", True, has(n, "TERRAFORTUNA WEALTHCORE - MARGIN CALL NOTICE", m2))
        check("16 notice addressee", True, has(n, "MARGARET WHITFIELD") and has(n, "118 ORCHARD LANE"))
        check("16 notice call and due", True,
              has(n, "A HOUSE MARGIN CALL OF 2,400.00 IS DUE BY THE CLOSE OF BUSINESS ON 2026-03-18."))
        check("16 notice sell amount", True,
              has(n, "TO MEET THE CALL, DEPOSIT 2,400.00 OR SELL ABOUT 8,000.00 OF MARGINABLE SECURITIES."))
        check("16 notice equity vs house", True,
              has(n, "ACCOUNT EQUITY 18,000.00 ( 26.47% OF LONG MARKET VALUE) IS BELOW THE HOUSE"
                     " MAINTENANCE REQUIREMENT OF 20,400.00."))
        check("16 unsecured debit notice", True,
              has(n, "ACCOUNT EQUITY -50,000.00: A DEBIT BALANCE WITH NO MARGINABLE COLLATERAL.")
              and has(n, "TO MEET THE CALL, DEPOSIT 50,000.00 (NO SECURITIES TO SELL)."))
        check("16 stream header / trailer", True,
              has(n, "HDR WCL.RPT.JRPTNOTC.NOTICES BDATE 20260316") and has(n, "TRL NOTICES 3 AMOUNT 55,600.00 HELD 0000001"))
        check("16 liquidation warning only for L=Y", 1,
              sum("POSITIONS MAY BE SOLD BEFORE THE DUE DATE" in x for x in n))
        check("16 three notices in the print stream", 3, sum("MARGIN CALL NOTICE" in x for x in n))
        _, t = report(work, TRN)
        check("16 TRN doc line", True,
              has(t, m2, "CL00002201 MAIL PUBL 2,400.00", "17A4B 20280316 20320316 JRPTNOTC NOTICES/MCALL/"))
        check("16 TRN totals", True, has(t, "MARGIN CALL NOTICES 3 AMOUNT 55,600.00")
              and has(t, "MAILED 1") and has(t, "E-DELIVERED 1") and has(t, "HELD - NOT DELIVERED 1"))
        _, dc = report(work, DEC)
        check("16 DEC held notice", True,
              has(dc, mg, "CL00003020 20260316 50,000.00 HELD - BRANCH TO DELIVER OR UPDATE ADDRESS"))
        check("16 DEC reject", True, has(dc, "04 RPT-BR-063 JRPTNOTC RPTR6100", mg[:24], "NOTICE HELD - NO DELIVERY ADDRESS"))
        check("16 DEC retention none", True, has(dc, "NONE - EVERY DOCUMENT IN THE HOT TIER"))
        check("16 DEC summary", True, has(dc, "DOCUMENTS INDEXED 3") and has(dc, "NOTICES HELD 1 AMOUNT 50,000.00"))

        r = run("days", "20260317", "20260318")
        check("DAILY 03-17..18", 0, r.returncode)
        if r.returncode:
            print("\n".join(x for x in r.stdout.splitlines() if "ENDED" in x and "ENDED - OK" not in x
                             or "HELD" in x or "ABEND" in x)[-3000:])
        check("17-18 no new notice", 3, len(docs(work)))
        _, t = report(work, TRN)
        check("18 TRN none", True, has(t, "NONE - NO DOCUMENT PUBLISHED TODAY"))
        _, n = report(work, NTC)
        check("18 empty stream keeps header / trailer", True,
              has(n, "HDR WCL.RPT.JRPTNOTC.NOTICES BDATE 20260318") and has(n, "TRL NOTICES 0 AMOUNT 0.00"))

        r = run("days", "20260319", "20260319")
        check("DAILY 03-19", 0, r.returncode)
        d = docs(work)
        check("19 two liquidation notices", (5, "EDEL", "2200.00", "HOLD"),
              (len(d), (d.get(l3) or ("",) * 5)[2], (d.get(l3) or ("",) * 5)[4], (d.get(lg) or ("",) * 5)[2]))
        _, n = report(work, NTC)
        check("19 liquidation notice text", True,
              has(n, "TERRAFORTUNA WEALTHCORE - NOTICE OF LIQUIDATION", l3)
              and has(n, "THE HOUSE MARGIN CALL OF 3,200.00 ISSUED 2026-03-16 WAS NOT MET BY ITS DUE DATE 2026-03-18.")
              and has(n, "OPEN AMOUNT 2,200.00. SECURITIES OF ABOUT 10,666.67 WILL BE SOLD"))
        check("19 unsecured liquidation notice: collection", True,
              has(n, lg) and has(n, "OPEN AMOUNT 50,000.00. THE DEBIT IS REFERRED FOR COLLECTION."))
        _, t = report(work, TRN)
        check("19 TRN liquidation totals", True, has(t, "LIQUIDATION NOTICES 2 AMOUNT 52,200.00"))

        d0 = docs(work)
        for i in (1, 2):
            o = run("job", "JRPTNOTC", "--bdate", "20260320").stdout
            check(f"03-20 JRPTNOTC run {i}", True, "$HASP395 JRPTNOTC ENDED - OK" in o)
        check("reruns publish nothing new", d0, docs(work))

        edit_docs(work, {m2: {"DX-HOT-UNTIL": 20260101},
                         m3: {"DX-HOT-UNTIL": 20200101, "DX-RETAIN-UNTIL": 20260101},
                         mg: {"DX-HOT-UNTIL": 20200101, "DX-RETAIN-UNTIL": 20260101, "DX-LEGAL-HOLD": "Y"}})
        check("03-20 JRPTRDEC", True, "$HASP395 JRPTRDEC ENDED - OK" in run("job", "JRPTRDEC", "--bdate", "20260320").stdout)
        _, dc = report(work, DEC)
        check("retention cold tier", True, has(dc, m2, "17A4B 20260101 20320316 N MOVE TO COLD TIER"))
        check("retention delete", True, has(dc, m3, "20200101 20260101 N ELIGIBLE FOR DELETION"))
        check("retention legal hold", True, has(dc, mg, "20200101 20260101 Y RETAIN - LEGAL HOLD OVERRIDES DELETE"))
        check("retention summary", True, has(dc, "MOVE TO COLD TIER 1") and has(dc, "ELIGIBLE FOR DELETION 1")
              and has(dc, "RETAINED ON LEGAL HOLD 1"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
