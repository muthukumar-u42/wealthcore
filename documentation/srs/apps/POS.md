# POS — Positions, Tax Lots & Cost Basis
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
POS owns **positions (trade-date and settlement-date), tax lots, cost basis, realized gain/loss, wash-sale adjustments, holding periods, covered/noncovered status, and bond premium/discount amortisation**. It fills in the POS section of `WCTRDREC` and feeds PRT (valuation), RSK (margin), CPA (entitlements) and RPT (1099-B, statements).

## 2. Program families (target 40)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Position update | 6 | `POSB1100` TD position update, `POSB1150` SD position roll, `POSB1200` lot open, `POSB1300` short positions | |
| Lot relief | 7 | `POSB2400` relief dispatcher, `POSU2410` FIFO, `POSU2420` LIFO, `POSU2430` HIFO, `POSU2440` spec ID, `POSU2450` average cost (funds), `POSB2460` relief reversal (reinstate) | §4.2 |
| Gain/loss | 4 | `POSB2500` realized G/L, `POSU2510` holding period, `POSB2520` unrealized G/L | §4.3 |
| Wash sale | 4 | `POSB3100` wash-sale detector, `POSB3110` basis deferral, `POSB3120` cross-account (household-taxpayer) scan | §4.4 |
| Basis adjustments | 6 | `POSB3200` corporate-action basis apply (from CPA), `POSB3300` gift/inheritance basis, `POSB3400` ACATS basis receipt, `POSB3500` return of capital | |
| Fixed-income accretion | 4 | `POSB3600` premium amortisation, `POSB3610` market discount accrual, `POSB3620` OID | §4.5 |
| Stored procedures | 6 | `POSSP001` positions by account, `POSSP002` lots by position, `POSSP003` spec-ID designation, `POSSP004` realized G/L YTD, `POSSP005` what-if relief, `POSSP006` lot-method change | |
| Extracts | 3 | `POSB7100` position extract, `POSB7200` lot extract to RPT, `POSB7300` position file to REC | |

## 3. Data
**DB2:** `POS_POSITION` (account_no, security_id, td_qty, sd_qty, pending_buy, pending_sell, short_qty, avg_cost, last_activity), `POS_TAX_LOT` (lot_id, account_no, security_id, open_trade_id, acquired_date, holding_start_date, qty_open, qty_orig, basis_total, basis_ps, covered_ind, wash_adj, source BUY/XFER/GIFT/INHERIT/CA, status OPEN/CLOSED), `POS_LOT_RELIEF` (relief_id, sell_trade_id, lot_id, qty, basis, proceeds, gain_st, gain_lt, wash_disallowed), `POS_REALIZED_GL`, `POS_WASH_LINK`, `POS_AMORT_SCHED`, `POS_SPEC_ID`.
**VSAM (8):** `WCP.POS.POSMAST.KSDS` (account+security), `WCP.POS.LOTMAST.KSDS` (account+security+acquired+lot), `WCP.POS.RELIEF.KSDS`, `WCP.POS.WASHWIN.KSDS` (30-day window index by taxpayer+security), `WCP.POS.AMORT.KSDS`, `WCP.POS.SPECID.KSDS`, `WCP.POS.POSSNAP.ESDS` (EOD snapshot), `WCP.POS.LOTHIST.ESDS`. `POS.LOTMAST` is the restore target in GS-34.

## 4. Business rules
### 4.1 Positions
- **POS-BR-001** TD position updates at booking (BK). SD position updates on settlement (ST). `available-to-sell = sd_qty + settled pending buys − pending sells − pledged`.
- **POS-BR-002** Shorts only in margin accounts. A short position is kept as a negative qty with a separate short lot (opening price = proceeds).
- **POS-BR-003** Position must equal Σ open lots at EOD. A mismatch → severity 8 and the REC break `POS-LOT`.

### 4.2 Lot opening and relief
- **POS-BR-010 Lot open:** basis = principal + commission + other buy charges (excluding AI for bonds). `holding_start_date` = trade date + 1 day (the holding period starts the day after acquisition).
- **POS-BR-011 Method precedence:** spec-ID designation received by settlement (`POSSP003`) > account default lot method (CLI `lot_method`) > firm default FIFO. Mutual funds may use average cost (AVGC) when elected. The election is binding once a sale under AVGC happens.
- **POS-BR-012 FIFO:** relieve open lots by `acquired_date` ascending, then lot_id. **LIFO:** descending. **HIFO:** by `basis_ps` descending, ties → older first (to favour long-term). **LOFO** not offered.
- **POS-BR-013 Partial lot relief:** `relieved_basis = round_half_up(lot_basis × q_relieved / lot_qty_open, 2)`. The remaining basis = lot basis − relieved basis (no drift: the last share takes the remainder).
- **POS-BR-014 Proceeds allocation across lots:** `proceeds_lot = round(net_proceeds × q_lot / q_sold, 2)` for all lots but the last; the last lot gets the remainder.
- **POS-BR-015** Sale proceeds = principal − commission − SEC − TAF (net proceeds as on the trade record).

### 4.3 Holding period and gain/loss
- **POS-BR-020** Long-term when the sale trade date > anniversary of the acquisition date (held **more than one year**). Acquired 2025-03-16: sold 2026-03-16 → short term; sold 2026-03-17 → long term.
- **POS-BR-021** Inherited securities are always long term. Gifted securities tack the donor's holding period (if the basis is the carryover basis).
- **POS-BR-022 Gift basis dual rule:** if FMV at gift < donor basis, basis for loss = FMV and basis for gain = donor basis; sales between the two → no gain, no loss.
- **POS-BR-023 Inherited basis** = FMV at date of death (step-up). Lots get `source=INHERIT` and a date-of-death price from REF price history.

