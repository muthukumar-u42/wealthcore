# CPA — Corporate Actions
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
CPA owns **corporate-action events, the event calendar (announcement, ex, record, pay, election deadlines), entitlement calculation, elections, fractional handling and cash in lieu, tax withholding on distributions, and basis-adjustment factors**. It posts securities to POS, cash to CSH, journals to GLX and tax data to RPT. Java collects client elections (Client portal / Advisor Workstation → `CPASP004`), and CPA validates and applies them.

## 2. Program families (target 40)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Event capture and scrubbing | 6 | `CPAB1100` vendor announcement load, `CPAB1200` multi-source scrub (golden copy), `CPAO1300` (CICS `CA01`) event maintenance (maker-checker) | §4.1 |
| Calendar processing | 4 | `CPAB1400` key-date engine, `CPAB1500` ex-date processing (`JCPAEXDT`) | §4.2 |
| Entitlement engines | 10 | `CPAB2100` cash dividend, `CPAB2200` stock dividend, `CPAB2300` split/reverse split, `CPAB2400` merger (cash/stock/mixed), `CPAB2500` spin-off, `CPAB2600` rights, `CPAB2700` bond coupon, `CPAB2800` redemption/call, `CPAB2900` return of capital, `CPAB2950` DRIP | §4.3–4.6 |
| Elections | 5 | `CPAB3100` election default and deadline, `CPAB3200` proration, `CPAO3300` election entry | §4.5 |
| Payment and posting | 6 | `CPAB4100` pay-date posting, `CPAB4200` fractional/CIL, `CPAB4300` withholding, `CPAB4400` claims (due bills for trades across record date) | |
| Basis factors | 3 | `CPAB5100` basis factor generator (to POS) | |
| Stored procedures | 6 | `CPASP001` event inquiry, `CPASP002` entitlement projection, `CPASP003` election options, `CPASP004` submit election, `CPASP005` holder list, `CPASP006` withholding preview | |

## 3. Data
**DB2:** `CPA_EVENT` (event_id, type, security_id, new_security_id, announce_date, ex_date, record_date, pay_date, election_deadline, rate, ratio_new, ratio_old, cash_per_share, fx, status, mandatory_ind, default_option), `CPA_EVENT_OPTION`, `CPA_ENTITLEMENT` (event_id, account_no, eligible_qty, entitled_qty, frac_qty, cil_amount, gross_cash, withholding, net_cash, status), `CPA_ELECTION`, `CPA_CLAIM`, `CPA_BASIS_FACTOR`, `CPA_WHT_RATE`.
**VSAM (7):** `WCP.CPA.EVENT.KSDS`, `WCP.CPA.ENTL.KSDS`, `WCP.CPA.ELECT.KSDS`, `WCP.CPA.HOLDSNAP.KSDS` (record-date holder snapshot), `WCP.CPA.CLAIMS.KSDS`, `WCP.CPA.BASISFAC.KSDS`, `WCP.CPA.EVTHIST.ESDS`.

## 4. Business rules
### 4.1 Event capture
- **CPA-BR-001** An event becomes `CONFIRMED` only when two vendor sources agree on type, rate/ratio and key dates, or after manual confirmation by a CA Analyst (maker) and CA Supervisor (checker).
- **CPA-BR-002** Changes after the ex-date to a confirmed event trigger reversal and reprocessing of all entitlements (`CPAB4100` reversal mode) with audit.

### 4.2 Key dates under T+1
- **CPA-BR-010** Regular cash dividends < 25% of the share value: **ex-date = record date** (T+1 cycle). Holders of record = settled position at EOD of the record date.
- **CPA-BR-011** Large distributions (≥ 25%) and splits/stock dividends ≥ 25%: ex-date = first business day **after the pay date** ("due-bill" period). Trades between record and ex carry due bills (`CPAB4400` claims).
- **CPA-BR-012** Entitlement basis: record-date **settled** position from `HOLDSNAP`. Trades executed before ex but settling after record generate claims between buyer and seller accounts (internal) or street claims (external).

### 4.3 Cash distributions
- **CPA-BR-020** `gross = round_half_up(eligible_qty × rate, 2)` per account position (not per lot).
- **CPA-BR-021 Withholding:** backup withholding 24% if the CLI W-9 flag says a TIN is missing or uncertified; NRA 30% (or treaty rate from the W-8BEN country table) for non-US persons; IRA accounts exempt. `wht = round_half_up(gross × rate, 2)`.
- **CPA-BR-022 Qualified dividend flag** (for 1099-DIV box 1b): the issuer flag from REF **and** the holding requirement (> 60 days within the 121-day window starting 60 days before ex-date) evaluated per lot from POS. Non-qualifying portions are ordinary only.
- **CPA-BR-023 DRIP:** `new_qty = round_down(net_cash / reinvest_price, 4)`; residual cash < $0.01 stays in cash. A new lot is opened on pay date at reinvest price (covered).
- **CPA-BR-024 Bond coupons:** `coupon = face × rate / f`; purchased AI offsets are tracked for 1099-INT (RPT-BR-052). Defaulted bonds → no payment; the event status is `DEFAULTED`.

