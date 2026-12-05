# WealthCore — Software Requirements Specification
**Version 2.0 — Consolidated and Elaborated** · TerraFortuna Technologies Pvt. Ltd. · Apache License 2.0
**Status:** Baseline for implementation by developers and AI-assisted coding tools
**Supersedes:** v1.11 Consolidated (all v1.11 requirements kept, see §1.4 and Appendix B)

> Sample inventory from TerraFortuna Technologies Pvt. Ltd. All companies, tickers, CUSIPs, people, accounts and market data in this specification are **synthetic** unless marked otherwise. Regulatory parameters (Section 31 fee rate, FINRA TAF, Reg T percentages, IRS thresholds) are **illustrative defaults held in reference tables**, so they can be updated without code changes. This is not legal, tax or regulatory advice.

---

## 0. Document Control

### 0.1 Volume set
| # | File | Content |
|---|---|---|
| 00 | `00-master-srs.md` | This document: estate architecture, ownership, standards, targets, acceptance criteria, traceability |
| 01 | `01-common-trade-record.md` | The `WCTRDREC` common trade record, stage by stage, with three golden trades |
| 02 | `02-end-to-end-flows.md` | Order-to-settlement, corporate-action lifecycle, end of day, month end, year end |
| 03 | `03-java-estate.md` | Java/Spring Boot applications, APIs, events, Spring Batch, stored-procedure calls |
| 04 | `04-windows-runtime.md` | Local Windows runtime: GnuCOBOL, GixSQL, VSAM/GDG simulation, CICS simulation, orchestrator |
| 05 | `05-test-data-and-golden-scenarios.md` | Synthetic data model, volumes, generators, golden scenarios with expected numbers |
| 06 | `06-security-and-controls.md` | Roles, RACF-style profiles, maker-checker, segregation of duties, 17a-4 retention |
| 07 | `07-batch-operations.md` | JCL/PROC standards, CA 7 streams, GDG lifecycle, backup hierarchy, checkpoint/restart |
| apps | `apps/REF.md` … `apps/ADV.md` | One volume per application (16), each with numbered business rules, formulas and worked examples |
| — | `copybooks/WCTRDREC.cpy` | Generated common trade record copybook |
| — | `tools/golden_calcs.py`, `tools/golden-values.json` | Script that recomputes every worked-example number, and its output |
| — | `source/` | The v1.11 text as received |

### 0.2 Change log
| Ver | Date | Change |
|---|---|---|
| 1.11 | — | Consolidated baseline (owner) |
| 2.0 | 2026-12-05 | **C-01** US market model added: NYSE/NASDAQ, SEC/FINRA, USD, T+1, NYSE holiday and early-close calendar. |
| | | **C-02** Numbered business rules (`<APP>-BR-nnn`), formulas, edge cases and worked examples for all 16 applications, ADV at the same depth as the rest. |
| | | **C-03** Common trade record `WCTRDREC` (LRECL 3000) added, filled in stage by stage from ORD to REC, with golden trades GT-001/002/003. |
| | | **C-04** Ownership overlaps resolved: CLI owns client/account master (Java Client Onboarding = intake/workflow); ADV owns advisor master (Java Advisor Management = UI/workflow); RPT owns official reports (Java Reporting Portal = view/distribute/analytics). |
| | | **C-05** Missing capabilities placed inside the existing 16 applications, so the estate architecture is unchanged: pricing/market data → REF; tax lots/cost basis/wash sale → POS; Reg T margin → RSK+CSH; confirms → TRD; statements/1099 → RPT; KYC/AML/suitability → CLI+ORD; read-only surveillance → Java. |
| | | **C-06** Dataset-naming contradiction fixed: v1.11 §9.1 said the third qualifier is the producing JCL job, but its example showed the PROC form `PXXXABCD`. The third qualifier is now the **job name `JXXXABCD`**. |
| | | **C-07** Backup calendar completed: weekly = every 5 business days, monthly = every 4 weekly cycles, **yearly = 13 monthly archives**. Retention: 10 daily, 8 weekly, 13 monthly, 7 yearly generations. |
| | | **C-08** "OOPS" stored-procedure wording replaced by the standard description of COBOL programs running as DB2 external stored procedures (§8). |
| | | **C-09** Local runtime approach fixed: GixSQL precompile against PostgreSQL 16; simulated CICS/BMS layer, labelled illustrative. |
| | | **C-10** Security and controls added: roles, RACF-style profiles, maker-checker, segregation of duties, SEC 17a-4 retention. |
| | | **C-11** Synthetic test data volumes and golden scenarios with expected numbers added, so acceptance can be measured. |
| | | **C-12** Technology pins: Java 21, Spring Boot 3.x, Maven, Thymeleaf, ActiveMQ Artemis, PostgreSQL 16, with DB2 dialect notes. |
| | | **C-13** Inventory targets are floors, raised where the business logic supports it (COBOL programs ≥ 584, v1.11 floor 300). No filler. |

### 0.3 Conventions
- **SHALL** = mandatory; **SHOULD** = expected unless the volume says why not; **MAY** = optional.
- Requirement IDs: `WC-<area>-nnn` for estate-level requirements in this document; `<APP>-BR-nnn` for business rules; `<APP>-FR-nnn` functional; `<APP>-DR-nnn` data; `<APP>-IR-nnn` interface; `<APP>-NFR-nnn`.
- Each rule maps to one or more implementing programs. The implementation SHALL place the rule ID in a comment at the paragraph or method that implements it (for example `*> RULE ORD-BR-031`), so rule discovery tools can trace rules to code.
- Worked examples are recomputed by `tools/golden_calcs.py`. If a number in the text and the script disagree, the script wins and the text is a defect.

