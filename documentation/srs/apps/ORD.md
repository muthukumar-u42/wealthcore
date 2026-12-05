# ORD — Order Management
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
ORD owns the **order book**: capture, validation, pre-trade compliance (restrictions, buying power, suitability/Reg BI, concentration), routing, amendments, cancels, GTC maintenance, and model/block order generation. ORD **creates the common trade record** (`WCTRDREC` header and ORD section; volume 01). Java Advisor Workstation / Order Entry Portal is a ticket UI only. Every order goes through `ORDSP001`, so all checks run on the mainframe.

## 2. Program families (target 40)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Order entry (online) | 8 | `ORDO0100` (CICS `OE01`) ticket, `ORDO0200` amend/cancel, `ORDO0300` router, `ORDO0400` order blotter, `ORDO0500` supervisor queue | 3270 order entry and supervision |
| Stored procedures | 7 | `ORDSP001` submit, `ORDSP002` amend, `ORDSP003` cancel, `ORDSP004` pre-trade check only ("what-if"), `ORDSP005` order status, `ORDSP006` blotter page, `ORDSP007` acknowledge warning | Java entry points |
| Pre-trade validation | 9 | `ORDU1000` field edits, `ORDU1010` security/account status, `ORDB1100` suitability engine, `ORDU1200` concentration, `ORDU1300` buying power (calls `RSKSP001` for margin), `ORDU1400` restricted list, `ORDU1500` short-sale locate, `ORDU1600` price reasonability, `ORDU1700` duplicate detection | Rules §4 |
| Block and model orders | 5 | `ORDB2100` model rebalance order generation (from PRT drift file), `ORDB2200` block aggregation, `ORDB2300` pre-allocation | |
| Order lifecycle batch | 6 | `ORDB3100` DAY order expiry, `ORDB3200` GTC aging (90 days), `ORDB3300` GTC corporate-action adjustment, `ORDB3400` good-faith-violation tracking | |
| Extracts / reports | 5 | `ORDR4100` exception report, `ORDR4200` override log for Compliance, `ORDB4300` order extract to Surveillance | |

## 3. Data
**DB2:** `ORD_ORDER` (order_id, account_no, side, security_id, qty, order_type, limit_px, stop_px, tif, status, entered_by, channel, solicited, discretion, capacity, created_ts, gtc_expiry), `ORD_ORDER_EVENT` (amend/cancel history), `ORD_CHECK_RESULT` (order_id, rule_id, result, value, threshold), `ORD_OVERRIDE` (order_id, rule_id, approver, reason), `ORD_BLOCK`, `ORD_BLOCK_ALLOC_PLAN`, `ORD_RESTRICTED_LIST` (security_id, list_type WATCH/RESTRICTED/GREY, reason), `ORD_LOCATE` (locate_id, security_id, qty, expiry), `ORD_GFV_LOG`, `ORD_SP_REQUEST_LOG`.
**VSAM (7):** `WCP.ORD.OPENORD.KSDS` (open order book), `WCP.ORD.GTCBOOK.KSDS`, `WCP.ORD.RSTLIST.KSDS`, `WCP.ORD.LOCATE.KSDS`, `WCP.ORD.SUITRULE.KSDS` (rule parameter table), `WCP.ORD.ORDHIST.ESDS`, `WCP.ORD.GFVHIST.KSDS`.
**Copybooks:** `ORDCORDR`, `ORDCCHK`, `ORDCSUIT`, `ORDCBLK`, plus `WCTRDREC`.

