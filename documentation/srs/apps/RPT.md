# RPT — Reporting
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
RPT owns **official outputs**: client statements, confirm print streams (content comes from TRD), tax forms (1099-B, 1099-DIV, 1099-INT, 1099-OID, composite 1099, corrected forms), regulatory extracts (financial/FOCUS-style, customer reserve, large-trade blue-sheet style requests, simulated), management information (production, AUM, fee and margin reports) and notices (margin calls, dormancy letters). The Java **Reporting Portal** views, searches, distributes (e-delivery) and analyses RPT outputs and extracts. It never generates official documents.

## 2. Program families (target 40)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Statements | 8 | `RPTB1100` statement data assembly, `RPTB1200` value-change summary, `RPTB1300` activity detail, `RPTB1400` holdings with cost basis, `RPTB1500` income summary, `RPTB1600` performance page (from PRT), `RPTB1700` fee disclosure, `RPTR1800` print stream composer | §4.1 |
| Confirms print | 3 | `RPTR2100` confirm print stream (from TRD `JTRDCONF`), `RPTR2200` cancel/correct confirms | |
| Tax reporting | 9 | `RPTB3100` 1099-B builder, `RPTB3200` 1099-DIV, `RPTB3300` 1099-INT, `RPTB3400` 1099-OID, `RPTB3500` composite assembly, `RPTB3600` threshold/exempt logic, `RPTB3700` corrections, `RPTB3800` IRS file (FIRE-style fixed format, simulated) | §4.2 |
| Regulatory | 6 | `RPTB4100` financial extract (FOCUS-style), `RPTB4200` reserve computation report, `RPTB4300` blue-sheet style request response, `RPTB4400` books-and-records index (17a-3) | §4.3 |
| MIS | 5 | `RPTR5100` advisor production, `RPTR5200` AUM/flows, `RPTR5300` margin summary, `RPTR5400` fee revenue, `RPTR5500` fails and breaks summary | |
| Notices | 3 | `RPTR6100` margin call notice, `RPTR6200` dormancy/escheat letters, `RPTR6300` CA election notices | |
| Stored procedures | 6 | `RPTSP001` document index inquiry, `RPTSP002` tax form status, `RPTSP003` reprint request, `RPTSP004` statement summary inquiry, `RPTSP005` legal hold request (maker), `RPTSP006` e-delivery preference update | |

## 3. Data
**DB2:** `RPT_DOC_INDEX` (doc_id, type, account_no, period, run_id, object_key, retention_until, legal_hold), `RPT_STMT_SUMMARY`, `RPT_TAX_1099B` (account_no, tax_year, cusip, qty, date_acquired, date_sold, proceeds, basis, wash_disallowed, term ST/LT, covered, box_8949 A/B/D/E, fed_wh), `RPT_TAX_1099DIV`, `RPT_TAX_1099INT`, `RPT_TAX_CORRECTION`, `RPT_REG_EXTRACT`.
**VSAM (7):** `WCP.RPT.STMTDATA.KSDS`, `WCP.RPT.TAXB.KSDS`, `WCP.RPT.TAXDIV.KSDS`, `WCP.RPT.TAXINT.KSDS`, `WCP.RPT.DOCINDX.KSDS`, `WCP.RPT.PRINTQ.KSDS`, `WCP.RPT.RPTHIST.ESDS`.

## 4. Business rules
### 4.1 Statements
- **RPT-BR-001 Frequency:** monthly for any account with activity in the month; quarterly at minimum for every account with a position or balance (FINRA 2231).
- **RPT-BR-002 Value-change summary** must foot: `beginning value + deposits − withdrawals + income + change in market value − fees = ending value` (fees shown separately; commissions are inside change in value). An out-of-balance statement is suppressed and a severity-8 exception is raised.
- **RPT-BR-003** Holdings show qty, price, MV, cost basis (covered/noncovered marked), unrealised G/L, estimated annual income, yield. Prices with `PRICE-HELD`/`FV-REVIEW` carry a footnote.
- **RPT-BR-004** Required disclosures: SIPC, free-credit balance notice (15c3-2), sweep bank list, fee disclosure for advisory accounts, cost-basis method in use.
- **RPT-BR-005** Performance page (advisory accounts): TWR month/QTD/YTD/since inception (annualised only if > 1 year), net and gross of fees, benchmark.