---

## 1. Introduction

### 1.1 Purpose (v1.11 §1.1 kept)
WealthCore is a simulated enterprise securities-processing and wealth-management application estate representing a mature financial institution. It combines mainframe and distributed Java applications and demonstrates the complexity, dependencies, operational processes and business rules of large investment banks and wealth managers. Objectives (all kept from v1.11):
1. Build a realistic multi-application financial processing estate.
2. Provide substantial mainframe COBOL, DB2, VSAM, CICS and JCL source.
3. Provide complementary Java and Spring Boot applications.
4. Demonstrate end-to-end business processes across applications.
5. Support legacy application discovery and reverse engineering.
6. Enable AI-assisted business-rule discovery and documentation.
7. Support mainframe modernization and migration experiments.
8. Demonstrate batch scheduling, execution, checkpoint, restart and recovery.
9. Provide realistic data lineage, application dependencies and interfaces.
10. Enable functional comparisons between legacy and modern implementations.

**v2.0 addition WC-GEN-001:** The estate SHALL be dense in discoverable business logic. Each application SHALL carry the rules in its volume as executable code. "Pass-through" programs that only move data are allowed only where a real estate has them (for example, a sort and reformat step), and they SHALL NOT count toward more than 15% of an application's program target.

### 1.2 Audience
Modernization practitioners (discovery, reverse engineering, rule mining, COBOL→Java migration, test-equivalence work), architects, and AI coding tools that will generate the estate from this specification.

### 1.3 Scope
In scope: the 16 mainframe application groups (§3.1), the complementary Java estate (§3.2), interfaces, batch, online, data, controls, local Windows runtime, test data, documentation and licensing. Out of scope: real market connectivity, real client data, production-grade security hardening, and real regulatory filing transmission. Filings are produced as files only.

### 1.4 Incorporation by reference (requirement preservation)
**WC-GEN-002:** Every requirement of v1.11 stays in force (v1.11 §28.3). Where v2.0 restates a v1.11 requirement, the restatement adds detail and does not narrow it. Where v2.0 and v1.11 differ, **the stricter or larger requirement governs**, except for the corrections listed in change log C-06, C-07 and C-08. Appendix B maps every v1.11 section to its v2.0 location.

### 1.5 Design principles (v1.11 §1.3 kept, elaborated)
| v1.11 principle | v2.0 elaboration |
|---|---|
| Mainframe is the authoritative core financial processing platform | Every book-of-record entity has exactly one mainframe owner (§3.3). Java never writes an owned table directly. It calls a COBOL DB2 stored procedure or sends an MQ-style message that a mainframe program validates and applies. |
| Java complements the mainframe | Java provides workflow, UI, document handling, API exposure, event fan-out, analytics, read-only surveillance and **shadow** re-implementations for legacy/modern comparison. Shadow results are never books of record. |
| Processes connected across application boundaries | See `02-end-to-end-flows.md` and the `WCTRDREC` lineage in `01-common-trade-record.md`. |
| Data ownership explicit | §3.3 ownership matrix. |
| Business rules in executable code and documented specs | Rule IDs in code (§0.3), rule catalogs per volume. |
| Batch realistic and recoverable | `07-batch-operations.md`: checkpoint every N commits, restart from last committed key, GDG rollback. |
| Traceable via business dates, run IDs and transaction IDs | §7.2. |
| Local execution on Windows | `04-windows-runtime.md`. |
| Synthetic data and illustrative conventions identified | Banner text in every artifact header; `ILLUSTRATIVE` tag on simulated components. |
| Elaborate per application without changing estate architecture | All new capabilities are placed inside existing applications (C-05). |

---

## 2. Business Domain and US Market Model

### 2.1 Domain (v1.11 §1.2 kept)
Retail and institutional clients; financial advisors and advisor teams; brokerage and investment accounts; equities, fixed income and other securities; trade execution and allocation; settlement and custody; portfolio and position management; corporate actions; cash management; risk management; general ledger and accounting; fees and advisor compensation; reconciliation and reporting.

### 2.2 Market model
| Item | Model |
|---|---|
| Venues | NYSE (MIC XNYS), NASDAQ (XNAS), NYSE Arca (ARCX), plus an internal crossing venue `XTFX` (synthetic) |
| Currency | USD only. FX fields exist but are fixed at 1.0 (reserved for future use) |
| Regulators (modelled) | SEC (Rule 15c3-3 customer protection, 15c3-1 net capital, 10b-10 confirms, 17a-3/17a-4 records, Reg SHO, Section 31), FINRA (Rule 2111 suitability, Reg BI care obligation, 4210 margin, TAF, 3310 AML), FRB Reg T, IRS (1099-B/DIV/INT, wash sale §1091, backup withholding) |
| Settlement | T+1 regular way for equities, corporate and municipal bonds; T+1 for US Treasuries (same day/cash settlement optional); mutual funds T+1 |
| Ex-date | Under T+1, ex-date = record date for regular cash dividends (exceptions in CPA volume) |
| Clearing | Firm is a self-clearing NSCC/DTC participant (synthetic participant **0947**). Equities settle via CNS, bonds via DTC trade-for-trade, Treasuries via FICC/Fed (simulated) |
| Trading hours | 09:30–16:00 ET; early close 13:00 ET; extended-hours orders flagged but executed only in the regular session in this simulation |

