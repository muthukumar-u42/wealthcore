"""Generate PostgreSQL 16 DDL (DB2 substitute) for the 16 application schemas.

SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0

Source of truth: the "**DB2:**" table lists in documentation/srs/apps/<APP>.md.
Each `AAA_ENTITY` becomes table wcl_<app>.<aaa_entity>; columns listed in the SRS
are typed by naming convention (SRS 04 §5 type mapping); tables the SRS lists
without columns get a minimal keyed shape (id, payload jsonb, audit columns) and
are marked in a COMMENT so they are easy to find and flesh out.
Every table carries run_id / upd_ts / upd_seq audit columns (CTR-BR-001 analogue).
Output: database/postgres/ddl/<NN>_wcl_<app>.sql  (+ 00_schemas.sql)
Usage: python3 database/tools/gen_ddl.py
"""
from __future__ import annotations
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
APPS = ["REF", "CLI", "ORD", "TRD", "STL", "CUS", "POS", "CSH", "CPA", "FEE", "ADV", "GLX", "REC", "RSK", "PRT", "RPT"]
TABLE_RX = re.compile(r"`([A-Z]{2,3}_[A-Z0-9_]+)`(?:\s*\(([^)]*)\))?")
NOISE = {"synthetic", "copy", "from", "cli", "for", "institutional", "or", "by", "asset", "class", "band", "dp", "6"}


def col_type(c: str) -> str:
    if c in ("bus_date", "date") or c.endswith("_date") or c in ("eff_from", "eff_to", "first_seen", "cal_date",
                                                                 "price_date", "gtc_expiry", "dob"):
        return "date"
    if c in ("request_id", "correlation_id"):
        return "varchar(36)"
    if c == "record_image":
        return "bytea"
    if c == "layout_ver" or c == "stamp_seq":
        return "integer"
    if c in ("request_json", "result_msg"):
        return "varchar(4000)" if c == "request_json" else "varchar(200)"
    if c.endswith("_id") or c in ("account_no", "client_id", "cusip", "isin", "symbol", "account", "cc", "rep_code"):
        return "varchar(20)"
    if c.endswith("_ts"):
        return "timestamp(6)"
    if c in ("qty", "net_qty") or c.endswith("_qty") or c.startswith("qty_"):
        return "numeric(17,4)"
    if c.endswith("_pct") or c in ("rate", "ratio_new", "ratio_old", "fx", "twr", "mwr", "md", "proration_factor"):
        return "numeric(15,8)"
    if c in ("price", "prev_price", "limit_px", "stop_px", "basis_ps", "avg_cost", "cash_per_share") or c.endswith("_px"):
        return "numeric(15,6)"
    if any(k in c for k in ("amt", "amount", "bal", "basis", "fee", "cash", "proceeds", "credit", "debit", "mv",
                            "equity", "req", "excess", "sma", "accrual", "diff", "opening", "closing", "total",
                            "aum", "value", "_val", "withholding", "wh", "adj", "income", "gross", "net", "var_")):
        return "numeric(17,2)"
    if c.endswith("_flag") or c.endswith("_ind") or c in ("solicited", "discretion", "covered", "legal_hold",
                                                         "callback_done", "pep_flag"):
        return "char(1)"
    if c.endswith("_cnt") or c in ("age", "seq", "tier_seq", "counts", "matched", "breaks", "passes", "tax_year",
                                   "period", "risk_class", "risk_tolerance"):
        return "integer"
    if c in ("name", "description", "reason", "root_cause", "object_key", "registration", "states"):
        return "varchar(120)"
    return "varchar(40)"


def clean_cols(spec: str) -> list[str]:
    cols = []
    for item in spec.split(","):
        item = item.strip().lower()
        if not item or "history" in item:
            continue
        if item == "eff dates":
            cols += ["eff_from", "eff_to"]; continue
        tok = re.split(r"[\s/]", item)[0]
        tok = re.sub(r"[^a-z0-9_]", "", tok)
        if not tok or tok in NOISE or tok[0].isdigit():
            continue
        if tok not in cols:
            cols.append(tok)
    return cols


