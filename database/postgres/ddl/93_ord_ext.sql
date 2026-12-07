-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
-- Online suitability (ORDSP001 -> ORDB1100, ORD-BR-030..036) needs the account-level profile that the batch reads
-- from WCL.CLI.ACCOUNT.KSDS (CLICACCT AC-RISK-TOLERANCE .. AC-COSTS-12M); seeded from the same YAML rows.
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS risk_tolerance  integer;
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS objective       varchar(12);
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS time_horizon    integer;
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS liquidity_need  varchar(4);
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS conc_exempt     char(1);
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS profile_date    date;
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS client_age      integer;
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS avg_equity_12m  numeric(15,2);
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS purchases_12m   numeric(15,2);
ALTER TABLE wcl_cli.cli_account ADD COLUMN IF NOT EXISTS costs_12m       numeric(13,2);
-- the order's suitability outcome: PA pass, WH warnings held for acknowledgement, WA warnings acknowledged
-- (ORDSP007), OV overridden; FA orders are rejected and not stored
ALTER TABLE wcl_ord.ord_order ADD COLUMN IF NOT EXISTS suit_result char(2);
-- one row per suitability hit (result WA / FA); a WA row is cleared by ORDSP007: client acknowledgement (C) for an
-- unsolicited order, advisor rationale (R) for a solicited one
ALTER TABLE wcl_ord.ord_check_result ADD COLUMN IF NOT EXISTS ack_type       char(1);
ALTER TABLE wcl_ord.ord_check_result ADD COLUMN IF NOT EXISTS ack_by         varchar(8);
ALTER TABLE wcl_ord.ord_check_result ADD COLUMN IF NOT EXISTS ack_text       varchar(120);
ALTER TABLE wcl_ord.ord_check_result ADD COLUMN IF NOT EXISTS ack_ts         timestamp(6);
ALTER TABLE wcl_ord.ord_check_result ADD COLUMN IF NOT EXISTS ack_request_id varchar(36);
-- latest usable price per security (REFSP012 rules: PENDING-REVIEW never used) and latest cash balance per account;
-- the online suitability paragraphs (ORDCPSUI) join these instead of ORDER BY / LIMIT subqueries
CREATE OR REPLACE VIEW wcl_ref.ref_price_latest AS
    SELECT DISTINCT ON (security_id) security_id, price_date, price
      FROM wcl_ref.ref_price
     WHERE COALESCE(usable, 'Y') <> 'N'
     ORDER BY security_id, price_date DESC;
CREATE OR REPLACE VIEW wcl_csh.csh_balance_latest AS
    SELECT DISTINCT ON (account_no) account_no, bus_date, cash_bal, sweep_bal
      FROM wcl_csh.csh_balance
     ORDER BY account_no, bus_date DESC;
