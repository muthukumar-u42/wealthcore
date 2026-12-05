# REF — Reference & Market Data
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
REF is the system of record for the **security master, identifiers, business calendars, end-of-day prices, interest/benchmark rates, regulatory and fee parameters, and code tables**. Every other application reads REF and none writes to it directly. The Java Market Data Gateway only *lands* vendor files; REF validates and loads them.

| Owns | Does not own |
|---|---|
| `REF_SECURITY`, `REF_SEC_XREF`, `REF_BOND_TERMS`, `REF_CALENDAR`, `REF_PRICE`, `REF_PRICE_HIST`, `REF_RATE`, `REF_REG_PARAM`, `REF_CODE`, `REF_FX` (reserved) | Positions (POS), client data (CLI), corporate-action events (CPA, which REF only references for the security status) |

## 2. Program families (target 30)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Security master maintenance | 6 | `REFO0100` (CICS `RF01`), `REFB1100` vendor load, `REFB1150` delta apply | Add/change/inactivate securities, identifier cross-reference, CUSIP check-digit validation |
| Bond terms and schedules | 4 | `REFB1300` coupon schedule generator, `REFU0300` day-count | Coupon dates, first/last odd coupons, call schedules, day-count conventions |
| Calendar services | 3 | `REFU0010` business-day math, `REFB1500` calendar roll | Holiday/early-close calendar, ADD-BUS-DAYS, month/quarter/year-end flags |
| Price load and validation | 7 | `REFB2100` price load, `REFB2200` tolerance check, `REFB2300` stale detection, `REFB2400` price hierarchy, `REFB2500` evaluated bond pricing | Multi-source EOD prices, hierarchy, tolerance, stale/fallback, manual override |
| Rates and parameters | 3 | `REFB3100` rate load, `REFO0400` parameter maintenance (maker-checker) | Sweep tiers, base rates, Section 31, TAF, Reg T % |
| Stored procedures | 6 | `REFSP010` business-day calc, `REFSP011` security lookup, `REFSP012` price as of, `REFSP013` accrued interest calc, `REFSP014` parameter read, `REFSP015` CUSIP validate | Synchronous services for Java and other apps |
| Extracts and reports | 1 | `REFR4100` exception report | Price exceptions, stale list, new securities |

## 3. Data
**DB2 tables (representative):** `REF_SECURITY` (security_id PK, cusip, isin, symbol, description, asset_class, sub_type, issuer_id, exchange_mic, country, currency, status, price_mult, lot_size, risk_class 1–5, marginable_flag, dtc_eligible, restricted_flag), `REF_BOND_TERMS` (security_id, coupon_rate, coupon_freq, day_count, issue_date, dated_date, first_cpn_date, maturity_date, call_flag, par), `REF_CALENDAR` (cal_date, cal_id NYSE/SIFMA, is_bus_day, early_close, month_end, qtr_end, year_end), `REF_PRICE` (security_id, price_date, source, price, price_type CLOSE/EVAL/MANUAL, status, prev_price, change_pct), `REF_REG_PARAM` (param_id, eff_from, eff_to, value, approved_by).
**VSAM (7):** `WCP.REF.SECMAST.KSDS` (key security_id, 1,200 bytes), `WCP.REF.SECXREF.KSDS` (alternate keys: CUSIP, symbol), `WCP.REF.PRICEDLY.KSDS` (security_id+date), `WCP.REF.CALENDAR.KSDS`, `WCP.REF.BONDTERM.KSDS`, `WCP.REF.PARMS.KSDS`, `WCP.REF.PRCEXCP.ESDS` (price exceptions log).
**Copybooks:** `REFCSECM` security master, `REFCPRIC` price record, `REFCBOND`, `REFCCAL`, `REFCPARM`, `REFCDCNT` (day-count linkage).

## 4. Business rules
### 4.1 Identifiers
- **REF-BR-001 CUSIP check digit.** For characters 1–8: digit value = the digit; letter value = ordinal (A=10 … Z=35); `*`=36, `@`=37, `#`=38. Double every second character (positions 2, 4, 6, 8). Sum the digits of each product (⌊v/10⌋ + v mod 10). Check = (10 − (sum mod 10)) mod 10. Reject on mismatch. Example: `99Z1TF10` → check digit 7 → `99Z1TF107`.
- **REF-BR-002** ISIN = `US` + CUSIP + Luhn check digit computed on the letter-expanded string.
- **REF-BR-003** Symbols are unique among active securities per exchange. Reusing a symbol needs the prior security to be inactive for ≥ 1 business day.
- **REF-BR-004** Security status lifecycle: PENDING → ACTIVE → HALTED ↔ ACTIVE → DELISTED → INACTIVE. MATURED for bonds after the maturity date + 1 business day. ORD rejects new orders unless the status is ACTIVE (ORD-BR-012).

