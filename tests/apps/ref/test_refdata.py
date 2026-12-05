#!/usr/bin/env python3
"""REF reference-data scenario test: security master, corporate-action calendar, EOD prices.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs the DAILY stream 2026-03-16..2026-03-30 in an isolated work directory against a private
inbox (WC_INBOX_ROOT) holding only REF feeds, then checks:
  JREFSECL  REF-BR-001 CUSIP / REF-BR-002 ISIN check digits, REF-BR-003 symbol uniqueness and
            reuse after >= 1 BD inactive, REF-BR-004 status lifecycle (incl. add->status in one feed)
  JREFCACL  REF-BR-010 ex-date business day, REF-BR-024 ratio direction, DLST/NAME effective
            on the ex-date, cancel
  JREFPRCL  REF-BR-020 hierarchy + carry forward + 5-BD last-trade window, REF-BR-021 tolerance
            hold and manual (checker) release, REF-BR-022 cross-source, REF-BR-023 stale (5) and
            fair-value review (10), REF-BR-024 split-adjusted tolerance (42.18 -> 28.05), REF-BR-025
Usage: python3 tests/apps/ref/test_refdata.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.inspect import flat_cluster  # noqa: E402

FAILS = []
DAYS = ["20260316", "20260317", "20260318", "20260319", "20260320", "20260323", "20260324",
        "20260325", "20260326", "20260327", "20260330"]


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<62} expected {str(expected)[:18]:>18}  actual {str(actual)[:40]}")
    if not ok:
        FAILS.append(name)


VS_BASE = {"VS-ACTION": "A", "VS-STATUS": "ACTIVE", "VS-ASSET-CLASS": "EQ", "VS-SUB-TYPE": "COMMON",
           "VS-EXCHANGE-MIC": "XNYS", "VS-COUNTRY": "US", "VS-CURRENCY": "USD", "VS-PRICE-MULT": 1,
           "VS-LOT-SIZE": 100, "VS-RISK-CLASS": 3, "VS-MARGINABLE": "Y", "VS-DTC-ELIGIBLE": "Y",
           "VS-CNS-ELIGIBLE": "Y", "VS-SETTLE-CAL": "NYSE"}


def vs(seq, sid, **kw):
    r = dict(VS_BASE, **{"VS-SECURITY-ID": sid, "VS-SEQ": seq, "VS-SYMBOL": sid, "VS-ISSUER-ID": sid[:3] + "001",
                         "VS-DESCRIPTION": f"{sid} TEST SECURITY (SYNTHETIC)"})
    r.update({("VS-" + k.replace("_", "-")): v for k, v in kw.items()})
    return r


def feeds():
    sec = {
        "20260316": [
            vs(1, "SPRK", CUSIP="99Z8SP101", ISIN="US99Z8SP1013"),
            vs(2, "WARR", CUSIP="99Z0DL103", SUB_TYPE="WARRANT", RISK_CLASS=5),
            vs(3, "BLPX", CUSIP="99Y1BD102", SYMBOL="BLPK", EXCHANGE_MIC="XNAS"),       # REF-BR-003
            vs(4, "BADI", CUSIP="99Y2MF103", ISIN="US99Y2MF1030"),                      # REF-BR-002
            vs(5, "BADC", CUSIP="99Z9NW107"),                                           # REF-BR-001
            vs(6, "QRVX", ACTION="S", STATUS="PENDING"),                                # REF-BR-004
            vs(7, "ZLVG3X", ACTION="I"),                                                # REF-BR-004
            vs(8, "NEWP", CUSIP="99Z7TL101", STATUS="PENDING", SYMBOL="NEWP"),
            vs(9, "NEWP", ACTION="S", STATUS="ACTIVE"),                                 # same feed
        ],
        "20260323": [
            vs(1, "HLTD", ACTION="I"),                                                  # DELISTED->INACTIVE
            vs(2, "HLT2", CUSIP="99Z6HL205", SYMBOL="HLTD"),                            # reuse same day
        ],
        "20260324": [vs(1, "HLT2", CUSIP="99Z6HL205", SYMBOL="HLTD")],                 # reuse next BD ok
    }
    ca = {"20260316": [
        {"CC-SECURITY-ID": "TFAC", "CC-EX-DATE": 20260319, "CC-EVENT-TYPE": "SPLT", "CC-ACTION": "A",
         "CC-EVENT-ID": "CA26TFAC0001", "CC-STATUS": "CNF", "CC-RATIO-NEW": 3, "CC-RATIO-OLD": 2},
        {"CC-SECURITY-ID": "HLTD", "CC-EX-DATE": 20260320, "CC-EVENT-TYPE": "DLST", "CC-ACTION": "A",
         "CC-EVENT-ID": "CA26HLTD0001", "CC-STATUS": "CNF"},
        {"CC-SECURITY-ID": "QRVX", "CC-EX-DATE": 20260323, "CC-EVENT-TYPE": "NAME", "CC-ACTION": "A",
         "CC-EVENT-ID": "CA26QRVX0001", "CC-STATUS": "CNF", "CC-NEW-SYMBOL": "QRVY"},
        {"CC-SECURITY-ID": "BLPK", "CC-EX-DATE": 20260321, "CC-EVENT-TYPE": "CDIV", "CC-ACTION": "A",
         "CC-EVENT-ID": "CA26BLPK0001", "CC-CASH-RATE": 0.25, "CC-RECORD-DATE": 20260323,
         "CC-PAY-DATE": 20260327},                                                   # Saturday REF-BR-010
        {"CC-SECURITY-ID": "SPRK", "CC-EX-DATE": 20260325, "CC-EVENT-TYPE": "RSPL", "CC-ACTION": "A",
         "CC-EVENT-ID": "CA26SPRK0001", "CC-RATIO-NEW": 2, "CC-RATIO-OLD": 1},        # REF-BR-024
        {"CC-SECURITY-ID": "BLPK", "CC-EX-DATE": 20260324, "CC-EVENT-TYPE": "CDIV", "CC-ACTION": "A",
         "CC-EVENT-ID": "CA26BLPK0002", "CC-CASH-RATE": 0.25, "CC-RECORD-DATE": 20260325,
         "CC-PAY-DATE": 20260331}],
        "20260318": [
        {"CC-SECURITY-ID": "BLPK", "CC-EX-DATE": 20260324, "CC-EVENT-TYPE": "CDIV", "CC-ACTION": "X",
         "CC-EVENT-ID": "CA26BLPK0002"}]}
    px = {d: [{"PI-SECURITY-ID": "SPRK", "PI-SOURCE": "XCLS", "PI-PRICE": 20.00, "PI-VOLUME": 50000}]
          for d in DAYS + ["20260331"]}
    px["20260316"] += [
        {"PI-SECURITY-ID": "WARR", "PI-SOURCE": "XCLS", "PI-PRICE": 0.000001, "PI-VOLUME": 0},
        {"PI-SECURITY-ID": "BLPK", "PI-SOURCE": "XCLS", "PI-PRICE": 0, "PI-VOLUME": 10},          # REF-BR-025
        {"PI-SECURITY-ID": "NWND31", "PI-SOURCE": "EVLA", "PI-PRICE": 101.50},
        {"PI-SECURITY-ID": "NWND31", "PI-SOURCE": "EVLB", "PI-PRICE": 102.10},                   # REF-BR-022
        {"PI-SECURITY-ID": "NWND31", "PI-SOURCE": "LTRD", "PI-PRICE": 101.00, "PI-TRADE-DATE": 20260306},
        {"PI-SECURITY-ID": "QRVX", "PI-SOURCE": "EVLA", "PI-PRICE": 110.00},                     # wrong class
        {"PI-SECURITY-ID": "TOLX", "PI-SOURCE": "MIDQ", "PI-PRICE": 50.00}]
    px["20260317"] = [{"PI-SECURITY-ID": "SPRK", "PI-SOURCE": "XCLS", "PI-PRICE": 0.00005},     # sub-minimum
                      {"PI-SECURITY-ID": "TOLX", "PI-SOURCE": "XCLS", "PI-PRICE": 58.10}]
    px["20260318"] += [{"PI-SECURITY-ID": "TOLX", "PI-SOURCE": "MANL", "PI-PRICE": 58.10,
                        "PI-APPROVED-BY": "REFSUP01"},
                       {"PI-SECURITY-ID": "TOLX", "PI-SOURCE": "XCLS", "PI-PRICE": 58.12},
                       {"PI-SECURITY-ID": "TFAC", "PI-SOURCE": "XCLS", "PI-PRICE": 42.18},
                       {"PI-SECURITY-ID": "BLPK", "PI-SOURCE": "MANL", "PI-PRICE": 99.00}]          # no checker
    px["20260319"] += [{"PI-SECURITY-ID": "TFAC", "PI-SOURCE": "XCLS", "PI-PRICE": 28.05}]
    return sec, ca, px


def write_inbox(inbox):
    sec, ca, px = feeds()
    for d in DAYS + ["20260331"]:
        (inbox / d).mkdir(parents=True)
    for d, recs in sec.items():
        doc = {"file_id": "SECIN", "copybook": "REFCSECV", "record_type": {"field": "VS-REC-TYPE", "value": "VS"},
               "hash_field": "VS-SEQ", "key_field": "VS-SECURITY-ID", "records": recs}
        (inbox / d / "secmast.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))
    for d, recs in ca.items():
        doc = {"file_id": "CORPACT", "copybook": "REFCCACL", "hash_field": "CC-RATIO-NEW",
               "key_field": "CC-EVENT-ID", "records": recs}
        (inbox / d / "corpact.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))
    for d, recs in px.items():
        for r in recs:
            r["PI-PRICE-DATE"] = int(d)
        doc = {"file_id": "PRICEIN", "copybook": "REFCPRIN", "record_type": {"field": "PI-REC-TYPE", "value": "PI"},
               "hash_field": "PI-PRICE", "key_field": "PI-SECURITY-ID", "records": recs}
        (inbox / d / "prices.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))


def spool(work, prefix):
    return "".join(p.read_text(errors="replace") for d in sorted((work / "spool").glob(prefix + "*"))
                   for p in sorted(d.glob("*.txt")))


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-ref-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        write_inbox(inbox)
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        r = run("days", DAYS[0], DAYS[-1])
        check("days 03-16..03-30", 0, r.returncode)
        if r.returncode:
            print(r.stdout[-3000:], r.stderr[-3000:])
        sec = {x["SM-SECURITY-ID"].strip(): x for x in flat_cluster(ROOT, work, "WCL.REF.SECMAST.KSDS")}
        prc = {(x["PR-SECURITY-ID"].strip(), str(int(x["PR-PRICE-DATE"]))): x
               for x in flat_cluster(ROOT, work, "WCL.REF.PRICEDLY.KSDS")}
        cac = {(x["CC-SECURITY-ID"].strip(), str(int(x["CC-EX-DATE"])), x["CC-EVENT-TYPE"].strip()): x
               for x in flat_cluster(ROOT, work, "WCL.REF.CACAL.KSDS")}
        s16 = spool(work, "R260316JREFSECL")
        st = lambda k: (sec.get(k, {}).get("SM-STATUS") or "").strip()
        # ---- security master
        check("REF-BR-001 SPRK added (valid CUSIP+ISIN)", "ACTIVE", st("SPRK"))
        check("REF-BR-001 BADC rejected (check digit 9)", True, "BADC" not in sec and "REF-BR-001   BADC" in s16)
        check("REF-BR-002 BADI rejected (ISIN Luhn)", True, "BADI" not in sec and "REF-BR-002   BADI" in s16)
        check("REF-BR-003 BLPX rejected (BLPK active on XNAS)", True, "BLPX" not in sec and "REF-BR-003   BLPX" in s16)
        check("REF-BR-004 QRVX ACTIVE->PENDING rejected", True, "REF-BR-004   QRVX" in s16)
        check("REF-BR-004 ZLVG3X ACTIVE->INACTIVE rejected", "ACTIVE", st("ZLVG3X"))
        check("REF-BR-004 NEWP add PENDING + activate in one feed", "ACTIVE", st("NEWP"))
        check("JREFSECL warrant WARR added", "WARRANT", (sec.get("WARR", {}).get("SM-SUB-TYPE") or "").strip())
        # ---- corporate-action calendar
        s16c = spool(work, "R260316JREFCACL")
        check("REF-BR-010 CDIV ex-date Saturday rejected", True, ("BLPK", "20260321", "CDIV") not in cac
              and "REF-BR-010" in s16c)
        check("REF-BR-024 reverse split new>old rejected", True, ("SPRK", "20260325", "RSPL") not in cac)
        check("CACAL TFAC 3:2 split loaded", "3:2", "{}:{}".format(int(cac.get(("TFAC", "20260319", "SPLT"), {}).get(
            "CC-RATIO-NEW", 0)), int(cac.get(("TFAC", "20260319", "SPLT"), {}).get("CC-RATIO-OLD", 0))))
        check("CACAL BLPK dividend cancelled 03-18", "CXL",
              (cac.get(("BLPK", "20260324", "CDIV"), {}).get("CC-STATUS") or "").strip())
        check("DLST HLTD effective 03-20 then inactivated 03-23", "INACTIVE|20260323",
              f"{st('HLTD')}|{int(sec.get('HLTD', {}).get('SM-INACTIVE-DATE') or 0)}")
        check("NAME QRVX -> symbol QRVY on 03-23", "QRVY", (sec.get("QRVX", {}).get("SM-SYMBOL") or "").strip())
        check("REF-BR-003 HLTD symbol reuse same day rejected", True,
              "REF-BR-003   HLT2" in spool(work, "R260323JREFSECL"))
        check("REF-BR-003 HLTD symbol reuse next BD accepted", "ACTIVE|HLTD",
              f"{st('HLT2')}|{(sec.get('HLT2', {}).get('SM-SYMBOL') or '').strip()}")
        # ---- prices
        p16 = spool(work, "R260316JREFPRCL")
        check("REF-BR-025 BLPK zero price rejected, CF", "CF",
              (prc.get(("BLPK", "20260316"), {}).get("PR-STATUS") or "").strip())
        check("REF-BR-025 warrant 0.000001 accepted", "0.000001", prc.get(("WARR", "20260316"), {}).get("PR-PRICE"))
        check("REF-BR-020 bond EVLA wins over EVLB", "EVLA|101.500000",
              f"{(prc.get(('NWND31', '20260316'), {}).get('PR-SOURCE') or '').strip()}|"
              f"{prc.get(('NWND31', '20260316'), {}).get('PR-PRICE')}")
        check("REF-BR-022 bond EVLA/EVLB 0.60 pt apart flagged", "Y",
              prc.get(("NWND31", "20260316"), {}).get("PR-XSRC-FLAG"))
        check("REF-BR-020 LTRD older than 5 BD rejected", True, "BOND LAST TRADE OLDER THAN 5" in p16)
        check("REF-BR-020 EVLA not valid for an equity", True, "SOURCE NOT IN THE HIERARCHY" in p16)
        check("REF-BR-020 TOLX mid quote is level 3", "MIDQ|3",
              f"{(prc.get(('TOLX', '20260316'), {}).get('PR-SOURCE') or '').strip()}|"
              f"{int(prc.get(('TOLX', '20260316'), {}).get('PR-SOURCE-RANK') or 0)}")
        check("REF-BR-020 TFAC carried forward 03-16", "CF|42.172800",
              f"{(prc.get(('TFAC', '20260316'), {}).get('PR-PRICE-TYPE') or '').strip()}|"
              f"{prc.get(('TFAC', '20260316'), {}).get('PR-PRICE')}")
        check("REF-BR-021 TOLX 58.10 held 03-17 (+16.2%)", "PR|16.2000",
              f"{(prc.get(('TOLX', '20260317'), {}).get('PR-STATUS') or '').strip()}|"
              f"{prc.get(('TOLX', '20260317'), {}).get('PR-CHANGE-PCT')}")
        check("REF-BR-021 manual release 03-18 wins over XCLS", "MANL|OK",
              f"{(prc.get(('TOLX', '20260318'), {}).get('PR-SOURCE') or '').strip()}|"
              f"{(prc.get(('TOLX', '20260318'), {}).get('PR-STATUS') or '').strip()}")
        check("REF-BR-021 manual without checker rejected", True,
              "MANUAL PRICE WITHOUT CHECKER" in spool(work, "R260318JREFPRCL"))
        t19 = prc.get(("TFAC", "20260319"), {})
        check("REF-BR-024 TFAC prev adjusted 42.18 x 2/3", "28.120000", t19.get("PR-PREV-ADJ"))
        check("REF-BR-024 TFAC 28.05 change -0.2489% passes", "-0.2489|OK",
              f"{t19.get('PR-CHANGE-PCT')}|{(t19.get('PR-STATUS') or '').strip()}")
        check("REF-BR-024 master TFAC last 28.05 prev 28.12", "28.050000|28.120000",
              f"{sec.get('TFAC', {}).get('SM-LAST-PRICE')}|{sec.get('TFAC', {}).get('SM-PREV-PRICE')}")
        check("REF-BR-023 SPRK rejected quote keeps the chain (CF 03-17)", "CF|1",
              f"{(prc.get(('SPRK', '20260317'), {}).get('PR-STATUS') or '').strip()}|"
              f"{int(prc.get(('SPRK', '20260317'), {}).get('PR-UNCHANGED-DAYS') or 0)}")
        check("REF-BR-023 SPRK not stale after 4 BD (03-20)", "",
              (prc.get(("SPRK", "20260320"), {}).get("PR-STALE-FLAG") or "").strip())
        check("REF-BR-023 SPRK stale after 5 BD (03-23)", "ST",
              (prc.get(("SPRK", "20260323"), {}).get("PR-STALE-FLAG") or "").strip())
        check("REF-BR-023 SPRK fair-value review after 10 BD (03-30)", "FV|FV",
              f"{(prc.get(('SPRK', '20260330'), {}).get('PR-STALE-FLAG') or '').strip()}|"
              f"{(sec.get('SPRK', {}).get('SM-PRICE-STATUS') or '').strip()}")
        check("REF-BR-023 WARR no volume -> never stale", "",
              (prc.get(("WARR", "20260330"), {}).get("PR-STALE-FLAG") or "").strip())
        exc = (work / "data").glob("WCL.REF.PRCEXCP*")
        txt = b"".join(p.read_bytes() for p in exc).decode("latin-1")
        for rule in ("REF-BR-020", "REF-BR-021", "REF-BR-022", "REF-BR-023", "REF-BR-025", "REF-BR-026"):
            check(f"PRCEXCP worklist has {rule}", True, rule in txt)
        # ---- rerun safety: JREFPRCL twice for 03-31 (before the date roll) gives the same result
        r1 = run("job", "JREFPRCL", "--bdate", "20260331")
        prc1 = {(x["PR-SECURITY-ID"].strip(), str(int(x["PR-PRICE-DATE"]))): x
                for x in flat_cluster(ROOT, work, "WCL.REF.PRICEDLY.KSDS")}
        r2 = run("job", "JREFPRCL", "--bdate", "20260331")
        prc2 = {(x["PR-SECURITY-ID"].strip(), str(int(x["PR-PRICE-DATE"]))): x
                for x in flat_cluster(ROOT, work, "WCL.REF.PRICEDLY.KSDS")}
        check("JREFPRCL 03-31 run + rerun RC <= 4", True, r1.returncode <= 4 and r2.returncode <= 4)
        check("rerun keeps SPRK unchanged-days 11", "11|11",
              f"{int(prc1.get(('SPRK', '20260331'), {}).get('PR-UNCHANGED-DAYS') or 0)}|"
              f"{int(prc2.get(('SPRK', '20260331'), {}).get('PR-UNCHANGED-DAYS') or 0)}")
        check("rerun keeps TOLX prev price 58.10", "58.100000|58.100000",
              f"{prc1.get(('TOLX', '20260331'), {}).get('PR-PREV-PRICE')}|"
              f"{prc2.get(('TOLX', '20260331'), {}).get('PR-PREV-PRICE')}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\nREF SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
