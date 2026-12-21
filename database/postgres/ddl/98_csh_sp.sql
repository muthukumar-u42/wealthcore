-- wcl_csh: CSH stored-procedure support (CSHSP004 idempotency log, movement sequence)
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
SET search_path TO wcl_csh;

CREATE TABLE IF NOT EXISTS csh_sp_request_log (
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
    CONSTRAINT csh_sp_request_log_pk PRIMARY KEY (request_id)
);
COMMENT ON TABLE csh_sp_request_log IS 'CSH stored-procedure request log (WC-SP-004 idempotency)';

-- online CSH movement ids end in S + 7 digits so they never collide with
-- the batch ids M + YYMMDD + sequence made by WCSU0040
CREATE SEQUENCE IF NOT EXISTS csh_move_seq START 1;
