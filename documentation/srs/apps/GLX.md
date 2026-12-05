# GLX — General Ledger
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
GLX owns the **chart of accounts, posting templates, the posting engine, journals, balances by period and cost centre, accruals and reversals, subledger-to-GL proofs, period close and the trial balance**. All subledgers (TRD, STL, CPA, CSH, FEE, ADV, CUS) send balanced posting requests in the `GLPOSTIN` format. GLX fills in the GLX section of `WCTRDREC` for trade-driven journals.

## 2. Program families (target 38)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Posting interface | 6 | `GLXB1100` `GLPOSTIN` intake and validation, `GLXB1200` template resolution, `GLXB1300` cost-centre derivation | §4.2 |
| Posting engine | 6 | `GLXB2000` posting engine, `GLXB2100` balance update, `GLXB2200` suspense handling, `GLXB2300` back-dated/prior-period posting | §4.3 |
| Accruals and deferrals | 5 | `GLXB3100` accrual generator, `GLXB3200` auto-reversal, `GLXB3300` deferred revenue amortisation (advisory fees) | §4.4 |
| Subledger proofs | 6 | `GLXB4100` customer subledger proof (CSH ↔ 1200/2200), `GLXB4200` fails proof (STL ↔ 1220/2220), `GLXB4300` advisor comp proof (ADV ↔ 2400), `GLXB4400` fee proof (FEE ↔ 4100/2500), `GLXB4500` reserve account proof | §4.5 |
| Period close | 6 | `GLXB5100` close calendar driver, `GLXB5200` period lock, `GLXB5300` trial balance, `GLXB5400` year-end close to retained earnings, `GLXB5500` reopen (maker-checker) | §4.6 |
| Stored procedures | 6 | `GLXSP001` account inquiry, `GLXSP002` journal inquiry, `GLXSP003` manual journal (maker), `GLXSP004` manual journal approve (checker), `GLXSP005` trial balance, `GLXSP006` period status | |
| Reports | 3 | `GLXR7100` trial balance, `GLXR7200` journal register, `GLXR7300` suspense aging | |

## 3. Chart of accounts (seed, account `nnnn-cc`, cc = sub-account)
| Account | Name | Type | Normal | Control (subledger-only) |
|---|---|---|---|---|
| 1000-00 | Cash – operating bank | A | Dr | |
| 1010-00 | Cash – special reserve bank account (15c3-3) | A | Dr | |
| 1100-00 | Dividends and interest receivable | A | Dr | CPA |
| 1200-00 | Receivable from customers (incl. margin debits) | A | Dr | CSH |
| 1210-00 | Receivable from clearing organisation (NSCC) | A | Dr | STL |
| 1215-00 | Receivable from broker-dealers | A | Dr | STL |
| 1220-00 | Fails to deliver | A | Dr | STL |
| 1250-00 | Advisory fees receivable | A | Dr | FEE |
| 1270-00 | Receivable from advisors (clawbacks, forgivable notes) | A | Dr | ADV |
| 1300-00 | Securities owned – firm inventory | A | Dr | |
| 1400-00 | Deposits with clearing organisations | A | Dr | |
| 2200-00 | Payable to customers (free credits) | L | Cr | CSH |
| 2210-00 | Payable to clearing organisation (NSCC) | L | Cr | STL |
| 2215-00 | Payable to broker-dealers | L | Cr | STL |
| 2220-00 | Fails to receive | L | Cr | STL |
| 2300-00 | SEC Section 31 fees payable | L | Cr | TRD |
| 2310-00 | FINRA TAF payable | L | Cr | TRD |
| 2320-00 | Tax withheld payable | L | Cr | CPA/CSH |
| 2400-00 | Accrued advisor compensation | L | Cr | ADV |
| 2500-00 | Deferred advisory fee revenue | L | Cr | FEE |
| 2600-00 | Securities sold, not yet purchased | L | Cr | |
| 2900-00 | Suspense | L | Cr | |
| 3000-00 | Retained earnings | E | Cr | |
| 4000-00 | Commission revenue | R | Cr | TRD |
| 4100-00 | Advisory fee revenue | R | Cr | FEE |
| 4200-00 | Margin interest income | R | Cr | CSH |
| 4210-00 | Sweep program revenue | R | Cr | CSH |
| 4300-00 | Other fee revenue | R | Cr | |
| 5000-00 | Advisor compensation expense | X | Dr | ADV |
| 5100-00 | Interest expense on customer credits | X | Dr | CSH |
| 5900-00 | Trading error losses | X | Dr | |
| 5910-00 | Regulatory fees borne by firm | X | Dr | |
| 6000-00 | Clearing and exchange fees | X | Dr | |

