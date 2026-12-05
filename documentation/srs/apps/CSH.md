# CSH — Cash Management
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
CSH owns **client cash balances by bucket (cash, margin, short, sweep), cash movements, the sweep program, margin debit balances and margin interest, money movement (ACH, wires, checks, journals) and free-credit interest**. It fills in the CSH section of `WCTRDREC`. RSK computes margin *requirements*; CSH carries the *debit balance* and charges interest.

## 2. Program families (target 34)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Cash ledger | 6 | `CSHB2100` TD cash projection, `CSHB2200` settlement cash apply, `CSHB2300` balance roll, `CSHU2400` bucket allocator | §4.1 |
| Sweep | 5 | `CSHB3100` sweep investment/redemption, `CSHB3200` sweep interest accrual, `CSHB3300` monthly sweep interest posting, `CSHB3400` bank allocation (FDIC limit) | §4.2 |
| Margin debit and interest | 4 | `CSHB4100` margin debit roll, `CSHB4200` margin interest accrual, `CSHB4300` month-end interest charge | §4.3 |
| Money movement | 8 | `CSHO5100` (CICS `CS01`) wire entry, `CSHB5200` ACH batch, `CSHB5300` check issue, `CSHB5400` journal between accounts, `CSHB5500` withdrawal limit checks, `CSHB5600` OFAC re-screen of beneficiaries | §4.4 |
| Stored procedures | 6 | `CSHSP001` balances, `CSHSP002` available to withdraw, `CSHSP003` wire request (maker), `CSHSP004` CA cash posting, `CSHSP005` wire approve (checker), `CSHSP006` cash activity | |
| Reports/extracts | 5 | `CSHB7100` cash extract to REC/RPT, `CSHR7200` large-movement report, `CSHB7300` 15c3-3 free-credit file to GLX | |

## 3. Data
**DB2:** `CSH_BALANCE` (account_no, bus_date, cash_bal, margin_bal, short_bal, sweep_bal, pending_credit, pending_debit), `CSH_MOVEMENT` (move_id, account_no, type, amount, value_date, source_app, source_ref, status), `CSH_SWEEP_POSITION`, `CSH_SWEEP_RATE_TIER`, `CSH_INT_ACCRUAL` (account_no, date, balance, rate, accrual 6 dp), `CSH_WIRE_REQ` (maker, checker, callback_done), `CSH_ACH_BATCH`, `CSH_BANK_ALLOC`.
**VSAM (7):** `WCP.CSH.BALMAST.KSDS`, `WCP.CSH.MOVES.KSDS`, `WCP.CSH.SWEEP.KSDS`, `WCP.CSH.ACCRUAL.KSDS`, `WCP.CSH.WIRES.KSDS`, `WCP.CSH.RATETIER.KSDS`, `WCP.CSH.CASHHIST.ESDS`.

## 4. Business rules
### 4.1 Cash ledger
- **CSH-BR-001** Movements post with a value date. Trade-related movements value-date = settlement date. Available balance = settled cash + sweep − pending debits (open buys settling) + nothing for pending credits (unsettled sale proceeds are not withdrawable).
- **CSH-BR-002** Bucket allocation for margin accounts: a buy of marginable securities debits the margin bucket (type 2) unless the cash bucket (type 1) has a credit balance. Non-marginable securities always settle in type 1.
- **CSH-BR-003** Every movement must carry a source application and reference (trade ID, CA event, fee invoice, wire ID). Unreferenced movements are rejected.

### 4.2 Sweep program
- **CSH-BR-010 Auto-sweep:** at EOD, free credit above the $0 buffer is swept into the sweep vehicle (bank deposit program). Debits are funded by redeeming sweep **before** creating a margin debit.
- **CSH-BR-011 Tiered rate by balance** (illustrative `CSH_SWEEP_RATE_TIER`): < $100,000 0.45%; $100,000–$499,999.99 1.50%; ≥ $500,000 3.00% annual. The whole balance earns the tier rate (non-blended tiering).
- **CSH-BR-012 Daily accrual:** `accrual_d = balance_d × rate_d / 365` (Actual/365, 366 in leap years), kept at 6 dp, summed for the month and **rounded once** at month end (half-up) and credited on the first business day of the next month.
- **CSH-BR-013 FDIC allocation:** sweep balances are spread across program banks up to $246,000 per bank per ownership category (buffer below $250,000). Excess goes to the overflow money-market fund (not FDIC insured, disclosed).