### 2.3 Business calendar (REF owned)
**WC-CAL-001:** Business days are Monday–Friday excluding NYSE holidays. The 2026 calendar seeded by REF (illustrative, check against the published NYSE calendar before use):

| Date | Event |
|---|---|
| 2026-01-01 | New Year's Day (closed) |
| 2026-01-19 | Martin Luther King Jr. Day (closed) |
| 2026-02-16 | Washington's Birthday (closed) |
| 2026-04-03 | Good Friday (closed). Bond market closure modelled per the SIFMA flag in REF |
| 2026-05-25 | Memorial Day (closed) |
| 2026-06-19 | Juneteenth (closed) |
| 2026-07-03 | Independence Day observed (closed) |
| 2026-09-07 | Labor Day (closed) |
| 2026-11-26 | Thanksgiving (closed) |
| 2026-11-27 | Early close 13:00 ET |
| 2026-12-24 | Early close 13:00 ET |
| 2026-12-25 | Christmas (closed) |

**WC-CAL-002:** `ADD-BUS-DAYS(date, n)` and `PRIOR-BUS-DAY(date)` are provided by the REF subroutine `REFU0010` and SP `REFSP010`. No program may hard-code holidays.
**WC-CAL-003:** On early-close days the EOD cut-off moves from 16:15 to 13:15 ET, and CA 7 start triggers shift by the same offset.

### 2.4 Numeric precision and rounding standard
| Quantity | Internal representation | Rounding |
|---|---|---|
| Money amounts | `S9(13)V99 COMP-3` | ROUND HALF-UP to cent at each **defined rounding point** only |
| Prices | `S9(9)V9(6) COMP-3` | Average price kept to 6 dp internally, shown to 4 dp on confirms |
| Quantities | `S9(13)V9(4) COMP-3` | Fractional shares allowed for DRIP and mutual funds only |
| Rates/percentages | `S9(3)V9(8) COMP-3` | No rounding until applied |
| Regulatory fees | — | Rounded **up** to the next cent (Section 31, TAF) |
| Allocations | — | Largest-remainder method; residual cent(s) go to the largest leg, or the primary advisor for splits |

**WC-NUM-001:** COBOL arithmetic SHALL use `ROUNDED` (default mode NEAREST-AWAY-FROM-ZERO, the same as half-up for positive values) at rounding points. Java shadow code SHALL use `BigDecimal` with `RoundingMode.HALF_UP`, and `RoundingMode.CEILING` for regulatory fees. `double` is forbidden for money.
**WC-NUM-002:** Intermediate results SHALL carry at least 10 decimal places (COBOL `COMPUTE` with intermediate fields `V9(10)`).

---

## 3. Estate Architecture

### 3.1 Mainframe application groups (system of record)
| Code | Application | Owns (book of record) | Key capabilities (v2.0 additions in *italics*) | Program target |
|---|---|---|---|---:|
| REF | Reference & Market Data | Security master, calendars, *prices*, rates, fee/regulatory parameters, codes | Security setup, *EOD pricing, price validation, stale/tolerance checks*, corporate identifiers, day-count | 30 |
| CLI | Client & Account Master | Clients, accounts, households, *KYC/AML profile*, SSIs, beneficiaries | Account lifecycle, *CIP/KYC, OFAC screening, risk rating*, restrictions | 38 |
| ORD | Order Management | Orders | Order capture/validation, *suitability/Reg BI checks*, buying power, routing, blocks | 40 |
| TRD | Trade Processing | Trades, executions, allocations | Executions, average price, allocation, commission and fees, *10b-10 confirms*, cancels/corrections | 42 |
| STL | Settlement & Clearing | Settlement instructions, fails | T+1 dating, CNS/DTC instructions, fails, *Reg SHO close-out, buy-ins*, ACATS | 44 |
| POS | Positions & Tax Lots | Positions, *tax lots, cost basis* | TD/SD positions, *lot relief methods, wash sale, covered/noncovered* | 40 |
| CPA | Corporate Actions | Corporate-action events, entitlements, elections | Announcements, entitlements, elections, *fractional cash-in-lieu, withholding*, basis adjustments | 40 |
| CSH | Cash Management | Cash balances, cash movements, sweep | Cash ledger, sweep, *margin debit and interest*, wires/ACH, journals | 34 |
| CUS | Custody & Safekeeping | Depository/segregation positions | Locations (DTC/Fed/vault/transfer), *15c3-3 possession and control*, segregation | 30 |
| PRT | Portfolio Management | Portfolios, models, valuations, performance | Valuation, *TWR/MWR performance*, models, drift and rebalancing, *concentration* | 34 |
| RSK | Risk & Margin | Risk limits, margin requirements, exposures | *Reg T and FINRA 4210 margin, house calls*, concentration, *parametric VaR*, credit exposure | 36 |
| GLX | General Ledger | Chart of accounts, journals, balances | Posting engine, templates, subledger to GL, accruals, period close, trial balance | 38 |
| REC | Reconciliation | Recon runs, breaks | Matching engine, tolerances, break aging, mainframe vs Java recon | 32 |
| FEE | Fees & Billing | Fee schedules, invoices | Commission schedules, tiered AUM fees, proration, householding, billing | 30 |
| RPT | Reporting | Official reports | *Statements, confirms print, 1099-B/DIV/INT*, regulatory extracts, MIS | 40 |
| ADV | Advisor Compensation & Attribution | **Advisor master**, teams, splits, payout | Production credit, *split attribution, payout grids, clawbacks, deferred comp* | 36 |
| | | | **Total COBOL program floor** | **584** |

