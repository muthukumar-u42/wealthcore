# WealthCore build progress

Last updated: 2026-12-05 (IST). Remote: `origin` = https://github.com/muthukumar-u42/wealthcore.git (branch main). Before pushing, run `git merge origin/main`, then `git push origin main` after each completed chunk. Never force-push.

## Status
- **Phase 1: DONE.**
  - Golden path GT-001/002/003 runs through the local runtime: `python3 runtime/wcrun.py golden` gives 49 PASS, 0 FAIL, 4 PENDING.
  - Java parent POM, shared libraries and one SP wrapper (ORDSP001 → `wc-sp-ord` REST) build and pass their tests.
- **Phase 2: in progress.**
  - Done: GLXB5300 trial balance (JGLXTBAL), FEEB1300 discounts/waivers (JFEEDISC + GLXFEE), RECB1900 lifecycle close (JRECLIFE), RECB3200 break aging (JRECAGE) and POSR2490 FIFO/LIFO/HIFO what-if (JPOSWHIF, closes GS-18).
  - Golden: 70 PASS / 0 FAIL / 0 PENDING. FEE scenario test: 17/17.

### What exists
| Area | Built |
|---|---|
| COBOL batch/subroutines | WC: WCSU0010-0040 · REF: REFU0010/0300/0310/0320/0400, REFB1500 · CLI: CLIU1010 · ORD: ORDB1000/1100/1300 · TRD: TRDB1400/2100/2300/2500/6100, TRDR4100, TRDU2310/2320 · STL: STLB1100/3100/5200/5400 · POS: POSB1200 · CSH: CSHB2200 · GLX: GLXB2000/5300 · FEE: FEEU1300, FEEB1300 · ADV: ADVB1100/3000 · REC: RECB1900/3200 |
| COBOL DB2 SP | ORDSP001 (GixSQL → PG16; idempotent on request_id; ORD-BR-001/002/003/010/012) |
| JCL / PROCs | 20 jobs (JRECAGE, JGLXTBAL, JFEEDISC, JRECLIFE, JWCLINIT, JREFCALR, JORDCAPT, JTRDEXLD, JTRDAVGP, JTRDCXLP, JTRDCONF, JSTLSETL, JCSHSETL, JSTLINST, JSTLFAIL, JSTLBUYN, JPOSTDUP, JADVPRDL, JADVACCR, JGLXPOST) · 4 PROCs |
| Datasets | 25 VSAM clusters, 38 GDG bases (`runtime/manifests/datasets.yaml`); stream `runtime/manifests/streams/DAILY.yaml` |
| Runtime | `runtime/wcbuild.py`, `runtime/wcrun.py` (init/job/stream/days/golden/bdate/listcat/history/unload), `runtime/wcrt/*`, `runtime/spbridge/*` |
| PostgreSQL | 16 schemas / 134 tables generated from the SRS `**DB2` lines (`database/tools/gen_ddl.py`), golden seed, `database/postgres/setup.sh` |
| Java | `java/pom.xml`. Modules: `wc-common`, `wc-copybook-mapper`, `wc-sp-client`, `wc-sp-ord`. 15 unit tests, plus 2 contract ITs that run against real PG when `WC_PG_URL` is set |
| Launchers | `scripts/{eod,month-end,java-up,cics,reset-data}.bat` and `runtime/launch/*.sh` |
| Docs | `README.md`, `documentation/srs/ERRATA.md` (E-01..E-09) |

### Verified results (2026-12-05)
- **Golden run:** 49 PASS / 0 FAIL / 4 PENDING. The pending items are the HIFO what-if comparison (GS-18).
  - Trial balance Dr = Cr; suspense 2900-00 = 0.
  - GT-001: avg 42.1728, net 52843.72, TD batch J260316TRD00041, SD batch J260317STL00012, payout 48.53 (J260331ADV00001).
  - GT-002: AI 1341.67, YTM 4.9474.
  - GT-003: FIFO 79377.50, LT 11007.19 / ST 4162.81, cancel plus maker-checker, buy-in 95280, error loss 562.78, clawback −67.89.
