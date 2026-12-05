# Volume 06 — Security, Controls and Record Retention
WealthCore SRS v2.0 · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Business roles
| Role | Code | Typical functions |
|---|---|---|
| Financial Advisor | `ADV-FA` | Orders for assigned accounts, client servicing requests, view own payout |
| Branch Manager | `BR-MGR` | Supervisory approvals, discounts 30–60%, account approvals |
| Order Supervisor | `ORD-SUP` | Suitability overrides, fat-finger approvals |
| Operations Analyst | `OPS-ANL` | Trade/settlement/CA processing (maker) |
| Operations Supervisor | `OPS-SUP` | Checker for ops functions, write-offs ≤ 100 |
| Treasury Operations | `TRS-OPS` | Wires, reserve deposits |
| Pricing Analyst / Supervisor | `REF-ANL` / `REF-SUP` | Price overrides, parameter changes |
| Risk Manager | `RSK-MGR` | Margin requirements, limits, liquidation approvals |
| Compliance Officer | `CMP-OFF` | Restricted list, overrides review, legal hold |
| AML Officer | `CMP-AML` | EDD approvals, OFAC dispositions |
| Controller | `FIN-CTL` | Manual journals, period close, write-offs ≤ 1,000 |
| Comp Administrator | `ADV-ADM` | Grids, adjustments, payout run |
| Batch Operator | `OPS-BAT` | Run/restart jobs (no business data change) |
| Auditor (read-only) | `AUD-RO` | Read everything, change nothing |

## 2. RACF-style resource profiles
Pattern `WC.<APP>.<RESOURCE>.<ACTION>`, with access levels READ, UPDATE, CONTROL, ALTER. Examples: `WC.ORD.OVERRIDE.APPROVE` (ORD-SUP: UPDATE), `WC.REF.PRICE.OVERRIDE` (REF-ANL: UPDATE maker; REF-SUP: CONTROL checker), `WC.CSH.WIRE.RELEASE` (TRS-OPS: CONTROL), `WC.GLX.JOURNAL.MANUAL` (FIN-CTL), `WC.BATCH.RESTART` (OPS-BAT). Dataset profiles `WCP.<APP>.**` (UPDATE only for the batch user `WCBATCH`; READ for AUD-RO). CICS transaction profiles per transaction ID. The local simulation stores profiles in `WC_SEC_PROFILE` and checks them in `WCSECCHK` (called by every online program and SP).

## 3. Maker-checker (dual control) — 31 functions
| # | Function | Maker | Checker | Extra condition |
|---|---|---|---|---|
| 1 | Price override | REF-ANL | REF-SUP | |
| 2 | Regulatory parameter change | REF-ANL | REF-SUP | Emergency → CMP-OFF |
| 3 | Security master manual add | REF-ANL | REF-SUP | |
| 4 | Account restriction add/remove | OPS-ANL | CMP-OFF | OFAC removal → CMP-AML |
| 5 | SSI change | OPS-ANL | OPS-SUP | Call-back flag |
| 6 | Client legal-name/TIN change | OPS-ANL | CMP-OFF | |
| 7 | EDD approval | OPS-ANL | CMP-AML | |
| 8 | Suitability override | ADV-FA (request) | ORD-SUP | Approver ≠ advisor |
| 9 | Restricted list change | CMP-OFF | CMP-OFF (2nd person) | |
| 10 | Trade cancel | OPS-ANL | OPS-SUP | CTR-BR-020 |
| 11 | Trade correction/rebill | OPS-ANL | OPS-SUP | |
| 12 | Allocation change vs plan | OPS-ANL | CMP-OFF | |
| 13 | Commission discount > 30% | ADV-FA | BR-MGR | > 60% regional |
| 14 | Settlement instruction manual release | OPS-ANL | OPS-SUP | |
| 15 | Buy-in execution | OPS-ANL | OPS-SUP | |
| 16 | CA event manual confirm | OPS-ANL | OPS-SUP | |
| 17 | CA election on behalf of a client | OPS-ANL | OPS-SUP | Client instruction on file |
| 18 | Withholding override | OPS-ANL | CMP-OFF | |
| 19 | Wire release | OPS-ANL | TRS-OPS | > 1M second checker |
| 20 | Cash journal (different owners) | OPS-ANL | OPS-SUP | LOA |
| 21 | Basis adjustment | OPS-ANL | OPS-SUP | Document reference |
| 22 | Model change | PRT-IC member | PRT-IC chair | |
| 23 | Margin requirement change | RSK-MGR | RSK-MGR (2nd) | |
| 24 | Liquidation | RSK-MGR | BR-MGR | |
| 25 | Manual journal | FIN-CTL | FIN-CTL (2nd) | > 100,000 → Controller |
| 26 | Period reopen | FIN-CTL | CFO | |
| 27 | Break force-close | OPS-ANL | OPS-SUP | |
| 28 | Write-off | OPS-ANL | per REC-BR-033 | |
| 29 | Fee waiver/refund | ADV-FA | BR-MGR | |
| 30 | Payout grid/adjustment | ADV-ADM | FIN-CTL | |
| 31 | Batch restart with data fix | OPS-BAT | OPS-SUP | |

