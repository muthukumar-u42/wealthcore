# WealthCore build progress

Last updated: 2026-12-05 (IST). Remote: `origin` = https://github.com/muthukumar-u42/wealthcore.git (branch main). Before pushing, run `git merge origin/main`, then `git push origin main` after each completed chunk. Never force-push.

## Status
- **Phase 1: DONE.** Golden path GT-001/002/003 through the local runtime; Java parent POM + shared libs + ORDSP001 wrapper.
- **Phase 2: DONE (golden scope).** GLXB5300, FEEB1300, RECB1900/2400/3200, POSR2490, GS-30 restart, CA 7, DCLGENs, ORDSP001/003/004/005, CNS netting (GS-16), REC matcher family (RECB1100/2100/3400, RECU1110/1120), backup framework (22 JXXXZabc/PXXXZabc pairs, GS-33 + restore).
- **Breadth phase (user, 2026-12-05 10:54 IST): in progress.** Build out REF, CLI, CPA, CUS, PRT, RSK, RPT, ADV (beyond payouts), CSH sweep/interest, FEE AUM billing, then Phase 3.
- Breadth done so far: CSH sweep + interest (CSHB3100/3200/3300/4200/4300, CSHU3210/3220, JCSHSWEP/JCSHACCR/JCSHMINT, CSHSP001/002 + wc-sp-csh); REF security master / CA calendar / EOD prices (REFB1100/1150/1700/2100/2200/2300/2400, REFU0150, JREFSECL/JREFCACL/JREFPRCL, REFSP011/015 + wc-sp-ref).
- Golden: 90 PASS / 0 FAIL / 0 PENDING (adds GS-05 tolerance hold and the REF-BR-001 golden CUSIP checks). Scenario tests: FEE 17/17, REC GLSB 12/12, REC TRDSTRT 16/16, GS-30 10/10, GS-33 12/12, CSH interest 30/30, REF data 44/44, DCLGEN compile 134/134. Java: `mvn verify` green incl. RefSpContractIT 5/5, CashSpContractIT 5/5 and OrderSpContractIT against PG.

### What exists
| Area | Built |
|---|---|
| COBOL batch/subroutines | WC: WCSU0010-0040 · REF: REFU0010/0300/0310/0320/0400, REFB1500 · CLI: CLIU1010 · ORD: ORDB1000/1100/1300 · TRD: TRDB1400/2100/2300/2500/6100, TRDR4100, TRDU2310/2320 · STL: STLB1100/3100/5200/5400 · POS: POSB1200, POSR2490 · CSH: CSHB2200 · GLX: GLXB2000/5300 · FEE: FEEU1300, FEEB1300 · ADV: ADVB1100/3000 · REC: RECB1900/2400/3200 |
| COBOL DB2 SP | ORDSP001 submit, ORDSP003 cancel, ORDSP004 what-if, ORDSP005 status (GixSQL → PG16 via spbridge; shared copybooks ORDCPVAL, WCSPWS, WCSPPROC) |
| JCL / PROCs / CA 7 | 47 jobs · 27 PROCs (incl. 22 generated backup PROCs, PRECMTCH) · 3 sort cards · 24 CA 7 stream members, 49 job definitions (`runtime/tools/gen_ca7.py`) |
| Datasets | 28 VSAM clusters, 138 GDG bases (88 backup archive GDGs) (`runtime/manifests/datasets.yaml`); stream `runtime/manifests/streams/DAILY.yaml` |
| Backup | `runtime/manifests/backup.yaml` (22 clusters) -> `runtime/tools/gen_backup.py [--check]` -> J<APP>Z<ABC>.jcl + P<APP>Z<ABC>.prc, <APP>U9900 verifiers (11 apps), restore members R<APP><ABC>.idcams, datasets/DAILY generated blocks. WCBKPROM (W/M/Y due check), WCL.WC.BKCTL.KSDS control records, JWCZREST on-request restore. |
| Runtime | `runtime/wcbuild.py`, `runtime/wcrun.py` (init/job/stream/days/golden/bdate/listcat/history/unload), `runtime/wcrt/*`, `runtime/spbridge/*` |
| PostgreSQL / DCLGEN | 16 schemas / 134 tables generated from the SRS `**DB2` lines (`database/tools/gen_ddl.py`), golden seed, `database/postgres/setup.sh`; 134 DCLGENs `mainframe/dclgen/` (`database/tools/gen_dclgen.py`) |
| Java | `java/pom.xml`. Modules: `wc-common`, `wc-copybook-mapper`, `wc-sp-client`, `wc-sp-ord`. 18 unit tests, plus 3 contract ITs that run against real PG when `WC_PG_URL` is set |
| Launchers | `scripts/{eod,month-end,java-up,cics,reset-data}.bat` and `runtime/launch/*.sh` |
| Docs | `README.md`, `documentation/srs/ERRATA.md` (E-01..E-09) |