### 3.1 Tables, files and copybooks
**DB2:** `GLX_ACCOUNT` (account, name, type, normal_bal, control_app, status, cc_required), `GLX_COST_CENTRE`, `GLX_TEMPLATE`, `GLX_TEMPLATE_LINE` (template_id, seq, account, drcr, amount_field, cc_rule), `GLX_JOURNAL` (journal_id, batch_id, posting_date, orig_date, source_app, source_ref, run_id, status), `GLX_JOURNAL_LINE`, `GLX_BALANCE` (account, cc, period, opening, dr_total, cr_total, closing), `GLX_PERIOD` (period, status OPEN/SOFT/HARD, lock_ts), `GLX_ACCRUAL`, `GLX_SUSPENSE`, `GLX_PROOF_RESULT`.
**VSAM (7):** `WCP.GLX.COA.KSDS`, `WCP.GLX.TEMPLATE.KSDS`, `WCP.GLX.BALANCE.KSDS` (account+cc+period), `WCP.GLX.PERIOD.KSDS`, `WCP.GLX.SUSPENSE.KSDS`, `WCP.GLX.ACCRUAL.KSDS`, `WCP.GLX.JRNLHIST.ESDS`.
**Copybooks:** `GLXCPOST` (`GLPOSTIN` 250-byte posting request: source app, event type, product, capacity, account type, amounts by role PRINCIPAL/AI/COMM/SEC/TAF/NET/OTHER, cost centre, trade ID, business date, run ID), `GLXCJRNL`, `GLXCBAL`, `GLXCTPL`.

## 4. Business rules
### 4.1 Posting templates (examples)
| Template | Event | Lines |
|---|---|---|
| `TPL-EQ-BUY-AGY` | Equity buy, agency, TD | Dr 1200 net; Cr 2210 principal; Cr 4000 commission; Cr 4300 handling |
| `TPL-EQ-SELL-AGY` | Equity sell, agency, TD | Dr 1210 principal; Cr 2200 net; Cr 4000 comm; Cr 2300 SEC; Cr 2310 TAF |
| `TPL-STL-CNS-BUY` | Buy settles | Dr 2210 / Cr 1000 principal; Dr 1000 / Cr 1200 client net (via CSH) |
| `TPL-STL-FAIL` | FTD at S | Dr 1220 / Cr 1210 |
| `TPL-TRD-CXL-ERR` | Cancel to error account | Mirror of the customer side + Dr 5910 fees borne / Cr 2600 |
| `TPL-FI-BUY-AGY` | Bond buy | Dr 1200 net; Cr 2215 principal + AI; Cr 4000 |
| `TPL-CA-DIV-CASH` | Cash dividend | Record: Dr 1100 / Cr 2200 net and Cr 2320 withholding; pay: Dr 1000 / Cr 1100 |
| `TPL-FEE-BILL-ADV` | Quarterly fee billed in advance | Dr 1250 / Cr 2500; collection Dr 1200 / Cr 1250; recognition Dr 2500 / Cr 4100 monthly |
| `TPL-ADV-ACCR` | Payout accrual | Dr 5000 / Cr 2400; payment Dr 2400 / Cr 1000 |
| `TPL-CSH-SWEEP-INT` | Sweep interest credit (paid by the program bank) | Dr 1000 / Cr 2200 |
| `TPL-CSH-MGN-INT` | Margin interest charge | Dr 1200 / Cr 4200 |

### 4.2 Interface validation
- **GLX-BR-001** Every `GLPOSTIN` batch must balance (Σ Dr = Σ Cr to the cent) and carry a `WCFILHDR` trailer with a matching count and hash. An unbalanced batch is rejected whole (no partial posting), and the source job gets return code 8.
- **GLX-BR-002** The account must exist, be OPEN and postable, and the cost centre must be valid for the account (branch-level for revenue/expense, `000000` for balance-sheet control accounts).
- **GLX-BR-003** Control accounts (column above) accept postings only from their owning subledger's template. A manual journal to a control account is rejected.
- **GLX-BR-004** Template resolution: (event type, product, capacity, account type) → template ID. No template → lines go to 2900-00 Suspense with reason `NO-TPL`. Suspense > 2 business days → escalation. Suspense must be zero at month-end close (GLX-BR-030).