- **Java:** `mvn -B verify` passes. With `WC_PG_URL`, the `OrderSpContractIT` tests (2) pass against PG → spbridge → GnuCOBOL.
- **REST smoke test** (`java -jar …wc-sp-ord…jar`):
  - POST /api/orders → 201 O261205900000004.
  - Same X-WC-Request-Id → the same order (idempotent).
  - Unknown account → 422 ORD-BR-010.

## Next phase starts here
Phase 2, in this order. Commit and push after each item.
1. (DONE) GLXB5300 + JGLXTBAL.
2. (DONE) FEEB1300 + JFEEDISC. Test: `python3 tests/apps/fee/test_feeb1300.py`.
3. (DONE) RECB1900 + JRECLIFE. GT-001 and GT-002 close CL on 2026-03-31 (GS-01).
   (DONE) RECB3200 + JRECAGE. GS-50 passes using the seeded break BK26030300000001 (13 BD, bucket 6-15, OPS-MGR; errata E-09).
   (DONE) GT-003 cancel-branch close: RECB1900 closes a booked CX original + its reversal together (original keeps CX, TR-REC-STATUS CL; reversal -> CL via new WCSU0010 CTR-BR-021 clause) on 2026-03-20 after BI->ST. Golden GS-28 asserts.
   (DONE) RECB2400 + JRECGLSB (20:40): 1200/2200 vs unsettled booked trades, 1220 vs STL open fails, 2400 vs ADV payout legs, 2500 = 0 (no FEE billing yet). GL-SUBL break open/refresh/resolve. REC-EX-5 in golden; test `python3 tests/apps/rec/test_recb2400.py`.
   NEXT: RECB1100 generic matcher (REC-BR-001..004) driven by a recon definition, first use RECB2100 trade vs street (GT-001 vs CNS, REC-EX-1). Then RECB3400 auto-resolve for matcher breaks.
