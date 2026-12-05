# WealthCore SRS v2.0 — Consolidated and Elaborated
Sample inventory from **TerraFortuna Technologies Pvt. Ltd.** · Licensed under the **Apache License 2.0** · All data synthetic

WealthCore is a simulated US securities-processing and wealth-management estate: an IBM z/OS-style mainframe (COBOL, DB2, VSAM, CICS, JCL, CA 7) as the system of record, with complementary Java/Spring Boot services. It is built as a demo repository for mainframe modernisation work: discovery, rule mining, migration and legacy/modern equivalence testing. This folder holds the full specification that an AI coding tool should build from.

## Reading order
1. `00-master-srs.md` — architecture, ownership, standards, inventory targets, acceptance criteria, change log, v1.11 traceability, assumptions
2. `01-common-trade-record.md` — `WCTRDREC` layout and the three golden trades, stage by stage
3. `02-end-to-end-flows.md` — order-to-settlement, corporate actions, EOD, month/quarter/year end
4. `apps/*.md` — 16 application volumes with numbered business rules, formulas and worked examples
5. `03`–`07` — Java estate, Windows runtime, test data and golden scenarios, security and controls, batch operations

## Files
| Path | Description |
|---|---|
| `00-master-srs.md` | Master SRS v2.0 |
| `01-common-trade-record.md` | Common trade record and golden trades GT-001/002/003 |
| `02-end-to-end-flows.md` | Cross-application process flows and dependency matrix |
| `03-java-estate.md` | Java applications, SP calls, messaging, Spring Batch, surveillance |
| `04-windows-runtime.md` | GnuCOBOL/GixSQL/PostgreSQL, VSAM/GDG/CICS simulation, orchestrator |
| `05-test-data-and-golden-scenarios.md` | Synthetic data volumes, generator rules, 51 golden scenarios |
| `06-security-and-controls.md` | Roles, RACF-style profiles, 31 maker-checker functions, SoD, 17a-4 retention |
| `07-batch-operations.md` | JCL/PROC standards, GDG, backup hierarchy, 24 CA 7 streams, checkpoint/restart |
| `apps/REF.md` … `apps/ADV.md` | Application volumes (REF, CLI, ORD, TRD, STL, POS, CPA, CSH, CUS, PRT, RSK, GLX, REC, FEE, RPT, ADV) |
| `copybooks/WCTRDREC.cpy` | Generated common trade record copybook (LRECL 3000) |
| `tools/golden_calcs.py` | Recomputes every worked-example number |
| `tools/golden-values.json` | Output of the script |
| `tools/gen_trade_record.py`, `tools/trade-record-layout.md` | Copybook/layout generator and its table |
| `source/WealthCore-SRS-v1.11-received-excerpt.md` | The v1.11 text as received (partial; see the note inside) |

## Verify the numbers
```
python tools/golden_calcs.py > tools/golden-values.json
python tools/gen_trade_record.py
```