**SEC-MC-01:** The checker must be a different user from the maker, with the checker role, and not the advisor of record when the function affects that advisor's compensation. It is enforced in the SP/online program, not just the UI.
**SEC-MC-02:** Pending maker requests expire after 2 business days.

## 4. Segregation-of-duties conflict matrix (no user may hold both)
| SoD | Role A | Role B | Reason |
|---|---|---|---|
| SoD-01 | ADV-FA | OPS-ANL | Advisor must not process own trades |
| SoD-02 | ADV-FA | ADV-ADM | Advisor must not set own comp |
| SoD-03 | ADV-FA | ORD-SUP (own branch) | Self-approval of overrides |
| SoD-04 | TRS-OPS | FIN-CTL | Cash release vs ledger |
| SoD-05 | REF-ANL | RSK-MGR | Price setting vs margin |
| SoD-06 | OPS-BAT | any business-update role | Operator must not change data |
| SoD-07 | OPS-ANL | OPS-SUP for the same request | Maker ≠ checker |
| SoD-08 | CMP-AML | ADV-FA | Independence |
A nightly job `JSECSODR` scans role assignments and reports conflicts. A conflict blocks the role grant in the Java admin UI.

## 5. Audit
Every update writes `WCAUDREC` (user, role, function, key, before/after image hash, timestamp, terminal or API client, correlation ID). Audit tables are append-only (no UPDATE/DELETE grants). Retained 7 years.

## 6. Record retention (SEC 17a-3/17a-4, illustrative)
| Record | Retention | Accessible tier | Implementation |
|---|---|---|---|
| Blotters, trade records, GL, trial balances | 6 years | First 2 years hot | `WCTRDREC` GDG + DB2 history; yearly archives |
| Customer account records | 6 years after closure | 2 years hot | CLI history + archive |
| Statements, confirms | 3 years minimum; modelled 6 | 2 years hot | Document Service, object lock |
| Communications (simulated notices) | 3 years | 2 years | Document Service |
| Order tickets | 3 years; modelled 6 | 2 years | ORD history |
**SEC-RT-01:** The backup hierarchy (07 §5) keeps 7 yearly generations, which covers the 6-year requirement plus the current year. **SEC-RT-02:** Legal hold suspends any scratch or deletion. **SEC-RT-03:** WORM is simulated by object lock + SHA-256 manifest verification (RPT-BR-062).

## 7. Data protection (synthetic)
TINs are stored as salted SHA-256 hashes plus the last 4 digits. DOB is stored in full (synthetic). No real PII is allowed in the repository. The generator (05) produces only fictitious names and addresses.
