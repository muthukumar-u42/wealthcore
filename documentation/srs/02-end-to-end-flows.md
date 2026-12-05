# Volume 02 — End-to-End Business Process Flows
WealthCore SRS v2.0 · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

All times are US Eastern (ET), the market's time zone. Business dates come from REF `WCBUSDT`. Every step lists the owning application, a representative component, and the data it hands on, so the AI build can wire the dependencies explicitly.

## 1. Order-to-Settlement (OTS) — anchored on GT-001

```mermaid
sequenceDiagram
  participant AW as Advisor Workstation (Java)
  participant ORD
  participant CLI
  participant RSK
  participant TRD
  participant STL
  participant POS
  participant CSH
  participant GLX
  participant ADV
  participant REC
  AW->>ORD: ORDSP001 submit (BUY 1,250 TFAC LM 42.25)
  ORD->>CLI: account/KYC/restrictions (read, CLISP006)
  ORD->>RSK: buying power (RSKSP001, margin accts only)
  ORD-->>AW: NW→SA (PA), correlation id
  ORD->>TRD: route; fills return via WC.TRD.IN.EXEC
  TRD->>TRD: PF, PF, FL → EOD JTRDAVGP (BK) → JTRDCONF (CF)
  TRD->>STL: trade-record GDG → JSTLINST (IS, S = T+1)
  TRD->>POS: JPOSTDUP (LO)
  TRD->>GLX: GLPOSTIN TD journal (JP)
  STL->>STL: S: JSTLSETL (ST)
  STL->>CSH: JCSHSETL (CM, sweep redemption)
  CSH->>GLX: SD journal (JP)
  REC->>REC: JRECTRDS (MT)
  ADV->>ADV: month end JADVPAYC (PA)
  REC->>REC: JRECLIFE (CL)
```

| # | When | App | Component | Action | Hand-off |
|---|---|---|---|---|---|
| 1 | T 09:42 | Java → ORD | `ORDSP001` | Capture; create `WCTRDREC` (NW) | `ORD_ORDER`, record header |
| 2 | T 09:42 | ORD | `ORDU1000`–`1700`, `ORDB1100` | Edits, restrictions, BP, suitability (SA) | `ORD_CHECK_RESULT` |
| 3 | T 09:42 | ORD | `ORDO0300` | Route (RT) | Venue sim |
| 4 | T 09:42–10:31 | TRD | `TRDO1200` | Fills (PF, PF, FL) | `TRD_EXECUTION` |
| 5 | T 18:45 | TRD | `JTRDAVGP` | Avg price, allocation, charges, split (BK) | `TRD_TRADE`, record TRD section |
| 6 | T 19:10 | TRD/RPT | `JTRDCONF` → `JRPTCONF` | Confirm (CF), print stream | Document Service |
| 7 | T 19:20 | STL | `JSTLINST` | Instruction, S = 2026-03-17, CNS (IS) | `STL_INSTRUCTION` |
| 8 | T 19:20 | POS | `JPOSTDUP` | TD position, lot open (LO) | `POS_TAX_LOT` |
| 9 | T 19:40 | GLX | `JGLXPOST` | TD journal (JP) | `GLX_JOURNAL` |
| 10 | T 20:00 | STL | `JSTLCNSP` | CNS projection, net +350 TFAC | `STL_CNS_POSITION` |
| 11 | T 21:00 | PRT/RSK | `JPRTVALU`, `JRSKMRGN` | Valuation with the new TD position | |
| 12 | S 06:30 | STL | `JSTLSETL` | CNS settlement (ST) | settled-trade file |
| 13 | S 06:45 | CUS | `JCUSDTCL`, `JCUSSTKR` | DTC position +; stock record proof | |
| 14 | S 07:00 | CSH | `JCSHSETL` | Sweep redemption 52,843.72 (CM) | `CSH_MOVEMENT` |
| 15 | S 07:15 | GLX | `JGLXPOST` | SD journals (JP) | |
| 16 | S 18:30+ | POS | `JPOSSDRL` | SD position roll | |
| 17 | S EOD | REC | `JRECTRDS`, `JRECPOSN`, `JRECCASH` | Matched (MT) | `REC_MATCH` |
| 18 | Month end | ADV | `JADVACCR`, `JADVPAYC` | Payout 30.65 / 17.88 (PA) | `ADV_PAYOUT` |
| 19 | Month end | REC | `JRECLIFE` | Lifecycle close (CL) | |

