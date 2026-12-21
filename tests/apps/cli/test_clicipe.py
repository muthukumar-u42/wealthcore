#!/usr/bin/env python3
"""CLI CIP extract scenario test (CLIB5200 / JCLICIPE, sort CLISCIPX).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Golden seed (bdate 2026-03-16): 11 clients, 10 CIP VER, CL00003096 CIP PEND
since 2026-03-13 (deadline 2026-04-12, 3 days elapsed, 27 left). Then clients
are changed on CLIMAST (and their accounts on ACCTMAST):
  CL00003010  DOC, address mismatch, score 80, start 03-10      -> DOCREQ
  CL00003011  DOC, start 02-01 (deadline 03-03)                -> OVERDUE
  CL00003012  REJ                                              -> REJECT
  CL00003020  PEND, start 02-10 (deadline 03-12)               -> OVERDUE
  CL00003002  PEND, no start date                              -> CLI-BR-020 reject
  CL00003001  VER, stored score 90 but flags give 100          -> CLI-BR-020 reject
  CL00003090  VER, RST-CIP still active on AC00009001          -> CLI-BR-020 reject
  CL00003091  CIP status WXYZ                                  -> CLI-BR-020 reject
  CL00003095  client CLOSED                                    -> CLOSED

Usage: python3 tests/apps/cli/test_clicipe.py   (exit 0 = all pass)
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

OUT = "WCL.CLI.JCLICIPE.CIPEXT"
CB = Copybook.load(ROOT / "mainframe/copybooks/CLICCIPX.cpy")
FIELDS = ["CX-CLIENT-ID", "CX-CIP-STATUS", "CX-CIP-SCORE", "CX-SCORE-CALC", "CX-DEADLINE",
          "CX-DAYS-ELAPSED", "CX-DAYS-LEFT", "CX-NOTICE", "CX-NOTICE-PRIO", "CX-ACCT-COUNT",
          "CX-RST-CIP-COUNT", "CX-BRANCH", "CX-CLIENT-STATUS"]


def extract(work):
    cat = Catalog(work)
    b = Path(cat.path(cat.resolve(OUT + "(0)")[0])).read_bytes()
    rows = []
    for i in range(0, len(b), 300):
        r = b[i:i + 300]
        rows.append({f[3:].lower().replace("-", "_"): str(CB.get(r, f)).strip() for f in FIELDS})
    return rows


def rejects(work):
    cat = Catalog(work)
    try:
        b = Path(cat.path(cat.resolve("WCL.CLI.REJECTS(0)")[0])).read_bytes()
    except Exception:
        return []
    return [b[i:i + 400].decode() for i in range(0, len(b), 400) if b"CLIB5200" in b[i:i + 400]]


def fixture(work):
    cb, recs, save = ksds(work, "WCL.CLI.CLIMAST.KSDS", "CLICCLNT")
    for r in recs:
        c = str(cb.get(r, "CC-CLIENT-ID")).strip()
        if c == "CL00003010":
            cb.put(r, "CC-CIP-STATUS", "DOC")
            cb.put(r, "CC-CIP-ADDR-MATCH", "N")
            cb.put(r, "CC-CIP-SCORE", 80)
            cb.put(r, "CC-CIP-START-DATE", 20260310)
        elif c == "CL00003011":
            cb.put(r, "CC-CIP-STATUS", "DOC")
            cb.put(r, "CC-CIP-START-DATE", 20260201)
        elif c == "CL00003012":
            cb.put(r, "CC-CIP-STATUS", "REJ")
        elif c == "CL00003020":
            cb.put(r, "CC-CIP-STATUS", "PEND")
            cb.put(r, "CC-CIP-START-DATE", 20260210)
        elif c == "CL00003002":
            cb.put(r, "CC-CIP-STATUS", "PEND")
            cb.put(r, "CC-CIP-START-DATE", 0)
        elif c == "CL00003001":
            cb.put(r, "CC-CIP-SCORE", 90)
        elif c == "CL00003091":
            cb.put(r, "CC-CIP-STATUS", "WXYZ")
        elif c == "CL00003095":
            cb.put(r, "CC-STATUS", "CLOSED")
    save(recs)
    cb, recs, save = ksds(work, "WCL.CLI.ACCOUNT.KSDS", "CLICACCT")
    for r in recs:
        if str(cb.get(r, "AC-ACCOUNT-NO")).strip() == "AC00009001":
            cb.put(r, "AC-RST-CODE", "RST-CIP", 2)
    save(recs)


def main() -> int:
    tmp = Path(tempfile.mkdtemp(prefix="wc-clicipe-"))
    try:
        work = tmp / "work"
        run = runner(work, tmp / "inbox")
        check("init", 0, run("init", "--bdate", "20260316").returncode)
        r = run("job", "JCLICIPE", "--bdate", "20260316")
        check("golden run MAXCC 0", True, "MAXCC=0000" in r.stdout + r.stderr)
        ex = extract(work)
        check("11 clients extracted", 11, len(ex))
        by = {e["client_id"]: e for e in ex}
        p = by["CL00003096"]
        check("CL00003096 PEND since 03-13: deadline 04-12, 3 elapsed, 27 left",
              ("PEND", "PEND", "20260412", "3", "27", "4"),
              (p["cip_status"], p["notice"], p["deadline"], p["days_elapsed"], p["days_left"], p["notice_prio"]))
        v = by["CL00002201"]
        check("verified client: NONE, priority 8, score 100 = flags (CLI-EX-3 rule)",
              ("NONE", "8", "100", "100", "1", "BR0101"),
              (v["notice"], v["notice_prio"], v["cip_score"], v["score_calc"], v["acct_count"], v["branch"]))
        check("no rejects on the golden seed", 0, len(rejects(work)))

        fixture(work)
        r = run("job", "JCLICIPE", "--bdate", "20260316")
        check("changed run MAXCC 4 (severity 4 rejects)", True, "MAXCC=0004" in r.stdout + r.stderr)
        ex = extract(work)
        by = {e["client_id"]: e for e in ex}
        check("CL00003010 DOC within 30 days -> DOCREQ, score 80", ("DOCREQ", "3", "80", "20260409", "24"),
              tuple(by["CL00003010"][k] for k in ("notice", "notice_prio", "score_calc", "deadline", "days_left")))
        check("CL00003011 DOC past deadline 03-03 -> OVERDUE", ("OVERDUE", "2", "0"),
              tuple(by["CL00003011"][k] for k in ("notice", "notice_prio", "days_left")))
        check("CL00003012 REJ -> REJECT", ("REJECT", "1"), (by["CL00003012"]["notice"], by["CL00003012"]["notice_prio"]))
        check("CL00003020 PEND past deadline 03-12 -> OVERDUE", "OVERDUE", by["CL00003020"]["notice"])
        check("CL00003002 PEND without start date -> PEND, no deadline", ("PEND", "0"),
              (by["CL00003002"]["notice"], by["CL00003002"]["deadline"]))
        check("CL00003090 RST-CIP counted on its account", "1", by["CL00003090"]["rst_cip_count"])
        check("CL00003095 closed client -> CLOSED", "CLOSED", by["CL00003095"]["notice"])
        order = [(e["branch"], int(e["notice_prio"]), e["client_id"]) for e in ex]
        check("sorted by branch, notice priority, client (CLISCIPX)", sorted(order), order)
        rj = rejects(work)
        for rule, cid, text in (("CLI-BR-020", "CL00003002", "WITHOUT A VALID START DATE"),
                                ("CLI-BR-020", "CL00003001", "STORED CIP SCORE DIFFERS"),
                                ("CLI-BR-020", "CL00003090", "RST-CIP STILL ACTIVE"),
                                ("CLI-BR-020", "CL00003091", "UNKNOWN CIP STATUS")):
            check(f"reject {rule} {cid}: {text}", True, any(rule in x and cid in x and text in x for x in rj))
        check("4 rejects this run", 4, len(rj))

        r = run("job", "JCLIZCIP", "--bdate", "20260316")
        check("backup JCLIZCIP of the CIP extract", True, "MAXCC=000" in r.stdout + r.stderr)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"CLI CIP EXTRACT SCENARIO: {'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL ' + str(FAILS)}")
    return 0 if not FAILS else 1


if __name__ == "__main__":
    sys.exit(main())
