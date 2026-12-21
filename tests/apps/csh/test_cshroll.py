#!/usr/bin/env python3
"""CSH balance roll scenario test (CSHB2300 / JCSHROLL, sorts CSHSRLMV / CSHSROLL).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Day 1 (bdate 2026-03-16, full DAILY stream, golden feeds): first roll, every
  account NEW; history WCL.CSH.CASHHIST.ESDS holds one record per account;
  the CSH daily decision report lists the new accounts.
Day 2 (2026-03-17): GT-001 settlement of AC00004417: opening 60,000.00, day
  net -52,843.72, closing 7,156.28; all accounts OK (REC-BR-010).
Day 3 (2026-03-18): ACH / journal / check feeds (scenario fixtures), roll OK.
Rerun on the same date keeps the opening and does not append the history.
Wrong closing stored in the roll control of AC00003388 -> next day BREAK
  (sev 4), listed in the decision report. Roll control dated after the
  business date -> sev 8, account not rolled.
Backup JCSHZRLC of the roll control.

Usage: python3 tests/apps/csh/test_cshroll.py   (exit 0 = all pass)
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
FIELDS = ["CH-ACCOUNT-NO", "CH-BUS-DATE", "CH-CLIENT-ID", "CH-ACCT-TYPE", "CH-ACCT-STATUS", "CH-CASH-NET",
          "CH-OPEN-NET", "CH-DAY-NET", "CH-DAY-CNT", "CH-RECON"]


def decode(b):
    cb = Copybook.load(ROOT / "mainframe/copybooks/CSHCHIST.cpy")
    out = []
    for i in range(0, len(b), 200):
        r = b[i:i + 200]
        d = {f: cb.get(r, f) for f in FIELDS}
        for k, v in d.items():
            if isinstance(v, str):
                d[k] = v.strip()
        for k in ("CH-CASH-NET", "CH-OPEN-NET", "CH-DAY-NET"):
            d[k] = D(str(d[k]))
        out.append(d)
    return out


def rollist(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.CSH.JCSHROLL.ROLLIST(0)")[0])).read_bytes()
    return decode(b)


def history(work):
    cat = Catalog(work)
    return decode(Path(cat.path("WCL.CSH.CASHHIST.ESDS")).read_bytes())


def by_acct(recs):
    return {d["CH-ACCOUNT-NO"]: d for d in recs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshroll-"))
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
        rl = rollist(work)
        x = by_acct(rl)
        check("day 1: 10 accounts rolled", 10, len(rl))
        check("day 1: first roll NEW for all", {"NEW"}, {d["CH-RECON"] for d in rl})
        check("day 1: history one record per account", 10, len(history(work)))
        check("day 1: AC00004417 cash net 65,000.00 (fixture sweep + cash)", D("65000.00"),
              x["AC00004417"]["CH-CASH-NET"])
        check("day 1: margin AC00009020 cash net -50,000.00", D("-50000.00"), x["AC00009020"]["CH-CASH-NET"])
        check("day 1: roll list sorted NEW first by client", rl, sorted(rl, key=lambda d: (d["CH-RECON"], d["CH-CLIENT-ID"], d["CH-ACCOUNT-NO"])))
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("day 1: decision report lists new roll accounts", True, has(lines, "AC00004417", "NEW"))
        check("day 1: decision report roll totals", True, has(lines, "ACCOUNTS ROLLED", "NEW 0000010"))

        r = run("days", "20260317", "20260317")
        check("day 2 stream", 0, r.returncode)
        x = by_acct(rollist(work))
        a = x["AC00004417"]
        check("day 2: AC00004417 opening 65,000.00 closing 12,156.28",
              (D("65000.00"), D("12156.28")), (a["CH-OPEN-NET"], a["CH-CASH-NET"]))
        check("day 2: AC00004417 settlement -52,843.72 in the day net", D("-52843.72"), a["CH-DAY-NET"])
        check("day 2: all accounts roll forward OK", {"OK"}, {d["CH-RECON"] for d in x.values()})
        check("day 2: history appended (20 records)", 20, len(history(work)))

        env["WC_INBOX_ROOT"] = str(inbox)
        AH.feed(inbox, "20260318", AH.DAY1)
        JR.feed(inbox, "20260318", [dict(j, **{"JR-REQUEST-ID": j["JR-REQUEST-ID"].replace("260316", "260318")})
                                    for j in JR.DAY1])
        CK.feed(inbox, "20260318", [dict(c, **{"CR-REQUEST-ID": c["CR-REQUEST-ID"].replace("260316", "260318")})
                                    for c in CK.DAY1])
        r = run("days", "20260318", "20260318")
        check("day 3 stream", 0, r.returncode)
        x = by_acct(rollist(work))
        check("day 3: AC00004417 money movement -7,000.00", D("-7000.00"), x["AC00004417"]["CH-DAY-NET"])
        check("day 3: opening = prior closing for AC00004417", D("12156.28"), x["AC00004417"]["CH-OPEN-NET"])
        check("day 3: all accounts roll forward OK", {"OK"}, {d["CH-RECON"] for d in x.values()})
        check("day 3: history 30 records", 30, len(history(work)))
        check("day 3: roll-forward holds for every account", True,
              all(d["CH-OPEN-NET"] + d["CH-DAY-NET"] == d["CH-CASH-NET"] for d in x.values()))

        # a rerun is only accepted on the business date itself (U0300 otherwise):
        # set WCL.REF.BUSDT back to 2026-03-18 for the rerun, then restore it
        before = {k: d["CH-OPEN-NET"] for k, d in x.items()}
        bpath = Path(Catalog(work).path("WCL.REF.BUSDT"))
        saved = bpath.read_bytes()
        bpath.write_bytes(b"BD20260318" + saved[10:18] + b"20260319" + saved[26:])
        rr = run("job", "JCSHROLL", "--bdate", "20260318")
        bpath.write_bytes(saved)
        check("rerun on the business date runs", True, "JCSHROLL ENDED - OK" in rr.stdout + rr.stderr)
        x2 = by_acct(rollist(work))
        check("rerun on the same date keeps the opening", before, {k: d["CH-OPEN-NET"] for k, d in x2.items()})
        check("rerun on the same date stays OK", {"OK"}, {d["CH-RECON"] for d in x2.values()})
        check("rerun does not append the history again", 30, len(history(work)))
        cb, ctl = unload(work, "WCL.CSH.ROLLCTL.KSDS", "CSHCROLL")
        rr = {cb.get(r, "RL-ACCOUNT-NO").strip(): int(cb.get(r, "RL-RERUNS")) for r in ctl}
        check("rerun counted on the roll control", True, rr and all(v >= 1 for v in rr.values()))

        def wrong(cb, r):
            if cb.get(r, "RL-ACCOUNT-NO").strip() == "AC00003388":
                cb.put(r, "RL-CLOSE-NET", D(str(cb.get(r, "RL-CLOSE-NET"))) + D("100.00"))
        edit(work, "WCL.CSH.ROLLCTL.KSDS", "CSHCROLL", wrong)
        r = run("days", "20260319", "20260319")
        rl = rollist(work)
        x = by_acct(rl)
        check("day 4: AC00003388 balance roll BREAK", "BREAK", x["AC00003388"]["CH-RECON"])
        check("day 4: other accounts OK", {"OK"}, {d["CH-RECON"] for k, d in x.items() if k != "AC00003388"})
        check("day 4: break sorts first on the roll list", "BREAK", rl[0]["CH-RECON"])
        check("day 4: roll job reports the break (RC 4)", True,
              "JCSHROLL ENDED - OK MAXCC=0004" in r.stdout + r.stderr)
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("day 4: decision report lists the roll break", True,
              has(lines, "AC00003388", "BREAK", "DIFFERENCE", "-100.00", "REC-BR-010"))
        _, lines = report(work, "WCL.CSH.JCSHRDEC.DECRPT")
        check("day 4: decision report reject section has the roll break", True,
              has(lines, "JCSHROLL", "AC00003388"))

        def later(cb, r):
            if cb.get(r, "RL-ACCOUNT-NO").strip() == "AC00009011":
                cb.put(r, "RL-BUS-DATE", 20260325)
        edit(work, "WCL.CSH.ROLLCTL.KSDS", "CSHCROLL", later)
        r = run("job", "JCSHROLL", "--bdate", "20260320")
        x = by_acct(rollist(work))
        check("day 5: roll control dated after the business date, account not rolled", "20260319",
              str(x.get("AC00009011", {}).get("CH-BUS-DATE", "")))
        check("day 5: out-of-sequence roll ends RC 8", True, "JCSHROLL ENDED" in r.stdout + r.stderr
              and "MAXCC=0008" in (r.stdout + r.stderr).split("JCSHROLL ENDED")[1][:30])
        rb = run("job", "JCSHZRLC", "--bdate", "20260320")
        check("backup JCSHZRLC of the roll control", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH BALANCE ROLL SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