**Exception branches:** SR (suitability fail) → order rejected, record terminal. FD (fail) → `02` §1.1. CX (cancel) → volume 01 §5, GT-003.

### 1.1 Fail-and-cancel branch (GT-003)
S 2026-03-17 `JSTLFAIL` FD (RSTR) → `JSTLCLOS` puts it on the close-out list (deadline 03-20) → 03-18 TRD `TR06/TR07` cancel (maker-checker) → POS LI, CSH reversal, GLX mirror and error-account journal, ADV clawback → 03-19 buy-in (house trade through ORD/TRD with account `ERR00001`) → 03-20 settlement of the buy-in, the fail is closed (BI→ST) → REC proves 1220 = 0 → CL.

## 2. Corporate-Action Lifecycle

```mermaid
flowchart LR
  A[Vendor announcements x2] --> B[CPA scrub JCPAANNL]
  B -->|confirmed| C[Event calendar]
  C --> D[Ex-date JCPAEXDT: REF price-adjust flag, ORD GTC adjust]
  D --> E[Record date JCPARCDT: settled holder snapshot from POS]
  E --> F[Entitlements JCPAENTL]
  F --> G{Elective?}
  G -->|yes| H[Elections via Java CPASP004; deadline JCPAELEC; proration]
  G -->|no| I[Pay date JCPAPAYD]
  H --> I
  I --> J[POS lots/basis JPOSCABS]
  I --> K[CSH cash, withholding]
  I --> L[GLX journals]
  I --> M[RPT 1099-DIV/INT data]
  I --> N[REC CA vs DTC payment JRECCAEV]
```
| Step | Rule anchors | Example |
|---|---|---|
| Announcement + scrub | CPA-BR-001 | TFAC $0.24 dividend, record 2026-03-25 |
| Ex-date | CPA-BR-010/011, ORD-BR-060 | Ex = record (T+1). GTC buy 42.00 → 41.76 |
| Record date | CPA-BR-012 | AC00004417 holds 1,250 settled (GT-001 settled 03-17) |
| Entitlement | CPA-BR-020/021 | 300.00; backup withholding 72.00 if no TIN |
| Pay date | CPA-BR-050 | Journals `TPL-CA-DIV-CASH` |
| Split example | CPA-BR-030/031 | 333 sh → 499 + CIL 14.06, gain 4.06 |
| Election example | CPA-BR-042 | factor 0.571429 → 22,285.72 + 278 sh + 34.28 |

## 3. End-of-Day (EOD) Stream (normal day)
| Time (ET) | Stream / job | Depends on |
|---|---|---|
| 16:00 | Market close; `JORDEXPR` DAY order expiry at 16:30 | — |
| 16:15 | Execution cut-off; online read-only for trading | — |
| 17:00 | `JSTLFAIL` fails for today's S | settlement day cycles |
| 17:30 | `JREFSECL` security master | vendor file |
| 18:00 | Online day ends (CICS regions quiesce updates) | — |
| 18:30 | `JREFPRCL` → `JREFPRXT` prices | Market Data Gateway file |
| 18:45 | `JTRDEXLD` → `JTRDAVGP` → `JTRDCONF`, `JTRDXTRC` | executions |
| 19:20 | `JSTLINST`, `JPOSTDUP`, `JCSHPROJ` (parallel) | `JTRDXTRC` |
| 19:40 | `JGLXPOST` #1 | TRD postings |
| 20:00 | `JSTLCNSP`, `JADVPRDL`, `JORDGTCA` | |
| 20:30 | `JCSHSWEP`, `JCSHACCR` | `JCSHPROJ` |
| 21:00 | `JPOSXTRC` → `JPRTVALU` → `JPRTPERF`, `JPRTDRFT`; `JCUSSEGC` | positions + prices |
| 22:00 | `JRSKMRGN` → `JRSKCALL`; `JRSKVAR` | valuation, cash |
| 22:30 | `JGLXPOST` #2, `JGLXPROF` | |
| 23:00 | `JRECTRDS`, `JRECPOSN`, `JRECCASH`, `JRECGLSB`, `JRECSHDW` | extracts + Java shadow file |
| 00:30 | `JRPTMIS`, `JRPTNOTC`; `JCLIKYCS` | |
| 01:30 | Backup stream (`J<APP>BKUP` for all apps) | all updates complete |
| 05:00 | `JREFCALR` business-date roll | backup complete |
| 05:30 | `JCPAEXDT` ex-date processing for the new date | date roll |
| 06:00 | `JCUSDTCL`, `JRECAGE`; online up | |
| 06:30 | `JSTLSETL` overnight CNS cycle → `JCSHSETL` → `JGLXPOST` #3 | |
| 07:00 | `JSTLCLOS` Reg SHO close-out list, `JCUSDEFR` | before the 09:30 open |