def tables_for(app: str) -> list[tuple[str, list[str]]]:
    txt = (ROOT / "documentation/srs/apps" / f"{app}.md").read_text()
    out, seen = [], set()
    for line in txt.splitlines():
        if line.startswith("**DB2"):
            for name, spec in TABLE_RX.findall(line):
                if name not in seen:
                    seen.add(name); out.append((name, clean_cols(spec) if spec else []))
    return out


# tables the stored procedures need in full that the SRS lists without columns
OVERRIDES = {
    "ORD_SP_REQUEST_LOG": ["request_id", "sp_name", "order_id", "result_code", "result_msg", "request_json",
                           "created_ts"],
    "WC_TRADE_RECORD": ["trade_id", "layout_ver", "curr_stage", "curr_status", "bus_date", "record_image"],
    "WC_TRADE_AUDIT_HIST": ["trade_id", "stamp_seq", "stage", "status", "program", "bus_date", "stamp_ts"],
    "TRD_TRADE": ["trade_id", "order_id", "trade_date", "avg_price", "principal", "accrued_int", "commission",
                  "sec_fee", "taf_fee", "net_amount", "status"],
    "CLI_SP_REQUEST_LOG": ["request_id", "sp_name", "account_no", "result_code", "result_msg", "request_json",
                           "created_ts"],
}
KEYISH = re.compile(r"(_id|_no|_date|^date|period|seq|_code|^account|^cc)$")


def primary_key(table: str, cols: list[str]) -> list[str]:
    entity = table.split("_", 1)[1]
    first = cols[0]
    if first.endswith("_id") and (entity.startswith(first[:-3]) or first[:-3].endswith(entity.split("_")[-1])):
        return [first]
    pk = []
    for c in cols[:3]:
        if KEYISH.search(c):
            pk.append(c)
        else:
            break
    return pk or [first]


def ddl(app: str) -> str:
    sch = f"wcl_{app.lower()}"
    parts = [f"-- {sch}: {app} application tables (generated by database/tools/gen_ddl.py - do not edit)",
             "-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0", f"SET search_path TO {sch};", ""]
    for name, cols in tables_for(app):
        cols = list(OVERRIDES.get(name, cols))
        t = name.lower()
        if cols and not KEYISH.search(cols[0]):
            cols.insert(0, t.split("_", 1)[1] + "_id")
        lines = []
        if cols:
            for c in cols:
                lines.append(f"    {c:<24} {col_type(c)}")
            pk = ", ".join(primary_key(t, cols))
            note = "columns from SRS apps/" + app + ".md"
        else:
            pk = t.split("_", 1)[1] + "_id"
            lines += [f"    {pk:<24} varchar(20) NOT NULL", f"    {'payload':<24} jsonb"]
            note = "SHAPE PENDING: SRS lists this table without columns"
        audit = [("run_id", "char(16)"), ("upd_ts", "timestamp(6) NOT NULL DEFAULT now()"),
                 ("upd_seq", "integer NOT NULL DEFAULT 1")]
        lines += [f"    {c:<24} {ty}" for c, ty in audit if c not in cols]
        parts.append(f"CREATE TABLE IF NOT EXISTS {t} (\n" + ",\n".join(lines) +
                     f",\n    CONSTRAINT {t}_pk PRIMARY KEY ({pk})\n);")
        parts.append(f"COMMENT ON TABLE {t} IS '{note}';\n")
    return "\n".join(parts)


def main():
    out = ROOT / "database/postgres/ddl"
    out.mkdir(parents=True, exist_ok=True)
    sch = ["-- 16 application schemas (SRS 04 §5: wcl_ref, wcl_cli, ...). Generated.",
           "-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0"]
    for a in APPS:
        sch.append(f"CREATE SCHEMA IF NOT EXISTS wcl_{a.lower()};")
    (out / "00_schemas.sql").write_text("\n".join(sch) + "\n")
    n = 0
    for i, a in enumerate(APPS, 1):
        (out / f"{i:02d}_wcl_{a.lower()}.sql").write_text(ddl(a) + "\n")
        n += len(tables_for(a))
    print(f"{len(APPS)} schemas, {n} tables -> {out}")


if __name__ == "__main__":
    main()
