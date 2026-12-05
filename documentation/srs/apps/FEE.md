# FEE — Fees & Billing
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
FEE owns **commission schedules, advisory fee schedules, billing calculations (tiered AUM, householding, proration, flows), invoices, fee debiting and refunds, and miscellaneous account fees**. TRD calls FEE for schedule lookup (`FEESP001`). FEE produces fee-based production credit for ADV, deferred revenue for GLX, and fee lines for RPT statements.

## 2. Program families (target 30)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Schedule management | 5 | `FEEO1100` (CICS `FE01`) schedule maintenance (maker-checker), `FEEB1200` schedule validation, `FEEB1300` commission discount/waiver application | §4.1 |
| Advisory billing | 8 | `FEEB2100` billing AUM capture (from PRT), `FEEU2200` tier engine, `FEEB2300` householding, `FEEB2400` proration (new/terminated), `FEEB2500` significant-flow adjustment, `FEEB2600` minimum/cap, `FEEB2700` invoice generation | §4.2–4.4 |
| Collection | 4 | `FEEB3100` fee debit (cash → sweep → liquidation proposal), `FEEB3200` third-party paying account, `FEEB3300` refunds | §4.5 |
| Account fees | 3 | `FEEB4100` IRA custodial fee, `FEEB4200` inactivity fee, `FEEB4300` paper statement fee | §4.6 |
| Stored procedures | 6 | `FEESP001` commission schedule lookup, `FEESP002` fee schedule validate, `FEESP003` fee what-if, `FEESP004` invoice inquiry, `FEESP005` waiver request (maker), `FEESP006` waiver approve (checker) | |
| Extracts | 4 | `FEEB7100` fee production to ADV, `FEEB7200` billing extract to RPT, `FEEB7300` deferred revenue to GLX | |

## 3. Data
**DB2:** `FEE_SCHEDULE` (schedule_id, type COMM/ADVISORY/ACCOUNT, method TIERED/CLIFF/FLAT, min_amt, max_amt, cap_pct, eff dates), `FEE_TIER` (schedule_id, tier_seq, from_amt, to_amt, rate), `FEE_ACCOUNT_SCHED`, `FEE_BILLING_RUN`, `FEE_BILL_DETAIL` (account_no, period, billable_aum, excluded_aum, gross_fee, hh_alloc, proration_factor, flow_adj, min_adj, cap_adj, net_fee), `FEE_INVOICE`, `FEE_WAIVER`, `FEE_REFUND`.
**VSAM (7):** `WCP.FEE.SCHED.KSDS`, `WCP.FEE.TIERS.KSDS`, `WCP.FEE.BILLAUM.KSDS`, `WCP.FEE.INVOICE.KSDS`, `WCP.FEE.HHAGG.KSDS`, `WCP.FEE.WAIVER.KSDS`, `WCP.FEE.BILLHIST.ESDS`.

## 4. Business rules
### 4.1 Commission schedules
- **FEE-BR-001** `EQ-STD-01`: tiered on principal (TRD-BR-030). `EQ-ADV-00`: zero (wrap). `FI-STD-01`: $2.50/bond, min $25. `UST-STD-01`: $1.00/bond, min $25. `MF-A`: front-end load per the fund schedule (breakpoints from REF fund data).
- **FEE-BR-002 Discounts:** an advisor may discount up to 30% without approval; 30–60% needs branch manager approval; > 60% needs regional approval. The discount is stored as `TR-FEE-DISCOUNT-AMT`, and ADV reduces payout on deep discounts (ADV-BR-016).
- **FEE-BR-003 Minimum overrides maximum:** if the minimum > principal × 5%, the commission is capped at 5% of principal (small-trade fairness rule, FINRA 2121 guidance).

### 4.2 Advisory fee calculation
- **FEE-BR-010 Billable AUM** = account value at the prior quarter-end close (PRT `JPRTAUMX`), excluding: assets flagged non-billable (client-held legacy positions, employer stock under a consulting agreement), and cash above the model cash target + 10 pts if the household elects "cash exclusion".
- **FEE-BR-011 Tiered (marginal) method:** `annual = Σ_k min(max(AUM − from_k, 0), to_k − from_k) × rate_k`. Seed schedule `ADV-TIER-A`: first $500,000 at 1.00%; next $500,000 at 0.80%; above $1,000,000 at 0.60%. **Cliff method** (alternative schedule type): the whole AUM is billed at the tier rate reached.
- **FEE-BR-012 Quarterly fee in advance:** `fee_q = round_half_up(annual × days_in_quarter / days_in_year, 2)` (actual/actual).
- **FEE-BR-013 Minimum fee:** $250 per quarter per household. Fee cap: annual fee ≤ 2.50% of AUM.