## 4. Business rules
### 4.1 Field and status edits
- **ORD-BR-001** Quantity > 0. Equities: whole shares except fractional-eligible ETFs in advisory accounts (4 dp). Bonds: face in multiples of $1,000, minimum piece as per REF (default $1,000).
- **ORD-BR-002** LM orders need a limit price with tick size $0.01 (≥ $1.00) or $0.0001 (< $1.00). Bond prices in 1/8 or decimal to 3 dp.
- **ORD-BR-003** TIF: MK orders only DAY/IOC; GTC expires 90 calendar days after entry at EOD (`ORDB3200`).
- **ORD-BR-010** Account must be OPEN; no restriction blocking the side (CLI-BR-030).
- **ORD-BR-012** Security must be ACTIVE (REF-BR-004). HALTED → queued, not routed.
- **ORD-BR-015** KYC review overdue (`RST-KYC`) blocks buys; sells allowed.

### 4.2 Buying power
- **ORD-BR-020 Cash account:** `BP = settled cash + sweep balance + settled-sale proceeds pending (only if no GFV restriction) − open buy orders' estimated cost`. `estimated cost = qty × ref price × (1 + collar) + est. commission`, where ref price = limit price for LM, last price × 1.05 for MK.
- **ORD-BR-021 Margin account:** BP comes from `RSKSP001` = `min(SMA × 2, house excess / house rate)` for marginable securities, 1× for non-marginable (RSK-BR-011).
- **ORD-BR-022 Good-faith violation:** a cash-account buy paid with unsettled sale proceeds, followed by a sale of that security before the funding sale settles = 1 GFV. 3 GFVs in a rolling 12 months → `RST-90D` (90 calendar days, settled-cash only).
- **ORD-BR-023 Free-riding:** buying and selling the same security without paying for the buy → immediate 90-day freeze (Reg T §220.8(c)).
- **ORD-BR-024 Sells:** quantity ≤ settled + pending-buy-settled long position − open sell orders. Exceptions: SS (short) in margin accounts with a locate (ORD-BR-040).

### 4.3 Suitability and Reg BI (`ORDB1100`)
The engine scores each applicable rule. Results: PA (pass), WA (warn, needs client acknowledgement for unsolicited or advisor rationale for solicited), OV (fail overridden by a supervisor), FA (fail, rejected).
- **ORD-BR-030 Risk match:** `security risk_class (1–5) ≤ account risk_tolerance + 1`. A gap of 2 → WA; a gap ≥ 3 → FA (solicited) / WA (unsolicited, with client ack).
- **ORD-BR-031 Concentration:** `post-trade issuer % = (existing MV of issuer + order est. principal) / (account MV + net cash change)`. > 20% → WA; > 35% → FA if solicited; > 50% → FA always, unless the account is flagged `CONC-EXEMPT` (concentrated stock plan).
- **ORD-BR-032 Objective conflicts:** objective INCOME or PRESERVATION with security sub_type in (LEVERAGED-ETF, INVERSE-ETF, PENNY) → FA solicited / WA unsolicited.
- **ORD-BR-033 Stale profile** (> 36 months, CLI-BR-024) → WA on every solicited buy.
- **ORD-BR-034 Liquidity need:** liquidity_need HIGH and post-trade cash < 5% of account MV → WA.
- **ORD-BR-035 Age and horizon:** client age ≥ 75 and time horizon < 3 years buying a bond maturing > 10 years → WA (Reg BI care obligation flag).
- **ORD-BR-036 Excessive trading (Reg BI quantitative suitability):** rolling 12-month annualised turnover `= purchases / average equity` > 4.0, or cost-equity ratio `= (commissions + fees) / average equity` > 15% → WA and supervisor review queue. > 6.0 / > 20% → FA for solicited.
- **ORD-BR-037 Mutual fund breakpoints:** a purchase of A-shares within 5% of the next breakpoint, or below it while the household's rights-of-accumulation total would reach it → WA "breakpoint opportunity".
- **ORD-BR-038 Override:** OV needs role `ORD-SUP` (not the entering advisor, SoD-03), a reason code and free text. It is recorded in `ORD_OVERRIDE` and the trade record `TR-APPROVER-ID`.