### 4.4 Stock distributions and splits
- **CPA-BR-030** `new_total = eligible_qty × ratio_new / ratio_old`. Whole shares = floor. Fraction → **cash in lieu** at the CIL price (issuer/agent rate, else the first-day post-ex close). `CIL = round_half_up(frac × cil_price, 2)`.
- **CPA-BR-031** Basis: total basis unchanged and reallocated across shares lot by lot (`basis_ps_new = basis_lot / new_lot_qty`); acquired dates unchanged. The CIL fraction is treated as a sale: CIL proceeds minus the fraction's basis = realized G/L (holding period from the lot).
- **CPA-BR-032 Reverse splits:** same formula; fractional CIL is very common. Accounts below 1 share are fully cashed out.
- **CPA-BR-033** Open GTC orders are adjusted by ORD (ORD-BR-060/061).

### 4.5 Reorganisations and elections
- **CPA-BR-040 Mandatory mixed merger:** per target share → `stock_ratio` acquirer shares + `cash_per_share`. Basis: for a gain, recognized gain = min(realized gain, cash received) (boot); the acquirer basis = target basis − cash received + gain recognized (simplified; full IRC §356 logic in rule detail).
- **CPA-BR-041 Voluntary/elective:** options CASH / STOCK / MIXED with default (usually the issuer default = mixed or cash). Elections close at the agent deadline minus 1 business day (internal deadline). Late elections → default.
- **CPA-BR-042 Proration** when an option is oversubscribed: `proration factor = pool available / Σ elected`. Shares receiving the oversubscribed option = elected × factor (4 dp). The remainder receives the other option.
- **CPA-BR-043 Spin-off:** distribute new shares by ratio; allocate basis by relative FMV on the first trading day after distribution: `parent_pct = parent_FMV / (parent_FMV + child_FMV × ratio)`.
- **CPA-BR-044 Calls and redemptions:** called face selected by lottery (DTC simulates pro-rata at street level; internally random by seeded lottery per account lot, `CPAB2800`). Payment = face × call price + AI to the call date.

### 4.6 Posting
- **CPA-BR-050** Pay-date posting: securities → POS (lot open/adjust), cash → CSH (`CSHSP004` journal), GL template `TPL-CA-DIV-CASH`: Dr 1100-00 Dividends receivable / Cr 2200-00 Payable to customers at record date, then Dr 1000-00 / Cr 1100-00 when cash is received from DTC; withholding Cr 2320-00 Tax withheld payable.
- **CPA-BR-051** If DTC pays less than the entitled total (allocation shortfall), client payments are held (`HELD-SHORT`) and a REC break is raised.

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| CPA-EX-1 | Cash dividend $0.24 on GT-001 holding 1,250 TFAC, record 2026-03-25 | gross **300.00** |
| CPA-EX-2 | Same, client without a certified TIN (backup 24%) | withhold **72.00**, net 228.00 |
| CPA-EX-3 | Same, NRA at 30% | withhold **90.00**, net 210.00 |
| CPA-EX-4 | 3-for-2 split on 333 shares, basis 9,990.00 (30.00/sh), CIL price 28.12 | 499.5 → **499 shares** + CIL 0.5 × 28.12 = **14.06**; new basis 20.000000/sh; fraction basis 10.00 → realized gain **4.06** |
| CPA-EX-5 | 3-for-2 split on the GT-001 lot 1,250 | 1,875 shares, 28.1833/sh, basis 52,843.72 |
| CPA-EX-6 | Mixed merger 0.45 acquirer sh + $12.00 cash per target share; holder 1,000 target | **450.00** acquirer shares + **12,000.00** cash |
| CPA-EX-7 | Election: cash $39.00 or 0.65 acquirer sh (acquirer 60.00); cash pool = 40% of 10,000,000 target shares; cash elected on 7,000,000 → factor 4,000,000/7,000,000 = **0.571429**. Holder elected cash on 1,000 | cash on 571.4286 sh = **22,285.72**; stock on 428.5714 sh × 0.65 = 278.5714 → **278 shares** + CIL 0.5714 × 60.00 = **34.28** |

## 6. Batch
`JCPAANNL` (announcements, 19:00 ET), `JCPAEXDT` (ex-date processing: price adjust flag to REF, GTC adjust trigger to ORD, 05:30 ET), `JCPARCDT` (record-date holder snapshot, after `JSTLSETL`), `JCPAENTL` (entitlements), `JCPAELEC` (election deadline/defaults), `JCPAPAYD` (pay-date posting), `JCPABASF` (basis factors to POS), `JCPACLAM` (claims).

## 7. Online
`CA01` event maintenance, `CA02` event calendar, `CA03` entitlement inquiry, `CA04` election entry (ops on behalf of the client), `CA05` claims worklist, `CA06` withholding override (Tax ops, maker-checker).

## 8. Interfaces
In: vendor announcement files (2 sources), position snapshot (POS), W-9/W-8 flags (CLI), DTC payment file. Out: entitlements to POS/CSH, `GLPOSTIN`, 1099-DIV/INT data to RPT, events `WC.EVT.CPA.EVENT.CONFIRMED`, `WC.EVT.CPA.ENTITLEMENT.PAID`.

## 9. Java complement
Election capture UI with an entitlement preview (`CPASP002`), notifications to clients (Notification Service). Read-only event calendar in the Reporting Portal.

## 10. Acceptance
GS-21 dividend with backup withholding (72.00); GS-22 split CIL (14.06 / gain 4.06); GS-23 election proration (22,285.72 + 278 sh + 34.28).
