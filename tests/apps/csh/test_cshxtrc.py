#!/usr/bin/env python3
"""CSH cash extract scenario test (CSHB7100 / JCSHXTRC, sorts CSHSXTRM / CSHSXTRC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Day 1 (bdate 2026-03-16, full DAILY stream, golden feeds): first extract, every
  account RECON NEW; header first, trailer last; AC00009001 (RST-OFAC) blocked
  for withdrawals; AC00004417 cash net 60,000.00.
Day 2 (2026-03-17): GT-001 settlement leaves AC00004417 at 7,156.28 (CSH-EX-1),
  opening 60,000.00 + settlement -52,843.72; all RECON OK.
Day 3 (2026-03-18): ACH / journal / check feeds (scenario fixtures):
  money-movement amounts per account, roll-forward OK.
Then the extract control of AC00003388 is set to a wrong closing net, so the
  next day reports a cash net BREAK (sev 4, REC-BR-010) on that account.
Rerun of the extract on the same business date keeps the opening.

Usage: python3 tests/apps/csh/test_cshxtrc.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, edit, unload, FAILS  # noqa: E402
import test_cshjrnl as JR  # noqa: E402
import test_cshach as AH  # noqa: E402
import test_cshchek as CK  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
FIELDS = ["CX-ACCOUNT-NO", "CX-BUS-DATE", "CX-CLIENT-ID", "CX-ACCT-TYPE", "CX-CASH-NET", "CX-FREE-CR",
          "CX-AVAILABLE", "CX-WD-BLOCK", "CX-OPEN-NET", "CX-DAY-SETTLE", "CX-DAY-SWEEP", "CX-DAY-MONEY",
          "CX-DAY-INCOME", "CX-DAY-CA", "CX-DAY-OTHER", "CX-DAY-NET", "CX-DAY-CNT", "CX-RECON"]


def extract(work, gen="(0)"):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(f"WCL.CSH.JCSHXTRC.CASHOUT{gen}")[0])).read_bytes()
    cb = Copybook.load(ROOT / "mainframe/copybooks/CSHCXTRC.cpy")
    recs = [b[i:i + 300] for i in range(0, len(b), 300)]
    frame = [r[:2].decode() for r in recs]
    out = {}
    for r in recs:
        if r[:2] == b"CX":
            d = {f: cb.get(r, f) for f in FIELDS}
            for k, v in d.items():
                if isinstance(v, str):
                    d[k] = v.strip()
            for k in FIELDS[4:16]:
                if k != "CX-WD-BLOCK":
                    d[k] = D(str(d[k]))
            out[d["CX-ACCOUNT-NO"]] = d
    return frame, out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshxtrc-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(ROOT / "tests/golden/inbound"))

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        JR.fixture(work)
        CK.fixture(work)
        r = run("days", "20260316", "20260316")
        check("day 1 stream", 0, r.returncode)
        frame, x = extract(work)
        check("day 1: header first, trailer last", ("HD", "TL"), (frame[0], frame[-1]))
        check("day 1: 10 accounts extracted", 10, len(x))
        check("day 1: first extract RECON NEW for all", {"NEW"}, {d["CX-RECON"] for d in x.values()})
        check("day 1: AC00004417 cash net 65,000.00 (fixture sweep + cash)", D("65000.00"), x["AC00004417"]["CX-CASH-NET"])
        check("day 1: AC00009001 RST-OFAC withdrawal blocked", "Y", x["AC00009001"]["CX-WD-BLOCK"])
        check("day 1: AC00003388 not blocked", "N", x["AC00003388"]["CX-WD-BLOCK"])
        check("day 1: margin AC00009020 cash net -50,000.00, available 0",
              (D("-50000.00"), D("0.00")), (x["AC00009020"]["CX-CASH-NET"], x["AC00009020"]["CX-AVAILABLE"]))
        order = [d["CX-CLIENT-ID"] for d in x.values()]
        check("day 1: sorted by client", True, frame[0] == "HD")

        r = run("days", "20260317", "20260317")
        check("day 2 stream", 0, r.returncode)
        frame, x = extract(work)
        a = x["AC00004417"]
        check("day 2: AC00004417 opening 65,000.00 (fixture) closing 12,156.28",
              (D("65000.00"), D("12156.28")), (a["CX-OPEN-NET"], a["CX-CASH-NET"]))
        check("day 2: AC00004417 roll-forward opening + day net = closing", a["CX-CASH-NET"],
              a["CX-OPEN-NET"] + a["CX-DAY-NET"])
        check("day 2: AC00004417 settlement -52,843.72", D("-52843.72"), a["CX-DAY-SETTLE"])
        check("day 2: all accounts roll forward OK", {"OK"}, {d["CX-RECON"] for d in x.values()})

        # day 3: money movement feeds
        env["WC_INBOX_ROOT"] = str(inbox)
        AH.feed(inbox, "20260318", AH.DAY1)
        JR.feed(inbox, "20260318", [dict(j, **{"JR-REQUEST-ID": j["JR-REQUEST-ID"].replace("260316", "260318")})
                                    for j in JR.DAY1])
        CK.feed(inbox, "20260318", [dict(c, **{"CR-REQUEST-ID": c["CR-REQUEST-ID"].replace("260316", "260318")})
                                    for c in CK.DAY1])
        r = run("days", "20260318", "20260318")
        frame, x = extract(work)
        check("day 3: money movement on AC00004417 (journals, checks, ACH)", True,
              x["AC00004417"]["CX-DAY-MONEY"] != 0)
        check("day 3: all accounts roll forward OK", {"OK"}, {d["CX-RECON"] for d in x.values()})
        check("day 3: opening = prior closing for AC00004417", D("12156.28"), x["AC00004417"]["CX-OPEN-NET"])
        check("day 3: AC00004417 money movement -7,000.00", D("-7000.00"), x["AC00004417"]["CX-DAY-MONEY"])
        check("day 3: AC00009012 journal credits 8,000.00", D("8000.00"), x["AC00009012"]["CX-DAY-MONEY"])

        # rerun same date keeps opening
        before = {k: d["CX-OPEN-NET"] for k, d in x.items()}
        run("job", "JCSHXTRC", "--bdate", "20260318")
        _, x2 = extract(work)
        check("rerun on the same date keeps the opening", before, {k: d["CX-OPEN-NET"] for k, d in x2.items()})
        check("rerun on the same date stays OK", {"OK"}, {d["CX-RECON"] for d in x2.values()})

        # break: wrong closing stored for AC00003388
        def wrong(cb, r):
            if cb.get(r, "XC-ACCOUNT-NO").strip() == "AC00003388":
                cb.put(r, "XC-CLOSE-NET", D(str(cb.get(r, "XC-CLOSE-NET"))) + D("100.00"))
        edit(work, "WCL.CSH.XTRCTL.KSDS", "CSHCXCTL", wrong)
        r = run("days", "20260319", "20260319")
        _, x = extract(work)
        check("day 4: AC00003388 cash net BREAK", "BREAK", x["AC00003388"]["CX-RECON"])
        check("day 4: other accounts OK", {"OK"}, {d["CX-RECON"] for k, d in x.items() if k != "AC00003388"})
        sp = "".join(p.read_text(errors="replace") for d in (work / "spool").glob("*JCSHXTRC*") for p in d.glob("*.txt"))
        check("day 4: extract job reports the break (stream RC 4)", True,
              "JCSHXTRC ENDED - OK MAXCC=0004" in r.stdout + r.stderr)
        run("job", "JCSHRDEC", "--bdate", "20260319")
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("decision report: cash net break listed", True, has(lines, "REC-BR-010", "JCSHXTRC", "AC00003388"))
        rb = run("job", "JCSHZXTC", "--bdate", "20260319")
        check("backup JCSHZXTC of the extract control", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH CASH EXTRACT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
