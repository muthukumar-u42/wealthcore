# REC — Reconciliation
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
REC owns **reconciliation definitions, runs, matching, breaks, break aging and resolution workflow, and lifecycle close of the common trade record**. It also runs the **mainframe-versus-Java shadow comparison** that supports the v1.11 requirement that mainframe and Java reconciliation produce comparable results. Java hosts the break-workflow UI. Break status changes go through `RECSP004`.

## 2. Program families (target 32)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Matching engine | 7 | `RECB1100` generic matcher (driven by recon definition), `RECU1110` key builder, `RECU1120` tolerance evaluator, `RECU1130` one-to-many, `RECU1140` many-to-many aggregation | §4.1–4.2 |
| Recon types | 9 | `RECB2100` trade vs street, `RECB2200` position POS vs CUS vs DTC, `RECB2300` cash CSH vs bank, `RECB2400` GL vs subledger, `RECB2500` CA entitlement vs DTC payment, `RECB2600` fee invoice vs collection, `RECB2700` advisor payout vs GL 2400, `RECB2800` trade-record lifecycle, `RECB2900` shadow comparison (`JRECSHDW`) | §4.3 |
| Break management | 6 | `RECB3100` break creation/dedup, `RECB3200` aging, `RECB3300` escalation, `RECB3400` auto-resolve on later match, `RECB3500` write-off posting | §4.4 |
| Lifecycle close | 2 | `RECB1900` trade-record close (`JRECLIFE`) | |
| Stored procedures | 6 | `RECSP001` run status, `RECSP002` break list, `RECSP003` break detail, `RECSP004` break action (assign/comment/resolve/force-close maker), `RECSP005` approve force-close/write-off (checker), `RECSP006` recon definition inquiry | |
| Reports | 2 | `RECR7100` break aging report, `RECR7200` recon certification report | |

## 3. Data
**DB2:** `REC_DEFINITION` (recon_id, sides A/B, key fields, compare fields, tolerances, passes), `REC_RUN` (run_id, recon_id, bus_date, counts, matched, breaks, status), `REC_ITEM`, `REC_MATCH`, `REC_BREAK` (break_id, recon_id, category, key, side_a_val, side_b_val, diff, first_seen, age, owner, status, root_cause), `REC_BREAK_ACTION`, `REC_WRITE_OFF`.
**VSAM (7):** `WCP.REC.SIDEA.KSDS`, `WCP.REC.SIDEB.KSDS`, `WCP.REC.MATCH.KSDS`, `WCP.REC.BREAKS.KSDS`, `WCP.REC.DEFN.KSDS`, `WCP.REC.SHADOW.KSDS`, `WCP.REC.RECHIST.ESDS`.

## 4. Business rules
### 4.1 Matching passes (in order, each on the residual of the previous)
- **REC-BR-001 Pass 1 exact:** all key fields equal and all compare fields equal.
- **REC-BR-002 Pass 2 key + tolerance:** keys equal; compare fields within tolerance (REC-BR-010).
- **REC-BR-003 Pass 3 one-to-many:** one side-A item = Σ of 2–5 side-B items with the same secondary key (for example a block vs allocations, or a CNS net vs trades).
- **REC-BR-004 Pass 4 many-to-many aggregate:** Σ A = Σ B by (security, settle date, direction) within tolerance. Marked `AGG-MATCH`; the individual items are kept for audit.
- **REC-BR-005** Unmatched after all passes → break. Items matched in a later run auto-resolve the open break (`RECB3400`), keeping the age history.

### 4.2 Tolerances (default; per definition override)
- **REC-BR-010** Quantity: exact (0). Cash per account: ±0.01. Trade net amount: ±0.01. Price: ±0.50% relative. Accrued interest: ±0.01 per trade. GL vs subledger: 0.00. Shadow comparison: 0.00 for money, 0.000001 for prices, 0.0001% for returns.
- **REC-BR-011** Match keys: trade vs street = (trade date, CUSIP, side, quantity, contra/CNS); position = (account or location, CUSIP); cash = (account, value date, amount, reference); CA = (event ID, account); shadow = (trade ID or account + calc type + business date).