### 4.2 Calendar
- **REF-BR-010** `ADD-BUS-DAYS(d, n)`: step one calendar day at a time, counting only days with `is_bus_day='Y'` in the requested calendar (NYSE for equities, SIFMA for bonds).
- **REF-BR-011** Settlement date = `ADD-BUS-DAYS(T, 1)` on the calendar of the asset class. If T itself is not a business day (as-of trades), T is first rolled forward.
- **REF-BR-012** Month-end flag = last business day of the calendar month. Quarter end and year end follow the same rule. The flags drive the month-end stream in `07` §6.
- **REF-BR-013** The calendar must hold the current year plus 2 future years. `REFB1500` raises severity 8 if fewer than 400 future business days are loaded.

### 4.3 Pricing hierarchy and validation
- **REF-BR-020 Price hierarchy.** Equities/ETFs: (1) primary-exchange official close, (2) consolidated last sale, (3) composite bid/ask midpoint, (4) prior-day close carried forward (flag STALE). Bonds: (1) evaluated price vendor A, (2) vendor B, (3) last trade within 5 business days, (4) matrix price (REF-BR-026). Mutual funds: NAV only.
- **REF-BR-021 Day-over-day tolerance.** `change% = (P_today − P_prev) / P_prev × 100`. Thresholds by `risk_class`: class 1–2 (large cap / IG bonds) ±10% equity, ±3% bond; class 3 ±15% / ±5%; class 4–5 ±25% / ±8%. A breach puts the price into `PENDING-REVIEW`. Valuation uses the prior price until a Pricing Analyst approves (maker) and a Pricing Supervisor confirms (checker).
- **REF-BR-022 Cross-source tolerance.** If two sources are present, `|P1 − P2| / P1 > 1.0%` (equity) or `> 0.5 points` (bonds) raises an exception and the hierarchy winner is still used.
- **REF-BR-023 Stale price.** A price unchanged for ≥ 5 consecutive business days on an actively traded security (avg volume > 0) is flagged STALE. Stale for ≥ 10 days → PRT valuation marks the holding "fair value review".
- **REF-BR-024 Corporate-action awareness.** On a split ex-date the tolerance check uses `P_prev_adj = P_prev / split_ratio` (ratio from CPA). Example: 3-for-2 split, prior close 42.18 → adjusted 28.12; today 28.05 → change −0.25%, passes.
- **REF-BR-025 Zero/negative prices** are rejected. Exception: certain warrants/rights are allowed at 0.000001 when `sub_type` allows it.
- **REF-BR-026 Matrix pricing for bonds without a quote:** yield = benchmark Treasury yield for the nearest maturity + spread for (rating bucket, sector) from `REF_RATE`. Price = PV of the remaining flows at that yield (same engine as REF-BR-036).