### Verified results (2026-12-05)
- **Golden run:** 70 PASS / 0 FAIL / 0 PENDING (GS-18 HIFO 81819.00 / ST 8325.63 / LT 4402.87; GS-28 cancel branch closed 2026-03-20; REC-EX-5 1220 proof; GS-30 restart).
  - Trial balance Dr = Cr; suspense 2900-00 = 0.
  - GT-001: avg 42.1728, net 52843.72, TD batch J260316TRD00041, SD batch J260317STL00012, payout 48.53 (J260331ADV00001).
  - GT-002: AI 1341.67, YTM 4.9474.
  - GT-003: FIFO 79377.50, LT 11007.19 / ST 4162.81, cancel plus maker-checker, buy-in 95280, error loss 562.78, clawback −67.89.
- **Java:** `mvn -B verify` passes. With `WC_PG_URL`, the `OrderSpContractIT` tests (3, incl. submit → status → what-if → cancel → idempotent repeat → 1409 → 1404) pass against PG → spbridge → GnuCOBOL.
- **REST smoke test** (`java -jar …wc-sp-ord…jar`):
  - POST /api/orders → 201 O261205900000004.
  - Same X-WC-Request-Id → the same order (idempotent).
  - Unknown account → 422 ORD-BR-010.

## Next phase starts here
Breadth phase. Commit + push after each app chunk (`git fetch && git merge origin/main && git push origin main`).
Done so far in this phase: (a) CNS netting GS-16; (b) REC matcher family; (c) backup framework:
- Naming DECISION (open question for the user/SRS owner): the user's per-cluster pair naming J<APP>Z<ABC>/P<APP>Z<ABC> (e.g. JPOSZLOT/PPOSZLOT) is used instead of SRS J<APP>BKUP/PWCBKUP. Steps: PS010 REPRO cluster->DLY(+1); PS020 <APP>U9900 verifies count + control-field hash (BO-BK-02) and writes BKCTL; PS030-080 WCBKPROM W/M/Y + REPRO promotions DLY->WKY->MTH->YRL (cycle 5/4/13 per BO-BK-04, cycle day from REFB1500; epoch env WC_BK_EPOCH, default 20260102). Jobs BK<APP><ABC> run 23:30+ after RECLIFE, stream BACKUP-DAILY.
- To add a cluster to backup: add an entry to `runtime/manifests/backup.yaml` (app/abc/cluster/dd/hash field), run `python3 runtime/tools/gen_backup.py`, then gen_vsam, gen_ca7, `wcbuild all`.
- Restore: `wcrun job JWCZREST --sym APP=POS --sym ABC=LOT --sym DD=LOTMAST`. Test `python3 tests/batch/test_gs33_backup.py` (20-day rotation DLY10/WKY4/MTH1/YRL0 + loss/restore identical unload).
- Runtime fixes: IDCAMS INFILE/OUTFILE DDs now resolve cluster type via the DD's DSN (was treating KSDS as PS); `_arg` accepts one nested paren (INDATASET(X.DLY(0))).
(d) CSH sweep/interest (DONE):
- CSHB3100 EOD sweep (JCSHSWEP 20:20): free credit > $0 invested (SWPI), cash debits funded by redemption (SWPR), non-program accounts redeemed (SWPX); AC-SWEEP-FLAG from CLIACCT. No GL (assumption: both are client free credits).
- CSHB3200 sweep accrual (A365/366, tier rate on the whole balance) and CSHB4200 margin accrual (WC_BASE_RATE via REFU0400 + tier spread, A360), JCSHACCR 20:25. Shared: CSHU3210 tier resolver (WCL.CSH.RATETIER.KSDS), CSHU3220 balance-day segment engine (6 dp, segment closes on rate/basis change, rerun-safe RC 04), procedure copybook CSHPACCR (window = today .. next BD - 1, split at month end).
- CSHB3300 sweep credit / CSHB4300 margin charge (JCSHMINT 06:55, when first_bd): round once half-up, moves SINT/MINT, GL CSHSWINT (1050/2250) and CSHMGINT (1250/4100) via GLX.IN.CSH -> JGLXPOST APP=CSH (GLXCSH). New COA 1050-00, 1250-00, 2250-00, 4100-00.
- WCL.CSH.ACCRUAL.KSDS (CSHCACCR, key account+type+period) and RATETIER seeded from database/seed/golden/csh.yaml (conversion accruals 03-01..15, ERRATA E-11). Backups JCSHZACR/JCSHZRTT added.
- CSHSP001 balances, CSHSP002 available to withdraw (1422 over, 1423 restricted via account status, ERRATA E-10); wc-sp-csh REST GET /api/cash/{acct}/balances, /available-to-withdraw; PG csh_balance seeded by gen_pg_seed.
- Test `python3 tests/apps/csh/test_cshint.py` (runs 03-16..04-01, month-end split, leap year).
(e) REF (DONE):
- JREFSECL 17:20 (when secmast.yaml): WCLAND -> REFB1100 validate (REF-BR-001 CUSIP via REFU0150, REF-BR-002 ISIN Luhn, REF-BR-003 symbol unique among active per MIC + reuse only after >= 1 BD inactive, REF-BR-004 lifecycle incl. add+activate in one feed via an in-memory image) -> SECDELTA -> SORT REFSSECV -> REFB1150 apply (A/C/S/I; emits WC.EVT.REF.SECURITY.CHANGED SYSOUT lines). Layout REFCSECV (800). SECMAST filler now carries SM-PRICE-STATUS, SM-STALE-DAYS, SM-INACTIVE-DATE, SM-LAST-MAINT-DATE.
- JREFCACL 16:00 daily (WCLAND PARM=OPTIONAL): REFB1700 loads WCL.REF.CACAL.KSDS (REFCCACL, key security+ex-date+type; A/C/X; ex-date NYSE business day REF-BR-010; ratio direction SPLT/SDIV new>old, RSPL new<old; CDIV rate/pay>=record), then walks the calendar: DLST -> DELISTED and NAME -> new symbol on the ex-date, upcoming 5-BD list.
- JREFPRCL 17:50 (when prices.yaml): REFB2100 edits (REF-BR-025 floors 0.0001 / 0.000001 warrants+rights, source rank by class REF-BR-020, LTRD <= 5 BD, MANL needs PI-APPROVED-BY) -> SORT REFSPRCV -> REFB2400 winner/runner-up + carry forward (CF; bonds REF-BR-026 matrix-due exception, funds no-NAV exception) into WCL.REF.PRICEDLY.KSDS (REFCPRIC) -> REFB2200 tolerance on split-adjusted prev (REF-BR-021/024: PR holds prior price, MANL releases), cross-source (REF-BR-022), SM-LAST/PREV-PRICE update, rolling SM-ADV-20D -> REFB2300 stale (REF-BR-023: ST >= 5 BD, FV >= 10 BD unchanged, actively traded only). Exceptions accumulate on PS WCL.REF.PRCEXCP (REFCPEXC, DISP=MOD). Rerun-safe (REFB2400 keeps the first-run PR-PREV-PRICE).
- Golden: TOLX (class 3, 50.00) seeded; 20260317/prices.yaml -> GS-05 PR +16.2000%, master stays 50.00. 20260317/secmast.yaml re-sends the 4 golden securities (CUSIPs pass) + SPRK add + NWVA bad digit (rejected). Seed ISINs had wrong Luhn digits and ZLVG3X/HLTD had wrong CUSIP digits: fixed in reference.yaml (seed bug, not an SRS erratum).
- REFSP011 lookup by S/C/Y (symbol -> active first; tradable = ACTIVE) and REFSP015 CUSIP validate (no SQL, CALLs REFU0150; spbridge now sets COB_LIBRARY_PATH=bin). wc-sp-ref REST: GET /api/ref/securities/{id}?by=id|cusip|symbol, GET /api/ref/cusip/{cusip}/validation. gen_pg_seed now upserts (ON CONFLICT ON CONSTRAINT <table>_pk DO UPDATE) and maps more ref_security columns.
- Backups JREFZPRC (PRICEDLY, hash PR-PRICE) and JREFZCAC (CACAL, hash CC-RATIO-NEW). stream.py honours WC_INBOX_ROOT for {file:} conditions (scenario tests use a private inbox).
- Test `python3 tests/apps/ref/test_refdata.py` (03-16..03-30 + 03-31 run/rerun).
- REF still missing vs SRS (30 programs): REFB1300 coupon schedules, REFB2500 evaluated bond pricing / matrix (REF-BR-026, REF-BR-036 engine exists in REFU0310/0320), REFB2600 price extract JREFPRXT, REFB3100 rate load, REFR4100 exception report, REFSP010/012/013/014, online RF01-RF05.
NEXT (in order, each = COBOL family + JCL/PROC + clusters/GDGs + sort cards + backup.yaml entry + SPs + Java wrapper + test):
1. (DONE) REF, see (e).
2. CLI: account open/maintain batch, KYC refresh, address/standing-instruction; CLISP001-009 + wc-sp-cli.
3. CSH remainder: CSHB3400 FDIC bank allocation ($246,000 per bank, overflow MMF), CSHB4100 margin debit roll, money movement (CSHB5200 ACH, 5300 checks, 5400 journals, 5500 limits), CSHSP003/005 wire maker-checker (GS-31), CSHB7100 cash extract; CSHO5100 with the CICS simulator.
4. FEE: AUM billing (quarterly in arrears, tiered schedule, FEE 2500 GL); unblocks the REC 2500 proof.
5. ADV beyond payouts: advisor hierarchy, splits, production reports.
6. CUS, CPA, PRT, RSK, RPT program families.
7. Remaining ORD SPs (002 amend, 006 blotter cursor, 007), TRDSP001-006.
8. Phase 3: CICS simulator + BMS, Artemis events, remaining Spring Boot apps, Spring Batch, dual reconciliation harness.
History of Phase 2 items:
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