### 4.3 Recon-specific rules
- **REC-BR-020** Position recon is three-way: POS ownership total = CUS location total = DTC statement (for location DTC). Two of three agreeing identifies the odd side as the break owner.
- **REC-BR-021** Trade vs street: CNS netted trades match on Pass 3 against the CNS projection (STL `STL_CNS_POSITION`).
- **REC-BR-022 Trade-record lifecycle:** a record is closed (CL) when the TRD, STL, POS, CSH and GLX sections are complete, status ST, journals proven and no open break. ADV payout accrual is required for commission-bearing trades by the month-end run. Records open > S+5 without a fail → break `LIFECYCLE`.
- **REC-BR-023 Shadow comparison:** for each sampled calculation type (commission, SEC/TAF, AI, lot relief G/L, AUM fee, payout, sweep interest, TWR), the Java result must equal the COBOL result within the REC-BR-010 tolerance. Any difference is a `SHADOW` break with both inputs captured for replay.

### 4.4 Break management
- **REC-BR-030 Categories:** QTY, PRICE, AMOUNT, MISSING-A, MISSING-B, TIMING (expected to clear next day: for example DTC statement lag), GL-SUBL, STKREC, LIFECYCLE, SHADOW.
- **REC-BR-031 Aging buckets** (business days): 0–1, 2–5, 6–15, 16–30, > 30. TIMING breaks aged > 2 days are re-categorised to the underlying category.
- **REC-BR-032 Escalation:** age > 5 → team lead; > 15 → operations manager; > 30 → Controller and the regulatory capital flag for RSK/GLX (stock record and money breaks).
- **REC-BR-033 Write-off authority:** |amount| ≤ 100 → Ops Supervisor; ≤ 1,000 → Controller; > 1,000 → CFO. Always maker-checker. The write-off posts to 5900-00/4300-00 via `GLPOSTIN`.
- **REC-BR-034 Force-close** (without a match or write-off) only for TIMING/MISSING with a documented root cause, maker-checker.
- **REC-BR-035 Certification:** each recon run is certified daily by the owner role. An uncertified run > 1 day → escalation.

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| REC-EX-1 | GT-001 trade vs street: one client trade 1,250 vs CNS net 350 (after other trades) | Pass 3/4 aggregate match on TFAC 2026-03-17 |
| REC-EX-2 | Cash recon: CSH 7,156.28 vs bank-program report 7,156.27 | diff 0.01 ≤ tolerance → Pass 2 match |
| REC-EX-3 | Price recon: REF 42.30 vs custodian 42.10 | 0.473% ≤ 0.50% → match; 42.00 → 0.709% → PRICE break |
| REC-EX-4 | Break opened 2026-03-03, still open 2026-03-20 | age 13 business days → bucket 6–15, escalated to operations manager |
| REC-EX-5 | GT-003 during 2026-03-17 … 03-20 | STL fail is known (not a break); FTD proof 1220 = STL fails 94,720.00 → match; closed 03-20 |
| REC-EX-6 | Shadow commission for GT-001: COBOL 127.72, Java 127.72 | match (0.00) |

## 6. Batch
`JRECTRDS` (trade vs street), `JRECPOSN` (positions 3-way), `JRECCASH`, `JRECGLSB` (GL vs subledger), `JRECCAEV`, `JRECFEEC`, `JRECADVP`, `JRECSHDW` (shadow comparison after the Java Spring Batch shadow run lands its file), `JRECLIFE` (lifecycle close), `JRECAGE` (aging/escalation 06:00 ET).

## 7. Online
`RC01` recon run status, `RC02` break worklist, `RC03` break detail/history, `RC04` write-off request, `RC05` approval, `RC06` certification.

## 8. Interfaces
In: extracts from every application, DTC/bank statements, Java shadow results file `WCP.REC.JRECSHDW.SHADOWIN` (written by Spring Batch via the local filesystem adapter). Out: breaks to the Java break-workflow UI, write-offs `GLPOSTIN`, events `WC.EVT.REC.BREAK.OPENED/RESOLVED`.

## 9. Java complement
Break Workflow UI (Operations Console) with assignment, comments, attachments, and SLA timers; all state changes via `RECSP004/005`. Spring Batch shadow-calculation runner produces the comparison input.

## 10. Acceptance
GS-32 shadow comparison zero breaks on golden data; GS-50 break aging and escalation; GS-01 lifecycle close of GT-001.
