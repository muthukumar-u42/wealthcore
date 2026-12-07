-- 95_trd_sp.sql - WCL_TRD objects for the TRD stored procedures (TRDSP002-004).
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0
-- TRD_CANCEL_REQ gets the TR06 maker / TR07 checker workflow columns. A request
-- is PE (pending checker) -> AP approved / RJ rejected; approved rows are
-- extracted to the WC.TRD.IN.CXLREQ landing file (CX-REQUEST-ID = cancel_req_id,
-- TRDCCXLR layout) for TRDB6100 in JTRDCXLP, which re-checks the roles (CTR-BR-020).
-- Idempotency: TRD_SP_REQUEST_LOG, same request id -> same result (WC-SP-004).
SET search_path TO wcl_trd;

ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS trade_id           varchar(20);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS req_type           char(1);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS maker_role         varchar(8);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS checker_role       varchar(8);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS reason_cd          char(4);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS status             char(2) DEFAULT 'PE';
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS request_date       date;
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS made_ts            timestamp(6);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS decided_ts         timestamp(6);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS decision_text      varchar(60);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS maker_request_id   varchar(36);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS checker_request_id varchar(36);
ALTER TABLE trd_cancel_req ADD COLUMN IF NOT EXISTS extract_run_id     char(16);
COMMENT ON COLUMN trd_cancel_req.status IS 'PE pending checker, AP approved, RJ rejected, EX extracted to CXLREQ';
COMMENT ON COLUMN trd_cancel_req.req_type IS 'C cancel, R cancel + rebill (correction)';

-- one open (pending or approved, not yet extracted) request per trade
CREATE UNIQUE INDEX IF NOT EXISTS trd_cancel_req_open_ux
    ON trd_cancel_req (trade_id) WHERE status IN ('PE', 'AP');
CREATE INDEX IF NOT EXISTS trd_cancel_req_st_ix ON trd_cancel_req (status, cancel_req_id);

CREATE SEQUENCE IF NOT EXISTS trd_cxl_req_seq MAXVALUE 999999 CYCLE;

CREATE TABLE IF NOT EXISTS trd_sp_request_log (
    request_id               varchar(36),
    sp_name                  varchar(8),
    ref_id                   varchar(20),
    result_code              char(4),
    result_msg               varchar(200),
    created_ts               timestamp(6),
    run_id                   char(16),
    upd_ts                   timestamp(6) NOT NULL DEFAULT now(),
    upd_seq                  integer NOT NULL DEFAULT 1,
    CONSTRAINT trd_sp_request_log_pk PRIMARY KEY (request_id)
);
COMMENT ON TABLE trd_sp_request_log IS 'TRD SP idempotency log (WC-SP-004); ref_id = cancel request / confirm request id';

-- TRDSP002 confirm reprint requests (TR05) are TRD_CONFIRM rows keyed RP + yyyymmdd + seq;
-- payload {type REPRINT, tradeId, confirmNo, requestedBy, delivery M/E, status QUEUED}.
CREATE SEQUENCE IF NOT EXISTS trd_confirm_req_seq MAXVALUE 999999 CYCLE;
-- (jsonb_extract_path_text form: GixSQL does not pass the ->> operator through)
CREATE INDEX IF NOT EXISTS trd_confirm_reprint_ix2
    ON trd_confirm (jsonb_extract_path_text(payload, 'tradeId'), jsonb_extract_path_text(payload, 'status'))
    WHERE jsonb_extract_path_text(payload, 'type') = 'REPRINT';
