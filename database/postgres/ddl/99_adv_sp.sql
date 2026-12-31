-- wcl_adv: ADV stored-procedure support (ADVSP001 idempotency log)
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
SET search_path TO wcl_adv;

CREATE TABLE IF NOT EXISTS adv_sp_request_log (
    request_id               varchar(36),
    sp_name                  varchar(40),
    account_no               varchar(20),
    result_code              varchar(40),
    result_msg               varchar(200),
    request_json             varchar(4000),
    created_ts               timestamp(6),
    run_id                   char(16),
    upd_ts                   timestamp(6) NOT NULL DEFAULT now(),
    upd_seq                  integer NOT NULL DEFAULT 1,
    CONSTRAINT adv_sp_request_log_pk PRIMARY KEY (request_id)
);
COMMENT ON TABLE adv_sp_request_log IS 'ADV stored-procedure request log (WC-SP-004 idempotency)';
