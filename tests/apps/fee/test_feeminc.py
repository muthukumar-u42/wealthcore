#!/usr/bin/env python3
"""FEE minimum / cap check scenario test (FEEB2600 / JFEEMINC, sorts FEESMINC, FEESMINO).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture and Q2 billaum feed; the daily stream bills Q2:
  HHGS42  AC00004417 1,250,000 -> 2,617.81                         NONE
  HHGS44  700,000 + 550,000 household -> 2,617.81 (2 accounts)     NONE
  HHCLIF  AC00009002 600,000 cliff -> 1,196.71                     NONE
  HHMIN   AC00009011 50,000 -> 124.66 + minimum 125.34 = 250.00    MINQ
  HHCAP   AC00009012 10,000 -> 24.93 + 225.07, cap 62.33           BOTH (minimum then cap)
On 2026-05-11 an off-cycle billing bills AC00009010 funded 2026-05-10 (bill type N, 1,495.89).
A billing detail row whose net fee was altered is reported as DIFF (reject sev 4).
The FEE daily decision report lists the check (reporting rule). Backup JFEEZMNC.

Usage: python3 tests/apps/fee/test_feeminc.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/fee"))
from test_cshjrnl import check, FAILS  # noqa: E402
import test_feebill as FB  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
MCB = Copybook.load(ROOT / "mainframe/copybooks/FEECMINC.cpy")
MF = ["MC-PERIOD", "MC-HOUSEHOLD-ID", "MC-ACCOUNT-NO", "MC-BILL-TYPE", "MC-BUS-DATE", "MC-RESULT", "MC-ACCT-CNT",
      "MC-GROSS-FEE", "MC-MIN-ADJ", "MC-CAP-ADJ", "MC-EXP-MIN-ADJ", "MC-EXP-CAP-ADJ", "MC-NET-FEE", "MC-EXP-NET",
      "MC-SORT-SEQ"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEMINC.MINCAP(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: MCB.get(r, f) for f in MF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feeminc-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        def bd():
            return run("bdate").stdout.strip()

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)
        FB.feed(inbox, "20260402", FB.Q2)
        r = run("stream", "DAILY", "--bdate", "20260402")
        check("daily stream 20260402 runs JFEEMINC", True, "JFEEMINC ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        by = {d["MC-HOUSEHOLD-ID"]: d for d in res}
        print("INFO 0402", [(d["MC-HOUSEHOLD-ID"], d["MC-BILL-TYPE"], d["MC-RESULT"], str(d["MC-GROSS-FEE"]),
                             str(d["MC-MIN-ADJ"]), str(d["MC-CAP-ADJ"]), str(d["MC-NET-FEE"])) for d in res])
        check("5 billing units checked", 5, len(res))
        check("result file framed by header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        check("trailer count 5", b"000000005", FRAME[-1][45:54] if len(FRAME) == 2 else FRAME)
        check("results sorted differences, overrides, none", [d["MC-SORT-SEQ"] for d in res],
              sorted(d["MC-SORT-SEQ"] for d in res))
        check("HHMIN minimum applied -> MINQ", "MINQ", by.get("HHMIN", {}).get("MC-RESULT"))
        check("HHMIN minimum adjustment 125.34", D("125.34"), D(str(by.get("HHMIN", {}).get("MC-MIN-ADJ", 0))))
        check("HHMIN net fee 250.00", D("250.00"), D(str(by.get("HHMIN", {}).get("MC-NET-FEE", 0))))
        check("HHCAP minimum then cap -> BOTH", "BOTH", by.get("HHCAP", {}).get("MC-RESULT"))
        check("HHCAP cap adjustment -187.67", D("-187.67"), D(str(by.get("HHCAP", {}).get("MC-CAP-ADJ", 0))))
        check("HHCAP net fee 62.33 (cap wins)", D("62.33"), D(str(by.get("HHCAP", {}).get("MC-NET-FEE", 0))))
        check("HHGS44 household of 2 accounts -> NONE", ("NONE", 2),
              (by.get("HHGS44", {}).get("MC-RESULT"), int(by.get("HHGS44", {}).get("MC-ACCT-CNT", 0))))
        check("HHGS42 / HHCLIF no override", ("NONE", "NONE"),
              (by.get("HHGS42", {}).get("MC-RESULT"), by.get("HHCLIF", {}).get("MC-RESULT")))
        check("no differences", 0, sum(1 for d in res if d["MC-RESULT"] == "DIFF"))
        run("job", "JFEERDEC", "--bdate", "20260402")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the minimum / cap section", True, has(dec, "MINIMUM / CAP CHECK (FEEB2600)"))
        check("decision report lists HHCAP BOTH", True, has(dec, "HHCAP", "BOTH"))
        check("decision report lists HHMIN 250.00", True, has(dec, "HHMIN", "250.00", "MINQ"))
        rb = run("job", "JFEEZMNC", "--bdate", "20260402")
        check("backup JFEEZMNC of the check result file", True, "MAXCC=000" in rb.stdout + rb.stderr)

        FB.feed(inbox, "20260511", FB.MAY)
        rolls = 0
        while bd() < "20260511" and rolls < 40:
            run("job", "JREFCALR", "--bdate", bd())
            rolls += 1
        check("rolled to 2026-05-11", "20260511", bd())
        r = run("stream", "DAILY", "--bdate", "20260511")
        check("daily stream 20260511 runs JFEEMINC", True, "JFEEMINC ENDED" in r.stdout + r.stderr
              and "ABEND" not in r.stdout + r.stderr)
        res = results(work)
        print("INFO 0511", [(d["MC-HOUSEHOLD-ID"], d["MC-ACCOUNT-NO"], d["MC-BILL-TYPE"], d["MC-RESULT"],
                             str(d["MC-NET-FEE"])) for d in res])
        n = [d for d in res if d["MC-ACCOUNT-NO"] == "AC00009010"]
        check("new account AC00009010 checked as bill type N", ["N"], [d["MC-BILL-TYPE"] for d in n])
        check("new account net fee 1,495.89, no override", [("NONE", D("1495.89"))],
              [(d["MC-RESULT"], D(str(d["MC-NET-FEE"]))) for d in n])
        check("earlier Q2 units checked again without differences", 6, len(res))

        # alter the net fee of one detail row: the check must report DIFF
        cat = Catalog(work)
        g = Path(cat.path(cat.resolve("WCL.FEE.JFEEBILL.BILLDTL(0)")[0]))
        dcb = Copybook.load(ROOT / "mainframe/copybooks/FEECBDTL.cpy")
        raw = bytearray(g.read_bytes())
        hit = False
        for i in range(0, len(raw), 200):
            rec = raw[i:i + 200]
            if dcb.get(rec, "FD-ACCOUNT-NO").strip() == "AC00009010":
                dcb.put(rec, "FD-NET-FEE", D("1500.00"))
                raw[i:i + 200] = rec
                hit = True
        g.write_bytes(bytes(raw))
        check("detail row AC00009010 altered", True, hit)
        rr = run("job", "JFEEMINC", "--bdate", "20260511")
        res = {d["MC-ACCOUNT-NO"]: d for d in results(work)}
        check("altered net fee -> DIFF", "DIFF", res.get("AC00009010", {}).get("MC-RESULT"))
        check("DIFF keeps billed and expected net", (D("1500.00"), D("1495.89")),
              (D(str(res.get("AC00009010", {}).get("MC-NET-FEE", 0))),
               D(str(res.get("AC00009010", {}).get("MC-EXP-NET", 0)))))
        spool = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*")
                        if p.is_file() and "JFEEMINC" in str(p))
        check("difference rejected", True, "DIFFERS FROM RULE" in spool)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE MINIMUM / CAP CHECK SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
