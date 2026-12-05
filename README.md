# WealthCore (sample inventory)

**ILLUSTRATIVE / SYNTHETIC.** A US retail wealth-management back office (order → trade → settlement →
positions → cash → GL → advisor compensation → reconciliation) written as a z/OS-style estate:
COBOL batch, VSAM, GDGs, JCL/PROCs, COBOL DB2 stored procedures and a Java/Spring Boot estate —
plus a local runtime that runs it all on Linux or Windows with GnuCOBOL, GixSQL and PostgreSQL 16.
Built from `documentation/srs/` (SRS v2.0). © TerraFortuna Technologies Pvt. Ltd., Apache-2.0.

GnuCOBOL is not IBM Enterprise COBOL, PostgreSQL is not DB2 and the runtime is not z/OS.

## Layout
| Path | Contents |
|---|---|
| `mainframe/cobol/<APP>` | batch programs and subroutines |
| `mainframe/stored-procedures` | COBOL DB2 stored procedures (ORDSP001) |
| `mainframe/copybooks`, `mainframe/jcl`, `mainframe/procs`, `mainframe/sort`, `mainframe/vsam` | layouts, jobs, procs, sort cards, cluster definitions |
| `runtime/` | `wcbuild.py` (build), `wcrun.py` (JCL interpreter, GDG catalog, VSAM, streams), `spbridge/` (PG → COBOL SP bridge), `launch/*.sh` |
| `database/` | seed generator (VSAM), `postgres/` DDL (generated from the SRS), seed, SP wrappers, `setup.sh` |
| `java/` | Maven parent: `wc-common`, `wc-copybook-mapper`, `wc-sp-client`, `wc-sp-ord` |
| `tests/golden` | golden calendar 2026-03-16..31, inbound feeds, `run_golden.py` |
| `scripts/` | the five Windows launchers |
| `documentation/srs` | the SRS, golden values, `ERRATA.md` |

## Quick start (Linux)
```bash
python3 runtime/wcbuild.py all          # compile COBOL into bin/
python3 runtime/wcrun.py golden         # fresh init, run 16 business days, assert golden values
bash database/postgres/setup.sh         # PG16 on :5433, schemas, seed, ORDSP001 wrapper
cd java && WC_PG_URL=jdbc:postgresql://localhost:5433/wealthcore mvn -B verify
runtime/launch/java-up.sh               # REST: POST http://localhost:8081/api/orders
```
Single jobs: `python3 runtime/wcrun.py job JTRDAVGP`; a day: `python3 runtime/wcrun.py stream DAILY`;
catalog: `python3 runtime/wcrun.py listcat WCL.GLX`.

Build status and the exact next steps are in `PROGRESS.md`.
