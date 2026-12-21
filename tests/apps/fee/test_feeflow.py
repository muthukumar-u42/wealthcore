#!/usr/bin/env python3
"""FEE significant flow adjustment scenario test (FEEB2500 / JFEEFLOW, sorts FEESFLWM, FEESFLOW).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02, billing scenario fixture (advisory schedules), AC00004417 sweep 500,000; daily stream.
  2026-04-06 journal AC00004417 -> AC00009010 150,000 (single flow >= 100,000)
     AC00004417 net -150,000: AUM 852,000 -> 702,000, annual 7,816 -> 6,616, 86 days left
                -> -1,200 x 86 / 365 = -282.74 (credit)
     AC00009010 net +150,000: AUM  90,000 -> 240,000, annual   900 -> 2,400 -> 1,500 x 86 / 365 = 353.42
  2026-04-07 journal AC00006120 -> AC00003388 60,000 (below 100,000: ignored);
            journal AC00004417 -> AC00009010 20,000 after an adjustment on 04-06 (not grouped again)
  2026-04-09 journal AC00006120 -> AC00003388 60,000: aggregated with 04-07 (2 business days) = 120,000
     AC00003388 AUM 134,800 -> 254,800, 83 days -> 1,200 x 83 / 365 = 272.88
     AC00006120 AUM 700,000 -> 580,000, annual 6,600 -> 5,640 -> -960 x 83 / 365 = -218.30
Rerun on 04-09: DUP, nothing stored twice. FEE daily decision report lists the adjustments
(reporting rule). Backups JFEEZFLW (result file) and JFEEZFLA (FLOWADJ cluster).

Usage: python3 tests/apps/fee/test_feeflow.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/fee"))
import test_cshjrnl as CJ  # noqa: E402
from test_cshjrnl import check, unload, edit, FAILS  # noqa: E402
import test_feebill as FB  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
FCB = Copybook.load(ROOT / "mainframe/copybooks/FEECFLOW.cpy")
FF = ["FL-ACCOUNT-NO", "FL-FLOW-START", "FL-FLOW-END", "FL-BUS-DATE", "FL-RESULT", "FL-FLOW-CNT", "FL-BD-SPAN",
      "FL-NET-FLOW", "FL-AUM-BEFORE", "FL-AUM-AFTER", "FL-DAYS-LEFT", "FL-ADJUST", "FL-SORT-SEQ"]
FRAME: list[bytes] = []


def gdg(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.FEE.JFEEFLOW.FLOWADJ(0)")[0])).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: FCB.get(r, f) for f in FF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def stored(work):
    cb, rs = unload(work, "WCL.FEE.FLOWADJ.KSDS", "FEECFLOW")
    return {(cb.get(r, "FL-ACCOUNT-NO").strip(), int(cb.get(r, "FL-FLOW-END"))): D(str(cb.get(r, "FL-ADJUST")))
            for r in rs}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feeflow-"))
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

        def day(bdate, recs=()):
            while bd() < bdate:
                run("job", "JREFCALR", "--bdate", bd())
            if recs:
                CJ.feed(inbox, bdate, list(recs))
            r = run("stream", "DAILY", "--bdate", bdate)
            check(f"daily stream {bdate}", True, "JFEEFLOW ENDED" in r.stdout + r.stderr
                  and "ABEND" not in r.stdout + r.stderr)

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        FB.fixture(work)

        def bal(cb, r):
            if cb.get(r, "CB-ACCOUNT-NO").strip() == "AC00004417":
                cb.put(r, "CB-SWEEP-BAL", 500000)
        edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal)
        day("20260402")
        check("no flows: result file framed only", [], gdg(work))
        check("no flows: header and trailer written", [b"HD", b"TL"], [f[:2] for f in FRAME])
        day("20260406", [CJ.J("JR2604060001", "AC00004417", "AC00009010", 150000, loa="LOA-0001",
                              maker="MK01", checker="CK01")])
        res = {d["FL-ACCOUNT-NO"]: d for d in gdg(work)}
        print("INFO 0406", [(k, v["FL-RESULT"], str(v["FL-NET-FLOW"]), str(v["FL-AUM-BEFORE"]),
                             str(v["FL-AUM-AFTER"]), str(v["FL-ADJUST"])) for k, v in res.items()])
        check("04-06 two significant single flows", ["AC00004417", "AC00009010"], sorted(res))
        a = res.get("AC00004417", {})
        check("AC00004417 net flow -150,000", D("-150000.00"), D(str(a.get("FL-NET-FLOW", 0))))
        check("AC00004417 AUM before 852,000 after 702,000", (D("852000.00"), D("702000.00")),
              (D(str(a.get("FL-AUM-BEFORE", 0))), D(str(a.get("FL-AUM-AFTER", 0)))))
        check("AC00004417 86 days left", 86, int(a.get("FL-DAYS-LEFT", 0)))
        check("AC00004417 adjustment -1,200 x 86 / 365 = -282.74", D("-282.74"), D(str(a.get("FL-ADJUST", 0))))
        b = res.get("AC00009010", {})
        check("AC00009010 adjustment 1,500 x 86 / 365 = 353.42", D("353.42"), D(str(b.get("FL-ADJUST", 0))))
        check("trailer count 2", b"000000002", FRAME[-1][45:54] if len(FRAME) == 2 else FRAME)
        check("trailer adjustment hash 70.68", b"+00000000000007068", FRAME[-1][54:72] if len(FRAME) == 2 else FRAME)
        day("20260407", [CJ.J("JR2604070001", "AC00006120", "AC00003388", 60000, loa="LOA-0002",
                              maker="MK01", checker="CK01"),
                         CJ.J("JR2604070002", "AC00004417", "AC00009010", 20000, loa="LOA-0003",
                              maker="MK01", checker="CK01")])
        check("04-07 flows below 100,000 and already adjusted flows: none", [], gdg(work))
        day("20260409", [CJ.J("JR2604090001", "AC00006120", "AC00003388", 60000, loa="LOA-0004",
                              maker="MK01", checker="CK01")])
        res = {d["FL-ACCOUNT-NO"]: d for d in gdg(work)}
        print("INFO 0409", [(k, v["FL-RESULT"], str(v["FL-FLOW-START"]), str(v["FL-FLOW-CNT"]), str(v["FL-BD-SPAN"]),
                             str(v["FL-NET-FLOW"]), str(v["FL-ADJUST"])) for k, v in res.items()])
        check("04-09 aggregated groups of both accounts", ["AC00003388", "AC00006120"], sorted(res))
        c = res.get("AC00003388", {})
        check("AC00003388 group 04-07 .. 04-09, 2 flows, span 2 business days",
              (20260407, 2, 2), (int(c.get("FL-FLOW-START", 0)), int(c.get("FL-FLOW-CNT", 0)),
                                 int(c.get("FL-BD-SPAN", 0))))
        check("AC00003388 adjustment 1,200 x 83 / 365 = 272.88", D("272.88"), D(str(c.get("FL-ADJUST", 0))))
        d = res.get("AC00006120", {})
        check("AC00006120 adjustment -960 x 83 / 365 = -218.30", D("-218.30"), D(str(d.get("FL-ADJUST", 0))))
        st = stored(work)
        check("FLOWADJ cluster holds 4 adjustments", 4, len(st))
        check("no second adjustment for the 04-06 accounts", [20260406],
              sorted(e for (acct, e) in st if acct == "AC00004417"))
        run("job", "JFEEFLOW", "--bdate", "20260409")
        res = gdg(work)
        check("rerun: both groups DUP", ["DUP", "DUP"], [x["FL-RESULT"] for x in res])
        check("rerun: still 4 adjustments stored", 4, len(stored(work)))
        run("job", "JFEERDEC", "--bdate", "20260409")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report has the significant flow section", True,
              has(dec, "SIGNIFICANT FLOW ADJUSTMENTS (FEEB2500)"))
        check("decision report lists AC00003388 adjustment", True, has(dec, "AC00003388", "254,800.00", "272.88"))
        check("decision report lists AC00006120 adjustment", True, has(dec, "AC00006120", "-218.30"))
        check("decision report summary line", True, has(dec, "SIGNIFICANT FLOW ADJUSTMENTS"))
        rb = run("job", "JFEEZFLW", "--bdate", "20260409")
        check("backup JFEEZFLW of the flow result file", True, "MAXCC=000" in rb.stdout + rb.stderr)
        rb = run("job", "JFEEZFLA", "--bdate", "20260409")
        check("backup JFEEZFLA of the FLOWADJ cluster", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE SIGNIFICANT FLOW SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
