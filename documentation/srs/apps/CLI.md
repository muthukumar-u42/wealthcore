# CLI — Client & Account Master
WealthCore SRS v2.0 · Application Volume · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Mission and ownership
CLI is the system of record for **clients, accounts, households, relationships, KYC/CIP/AML profiles, investment profiles, restrictions, SSIs, beneficiaries and account-to-advisor assignment** (ADV owns the advisor; CLI holds the assignment). Java **Client Onboarding Service** handles intake, documents, e-signature and the approval workflow. It submits a complete application to CLI through `CLISP001`/`CLISP002`. CLI validates the application, assigns the IDs and is the only writer.

## 2. Program families (target 38)
| Family | Count | Representative programs | Function |
|---|---:|---|---|
| Client/account maintenance (online) | 8 | `CLIO0100` (CICS `CL01`) client inquiry, `CLIO0200` account maint, `CLIO0300` household, `CLIO0400` restrictions | 3270 maintenance with maker-checker |
| Stored procedures | 9 | `CLISP001` create client, `CLISP002` open account, `CLISP003` update profile, `CLISP004` add SSI, `CLISP005` record KYC result, `CLISP006` account inquiry, `CLISP007` close account, `CLISP008` beneficiary, `CLISP009` restriction add/remove | Java onboarding/servicing entry points |
| KYC / CIP / AML | 7 | `CLIB2100` CIP verification, `CLIB2200` OFAC/watchlist screen, `CLIB2300` AML risk scoring, `CLIB2400` periodic review scheduler, `CLIB2500` dormant account | Rules in §4.2 |
| Account lifecycle batch | 6 | `CLIB3100` account status aging, `CLIB3200` closure processing, `CLIB3300` escheatment candidate, `CLIB3400` W-9/W-8 expiry | |
| Householding | 3 | `CLIB4100` household build | Household relationship and aggregation for fees and limits |
| Extracts | 5 | `CLIB5100` account extract, `CLIB5200` CIP extract to RPT, `CLIB5300` FINRA CAT customer (simulated) | |

## 3. Data
**DB2 tables:** `CLI_CLIENT` (client_id, type IND/JNT/ENT/TRST, name, tax_id_hash, tin_type, dob/formation date, citizenship, residence country, w9_status, w8_expiry, risk_rating LOW/MED/HIGH, pep_flag, cip_status, status), `CLI_ACCOUNT` (account_no, client_id, acct_type CA/MG/IR/AD, registration, open_date, status, lot_method, sweep_flag, sweep_program, primary_advisor_id, branch, margin_agreement_date, options_level), `CLI_HOUSEHOLD`, `CLI_HH_MEMBER`, `CLI_INVEST_PROFILE` (objective, risk_tolerance 1–5, time_horizon, liquidity_need, annual_income band, net_worth band, liquid_net_worth, experience by asset class), `CLI_RESTRICTION` (code, reason, eff dates), `CLI_SSI`, `CLI_BENEFICIARY`, `CLI_KYC_EVENT`, `CLI_SP_REQUEST_LOG`.
**VSAM (8):** `WCP.CLI.CLIMAST.KSDS`, `WCP.CLI.ACCTMAST.KSDS` (key account_no, AIX on client_id), `WCP.CLI.HHOLD.KSDS`, `WCP.CLI.PROFILE.KSDS`, `WCP.CLI.RESTRICT.KSDS`, `WCP.CLI.SSI.KSDS`, `WCP.CLI.WATCHLST.KSDS` (synthetic OFAC-like list), `WCP.CLI.KYCLOG.ESDS`.
**Copybooks:** `CLICCLNT`, `CLICACCT`, `CLICPROF`, `CLICREST`, `CLICKYC`, `CLICSPLK` (SP linkage).

