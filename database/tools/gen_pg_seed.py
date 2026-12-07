"""Generate PostgreSQL seed SQL from the golden seed YAML (same source as the VSAM loads).

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
Output: database/postgres/seed/01_golden.sql  (idempotent: ON CONFLICT DO NOTHING)
"""
from __future__ import annotations
import sys
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parents[2]
# seed section -> (table, {column: copybook field})
MAP = {
    "REFSEC": ("wcl_ref.ref_security", {"security_id": "SM-SECURITY-ID", "cusip": "SM-CUSIP", "isin": "SM-ISIN",
                                        "symbol": "SM-SYMBOL", "description": "SM-DESCRIPTION",
                                        "asset_class": "SM-ASSET-CLASS", "exchange_mic": "SM-EXCHANGE-MIC",
                                        "status": "SM-STATUS", "price_mult": "SM-PRICE-MULT",
                                        "sub_type": "SM-SUB-TYPE", "issuer_id": "SM-ISSUER-ID",
                                        "country": "SM-COUNTRY", "currency": "SM-CURRENCY",
                                        "lot_size": "SM-LOT-SIZE", "risk_class": "SM-RISK-CLASS",
                                        "marginable_flag": "SM-MARGINABLE", "dtc_eligible": "SM-DTC-ELIGIBLE",
                                        "restricted_flag": "SM-RESTRICTED"}),
    "CLIACCT": ("wcl_cli.cli_account", {"account_no": "AC-ACCOUNT-NO", "client_id": "AC-CLIENT-ID",
                                        "acct_type": "AC-ACCT-TYPE", "status": "AC-STATUS",
                                        "lot_method": "AC-LOT-METHOD", "primary_advisor_id": "AC-PRIMARY-ADV",
                                        "branch": "AC-BRANCH", "open_date": "AC-OPEN-DATE",
                                        "sweep_flag": "AC-SWEEP-FLAG",
                                        "acct_check": lambda r: luhn8(r["AC-ACCOUNT-NO"]),
                                        "fee_schedule_id": lambda r: (
                                            str(r.get("AC-ADV-FEE-SCHED") or "").strip() or None),
                                        "margin_agreement_date": lambda r: "2020-01-15"
                                        if r.get("AC-MARGIN-AGREEMENT") == "Y" else None,
                                        # account-level suitability profile (93_ord_ext.sql; ORDSP001 -> ORDB1100)
                                        "risk_tolerance": "AC-RISK-TOLERANCE", "objective": "AC-OBJECTIVE",
                                        "time_horizon": "AC-TIME-HORIZON", "liquidity_need": "AC-LIQUIDITY-NEED",
                                        "conc_exempt": "AC-CONC-EXEMPT", "profile_date": "AC-PROFILE-DATE",
                                        "client_age": "AC-CLIENT-AGE",
                                        "avg_equity_12m": lambda r: r.get("AC-AVG-EQUITY-12M") or 0,
                                        "purchases_12m": lambda r: r.get("AC-PURCHASES-12M") or 0,
                                        "costs_12m": lambda r: r.get("AC-COSTS-12M") or 0}),
    # CLI client master + investment profile (profile id = client id; CLISP002 reads both)
    "CLICLNT": ("wcl_cli.cli_client", {"client_id": "CC-CLIENT-ID", "type": "CC-CLIENT-TYPE",
                                       "name": lambda r: (str(r.get("CC-FIRST-NAME") or "") + " "
                                                          + str(r["CC-LAST-NAME"])).strip(),
                                       "tax_id_hash": "CC-TAX-ID-HASH", "tin_type": "CC-TIN-TYPE",
                                       "dob": lambda r: r.get("CC-DOB") or None,
                                       "citizenship": "CC-CITIZENSHIP", "residence": "CC-RESIDENCE",
                                       "w9_status": "CC-W9-STATUS", "risk_rating": "CC-RISK-RATING",
                                       "pep_flag": "CC-PEP-FLAG", "cip_status": "CC-CIP-STATUS",
                                       "status": "CC-STATUS"}),
    "CLICLNT/PROFILE": ("wcl_cli.cli_invest_profile", {"invest_profile_id": "CC-CLIENT-ID",
                                                       "risk_tolerance": "CC-RISK-TOLERANCE",
                                                       "liquid_net_worth": "CC-LIQUID-NET-WORTH"}),
    "ADVMAST": ("wcl_adv.adv_advisor", {"advisor_id": "AM-ADVISOR-ID", "name": "AM-NAME", "status": "AM-STATUS",
                                        "branch": "AM-BRANCH",
                                        "registrations": lambda r: " ".join(
                                            s for s, f in (("S7", "AM-REG-S7"), ("S65", "AM-REG-S65"),
                                                           ("S66", "AM-REG-S66")) if r.get(f) == "Y")}),
    # FS-SCHED-ID is X(8) on VSAM (E-07): the PG key carries the same 8 characters
    "FEESCHD": ("wcl_fee.fee_schedule", {"schedule_id": lambda r: str(r["FS-SCHED-ID"])[:8], "method": "FS-METHOD",
                                         "eff_from": "FS-EFF-FROM", "eff_to": "FS-EFF-TO",
                                         # 96_fee_sched_ext.sql: min / max / per-1,000 for TRDSP006 (TRD-BR-030/031)
                                         "min_amt": lambda r: r.get("FS-MIN") or 0,
                                         "max_amt": lambda r: r.get("FS-MAX") or 0,
                                         "per_1000": lambda r: r.get("FS-PER-1000") or 0,
                                         "description": lambda r: str(r.get("FS-DESCRIPTION") or "")[:40]}),
    # REF-BR-040 dated parameters (same rows as WCL.REF.PARAM.KSDS; REFSP014)
    "REFPARM": ("wcl_ref.ref_reg_param", {"param_id": "PM-PARAM-ID", "eff_from": "PM-EFF-FROM",
                                          "eff_to": "PM-EFF-TO", "value": "PM-VALUE",
                                          "approved_by": "PM-APPROVED-BY",
                                          # PM-DESCRIPTION is X(40) on VSAM: same 40 characters here
                                          "description": lambda r: str(r.get("PM-DESCRIPTION") or "")[:40]}),
    # bond terms (same rows as WCL.REF.BONDTERM.KSDS; REFSP013 accrued interest)
    "REFBOND": ("wcl_ref.ref_bond_terms", {"security_id": "BT-SECURITY-ID", "coupon_rate": "BT-COUPON-RATE",
                                           "coupon_freq": "BT-COUPON-FREQ", "day_count": "BT-DAY-COUNT",
                                           "issue_date": "BT-ISSUE-DATE", "dated_date": "BT-DATED-DATE",
                                           "first_cpn_date": "BT-FIRST-CPN-DATE",
                                           "maturity_date": "BT-MATURITY-DATE", "call_flag": "BT-CALL-FLAG",
                                           "par": "BT-PAR", "eom_flag": "BT-EOM-FLAG",
                                           "flat_flag": "BT-FLAT-FLAG"}),
    # CSH balance as of the seed date (CB-LAST-MOVE-DATE); CSHSP001/002 read the latest row
    "CSHBAL": ("wcl_csh.csh_balance", {"account_no": "CB-ACCOUNT-NO", "bus_date": "CB-LAST-MOVE-DATE",
                                       "cash_bal": "CB-CASH-BAL", "margin_bal": "CB-MARGIN-DEBIT",
                                       "short_bal": "CB-SHORT-BAL", "sweep_bal": "CB-SWEEP-BAL",
                                       "pending_credit": "CB-PENDING-CREDIT", "pending_debit": "CB-PENDING-DEBIT"}),
}


