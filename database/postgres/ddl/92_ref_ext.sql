-- REF extensions to the SRS-derived DDL (applied after 01_wcl_ref.sql; idempotent)
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
-- REFSP010 (business-day calc, REF-BR-010/011) counts business days by the running business-day
-- sequence that the VSAM calendar already carries (CA-BUS-DAY-SEQ: a non-business day carries the
-- sequence of the previous business day), and returns the holiday name (CA-HOLIDAY-NAME).
SET search_path TO wcl_ref;
ALTER TABLE ref_calendar ADD COLUMN IF NOT EXISTS bus_day_seq  integer;
ALTER TABLE ref_calendar ADD COLUMN IF NOT EXISTS holiday_name varchar(30);
CREATE INDEX IF NOT EXISTS ref_calendar_seq_ix ON ref_calendar (cal_id, bus_day_seq);