## 4. Business rules
### 4.1 Client and account creation
- **CLI-BR-001** Client ID = `CL` + 8-digit sequence. Account number = `AC` + 8-digit sequence. A separate **verification digit** (Luhn / ISO 7812, computed over the 8 digits) is stored in `CLI_ACCOUNT.acct_check`, printed on statements and confirms as `AC00004417-2`, and required on any client-keyed request (wires, ACATS, phone). A mismatch is rejected with `CLI-BR-001`.
- **CLI-BR-002** Mandatory for individuals: legal name, DOB, residential address (no PO box), TIN or foreign ID, citizenship, employment status, investment profile, at least one trusted contact person (prompted; may be declined, but the decline is recorded).
- **CLI-BR-003** Age ≥ 18 for individual accounts. UTMA/UGMA: the minor's age is checked against the state age of majority table (18/21). The account is flagged for transfer at majority.
- **CLI-BR-004** Joint accounts need 2–4 owners with a registration type (JTWROS, TIC, community property). TIC needs ownership percentages summing to 100.00.
- **CLI-BR-005** Margin accounts (MG) need: a signed margin agreement date, a non-IRA registration, liquid net worth ≥ $25,000, and risk tolerance ≥ 3. IRAs cannot be margin (Reg T). They may get "limited margin" only for settlement purposes, which is not modelled.
- **CLI-BR-006** Advisory accounts (AD) need an advisory agreement, an ADV Part 2 delivery date, a fee schedule ID (FEE validates it), and an active primary advisor in ADV (`ADVSP005` check) with a series-65/66 flag.
- **CLI-BR-007** Duplicate check: same TIN hash + DOB → existing client is returned (`1007` duplicate) unless the request flag `FORCE-NEW` comes with Compliance approval.

### 4.2 CIP, KYC and AML
- **CLI-BR-020 CIP verification** (simulated): score = name match (40) + DOB match (30) + address match (20) + TIN valid (10). ≥ 80 verified; 60–79 documentary verification required; < 60 rejected. Accounts stay restricted (`RST-CIP`, no withdrawals, no trading except liquidations) until verified, for up to 30 calendar days, then the account is closed.
- **CLI-BR-021 Watchlist screening.** Fuzzy name match on the synthetic list (normalised, Jaro-Winkler ≥ 0.92, or exact on DOB+name token set). A hit puts `AML=RV` and an alert in the Java Surveillance Dashboard. A true match by the Compliance decision → `BL` (account frozen, restriction `RST-OFAC`).
- **CLI-BR-022 AML risk rating** = Σ factor points: PEP +40; high-risk jurisdiction +30; entity with bearer shares +30; cash-intensive occupation +15; non-resident alien +10; expected wires > $1M/yr +15; account age < 90 days +5. 0–24 LOW, 25–49 MEDIUM, ≥ 50 HIGH. HIGH needs Enhanced Due Diligence approval (role `CMP-AML`).
- **CLI-BR-023 Periodic review:** HIGH every 12 months, MEDIUM 24, LOW 36. Overdue by > 30 days → restriction `RST-KYC` (buys blocked in ORD-BR-015).
- **CLI-BR-024 Investment profile currency:** the profile must be refreshed every 36 months or on a material change. Stale profile → suitability warning ORD-BR-033.
- **CLI-BR-025 Tax documentation:** US persons need a certified W-9. A missing or uncertified TIN → backup withholding flag (CPA/CSH withhold 24%). Non-US persons need a W-8BEN valid until the end of the 3rd calendar year after signing. On expiry → NRA withholding 30% default.

