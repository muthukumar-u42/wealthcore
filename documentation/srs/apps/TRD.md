# TRD — Trade Processing
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
TRD owns **executions, trades, allocations, charges, advisor split attribution, trade confirmations (SEC Rule 10b-10) and cancels/corrections**. It fills in the TRD section of `WCTRDREC` and is the source for STL, POS, CSH, GLX, FEE, ADV and RPT.

## 2. Program families (target 42)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Execution capture | 6 | `TRDO1200` MQ execution listener, `TRDB1300` drop-copy load, `TRDB1400` execution validation, `TRDB1500` late/as-of executions | Fills against orders |
| Average price and booking | 5 | `TRDB2100` average price, `TRDB2150` multi-day average (working orders) | VWAP, rounding |
| Allocation | 5 | `TRDB2200` block allocation, `TRDB2210` share pro-rata, `TRDB2220` cent residual, `TRDB2230` step-out | §4.3 |
| Charges | 7 | `TRDB2300` commission engine (calls `FEESP001` schedule), `TRDB2310` SEC Section 31, `TRDB2320` TAF, `TRDB2330` markup/markdown, `TRDB2340` handling fee, `TRDB2350` wrap-account zero commission | §4.4 |
| Advisor split | 3 | `TRDB2500` split attribution (reads ADV split agreements), `TRDB2510` team pool | §4.5 |
| Confirms | 5 | `TRDR4100` confirm generation, `TRDR4110` bond yield/markup disclosure, `TRDR4120` cancel/correct confirm, `TRDR4130` suppression (wrap accounts with quarterly statement in lieu) | §4.6 |
| Cancel/correct | 4 | `TRDB6100` cancel, `TRDB6200` rebill, `TRDO6300` (CICS `TR06`) maker-checker screen | Volume 01 §5 |
| Stored procedures | 6 | `TRDSP001` trade inquiry, `TRDSP002` confirm reprint request, `TRDSP003` cancel request (maker), `TRDSP004` approve (checker), `TRDSP005` trade blotter, `TRDSP006` charges what-if | |
| Extracts | 1 | `TRDB7100` daily trade-record extract `JTRDXTRC` | |

## 3. Data
**DB2:** `TRD_EXECUTION`, `TRD_TRADE` (mirror of the TRD section), `TRD_ALLOCATION`, `TRD_CHARGE` (trade_id, charge_type COMM/SEC/TAF/MKUP/HAND, amount, schedule_id, basis), `TRD_ADV_SPLIT`, `TRD_CONFIRM`, `TRD_CANCEL_REQ` (maker, checker, reason), `WC_TRADE_RECORD` (shared, owned by TRD after creation), `WC_TRADE_AUDIT_HIST`.
**VSAM (7):** `WCP.TRD.EXECIN.KSDS`, `WCP.TRD.TRDMAST.KSDS` (key trade_id), `WCP.TRD.ALLOC.KSDS`, `WCP.TRD.CONFIRM.KSDS`, `WCP.TRD.COMMSCHD.KSDS` (cached FEE schedule), `WCP.TRD.SPLITAGR.KSDS` (cached ADV agreements), `WCP.TRD.CXLLOG.ESDS`.

## 4. Business rules
### 4.1 Execution validation
- **TRD-BR-001** The execution must reference an order in status RT/PF. Cumulative fills ≤ order qty. Over-fill → the excess goes to error account `ERR00001` and an alert is raised.
- **TRD-BR-002** Fill price must respect the limit (buy ≤ limit, sell ≥ limit). A violation is a venue error: the trade is booked at the limit and the difference goes to the venue claim file.
- **TRD-BR-003** Executions after 16:00 ET carry trade date = the current business date if received before the EOD cut-off (16:15, or 13:15 on early close); otherwise they are booked as-of with the original trade date and flagged `ASOF` (FINRA late-report flag).

