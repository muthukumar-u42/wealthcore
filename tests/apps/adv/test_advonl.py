#!/usr/bin/env python3
"""ADV online screens on wc-cicssim.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  advisor inquiry AD01 (ADVO0100): blank asks for an advisor id, known advisor
        shows the master, unknown advisor, PF3 ends the session.
Usage: python3 tests/apps/adv/test_advonl.py   (exit 0 = all pass)
"""
from __future__ import annotations
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime" / "cicssim"))
FAILS: list[str] = []


def check(name, exp, got):
    ok = exp == got
    print(f"{'PASS' if ok else 'FAIL'} {name}" + ("" if ok else f": expected {exp!r} got {got!r}"))
    if not ok:
        FAILS.append(name)


def lines(w):
    return w.screen_text().splitlines()


def main() -> int:
    import cicssim
    reg = cicssim.Region()
    w = reg.terminal("ADVTST01")
    w.start("AD01")
    check("AD01 asks for an advisor id", "TYPE AN ADVISOR ID", lines(w)[21].strip())
    w.key("ADVID", "adv10001").press("ENTER")
    check("known advisor", ("ADV10001", "ADVISOR ALPHA (SYNTHETIC)", "ACTIVE", "BR0101", "S7 S66", "ADVISOR FOUND"),
          (w.field("ADVID").strip(), w.field("NAME").strip(), w.field("STAT").strip(),
           w.field("BRANCH").strip(), w.field("REGS").strip(), lines(w)[21].strip()))
    w.key("ADVID", "ADV19999").press("ENTER")
    check("unknown advisor", "ADVISOR NOT FOUND", lines(w)[21].strip())
    w.press("PF3")
    check("PF3 ends the session", True, "ADV SESSION ENDED" in "\n".join(lines(w)))
    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
