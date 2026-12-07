-- REF extensions to the SRS-derived DDL (applied after 01_wcl_ref.sql; idempotent)
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
-- REFSP010 (business-day calc, REF-BR-010/011) counts business days by the running business-day
-- sequence that the VSAM calendar already carries (CA-BUS-DAY-SEQ: a non-business day carries the
-- sequence of the previous business day), and returns the holiday name (CA-HOLIDAY-NAME).
SET search_path TO wcl_ref;
ALTER TABLE ref_calendar ADD COLUMN IF NOT EXISTS bus_day_seq  integer;
ALTER TABLE ref_calendar ADD COLUMN IF NOT EXISTS holiday_name varchar(30);
CREATE INDEX IF NOT EXISTS ref_calendar_seq_ix ON ref_calendar (cal_id, bus_day_seq);
-- REF-BR-040: a parameter has dated effective ranges, so the key is (param_id, eff_from), and values such as
-- TAF_PER_SHARE 0.000166 need 8 decimals (VSAM PM-VALUE S9(9)V9(8)). REFSP014 also returns the description.
ALTER TABLE ref_reg_param ALTER COLUMN value TYPE numeric(17,8);
ALTER TABLE ref_reg_param ADD COLUMN IF NOT EXISTS description varchar(40);
ALTER TABLE ref_reg_param DROP CONSTRAINT IF EXISTS ref_reg_param_pk;
ALTER TABLE ref_reg_param ADD CONSTRAINT ref_reg_param_pk PRIMARY KEY (param_id, eff_from);
-- REFB2600 (JREFPRXT) syncs the validated daily prices from WCL.REF.PRICEDLY.KSDS; REFSP012 needs the hierarchy
-- rank (REF-BR-020), the stale flag / unchanged days (REF-BR-023) and whether valuation may use the price
-- (USABLE N while PENDING-REVIEW, REF-BR-021).
ALTER TABLE ref_price ADD COLUMN IF NOT EXISTS source_rank    integer;
ALTER TABLE ref_price ADD COLUMN IF NOT EXISTS stale_flag     varchar(2);
ALTER TABLE ref_price ADD COLUMN IF NOT EXISTS unchanged_days integer;
ALTER TABLE ref_price ADD COLUMN IF NOT EXISTS usable         char(1);
-- REFSP013 accrued interest reads the bond terms (same fields as WCL.REF.BONDTERM.KSDS / REFCBOND): the coupon
-- rate as a number, the EOM flag (REF-BR-030 Feb rule, REFU0310 schedule) and the flat-trading flag (REF-BR-035).
ALTER TABLE ref_bond_terms ALTER COLUMN coupon_rate TYPE numeric(11,8) USING coupon_rate::numeric;
ALTER TABLE ref_bond_terms ADD COLUMN IF NOT EXISTS eom_flag  char(1);
ALTER TABLE ref_bond_terms ADD COLUMN IF NOT EXISTS flat_flag char(1);
