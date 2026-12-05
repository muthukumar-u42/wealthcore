# STL — Settlement & Clearing
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
STL owns **settlement dating, settlement instructions, CNS/DTC/Fed interaction (simulated), settlement status, fails, Reg SHO close-out, buy-ins, and ACATS transfers**. It fills in the STL section of `WCTRDREC`. CUS owns *where* securities are held; STL owns *the obligation to move them*.

## 2. Program families (target 44)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Instruction generation | 6 | `STLB1100` instruction builder, `STLB1200` SSI enrichment, `STLB1300` CNS vs trade-for-trade router | §4.1–4.2 |
| CNS processing | 6 | `STLB2100` CNS projection, `STLB2200` netting, `STLB2300` CNS settlement file match, `STLB2400` money settlement | §4.3 |
| DTC / DVP / Fed | 5 | `STLB2500` DTC DVP instructions, `STLB2600` institutional affirmation (DTC ID simulated), `STLB2700` Fedwire securities (Treasuries) | |
| Settlement and status | 5 | `STLB3100` settlement apply, `STLB3200` partial settlement, `STLB3300` settlement confirmation events | |
| Fails management | 8 | `STLB5100` fail detection, `STLB5200` fail aging, `STLB5300` Reg SHO 204 close-out calendar, `STLB5400` buy-in execution request, `STLB5500` Treasury fails charge, `STLB5600` fail notification | §4.4–4.5 |
| ACATS | 5 | `STLB6100` incoming transfer validation, `STLB6200` outgoing transfer, `STLB6300` residual sweep, `STLO6400` (CICS `ST04`) transfer review | §4.6 |
| Stored procedures | 6 | `STLSP001` settlement status, `STLSP002` fail list, `STLSP003` SSI validate, `STLSP004` ACATS initiate, `STLSP005` projected settlement cash, `STLSP006` close-out due list | |
| Reports | 3 | `STLR7100` fails aging report, `STLR7200` close-out compliance report, `STLR7300` settlement projection | |

## 3. Data
**DB2:** `STL_INSTRUCTION`, `STL_SETTLEMENT`, `STL_FAIL` (instr_id, side FTD/FTR, qty, amount, fail_date, age, reason, closeout_deadline, status), `STL_CNS_POSITION` (security_id, date, net_qty, net_money), `STL_SSI` (copy from CLI for institutional), `STL_BUYIN`, `STL_ACATS_REQ`, `STL_FAIL_CHARGE`.
**VSAM (7):** `WCP.STL.INSTR.KSDS`, `WCP.STL.FAILS.KSDS`, `WCP.STL.CNSPROJ.KSDS`, `WCP.STL.SSI.KSDS`, `WCP.STL.ACATS.KSDS`, `WCP.STL.CLOSEOUT.KSDS`, `WCP.STL.STLHIST.ESDS`.