### 4.4 Wash sale (IRC §1091)
- **POS-BR-030** A sale at a loss is a wash if substantially identical securities (same security_id, or the same CUSIP-6 issuer + same class from the REF xref) are acquired within **30 calendar days before or after** the sale date, in any **taxable or IRA account of the same taxpayer** (TIN hash linkage from CLI).
- **POS-BR-031** Disallowed loss = loss × min(1, replacement qty / sold qty). It is added to the basis of the replacement lot(s), and the replacement lot's holding start date moves back by the holding period of the sold lot (tacking).
- **POS-BR-032** IRA replacement: the loss is disallowed permanently (no basis add-on, since the IRA has no basis tracking). Flag for RPT.
- **POS-BR-033** 1099-B reporting of wash sales is required only for the same account and the same CUSIP (broker rule). The cross-account detection is informational (statement footnote).
- **POS-BR-034** The detector re-runs for 30 days after any loss sale (window index `WASHWIN`) so later purchases retroactively adjust it.

### 4.5 Fixed income
- **POS-BR-060 Premium amortisation** (taxable bonds, client election; required for tax-exempt): constant-yield method. Per accrual period `amort = qualified stated interest − adjusted basis × yield/f × fraction`. The adjusted basis is reduced by the amortisation.
- **POS-BR-061 Market discount:** accrue ratably (default) or by constant yield (election). De minimis = 0.25% × full years to maturity × par. Below de minimis → treated as capital gain at disposition.
- **POS-BR-062 OID:** daily accrual at the yield to maturity, reported on 1099-OID (RPT).

### 4.6 Covered securities (basis reporting)
- **POS-BR-040** Covered if acquired on or after: equities 2011-01-01; mutual funds/ETFs with DRIP 2012-01-01; simple debt 2014-01-01; complex debt/options 2016-01-01. Else noncovered (basis reported informationally).
- **POS-BR-045** Transferred-in lots without a transfer statement within 15 days → `NONCOVERED-PENDING`, converted when the statement arrives.

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| POS-EX-1 | GT-001 lot open | L260316AC4417001: 1,250 sh, basis 52,843.72, 42.274976/sh, holding start 2026-03-17, covered |
| POS-EX-2 | GT-003 FIFO: L1 500 (48,085.00) + 300/600 × 62,585.00 = 31,292.50 → basis 79,377.50; proceeds 94,547.50 → L1 59,092.19, L2 35,455.31 | LT +11,007.19; ST +4,162.81; total 15,170.00 |
| POS-EX-3 | GT-003 under HIFO: L2 600 (62,585.00) + 200/500 × 48,085.00 = 19,234.00 → basis 81,819.00; proceeds L2 70,910.63, L1 23,636.87 | ST +8,325.63; LT +4,402.87; total 12,728.50 (tax saving if LT rate < ST rate) |
| POS-EX-4 | GT-003 cancel | Relief reversed; L1 500 and L2 600 reinstated with the original basis and dates (LI) |
| POS-EX-5 | Wash sale: bought 100 QRVX @ 41.50 (2026-01-20); sold 100 @ 31.50 on 2026-03-02 → loss −1,000.00; bought 100 @ 33.00 on 2026-03-20 (within 30 days) | Loss disallowed 1,000.00; new lot basis 3,300 + 1,000 = **4,300.00** (43.00/sh); holding start moved back by 41 days |
| POS-EX-6 | GT-002 premium amortisation (simplified first accrual period 2026-03-17 → 06-15, 88/180): tax yield on basis 101.625 = 4.8932%; QSI 2,625 × 88/180 = 1,283.33; yield income 101,625 × 4.8932%/2 × 88/180 = 1,215.55 | amortisation **67.78**; adjusted basis 101,557.22 |
| POS-EX-7 | 3:2 split on GT-001 lot (from CPA) | 1,875 sh, basis unchanged 52,843.72 → 28.1833/sh, acquired date unchanged |

## 6. Batch
`JPOSTDUP` (TD update + lot open/relief after `JTRDAVGP`), `JPOSSDRL` (SD roll after `JSTLSETL`), `JPOSWASH` (wash-sale scan), `JPOSCABS` (CPA basis adjustments on pay date), `JPOSAMRT` (month-end amortisation/accretion), `JPOSXTRC` (position extract GDG `WCP.POS.JPOSXTRC.POSOUT` to PRT/RSK/REC/RPT), `JPOSSNAP` (EOD snapshot + backup of `LOTMAST`).

## 7. Online
`PS01` position inquiry, `PS02` lot inquiry, `PS03` spec-ID designation (by settlement), `PS04` lot-method election, `PS05` basis adjustment (maker-checker, with document reference), `PS06` realized G/L inquiry.

## 8. Interfaces
In: trade-record GDG, settlements (STL), CA basis factors (CPA), ACATS basis (STL). Out: position/lot extracts, events `WC.EVT.POS.LOT.OPENED/RELIEVED/REINSTATED`, realized G/L to RPT for 1099-B.

## 9. Java complement
Shadow `LotReliefService` (compared with `POSU24xx` on all sells nightly); a read-only "tax-lot what-if" screen in Advisor Workstation that calls `POSSP005` (it never decides; the mainframe computes).

## 10. Acceptance
GS-18 FIFO/HIFO (15,170.00 / 12,728.50); GS-19 wash sale 4,300.00; GS-20 premium amortisation 67.78; GS-34 restore `LOTMAST`.
