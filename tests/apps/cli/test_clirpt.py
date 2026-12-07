#!/usr/bin/env python3
"""CLI daily reports + report backups (CLIR8100 / JCLIRTRN, CLIR8200 / JCLIRDEC, JCLIZRTN / JCLIZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Uses the maintenance feeds and fixture of test_cli and runs JCLIMAIN, JCLIKYCS, JCLIREVW, JCLITAXD and
the two report jobs day by day:
  03-16 transaction: 7 clients created (HELIOS entity HIGH / EDD REQ), 3 maintained, 6 accounts
        opened (3 OPEN, 2 PENDING with RST-CIP, 1 CLOSING). Decision: CIP verified 5, documentary 2
        (HOLLOWAY, FENWICK), rejected 1 (BRIGGS); 10 alerts (CIP-DOC 2, CIP-REJ, EDD, KYC-OVRD -> RST-KYC,
        PROFILE, WATCH 2, WH-BKUP, WH-NRA); 6 CLI rejects (BR-005 x2, 006, 030 x2, 031).
  03-17 AD decisions: ANTONESCU false positive cleared, AMIRA true match blocked (account RESTRICT,
        RST-OFAC); the AD without approver is a CLI-BR-021 reject.
  03-18 CV: HOLLOWAY verified (account to OPEN); KR: CL00003011 periodic review completed; no rejects.
  Report backups for 03-18: DLY copy, BKCTL verified.
Usage: python3 tests/apps/cli/test_clirpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cli", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
import test_cli as TC  # noqa: E402
from test_cshrpt import report, has  # noqa: E402
from test_advpayc import ksds  # noqa: E402

FAILS = []
TRN, DEC = "WCL.CLI.JCLIRTRN.TRNRPT", "WCL.CLI.JCLIRDEC.DECRPT"


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-clirpt-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        def job(name, bd, rc=None):
            r = run("job", name, "--bdate", bd)
            ok = "ENDED - OK" in r.stdout and (rc is None or f"MAXCC={rc}" in r.stdout)
            check(f"{bd} {name} {'MAXCC ' + rc if rc else 'OK'}", True, ok)

        def day(bd):
            for j in ("JCLIMAIN", "JCLIKYCS", "JCLIREVW", "JCLITAXD"):
                job(j, bd)
            job("JCLIRTRN", bd, "0000")
            job("JCLIRDEC", bd, "0000")
            return report(work, TRN)[1], report(work, DEC)[1]
        check("init", 0, run("init").returncode)
        TC.write_inbox(inbox)
        TC.fixture(work)

        # ---- 03-16 onboarding day
        t, d = day("20260316")
        check("16 TRN banner", True, has(t, "WEALTHCORE CLI DAILY CLIENT / ACCOUNT TRANSACTION REPORT",
                                         "BUS DATE 2026-03-16"))
        check("16 TRN HELIOS new HIGH EDD", True, has(t, "CL00010006 ENT NEW HELIOS HOLDINGS LLC", "VER 100 HIGH 060 N REQ"))
        check("16 TRN BRIGGS CIP rejected", True, has(t, "CL00010004 IND NEW BRIGGS, OWEN ACTIVE REJ 030"))
        check("16 TRN account pending RST-CIP", True, has(t, "AC00010003 CL00010003 CA OPENED PENDING", "RST-CIP"))
        check("16 TRN account closing", True, has(t, "AC00010004 CL00010004 CA OPENED CLOSING"))
        check("16 TRN clients created 7", True, has(t, "CLIENTS CREATED 7"))
        check("16 TRN clients maintained 3", True, has(t, "CLIENTS MAINTAINED 3"))
        check("16 TRN accounts opened 6", True, has(t, "ACCOUNTS OPENED 6"))
        check("16 TRN now open / pending / closing", True,
              has(t, "ACCOUNTS NOW OPEN 3") and has(t, "ACCOUNTS NOW PENDING 2") and has(t, "ACCOUNTS NOW CLOSING 1"))
        check("16 DEC BRIGGS CIP rejected", True, has(d, "CL00010004 IND BRIGGS CIP REJECTED - ACCTS CLOSING REJ 030"))
        check("16 DEC HOLLOWAY documentary", True, has(d, "CL00010003 IND HOLLOWAY CIP - DOCUMENTS REQUIRED DOC 070"))
        check("16 DEC CIP verified 5", True, has(d, "CIP VERIFIED 5"))
        check("16 DEC CIP documentary 2", True, has(d, "CIP DOCUMENTARY REQUIRED 2"))
        check("16 DEC CIP rejected 1", True, has(d, "CIP REJECTED 1"))
        check("16 DEC watch hit VIKTOR", True, has(d, "WATCH CLI-BR-021 CL00010001 AC00010001", "0.9667 AML REVIEW (RV)"))
        check("16 DEC watch detail", True, has(d, "WATCH-LIST HIT WL00000006 VICTOR ANTONESCU"))
        check("16 DEC KYC overdue RST-KYC", True, has(d, "KYC-OVRD CLI-BR-023 CL00003011", "RST-KYC ADDED - BUYS BLOCKED"))
        check("16 DEC EDD required", True, has(d, "EDD CLI-BR-022 CL00010006", "EDD REQUIRED (CMP-AML)"))
        check("16 DEC NRA withholding", True, has(d, "WH-NRA CLI-BR-025 CL00003010", "NRA WITHHOLDING 30%"))
        check("16 DEC alerts 10", True, has(d, "ALERTS / WORKLIST ITEMS RAISED 10"))
        check("16 DEC alerts by type WATCH 2", True, has(d, "WATCH 2"))
        check("16 DEC reject maker-checker", True, has(d, "04 CLI-BR-030 JCLIMAIN CLIB1100 T16-11",
                                                       "RESTRICTION CHANGE NEEDS A CHECKER"))
        check("16 DEC rejects 6", True, has(d, "TOTAL RAISED TODAY 6"))
        job("JREFCALR", "20260316", "0000")

        # ---- 03-17 compliance decisions
        t, d = day("20260317")
        check("17 TRN AMIRA account restricted", True, has(t, "AC00010002 CL00010002 CA STATUS RESTRICT", "RST-OFAC"))
        check("17 TRN status changes 1", True, has(t, "ACCOUNT STATUS CHANGES 1"))
        check("17 TRN no clients created", True, has(t, "CLIENTS CREATED 0"))
        check("17 DEC false positive", True, has(d, "CL00010001 IND ANTONESCU WATCH FALSE POSITIVE - CLEARED", "FP WL00000006"))
        check("17 DEC true match blocked", True, has(d, "CL00010002 IND AMIRA WATCH TRUE MATCH - BLOCKED", "BL WL00000002"))
        check("17 DEC compliance decisions 2", True, has(d, "COMPLIANCE DECISIONS APPLIED 2"))
        check("17 DEC AD without approver rejected", True, has(d, "04 CLI-BR-021 JCLIMAIN CLIB1100 T17-02"))
        check("17 DEC 03-16 alerts not repeated", False, has(d, "CIP-REJ CLI-BR-020"))
        job("JREFCALR", "20260317", "0000")

        # ---- 03-18 documentary CIP verified, periodic review completed
        t, d = day("20260318")
        check("18 TRN HOLLOWAY account open", True, has(t, "AC00010003 CL00010003 CA STATUS OPEN"))
        check("18 DEC HOLLOWAY verified", True, has(d, "CL00010003 IND HOLLOWAY CIP VERIFIED - RST-CIP LIFTED VER 070"))
        check("18 DEC KYC review completed", True, has(d, "CL00003011 IND LINDQVIST PERIODIC KYC REVIEW COMPLETED"))
        check("18 DEC KYC overdue no longer raised", False, has(d, "KYC-OVRD CLI-BR-023"))
        check("18 DEC no rejects", True, has(d, "NONE - NO REJECTIONS OR EXCEPTIONS TODAY"))

        # ---- report backups
        job("JCLIZRTN", "20260318")
        job("JCLIZRDC", "20260318")
        for gdg, arch in ((TRN, "WCL.CLI.JCLIZRTN.TRNRPT"), (DEC, "WCL.CLI.JCLIZRDC.DECRPT")):
            src, lines = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [r for r in recs if cb.get(r, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(r, "BC-BUS-DATE")) == "20260318"]
            check(f"{gdg} BKCTL verified", f"V {len(lines)}",
                  f"{cb.get(row[0], 'BC-STATUS')} {int(cb.get(row[0], 'BC-BKP-COUNT'))}" if row else "missing")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