## 4. Business rules
### 4.1 Settlement date
- **STL-BR-001** Regular way: `S = ADD-BUS-DAYS(T, 1)` (REF-BR-011) for equities, corporate/municipal bonds, ETFs, mutual funds (fund-specific override up to T+2). Treasuries: T+1 default; T+0 allowed when `settle_type = CASH`.
- **STL-BR-002** Special settlement (seller's option, cash) needs an explicit settle date ≥ T, ≤ T+60 business days, and is never CNS-eligible.
- **STL-BR-003** As-of trades with S < current business date settle on the next settlement cycle and are flagged late. Interest claims are computed for bonds (`claim = AI difference`).

### 4.2 Method routing
- **STL-BR-010** CNS if: equity/ETF, DTC-eligible, NSCC CNS-eligible flag in REF, regular-way. Else DTC trade-for-trade DVP/RVP (bonds, institutional), FED for Treasuries, BOOK for internal transfers between two WealthCore accounts (no street movement).
- **STL-BR-011** Institutional DVP needs an affirmed confirm by 21:00 ET on T (T+1 affirmation cut-off, simulated). Unaffirmed → instruction held, status PE-UNAFF, alert.
- **STL-BR-012** SSI selection: account-specific > client-default > firm-default for asset class. An SSI changed in the last 10 business days needs call-back verification (fraud control, maker-checker).

### 4.3 CNS netting
- **STL-BR-020** Per security and settle date: `net = Σ buys − Σ sells` across all client, house and error-account trades routed CNS. Net > 0 → receive from NSCC; < 0 → deliver to NSCC. Money net = Σ sell net money − Σ buy net money at contract values.
- **STL-BR-021** NSCC marks open CNS positions to market daily (simulated). The mark-to-market money = `net_qty × (today close − prior close)`, posted to GL 1210/2210 adjustments.
- **STL-BR-022** CNS long allocation: when NSCC delivers less than the net receive, the receipts are allocated to client buys by **oldest settle date first, then by account priority** (cash accounts before margin; margin accounts get securities only to the extent they are fully paid, which is linked to CUS segregation).

### 4.4 Fails
- **STL-BR-030** A fail is any instruction not settled at end of day S. FTD = firm owes securities; FTR = firm is owed securities. Age = business days since S.
- **STL-BR-031 Reasons:** INSF (insufficient position at DTC), RSTR (restricted/legend), CASH (client not paid), SSIM (SSI mismatch), CPTY (counterparty fail), CAEV (corporate action in progress).
- **STL-BR-032 Reg SHO Rule 204 close-out (FTD at CNS):** short sale → close out by the start of regular trading on **S+1**; long sale → by the start of trading on **S+3** (third consecutive settlement day after S); fails from bona fide market making → S+3. If not closed out, the security is put in the **penalty box** (pre-borrow required for any short sale in that security by the firm) until the close-out purchase settles.
- **STL-BR-033 Aging buckets:** 1–5, 6–10, 11–30, > 30 business days. FTDs aged > 30 days get a 15c3-1 capital-charge flag for RSK/GLX (simulated). FTRs aged > 30 days → buy-in notice under FINRA Rule 11810 for non-CNS trades.
- **STL-BR-034 Customer cash fails:** a cash-account buy must be paid within the Reg T payment period, which is S + 2 business days (T+3). If unpaid → sell-out of the purchased security (RSK-BR-020) and `RST-90D` freeze.
- **STL-BR-035 Treasury fails charge** (TMPG practice): `charge per day = max(0, 3% − FF_target_lower) / 360 × proceeds`, accrued by the failing party for each calendar day failed.

### 4.5 Buy-ins
- **STL-BR-040** A close-out purchase is executed for the fail's account owner: client (sell-out/buy-in charged to the client) when the client caused the fail; error account `ERR00001` when the trade was cancelled (CTR-BR-023).
- **STL-BR-041** Buy-in P&L = `(buy-in price − original sale price) × qty + regulatory fees borne`. For GT-003: (119.10 − 118.40) × 800 + 2.64 + 0.14 = **562.78** to GL 5900/5910.

### 4.6 ACATS
- **STL-BR-050** An incoming transfer request is validated within 1 business day (account title match, SSN match on the hashed value, asset eligibility). Rejects use codes (title mismatch, SSN mismatch, account flat, duplicate).
- **STL-BR-051** Accepted transfers settle by validation + 3 business days. Non-transferable assets (proprietary funds) are liquidated with client consent or left. Residual credits are swept for 90 days.
- **STL-BR-052** Cost basis for transferred covered securities must arrive within 15 days (1099-B transfer statement). Missing → lots opened as `NONCOVERED-PENDING` (POS-BR-045).

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| STL-EX-1 | GT-001: T 2026-03-16 → S | 2026-03-17 (CNS) |
| STL-EX-2 | CNS net TFAC for S 2026-03-17: client buys 1,250 + 300, sells 400 + 800 | net **+350** receive |
| STL-EX-3 | GT-003 FTD long sale, S 2026-03-17 | close-out deadline **2026-03-20** (start of trading); bought in 2026-03-19 |
| STL-EX-4 | Same fail if it had been a short sale | deadline 2026-03-18 |
| STL-EX-5 | Treasury fail $5,000,000 proceeds, FF lower bound 2.25% → rate 0.75% | **104.17** per day |
| STL-EX-6 | Equity trade T 2026-11-25 (Wed) | S = 2026-11-27 (Fri, early-close day is a settlement day) |

## 6. Batch
`JSTLINST` (instructions, after `JTRDAVGP`), `JSTLCNSP` (CNS projection), `JSTLSETL` (settlement apply on S, 06:30 ET for the overnight CNS cycle + 15:45 ET day cycle), `JSTLFAIL` (fail detection/aging, 17:00 ET), `JSTLCLOS` (Reg SHO close-out due list 07:00 ET, *before the open*), `JSTLACAT` (ACATS cycles), `JSTLFCHG` (Treasury fail charges, month end).

## 7. Online
`ST01` instruction inquiry, `ST02` fails worklist, `ST03` SSI maintenance (maker-checker), `ST04` ACATS review, `ST05` close-out monitor, `ST06` CNS projection inquiry.

## 8. Interfaces
In: trade-record GDG (TRD), CNS settlement file (simulated NSCC), DTC settlement confirmations, ACATS files. Out: settlement events `WC.EVT.STL.TRADE.SETTLED/FAILED`, settled-trade file to CSH/POS/CUS, fails file to REC/RSK/GLX.

## 9. Java complement
Operations Console fails dashboard (read-only), ACATS request intake form → `STLSP004`.

## 10. Acceptance
GS-01 settles T+1; GS-28 (GT-003 fail, close-out, buy-in loss 562.78); GS-16 CNS net 350; GS-17 Good Friday settlement roll.
