# ADV — Advisor Compensation & Attribution
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
ADV owns the **advisor master** (advisors, rep codes, registrations, branches, teams), **split agreements**, **production credit**, **trailing-12 production**, **payout grids**, **payout calculation**, **adjustments (discount haircuts, small-ticket, clawbacks)**, **deferred compensation**, **forgivable notes**, **succession (sunset) agreements** and the **monthly payout run**. The Java **Advisor Management Service** is the UI and workflow (onboarding an advisor, team changes, split agreement approval). It calls `ADVSP001`–`ADVSP006`, and ADV validates and stores everything. ADV has the same depth as the other applications (owner decision).

## 2. Program families (target 36)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Advisor master (online + SP) | 6 | `ADVO0100` (CICS `AD01`) advisor inquiry, `ADVO0200` team maint, `ADVO0300` split agreement maint, `ADVO0400` grid maint | §4.1 |
| Stored procedures | 6 | `ADVSP001` create advisor, `ADVSP002` update registrations, `ADVSP003` team/rep code maint, `ADVSP004` split agreement submit, `ADVSP005` advisor active check, `ADVSP006` payout statement inquiry | Java entry points |
| Production credit | 6 | `ADVB1100` commission credit load (TRD), `ADVB1200` fee-based credit load (FEE), `ADVB1300` trail credit, `ADVB1400` production adjustments, `ADVB1500` T12 roll | §4.2 |
| Payout engine | 7 | `ADVB3000` monthly payout calc, `ADVU3100` grid lookup, `ADVU3200` tier crossing, `ADVU3300` discount/small-ticket haircut, `ADVU3400` fee-based platform charge, `ADVB3500` bonus calc | §4.3–4.4 |
| Clawbacks and receivables | 4 | `ADVB4100` clawback generator (same-period and cross-period), `ADVB4200` advisor receivable, `ADVB4300` fee-refund clawback | §4.5 |
| Deferred comp, notes, succession | 4 | `ADVB5100` deferral and vesting, `ADVB5200` forgivable note amortisation, `ADVB5300` sunset split | §4.6 |
| Extracts / statements | 3 | `ADVB7100` payout file to payroll (simulated), `ADVR7200` payout statement, `ADVB7300` GL accrual `GLPOSTIN` | |

## 3. Data
**DB2:** `ADV_ADVISOR` (advisor_id, name, crd_no synthetic, status, hire_date, term_date, branch, registrations S7/S65/S66, states), `ADV_REP_CODE`, `ADV_TEAM`, `ADV_TEAM_MEMBER`, `ADV_SPLIT_AGREEMENT` (agreement_id, rep_code, eff_from, eff_to, legs), `ADV_SPLIT_LEG` (advisor_id, role, pct), `ADV_PRODUCTION` (advisor_id, date, source COMM/FEE/TRAIL, trade_id/invoice_id, credit), `ADV_T12`, `ADV_GRID`, `ADV_GRID_TIER`, `ADV_PAYOUT` (advisor_id, period, gross_prod, adjusted_prod, payout, deferred, clawbacks, net), `ADV_CLAWBACK`, `ADV_DEFERRED`, `ADV_NOTE`, `ADV_SUNSET`.
**VSAM (8):** `WCP.ADV.ADVMAST.KSDS`, `WCP.ADV.REPCODE.KSDS`, `WCP.ADV.SPLITAGR.KSDS`, `WCP.ADV.PRODDLY.KSDS`, `WCP.ADV.T12.KSDS`, `WCP.ADV.GRID.KSDS`, `WCP.ADV.PAYOUT.KSDS`, `WCP.ADV.PAYHIST.ESDS`.

