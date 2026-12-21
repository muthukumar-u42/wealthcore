#!/usr/bin/env python3
"""CSH bucket allocator scenario test (CSHU2400 called by CSHB2200 / JCSHSETL).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Days 1-3 (2026-03-16..18, full DAILY stream, golden feeds) run unchanged.
Then settled client trades are cloned into TRDMAST for business date
2026-03-18 with the cash move cleared, balances and securities are set as a
fixture, and JCSHSETL is rerun on 2026-03-18:
  MG AC00009020 buy marginable 10,000, cash 5,000 -> type 1: cash then sweep
  MG AC00009020 buy marginable 3,000, cash now 0  -> margin bucket M
  MG buy non-marginable, cash 0, sweep credit   -> type 1, sweep redeemed
  MG sell with margin debit                     -> debit repaid first
  CA short sale                                 -> short bucket H (TSEL)
  CA buy beyond cash + sweep                    -> type 1 overdraft, CSH-BR-011
  buy of a security not on SECMAST              -> treated as marginable, reject
The CSH daily transaction report lists the settlement moves (reporting rule).

Usage: python3 tests/apps/csh/test_cshbkt.py   (exit 0 = all pass)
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
from test_cshrpt import report, has  # noqa: E402

FAILS.clear()
# trade suffix, account, type, side, security, net
TRADES = [
    ("9001", "AC00009020", "MG", "B", "TFAC", "10000.00"),
    ("9002", "AC00009020", "MG", "B", "TFAC", "3000.00"),
    ("9003", "AC00009001", "MG", "B", "NWMGN0", "4000.00"),
    ("9004", "AC00009002", "MG", "S", "TFAC", "7000.00"),
    ("9005", "AC00009011", "CA", "SS", "TFAC", "5000.00"),
    ("9006", "AC00009012", "CA", "B", "TFAC", "50000.00"),
    ("9007", "AC00009010", "CA", "B", "NOSEC9", "1000.00"),
]
# account -> (cash, sweep, margin debit, short)
BAL = {"AC00009020": (5000, 20000, 50000, 0), "AC00009001": (0, 10000, 0, 0), "AC00009002": (0, 0, 5000, 0),
       "AC00009011": (0, 1000, 0, 0), "AC00009012": (1000, 2000, 0, 0), "AC00009010": (5000, 0, 0, 0)}
MG = {"AC00009020", "AC00009001", "AC00009002"}


def balances(work):
    cb, rs = unload(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM")
    return {cb.get(r, "CB-ACCOUNT-NO").strip(): tuple(D(str(cb.get(r, f))) for f in
            ("CB-CASH-BAL", "CB-SWEEP-BAL", "CB-MARGIN-DEBIT", "CB-SHORT-BAL")) for r in rs}


def moves(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve("WCL.CSH.JCSHSETL.MOVES(0)")[0])).read_bytes()
    from wcrt.copybook import Copybook
    cb = Copybook.load(ROOT / "mainframe/copybooks/CSHCMOVE.cpy")
    out = {}
    for i in range(0, len(b), 150):
        r = b[i:i + 150]
        ref = str(cb.get(r, "MV-SOURCE-REF")).strip()
        if ref.startswith("WCTEST"):
            out[ref[-4:]] = (str(cb.get(r, "MV-TYPE")).strip(), str(cb.get(r, "MV-BUCKET")).strip(),
                             D(str(cb.get(r, "MV-AMOUNT"))), D(str(cb.get(r, "MV-SWEEP-REDEEM"))))
    return out


def fixture(work):
    def bal(cb, r):
        a = cb.get(r, "CB-ACCOUNT-NO").strip()
        if a in BAL:
            for f, v in zip(("CB-CASH-BAL", "CB-SWEEP-BAL", "CB-MARGIN-DEBIT", "CB-SHORT-BAL"), BAL[a]):
                cb.put(r, f, D(v))
    edit(work, "WCL.CSH.BALANCE.KSDS", "CSHCBALM", bal)

    def acct(cb, r):
        if cb.get(r, "AC-ACCOUNT-NO").strip() in MG:
            cb.put(r, "AC-ACCT-TYPE", "MG")
    edit(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT", acct)

    def sec(cb, recs):
        src = [r for r in recs if cb.get(r, "SM-SECURITY-ID").strip() == "TFAC"][0]
        g = bytearray(src)
        cb.put(g, "SM-SECURITY-ID", "NWMGN0")
        cb.put(g, "SM-MARGINABLE", "N")
        return [g]
    edit(work, "WCL.REF.SECMAST.KSDS", "REFCSECM", lambda cb, r: None, sec)

    def trades(cb, recs):
        src = [r for r in recs if cb.get(r, "TR-TRADE-ID").strip().endswith("0611")][0]
        out = []
        for sfx, acct_, typ, side, secid, net in TRADES:
            g = bytearray(src)
            cb.put(g, "TR-TRADE-ID", "WCTEST" + sfx.rjust(14, "0"))
            cb.put(g, "TR-ACCOUNT-NO", acct_)
            cb.put(g, "TR-ACCT-TYPE", typ)
            cb.put(g, "TR-SIDE", side)
            cb.put(g, "TR-SECURITY-ID", secid)
            cb.put(g, "TR-NET-AMOUNT", D(net))
            cb.put(g, "TR-STL-STATUS", "ST")
            cb.put(g, "TR-ACT-SETTLE-DATE", 20260318)
            cb.put(g, "TR-CASH-MOVE-ID", " ")
            cb.put(g, "TR-REVERSAL-IND", "N")
            out.append(g)
        return out
    edit(work, "WCL.TRD.TRDMAST.KSDS", "WCTRDREC", lambda cb, r: None, trades)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cshbkt-"))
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
        fixture(work)
        bpath = Path(Catalog(work).path("WCL.REF.BUSDT"))
        saved = bpath.read_bytes()
        bpath.write_bytes(b"BD20260318" + saved[10:18] + b"20260319" + saved[26:])
        rr = run("job", "JCSHSETL", "--bdate", "20260318")
        out = rr.stdout + rr.stderr
        check("JCSHSETL rerun ends", True, "JCSHSETL ENDED" in out)
        mv = moves(work)
        bl = balances(work)
        print("INFO moves", {k: tuple(map(str, v)) for k, v in sorted(mv.items())})
        print("INFO balances", {k: tuple(map(str, v)) for k, v in sorted(bl.items()) if k in BAL})
        check("7 settlement moves for the test trades", 7, len(mv))
        check("MG buy marginable with cash credit -> type 1", ("TBUY", "S", D("-10000.00"), D("5000.00")),
              mv.get("9001"))
        check("MG buy marginable, cash credit used up -> margin bucket", ("TBUY", "M"),
              mv.get("9002", ("", ""))[:2])
        check("MG buy marginable -> margin debit 53,000", D("53000.00"), bl["AC00009020"][2])
        check("MG buy type 1 -> cash 0, sweep 15,000", (D("0.00"), D("15000.00")), bl["AC00009020"][:2])
        check("MG buy non-marginable -> type 1, sweep redeemed 4,000", ("TBUY", "S", D("-4000.00"), D("4000.00")),
              mv.get("9003"))
        check("MG buy non-marginable leaves the margin debit 0", D("0.00"), bl["AC00009001"][2])
        check("MG buy non-marginable sweep 6,000", D("6000.00"), bl["AC00009001"][1])
        check("MG sell repays the margin debit first", ("TSEL", "M"), mv.get("9004", ("", ""))[:2])
        check("MG sell -> margin debit 0, rest 2,000 to cash", (D("2000.00"), D("0.00")), (bl["AC00009002"][0],
                                                                                   bl["AC00009002"][2]))
        check("CA short sale -> short bucket H", ("TSEL", "H"), mv.get("9005", ("", ""))[:2])
        check("CA short sale proceeds 5,000 in the short bucket", D("5000.00"), bl["AC00009011"][3])
        check("CA short sale leaves sweep unchanged", D("1000.00"), bl["AC00009011"][1])
        check("CA buy beyond cash + sweep -> overdraft in type 1", D("-47000.00"), bl["AC00009012"][0])
        check("unknown security treated as marginable, cash account type 1", ("TBUY", "C"),
              mv.get("9007", ("", ""))[:2])
        spool = "".join(p.read_text(errors="replace") for p in (work / "spool").rglob("*")
                        if p.is_file() and "JCSHSETL" in str(p))
        check("reject CSH-BR-011 cash account overdrawn", True, "REG T PAYMENT DUE" in spool)
        check("reject security not on SECMAST", True, "SECURITY NOT ON SECMAST" in spool)
        check("rerun RC 4", True, "MAXCC=0004" in out)
        run("job", "JCSHRTRN", "--bdate", "20260318")
        bpath.write_bytes(saved)
        _, trn = report(work, "WCL.CSH.JCSHRTRN.TRNRPT")
        check("transaction report lists the short-bucket settlement", True, has(trn, "AC00009011", "TSEL"))
        check("transaction report lists the margin-bucket buy", True, has(trn, "AC00009020", "TBUY"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CSH BUCKET ALLOCATOR SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
