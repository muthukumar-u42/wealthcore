#!/usr/bin/env python3
"""CLI account extract scenario test (CLIB5100 / JCLIACXT, sort CLISACXT).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Golden seed (bdate 2026-03-16): 10 accounts extracted, sorted by client and
account, check digits as stored in Postgres, RST-OFAC on AC00009001 blocks
buys, sells and withdrawals. Then accounts are changed on the VSAM master:
  AC00009010  RST-KYC active                         -> buys blocked
  AC00009011  RST-CIP expired 2026-03-01             -> not listed, no block
  AC00009012  RST-CIP expiring 2026-03-16 (today)    -> listed, buys + wdrl blocked
  AC00009020  CLOSING                                -> buys, sells, wdrl blocked
  AC00006120  stored check digit 5 (wrong)           -> CLI-BR-001 reject, RC 4
  AC00003388  client CL99999999 not on CLIMAST       -> CLI-BR-002 reject
  AC00009002  status DORMANT                         -> CLI-BR-031 reject

Usage: python3 tests/apps/cli/test_cliacxt.py   (exit 0 = all pass)
"""
from __future__ import annotations
import shutil, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime"))
for d in ("cpa", "csh", "adv"):
    sys.path.insert(0, str(ROOT / f"tests/apps/{d}"))
from test_cpaentl import runner, check, FAILS  # noqa: E402
from test_advpayc import ksds  # noqa: E402
from wcrt.catalog import Catalog  # noqa: E402
from wcrt.copybook import Copybook  # noqa: E402
from test_cshrpt import report  # noqa: E402

OUT = "WCL.CLI.JCLIACXT.ACCTOUT"
CB = Copybook.load(ROOT / "mainframe/copybooks/CLICACXT.cpy")


def extract(work, gen="(0)"):
    b = Path(Catalog(work).path(Catalog(work).resolve(OUT + gen)[0])).read_bytes()
    rows = []
    for i in range(0, len(b), 300):
        r = b[i:i + 300]
        g = lambda n, o=1: str(CB.get(r, n, o)).strip()
        rows.append({"acct": g("AX-ACCOUNT-NO"), "digit": g("AX-ACCT-CHECK"), "client": g("AX-CLIENT-ID"),
                     "type": g("AX-ACCT-TYPE"), "status": g("AX-STATUS"), "cnt": g("AX-RST-COUNT"),
                     "rst": "".join(str(CB.get(r, "AX-RST-CODE", k)) for k in range(1, 6)),
                     "buy": g("AX-BUY-BLOCKED"), "sell": g("AX-SELL-BLOCKED"), "wdrl": g("AX-WDRL-BLOCKED"),
                     "cip": g("AX-CIP-STATUS"), "rating": g("AX-RISK-RATING"), "bdate": g("AX-BUS-DATE"),
                     "len": len(r)})
    return rows


def rejects(work):
    try:
        b, _ = report(work, "WCL.CLI.REJECTS")
    except Exception:
        return []
    return [b[i:i + 400].decode() for i in range(0, len(b), 400)]