### 4.4 Compliance lists and Reg SHO
- **ORD-BR-040 Short sale:** side SS needs a margin account and a valid locate (`ORD_LOCATE`, expiring EOD) unless the security is on the easy-to-borrow list. Locate qty is decremented. Rule 201 (circuit breaker) flag from REF → SS only at a price above the national best bid (simulated as limit > last bid).
- **ORD-BR-041 Restricted list:** RESTRICTED → reject all solicited orders and client orders by employees; WATCH → allowed, surveilled; GREY → allowed, logged invisibly (no UI message).
- **ORD-BR-042 Employee accounts** (flag on CLI account): pre-clearance required; blackout window for the firm's own (synthetic) stock.

### 4.5 Price reasonability and duplicates
- **ORD-BR-050 Collar:** LM buy price > last × 1.10 or LM sell < last × 0.90 → WA "aggressive limit". MK orders where notional > $1,000,000 or qty > 10% of the 20-day ADV → supervisor approval (fat finger).
- **ORD-BR-051 Duplicate:** same account, side, security, qty within 60 seconds → hold with WA "possible duplicate".

### 4.6 GTC maintenance on corporate actions
- **ORD-BR-060** On the ex-date of a cash dividend, open GTC buy limits and sell stops are reduced by the dividend amount, rounded *down* to the tick, unless DNR (do not reduce).
- **ORD-BR-061** On a split ex-date: new qty = qty × ratio (rounded down; the fractional portion is cancelled); new price = price / ratio, rounded down for buys and up for sells. Example 3:2 on a GTC buy 200 @ 45.00 → 300 @ 30.00.

## 5. Worked examples
| # | Case | Computation | Result |
|---|---|---|---|
| ORD-EX-1 | GT-001 buying power | est. principal 1,250 × 42.25 = 52,812.50; est. commission 75 + 50 + 2,812.50 × 0.10% = 127.81; total 52,940.31 vs BP 60,000.00 | Pass |
| ORD-EX-2 | GT-001 concentration | (0 + 52,716) / 412,000 | 12.80% → PA |
| ORD-EX-3 | Risk mismatch | Tolerance 2, security class 5 → gap 3, solicited | FA, ORD-BR-030 |
| ORD-EX-4 | Turnover | 12-month purchases 1,840,000; average equity 400,000 → 4.6 | WA + review |
| ORD-EX-5 | GTC dividend | GTC buy @ 42.00, dividend 0.24 on ex-date | 41.76 |
| ORD-EX-6 | GFV | Day 1 sell A (settles day 2); day 1 buy B using A proceeds; day 1 sell B | 1 GFV logged |

## 6. Batch
`JORDEXPR` (DAY expiry, 16:30 ET), `JORDGTCA` (GTC aging + corporate-action adjust, after `JCPAEXDT`), `JORDMODL` (model rebalance orders from `WCP.PRT.JPRTDRFT.DRIFTOUT`), `JORDSURV` (order extract to Surveillance), `JORDGFVM` (GFV/free-riding monitor).

## 7. Online
`OE01` order ticket (`ORDM0100`), `OE02` amend/cancel, `OE03` blotter, `OE04` supervisor override queue, `OE05` restricted list maintenance (Compliance, maker-checker), `OE06` locate entry, `OE07` block order, `OE08` order history.

## 8. Interfaces
Out: routed orders → simulated execution venue (FIX-like fixed file / MQ `WC.TRD.IN.EXEC` loops back fills); `WCTRDREC` NW/SA/RT events; order extract to Surveillance. In: drift file from PRT, restriction file from CLI, margin BP from RSK (SP), locates (Java securities lending stub).

## 9. Java complement
Order Entry Portal: ticket, real-time display of check results returned by `ORDSP004` (what-if), warning acknowledgement capture (`ORDSP007`). Surveillance Dashboard reads order extracts (layering/spoofing patterns, read-only).

## 10. Acceptance
GS-01 (GT-001 order passes), GS-13 suitability FA, GS-14 supervisor override recorded, GS-15 GFV → 90-day restriction after 3rd violation.
