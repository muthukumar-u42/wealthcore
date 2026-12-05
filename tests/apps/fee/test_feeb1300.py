#!/usr/bin/env python3
"""FEE scenario test: FEEB1300 discount application on the golden 2026-03-16 trades.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Runs in its own work directory (never touches work/): init, then 2026-03-16..17 through the
DAILY stream with the golden feeds plus tests/apps/fee/inbound/20260316/waivers.yaml.
Expected values are worked by hand from FEE-BR-002 / TRD-BR-037 / TRD-BR-041:
  GT-001 commission 127.72, 40% -> discount 51.09, commission 76.63, net 52,716.00 + 76.63 = 52,792.63;
  split 60/40 -> other leg ROUND(76.63 x 0.40) = 30.65, primary 45.98.
Usage: python3 tests/apps/fee/test_feeb1300.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, re, shutil, subprocess, sys, tempfile
from decimal import Decimal
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
from wcrt.inspect import flat_cluster  # noqa: E402

FAILS = []


def check(name, expected, actual):
    ok = str(expected) == str(actual)
    print(f"{'PASS' if ok else 'FAIL'}  {name:<48} expected {expected!s:>12}  actual {actual!s}")
    if not ok:
        FAILS.append(name)


def main() -> int:
    work = Path(tempfile.mkdtemp(prefix="wc-fee-"))
    inbox = Path(tempfile.mkdtemp(prefix="wc-fee-inbox-"))
    try:
        for d in (ROOT / "tests/golden/inbound").iterdir():
            shutil.copytree(d, inbox / d.name)
        shutil.copy(ROOT / "tests/apps/fee/inbound/20260316/waivers.yaml", inbox / "20260316")
        env = dict(os.environ, WC_WORK=str(work), WC_INBOX_ROOT=str(inbox))
        wc = [sys.executable, str(ROOT / "runtime/wcrun.py")]
        for args in (["init"], ["days", "20260316", "20260317"]):
            r = subprocess.run(wc + args, env=env, capture_output=True, text=True)
            if r.returncode not in (0, 4):
                print(r.stdout[-3000:], r.stderr[-3000:])
                print("FAIL  runtime", args, "rc", r.returncode)
                return 1
        trd = {t["TR-TRADE-ID"]: t for t in flat_cluster(ROOT, work, "WCL.TRD.TRDMAST.KSDS")}
        wv = {w["FW-ORDER-ID"]: w for w in flat_cluster(ROOT, work, "WCL.FEE.WAIVER.KSDS")}
        g1 = trd["WC20260316ORD0000417"]
        D = lambda x: Decimal(str(x)).quantize(Decimal("0.01"))  # noqa: E731
        check("FS-01 GT-001 discount amount", "51.09", D(g1["TR-FEE-DISCOUNT-AMT"]))
        check("FS-01 GT-001 commission after discount", "76.63", D(g1["TR-COMMISSION"]))
        check("FS-01 GT-001 net amount", "52792.63", D(g1["TR-NET-AMOUNT"]))
        check("FS-01 GT-001 waiver code", "RL", g1["TR-FEE-WAIVER-CD"])
        check("FS-01 GT-001 schedule id", "EQ-STD-0", g1["TR-FEE-SCHED-ID"])
        check("FS-01 GT-001 credit ADV10001 (primary 60%)", "45.98", D(g1["TR-ADV-CREDIT-AMT(1)"]))
        check("FS-01 GT-001 credit ADV10002 (40%)", "30.65", D(g1["TR-ADV-CREDIT-AMT(2)"]))
        check("FS-01 request status", "A", wv["O260316000000417"]["FW-STATUS"])
        check("FS-02 GT-003 70% with BR-MGR only", "R FEE-BR-002",
              f'{wv["O260316000000398"]["FW-STATUS"]} {wv["O260316000000398"]["FW-REJECT-RULE"]}')
        check("FS-02 GT-003 commission unchanged", "0.00",
              D(trd["WC20260316ORD0000398"]["TR-FEE-DISCOUNT-AMT"]))
        check("FS-03 GT-002 maker = checker", "R CTR-BR-020",
              f'{wv["O260316000000421"]["FW-STATUS"]} {wv["O260316000000421"]["FW-REJECT-RULE"]}')
        spool = "\n".join(f.read_text(errors="replace") for f in sorted((work / "spool").glob("R*/*SYSOUT*")))
        m = re.search(r"(J260316FEE\d{5})", spool)
        check("FS-04 FEE journal batch", "J260316FEE00001", m.group(1) if m else None)
        gl = flat_cluster(ROOT, work, "WCL.GLX.BALANCE.KSDS")
        dr = sum(Decimal(str(r["GB-DR-TOTAL"])) for r in gl)
        cr = sum(Decimal(str(r["GB-CR-TOTAL"])) for r in gl)
        check("FS-04 GL Dr = Cr after the discount posting", "0.00", D(dr - cr))
        rev = sum(Decimal(str(r["GB-DR-TOTAL"])) for r in gl if r["GB-GL-ACCT"] == "4000-00"
                  and r["GB-COST-CTR"] != "000000")
        check("FS-04 4000-00 debit at the branch cost centre", "51.09", D(rev))
        rcv = sum(Decimal(str(r["GB-CLOSING"])) for r in gl if r["GB-GL-ACCT"] == "1200-00")
        check("FS-05 1200-00 customer receivable clears at settlement", "0.00", D(rcv))
        g1 = {t["TR-TRADE-ID"]: t for t in flat_cluster(ROOT, work, "WCL.TRD.TRDMAST.KSDS")}["WC20260316ORD0000417"]
        check("FS-05 GT-001 cash after T+1 settlement", "7207.37", D(g1["TR-CASH-BAL-AFTER"]))
    finally:
        shutil.rmtree(work, ignore_errors=True)
        shutil.rmtree(inbox, ignore_errors=True)
    print(f"FEE SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