def fixture(work):
    cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    for r in recs:
        a = cb.get(r, "AC-ACCOUNT-NO").strip()
        if a == "AC00009010":
            cb.put(r, "AC-RST-CODE", "RST-KYC", 1)
        elif a == "AC00009011":
            cb.put(r, "AC-RST-CODE", "RST-CIP", 1)
            cb.put(r, "AC-RST-EXPIRY", 20260301, 1)
        elif a == "AC00009012":
            cb.put(r, "AC-RST-CODE", "RST-CIP", 1)
            cb.put(r, "AC-RST-EXPIRY", 20260316, 1)
        elif a == "AC00009020":
            cb.put(r, "AC-STATUS", "CLOSING")
        elif a == "AC00006120":
            cb.put(r, "AC-ACCT-CHECK", 5)
        elif a == "AC00003388":
            cb.put(r, "AC-CLIENT-ID", "CL99999999")
        elif a == "AC00009002":
            cb.put(r, "AC-STATUS", "DORMANT")
    save(recs)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-cliacxt-"))
    try:
        work = tmp / "work"
        run = runner(work, tmp / "inbox")
        check("init", 0, run("init", "--bdate", "20260316").returncode)
        r = run("job", "JCLIACXT", "--bdate", "20260316")
        o = r.stdout + r.stderr
        check("golden run MAXCC 0", True, "MAXCC=0000" in o)
        ex = extract(work)
        check("10 accounts extracted", 10, len(ex))
        check("every record LRECL 300", True, all(e["len"] == 300 for e in ex))
        keys = [(e["client"], e["acct"]) for e in ex]
        check("sorted by client, account (CLISACXT)", sorted(keys), keys)
        by = {e["acct"]: e for e in ex}
        digits = {a: e["digit"] for a, e in by.items()}
        check("check digits (CLI-BR-001, stored 0 -> computed)",
              sorted({"AC00003388": "6", "AC00004417": "2", "AC00006120": "0", "AC00009001": "9",
               "AC00009002": "7", "AC00009010": "0", "AC00009011": "8", "AC00009012": "6",
               "AC00009020": "9"}.items()),
              sorted((a, d) for a, d in digits.items() if a != "ERR00001"))
        of = by["AC00009001"]
        check("AC00009001 RST-OFAC listed, buys/sells/withdrawals blocked",
              ("RST-OFAC", "1", "Y", "Y", "Y", "HIGH"),
              (of["rst"].strip(), of["cnt"], of["buy"], of["sell"], of["wdrl"], of["rating"].strip()))
        check("unrestricted open account: no blocks", ("0", "N", "N", "N"),
              tuple(by["AC00004417"][k] for k in ("cnt", "buy", "sell", "wdrl")))
        check("client attributes joined (CIP VER)", "VER", by["AC00004417"]["cip"].strip())
        check("house account ERR00001 without customer: no reject", "HO", by["ERR00001"]["type"])
        check("business date stamped", True, all(e["bdate"] == "20260316" for e in ex))
        check("no rejects on the golden seed", 0, len(rejects(work)))

        fixture(work)
        r = run("job", "JCLIACXT", "--bdate", "20260316")
        o = r.stdout + r.stderr
        check("changed run MAXCC 4 (severity 4 rejects)", True, "MAXCC=0004" in o)
        by = {e["acct"]: e for e in extract(work)}
        check("AC00009010 RST-KYC: buys blocked, sells and withdrawals open", ("1", "Y", "N", "N"),
              tuple(by["AC00009010"][k] for k in ("cnt", "buy", "sell", "wdrl")))
        check("AC00009011 RST-CIP expired 03-01: not listed, no block", ("0", "", "N"),
              (by["AC00009011"]["cnt"], by["AC00009011"]["rst"].strip(), by["AC00009011"]["buy"]))
        check("AC00009012 RST-CIP expiring today: listed, buys + withdrawals blocked",
              ("RST-CIP", "1", "Y", "N", "Y"),
              (by["AC00009012"]["rst"].strip(),) + tuple(by["AC00009012"][k] for k in ("cnt", "buy", "sell", "wdrl")))
        check("AC00009020 CLOSING: buys, sells, withdrawals blocked (CLI-BR-031)", ("Y", "Y", "Y"),
              tuple(by["AC00009020"][k] for k in ("buy", "sell", "wdrl")))
        check("AC00006120 wrong stored digit kept in the extract", "5", by["AC00006120"]["digit"])
        check("AC00003388 unknown client extracted with blank client fields", "", by["AC00003388"]["cip"].strip())
        rj = rejects(work)
        new = [x for x in rj if "CLIB5100" in x]
        check("reject CLI-BR-001 on AC00006120", True,
              any("CLI-BR-001" in x and "AC00006120" in x for x in new))
        check("reject CLI-BR-002 on AC00003388", True,
              any("CLI-BR-002" in x and "AC00003388" in x and "CL99999999" in x for x in new))
        check("reject CLI-BR-031 on AC00009002 DORMANT", True,
              any("CLI-BR-031" in x and "AC00009002" in x for x in new))
        check("3 rejects this run", 3, len(new))

        r = run("job", "JCLIZACX", "--bdate", "20260316")
        check("backup JCLIZACX of the extract", True, "MAXCC=000" in (r.stdout + r.stderr))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CLI ACCOUNT EXTRACT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
