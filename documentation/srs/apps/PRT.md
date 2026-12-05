# PRT — Portfolio Management
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
PRT owns **portfolios, model portfolios, account-to-model assignment, daily valuation, asset allocation, performance (TWR, MWR, benchmark-relative), drift monitoring and rebalancing proposals**. It provides AUM to FEE (billing), household AUM to CLI/FEE (breakpoints), values to RSK and RPT. Rebalancing produces *proposed orders* that ORD validates.

## 2. Program families (target 34)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Valuation | 6 | `PRTB1100` daily valuation, `PRTB1200` accrued income, `PRTB1300` asset-class roll-up, `PRTB1400` household AUM | §4.1 |
| Performance | 8 | `PRTB2100` daily return, `PRTB2200` geometric linking (TWR), `PRTB2300` Modified Dietz, `PRTB2400` IRR/MWR, `PRTB2500` benchmark returns, `PRTB2600` net-of-fee, `PRTB2700` annualisation | §4.2 |
| Models and drift | 6 | `PRTB3100` model maintenance apply, `PRTB3200` drift calculation, `PRTJ3300` drift file `JPRTDRFT` | §4.3 |
| Rebalancing | 6 | `PRTB4100` rebalance proposal, `PRTU4200` tax-aware lot selection (calls `POSSP005`), `PRTU4300` wash-sale avoidance, `PRTU4400` min trade/cash reserve | §4.4 |
| Stored procedures | 6 | `PRTSP001` valuation, `PRTSP002` model assign/change, `PRTSP003` performance, `PRTSP004` drift, `PRTSP005` rebalance what-if, `PRTSP006` AUM by date | |
| Extracts | 2 | `PRTB7100` AUM extract to FEE, `PRTB7200` performance extract to RPT/Java | |

## 3. Data
**DB2:** `PRT_PORTFOLIO`, `PRT_MODEL` (model_id, name, risk_level), `PRT_MODEL_TARGET` (model_id, asset_class or security_id, target_pct, band_abs, band_rel), `PRT_ACCOUNT_MODEL`, `PRT_VALUATION` (account_no, date, security_id, qty, price, mv, ai, asset_class), `PRT_ACCT_VALUE` (account_no, date, mv_total, cash, flows_in, flows_out), `PRT_RETURN` (account_no, period, twr, mwr, md, benchmark, net_of_fee), `PRT_DRIFT`, `PRT_REBAL_PROPOSAL`.
**VSAM (7):** `WCP.PRT.VALDLY.KSDS`, `WCP.PRT.ACCTVAL.KSDS`, `WCP.PRT.MODEL.KSDS`, `WCP.PRT.RETURNS.KSDS`, `WCP.PRT.DRIFT.KSDS`, `WCP.PRT.BENCH.KSDS`, `WCP.PRT.PROPOSAL.ESDS`.

## 4. Business rules
### 4.1 Valuation
- **PRT-BR-001** `MV = qty × price × price_mult`. Bonds add AI to the business date for the "MV incl. accrued" field (dirty value); allocation uses clean MV.
- **PRT-BR-002** Price = REF hierarchy price for the business date. If PENDING-REVIEW → prior approved price with flag `PRICE-HELD`. If STALE ≥ 10 days → flag `FV-REVIEW`.
- **PRT-BR-003** Account value = Σ MV + cash + sweep − margin debit − short MV. Household AUM = Σ AD account values (CLI-BR-041).
- **PRT-BR-004** Pending trades are valued on the trade-date basis (TD positions) for performance and on the settlement-date basis for custody statements (RPT shows both, labelled).

### 4.2 Performance
- **PRT-BR-010 Daily TWR:** `r_d = (EMV_d − BMV_d − CF_d) / (BMV_d + CF_d)` with external flows assumed at the **start of day** (contributions and withdrawals). Dividends and interest are not external flows.
- **PRT-BR-011 Linking:** `TWR_period = Π (1 + r_d) − 1`.
- **PRT-BR-012 Modified Dietz** (monthly fallback when daily values are missing): `MD = (EMV − BMV − ΣCF) / (BMV + Σ w_i × CF_i)`, `w_i = (CD − D_i) / CD`, where D_i is the day the flow happened (end-of-day convention) and CD the days in the period.
- **PRT-BR-013 Large flows:** a flow > 10% of BMV forces revaluation on the flow date (true TWR rather than MD), GIPS-style.
- **PRT-BR-014 MWR/IRR:** solve `BMV × (1+r)^T + Σ CF_i × (1+r)^{T−t_i} = EMV` (daily compounding, bisection, tolerance 1e−12).
- **PRT-BR-015 Annualisation** only for periods ≥ 365 days: `(1+R)^{365/days} − 1`. Shorter periods are cumulative.
- **PRT-BR-016 Net-of-fee:** advisory fees debited from the account are treated as negative performance (not as external flows). Gross-of-fee adds them back.
- **PRT-BR-017 Benchmarks:** blended benchmark = Σ w_j × r_j, rebalanced monthly to the model weights (benchmark indexes are synthetic series in REF).