### 4.4 Day-count and accrued interest (`REFU0300` / `REFSP013`)
- **REF-BR-030 30/360 (US bond basis)** `days = 360(Y2−Y1) + 30(M2−M1) + (D2−D1)`, where D1 = min(D1, 30); if D1 = 30 (after adjustment) and D2 = 31 then D2 = 30; if D1 is the last day of February, D1 = 30 (US rule, applied only when the bond's EOM flag = Y).
- **REF-BR-031 Actual/Actual (ICMA)** for Treasuries: `AI = Face × (C/f) × (days from last coupon to settlement / days in coupon period)`.
- **REF-BR-032 Actual/360** for money-market and CDs: `AI = Face × C × days/360`. **Actual/365 fixed** for sweep and margin interest where specified.
- **REF-BR-033** Accrued interest runs from the last coupon date (inclusive) up to but **excluding** the settlement date. It is rounded half-up to the cent once per trade, never per bond.
- **REF-BR-034 Odd first coupon** (short): accrue from the dated date. Long first coupon: split into quasi-coupon periods, summing the AI for each.
- **REF-BR-035 Ex-coupon / defaulted bonds:** flat trading flag → AI = 0.
- **REF-BR-036 Price ↔ yield.** Street convention: clean price `P = Σ_{k=0}^{n-1} CF_k / (1 + y/2)^{(DSC/E) + k} − C/2 × A/E`, where DSC = days settlement→next coupon, E = days in the coupon period (180 on 30/360), A = accrued days. Solve for y by bisection (tolerance 1e−10, max 200 iterations). Yield-to-worst = min over the call schedule and maturity.

### 4.5 Parameters
- **REF-BR-040** Every parameter has an effective-from/effective-to range. No overlaps are allowed per `param_id`. Lookups use the *trade date* (fees) or the *business date* (rates).
- **REF-BR-041** Parameter change needs maker-checker (roles `REF-ANL`, `REF-SUP`) and takes effect at the earliest on the next business date unless flagged `EMERGENCY` (checker = Compliance).
- **REF-BR-042** Seeded illustrative parameters: `SEC31_RATE`=27.80 per million; `TAF_PER_SHARE`=0.000166; `TAF_MAX`=8.30; `REGT_INIT`=0.50; `FINRA_MAINT`=0.25; `HOUSE_MAINT`=0.30; `BACKUP_WH`=0.24; `NRA_WH`=0.30.

## 5. Worked examples
| # | Case | Computation | Result |
|---|---|---|---|
| REF-EX-1 | Corporate bond AI (GT-002) | 30/360 2025-12-15 → 2026-03-17 = 92 days; 100,000 × 0.0525 × 92/360 | **1,341.67** |
| REF-EX-2 | Treasury AI, Act/Act | $50,000 4.125% UST, last coupon 2026-02-15, settle 2026-03-17: 30 / 181 days; 50,000 × 0.020625 × 30/181 | **170.93** |
| REF-EX-3 | CD interest, Act/360 | 250,000 × 4.80% × 91/360 | **3,033.33** |
| REF-EX-4 | Yield | NWND31 @ 101.375, settle 2026-03-17 | **4.9474%** |
| REF-EX-5 | Tolerance | Class-3 equity: prev 50.00, today 58.10 → +16.2% > 15% | PENDING-REVIEW; PRT uses 50.00 |
| REF-EX-6 | Settle date over a holiday | T = 2026-04-02 (Thu) equity → S = 2026-04-06 (Mon), because 04-03 is Good Friday | 2026-04-06 |

## 6. Batch
| Job | PROC | Step programs | Input → Output | Schedule |
|---|---|---|---|---|
| `JREFSECL` | `PREFSECL` | SORT, `REFB1100`, `REFB1150` | Vendor security file → `REF_SECURITY`, delta GDG `WCP.REF.JREFSECL.SECDELTA` | 17:30 ET daily |
| `JREFPRCL` | `PREFPRCL` | `REFB2100`, `REFB2400`, `REFB2200`, `REFB2300` | `WCP.REF.JREFPRCL.PRICEIN` (from Market Data Gateway) → `REF_PRICE`, exceptions | 18:30 ET (15:30 ET on early-close days) |
| `JREFPRXT` | `PREFPRXT` | `REFB2600` price extract | → `WCP.REF.JREFPRXT.PRICEOUT` (to PRT, RSK, POS, Java) | after `JREFPRCL` |
| `JREFCALR` | `PREFCALR` | `REFB1500` | Rolls the business date, writes `WCBUSDT` | 05:00 ET, last job of the night |
| `JREFBKUP` | `PWCBKUP` | IDCAMS REPRO | VSAM backups (daily GDG) | backup stream |

## 7. Online (CICS)
`RF01` security inquiry/maintenance (map `REFM0100`), `RF02` price inquiry and override (map `REFM0200`, maker-checker), `RF03` calendar inquiry, `RF04` parameter maintenance, `RF05` price-exception worklist.

## 8. Interfaces
In: vendor security master (fixed 800 bytes), vendor EOD prices (CSV converted by the Java gateway to fixed 200 bytes, `WCFILHDR` header/trailer). Out: price extract (to PRT/RSK/POS/Java), security delta event `WC.EVT.REF.SECURITY.CHANGED`, calendar file for the Windows orchestrator.

## 9. Java complement
Market Data Gateway (ingest, format conversion, schema validation, no business validation); shadow `AccruedInterestService` (compared with `REFSP013` for 10,000 random bond/settle pairs, tolerance 0.00).

## 10. Acceptance
GS-02 (AI 1,341.67), GS-03 (UST 170.93), GS-04 (settle across Good Friday), GS-05 (tolerance hold), REF rules ≥ 50 in code.
