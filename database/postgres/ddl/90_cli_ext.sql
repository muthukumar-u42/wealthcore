-- CLI extensions to the SRS-derived DDL (applied after 02_wcl_cli.sql; idempotent)
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
-- CLI-BR-001 stores the verification digit in CLI_ACCOUNT.acct_check, but the CLI section 3
-- column list omits it (generator reads section 3 only). cli_restriction needs the account it
-- restricts (section 3 lists code/reason/eff dates only). SP-opened accounts and clients draw
-- from PG sequences in a range disjoint from the batch SEQCTL range (CLI 10001+), see PROGRESS.md.
SET search_path TO wcl_cli;
ALTER TABLE cli_account     ADD COLUMN IF NOT EXISTS acct_check char(1);
ALTER TABLE cli_restriction ADD COLUMN IF NOT EXISTS account_no varchar(20);
CREATE INDEX IF NOT EXISTS cli_restriction_acct_ix ON cli_restriction (account_no);
CREATE SEQUENCE IF NOT EXISTS cli_account_seq START 50000001;
CREATE SEQUENCE IF NOT EXISTS cli_client_seq  START 50000001;
-- fee_schedule_id is on the VSAM account (AC-ADV-FEE-SCHED) and is compared
-- by CLIB4200; CLISP002 stores it on open. account_no is unique in practice
-- (SRS PK is (account_no, client_id)); the unique index lets the sync upsert safely.
ALTER TABLE cli_account ADD COLUMN IF NOT EXISTS fee_schedule_id varchar(8);
CREATE UNIQUE INDEX IF NOT EXISTS cli_account_no_ux ON cli_account (account_no);

-- Views/functions used by CLIB4200 so the COBOL SQL stays free of
-- nested commas (GixSQL/the PG driver otherwise surface SQLSTATE 42601).
CREATE OR REPLACE VIEW wcl_cli.cli_account_sync AS
SELECT account_no,
       client_id,
       acct_type,
       status,
       COALESCE(to_char(open_date, 'YYYYMMDD'), '00000000') AS open_ymd,
       COALESCE(lot_method, '')            AS lot_method,
       COALESCE(sweep_flag, '')            AS sweep_flag,
       COALESCE(primary_advisor_id, '')    AS primary_advisor_id,
       COALESCE(branch, '')                AS branch,
       COALESCE(acct_check, '')            AS acct_check,
       COALESCE(fee_schedule_id, '')       AS fee_schedule_id,
       COALESCE(registration, '')          AS registration
  FROM wcl_cli.cli_account;

CREATE OR REPLACE FUNCTION wcl_cli.cli_rst_codes(p_acct varchar, p_bus char)
RETURNS varchar
LANGUAGE sql
STABLE
AS $$
  SELECT COALESCE(string_agg(TRIM(code), ' ' ORDER BY TRIM(code)), '')
    FROM wcl_cli.cli_restriction
   WHERE account_no = TRIM(p_acct)
     AND (eff_to IS NULL OR eff_to >= to_date(p_bus, 'YYYYMMDD'));
$$;