### 4.3 Posting engine
- **GLX-BR-010** The posting date = business date of the event (TD for trade events, S for settlement events, record/pay date for CA).
- **GLX-BR-011** Posting into a closed period is not allowed. Late events post on the current open date with `orig_date` kept, and the prior-period variance report flags them.
- **GLX-BR-012** Journal IDs `J` + YYMMDD + app + 5-digit seq (for example `J260316TRD00041`). Lines are immutable. Corrections are reversing journals referencing the original.
- **GLX-BR-013** Commit every 500 journal batches. Restart repositions on the last committed batch ID. A batch is never half-posted (GS-30 class test).

### 4.4 Accruals and deferrals
- **GLX-BR-020** Month-end accruals (advisor comp, margin interest, sweep interest, clearing fees) are posted on the last business day and auto-reversed on the first business day of the next month.
- **GLX-BR-021 Deferred advisory revenue:** fees billed in advance are credited to 2500-00 and recognised **daily** (actual days in the billing period); the monthly recognition posting = fee × days in month / days in period; the last month takes the remainder.

### 4.5 Subledger proofs
- **GLX-BR-025** Daily: Σ CSH client debit balances = GL 1200-00; Σ client credit balances = GL 2200-00; Σ STL open FTD = 1220-00; Σ ADV accrued unpaid = 2400-00; Σ FEE unbilled deferred = 2500-00. A difference > 0.00 → REC break category `GL-SUBL`.

### 4.6 Period close
- **GLX-BR-030 Close checklist (BD = business day):** BD−1 pre-close accrual run; BD0 (month end) all streams complete, suspense = 0, all proofs zero; BD+1 accruals posted, reversals scheduled, soft close; BD+2 adjusting entries (maker-checker, Controller), hard close (period lock); BD+3 reporting (RPT financial statements, FOCUS-style extract).
- **GLX-BR-031** Year end: revenue and expense accounts are closed to 3000-00. Period 13 (adjustments) stays open for 10 business days for audit adjustments.
- **GLX-BR-032** Trial balance: Σ Dr balances = Σ Cr balances for every period and cost centre (GS-47).

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| GLX-EX-1 | GT-001 journals (volume 01 §6.1) | TD batch Dr 52,843.72 = Cr 52,843.72; SD batch Dr 105,559.72 = Cr 105,559.72; cash +127.72 |
| GLX-EX-2 | GT-003 cancel and buy-in | 5900-00 560.00 + 5910-00 2.78 = **562.78** loss; 1220/2600/2210 zero after 2026-03-20 |
| GLX-EX-3 | Q2 advisory fee 2,617.81 billed 2026-04-01 (91-day period) | April 30/91 = **863.01**; May 31/91 = **891.78**; June remainder **863.02** |
| GLX-EX-4 | Advisor accrual for GT-001 at 2026-03-31 | Dr 5000 48.53 / Cr 2400 48.53; reversed 2026-04-01, actual payout posted on the pay date |

## 6. Batch
`JGLXPOST` (intake + posting, runs after each subledger stream, at least 4 times a night), `JGLXACCR` (month-end accruals), `JGLXREVR` (auto-reversals BD+1), `JGLXPROF` (subledger proofs), `JGLXTBAL` (trial balance), `JGLXCLOS` (period close/lock), `JGLXYEND` (year-end).

## 7. Online
`GL01` account inquiry, `GL02` journal inquiry, `GL03` manual journal (maker), `GL04` approval (checker; Controller for > $100,000), `GL05` period control, `GL06` suspense worklist.

## 8. Interfaces
In: `GLPOSTIN` from TRD, STL, CPA, CSH, FEE, ADV, CUS. Out: balances extract to RPT (financial statements, regulatory extracts), REC (GL vs subledger), events `WC.EVT.GLX.PERIOD.CLOSED`.

## 9. Java complement
Operations Console close-checklist dashboard (reads `GLXSP006`); manual journal request UI → `GLXSP003`/`GLXSP004`.

## 10. Acceptance
GS-47 trial balance zero after 20 days; GS-48 month-end close checklist executes; GT-001/003 journal assertions.
