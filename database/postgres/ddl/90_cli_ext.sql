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