4. (DONE) GS-30: `tests/batch/test_gs30_restart.py` (also run by golden). WC_COMMIT_FREQ=1 + WC_ABEND_PGM=TRDB2500/WC_ABEND_AT_COMMIT=2 -> U0999, no (+1) catalogued, `wcrun job JTRDAVGP --restart TR040 --run-id <same>` -> TRDOUT, GLX.IN.TRD and TRDMAST byte-identical. Fixes: WCSU0020 parses short env values (TEST-NUMVAL); executor keeps GDG anchors per run ID (work/history/anchors) for restarts. Scaled from 'commit 7 of 3,500' to the 3 golden trades (assumption).
5. (DONE) HIFO what-if: POSR2490 + JPOSWHIF; GS-18 passes.
6. (DONE) Cost centre: GLXB2000 rule-B lines with GP-COST-CTR 000000/blank take the branch of the trade's account (TRDMAST -> CLIACCT; CLIACCT DD added to PGLXPOST). Note: GS-47 'per cost centre' is checked at period level only; journals with branch revenue vs 000000 control lines cannot balance per CC without an inter-branch clearing account (open question).
7. SPs, >=6 per app (SRS 00 §8; lists in apps/*.md). DONE: ORD 4/7 = ORDSP001 submit, ORDSP003 cancel (NW/SA/RT only, 1404/1409, ORD_ORDER_EVENT, idempotent), ORDSP004 what-if (shared COPY ORDCPVAL with 001, WC-SP-005), ORDSP005 status; wc-sp-ord REST: POST /api/orders, POST /api/orders/check, GET /api/orders/{id}, POST /api/orders/{id}/cancel; contract IT covers the lifecycle. Shared SP copybooks WCSPWS/WCSPPROC. setup.sh now generates/applies every procs.yaml entry. NEXT: ORDSP002 amend, ORDSP006 blotter (cursor WITH RETURN, WC-SP-007), ORDSP007; then CLISP001-009 + wc-sp-cli, TRDSP001-006 + wc-sp-trd, etc. Each needs procs.yaml entry + module in mainframe/stored-procedures + client methods + controller + IT.
8. (DONE) CA 7: `runtime/tools/gen_ca7.py` renders 24 stream members in `mainframe/ca7/` from DAILY.yaml (built jobs as JOB= blocks with requirements/triggers/calendar; unbuilt SRS jobs listed as PLANNED; `--check` for drift). (DONE) DCLGEN: `database/tools/gen_dclgen.py` -> 134 members `mainframe/dclgen/D*.cpy` (= table count), all compile (`tests/db/test_dclgen_compile.py`). Rerun both generators whenever DAILY.yaml or the DDL changes. NEXT: sort cards (150 floor) - add them with the extract/backup jobs that use them, not as unused files.
9. Phase 3: CICS simulator (`wc-cicssim`) plus BMS, Artemis plus event publishing, the remaining Java apps (03-java-estate.md), and the remaining apps (CUS, CPA, PRT, RPT, RSK, REF online).

Inventory is far below the SRS §5 floors. For example: 37 COBOL programs vs 584, 20 JCL vs 460, 25 clusters vs 112, 38 GDG bases vs 220, 134 tables vs 190, 4 Java modules vs 40. Those floors are the long-run target for every later phase.

## Environment setup (fresh box)
```bash
# toolchain (Ubuntu): GnuCOBOL 3.2, BDB, Java 21, Maven 3.9, PG 16 + plpython3u, python3-yaml/psycopg2
sudo apt-get install -y gnucobol3 libdb-dev openjdk-21-jdk maven python3-yaml python3-psycopg2 \
  build-essential autoconf automake libtool bison flex libpq-dev pkg-config libspdlog-dev libfmt-dev
# PG16 from the PGDG apt repo, cluster on port 5433
sudo apt-get install -y postgresql-16 postgresql-plpython3-16
sudo pg_createcluster 16 main --port 5433 && sudo pg_ctlcluster 16 main start
# GixSQL 1.0.21dev from source (https://github.com/mridoni/gixsql, commit 69e2671)
git clone https://github.com/mridoni/gixsql && cd gixsql && autoreconf -fi
./configure --prefix=/usr/local --disable-mysql --disable-odbc --disable-sqlite --disable-oracle CXXFLAGS="-O2 -include cstdint"
make -j && sudo make install && sudo ldconfig
# build + run
cd /workspace/wealthcore
python3 runtime/wcbuild.py all
python3 runtime/wcrun.py golden                 # results in tests/golden/results/latest.json
bash database/postgres/setup.sh                 # role/db wcl/wcl (local, synthetic), DDL, seed, ORDSP001 wrapper
cd java && WC_PG_URL=jdbc:postgresql://localhost:5433/wealthcore mvn -B verify
```
Box notes: GixSQL build logs and sources are in `/workspace/wealthcore-notes/`.

## Conventions / gotchas
- GixSQL gixpp appends its cursor block (GO TO + paragraph) after the last source line: every SP must end with the empty `9999-END-OF-PROGRAM. GOBACK.` paragraph, or a PERFORMed last paragraph exits the program. gixpp also mangles a PROCEDURE DIVISION USING line that reaches column ~71 (wrap earlier), and rejects SELECT ... FOR UPDATE (use an optimistic UPDATE ... AND STATUS = :old).
- GnuCOBOL: `A - lit + B` mis-evaluates (linted by wcbuild). With -std=ibm, WORKING-STORAGE starts as low-values, so MOVE SPACES before a STRING into a partial field.
- GDG relative numbers are anchored per job (+1/+2 in one job do not collide). Journal GDGs keep 10 generations, so the golden runner parses the GLXB2000 spool.
- "Booked" trade = TR-NET-AMOUNT≠0 and status not FL/CX. Do not select on the BK status, because later apps re-stamp the status.
- EXEC SQL: `gixpp -e -S -I copybooks -I dclgen -I /usr/local/share/gixsql/copy -P varchar -p`; `GIXSQL_AUTOCOMMIT=OFF`; the SP bridge exits with os._exit(0).

## Open issues
- E-04: the local SP commits on its own connection (no connection sharing with the Java tx).
- E-05: the ORDSP001 order id uses the system date.
- Tables with "SHAPE PENDING" jsonb columns (in the SRS lists, but no columns given).
- The non-TRD cost centre is 000000 (item 6).
- RECB1100 and dsnutil are not done.
- The GT-003 cancel-reversal record (TR-REVERSAL-IND C) is never lifecycle-closed by RECB1900, which skips reversal records. Decide its close rule.
