# RSK — Risk & Margin
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
RSK owns **margin requirements (Reg T initial, FINRA 4210 maintenance, house requirements), SMA, margin calls and their lifecycle, pattern-day-trader status, concentration and exposure limits, parametric VaR and stress tests**. CSH carries debit balances and interest. ORD calls RSK for buying power.

## 2. Program families (target 36)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Margin requirement | 8 | `RSKB1100` position requirement, `RSKU1110` security requirement %, `RSKU1120` concentration add-on, `RSKB1200` account equity, `RSKB1300` SMA update | §4.1–4.2 |
| Calls | 6 | `RSKB2100` call generation (Fed/house/exchange), `RSKB2200` call aging, `RSKB2300` call satisfaction, `RSKB2400` liquidation proposal | §4.3 |
| Day trading | 3 | `RSKB3100` day-trade counter, `RSKB3200` PDT designation, `RSKB3300` DTBP | §4.4 |
| Limits and concentration | 5 | `RSKB4100` issuer concentration, `RSKB4200` firm-wide exposure by issuer, `RSKB4300` advisor/branch limits | §4.5 |
| VaR and stress | 5 | `RSKB5100` covariance load, `RSKB5200` parametric VaR, `RSKB5300` stress scenarios | §4.6 |
| Stored procedures | 6 | `RSKSP001` buying power, `RSKSP002` withdrawable excess, `RSKSP003` limit change (maker-checker), `RSKSP004` call status, `RSKSP005` what-if requirement, `RSKSP006` VaR by account | |
| Reports | 3 | `RSKR7100` margin call report, `RSKR7200` concentration report, `RSKR7300` VaR/stress report | |

## 3. Data
**DB2:** `RSK_SEC_REQ` (security_id, init_pct, maint_pct, house_pct, reason), `RSK_ACCT_MARGIN` (account_no, date, mv_long, mv_short, debit, equity, reg_t_req, maint_req, house_req, excess, sma), `RSK_CALL` (call_id, account_no, type FED/HOUSE/EXCH/DT, amount, issue_date, due_date, status, met_by), `RSK_DAYTRADE`, `RSK_LIMIT`, `RSK_EXPOSURE`, `RSK_VAR` (account_no, date, var_1d_99, var_10d, method), `RSK_COVAR`.
**VSAM (7):** `WCP.RSK.ACCTMGN.KSDS`, `WCP.RSK.SECREQ.KSDS`, `WCP.RSK.CALLS.KSDS`, `WCP.RSK.DAYTRD.KSDS`, `WCP.RSK.LIMITS.KSDS`, `WCP.RSK.COVAR.KSDS`, `WCP.RSK.MGNHIST.ESDS`.

## 4. Business rules
### 4.1 Requirements
- **RSK-BR-001 Reg T initial:** 50% of the purchase cost of marginable equity. Non-marginable (price < $5 unless on the exempt list, IPOs < 30 days, not on an approved exchange) = 100%.
- **RSK-BR-002 FINRA 4210 maintenance:** long equity 25% of MV; short equity: price < $5 → max($2.50/sh, 100%); price ≥ $5 → max($5.00/sh, 30%).
- **RSK-BR-003 House requirement** (applied = max(FINRA, house)): base 30%; position > 30% of account equity MV → 40%; position > 50% → 50%; 30-day volatility > 80% annualised → 50%; leveraged ETFs → 25% × leverage factor; corporate bonds investment grade 10% of MV (min), high yield 20%.
- **RSK-BR-004 Equity** = MV long + credit balances − debit − MV short (short proceeds are in credits). **Excess** = equity − max(maint, house).

### 4.2 SMA
- **RSK-BR-010** SMA increases by: (a) Reg T excess created by market appreciation (`equity − 50% × MV`), credited only the increase over the existing SMA; (b) 50% of sale proceeds of marginable securities; (c) cash deposits (100%); (d) dividends (100%). SMA decreases by purchases (50% of cost) and withdrawals. SMA never decreases from market declines.
- **RSK-BR-011** Margin buying power = `min(2 × SMA, maintenance excess / house rate)`. Withdrawable = `min(SMA, maintenance excess)`.

### 4.3 Calls
- **RSK-BR-020 Fed (Reg T) call:** a purchase whose initial requirement exceeds SMA → call for the deficiency, due within the Reg T payment period (S+2 business days). Unmet → liquidation and `RST-90D`.
- **RSK-BR-021 House/maintenance call:** issued when excess < 0. Amount = deficiency in cash, or securities to sell = `deficiency / house rate` (because selling 1 dollar of securities reduces the requirement by the house rate × 1 and equity is unchanged). Due in 2 business days (house policy, parameter). If equity < 25% of MV (FINRA minimum) → immediate liquidation is allowed.
- **RSK-BR-022 Call satisfaction:** cash deposits or marginable securities deposits (valued at (1 − house rate) × MV) reduce the call. A market recovery does **not** satisfy a Fed call; it may satisfy a house call only if it occurs before the due date and the account is re-evaluated (house rule flag).
- **RSK-BR-023 Liquidation proposal:** sell the positions with the highest requirement first, then the largest positions, minimising realised ST gains (calls `POSSP005`). An advisor may substitute with approval before 12:00 ET on the due date.
- **RSK-BR-024 Call price** (house): `P_call = debit / (shares × (1 − house rate))`. FINRA call price uses 25%.

