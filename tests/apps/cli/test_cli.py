#!/usr/bin/env python3
"""CLI client & account master scenario test: maintenance, CIP, watch list, AML, review, tax docs.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs the DAILY stream 2026-03-16..2026-04-20 in an isolated work directory against a private
inbox (WC_INBOX_ROOT) holding only CLI maintenance feeds. After `init` the client master is
adjusted as a test fixture (overdue review, stale profile, missing W-9, expired W-8BEN). Checks:
  JCLIMAIN  CLI-BR-001 digit, 002/003/007 (incl. FORCE-NEW), 005 (risk tolerance, IRA), 006
            (fee schedule; advisory account opens), 030 maker-checker + RSK-owned codes, 031 close
            with open positions, CV documentary, AD true match / false positive, KR review done
  JCLIKYCS  CLI-BR-020 CIP verified / documentary / rejected / 30-day expiry -> CLOSING
            CLI-BR-021 Jaro-Winkler hit (VIKTOR ~ VICTOR), token set + DOB hit, FP not re-alerted
            CLI-BR-022 entity bearer shares + high-risk jurisdiction -> HIGH, EDD
  JCLIREVW  CLI-BR-023 overdue > 30 days -> RST-KYC (lifted by KR), CLI-BR-024 stale profile
  JCLITAXD  CLI-BR-025 backup withholding (no W-9), NRA (expired W-8BEN), cleared by W-9
Usage: python3 tests/apps/cli/test_cli.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, re, shutil, subprocess, sys, tempfile
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.inspect import flat_cluster, flat_seq  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from wcrt.vsam import Vsam  # noqa: E402

FAILS = []
FIRST, LAST = "20260316", "20260420"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<62} expected {str(expected)[:22]:>22}  actual {str(actual)[:44]}")
    if not ok:
        FAILS.append(name)


def luhn8(acct: str) -> str:
    """CLI-BR-001 verification digit, independent of CLIU1020."""
    s = 0
    for pos, ch in enumerate(reversed(acct[2:]), start=1):
        v = int(ch) * (2 if pos % 2 == 1 else 1)
        s += v // 10 + v % 10
    return str((10 - s % 10) % 10)


IND = {"MT-CLIENT-TYPE": "IND", "MT-TIN-TYPE": "SSN", "MT-CITIZENSHIP": "US", "MT-RESIDENCE": "US",
       "MT-ADDR-CITY": "BOSTON", "MT-ADDR-STATE": "MA", "MT-ADDR-ZIP": "02110", "MT-EMPLOYMENT": "EMPL",
       "MT-OCCUPATION-CLASS": "PROF", "MT-TRUSTED-CONTACT": "Y", "MT-PEP-FLAG": "N", "MT-HIGH-RISK-JURIS": "N",
       "MT-BEARER-SHARES": "N", "MT-WIRES-OVER-1M": "N", "MT-CIP-FLAGS": "YYYY", "MT-W9-STATUS": "CERT",
       "MT-RISK-TOLERANCE": 3, "MT-OBJECTIVE": "GROWTH", "MT-LIQUID-NET-WORTH": 150000}


def nc(rid, last, first, dob, tin, **kw):
    r = dict(IND, **{"MT-REQUEST-ID": rid, "MT-ACTION": "NC", "MT-LAST-NAME": last, "MT-FIRST-NAME": first,
                     "MT-DOB": dob, "MT-TAX-ID-HASH": tin, "MT-ADDR-LINE1": "1 TEST WAY"})
    r.update({("MT-" + k.replace("_", "-")): v for k, v in kw.items()})
    return r


def mt(rid, action, **kw):
    r = {"MT-REQUEST-ID": rid, "MT-ACTION": action}
    r.update({("MT-" + k.replace("_", "-")): v for k, v in kw.items()})
    return r


def oa(rid, client="*PREV", typ="CA", adv="ADV10001", **kw):
    return mt(rid, "OA", CLIENT_ID=client, ACCT_TYPE=typ, ADVISOR_ID=adv, OBJECTIVE="GROWTH", SWEEP_FLAG="Y", **kw)


def acct(a):
    return {"ACCOUNT_NO": a, "ACCT_CHECK": luhn8(a)}


def feeds():
    return {
        "20260316": [
            nc("T16-01", "ANTONESCU", "VIKTOR", 19800101, "HT0000000000A001"),          # JW hit, other DOB
            oa("T16-02"),
            nc("T16-03", "AMIRA", "QUDRAT SALEH", 19750918, "HT0000000000A002"),        # token set + DOB
            oa("T16-04"),
            nc("T16-05", "HOLLOWAY", "GRACE", 19900412, "HT0000000000A003", CIP_FLAGS="YYNN"),   # 70 DOC
            oa("T16-06"),
            nc("T16-07", "BRIGGS", "OWEN", 19850707, "HT0000000000A004", CIP_FLAGS="NNYY"),      # 30 REJ
            oa("T16-08"),
            nc("T16-09", "FENWICK", "IRIS", 19920229, "HT0000000000A005", CIP_FLAGS="YYNN"),     # DOC, expires
            oa("T16-10"),
            mt("T16-11", "RA", RST_CODE="RST-LEGL", **acct("AC00004417")),                     # no checker
            mt("T16-12", "RA", RST_CODE="RST-90D", APPROVED_BY="OPSMGR01", **acct("AC00004417")),
            mt("T16-13", "RA", RST_CODE="RST-LEGL", APPROVED_BY="OPSMGR01", **acct("AC00009012")),
            mt("T16-14", "CL", **acct("AC00004417")),                                          # positions open
            oa("T16-15", client="CL00003091", typ="MG", MARGIN_AGREEMENT=20260301),            # risk tol 2
            oa("T16-16", client="CL00003001", typ="AD", adv="ADV10002", FEE_SCHED="NOSUCH01"),
            oa("T16-17", client="CL00003001", typ="AD", adv="ADV10002", FEE_SCHED="EQ-STD-0"),
            oa("T16-18", client="CL00003001", typ="IR", MARGIN_AGREEMENT=20260301),            # IRA margin
            nc("T16-19", "HELIOS HOLDINGS LLC", "", 0, "HT0000000000A006", CLIENT_TYPE="ENT",
               BEARER_SHARES="Y", HIGH_RISK_JURIS="Y", TIN_TYPE="EIN"),
            nc("T16-20", "BRIGGS", "OWEN", 19850707, "HT0000000000A004", FORCE_NEW="Y",
               APPROVED_BY="CMPAML01"),
        ],
        "20260317": [
            mt("T17-01", "AD", CLIENT_ID="CL00010001", DECISION="F", APPROVED_BY="CMPAML01"),
            mt("T17-02", "AD", CLIENT_ID="CL00010002", DECISION="T"),                           # no approver
            mt("T17-03", "AD", CLIENT_ID="CL00010002", DECISION="T", APPROVED_BY="CMPAML01"),
            mt("T17-04", "RR", RST_CODE="RST-LEGL", APPROVED_BY="OPSMGR01", **acct("AC00009012")),
        ],
        "20260318": [
            mt("T18-01", "CV", CLIENT_ID="CL00010003"),
            mt("T18-02", "KR", CLIENT_ID="CL00003011"),
        ],
        "20260323": [mt("T23-01", "UP", W9_STATUS="CERT", **acct("AC00009012"))],
    }


def write_inbox(inbox):
    for d, recs in feeds().items():
        (inbox / d).mkdir(parents=True)
        doc = {"file_id": "CLIMAINT", "copybook": "CLICMNT", "record_type": {"field": "MT-REC-TYPE", "value": "MT"},
               "hash_field": "MT-LIQUID-NET-WORTH", "key_field": "MT-REQUEST-ID", "records": recs}
        (inbox / d / "climaint.yaml").write_text(yaml.safe_dump(doc, sort_keys=False))


def fixture(work):
    """Backdate review / profile / tax documents on three seeded clients."""
    cat = Catalog(work)
    e = cat.get("WCL.CLI.CLIMAST.KSDS")
    cb = Copybook.load(ROOT / "mainframe/copybooks/CLICCLNT.cpy")
    vs = Vsam(ROOT, work / "tmp")
    (work / "tmp").mkdir(exist_ok=True)
    recs = [bytearray(r) for r in vs.unload(cat.path("WCL.CLI.CLIMAST.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])]
    for r in recs:
        cid = cb.get(r, "CC-CLIENT-ID").strip()
        if cid == "CL00003011":                       # LOW, last review 2023-01-01 -> due 2026-01-01
            cb.put(r, "CC-LAST-REVIEW-DATE", 20230101)
            cb.put(r, "CC-NEXT-REVIEW-DATE", 20260101)
            cb.put(r, "CC-PROFILE-DATE", 20220101)
        if cid == "CL00003012":                       # US person, W-9 never certified
            cb.put(r, "CC-W9-STATUS", "")
        if cid == "CL00003010":                       # Canadian, W-8BEN signed 2022-11-15 -> 2025-12-31
            cb.put(r, "CC-CITIZENSHIP", "CA")
            cb.put(r, "CC-RESIDENCE", "CA")
            cb.put(r, "CC-W9-STATUS", "")
            cb.put(r, "CC-W8-SIGN-DATE", 20221115)
            cb.put(r, "CC-W8-EXPIRY", 20251231)
    vs.load([bytes(r) for r in recs], cat.path("WCL.CLI.CLIMAST.KSDS"), e["lrecl"], e["keyoff"], e["keylen"])


def spool(work, prefix):
    return "".join(p.read_text(errors="replace") for d in sorted((work / "spool").glob(prefix + "*"))
                   for p in sorted(d.glob("*.txt")))


def result(text, rid):
    m = re.search(rf"RESULT {re.escape(rid)}\s+(\d{{4}})(?: (CLI-BR-\d+))?", text)
    return f"{m.group(1)} {m.group(2) or ''}".strip() if m else None


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cli-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        write_inbox(inbox)
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        fixture(work)
        r = run("days", FIRST, LAST)
        check(f"days {FIRST}..{LAST}", 0, r.returncode)
        if r.returncode:
            print(r.stdout[-3000:], r.stderr[-3000:])
        cl = {x["CC-CLIENT-ID"].strip(): x for x in flat_cluster(ROOT, work, "WCL.CLI.CLIMAST.KSDS")}
        ac = {x["AC-ACCOUNT-NO"].strip(): x for x in flat_cluster(ROOT, work, "WCL.CLI.ACCOUNT.KSDS")}
        s = lambda d, k, f: str(d.get(k, {}).get(f, "")).strip()
        rst = lambda a: sorted(s(ac, a, f"AC-RST-CODE({i})") for i in range(1, 6) if s(ac, a, f"AC-RST-CODE({i})"))
        m16, m17, m18 = (spool(work, f"R2603{d}JCLIMAIN") for d in ("16", "17", "18"))
        k16 = spool(work, "R260316JCLIKYCS")
        kall = spool(work, "R26")
        # ---- JCLIMAIN maintenance
        check("CLI-BR-001 digit for AC00004417 (python Luhn)", "2", luhn8("AC00004417"))
        check("CLI-BR-030 restriction without checker", "1030 CLI-BR-030", result(m16, "T16-11"))
        check("CLI-BR-030 RST-90D is RSK-owned", "1030 CLI-BR-030", result(m16, "T16-12"))
        check("CLI-BR-030 RST-LEGL added 03-16, removed 03-17", "0000|0000|[]",
              f"{result(m16, 'T16-13')}|{result(m17, 'T17-04')}|{rst('AC00009012')}")
        check("CLI-BR-031 close with open positions", "1031 CLI-BR-031", result(m16, "T16-14"))
        check("CLI-BR-005 margin with risk tolerance 2", "1005 CLI-BR-005", result(m16, "T16-15"))
        check("CLI-BR-006 unknown fee schedule", "1006 CLI-BR-006", result(m16, "T16-16"))
        a6 = next((k for k, v in ac.items() if v["AC-CLIENT-ID"].strip() == "CL00003001"
                   and v["AC-ACCT-TYPE"] == "AD"), None)
        check("CLI-BR-006 advisory account opens OPEN (client verified)", "OPEN|EQ-STD-0",
              f"{s(ac, a6, 'AC-STATUS')}|{s(ac, a6, 'AC-ADV-FEE-SCHED')}" if a6 else None)
        check("CLI-BR-005 IRA cannot carry margin", "1005 CLI-BR-005", result(m16, "T16-18"))
        check("CLI-BR-007 FORCE-NEW with Compliance approval", True,
              "FORCE-NEW APPROVED BY CMPAML01 DUPLICATE OF CL00010004" in m16 and result(m16, "T16-20") == "0000")
        # ---- CIP
        check("CLI-BR-020 GRACE 70 -> DOC, CV 03-18 -> VER", "DOC->VER",
              ("DOC" if "CIP CL00010003 SCORE 070 STATUS DOC" in k16 else "?") + "->" + s(cl, "CL00010003", "CC-CIP-STATUS"))
        check("CLI-BR-020 documented account OPEN, RST-CIP lifted", "OPEN|[]",
              f"{s(ac, 'AC00010003', 'AC-STATUS')}|{rst('AC00010003')}")
        check("CLI-BR-020 OWEN 30 -> REJ, CLOSING, empty -> CLOSED by JCLICLOS (CLI-BR-031)", "REJ|CLOSED",
              f"{s(cl, 'CL00010004', 'CC-CIP-STATUS')}|{s(ac, 'AC00010004', 'AC-STATUS')}")
        check("CLI-BR-020 IRIS DOC not verified by 04-15 -> CLOSING, empty -> CLOSED 04-16", "CLOSED|20260416|RST-CIP",
              f"{s(ac, 'AC00010005', 'AC-STATUS')}|{s(ac, 'AC00010005', 'AC-STATUS-DATE')}|{','.join(rst('AC00010005'))}")
        check("CLI-BR-020 CIP-EXPR alert raised once", 1, kall.count("ALERT CIP-EXPR CL00010005"))
        # ---- watch list
        m = re.search(r"HIT CL00010001 ENTRY (\S+) JW (\S+)", k16)
        check("CLI-BR-021 JW VIKTOR~VICTOR ANTONESCU >= 0.92", "WL00000006|True",
              f"{m.group(1)}|{float(m.group(2)) >= 0.92}" if m else None)
        check("CLI-BR-021 false positive, never re-alerted", "FP|1",
              f"{s(cl, 'CL00010001', 'CC-WATCH-STATUS')}|{kall.count('CLIB2200 HIT CL00010001')}")
        m = re.search(r"HIT CL00010002 ENTRY (\S+) JW (\S+)", k16)
        check("CLI-BR-021 token set + DOB (JW below threshold)", "WL00000002|True",
              f"{m.group(1)}|{float(m.group(2)) < 0.92}" if m else None)
        check("CLI-BR-021 AD without approver rejected", "1021 CLI-BR-021", result(m17, "T17-02"))
        check("CLI-BR-021 true match -> BL, RST-OFAC, RESTRICT, hit T", "BL|['RST-OFAC']|RESTRICT|T",
              f"{s(cl, 'CL00010002', 'CC-WATCH-STATUS')}|{rst('AC00010002')}|{s(ac, 'AC00010002', 'AC-STATUS')}|"
              f"{s(ac, 'AC00010002', 'AC-WATCH-HIT')}")
        # ---- AML
        hx = next((k for k, v in cl.items() if v["CC-LAST-NAME"].startswith("HELIOS")), None)
        check("CLI-BR-022 entity bearer 30 + jurisdiction 30 -> HIGH, EDD", "60|HIGH|REQ",
              f"{int(cl[hx]['CC-AML-SCORE'])}|{s(cl, hx, 'CC-RISK-RATING')}|{s(cl, hx, 'CC-EDD-STATUS')}" if hx else None)
        check("CLI-BR-022 account younger than 90 days scores 5 (04-20)", "5|LOW",
              f"{int(cl.get('CL00010003', {}).get('CC-AML-SCORE', -1))}|{s(cl, 'CL00010003', 'CC-RISK-RATING')}")
        # ---- review / profile
        r16 = spool(work, "R260316JCLIREVW")
        check("CLI-BR-023 overdue review -> RST-KYC 03-16", True,
              "RESTRICTION ADDED AC00009011 RST-KYC" in r16 and "ALERT KYC-OVRD CL00003011" in r16)
        check("CLI-BR-023 KR 03-18 lifts RST-KYC, next review +36m", "[]|20290318",
              f"{rst('AC00009011')}|{s(cl, 'CL00003011', 'CC-NEXT-REVIEW-DATE')}")
        check("CLI-BR-024 stale profile on the worklist", True, "ALERT PROFILE  CL00003011" in r16)
        wl = flat_seq(ROOT, work, "WCL.CLI.JCLIREVW.WORKLIST(0)", "CLICALRT", skip_hdr_trl=False)
        keys = [(w["AL-BRANCH"], w["AL-ADVISOR-ID"], int(w["AL-DUE-DATE"]), w["AL-CLIENT-ID"]) for w in wl]
        check("CLISREVW worklist sorted branch/advisor/due", True, bool(keys) and keys == sorted(keys))
        # ---- tax documents
        t16 = spool(work, "R260316JCLITAXD")
        check("CLI-BR-025 no W-9 -> backup withholding 03-16", True,
              "WITHHOLDING CL00003012 NONE -> BKUP" in t16 and "ALERT WH-BKUP  CL00003012" in t16)
        check("CLI-BR-025 W-9 certified 03-23 -> cleared, TIN V", "NONE|V",
              f"{s(cl, 'CL00003012', 'CC-WITHHOLD-FLAG')}|{s(ac, 'AC00009012', 'AC-TIN-STATUS')}")
        check("CLI-BR-025 expired W-8BEN -> NRA, account NRA flag", "NRA|Y",
              f"{s(cl, 'CL00003010', 'CC-WITHHOLD-FLAG')}|{s(ac, 'AC00009010', 'AC-NRA-FLAG')}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CLI SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
