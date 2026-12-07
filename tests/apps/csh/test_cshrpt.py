#!/usr/bin/env python3
"""CSH daily reports + report backups (CSHR8100 / JCSHRTRN, CSHR8200 / JCSHRDEC, JCSHZRTN / JCSHZRDC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Day 1 (2026-03-16): the ACH day-1 file of test_cshach and the journal day-1 file of test_cshjrnl are run
(JCSHACH, JCSHJRNL), then the report jobs and the report backups:
  transaction report: 11 moves valued today on 5 accounts (ACHD 2 / 6,200.00, ACHW 1 / -800.00,
    JNLC 4 / 12,500.00, JNLD 4 / -12,500.00; credits 18,700.00, debits -13,300.00, net 5,400.00),
    AC00004417 net -4,500.00; closing ledger core cash 41,400.00 on 10 accounts.
  decision report: journals 3 auto + 1 maker-checker approved (12,500.00), 8 rejected; ACH 3 posted,
    1 on hold, 3 rejected; 11 CSH rejects of the day by rule (BR-003 x2, BR-030 x4, BR-033, BR-034 x4).
  backups: DLY(+1) is a byte copy of the report, BKCTL row status V with lines = lines and pages = pages.
Day 2 (2026-03-17, no feeds): both reports run RC 0 with "NONE" sections and 0 rejects (the day-1
rejects are filtered out by business date although every REJECTS generation is read).
Usage: python3 tests/apps/csh/test_cshrpt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
import test_cshach as AH  # noqa: E402
import test_cshjrnl as JR  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402

FAILS = []


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<58} expected {str(expected)[:40]:>40}  actual {str(actual)[:60]}")
    if not ok:
        FAILS.append(name)


def report(work, gdg, gen="(0)"):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(gdg + gen)[0])).read_bytes()
    return b, [b[i:i + 133].decode().rstrip() for i in range(0, len(b), 133)]


def has(lines, *parts):
    """True when one line holds every part in order (columns squeezed)."""
    for ln in lines:
        s = " ".join(ln.split())
        pos = 0
        for p in parts:
            pos = s.find(p, pos)
            if pos < 0:
                break
            pos += len(p)
        else:
            return True
    return False


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshrpt-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        def job(name, bd, rc):
            r = run("job", name, "--bdate", bd)
            check(f"{bd} {name} MAXCC {rc}", True, f"MAXCC={rc}" in r.stdout)
        check("init", 0, run("init").returncode)
        AH.fixture(work)
        JR.fixture(work)
        AH.feed(inbox, "20260316", AH.DAY1)
        JR.feed(inbox, "20260316", JR.DAY1)
        job("JCSHACH", "20260316", "0004")
        job("JCSHJRNL", "20260316", "0004")
        job("JCSHRTRN", "20260316", "0000")
        job("JCSHRDEC", "20260316", "0000")

        _, t = report(work, "WCL.CSH.JCSHRTRN.TRNRPT")
        check("TRN banner", True, has(t, "WEALTHCORE CSH DAILY CASH TRANSACTION REPORT", "BUS DATE 2026-03-16"))
        check("TRN ASA page eject on line 1", "1", t[0][:1])
        check("TRN move A01 listed", True, has(t, "AC00004417 ACHD C 5,000.00", "AC2603160001 PO"))
        check("TRN journal debit J01 listed", True, has(t, "AC00004417 JNLD C -6,000.00", "JR2603160001"))
        check("TRN AC00004417 net", True, has(t, "ACCOUNT AC00004417 NET MOVEMENT -4,500.00"))
        check("TRN type ACHD", True, has(t, "ACHD 2 6,200.00"))
        check("TRN type ACHW", True, has(t, "ACHW 1 -800.00"))
        check("TRN type JNLC", True, has(t, "JNLC 4 12,500.00"))
        check("TRN type JNLD", True, has(t, "JNLD 4 -12,500.00"))
        check("TRN all moves", True, has(t, "ALL 11 MOVEMENTS ON 5 ACCOUNTS"))
        check("TRN credits / debits", True, has(t, "CREDITS 18,700.00 DEBITS -13,300.00"))
        check("TRN net", True, has(t, "NET 5,400.00"))
        check("TRN ledger core cash", True, has(t, "CORE CASH 41,400.00"))
        check("TRN ledger accounts", True, has(t, "ACCOUNTS ON LEDGER 10"))
        check("TRN trailer", True, has(t, "*** END OF REPORT CSHR8100 - 28 DETAIL LINES ***"))

        _, d = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("DEC journal J06 maker-checker", True, has(d, "JR2603160006", "APPROVED MAKER-CHECKER"))
        check("DEC journal J02 rejected 034", True, has(d, "JR2603160002", "REJECTED CSH-BR-034"))
        check("DEC ACH A02 on hold", True, has(d, "AC2603160002", "SC ACCEPTED - FUNDS ON HOLD"))
        check("DEC ACH A05 rejected 033", True, has(d, "AC2603160005", "RJ REJECTED CSH-BR-033"))
        check("DEC reject line A06 OFAC", True, has(d, "04 CSH-BR-030 JCSHACH CSHB5200 AC2603160006"))
        check("DEC reject field value", True, has(d, "FIELD AH-ROUTING = 021000022"))
        check("DEC rule BR-030 x4", True, has(d, "CSH-BR-030 4 4"))
        check("DEC rule BR-034 x4", True, has(d, "CSH-BR-034 4 4"))
        check("DEC total raised", True, has(d, "TOTAL RAISED TODAY 11"))
        check("DEC sum journals auto", True, has(d, "JOURNALS APPROVED AUTO 3"))
        check("DEC sum journals mkck", True, has(d, "JOURNALS APPROVED MAKER-CHECKER 1"))
        check("DEC sum journals rejected", True, has(d, "JOURNALS REJECTED 8"))
        check("DEC sum journal amount", True, has(d, "JOURNAL AMOUNT APPROVED 12,500.00"))
        check("DEC sum ACH posted / hold / rj", True,
              has(d, "ACH ACCEPTED AND POSTED 3") and has(d, "ACH ACCEPTED ON HOLD 1") and has(d, "ACH REJECTED 3"))
        check("DEC worst-first sort: BR-003 first", True,
              [ln for ln in d if "CSH-BR-0" in ln and "JCSH" in ln][0].split()[1] == "CSH-BR-003")

        # report backups (BACKUP-DAILY): copy (0) -> DLY(+1), WCBKRPTV verify, RC 1 = weekly promotion due
        job("JCSHZRTN", "20260316", "0001")
        job("JCSHZRDC", "20260316", "0001")
        for gdg, arch, ln in (("WCL.CSH.JCSHRTRN.TRNRPT", "WCL.CSH.JCSHZRTN.TRNRPT", len(t)),
                              ("WCL.CSH.JCSHRDEC.DECRPT", "WCL.CSH.JCSHZRDC.DECRPT", len(d))):
            src, _ = report(work, gdg)
            check(f"{arch}.DLY byte copy", True, report(work, arch + ".DLY")[0] == src)
            cb, recs, _ = ksds(work, "WCL.WC.BKCTL.KSDS", "WCBKCTL")
            row = [r for r in recs if cb.get(r, "BC-CLUSTER").strip() == gdg
                   and str(cb.get(r, "BC-BUS-DATE")) == "20260316"]
            check(f"{gdg} BKCTL row", 1, len(row))
            if row:
                r = row[0]
                check(f"{gdg} BKCTL verified, lines", f"V {ln} {ln}",
                      f"{cb.get(r, 'BC-STATUS')} {int(cb.get(r, 'BC-SRC-COUNT'))} {int(cb.get(r, 'BC-BKP-COUNT'))}")

        # day 2: quiet day - nothing valued, the day-1 rejects are not reported again
        check("date roll to 2026-03-17", 0, run("job", "JREFCALR", "--bdate", "20260316").returncode)
        job("JCSHRTRN", "20260317", "0000")
        job("JCSHRDEC", "20260317", "0000")
        _, t2 = report(work, "WCL.CSH.JCSHRTRN.TRNRPT")
        check("day 2 TRN none", True, has(t2, "NONE - NO CASH MOVEMENTS TODAY"))
        check("day 2 TRN generation kept", True, has(report(work, "WCL.CSH.JCSHRTRN.TRNRPT", "(-1)")[1],
                                                    "BUS DATE 2026-03-16"))
        _, d2 = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("day 2 DEC no journals", True, has(d2, "NONE - NO JOURNALS DECIDED TODAY"))
        check("day 2 DEC no ACH", True, has(d2, "NONE - NO ACH DECISIONS TODAY"))
        check("day 2 DEC no rejects", True, has(d2, "CSH REJECTS / EXCEPTIONS RAISED 0"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