> **Assumption A-01:** The application names above come from the codes and capabilities in the v1.11 excerpt and the owner's conversation. Where v1.11 §3 gives different long names, the v1.11 names govern and the codes stay as they are.

### 3.2 Java estate (complementary)
Full detail is in `03-java-estate.md`.

| Java application | Role | Mainframe touchpoint |
|---|---|---|
| Client Onboarding Service | Intake, document capture, e-sign, approval workflow | `CLISP001` create client, `CLISP002` open account, `CLISP005` KYC result |
| Advisor Management Service | UI/workflow for advisor setup, teams, split agreements | `ADVSP001`–`ADVSP006` |
| Reporting Portal | View and distribute RPT outputs; analytics on extracts | Reads RPT extract files and object store; **never** generates official reports |
| Advisor Workstation / Order Entry Portal | Order ticket UI, pre-trade checks display | `ORDSP001` submit order (suitability runs on the mainframe) |
| Market Data Gateway | Receives vendor price files (simulated), normalises them, lands files for REF | Writes the inbound file `WCP.REF.JREFPRCL.PRICEIN` |
| Integration Event Hub | Bridges MQ queues to events (Artemis), outbox relay | `WCTRDREC` events per stage |
| Surveillance Dashboard (read-only) | Trade surveillance patterns, AML alerts, concentration views | Read replicas / extracts only |
| Operations Console | Batch monitoring, CA 7 status mirror, restart requests (maker-checker) | Job status files, run-control table `WCRUNCTL` |
| Document Service | Object storage abstraction (local filesystem adapter) for statements, confirms, KYC docs | Receives RPT print streams |
| Shadow Calculation Services | Java re-implementations of selected rule sets (accrued interest, commission, AUM fee, payout grid, lot relief) for legacy/modern comparison | Compared by REC (`JRECSHDW`) |
| Spring Batch Analytics | Performance attribution analytics, data-quality profiling, extract publishing | Consumes GDG extracts |

### 3.3 Data ownership matrix
**WC-OWN-001:** Exactly one owner per entity. Others read through views, extracts, SPs or events. Writes from a non-owner go only through the owner's SP or inbound queue.

| Entity | Owner | Writers (via) | Main readers |
|---|---|---|---|
| Security master, prices, calendar, parameters | REF | Market Data Gateway (file → `JREFPRCL`) | All |
| Client, account, household, KYC profile, SSI | CLI | Client Onboarding (CLISP001–009) | ORD, TRD, STL, FEE, RPT, RSK |
| Advisor, team, rep code, split agreement, grid | ADV | Advisor Mgmt Service (ADVSP001–006) | TRD, FEE, RPT, GLX |
| Order | ORD | Order Entry Portal (ORDSP001), CICS `OE01` | TRD, Surveillance |
| Execution, trade, allocation, confirm | TRD | Execution file / FIX drop copy | STL, POS, CSH, GLX, FEE, ADV, RPT |
| Settlement instruction, fail | STL | — | CUS, CSH, REC |
| Position, tax lot | POS | — | PRT, RSK, RPT, CPA |
| Corporate-action event, entitlement, election | CPA | Client elections via Java → `CPASP004` | POS, CSH, RPT |
| Cash balance, movement, sweep | CSH | Wires via Java → `CSHSP003` (maker-checker) | RSK, GLX, RPT |
| Depository/segregation position | CUS | Depository statement files | REC, RSK |
| Portfolio/model/valuation/performance | PRT | Model changes via Java → `PRTSP002` | RPT, Reporting Portal |
| Margin requirement, limit, exposure | RSK | Limit changes via Java → `RSKSP003` | ORD, CSH |
| Chart of accounts, journals, balances | GLX | All subledgers via posting interface file `GLPOSTIN` | RPT, REC |
| Recon runs, breaks | REC | Break workflow actions via Java → `RECSP004` | Ops Console |
| Fee schedules, invoices | FEE | Schedule maintenance via CICS `FE01` | CSH, GLX, ADV, RPT |
| Official reports (statements, confirms, 1099, regulatory) | RPT | — | Reporting Portal (view/distribute), Document Service |

### 3.4 Integration patterns
| Pattern | Use | Standard |
|---|---|---|
| COBOL DB2 stored procedure | Synchronous Java → mainframe validation/writes | §8 |
| MQ-style queue (Artemis queue on local) | Asynchronous commands; one queue per owner `WC.<APP>.IN.<FUNCTION>` | Persistent, exactly-once by idempotency key |
| Event topic | Fan-out of state changes `WC.EVT.<APP>.<ENTITY>.<VERB>` | Carries the `WCTRDREC` image (base64 EBCDIC on z, UTF-8 JSON mirror locally) |
| Sequential file / GDG | Batch interfaces between applications | Header/trailer records with control counts and hash totals (`WCFILHDR`) |
| DB2 view / read-only extract | Reporting and analytics | Point-in-time as of business date |

---

