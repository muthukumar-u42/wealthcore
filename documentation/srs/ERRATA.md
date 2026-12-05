# WealthCore SRS v2.0 — Errata found during the build
SAMPLE INVENTORY · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0

| Id | Where | Problem | Resolution in the build |
|---|---|---|---|
| E-01 | Volume 01 §1, `tools/gen_trade_record.py` | The WCTRDREC "used length" was mis-counted: the generator skipped bare `9`s such as `V99`, so the used bytes did not add up to the layout. | Generator fixed (v2.0.1 note in the tool); volume 01 now states LRECL 3000 = 2,600 used + 400 reserved. `WCTRDREC.cpy` and the Java `wc-copybook-mapper` test both assert the 3000-byte layout. |
| E-02 | ORD volume, ORD-BR-031 vs ORD-BR-020 | ORD-BR-020 prices the order estimate at the limit (LM) or last × 1.05 (MK). Applying that buffered price to the ORD-BR-031 concentration ratio mixes an order-cost price with market values, and makes GT-001 concentration disagree with the golden value. | ORDB1000 prices the concentration estimate at the REF last price (market-value ratio); the cost estimate still follows ORD-BR-020. Commented at `ORDB1000 2500-ESTIMATES`. |
| E-03 | Volume 04 §8 vs repository layout | Volume 04 names the launchers `launch\*.cmd`; the repository layout keeps them as `scripts\*.bat`. | Five launchers in `scripts/` (`eod`, `month-end`, `java-up`, `cics`, `reset-data`), Linux equivalents in `runtime/launch/*.sh`. |
| E-04 | JV-SP-01 / volume 04 §6 | The local bridge cannot share the caller's PostgreSQL connection with the GnuCOBOL module (GixSQL opens its own). | Local deviation: ORDSP001 commits on its own connection under the bridge; idempotency on `request_id` makes the Java retry safe. DB2 behaviour is unchanged. |
| E-05 | ORD-BR order id (JV-004) | The order id needs a date; the local SP has no business-date parameter. | Local ORDSP001 uses the system date for the order-id prefix only (no business logic depends on it). Open: read `wcl_ref.ref_business_date` once that table is loaded. |