Inventory is far below the SRS §5 floors. For example: 64 COBOL batch programs + 6 SPs vs 584, 52 JCL vs 460, 29 PROCs vs 130, 3 sort cards vs 150, 30 clusters vs 112, 150 GDG bases vs 220, 134 tables vs 190, 4 Java modules vs 40. Those floors are the long-run target for every later phase.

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
- GnuCOBOL 3.2 drops the decimals of `COMPUTE R = R + B * N` when N is binary (COMP): `R + 7156.28 * 15` gave 107344.00. Compute the product into a COMP-3 temp first, then ADD (CSHU3220).
- gixpp mis-maps source lines (leaves an `EXEC SQL` line uncommented) when a second host-variable copybook is COPYed into WORKING-STORAGE; keep SP host variables inline (CSHSP001/002). It also failed on a host variable used twice plus a `' '` literal in one statement.
- EXEC SQL: `gixpp -e -S -I copybooks -I dclgen -I /usr/local/share/gixsql/copy -P varchar -p`; `GIXSQL_AUTOCOMMIT=OFF`; the SP bridge exits with os._exit(0).

## Open issues
- E-04: the local SP commits on its own connection (no connection sharing with the Java tx).
- E-05: the ORDSP001 order id uses the system date.
- Tables with "SHAPE PENDING" jsonb columns (in the SRS lists, but no columns given).
- The non-TRD cost centre is 000000 (item 6).
- dsnutil is not done.
- Backup naming: JXXXZabc/PXXXZabc pairs vs SRS J<APP>BKUP/PWCBKUP (see Next phase).
- Forward recovery after restore (re-applying *HIST updates) is not implemented; JWCZREST restores to the last backup point.
- The GT-003 cancel-reversal record (TR-REVERSAL-IND C) is never lifecycle-closed by RECB1900, which skips reversal records. Decide its close rule.