## 4. Technology Pins (v1.11 §2 kept; versions pinned)
| Layer | Reference (z/OS) | Local (Windows) |
|---|---|---|
| COBOL | IBM Enterprise COBOL 6.x conventions | GnuCOBOL 3.2 (`-std=ibm-strict` where practical). **Never presented as Enterprise COBOL** (v1.11 §2.2) |
| Embedded SQL | DB2 for z/OS 13 precompiler/coprocessor | GixSQL precompiler → PostgreSQL 16 |
| VSAM | KSDS/ESDS/RRDS via IDCAMS | GnuCOBOL indexed files (VBISAM/BDB), IDCAMS-subset emulator |
| CICS/BMS | CICS TS 6.x, BMS | Simulated CICS layer (`wc-cicssim`), **ILLUSTRATIVE** |
| JCL/PROCs/SORT | z/OS JCL, DFSORT | Python JCL-subset interpreter, sort emulator |
| Scheduler | CA 7 (samples) | Python orchestrator reading converted CA 7 definitions |
| Java | Java 21 LTS, Spring Boot 3.3+, Spring Batch 5, Spring JDBC | Same |
| Build | Maven 3.9 (multi-module) | Same; COBOL build via `wcbuild.py` |
| UI | Thymeleaf + HTMX (server-rendered) | Same |
| Messaging | IBM MQ (reference) | ActiveMQ Artemis 2.x (JMS 3 / Jakarta) |
| Database | DB2 for z/OS | PostgreSQL 16. Dialect notes: `04-windows-runtime.md` §5 |
| Object storage | — | S3-style abstraction, local filesystem adapter |

---

## 5. Inventory Targets (floors)
**WC-INV-001:** Targets are minimums (v1.11 counts are floors). Each component SHALL implement real rules from its application volume. Filler is forbidden (v1.11 §28.1).

| Artifact | v2.0 floor | Basis |
|---|---:|---|
| COBOL programs (batch + online + SP + subroutine) | **584** | Per-app targets in §3.1; program families in each volume |
| of which COBOL DB2 stored procedures | 96 | ≥ 6 per application (100 listed in the volumes) |
| of which CICS online programs | 80 | ≥ 5 per application (CLI, ORD, TRD, CSH, ADV ≥ 8); 102 transactions listed in the volumes |
| Copybooks (record layouts, working storage, linkage) | 420 | |
| DCLGENs | = DB2 table count | |
| DB2 tables | 190 | ≥ 8 per app, plus shared |
| DB2 views | 60 | |
| VSAM clusters | 112 | ≥ 7 per app (v1.11 "significant VSAM coverage") |
| JCL jobs (`JXXXABCD`) | 460 | |
| Catalogued PROCs (`PXXXABCD`) | 130 | |
| SORT control-card members | 150 | |
| GDG bases | 220 | |
| CICS transactions | 80 | |
| BMS mapsets | 64 | |
| CA 7 job definitions | = JCL jobs; 24 streams | |
| Java applications / modules | 11 / 40 | `03-java-estate.md` |
| Spring Batch jobs | 30 | |
| REST endpoints | 120 | |
| Event types | 70 | |
| Business rules documented (`*-BR-*`) | 900 | ≥ 50 per application in code; key rules written out in each volume |
| Golden scenarios | 51 | `05-test-data-and-golden-scenarios.md` (GS-01 … GS-51) |

> **Assumption A-02:** v1.11 inventory targets were not available verbatim. If any v1.11 target is higher than a figure above, the v1.11 figure governs (WC-GEN-002).

---

## 6. Naming Standards
| Object | Pattern | Example |
|---|---|---|
| COBOL program | `AAA` + type + `nnnn` (8 chars). Type: B batch, O online, S stored procedure, U subroutine, R report, X utility | `TRDB2100` average price, `ORDO0100` order entry, `CLISP001`* |
| Stored procedure program | `AAASPnnn` (SP programs use `SP` in place of type+digit) | `CLISP001` |
| Copybook | `AAA` + `C` + 4 mnemonic, or shared `WC` + 6 | `TRDCEXEC`, `WCTRDREC` |
| DCLGEN | `D` + table short name (8) | `DTRDEXEC` |
| DB2 table | `AAA_<ENTITY>` (schema `WC<env>`) | `TRD_EXECUTION` |
| VSAM cluster | `WCP.AAA.<FUNC>.KSDS` | `WCP.POS.LOTMAST.KSDS` |
| JCL job | `J` + `AAA` + 4 function chars | `JTRDAVGP` |
| PROC | `P` + `AAA` + 4 function chars | `PTRDAVGP` |
| Dataset | `HLQ.AAA.JAAAFFFF.<DDNAME>[.GnnnnV00]`. **Qualifier 3 = producing JCL job** (C-06) | `WCP.TRD.JTRDAVGP.TRDOUT.G0042V00` |
| GDG base | Dataset name without the generation | `WCP.TRD.JTRDAVGP.TRDOUT` |
| CICS transaction | 4 chars: 2-char app mnemonic + 2 | `OE01` (ORD), `CL01` (CLI) |
| BMS mapset | `AAAM` + nnnn | `ORDM0100` |
| Java package | `com.terrafortuna.wealthcore.<app>` | `com.terrafortuna.wealthcore.onboarding` |
| Queue / topic | `WC.<APP>.IN.<FUNC>` / `WC.EVT.<APP>.<ENTITY>.<VERB>` | `WC.EVT.TRD.TRADE.ALLOCATED` |
| HLQ by environment | `WCP` prod, `WCQ` QA, `WCD` dev, `WCL` local | |

