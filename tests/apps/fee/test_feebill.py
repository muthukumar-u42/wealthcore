#!/usr/bin/env python3
"""FEE advisory billing scenario test (FEEU2200 + FEEB2300 / JFEEBILL; GS-42, GS-43, GS-44).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Init on 2026-04-02 (Q2 2026: 91 days / 365). billaum.yaml (AUM at 2026-03-31):
  HHGS42  AC00004417 1,250,000 ADVTIERA           -> annual 10,500.0000, Q2 2,617.81 (GS-42, FEE-EX-1/2)
  HHGS44  AC00006120 700,000 + AC00003388 550,000 -> household annual 10,500, allocated 5,880.00 / 4,620.00,
                                                     solo 6,600 + 5,400 -> saving 1,500.00 (GS-44, FEE-EX-4);
                                                     Q2 net 2,617.81 split 1,465.97 / 1,151.84
  HHMIN   AC00009011    50,000                    -> gross 124.66 + minimum 125.34 = 250.00 (FEE-BR-013)
  HHCAP   AC00009012    10,000                    -> 24.93 + 225.07, capped at 2.5% = 62.33 (cap wins)
  HHCLIF  AC00009002   600,000 ADVCLIFA (cliff)   -> whole AUM at 0.80% = 4,800 -> Q2 1,196.71
  AC00009020 without an advisory schedule          -> not billed
  AC00009001 valued 2026-03-30                     -> RJ FEE-BR-010;  AC99999999 -> RJ FEE-BR-010
Rerun on 04-02 issues nothing new. On 2026-05-11 an off-cycle file carries AC00009010 funded 2026-05-10 with
1,250,000 -> 52 days -> 1,495.89 (GS-43, FEE-EX-3) and AC00004417 again (already invoiced, not re-issued).
Usage: python3 tests/apps/fee/test_feebill.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.inspect import flat_seq  # noqa: E402
from wcrt.vsam import Vsam  # noqa: E402

FAILS = []
ACC = {"AC00004417": ("HHGS42", "ADVTIERA"), "AC00006120": ("HHGS44", "ADVTIERA"),
       "AC00003388": ("HHGS44", "ADVTIERA"), "AC00009011": ("HHMIN", "ADVTIERA"),
       "AC00009012": ("HHCAP", "ADVTIERA"), "AC00009002": ("HHCLIF", "ADVCLIFA"),
       "AC00009020": ("HH9020", ""), "AC00009001": ("HH9001", "ADVTIERA"), "AC00009010": ("HH9010", "ADVTIERA")}


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def fixture(work):
    cat = Catalog(work)
    e = cat.get("WCL.CLI.ACCOUNT.KSDS")
    cb = Copybook.load(ROOT / "mainframe/copybooks/CLICACCT.cpy")
    vs = Vsam(ROOT, work / "tmp")
    (work / "tmp").mkdir(exist_ok=True)
    recs = [bytearray(r) for r in vs.unload(cat.path("WCL.CLI.ACCOUNT.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])]
    for r in recs:
        a = cb.get(r, "AC-ACCOUNT-NO").strip()
        if a in ACC:
            cb.put(r, "AC-HOUSEHOLD-ID", ACC[a][0])
            cb.put(r, "AC-ADV-FEE-SCHED", ACC[a][1])
    vs.load([bytes(r) for r in recs], cat.path("WCL.CLI.ACCOUNT.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])


def feed(inbox, bdate, recs):
    d = inbox / bdate
    d.mkdir(parents=True, exist_ok=True)
    doc = {"file_id": "BILLAUM", "copybook": "FEECBAUM", "bus_date": int(bdate),
           "record_type": {"field": "FA-REC-TYPE", "value": "FA"}, "hash_field": "FA-BILLABLE-AUM",
           "key_field": "FA-ACCOUNT-NO", "records": recs}
    (d / "billaum.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))


def F(acct, aum, val=20260331, fund=0, fund_aum=0):
    return {"FA-ACCOUNT-NO": acct, "FA-VALUATION-DATE": val, "FA-BILLABLE-AUM": aum, "FA-EXCLUDED-AUM": 0,
            "FA-FUNDING-DATE": fund, "FA-FUNDING-AUM": fund_aum}


Q2 = [F("AC00004417", 1250000), F("AC00006120", 700000), F("AC00003388", 550000), F("AC00009011", 50000),
      F("AC00009012", 10000), F("AC00009002", 600000), F("AC00009020", 300000), F("AC00009001", 400000, 20260330),
      F("AC99999999", 1000)]
MAY = [F("AC00009010", 0, 0, 20260510, 1250000), F("AC00004417", 1250000)]


def details(work):
    rows = flat_seq(ROOT, work, "WCL.FEE.JFEEBILL.BILLDTL(0)", "FEECBDTL", skip_hdr_trl=False)
    return {r["FD-ACCOUNT-NO"].strip(): r for r in rows}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feebill-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        fixture(work)
        feed(inbox, "20260402", Q2)
        feed(inbox, "20260511", MAY)
        r = run("job", "JFEEBILL", "--bdate", "20260402")
        check("Q2 billing MAXCC 4 (two rejects)", True, "MAXCC=0004" in r.stdout)
        dt = details(work)
        net = {k: D(str(v["FD-NET-FEE"])) for k, v in dt.items()}
        check("GS-42 AC00004417 Q2 fee", D("2617.81"), net.get("AC00004417"))
        check("GS-42 annual 10,500.0000", D("10500.0000"), D(str(dt["AC00004417"]["FD-HH-ANNUAL"])))
        check("GS-44 annual allocation 5,880.00 / 4,620.00", (D("5880.00"), D("4620.00")),
              (D(str(dt["AC00006120"]["FD-ANNUAL-ALLOC"])), D(str(dt["AC00003388"]["FD-ANNUAL-ALLOC"]))))
        solo = D(str(dt["AC00006120"]["FD-SOLO-ANNUAL"])) + D(str(dt["AC00003388"]["FD-SOLO-ANNUAL"]))
        check("GS-44 solo 12,000 -> household saving 1,500.00", "12000.0000|1500.0000",
              f"{solo}|{solo - D(str(dt['AC00006120']['FD-HH-ANNUAL']))}")
        check("GS-44 Q2 net split 1,465.97 / 1,151.84 (lead takes rest)", (D("1465.97"), D("1151.84")),
              (net.get("AC00006120"), net.get("AC00003388")))
        check("minimum fee: 124.66 + 125.34 = 250.00", "124.66|125.34|250.00",
              f"{D(str(dt['AC00009011']['FD-GROSS-FEE']))}|{D(str(dt['AC00009011']['FD-MIN-ADJ']))}|"
              f"{net.get('AC00009011')}")
        check("cap wins over minimum: 62.33", "-187.67|62.33",
              f"{D(str(dt['AC00009012']['FD-CAP-ADJ']))}|{net.get('AC00009012')}")
        check("cliff schedule: 600,000 x 0.80% -> 1,196.71", D("1196.71"), net.get("AC00009002"))
        check("no advisory schedule -> not billed", False, "AC00009020" in dt)
        check("Q2 91/365 days on the detail", "91|365",
              f"{dt['AC00004417']['FD-DAYS']}|{dt['AC00004417']['FD-YEAR-DAYS']}")
        sp = "".join(p.read_text(errors="replace") for d in (work / "spool").glob("*260402JFEEBILL*")
                     for p in d.glob("*.txt"))
        check("stale valuation date rejected FEE-BR-010", True, "REJECT FEE-BR-010" in sp and "AC00009001" in sp)
        check("unknown account rejected", True, "AC99999999" in sp)
        check("household line shows saving 1500.00", True,
              any("HHGS44" in ln and "SAVING" in ln and "1500.00" in ln for ln in sp.splitlines()))
        cat = Catalog(work)
        e = cat.get("WCL.FEE.INVOICE.KSDS")
        icb = Copybook.load(ROOT / "mainframe/copybooks/FEECINVC.cpy")
        inv = list(Vsam(ROOT, work / "tmp").unload(cat.path("WCL.FEE.INVOICE.KSDS"), e["lrecl"], e["keyoff"],
                                                  e["keylen"]))
        check("6 invoices issued for 2026Q2, total 6,744.66", "6|6744.66",
              f"{len(inv)}|{sum(D(str(icb.get(x, 'FI-AMOUNT'))) for x in inv)}")
        r2 = run("job", "JFEEBILL", "--bdate", "20260402")
        sp2 = r2.stdout
        check("rerun issues nothing new", 0, len(flat_seq(ROOT, work, "WCL.FEE.JFEEBILL.BILLDTL(0)", "FEECBDTL",
                                                         skip_hdr_trl=False)))
        rolls = 0
        while run("bdate").stdout.strip() < "20260511" and rolls < 40:
            run("job", "JREFCALR", "--bdate", run("bdate").stdout.strip())
            rolls += 1
        check("rolled to 2026-05-11", "20260511", run("bdate").stdout.strip())
        r3 = run("job", "JFEEBILL", "--bdate", "20260511")
        check("off-cycle run MAXCC 0", True, "MAXCC=0000" in r3.stdout)
        dt3 = details(work)
        check("GS-43 new account funded 05-10: 52 days -> 1,495.89", "N|52|1495.89",
              f"{dt3['AC00009010']['FD-BILL-TYPE']}|{dt3['AC00009010']['FD-DAYS']}|"
              f"{D(str(dt3['AC00009010']['FD-NET-FEE']))}")
        check("AC00004417 Q2 invoice not re-issued", False, "AC00004417" in dt3)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE BILLING SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
