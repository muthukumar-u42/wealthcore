#!/usr/bin/env python3
"""ADV online screens on wc-cicssim.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
  advisor inquiry AD01 (ADVO0100): blank asks for an advisor id, known advisor
        shows the master, unknown advisor, PF3 ends the session.
Usage: python3 tests/apps/adv/test_advonl.py   (exit 0 = all pass)
"""
from __future__ import annotations
import os, subprocess, sys
from pathlib import Path
from decimal import Decimal as D

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "runtime" / "cicssim"))
FAILS: list[str] = []



def psql(sql: str) -> str:
    env = dict(os.environ, PGPASSWORD="wcl")
    return subprocess.run(["psql", "-h", "localhost", "-p", "5433", "-U", "wcl", "wealthcore", "-Atc", sql],
                          capture_output=True, text=True, env=env, check=True).stdout.strip()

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

    # ---- team / rep code maintenance AD02 -----------------------------
    psql("DELETE FROM wcl_adv.adv_team_member WHERE team_member_id LIKE 'TEAM8%'")
    psql("DELETE FROM wcl_adv.adv_rep_code WHERE rep_code_id LIKE 'R8%'")
    psql("DELETE FROM wcl_adv.adv_team WHERE team_id LIKE 'TEAM8%'")
    w = reg.terminal("ADVTST01")
    w.start("AD02")
    check("AD02 asks for an action", "ACTION R REP CODE, T TEAM, M MEMBER", lines(w)[21].strip())
    w.key("ACT", "t").key("TEAM", "TEAM8001").key("TNAME", "TEST TEAM").press("PF5")
    check("PF5 saves a team", True, lines(w)[21].strip().startswith("ADVSP003: TEAM TEAM8001 SAVED"))
    w.key("ACT", "R").key("REP", "R8000101").key("OTYP", "A").key("OID", "ADV10001").key("BRANCH", "BR0101").press("PF5")
    check("PF5 saves an advisor rep code", True, lines(w)[21].strip().startswith("ADVSP003: REP CODE R8000101 SAVED"))
    w.key("ACT", "M").key("TEAM", "TEAM8001").key("ADVID", "ADV10001").key("PCT", "60").press("PF5")
    check("PF5 saves a team member", True, "TEAM MEMBER TEAM8001-ADV10001 SAVED" in lines(w)[21])
    w.key("ACT", "M").key("TEAM", "TEAM8001").key("ADVID", "ADV10002").key("PCT", "50").press("PF5")
    check("member percent over 100 refused", True, "1009" in lines(w)[21])
    w.press("PF3")
    check("AD02 PF3 -> advisor inquiry", "AD01", lines(w)[0].strip()[:4])
    psql("DELETE FROM wcl_adv.adv_team_member WHERE team_member_id LIKE 'TEAM8%'")
    psql("DELETE FROM wcl_adv.adv_rep_code WHERE rep_code_id LIKE 'R8%'")
    psql("DELETE FROM wcl_adv.adv_team WHERE team_id LIKE 'TEAM8%'")
    psql("DELETE FROM wcl_adv.adv_sp_request_log WHERE request_id LIKE 'AD02%'")
    # ---- split agreement maintenance AD03 -----------------------------
    psql("DELETE FROM wcl_adv.adv_split_leg WHERE advisor_id LIKE 'SPL-8%'")
    psql("DELETE FROM wcl_adv.adv_split_agreement WHERE agreement_id LIKE 'SPL-8%'")
    w = reg.terminal("ADVTST01")
    w.start("AD03")
    check("AD03 asks for a split agreement", "ENTER SPLIT AGREEMENT AND PRESS PF5", lines(w)[21].strip())
    w.key("AGR", "SPL-8001").key("REP", "R8000301").key("EFROM", "20260410") \
        .key("BDATE", "20260402").key("LEGS", "ADV10001:P:60.0000;ADV10002:S:40.0000") \
        .key("APPR", "ADV10001 ADV10002").key("BMGR", "Y").press("PF5")
    check("PF5 submits a prospective split", True, "ADVSP004: SPLIT SPL-8001 SUBMITTED" in lines(w)[21])
    w.key("AGR", "SPL-8002").key("REP", "R8000302").key("EFROM", "20260401") \
        .key("BMGR", "Y").key("COMP", "N").key("FIN", "N").press("PF5")
    check("retroactive split without compliance and finance refused", True, "1032" in lines(w)[21])
    w.press("PF3")
    check("AD03 PF3 -> advisor inquiry", "AD01", lines(w)[0].strip()[:4])
    psql("DELETE FROM wcl_adv.adv_split_leg WHERE advisor_id LIKE 'SPL-8%'")
    psql("DELETE FROM wcl_adv.adv_split_agreement WHERE agreement_id LIKE 'SPL-8%'")
    psql("DELETE FROM wcl_adv.adv_sp_request_log WHERE request_id LIKE 'AD03%'")


    # ---- payout grid maintenance AD04 --------------------------------
    import shutil
    grid = ROOT / "work" / "data" / "WCL.ADV.GRID.KSDS"
    bak = Path("/tmp/advgrid-ad04.bak")
    shutil.copy(grid, bak)
    try:
        psql("DELETE FROM wcl_adv.adv_grid WHERE grid_id = 'GRID-STD'")
        w = reg.terminal("ADVMAKER")
        w.start("AD04")
        check("AD04 asks for a grid id", "ENTER GRID ID AND ACTION I S A R", lines(w)[21].strip())
        w.key("GRID", "GRID-STD").press("ENTER")
        check("AD04 inquiry shows the standard grid", ("STANDARD PAYOUT GRID 2026", "GRID FOUND"),
              (w.field("DESC").strip(), lines(w)[21].strip()))
        w.key("ACT", "S").key("ROLE", "ADV-ADM").key("GUAR", "0.4100").press("PF5")
        check("maker submit leaves the change pending", True,
              "SUBMITTED - PENDING FIN-CTL CHECKER" in lines(w)[21])
        w.key("ACT", "A").key("ROLE", "FIN-CTL").press("PF5")
        check("maker cannot approve own grid change", True, "1403" in lines(w)[21])
        c = reg.terminal("FINCHK01")
        c.start("AD04")
        c.key("GRID", "GRID-STD").press("ENTER")
        check("checker sees the pending grid", True, "PENDING CHANGE SHOWN" in lines(c)[21])
        c.key("ACT", "A").key("ROLE", "FIN-CTL").press("PF5")
        check("checker approves the grid change", ("GRID CHANGE APPROVED", "0.4100"),
              (lines(c)[21].strip(), c.field("GUAR").strip()))
        c.press("PF3")
        check("AD04 PF3 -> advisor inquiry", "AD01", lines(c)[0].strip()[:4])
    finally:
        shutil.copy(bak, grid)
        psql("DELETE FROM wcl_adv.adv_grid WHERE grid_id = 'GRID-STD'")


    # ---- production inquiry AD05 -------------------------------------
    w = reg.terminal("ADVTST01")
    w.start("AD05")
    check("AD05 asks for an advisor id", "TYPE AN ADVISOR ID", lines(w)[21].strip())
    w.key("ADVID", "adv10001").press("ENTER")
    check("AD05 shows production for ADV10001", ("PRODUCTION FOUND", "5", "129.82"),
          (lines(w)[21].strip(), w.field("ROWS").strip(), w.field("TOTAL").strip()))
    w.key("PERIOD", "202603").press("ENTER")
    check("AD05 period filter keeps the advisor", ("ADV10001", "5", "PRODUCTION FOUND"),
          (w.field("ADVID").strip(), w.field("ROWS").strip(), lines(w)[21].strip()))
    w.key("ADVID", "ADV19999").press("ENTER")
    check("AD05 unknown advisor has no production", "NO PRODUCTION FOR ADVISOR", lines(w)[21].strip())
    w.press("PF3")
    check("AD05 PF3 -> advisor inquiry", "AD01", lines(w)[0].strip()[:4])


    # ---- payout statement AD06 ---------------------------------------
    sys.path.insert(0, str(ROOT / "tests" / "apps" / "adv"))
    from test_advpayc import ksds
    cb, recs, save = ksds(ROOT / "work", "WCL.ADV.PAYOUT.KSDS", "ADVCPAYO")
    saved = [bytearray(x) for x in recs]
    try:
        recs = [x for x in recs if not (cb.get(x, "PO-ADVISOR-ID").strip() == "ADV10001"
                                       and str(cb.get(x, "PO-PERIOD")) == "202603")]
        recs.append(cb.new({
            "PO-ADVISOR-ID": "ADV10001", "PO-PERIOD": 202603,
            "PO-PROD-COMM": D("129.82"), "PO-PROD-CLAW": D("-10.00"),
            "PO-GROSS": D("50.00"), "PO-DEFERRED": D("5.00"),
            "PO-CLAW-PAYOUT": D("-4.00"), "PO-NET": D("45.00"),
            "PO-RATE-START": D("0.3000"), "PO-STATUS": "C",
        }))
        save(recs)
        w = reg.terminal("ADVTST01")
        w.start("AD06")
        check("AD06 asks for advisor and period", "TYPE AN ADVISOR ID AND PERIOD", lines(w)[21].strip())
        w.key("ADVID", "adv10001").key("PERIOD", "202603").press("ENTER")
        check("AD06 shows the payout statement", ("STATEMENT FOUND", "50.00", "45.00"),
              (lines(w)[21].strip(), w.field("GROSS").strip(), w.field("NET").strip()))
        w.key("PERIOD", "202602").press("ENTER")
        check("AD06 missing statement", "NO PAYOUT STATEMENT", lines(w)[21].strip())
        w.press("PF3")
        check("AD06 PF3 -> advisor inquiry", "AD01", lines(w)[0].strip()[:4])
    finally:
        if saved:
            save(saved)
        else:
            from wcrt.catalog import Catalog
            from wcrt.vsam import Vsam
            cat = Catalog(ROOT / "work")
            e = cat.get("WCL.ADV.PAYOUT.KSDS")
            Vsam(ROOT, (ROOT / "work" / "tmp")).create_empty(
                cat.path("WCL.ADV.PAYOUT.KSDS"), "KSDS",
                e["lrecl"], e["keyoff"], e["keylen"])

    # ---- adjustment entry AD07 ---------------------------------------
    psql("CREATE TABLE IF NOT EXISTS wcl_adv.adv_adjust_req ("
         "adjust_id varchar(16) primary key, advisor_id varchar(8) not null, "
         "amount numeric(15,2) not null, reason varchar(4) not null, "
         "maker varchar(8) not null, checker varchar(8) not null, "
         "status char(1) not null, bus_date integer not null)")
    psql("DELETE FROM wcl_adv.adv_adjust_req WHERE adjust_id LIKE 'ADJTEST%'")
    try:
        w = reg.terminal("ADVTST01")
        w.start("AD07")
        check("AD07 asks for an adjustment id", "TYPE AN ADJUSTMENT ID", lines(w)[21].strip())
        w.key("ADJID", "ADJTEST00000001").key("ACT", "S").key("ROLE", "adv-adm")\
         .key("ADVID", "adv10001").key("AMT", "500.00").key("REASON", "manl").press("PF5")
        check("AD07 maker submits a pending adjustment",
              ("SUBMITTED - PENDING FIN-CTL CHECKER", "PENDING", "ADVTST01"),
              (lines(w)[21].strip(), w.field("STAT").strip(), w.field("MAKER").strip()))
        row = psql("SELECT advisor_id||'|'||amount||'|'||status||'|'||maker||'|'||coalesce(checker,'') "
                   "FROM wcl_adv.adv_adjust_req WHERE adjust_id='ADJTEST00000001'")
        check("AD07 pending row stored", "ADV10001|500.00|P|ADVTST01|", row.replace(" ", ""))
        w.key("ACT", "S").press("PF5")
        check("AD07 duplicate id refused", "1409 ADJUSTMENT ID ALREADY EXISTS", lines(w)[21].strip())
        w.key("ADJID", "ADJTEST00000002").key("ACT", "S").key("ROLE", "FIN-CTL")\
         .key("ADVID", "ADV10001").key("AMT", "10.00").press("PF5")
        check("AD07 wrong maker role refused", "1403 MAKER ROLE MUST BE ADV-ADM", lines(w)[21].strip())
        w.key("ADJID", "ADJTEST00000003").key("ACT", "S").key("ROLE", "ADV-ADM")\
         .key("ADVID", "ADV19999").key("AMT", "10.00").press("PF5")
        check("AD07 unknown advisor refused", "ADVISOR NOT FOUND", lines(w)[21].strip())
        w.key("ADJID", "ADJTEST00000001").key("ACT", "I").press("ENTER")
        check("AD07 inquiry shows the pending adjustment",
              ("ADJUSTMENT FOUND", "ADV10001", "PENDING"),
              (lines(w)[21].strip(), w.field("ADVID").strip(), w.field("STAT").strip()))
        w.press("PF3")
        check("AD07 PF3 -> advisor inquiry", "AD01", lines(w)[0].strip()[:4])
    finally:
        psql("DELETE FROM wcl_adv.adv_adjust_req WHERE adjust_id LIKE 'ADJTEST%'")

    # ---- adjustment approval AD08 ------------------------------------
    psql("CREATE TABLE IF NOT EXISTS wcl_adv.adv_adjust_req ("
         "adjust_id varchar(16) primary key, advisor_id varchar(8) not null, "
         "amount numeric(15,2) not null, reason varchar(4) not null, "
         "maker varchar(8) not null, checker varchar(8) not null, "
         "status char(1) not null, bus_date integer not null)")
    psql("DELETE FROM wcl_adv.adv_adjust_req WHERE adjust_id LIKE 'ADJTEST%'")
    try:
        m = reg.terminal("ADVMAKER")
        m.start("AD07")
        m.key("ADJID", "ADJTEST00000011").key("ACT", "S").key("ROLE", "ADV-ADM")\
         .key("ADVID", "ADV10001").key("AMT", "250.00").key("REASON", "MANL").press("PF5")
        check("AD08 setup pending adjustment", "SUBMITTED - PENDING FIN-CTL CHECKER", lines(m)[21].strip())
        m.key("ADJID", "ADJTEST00000012").key("ACT", "S").key("ROLE", "ADV-ADM")\
         .key("ADVID", "ADV10002").key("AMT", "-40.00").press("PF5")
        check("AD08 setup second pending adjustment", "SUBMITTED - PENDING FIN-CTL CHECKER", lines(m)[21].strip())

        same = reg.terminal("ADVMAKER")
        same.start("AD08")
        check("AD08 asks for an adjustment id", "TYPE AN ADJUSTMENT ID", lines(same)[21].strip())
        same.key("ADJID", "ADJTEST00000011").key("ACT", "A").key("ROLE", "FIN-CTL").press("PF5")
        check("AD08 maker cannot approve own adjustment", "1403 CHECKER MUST NOT BE THE MAKER", lines(same)[21].strip())

        c = reg.terminal("FINCHK01")
        c.start("AD08")
        c.key("ADJID", "ADJTEST00000011").press("ENTER")
        check("AD08 checker sees the pending adjustment",
              ("ADJUSTMENT FOUND", "PENDING", "ADVMAKER"),
              (lines(c)[21].strip(), c.field("STAT").strip(), c.field("MAKER").strip()))
        c.key("ACT", "A").key("ROLE", "ADV-ADM").press("PF5")
        check("AD08 wrong checker role refused", "1403 CHECKER ROLE MUST BE FIN-CTL", lines(c)[21].strip())
        c.key("ACT", "A").key("ROLE", "FIN-CTL").press("PF5")
        check("AD08 checker approves the adjustment",
              ("ADJUSTMENT APPROVED", "APPROVED", "FINCHK01"),
              (lines(c)[21].strip(), c.field("STAT").strip(), c.field("CHECKER").strip()))
        row = psql("SELECT status||'|'||checker FROM wcl_adv.adv_adjust_req WHERE adjust_id='ADJTEST00000011'")
        check("AD08 approved row stored", "A|FINCHK01", row.replace(" ", ""))
        c.key("ACT", "A").press("PF5")
        check("AD08 second approval refused", "1409 ADJUSTMENT IS NOT PENDING", lines(c)[21].strip())
        c.key("ADJID", "ADJTEST00000012").key("ACT", "R").key("ROLE", "FIN-CTL").press("PF5")
        check("AD08 checker rejects the adjustment",
              ("ADJUSTMENT REJECTED", "REJECTED", "FINCHK01"),
              (lines(c)[21].strip(), c.field("STAT").strip(), c.field("CHECKER").strip()))
        row = psql("SELECT status||'|'||checker FROM wcl_adv.adv_adjust_req WHERE adjust_id='ADJTEST00000012'")
        check("AD08 rejected row stored", "R|FINCHK01", row.replace(" ", ""))
        c.press("PF3")
        check("AD08 PF3 -> advisor inquiry", "AD01", lines(c)[0].strip()[:4])
    finally:
        psql("DELETE FROM wcl_adv.adv_adjust_req WHERE adjust_id LIKE 'ADJTEST%'")

    print(f"\n{'ALL PASS' if not FAILS else str(len(FAILS)) + ' FAIL'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    rc = main()
    sys.exit(rc)