## 4. Business rules
### 4.1 Advisor master and splits
- **ADV-BR-001** Advisor ID = `ADV` + 5 digits. An advisor is ACTIVE only with a valid registration for the business (S7 for commission business; S65/S66 for advisory) and a state licence for the client's residence state (checked by `ADVSP005` when CLI opens an account and when ORD accepts a solicited order).
- **ADV-BR-002** A split agreement is effective-dated, has 2–4 legs summing to exactly 100.0000%, exactly one primary leg, and needs approval by both (all) advisors plus the branch manager (Java workflow → `ADVSP004`).
- **ADV-BR-003** Agreement changes take effect prospectively from the next business date. Retroactive changes need Compliance + Finance approval and generate re-attribution adjustments (§4.5).
- **ADV-BR-004** Team rep codes credit a team pool, which is distributed to members by the team's internal percentages at month end.

### 4.2 Production credit
- **ADV-BR-010** Commission credit = TRD split credit (TRD-BR-041) on the trade date. Wrap trades have zero credit.
- **ADV-BR-011** Fee-based credit = collected advisory fee (FEE, on collection, not on billing), allocated by the account's split agreement.
- **ADV-BR-012** Trails (12b-1, illustrative) credited on receipt.
- **ADV-BR-013 T12** = Σ production credit for the 12 completed months before the payout month (the current month excluded). New advisors in their first 12 months use an annualised figure: `T12 = Σ months × 12 / months_since_hire`, minimum 3 months of history, else the guarantee grid (§4.6).
- **ADV-BR-016 Deep-discount haircut:** on trades with a discount > 30% of the schedule commission, the payout rate on that trade is reduced by 5 percentage points.
- **ADV-BR-017 Small-ticket rule:** trades with commission < $50 credit 100% to production (T12), but pay at a 20% flat rate rather than the grid rate. (GT-001's commission is 127.72, so it is not affected.)

### 4.3 Payout grid
- **ADV-BR-020 Grid `GRID-2026`** (by T12): < $250,000 → 30%; $250,000–$499,999 → 35%; $500,000–$999,999 → 40%; ≥ $1,000,000 → 45%. Fee-based production uses the same grid after the platform charge (ADV-BR-024).
- **ADV-BR-021** The rate for the month = grid rate for T12 at the start of the month.
- **ADV-BR-022 Tier crossing within the month (incremental, non-retroactive):** if `T12_start + cumulative month production` crosses a threshold, production above the threshold pays at the higher rate for the rest of the month. Earlier production in the month is not re-rated.
- **ADV-BR-023 Leg rounding:** `payout_leg = round_half_up(credit_leg × rate, 2)` per trade leg, summed for the month. (GT-001: 30.65 + 17.88.)
- **ADV-BR-024 Fee-based platform charge:** `platform = AUM × 0.05% × days/365` deducted from fee credit before the grid applies.

### 4.4 Bonuses
- **ADV-BR-030 Growth bonus:** net new assets in the calendar year ≥ $5,000,000 → 1.00% of T12 production at year end; ≥ $10,000,000 → 2.00%.
- **ADV-BR-031 Length-of-service bonus:** ≥ 10 years → +1 percentage point on the grid (capped at 46%).

### 4.5 Clawbacks and adjustments
- **ADV-BR-040 Cancellation clawback:** a cancelled trade generates a negative production leg for the same advisors and percentages. Same period → it nets within the month. Cross-period (the original was already paid) → it is deducted from the next payout at **the rate originally paid**.
- **ADV-BR-041** If net payout would go negative, the payout is zero and the shortfall becomes an advisor receivable (GL 1270-00), recovered over at most 3 months.
- **ADV-BR-042 Fee-refund clawback:** an advisory fee refund on termination (FEE-BR-031) claws back the advisor's payout on the refunded amount at the original rate.
- **ADV-BR-043 Re-attribution** after a retroactive split change: move credit between advisors with offsetting legs; T12 is recomputed for future months only.
- **ADV-BR-044 Error trades** (house/error account) have no credit. Losses in error accounts caused by an advisor may be charged back up to $500 per incident (Compliance decision flag).

### 4.6 Deferred compensation, notes, succession
- **ADV-BR-050 Deferral:** 10% of monthly payout above $20,000 is deferred into the deferred-comp plan, vesting 3 years cliff from the end of the plan year. Unvested balances are forfeited on voluntary termination.
- **ADV-BR-051 Forgivable note** (recruiting): principal forgiven monthly in equal parts over the term (taxable comp in that month). On termination, the unforgiven balance is due (advisor receivable).
- **ADV-BR-052 Sunset (retiring advisor) agreement:** for transitioned accounts, the retiring advisor receives 50% of the successor's payout on those accounts in year 1, 30% in year 2, 15% in year 3; the successor receives the rest.
- **ADV-BR-053 Guarantee grid** for new hires (first 12 months): minimum 40% payout rate regardless of T12.

### 4.7 Payout run and posting
- **ADV-BR-060** Monthly run on BD+3 after month end (`JADVPAYC`); accrual posted at month end (GLX-BR-020) from daily production. Payment on the 15th (or the next business day).
- **ADV-BR-061** Payout statement per advisor: production by source, adjustments, grid rate(s), clawbacks, deferrals, note forgiveness, net pay. Footing check: `Σ trade legs payout + fee payout + bonuses − clawbacks − deferral = net`.

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| ADV-EX-1 | GT-001 commission 127.72 split 60/40 | credits 76.63 / 51.09; ADV10001 T12 720,000 → 40% → **30.65**; ADV10002 T12 310,000 → 35% → **17.88** |
| ADV-EX-2 | GT-002 commission 250.00, ADV10002 100% | payout **87.50** |
| ADV-EX-3 | ADV10001 March production 61,250.00 at 40% | payout **24,500.00**; deferral 10% × (24,500 − 20,000) = **450.00** |
| ADV-EX-4 | Tier crossing: T12 at start 492,000; month production 20,000 → first 8,000 at 35%, next 12,000 at 40% | 2,800 + 4,800 = **7,600.00** |
| ADV-EX-5 | Fee-based: Q2 fee 2,617.81 collected; platform 1,250,000 × 0.05% × 91/365 = 155.82; net 2,461.99 × 40% | **984.80** |
| ADV-EX-6 | GT-003 same-period clawback (cancel 2026-03-18) | accrual 67.89 and clawback −67.89 → net **0.00** |
| ADV-EX-7 | Cross-period variant: GT-003 cancelled on 2026-04-02 after March was paid | April payout reduced by **67.89** (at the 40% originally paid) |
| ADV-EX-8 | Forgivable note 120,000 over 60 months | **2,000.00** forgiven per month; advisor leaves after 22 months → **76,000.00** receivable |
| ADV-EX-9 | Sunset: successor payout on transitioned accounts 12,000.00 in year 1 | retiring advisor **6,000.00**, successor **6,000.00** |

## 6. Batch
`JADVPRDL` (daily production load after `JTRDAVGP` and `JFEEPROD`), `JADVT12R` (T12 roll on BD+1), `JADVACCR` (month-end accrual → GLX), `JADVPAYC` (payout calculation BD+3), `JADVCLAW` (clawbacks), `JADVDEFC` (deferrals/vesting), `JADVNOTE` (note forgiveness), `JADVPAYF` (payroll file + statements), `JADVBKUP`.

## 7. Online
`AD01` advisor inquiry, `AD02` rep code/team maintenance, `AD03` split agreement maintenance, `AD04` grid maintenance (Finance, maker-checker), `AD05` production inquiry, `AD06` payout statement, `AD07` adjustment entry (maker), `AD08` adjustment approval (checker).

## 8. Interfaces
In: TRD split credits (trade record), FEE collected fees, CLI account-advisor assignments, Java Advisor Management requests (SP). Out: split agreements extract to TRD (`WCP.ADV.JADVSPLX.SPLITOUT`), payout file (payroll), `GLPOSTIN`, production MIS to RPT, events `WC.EVT.ADV.PAYOUT.CALCULATED`.

## 9. Java complement
Advisor Management Service: advisor onboarding workflow (licence document capture, approval chain), team/split agreement approval with e-sign, payout statement viewer. Shadow `PayoutGridService` compared monthly (zero tolerance).

## 10. Acceptance
AC-16: GT-001 payouts 30.65/17.88; GS-26 clawback −67.89; GS-51 tier crossing 7,600.00; ADV-EX-5 984.80.
