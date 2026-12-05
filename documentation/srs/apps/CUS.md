# CUS — Custody & Safekeeping
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
CUS owns the **stock record location side**: where every security is physically or electronically held (DTC, Fed, vault, transfer agent, bank loan, stock loan, fails). It runs the **SEC Rule 15c3-3 possession-and-control** (segregation) calculation and the **customer reserve formula** inputs. POS holds *who owns* positions; CUS holds *where they are*. Together they form the double-entry stock record.

## 2. Program families (target 30)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Stock record | 6 | `CUSB1100` location posting, `CUSB1200` stock record balance proof, `CUSB1300` location transfer (free/DVP), `CUSB1400` memo segregation | §4.1 |
| Depository interfaces | 5 | `CUSB2100` DTC position statement load, `CUSB2200` Fed book-entry statement, `CUSB2300` transfer agent / DRS confirmations, `CUSB2400` vault inventory | |
| Possession and control | 6 | `CUSB3100` excess-margin calc, `CUSB3200` segregation requirement, `CUSB3300` deficit resolution (recall, release from bank loan), `CUSB3400` good-control location rules | §4.2 |
| Reserve formula inputs | 3 | `CUSB4100` customer reserve computation (weekly Friday), `CUSB4200` PAB reserve (simplified) | §4.3 |
| Stored procedures | 6 | `CUSSP001` location inquiry, `CUSSP002` segregation status, `CUSSP003` restricted-stock legend removal request, `CUSSP004` certificate deposit, `CUSSP005` deficit list, `CUSSP006` reserve result | |
| Reports | 4 | `CUSR7100` seg deficit report, `CUSR7200` stock-record break report, `CUSR7300` reserve computation report | |

## 3. Data
**DB2:** `CUS_LOCATION` (location_code DTC/FED/VLT/TRAN/BNKL/STKL/FTD/FTR/SEG, good_control flag), `CUS_LOCATION_POS` (security_id, location_code, qty, bus_date), `CUS_SEG_REQ` (account_no, security_id, qty_required, qty_segregated, deficit), `CUS_RESERVE_CALC` (calc_date, credits, debits, haircut, requirement, on_deposit, deposit_required), `CUS_LEGEND_REQ`.
**VSAM (7):** `WCP.CUS.LOCPOS.KSDS`, `WCP.CUS.SEGREQ.KSDS`, `WCP.CUS.DTCSTMT.KSDS`, `WCP.CUS.VAULT.KSDS`, `WCP.CUS.LEGEND.KSDS`, `WCP.CUS.RESERVE.KSDS`, `WCP.CUS.STKREC.ESDS`.

## 4. Business rules
### 4.1 Stock record
- **CUS-BR-001 Balance proof** (per security, EOD): `Σ long ownership (POS, all accounts incl. house) + Σ short ownership (as positive) = Σ location quantities`. Any difference is a stock-record break (REC category `STKREC`), aged daily.
- **CUS-BR-002** Location movements are double entry: from-location −q, to-location +q, both stamped with run ID and source reference.
- **CUS-BR-003** Restricted (legended) shares sit at location TRAN until the transfer agent confirms removal. They are not good-control and not deliverable (the GT-003 fail cause).

### 4.2 Possession and control (15c3-3(d))
- **CUS-BR-010** Fully paid securities (cash accounts, and margin accounts with no debit) must be 100% in good-control locations (DTC, FED, VLT, SEG).
- **CUS-BR-011 Excess margin securities** per margin account: `excess = max(0, MV_margin_securities − 1.40 × debit_balance)`. Excess must be in good control. Only `1.40 × debit` may be hypothecated (bank loan / stock loan).
- **CUS-BR-012** Allocation of the excess to securities: by descending market value of each position (so the largest holdings are segregated first), whole shares, rounded up.
- **CUS-BR-013 Deficit resolution order** (by 10:00 ET next business day): (1) move from FTR when received, (2) release from bank loan, (3) recall from stock loan (3-day recall), (4) buy-in for open FTDs aged > 30 days. A deficit open > 30 days → regulatory escalation flag.

### 4.3 Customer reserve formula (15c3-3(e), simplified Exhibit A)
- **CUS-BR-020** Weekly as of Friday close: `requirement = max(0, customer credits − customer debits × (1 − 0.03))`. Credits: free credits, credit balances in margin accounts, short-sale proceeds, payable to customers. Debits: margin debits secured by collateral, FTDs to customers, etc.
- **CUS-BR-021** Deposit required = requirement − amount on deposit in the Special Reserve Bank Account. The deposit must be made by 10:00 ET on the 2nd business day after the computation (Tuesday). Withdrawals are allowed when on-deposit > requirement.
- **CUS-BR-022** Bank sweep balances are not customer credits of the firm (they are at program banks), but sweep in-transit amounts are.

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| CUS-EX-1 | Margin account: debit 50,000; marginable MV 100,000 → 140% × 50,000 = 70,000 may be pledged | excess margin securities **30,000** to segregate |
| CUS-EX-2 | Same account, MV falls to 68,000 → 68,000 − 70,000 < 0 | excess 0; nothing has to be segregated |
| CUS-EX-3 | Reserve: credits 150,000,000; debits 90,000,000 × 0.97 = 87,300,000 → requirement 62,700,000; on deposit 60,000,000 | deposit **2,700,000** by Tuesday 10:00 ET |
| CUS-EX-4 | GT-003: 800 BLPK at TRAN | not deliverable → STL fail reason RSTR |
| CUS-EX-5 | Stock record TFAC after GT-001 settles: ownership +1,250 (AC00004417) = DTC location +1,250 (received through CNS) | balanced |

## 6. Batch
`JCUSDTCL` (DTC statement load, 06:00 ET), `JCUSSTKR` (stock-record proof after POS SD roll), `JCUSSEGC` (segregation computation 21:00 ET), `JCUSDEFR` (deficit resolution instructions 07:00 ET), `JCUSRSRV` (reserve computation, Friday stream), `JCUSBKUP` (VSAM backup).

## 7. Online
`CU01` location inquiry, `CU02` segregation status, `CU03` deficit worklist, `CU04` legend removal tracking, `CU05` vault deposit/withdrawal (dual control: two users).

## 8. Interfaces
In: POS position file, STL settlement and fails, DTC/Fed statements, transfer agent confirmations, RSK margin debits. Out: stock-record breaks to REC, reserve figures to GLX/RPT (regulatory), deficit instructions to STL.

## 9. Java complement
Read-only segregation dashboard in the Operations Console; document upload of transfer-agent letters (Document Service) linked to `CUSSP003`.

## 10. Acceptance
GS-35 segregation (30,000 excess); GS-36 reserve deposit 2,700,000; GS-37 stock-record proof zero breaks on day 20.
