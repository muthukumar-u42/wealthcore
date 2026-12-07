-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
-- TRD mirror of the booked trade (TRDB2900 / JTRDDBMR) for the TRD stored procedures TRDSP001-006.
-- Idempotent: setup.sh applies every ddl/*.sql in order on each run.
SET search_path TO wcl_trd;

-- amounts were placeholders (varchar) in the generated DDL: real numerics, same scale as WCTRDREC
ALTER TABLE trd_trade ALTER COLUMN avg_price   TYPE numeric(15,6) USING NULLIF(avg_price::text, '')::numeric;
ALTER TABLE trd_trade ALTER COLUMN principal   TYPE numeric(17,2) USING NULLIF(principal::text, '')::numeric;
ALTER TABLE trd_trade ALTER COLUMN accrued_int TYPE numeric(15,2) USING NULLIF(accrued_int::text, '')::numeric;
ALTER TABLE trd_trade ALTER COLUMN commission  TYPE numeric(13,2) USING NULLIF(commission::text, '')::numeric;
ALTER TABLE trd_trade ALTER COLUMN status      TYPE varchar(2);

ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS orig_trade_id  varchar(20);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS reversal_ind   char(1);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS bus_date       date;
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS stage          varchar(3);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS account_no     varchar(10);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS acct_type      varchar(2);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS side           varchar(2);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS security_id    varchar(12);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS symbol         varchar(10);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS asset_class    varchar(2);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS capacity       char(1);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS filled_qty     numeric(17,4);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS other_fee      numeric(9,2);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS settle_date    date;
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS confirm_no     varchar(12);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS confirm_status char(1);
ALTER TABLE trd_trade ADD COLUMN IF NOT EXISTS advisor_id     varchar(8);
-- blotter (TRDSP005) keyset: account / advisor, newest trade first
CREATE INDEX IF NOT EXISTS trd_trade_acct_ix ON trd_trade (account_no, trade_date DESC, trade_id DESC);
CREATE INDEX IF NOT EXISTS trd_trade_adv_ix  ON trd_trade (advisor_id, trade_date DESC, trade_id DESC);

-- one row per charge type (COMM / SEC / TAF / HAND), not one per trade
ALTER TABLE trd_charge ALTER COLUMN charge_type SET NOT NULL;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_constraint c JOIN pg_attribute a ON a.attrelid = c.conrelid
                AND a.attnum = ANY (c.conkey)
                WHERE c.conname = 'trd_charge_pk' AND c.conrelid = 'wcl_trd.trd_charge'::regclass
                GROUP BY c.conname HAVING count(*) = 1) THEN
        ALTER TABLE wcl_trd.trd_charge DROP CONSTRAINT trd_charge_pk;
        ALTER TABLE wcl_trd.trd_charge ADD CONSTRAINT trd_charge_pk PRIMARY KEY (trade_id, charge_type);
    END IF;
END $$;