---

## 7. Data Architecture Standards

### 7.1 Shared copybooks
| Copybook | Purpose |
|---|---|
| `WCTRDREC` | Common trade record (LRECL 3000), see volume 01 |
| `WCRUNCTL` | Run control: run ID, business date, job, step, status, restart key, commit count, control totals |
| `WCBUSDT` | Business-date record: current, prior, next business date, month-end flag, year-end flag, early-close flag |
| `WCFILHDR` | File header/trailer: file ID, business date, run ID, record count, hash total (sum of amounts), hash of keys |
| `WCERRREC` | Error/reject record: rule ID, severity, field, value, message |
| `WCAUDREC` | Audit record: who, what, before/after image key, timestamp, terminal/API client |
| `WCAMTWRK` | Arithmetic work fields at 10 dp for rounding points |

### 7.2 Traceability identifiers
| ID | Format | Example |
|---|---|---|
| Business date | `YYYYMMDD` from `WC_BUSINESS_DATE` (REF) | `20260316` |
| Run ID | X(16): `R` + `YYMMDD` business date + 8-char job/transaction + 1-char run sequence (1–9, A–Z) | `R260316JTRDAVGP1` |
| Trade ID | `WC` + trade date + `ORD`/`TRD` + 7-digit seq | `WC20260316ORD0000417` |
| Correlation ID | UUID v4 | Shared by Java events and the mainframe audit trail |

**WC-TRC-001:** Every output record, journal line and report line SHALL carry the business date and run ID of the run that produced it.
**WC-TRC-002:** Every file SHALL carry `WCFILHDR` header/trailer. The consumer SHALL check the record count and hash total before processing, and SHALL abend with user code `U0100` on a mismatch.

---

## 8. COBOL DB2 Stored Procedures
**WC-SP-001:** Stored procedures are COBOL programs defined to DB2 as **external** stored procedures and run in a WLM-managed address space. (This replaces the v1.11 "OOPS" wording, C-08.)

```sql
-- Illustrative DDL (DB2 for z/OS)
CREATE PROCEDURE WCP.CLISP002
  ( IN  P_CLIENT_ID     CHAR(10)
  , IN  P_ACCT_TYPE     CHAR(2)
  , IN  P_ADVISOR_ID    CHAR(8)
  , IN  P_REQUEST_JSON  VARCHAR(8000)
  , OUT P_ACCOUNT_NO    CHAR(10)
  , OUT P_RESULT_CODE   CHAR(4)
  , OUT P_RESULT_MSG    VARCHAR(254) )
  EXTERNAL NAME CLISP002
  LANGUAGE COBOL
  PARAMETER STYLE GENERAL WITH NULLS
  MODIFIES SQL DATA
  WLM ENVIRONMENT WCPWLM01
  COMMIT ON RETURN NO
  DYNAMIC RESULT SETS 1
  PROGRAM TYPE MAIN
  SECURITY DB2;
```
| Rule | Requirement |
|---|---|
| WC-SP-002 | The result contract is `P_RESULT_CODE` `0000` ok, `1xxx` business reject (rule ID in message), `8xxx` technical. Business rejects SHALL NOT raise an SQLSTATE. Technical errors SHALL set SQLSTATE `38Wxx`. |
| WC-SP-003 | The caller owns the commit (`COMMIT ON RETURN NO`). Java wraps calls in a Spring transaction. |
| WC-SP-004 | Each SP SHALL be idempotent on a caller-supplied request ID. Duplicates return the original result (table `<APP>_SP_REQUEST_LOG`). |
| WC-SP-005 | The SP SHALL call the same validation paragraphs (shared copybook procedure or `CALL`ed subroutine) as the batch/online path, so there is a single rule implementation. |
| WC-SP-006 | Java invokes SPs via `CallableStatement` / `SimpleJdbcCall` (`03-java-estate.md` §4). Locally, the SP is a PostgreSQL procedure wrapper that calls the GnuCOBOL module through the `wc-spbridge` adapter (`04-windows-runtime.md` §6). |
| WC-SP-007 | Result sets SHALL be cursors declared `WITH RETURN TO CALLER`, at most 1,000 rows, paged with a continuation key. |

---

## 9. Batch, Online and Operations (summary)
Detail is in `07-batch-operations.md` (JCL/PROC/GDG/backup/CA 7/checkpoint-restart) and in each application volume.
- **Daily batch window:** online day ends at 18:00 ET; batch runs 18:30–05:00 ET; online restarts at 06:00 ET.
- **Streams:** 24 CA 7 streams (pre-open, intraday, EOD by application, month end, year end, backup).
- **Checkpoint/restart (v1.11 kept):** each updating program commits every *n* units (default 500, parameter in `WCRUNCTL`). It records the restart key and running control totals in the same unit of work, and on restart it repositions after the last committed key. The financial consistency check is that the journal debit total equals the credit total at every commit.

## 10. Security and Controls (summary)
Detail is in `06-security-and-controls.md`: 14 business roles, RACF-style profiles `WC.<APP>.<RESOURCE>`, maker-checker on 31 sensitive functions, segregation-of-duties conflict matrix, and SEC 17a-4 record retention (6 years, first 2 easily accessible) supported by the 7-yearly-generation archive (C-07).