def luhn8(acct: str) -> str:
    """CLI-BR-001 verification digit over the 8 digits (same as CLIU1020)."""
    t = 0
    for pos, ch in enumerate(reversed(acct[2:10]), start=1):
        v = int(ch) * (2 if pos % 2 == 1 else 1)
        t += v // 10 + v % 10
    return str((10 - t % 10) % 10)


def calendar_rows() -> list[str]:
    """NYSE / SIFMA calendars, same records as the VSAM load (seedgen.calendar_records; REF-BR-010/012)."""
    sys.path.insert(0, str(ROOT / "database/seed"))
    sys.path.insert(0, str(ROOT / "runtime"))
    import seedgen
    from wcrt.copybook import Copybook
    cb = Copybook.load(ROOT / "mainframe/copybooks/REFCCAL.cpy")
    rows = []
    for raw in seedgen.calendar_records(cb):
        r = {k: str(cb.get(raw, k)).strip() for k in ("CA-CAL-ID", "CA-DATE", "CA-IS-BUS-DAY", "CA-EARLY-CLOSE",
                                                       "CA-MONTH-END", "CA-QTR-END", "CA-YEAR-END",
                                                       "CA-BUS-DAY-SEQ", "CA-HOLIDAY-NAME")}
        d = r["CA-DATE"]
        rows.append(f"({lit(d[:4] + '-' + d[4:6] + '-' + d[6:])}, {lit(r['CA-CAL-ID'])}, {lit(r['CA-IS-BUS-DAY'])}, "
                    f"{lit(r['CA-EARLY-CLOSE'])}, {lit(r['CA-MONTH-END'])}, {lit(r['CA-QTR-END'])}, "
                    f"{lit(r['CA-YEAR-END'])}, {int(r['CA-BUS-DAY-SEQ'])}, {lit(r['CA-HOLIDAY-NAME'] or None)}, 'SEED')")
    cols = "cal_date, cal_id, is_bus_day, early_close, month_end, qtr_end, year_end, bus_day_seq, holiday_name, run_id"
    upd = ", ".join(f"{c} = EXCLUDED.{c}" for c in cols.split(", ")[2:])
    return [f"INSERT INTO wcl_ref.ref_calendar ({cols}) VALUES\n" + ",\n".join(rows[i:i + 500])
            + f"\nON CONFLICT ON CONSTRAINT ref_calendar_pk DO UPDATE SET {upd};" for i in range(0, len(rows), 500)]