### 4.3 Margin debit and interest
- **CSH-BR-020** Margin interest rate = base rate (REF `WC_BASE_RATE`) + spread by debit tier: < $25,000 +2.00%; $25,000–$99,999 +0.75%; $100,000–$499,999 +0.25%; ≥ $500,000 −0.50%.
- **CSH-BR-021** Daily accrual on the settled debit: `debit × rate / 360` (Actual/360), charged monthly to the margin bucket (interest compounds monthly).
- **CSH-BR-022** Short-sale proceeds are held in the short bucket (type 3) and marked to market daily (RSK); they are never available to withdraw.

### 4.4 Money movement controls
- **CSH-BR-030** Withdrawals ≤ available-to-withdraw = min(cash available, margin excess-based withdrawal from RSK `RSKSP002`). Restrictions `RST-CIP`, `RST-OFAC`, `RST-LEGAL` block withdrawals.
- **CSH-BR-031** Wires: maker-checker for all; amounts > $50,000 or to a new beneficiary (< 10 days) need a call-back confirmation flag; > $1,000,000 needs a second checker (Treasury Ops manager).
- **CSH-BR-032** Third-party wires need a signed LOA reference and an AML review if the client's AML rating is HIGH.
- **CSH-BR-033** ACH: NACHA cut-offs (simulated 14:00 ET for same day); returns (R01 NSF etc.) reverse the deposit and put a 10-day hold on the account's ACH deposits.
- **CSH-BR-034** Cash journals between accounts: same owner → auto-approved; different owners → LOA + maker-checker; to/from an IRA → contribution/distribution codes with IRS limits (contribution limit from REF parameters).

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| CSH-EX-1 | GT-001 settlement 2026-03-17: sweep 60,000.00 redeemed 52,843.72 | balance **7,156.28** |
| CSH-EX-2 | March 2026 sweep interest, account AC00004417: 60,000.00 × 0.45% × 16/365 + 7,156.28 × 0.45% × 15/365 = 11.835616 + 1.323421 | **13.16** credited 2026-04-01 (unrounded 13.159038) |
| CSH-EX-3 | Margin interest on 50,000.00 debit, base 8.25% + 0.75% = 9.00%, 31 days, Act/360 | **387.50** |
| CSH-EX-4 | Wire $75,000 to a beneficiary added 4 days ago | maker + checker + call-back required |
| CSH-EX-5 | GT-003 cancel | the pending credit 94,547.50 is reversed; available cash unchanged |

## 6. Batch
`JCSHPROJ` (TD projection after booking), `JCSHSETL` (settlement cash after `JSTLSETL`), `JCSHSWEP` (EOD sweep 20:30 ET), `JCSHACCR` (daily interest accruals), `JCSHMINT` (month-end sweep credit and margin interest charge), `JCSHACHB` (ACH batches), `JCSHXTRC` (cash extract `WCP.CSH.JCSHXTRC.CASHOUT`).

## 7. Online
`CS01` wire entry, `CS02` wire approval, `CS03` balance inquiry, `CS04` journal entry, `CS05` ACH return handling, `CS06` sweep inquiry, `CS07` interest inquiry, `CS08` check request.

## 8. Interfaces
In: settled trades (STL), CA cash (CPA), fee invoices (FEE), margin requirement/excess (RSK). Out: cash extract to REC/RPT/RSK, `GLPOSTIN`, events `WC.EVT.CSH.CASH.MOVED`, ACH/wire files (simulated bank).

## 9. Java complement
Money-movement request UI (client/advisor) → `CSHSP003` (maker) and Operations approval → `CSHSP005` (checker). Shadow `SweepInterestService` compared monthly.

## 10. Acceptance
GS-24 sweep interest 13.16; GS-25 margin interest 387.50; GS-31 wire maker-checker enforcement (same user rejected).