### 4.2 Tax reporting
- **RPT-BR-040 1099-B:** one entry per lot relief (sale or CIL) with proceeds (net of commissions and fees), basis (covered only on IRS form; noncovered shown as supplemental), wash-sale loss disallowed, term, and Form 8949 box (A: ST covered, B: ST noncovered, D: LT covered, E: LT noncovered). Cancelled trades produce no entries.
- **RPT-BR-041 1099-DIV:** box 1a total ordinary, 1b qualified (CPA-BR-022), 2a capital gain distributions, 3 nondividend (return of capital, which also reduces POS basis), 4 federal withholding (backup). Threshold: report if total ≥ $10 **or** any withholding.
- **RPT-BR-050 1099-INT:** box 1 interest (corporate), box 3 Treasury interest, box 4 withholding, box 11 bond premium (covered taxable bonds where amortisation is reported), box 13 bond premium on Treasuries. Threshold $10 or any withholding.
- **RPT-BR-052 Purchased accrued interest:** interest paid at purchase (GT-002: 1,341.67) is reported in the supplemental section as an adjustment that offsets box 1 in the year the coupon is received.
- **RPT-BR-053 Composite** form delivered by Feb 15 (2027-02-15 for tax year 2026); corrected forms within 30 days of a change (for example a CPA reclassification of a dividend to return of capital).
- **RPT-BR-054** Exempt recipients (corporations, by W-9 exempt payee code) receive no 1099-DIV/INT; 1099-B for S-corps after 2012 is still required (simplified rule table).

### 4.3 Regulatory and records
- **RPT-BR-060** Financial extract from GLX trial balance mapped to FOCUS-style line items (mapping table `RPT_FOCUS_MAP`). The net-capital computation is illustrative only.
- **RPT-BR-061** Every official document is indexed with a retention class: confirms and statements 3 years under 17a-4(b), **modelled as 6 years** for simplicity; blotters, ledgers and trial balances 6 years (17a-4(a)); account records 6 years after closure (17a-4(c)). The first 2 years are "easily accessible" (Document Service hot tier). Legal hold overrides deletion.
- **RPT-BR-062** Write-once storage (17a-4(f)) is modelled by object-lock flags in the Document Service local adapter (immutable folder + hash manifest).

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| RPT-EX-1 | March 2026 statement for AC00004417: beginning (2026-02-27) 410,250.00; deposits 0; withdrawals 0; income 20.71 (February sweep interest 60,000.00 × 0.45% × 28/365, credited 2026-03-02); change in MV 3,190.35 (incl. GT-001 commission effect −127.72); fees 0 | ending **413,461.06** (foots: 410,250.00 + 20.71 + 3,190.35) |
| RPT-EX-2 | GT-001 lot on the statement (TFAC close 42.30 at 2026-03-31, assumed) | MV 52,875.00; basis 52,843.72; unrealised +31.28; covered |
| RPT-EX-3 | TFAC dividend 300.00 (ex 2026-03-25), held 2026-03-17 onwards past 2026-05-24 → > 60 days in the 121-day window | 1099-DIV box 1a 300.00, 1b 300.00; with backup withholding box 4 72.00 |
| RPT-EX-4 | GT-002 interest 2026: coupons 2,625.00 (06-15) + 2,625.00 (12-15) | box 1 **5,250.00**; purchased AI adjustment 1,341.67; box 11 premium **208.08** (67.78 + 140.30) |
| RPT-EX-5 | GT-003 (cancelled) | **no 1099-B entry** (GS-49) |
| RPT-EX-6 | GT-003 if it had settled (illustration) | Box D: proceeds 59,092.19, basis 48,085.00, gain 11,007.19; Box A: proceeds 35,455.31, basis 31,292.50, gain 4,162.81 |

## 6. Batch
`JRPTSTMD` (statement data, BD+1 month end), `JRPTSTMP` (print stream), `JRPTCONF` (confirm print merge), `JRPTTAXB/TAXD/TAXI` (tax builds, January; preliminary in December), `JRPTTAXC` (corrections), `JRPTFOCS` (financial extract BD+3), `JRPTMIS` (MIS daily/monthly), `JRPTNOTC` (notices), `JRPTIDX` (document index + retention).

## 7. Online
`RP01` document index inquiry, `RP02` reprint request, `RP03` tax form status, `RP04` statement suppression review, `RP05` legal hold (Compliance, maker-checker).

## 8. Interfaces
In: extracts from all apps (positions, lots, realized G/L, cash, CA income, fees, performance, GL balances). Out: print streams → Document Service (PDF render, object store); data extracts → Reporting Portal; IRS file (simulated); events `WC.EVT.RPT.DOCUMENT.PUBLISHED`.

## 9. Java complement
Reporting Portal: search/view statements, confirms and tax forms; e-delivery notifications; analytics dashboards on RPT extracts (AUM trends, production). Document Service: PDF rendering from print streams, object-lock retention.

## 10. Acceptance
GS-49 no 1099-B for the cancelled trade; GS-46 statement value-change foots; RPT-EX-4 box 11 = 208.08.