def lit(v):
    if v is None:
        return "NULL"
    return "'" + str(v).replace("'", "''") + "'"


def main():
    doc = yaml.safe_load((ROOT / "database/seed/golden/reference.yaml").read_text())
    out = ["-- Golden seed for the PostgreSQL side (generated by database/tools/gen_pg_seed.py)",
           "-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0",
           "CREATE SEQUENCE IF NOT EXISTS wcl_ord.ord_order_seq START 900000001;",
           "DELETE FROM wcl_cli.cli_restriction WHERE run_id = 'SEED';"]
    for sec, (table, cols) in MAP.items():
        d = doc[sec.split("/")[0]]
        for r in d["records"]:
            rec = dict(d.get("defaults", {})); rec.update(r)
            if sec == "CLIACCT":
                if not str(rec.get("AC-ACCOUNT-NO", "")).startswith("AC"):
                    continue                                   # house/error accounts: no CLI row
                rec.setdefault("AC-STATUS", "OPEN")
            vals = [lit(f(rec) if callable(f) else rec.get(f)) for f in cols.values()]
            # the YAML seed is authoritative: re-running setup.sh refreshes the seeded rows
            upd = ", ".join(f"{c} = EXCLUDED.{c}" for c in cols)
            out.append(f"INSERT INTO {table} ({', '.join(cols)}) VALUES ({', '.join(vals)}) "
                       f"ON CONFLICT ON CONSTRAINT {table.split('.')[1]}_pk DO UPDATE SET {upd};")
    # account restrictions (CLI-BR-030): one row per seeded AC-RESTRICTION slot
    d = doc["CLIACCT"]
    for r in d["records"]:
        for x in r.get("AC-RESTRICTION", []) or []:
            exp = str(x.get("AC-RST-EXPIRY") or "99991231")
            out.append("INSERT INTO wcl_cli.cli_restriction (restriction_id, account_no, code, reason, eff_from, eff_to, "
                       f"run_id) VALUES ({lit(r['AC-ACCOUNT-NO'] + x['AC-RST-CODE'])}, {lit(r['AC-ACCOUNT-NO'])}, "
                       f"{lit(x['AC-RST-CODE'])}, 'SEED', '2026-01-02', {lit(exp)}, 'SEED') "
                       "ON CONFLICT ON CONSTRAINT cli_restriction_pk DO NOTHING;")
    # FEE tiers (FS-TIER): cumulative principal bands, the last band open (FS-TIER-SIZE 0 -> to_amt NULL)
    d = doc["FEESCHD"]
    for r in d["records"]:
        sid = str(r["FS-SCHED-ID"])[:8]
        out.append(f"DELETE FROM wcl_fee.fee_tier WHERE schedule_id = {lit(sid)};")
        lo = 0
        for i, t in enumerate(r.get("FS-TIER", []) or [], start=1):
            size = t["FS-TIER-SIZE"]
            hi = None if not size else lo + size
            out.append("INSERT INTO wcl_fee.fee_tier (schedule_id, tier_seq, from_amt, to_amt, rate, run_id) VALUES "
                       f"({lit(sid)}, {i}, {lo}, {'NULL' if hi is None else hi}, {t['FS-TIER-RATE']}, 'SEED');")
            lo = hi if hi is not None else lo
    out += calendar_rows()
    p = ROOT / "database/postgres/seed/01_golden.sql"
    p.write_text("\n".join(out) + "\n")
    print(f"{len(out) - 4} rows -> {p}")


if __name__ == "__main__":
    main()
