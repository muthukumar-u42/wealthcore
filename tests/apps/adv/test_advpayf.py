#!/usr/bin/env python3
"""ADV payout file to payroll scenario test (ADVB7100 / JADVPAYF, sort ADVSPAYF).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Init 2026-04-02. Before BD+3 the prior-month payout is not stored, so JADVPAYF
writes a framed empty file. On 2026-04-06 (BD+3) JADVPAYC stores March payouts.
JADVPAYF then writes one payroll record per stored payout of 202603.
The stored payout is not changed. Rerun writes the same records.

Usage: python3 tests/apps/adv/test_advpayf.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, shutil, subprocess, sys, tempfile
from decimal import Decimal as D
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
sys.path.insert(0, str(ROOT / "tests/apps/csh"))
sys.path.insert(0, str(ROOT / "tests/apps/adv"))
from test_cshjrnl import check, FAILS  # noqa: E402
from test_advpayc import ksds, fixture  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
PCB = Copybook.load(ROOT / "mainframe/copybooks/ADVCPAYF.cpy")
PF = ["PF-ADVISOR-ID", "PF-BRANCH", "PF-PERIOD", "PF-PAY-DATE", "PF-NET",
      "PF-DEFERRED", "PF-RECEIVABLE", "PF-NOTE-FORG", "PF-SUNSET-ADJ",
      "PF-TAXABLE", "PF-STATUS", "PF-BUS-DATE"]
FRAME: list[bytes] = []


def results(work):
    cat = Catalog(work)
    try:
        path = cat.path(cat.resolve("WCL.ADV.JADVPAYF.PAYFILE(0)")[0])
    except Exception:
        FRAME.clear()
        return None
    b = Path(path).read_bytes()
    out = []
    FRAME.clear()
    for i in range(0, len(b), 160):
        r = b[i:i + 160]
        if r[:2] in (b"HD", b"TL"):
            FRAME.append(r)
            continue
        d = {f: PCB.get(r, f) for f in PF}
        out.append({k: (v.strip() if isinstance(v, str) else v) for k, v in d.items()})
    return out


def payouts(work):
    cb, recs, _ = ksds(work, "WCL.ADV.PAYOUT.KSDS", "ADVCPAYO")
    out = {}
    for x in recs:
        if int(cb.get(x, "PO-PERIOD")) != 202603:
            continue
        out[cb.get(x, "PO-ADVISOR-ID").strip()] = {
            "net": D(str(cb.get(x, "PO-NET"))),
            "def": D(str(cb.get(x, "PO-DEFERRED"))),
            "recv": D(str(cb.get(x, "PO-RECEIVABLE"))),
            "sun": D(str(cb.get(x, "PO-SUNSET-ADJ"))),
            "pay": int(cb.get(x, "PO-PAY-DATE")),
        }
    return out


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-advpayf-"))
    try:
        work, inbox = tmp / "work", tmp / "inbox"
        inbox.mkdir()
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        for k in ("DATASRC", "DATASRC_USR", "DATASRC_PWD"):
            env.pop(k, None)

        def run(*a):
            return subprocess.run([sys.executable, str(ROOT / "runtime/wcrun.py"), *a], env=env, cwd=ROOT,
                                  capture_output=True, text=True)

        check("init 2026-04-02", 0, run("init", "--bdate", "20260402").returncode)
        fixture(work)
        r = run("stream", "DAILY", "--bdate", "20260402")
        out = r.stdout + r.stderr
        check("daily stream 20260402 runs JADVPAYF", True, "JADVPAYF ENDED" in out and "ABEND" not in out)
        check("before BD+3: empty payroll file", [], results(work))
        check("framed header and trailer", [b"HD", b"TL"], [f[:2] for f in FRAME])
        rb = run("job", "JADVZPYF", "--bdate", "20260402")
        check("backup JADVZPYF before payout exists", True, "MAXCC=000" in rb.stdout + rb.stderr)

        run("job", "JREFCALR", "--bdate", "20260402")
        check("rolled to 2026-04-06", "20260406", run("bdate").stdout.strip())
        r = run("job", "JADVPAYC", "--bdate", "20260406")
        check("BD+3 payout run", True, "JADVPAYC ENDED" in r.stdout + r.stderr)
        before = payouts(work)
        print("INFO payouts", {k: {kk: str(vv) for kk, vv in v.items()} for k, v in before.items()})
        r = run("job", "JADVPAYF", "--bdate", "20260406")
        check("JADVPAYF after payout", True, "JADVPAYF ENDED" in r.stdout + r.stderr and "ABEND" not in r.stdout + r.stderr)
        res = results(work) or []
        print("INFO payfile", [(d["PF-ADVISOR-ID"], d["PF-BRANCH"], d["PF-PERIOD"], d["PF-PAY-DATE"],
                                str(d["PF-NET"]), str(d["PF-DEFERRED"]), str(d["PF-RECEIVABLE"]),
                                str(d["PF-NOTE-FORG"]), str(d["PF-TAXABLE"]), d["PF-STATUS"]) for d in res])
        check("one payroll record per stored March payout", sorted(before), sorted(d["PF-ADVISOR-ID"] for d in res))
        check("payroll period is 202603", {202603}, {int(d["PF-PERIOD"]) for d in res})
        check("net pay matches stored payout", True,
              all(D(str(d["PF-NET"])) == before[d["PF-ADVISOR-ID"]]["net"] for d in res) and len(res) == len(before))
        check("ADV10001 net 24,050.00 deferred 450.00 (gross 24,500.00)", True,
              any(d["PF-ADVISOR-ID"] == "ADV10001" and D(str(d["PF-NET"])) == D("24050.00")
                  and D(str(d["PF-DEFERRED"])) == D("450.00")
                  and D(str(d["PF-TAXABLE"])) == D("24500.00") for d in res))
        check("taxable is net + deferred + note forgiven", True,
              all(D(str(d["PF-TAXABLE"])) == D(str(d["PF-NET"])) + D(str(d["PF-DEFERRED"])) + D(str(d["PF-NOTE-FORG"])) for d in res))
        check("stored payout unchanged", before, payouts(work))
        check("framed", [b"HD", b"TL"], [f[:2] for f in FRAME])
        first = sorted((d["PF-ADVISOR-ID"], str(d["PF-NET"]), str(d["PF-TAXABLE"])) for d in res)
        rr = run("job", "JADVPAYF", "--bdate", "20260406")
        check("rerun JADVPAYF", True, "JADVPAYF ENDED" in rr.stdout + rr.stderr)
        again = sorted((d["PF-ADVISOR-ID"], str(d["PF-NET"]), str(d["PF-TAXABLE"])) for d in (results(work) or []))
        check("rerun writes the same payroll records", first, again)
        run("job", "JADVRDEC", "--bdate", "20260406")
        _, dec = report(work, "WCL.ADV.JADVRDEC.DECRPT")
        check("decision report has the payroll file section", True, has(dec, "PAYOUT FILE TO PAYROLL (ADVB7100)"))
        rb = run("job", "JADVZPYF", "--bdate", "20260406")
        check("backup JADVZPYF of the payroll file", True, "MAXCC=000" in rb.stdout + rb.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"ADV PAYROLL FILE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