**Critical path:** prices → trades → positions → valuation → margin → recon → backup → date roll. On early-close days all market-driven triggers move 3 hours earlier (WC-CAL-003).

## 4. Month-End Close (example March 2026: month end = Tue 2026-03-31)
| Day | Activities |
|---|---|
| BD−1 (03-30) | Pre-close checks: suspense aging, open breaks > 5 days, CA events paying on 03-31 confirmed |
| BD0 (03-31) | Normal EOD + `JGLXACCR` accruals (advisor comp 48.53 for GT-001; margin and sweep interest accruals); `JADVACCR`; `JPOSAMRT` amortisation; `JPRTMPRF` performance; `JFEEAUMC` (quarter end: AUM capture) |
| BD+1 (04-01) | `JGLXREVR` reversals; `JCSHMINT` sweep interest credit (AC00004417 13.16) and margin interest charge; `JRPTSTMD` statement data; `JADVT12R` T12 roll |
| BD+2 (04-02) | `JFEEBILL` quarterly billing (Q2 in advance: 2,617.81 for the 1.25M account); adjusting journals (maker-checker); `JGLXCLOS` hard close |
| BD+3 (04-06; 04-03 is Good Friday) | `JADVPAYC` payout run; `JRPTSTMP` statements print; `JRPTFOCS` financial extract; `JFEECOLL` fee debit |
| 15th / next BD | Advisor payment `JADVPAYF` |

## 5. Quarter End (additional)
Advisory fee billing (FEE §4), household recomputation (CLI-BR-040), performance QTD (PRT), quarterly statements for all accounts with balances (RPT-BR-001), customer reserve as usual weekly.

## 6. Year End (tax year 2026)
| When | Activities |
|---|---|
| Last BD (2026-12-31) | Final EOD; realized G/L finalised; wash-sale scans extended 30 days into January (POS-BR-034) |
| BD+1 … BD+10 (Jan 2027) | `JGLXYEND` close to retained earnings; period 13 open for 10 BDs |
| Mid-Jan | CA income reclassifications from issuers (return of capital) → `JRPTTAXC` |
| By 2027-02-15 | Composite 1099 (B/DIV/INT/OID) mailed and e-delivered (RPT-BR-053) |
| March 2027 | IRS file (simulated); corrected forms as needed |
| Year end | ADV growth bonus (ADV-BR-030); deferred-comp vesting (ADV-BR-050); calendar extended (REF-BR-013); yearly backup archive (07 §5) |

## 7. Application dependency matrix (→ = provides data to)
| From \ To | REF | CLI | ORD | TRD | STL | POS | CPA | CSH | CUS | PRT | RSK | GLX | REC | FEE | RPT | ADV |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| REF | | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ | ✓ | | ✓ | ✓ | ✓ | |
| CLI | | | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ | ✓ | | | ✓ | ✓ | ✓ |
| ORD | | | | ✓ | | | | | | | | | ✓ | | ✓ | |
| TRD | | | ✓ | | ✓ | ✓ | ✓ | ✓ | | | | ✓ | ✓ | ✓ | ✓ | ✓ |
| STL | | | | ✓ | | ✓ | | ✓ | ✓ | | ✓ | ✓ | ✓ | | ✓ | |
| POS | | | ✓ | | | | ✓ | | ✓ | ✓ | ✓ | | ✓ | | ✓ | |
| CPA | ✓ | | ✓ | | | ✓ | | ✓ | | | | ✓ | ✓ | | ✓ | |
| CSH | | | ✓ | | | | | | | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | |
| CUS | | | | | ✓ | | | | | | ✓ | ✓ | ✓ | | ✓ | |
| PRT | | ✓ | ✓ | | | | | | | | ✓ | | ✓ | ✓ | ✓ | |
| RSK | | ✓ | ✓ | | | | | ✓ | ✓ | | | ✓ | | | ✓ | |
| GLX | | | | | | | | | | | ✓ | | ✓ | | ✓ | |
| REC | | | | | | | | | | | ✓ | ✓ | | | ✓ | |
| FEE | | | | ✓ | | | | ✓ | | ✓ | | ✓ | ✓ | | ✓ | ✓ |
| ADV | | ✓ | ✓ | ✓ | | | | | | | | ✓ | ✓ | | ✓ | |
