-- 96_fee_sched_ext.sql - WCL_FEE commission schedule detail for DB2-side readers.
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0
-- The batch engine FEEU1300 reads WCx.FEE.SCHEDULE.KSDS (FEECSCHD). The stored
-- procedures (TRDSP006 charges what-if) read the same schedules from DB2:
-- FEE_SCHEDULE (method TIER / PERK / ZERO / CLIF, min, max, rate per $1,000 face)
-- and FEE_TIER (cumulative from / to principal bands, to NULL = open top band).
-- Both are loaded from database/seed/golden/reference.yaml FEESCHD, the source
-- of the VSAM load, so batch and online use one schedule (WC-SP-005).
SET search_path TO wcl_fee;

ALTER TABLE fee_schedule ADD COLUMN IF NOT EXISTS per_1000    numeric(9,2);
ALTER TABLE fee_schedule ADD COLUMN IF NOT EXISTS description varchar(40);
COMMENT ON COLUMN fee_schedule.per_1000 IS 'PERK: commission per $1,000 face (TRD-BR-031)';
COMMENT ON COLUMN fee_tier.to_amt IS 'upper bound of the band; NULL = no upper bound (FS-TIER-SIZE 0)';