### 4.3 Restrictions and status
- **CLI-BR-030 Restriction codes:** `RST-CIP`, `RST-OFAC`, `RST-KYC`, `RST-LEGAL` (court order), `RST-DECD` (deceased: buys blocked, sells need estate docs), `RST-90D` (Reg T freeze, set by RSK), `RST-PDT` (pattern day trader, set by RSK), `RST-ESCH` (escheatment hold). Each restriction lists the blocked functions (BUY, SELL, WDRL, TRANSFER).
- **CLI-BR-031** Account status: PENDING → OPEN → (RESTRICTED) → CLOSING → CLOSED. CLOSING needs zero positions and zero cash (or a final check issued) and no open orders, fails or pending corporate-action entitlements.
- **CLI-BR-032 Dormancy and escheatment:** no client-initiated activity for 3 years (state table, synthetic default 3) → dormant. A due-diligence letter is generated by RPT 120 days before the escheat date. Unresolved → escheatment candidate file.

### 4.4 Householding
- **CLI-BR-040** A household = clients sharing a residential address and a last name, or explicitly linked by an advisor (requires client consent flag). Max 20 accounts per household for fee aggregation (FEE-BR-021).
- **CLI-BR-041** Household AUM (for breakpoints) = Σ market value of AD accounts in the household as of the fee calculation date (from PRT).

## 5. Worked examples
| # | Case | Result |
|---|---|---|
| CLI-EX-1 | Verification digit for `AC00004417`: digits from the right 7,1,4,4,0,0,0,0. Double positions 1,3,5,7 from the right: 7→14→5, 4→8, 0, 0; add the others 1+4+0+0. Sum = 5+1+8+4 = 18 → (10 − 8) mod 10 | **2** → `AC00004417-2` (also `AC00006120-0`, `AC00003388-6`) |
| CLI-EX-2 | AML score: PEP (40) + NRA (10) + new account (5) = 55 | HIGH, EDD required |
| CLI-EX-3 | CIP: name 40 + DOB 30 + address 0 + TIN 10 = 80 | Verified |
| CLI-EX-4 | W-8BEN signed 2024-05-10 | Valid through 2027-12-31 |

## 6. Batch
| Job | Programs | Purpose |
|---|---|---|
| `JCLIKYCS` | `CLIB2200`, `CLIB2300` | Nightly re-screen of all clients against watchlist delta; AML re-score |
| `JCLIREVW` | `CLIB2400` | Periodic review due list → Java onboarding worklist |
| `JCLIACXT` | `CLIB5100` | Account extract GDG `WCP.CLI.JCLIACXT.ACCTOUT` (consumed by ORD, FEE, RPT, RSK, Java) |
| `JCLITAXD` | `CLIB3400` | W-9/W-8 expiry, backup-withholding flag file to CSH/CPA |
| `JCLIDORM` | `CLIB2500`, `CLIB3300` | Dormancy and escheatment candidates (monthly) |

## 7. Online
`CL01` client inquiry (`CLIM0100`), `CL02` account maintenance (`CLIM0200`), `CL03` household, `CL04` restriction add/remove (maker-checker), `CL05` SSI maintenance (maker-checker), `CL06` KYC review, `CL07` beneficiary, `CL08` account closure.

## 8. Stored procedure contract example — `CLISP002 OPEN-ACCOUNT`
Input: client_id, acct_type, registration, advisor_id, fee_schedule_id, lot_method, sweep_program, request_id, JSON of profile answers. Validations in order: client exists and CIP verified or pending (≤ 30 days) → CLI-BR-005/006 by type → advisor active (`ADVSP005`) → fee schedule valid (`FEESP002`) → restrictions. Output: account_no, result `0000` or `1xxx` + rule ID (for example `1005 CLI-BR-005 LIQUID NET WORTH BELOW 25000`).

## 9. Java complement
Client Onboarding Service: multi-step intake UI (Thymeleaf), document upload to object storage, e-sign (simulated), approval queue (Branch Manager → Compliance for HIGH risk), then calls `CLISP001`/`CLISP002`/`CLISP005`. Holds **draft applications only**. Once submitted, CLI is the record.

## 10. Acceptance
GS-10 onboarding end to end via SP; GS-11 OFAC hit freezes account and blocks an order; GS-12 margin account rejected for liquid NW < 25,000.