### 4.3 Householding
- **FEE-BR-020** Household breakpoints: tiers apply to household billable AUM (CLI-BR-041). The household fee is allocated to accounts pro rata by billable AUM: `fee_i = round(hh_fee × AUM_i / hh_AUM, 2)`; the last account (largest AUM … then account no.) takes the remainder.
- **FEE-BR-021** Max 20 accounts per household. Accounts joining mid-quarter join the household from the next quarter (no retroactive rebate).

### 4.4 Proration and flows
- **FEE-BR-030 New account:** billed from the funding date for the remaining days: `annual(AUM at funding) × days_remaining / days_in_year`, where days_remaining counts the funding date through the quarter end inclusive.
- **FEE-BR-031 Termination:** refund of the unearned fee = `fee_q × days_remaining_after_termination / days_in_quarter`.
- **FEE-BR-032 Significant flows** ≥ $100,000 (single or aggregated within 5 business days): adjustment = `(annual(AUM_after) − annual(AUM_before)) × days_remaining / days_in_year`. Positive = additional bill next quarter; negative = credit. Flows < $100,000 are ignored.
- **FEE-BR-033** Market movement never triggers an intra-quarter adjustment.

### 4.5 Collection
- **FEE-BR-040 Debit order:** (1) cash/sweep of the billed account; (2) the designated paying account (same household, written consent); (3) liquidation proposal to PRT (sell from the most overweight asset class, minimise ST gains). An uncollected fee after 30 days → advisor alert; after 60 days → accrual reversal and write-off review.
- **FEE-BR-041** IRA fees may be paid only from the IRA itself (paying from a taxable account could be treated as a contribution; rule simplified: block cross-paying for IRAs).

### 4.6 Account fees
- **FEE-BR-050** IRA custodial fee $50/year, waived when household AUM ≥ $100,000. Paper-statement fee $2/month without e-delivery. Inactivity fee none (avoid dormancy conflicts).

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| FEE-EX-1 | AUM 1,250,000 on `ADV-TIER-A` | annual 5,000 + 4,000 + 1,500 = **10,500.00** (blended 0.84%) |
| FEE-EX-2 | Q2 2026 (Apr 1 – Jun 30 = 91 days, 365-day year) | 10,500 × 91/365 = **2,617.81** |
| FEE-EX-3 | New account funded 2026-05-10 with 1,250,000 (52 days to Jun 30 inclusive) | **1,495.89** |
| FEE-EX-4 | Household of 700,000 + 550,000 = 1,250,000 | household fee 10,500.00 allocated **5,880.00 / 4,620.00**; billed separately they would cost 6,600 + 5,400 = 12,000.00 → household saving **1,500.00** |
| FEE-EX-5 | Withdrawal of 200,000 on 2026-05-15 (47 days remaining incl. 05-15): annual(1,250,000) − annual(1,050,000) = 10,500 − 9,300 = 1,200 | credit **154.52** |
| FEE-EX-6 | Equity trade principal 400.00: schedule min 35.00 > 5% × 400 = 20.00 | commission capped at **20.00** (FEE-BR-003) |

## 6. Batch
`JFEEAUMC` (billing AUM capture at quarter end), `JFEEBILL` (billing run BD+2 of the quarter), `JFEEINVC` (invoices to RPT), `JFEECOLL` (fee debit on the first business day after invoice), `JFEEFLOW` (significant-flow scan, daily), `JFEEDEFR` (deferred revenue file to GLX), `JFEEPROD` (fee-based production to ADV on collection).

## 7. Online
`FE01` schedule maintenance, `FE02` account fee assignment, `FE03` billing inquiry, `FE04` waiver/discount approval, `FE05` refund request, `FE06` household billing view.

## 8. Interfaces
In: AUM (PRT), households (CLI), flows (CSH), schedule assignment (CLI account open via `FEESP002`). Out: invoices (RPT), debits (CSH), production (ADV), `GLPOSTIN` (GLX), events `WC.EVT.FEE.INVOICE.ISSUED`.

## 9. Java complement
Fee proposal calculator in Advisor Workstation (uses `FEESP003` what-if); shadow `AdvisoryFeeService` compared each billing run.

## 10. Acceptance
GS-42 Q2 fee 2,617.81; GS-43 proration 1,495.89; GS-44 household saving 1,500.00 and allocation 5,880.00/4,620.00; GS-45 flow credit 154.52.
