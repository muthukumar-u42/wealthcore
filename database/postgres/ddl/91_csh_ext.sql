-- CSH extensions to the SRS-derived DDL (applied after 08_wcl_csh.sql; idempotent)
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
-- CSH section 3 lists CSH_WIRE_REQ with maker/checker/callback_done only. The wire maker-checker
-- SPs (CSHSP003 request, CSHSP005 approve; CSH-BR-031/032, GS-31) also need the account, amount,
-- beneficiary age, the call-back / second-checker requirements, the status and the idempotency key.
SET search_path TO wcl_csh;
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS request_id     varchar(36);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS account_no     varchar(10);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS amount         numeric(15,2);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS beneficiary_id varchar(12);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS bene_added     date;
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS third_party    char(1);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS loa_ref        varchar(20);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS aml_review     char(1);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS callback_req   char(1);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS checkers_req   char(1);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS checker2       varchar(40);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS status         varchar(8);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS created_ts     timestamp(6);
ALTER TABLE csh_wire_req ADD COLUMN IF NOT EXISTS approved_ts    timestamp(6);
CREATE UNIQUE INDEX IF NOT EXISTS csh_wire_req_rq_ux ON csh_wire_req (request_id);
CREATE SEQUENCE IF NOT EXISTS csh_wire_seq START 1;