## 11. Non-Functional Requirements
| ID | Requirement |
|---|---|
| WC-NFR-001 | EOD batch for the reference volume (5,000 clients, 8,000 accounts, ~6,000 trades/day) SHALL finish in under 45 minutes locally on a 4-core laptop. |
| WC-NFR-002 | Online/SP response under 1 second at the 95th percentile locally. |
| WC-NFR-003 | All money arithmetic is reproducible bit for bit between runs and between COBOL and the Java shadow (within 0.00). |
| WC-NFR-004 | Every rejected record is written to an error file with a rule ID; no silent drops. |
| WC-NFR-005 | Restarting any job from any checkpoint SHALL produce output identical to an uninterrupted run (golden scenario GS-30). |
| WC-NFR-006 | Logs are structured (JSON on Java; fixed-format SYSOUT on COBOL) and carry the run ID and correlation ID. |

## 12. Documentation (v1.11 §26 kept)
Documentation SHALL cover: architecture, application responsibilities, business processes, application dependencies, data dictionary, DB2 tables, stored procedures, copybooks, DCLGENs, VSAM datasets, JCL jobs, PROCs, CA 7 scheduling, CICS transactions, file interfaces, dataset naming, GDG lifecycle, backup and retention, checkpoint and restart, Java services, APIs and events, Spring Batch workloads, reconciliation, Windows runtime, and build and execution instructions. It SHALL be enough for a developer or AI-assisted reverse-engineering process to understand the estate without undocumented assumptions.
**v2.0 addition WC-DOC-001:** A generated **rule catalog** (rule ID → program/paragraph → test case) and **lineage catalog** (dataset → producing job → consuming jobs) SHALL be produced by the build.

## 13. Licensing and Attribution (v1.11 §27 kept)
All artifacts are branded sample inventory from TerraFortuna Technologies Pvt. Ltd., under Apache License 2.0. The root contains LICENSE, NOTICE, README.md, CONTRIBUTING.md, CODE_OF_CONDUCT.md, THIRD-PARTY-NOTICES, COPYRIGHT. Commercial, individual and educational use is permitted subject to Apache 2.0. Notices are retained and modifications identified where required. No requirement is introduced that downstream proprietary applications must be open sourced. Every source member starts with a banner comment:
```
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
```

## 14. Implementation Principles (v1.11 §28.1 kept)
Implement connected business functionality rather than isolated samples; keep the mainframe as the authority; keep Java complementary and clearly defined; use realistic dependencies and flows; keep naming consistent; preserve dataset and transaction lineage; demonstrate realistic batch; implement meaningful restart/recovery; give every application significant business data and VSAM coverage; provide backup/restore for important persistent datasets; keep JCL/PROC source authoritative for the batch model; support local Windows execution through the runtime abstraction; maintain application-level documentation and tests; avoid filler; preserve approved requirements in later versions.

## 15. Acceptance Criteria (v1.11 §28.2 kept, made measurable)
| # | v1.11 criterion | v2.0 measure |
|---|---|---|
| AC-01 | All application groups represented | 16 apps each meet their §3.1 program floor and ≥ 7 VSAM clusters |
| AC-02 | Mainframe core processing meaningful | Golden scenarios GS-01…GS-51 pass on the mainframe path |
| AC-03 | Java complementary | Every Java write goes through an SP or queue (static scan finds no Java DML on owned tables) |
| AC-04 | Inventory targets achieved | Build-generated inventory report ≥ §5 floors |
| AC-05 | DB2/VSAM/CICS/COBOL/JCL connected | Lineage catalog has no orphan datasets; every table is used by ≥ 1 program |
| AC-06 | JCL/PROC naming | Lint passes `J/PAAAFFFF` and dataset qualifier 3 = job |
| AC-07 | GDG lifecycle and archival hierarchy | GS-33: after 20 simulated days, generation counts match `07` §4 |
| AC-08 | VSAM data and backup per app | Each app has ≥ 1 backed-up KSDS with REPRO restore test |
| AC-09 | Backup/restore demonstrable | GS-34 restore of `POS.LOTMAST` reproduces the day-12 balances |
| AC-10 | Checkpoint/restart preserves consistency | GS-30: abend at commit 7 of `JTRDAVGP`, restart, output identical |
| AC-11 | CA 7 samples represent streams | 24 streams defined; orchestrator executes converted definitions |
| AC-12 | Windows runtime runs local jobs/streams | `wcrun stream EOD --date 20260316` completes RC ≤ 4 |
| AC-13 | Java integrates with mainframe | Onboarding → `CLISP001/002` → account visible in CLI; order from portal reaches TRD |
| AC-14 | COBOL DB2 SPs invokable from Java | Contract tests for all 96 SPs |
| AC-15 | Mainframe and Java recon comparable | `JRECSHDW` shadow comparison: 0 breaks on golden data |
| AC-16 | Advisor attribution and compensation | GT-001 payouts 30.65/17.88; GS-26 clawback −67.89 |
| AC-17 | Docs and tests cover major capabilities | Rule catalog: ≥ 90% of rules have ≥ 1 test |
| AC-18 | Licensing files present | Root file check |

## 16. Requirement Preservation and Version Control (v1.11 §28.3 kept)
Every requirement is retained in later consolidated versions unless explicitly approved for removal or replacement. Each new version starts from the latest complete consolidated SRS, incorporates new requirements into the right sections, preserves unrelated requirements, updates inventories and target counts consistently, keeps naming and architecture consistent, includes a change log, and validates that nothing was dropped (Appendix B). Application-level elaboration may add detail without changing the approved enterprise architecture.