### 4.4 Pattern day trader
- **RSK-BR-030** Day trade = open and close the same security in the same margin account on the same day. 4+ day trades in 5 rolling business days **and** > 6% of total trades in that period → PDT designation.
- **RSK-BR-031** PDT minimum equity $25,000 at the start of the day. Below → no day trading (restriction `RST-PDT`) until restored. Day-trading buying power = 4 × maintenance excess at the prior close. A DT call is issued when exceeded; 5 business days to meet; unmet → cash-available basis for 90 days.

### 4.5 Concentration and exposure limits
- **RSK-BR-040** Account issuer concentration > 30% → house add-on (RSK-BR-003). Firm-wide: aggregate margin loans collateralised by one issuer > 10% of total firm margin debits → issuer "hard-to-lend" flag, raising its house requirement to 50% for new purchases.
- **RSK-BR-041** Branch-level limits on aggregate margin debit (parameter per branch). Breach → new margin purchases in the branch need risk approval.

### 4.6 VaR and stress
- **RSK-BR-050 Parametric VaR (variance-covariance):** `VaR_1d,99 = z_0.99 × sqrt(wᵀ Σ w)`, with z = 2.326348, w = position MV vector and Σ = daily return covariance (250-day EWMA, λ = 0.94; synthetic series from REF). 10-day VaR = VaR_1d × √10.
- **RSK-BR-051 Stress scenarios:** S1 equities −20%; S2 equities −35% & IG spreads +150 bp; S3 rates +200 bp parallel (bond price change ≈ −D_mod × Δy × P + ½ × C × Δy² × P); S4 single-issuer −50% for each top-5 concentration. An account where any scenario drives equity below 25% of MV goes on the watch list.

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| RSK-EX-1 | Buy 2,000 sh @ 50.00 = 100,000 on margin, Reg T 50% | deposit **50,000**; debit **50,000** |
| RSK-EX-2 | House call price (30%): 50,000 / (2,000 × 0.70) | **35.7143**; FINRA (25%) call price **33.3333** |
| RSK-EX-3 | Price falls to 34.00: MV 68,000; equity 18,000; house req 30% × 68,000 = 20,400 | call **2,400.00**, or sell **8,000.00** of securities (2,400 / 0.30) |
| RSK-EX-4 | VaR: A MV 600,000 σ 1.2%; B MV 400,000 σ 2.0%; ρ 0.35 | VaR_A 16,749.71; VaR_B 18,610.78; sum 35,360.49; portfolio **29,070.97** (diversification 6,289.52); 10-day **91,930.49** |
| RSK-EX-5 | SMA: account above rises to 120,000 MV; equity 70,000; Reg T excess 70,000 − 60,000 = 10,000 | SMA **10,000**; margin BP 20,000 |
| RSK-EX-6 | Stress S1 on the RSK-EX-1 account at 50.00: MV → 80,000; equity 30,000 = 37.5% | no call (≥ 30%) |

## 6. Batch
`JRSKMRGN` (EOD requirement and equity, after `JPRTVALU` + `JCSHSETL`), `JRSKCALL` (call generation 22:00 ET; call notices to RPT/Notification), `JRSKCAGE` (call aging and liquidation proposals 08:00 ET), `JRSKDTRD` (day-trade counter), `JRSKCONC` (concentration), `JRSKVAR` (VaR + stress, nightly), `JRSKXTRC` (margin extract to CSH/CUS/RPT).

## 7. Online
`RK01` account margin inquiry, `RK02` call worklist, `RK03` security requirement maintenance (Risk Manager, maker-checker), `RK04` limit maintenance, `RK05` liquidation approval, `RK06` PDT reset request.

## 8. Interfaces
In: valuations (PRT), cash/debits (CSH), positions (POS), prices/vol (REF). Out: buying power SP to ORD, excess to CSH, debits to CUS, call notices, events `WC.EVT.RSK.CALL.ISSUED/MET`.

## 9. Java complement
Surveillance Dashboard concentration heat map (read-only); Spring Batch historical VaR backtest (analytics, non-authoritative); shadow `MarginService` compared nightly.

## 10. Acceptance
GS-40 call 2,400.00 / liquidation 8,000.00; GS-29 VaR 29,070.97; GS-41 PDT designation on the 4th day trade.