### 4.2 Average price
- **TRD-BR-010** `avg = Σ(qty_i × px_i) / Σ qty_i`, held at 6 dp (half-up). Shown on the confirm at 4 dp with the statement "average price; details available on request".
- **TRD-BR-011** `principal = round_half_up(filled_qty × avg × price_mult, 2)`. For bonds `price_mult` = 0.01 (percent of par).
- **TRD-BR-012** Multi-day working orders: each day's fills are booked as a separate trade (separate trade date and settle date). Average-price accounts are never averaged across days.

### 4.3 Allocation
- **TRD-BR-020 Share allocation** (block filled less than ordered): pro-rata `q_i = filled × ordered_i / Σ ordered`. Floor each, then give the leftover shares one at a time by **largest fractional remainder** (ties → larger account order, then lower account number). Round lots are kept where possible: if a round-lot-only flag is set, allocate in 100s first.
- **TRD-BR-021 Price/amount allocation:** every account gets the same average price (rounded to 4 dp for allocation); `principal_i = round(q_i × avg4, 2)`. Residual `= block principal − Σ principal_i` goes to the **largest allocation** (tie → lowest account number). |residual| must be ≤ $0.01 × number of accounts, else abend `U0221`.
- **TRD-BR-022** Commission is computed per allocated account on its own principal (not prorated from the block). Exception: institutional step-outs use the block rate.
- **TRD-BR-023** Pre-allocation from ORD block plans is mandatory for advisor blocks (no post-execution cherry-picking). An allocation that differs from the plan needs Compliance approval.

### 4.4 Charges
- **TRD-BR-030 Equity commission** (schedule from FEE, e.g. `EQ-STD-01`): tiered by principal 0.30% / 0.20% / 0.10% at breakpoints 25,000 / 50,000; min 35.00; max 500.00; commission rounded half-up to the cent after the tier sum.
- **TRD-BR-031 Bonds** `FI-STD-01`: $2.50 per $1,000 face, min $25.00. Treasuries $1.00 per $1,000, min $25.00.
- **TRD-BR-032 Advisory/wrap accounts** (acct_type AD): commission = 0, `TR-FEE-WAIVER-CD`='WR'.
- **TRD-BR-033 SEC Section 31 fee** on **sells** of covered securities (equities, ETFs; not bonds, not Treasuries): `fee = ceil_cent(principal × rate / 1,000,000)`, rate from `REF_REG_PARAM` by trade date.
- **TRD-BR-034 FINRA TAF** on sells of covered equity: `ceil_cent(qty × 0.000166)`, capped at 8.30 per trade. Bonds: separate per-bond TAF rate in REF (illustrative 0.00089 per bond, cap 1.79).
- **TRD-BR-035 Markup/markdown** (principal capacity): `markup% = (client price − prevailing market price) / PMP × 100`. Retail fixed-income confirms disclose markup in $ and % of PMP (FINRA 2232). Markups > 5% of PMP need a supervisor review flag (FINRA 2121 guideline).
- **TRD-BR-036 Handling fee:** $5.95 per confirm for accounts without e-delivery (FEE parameter), waived for households with AUM ≥ $250,000.
- **TRD-BR-037 Net amount:** buy = principal + AI + commission + handling; sell = principal + AI − commission − SEC − TAF − handling.

### 4.5 Advisor split attribution
- **TRD-BR-040** Split agreement looked up by (account primary rep code, trade date) in ADV (`ADV_SPLIT_AGREEMENT`, effective-dated). If none → 100% to the account's primary advisor.
- **TRD-BR-041** `credit_i = round_half_up(commission × pct_i, 2)` for every leg except the primary; the primary gets `commission − Σ others` (absorbs the residual). Legs must sum to 100.0000%.
- **TRD-BR-042** Zero-commission (wrap) trades produce zero credit legs (fee-based credit comes from FEE billing, ADV-BR-020).
- **TRD-BR-043** Inactive advisor on a leg → that leg is credited to the team pool `T` id for the branch, flagged for ADV review.