---

## Appendix A — Glossary
**AI** accrued interest · **AUM** assets under management · **CIL** cash in lieu · **CIP** customer identification program · **CNS** NSCC Continuous Net Settlement · **DTC** Depository Trust Company · **DVP/RVP** delivery/receipt versus payment · **FTD** fail to deliver · **GDG** generation data group · **HIFO** highest-in-first-out · **KSDS** key-sequenced data set · **MWR** money-weighted return · **Reg BI** Regulation Best Interest · **Reg T** FRB Regulation T · **SSI** standing settlement instruction · **TAF** FINRA Trading Activity Fee · **T12** trailing-12-month production · **TWR** time-weighted return · **VaR** value at risk.

## Appendix B — Requirement Preservation Traceability (v1.11 → v2.0)
| v1.11 section | Topic | v2.0 location | Status |
|---|---|---|---|
| 1.1 | Purpose and 10 objectives | 00 §1.1 | Kept verbatim + WC-GEN-001 |
| 1.2 | Business domain | 00 §2.1; app volumes | Kept + US market §2.2 |
| 1.3 | Design principles | 00 §1.5 | Kept + elaborated |
| 2.1 | Mainframe reference environment | 00 §4; 07 | Kept, versions pinned |
| 2.2 | Local development environment (incl. "GnuCOBOL not Enterprise COBOL") | 00 §4; 04 | Kept + GixSQL, CICS sim |
| 2.3 | Java technology stack | 00 §4; 03 | Kept, versions pinned |
| 2.4 | Engineering tools | 00 §4; 04 §8 | Kept |
| 3.x | Application estate / groups | 00 §3.1; apps/*.md | Kept, see A-01 |
| 3.3 | Data ownership | 00 §3.3 | Kept; overlaps resolved (C-04) |
| (inventory section) | Inventory targets | 00 §5 | Kept as floors, raised (C-13; A-02) |
| (naming section) | Program/JCL/PROC naming | 00 §6; 07 §1 | Kept |
| 9.1 | Dataset naming | 00 §6; 07 §3 | **Corrected** (C-06) |
| (GDG section) | GDG lifecycle | 07 §4 | Kept + limits |
| (backup section) | Backup/archival hierarchy (daily, weekly = 5 bus. days, monthly = 4 weeks, yearly) | 07 §5 | **Completed** (C-07) |
| (CA 7 section) | CA 7 scheduling samples | 07 §6 | Kept, 24 streams |
| (CICS section) | CICS transactions and BMS | apps/*.md §Online; 04 §7 | Kept |
| (stored procedure section) | COBOL DB2 SPs and deployment profile | 00 §8 | **Reworded** (C-08) |
| (Java apps section) | Client Onboarding, Advisor Mgmt, Reporting Portal, other Java services | 03 | Kept; roles clarified (C-04) |
| (interfaces section) | File interfaces, APIs, events | 00 §3.4; 03 §5; apps/*.md §Interfaces | Kept |
| (checkpoint section) | Checkpoint/restart/recovery | 07 §7; 00 §9 | Kept |
| (reconciliation section) | Mainframe/Java reconciliation | apps/REC.md; AC-15 | Kept |
| (Windows runtime section) | Launchers, orchestration, simulation | 04 | Kept |
| (testing section) | Tests | 05 | Kept + golden scenarios (C-11) |
| 26 | Documentation | 00 §12 | Kept + WC-DOC-001 |
| 27 | Licensing and attribution | 00 §13 | Kept verbatim |
| 28.1 | Implementation principles | 00 §14 | Kept verbatim |
| 28.2 | Acceptance criteria | 00 §15 | Kept, made measurable |
| 28.3 | Requirement preservation | 00 §16; this appendix | Kept verbatim |

> **Verification step (open item O-01):** rows shown as "(… section)" refer to v1.11 content that was not available verbatim. Once the full v1.11 text is placed in `source/`, each v1.11 "shall/must" sentence should be numbered `V111-nnn` and mapped in this table. WC-GEN-002 keeps all of them in force meanwhile.

## Appendix C — Assumptions and Open Items
| ID | Item |
|---|---|
| A-01 | Application long names were inferred from codes; v1.11 names govern. |
| A-02 | v1.11 numeric targets: the higher of v1.11 and v2.0 governs. |
| A-03 | Regulatory rates are illustrative defaults in REF parameter table `REF_REG_PARAM`: Section 31 = $27.80 per $1M of sale proceeds; TAF = $0.000166/share, max $8.30 per trade; Reg T initial 50%; FINRA maintenance 25%; house maintenance 30%; backup withholding 24%; NRA withholding 30%. Update to current published values before any non-demo use. |
| A-04 | The firm is modelled as self-clearing. Introducing-broker flows are not modelled. |
| A-05 | 2026 NYSE calendar is illustrative; the Good Friday bond-market rule follows a REF flag. |
| A-06 | The golden scenarios use March 2026 business dates so that T+1, month end and quarter end are all covered by 20 trading days (2026-03-02 … 2026-03-27 plus quarter-end processing on 2026-03-31). |
| O-01 | Full v1.11 text to be supplied for line-level traceability. |

*End of WealthCore SRS v2.0 master volume.*