### 4.3 Drift
- **PRT-BR-020** `drift_k = actual_weight_k − target_weight_k` (percentage points). Out of band if `|drift| > band_abs` (default 5.00 pts) **or** `|drift| / target > band_rel` (default 25%).
- **PRT-BR-021** Accounts with any asset class out of band and account value ≥ $25,000 go to the rebalance queue. Accounts with a pending cash flow are rebalanced the day after the flow settles.

### 4.4 Rebalancing proposals
- **PRT-BR-030** Target trade `t_k = target_k × account value − actual_k`. Cash reserve: keep max(model cash %, $1,000 + next projected fee) in cash.
- **PRT-BR-031** Minimum trade size $500 or 0.5% of account value, whichever is larger. Trades below the minimum are dropped and the residual is left in cash.
- **PRT-BR-032 Tax awareness** (taxable accounts): sells choose lots by `minimise(tax cost)`: losses first, then long-term gains, then short-term gains; avoid realising ST gains > $1,000 unless the drift is > 2× the band.
- **PRT-BR-033 Wash-sale avoidance:** do not buy a security sold at a loss in the last 30 days in the same taxpayer's accounts; substitute the model's alternate security (REF xref "substitute").
- **PRT-BR-034** Proposals are sent to ORD as model orders (`ORDB2100`). PRT never routes orders.

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| PRT-EX-1 | TWR: BMV 1,000,000; contribution 100,000 at start of day 10, MV just before 1,012,000; EMV 1,125,300 | r1 = 1.2000%; r2 = 1,125,300 / 1,112,000 − 1 = 1.1960%; **TWR 2.4104%** |
| PRT-EX-2 | Modified Dietz, same month (30 days, flow weight 21/30 = 0.70) | 25,300 / 1,070,000 = **2.3645%** |
| PRT-EX-3 | MWR (IRR) for the month | **2.3650%** |
| PRT-EX-4 | Drift: model 60/35/5; actual 812,500 / 381,250 / 56,250 (total 1,250,000) | EQ +5.00 pts (= band, not over), FI −4.50, CA −0.50. Relative EQ 5/60 = 8.3% < 25% → **no rebalance** at a 5.00 band; if the band is 4.00 → trades EQ −62,500.00, FI +56,250.00, cash +6,250.00 |
| PRT-EX-5 | GT-001 account valued at TFAC close 42.30 on 2026-03-16 | MV 52,875.00; unrealised +31.28 vs basis 52,843.72 |

## 6. Batch
`JPRTVALU` (valuation after `JREFPRXT` + `JPOSXTRC`), `JPRTPERF` (daily returns and linking), `JPRTDRFT` (drift file to ORD), `JPRTRBAL` (proposals), `JPRTAUMX` (AUM extract to FEE, month/quarter end), `JPRTMPRF` (month-end performance to RPT).

## 7. Online
`PR01` portfolio valuation, `PR02` model maintenance (Investment Committee role, maker-checker), `PR03` drift worklist, `PR04` proposal review/approve, `PR05` performance inquiry.

## 8. Interfaces
In: positions (POS), prices (REF), cash (CSH), flows (CSH), fees (FEE). Out: AUM extract, drift file, performance extract, events `WC.EVT.PRT.REBALANCE.PROPOSED`.

## 9. Java complement
Spring Batch Analytics: attribution (Brinson-Fachler) and risk analytics on extracts (read-only, analytics only). Reporting Portal charts. Shadow `PerformanceService` compared monthly (TWR within 0.0001%).

## 10. Acceptance
GS-38 TWR/MD/IRR (2.4104 / 2.3645 / 2.3650); GS-39 drift → proposal amounts.