### 4.6 Confirms (Rule 10b-10)
- **TRD-BR-050** A confirm is generated by T+1 (before settlement) and contains: trade date and time (time available on request), capacity, security description and CUSIP, qty, price (avg at 4 dp), principal, commission, other charges, AI, net, settle date, and for debt: yield (YTM or yield-to-worst, lower of the two), markup disclosure for retail principal trades, callable warning.
- **TRD-BR-051** Wrap accounts may get statement-in-lieu if the client consented (flag on CLI account). The trade still appears on the next statement.
- **TRD-BR-052** A cancel produces a cancel confirm referencing the original confirm number. A correction produces cancel + new.

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| TRD-EX-1 | GT-001: fills 500@42.15, 450@42.18, 300@42.20 | avg 42.172800; principal 52,716.00; commission 127.72; net 52,843.72; splits 76.63 / 51.09 |
| TRD-EX-2 | Block 900 shares: fills 300@25.01, 350@25.03, 250@25.06 → gross 22,528.50, avg 25.031667 (4 dp 25.0317). Accounts A 400 / B 300 / C 200 → 10,012.68 / 7,509.51 / 5,006.34 = 22,528.53 | residual −0.03 to A → **10,012.65** / 7,509.51 / 5,006.34 |
| TRD-EX-3 | Partial block: ordered 600/500/400, filled 1,000 → 400 / 333.33 / 266.67 → floors 400/333/266 (999); +1 to the largest remainder (.67) | **400 / 333 / 267** |
| TRD-EX-4 | GT-003 sell 800 @ 118.40 | principal 94,720.00; comm 169.72; SEC 2.64; TAF 0.14; net 94,547.50 |
| TRD-EX-5 | TAF cap: sell 60,000 shares × 0.000166 = 9.96 | **8.30** |
| TRD-EX-6 | Bond markup: PMP 99.50, client price 100.25 on $100,000 | markup $750.00 = 0.7538% of PMP; disclosed |
| TRD-EX-7 | GT-002 bond | principal 101,375.00 + AI 1,341.67 + comm 250.00 = 102,966.67; YTM 4.9474% |

## 6. Batch
| Job | Programs | Output |
|---|---|---|
| `JTRDEXLD` | `TRDB1300`, `TRDB1400` | Executions loaded and validated |
| `JTRDAVGP` | `TRDB2100`, `TRDB2200`, `TRDB2300`–`2350`, `TRDB2500` | Trades booked (BK). Checkpoint every 500 trades (GS-30 restart test) |
| `JTRDCONF` | `TRDR4100`–`4130` | Confirm print stream `WCP.TRD.JTRDCONF.CONFPRT` → RPT/Document Service |
| `JTRDXTRC` | `TRDB7100` | Daily `WCTRDREC` image GDG `WCP.TRD.JTRDXTRC.TRADEREC` |
| `JTRDCXLP` | `TRDB6100`, `TRDB6200` | Approved cancels/corrections applied |

## 7. Online
`TR01` trade inquiry, `TR02` execution inquiry, `TR03` allocation review, `TR04` charges inquiry, `TR05` confirm reprint, `TR06` cancel/correct (maker), `TR07` cancel approve (checker), `TR08` error account blotter.

## 8. Interfaces
In: executions MQ `WC.TRD.IN.EXEC`, orders (ORD), schedules (FEE SP), splits (ADV extract), prices/AI (REF SP). Out: trade-record GDG, events `WC.EVT.TRD.TRADE.BOOKED/CONFIRMED/CANCELLED`, confirm print stream, GL posting records (`GLPOSTIN` format) to GLX.

## 9. Java complement
Shadow `CommissionService` and `AllocationService` (BigDecimal re-implementations, compared nightly by REC `JRECSHDW`); confirm PDF rendering in Document Service from the RPT/TRD print stream (rendering only).

## 10. Acceptance
GS-01, GS-06 (allocation residual −0.03), GS-07 (share pro-rata 400/333/267), GS-08 (TAF cap), GS-27 (cancel maker-checker), GS-30 (restart of `JTRDAVGP`).
