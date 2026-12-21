#!/usr/bin/env python3
"""FEE billing AUM capture scenario test (FEEB2100 / JFEEAUMC, sort FEESAUMC).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Days 1-3 (2026-03-16..18): no account has an advisory fee schedule, so the
  capture writes only the header and trailer.
Then advisory schedules are assigned as in the billing scenario, account
  AC00009010 is opened 2026-04-01 (new in Q2) and JFEEAUMC runs on
  2026-04-02: quarter-end rows valued at the last valuation on or before
  2026-03-31 (warning sev 2 when older), the new account carries its funding
  date and funding AUM, an unknown schedule is rejected, and VALDATE
  overrides the quarter end. The captured file is framed and sorted.
The FEE daily decision report lists the capture (reporting rule).
Backup JFEEZAUM of the captured file.

Usage: python3 tests/apps/fee/test_feeaumc.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
from test_cshjrnl import check, unload, edit, FAILS  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
ACB = Copybook.load(ROOT / "mainframe/copybooks/FEECBAUM.cpy")
HCB = Copybook.load(ROOT / "mainframe/copybooks/WCFILHDR.cpy")
ACC = {"AC00004417": "ADVTIERA", "AC00006120": "ADVTIERA", "AC00003388": "ADVTIERA", "AC00009011": "ADVTIERA",
       "AC00009012": "ADVTIERA", "AC00009002": "ADVCLIFA", "AC00009001": "ADVTIERA", "AC00009010": "ADVTIERA",
       "AC00009020": "NOSUCH00"}


def raw(work, current=False):
    cat = Catalog(work)
    p = cat.path("WCL.FEE.AUMCUR") if current else cat.path(cat.resolve("WCL.FEE.JFEEAUMC.BILLAUM(0)")[0])
    b = Path(p).read_bytes()
    return [b[i:i + 150] for i in range(0, len(b), 150)]


def rows(work):
    out = {}
    for r in raw(work):
        if r[:2] == b"FA":
            d = {f: ACB.get(r, f) for f in ("FA-ACCOUNT-NO", "FA-VALUATION-DATE", "FA-BILLABLE-AUM",
                                            "FA-EXCLUDED-AUM", "FA-FUNDING-DATE", "FA-FUNDING-AUM")}
            out[str(d["FA-ACCOUNT-NO"]).strip()] = {k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()}
    return out


def valuations(work):
    cb, rs = unload(work, "WCL.PRT.ACCTVAL.KSDS", "PRTCAVAL")
    out = {}
    for r in rs:
        a = cb.get(r, "AV-ACCOUNT-NO").strip()
        out.setdefault(a, []).append((int(cb.get(r, "AV-VAL-DATE")), D(str(cb.get(r, "AV-ACCT-VALUE")))))
    return {a: sorted(v) for a, v in out.items()}


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-feeaumc-"))
    try:
        work = tmp / "work"
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(ROOT / "tests/golden/inbound"))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)
        check("init", 0, run("init").returncode)
        check("days 1-3 stream", 0, run("days", "20260316", "20260318").returncode)
        r0 = raw(work)
        check("day 3: no advisory accounts, header and trailer only", [b"HD", b"TL"], [x[:2] for x in r0])
        check("day 3: sort sequence 1 / 3", [b"1", b"3"], [x[149:150] for x in r0])
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("day 3: decision report has the capture section", True, has(dec, "BILLING AUM CAPTURE (FEEB2100)"))

        def acct(cb, r):
            a = cb.get(r, "AC-ACCOUNT-NO").strip()
            if a in ACC:
                cb.put(r, "AC-ADV-FEE-SCHED", ACC[a])
            if a == "AC00009010":
                cb.put(r, "AC-OPEN-DATE", 20260401)
        edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)

        def fund(cb, recs):
            src = [r for r in recs if cb.get(r, "AV-ACCOUNT-NO").strip() == "AC00009010"][-1]
            g = bytearray(src)
            cb.put(g, "AV-VAL-DATE", 20260401)
            cb.put(g, "AV-ACCT-VALUE", D("1250000.00"))
            return [g]
        edit(work, "WCL.PRT.ACCTVAL.KSDS", "PRTCAVAL", lambda cb, r: None, fund)
        vals = valuations(work)
        rolls = 0
        while run("bdate").stdout.strip() < "20260402" and rolls < 40:
            run("job", "JREFCALR", "--bdate", run("bdate").stdout.strip())
            rolls += 1
        check("business date rolled to 20260402", "20260402", run("bdate").stdout.strip())
        rr = run("job", "JFEEAUMC", "--bdate", "20260402")
        out = rr.stdout + rr.stderr
        check("JFEEAUMC on 20260402 ends", True, "JFEEAUMC ENDED" in out)
        rw = raw(work)
        check("file framed by HD and TL", (b"HD", b"TL"), (rw[0][:2], rw[-1][:2]))
        check("sort sequence header 1, data 2, trailer 3", [b"1"] + [b"2"] * (len(rw) - 2) + [b"3"],
              [x[149:150] for x in rw])
        data = [x[2:12] for x in rw if x[:2] == b"FA"]
        check("data records in account order", data, sorted(data))
        rs = rows(work)
        print("INFO rows", {k: {kk: str(vv) for kk, vv in v.items()} for k, v in sorted(rs.items())})
        noval = [a for a in ACC if not [v for v in vals.get(a, []) if v[0] <= 20260331]
                 and a != "AC00009010"]
        print("INFO accounts without a valuation on or before quarter end", noval, sorted(vals))
        check("quarter-end rows + new account = advisory accounts with a valuation",
              len(ACC) - len(noval), len(rs))
        check("accounts without a valuation are not written", True, all(a not in rs for a in noval))
        tl = rw[-1]
        check("trailer count", len(rs), int(HCB.get(tl, "FH-REC-COUNT")))
        check("trailer hash = billable AUM", sum(D(str(v["FA-BILLABLE-AUM"])) for v in rs.values()),
              D(str(HCB.get(tl, "FH-HASH-TOTAL"))))
        for a in ("AC00004417", "AC00006120", "AC00003388", "AC00009011", "AC00009012", "AC00009002",
                  "AC00009001", "AC00009020"):
            le = [v for v in vals.get(a, []) if v[0] <= 20260331]
            if le and a in rs:
                check(f"{a}: quarter-end row valued {le[-1][0]}", (le[-1][0], le[-1][1]),
                      (int(rs[a]["FA-VALUATION-DATE"]), D(str(rs[a]["FA-BILLABLE-AUM"]))))
        check("new account AC00009010 funding date 20260401", 20260401, int(rs["AC00009010"]["FA-FUNDING-DATE"]))
        nv = [v for v in vals.get("AC00009010", []) if v[0] >= 20260401]
        if nv:
            check("new account funding AUM = first valuation on/after open", nv[0][1],
                  D(str(rs["AC00009010"]["FA-FUNDING-AUM"])))
        check("account without advisory schedule not captured", False, "ERR00001" in rs)
        spool = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*")
                        if p.is_file() and "JFEEAUMC" in str(p))
        check("unknown advisory schedule rejected", True, "ADVISORY FEE SCHEDULE NOT ON FILE" in spool)
        check("valuation older than quarter end reported", True, "OLDER THAN THE QUARTER END" in spool)
        run("job", "JFEERDEC", "--bdate", "20260402")
        _, dec = report(work, "WCL.FEE.JFEERDEC.DECRPT")
        check("decision report lists a quarter-end capture row", True, has(dec, "AC00004417", "QEND"))
        check("decision report lists the new account funding row", True, has(dec, "AC00009010", "NEW"))
        tot = sum(D(str(v["FA-BILLABLE-AUM"])) for v in rs.values())
        check("decision report summary line", True, has(dec, "BILLING AUM CAPTURED", f"{tot:,.2f}"))
        rb = run("job", "JFEEZAUM", "--bdate", "20260402")
        check("backup JFEEZAUM of the captured file", True, "MAXCC=000" in rb.stdout + rb.stderr)
        bpath = Path(Catalog(work).path("WCL.REF.BUSDT"))
        saved = bpath.read_bytes()
        bpath.write_bytes(b"BD20260402" + saved[10:18] + b"20260403" + saved[26:])
        rr = run("job", "JFEEAUMC", "--bdate", "20260402", "--sym", "VALDATE=20260317")
        bpath.write_bytes(saved)
        rs = rows(work)
        print("INFO VALDATE rows", {k: (str(v["FA-VALUATION-DATE"]), str(v["FA-BILLABLE-AUM"]))
                                    for k, v in sorted(rs.items())})
        check("VALDATE=20260317 overrides the quarter end", True,
              all(int(v["FA-VALUATION-DATE"]) <= 20260317 for v in rs.values() if int(v["FA-FUNDING-DATE"]) == 0))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"FEE BILLING AUM CAPTURE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
