-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
-- CLISP007 account closure (CLI-BR-031): open street-side fails are checked per account.
-- STLCFAIL carries SF-ACCOUNT-NO; the generated STL_FAIL table did not.
ALTER TABLE wcl_stl.stl_fail ADD COLUMN IF NOT EXISTS account_no varchar(20);
CREATE INDEX IF NOT EXISTS stl_fail_acct_ix ON wcl_stl.stl_fail (account_no, status);
CREATE INDEX IF NOT EXISTS ord_order_acct_status_ix ON wcl_ord.ord_order (account_no, status);
