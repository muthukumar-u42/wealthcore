# WealthCore build progress

Last updated: 2026-12-05 ~12:45 IST (CLIB4200 VSAM<->PG account sync). Remote: `origin` = https://github.com/muthukumar-u42/wealthcore.git (branch main). Before pushing, run `git merge origin/main`, then `git push origin main` after each completed chunk. Never force-push.

## Status
- **Phase 1: DONE.** Golden path GT-001/002/003 through the local runtime; Java parent POM + shared libs + ORDSP001 wrapper.
- **Phase 2: DONE (golden scope).** GLXB5300, FEEB1300, RECB1900/2400/3200, POSR2490, GS-30 restart, CA 7, DCLGENs, ORDSP001/003/004/005, CNS netting (GS-16), REC matcher family (RECB1100/2100/3400, RECU1110/1120), backup framework (22 JXXXZabc/PXXXZabc pairs, GS-33 + restore).
- **Breadth phase (user, 2026-12-05 10:54 IST): in progress.** Build out REF, CLI, CPA, CUS, PRT, RSK, RPT, ADV (beyond payouts), CSH sweep/interest, FEE AUM billing, then Phase 3.
- Breadth done so far: CLI client/account maintenance + KYC/AML/suitability (CLIB1100/2100/2200/2300/2400/3400, CLIU1020/2210, JCLIMAIN/JCLIKYCS/JCLIREVW/JCLITAXD, CLISP002/006 + wc-sp-cli); CSH sweep + interest (CSHB3100/3200/3300/4200/4300, CSHU3210/3220, JCSHSWEP/JCSHACCR/JCSHMINT, CSHSP001/002 + wc-sp-csh); REF security master / CA calendar / EOD prices (REFB1100/1150/1700/2100/2200/2300/2400, REFU0150, JREFSECL/JREFCACL/JREFPRCL, REFSP011/015 + wc-sp-ref).
- Golden: 106 PASS / 0 FAIL / 0 PENDING (adds GS-10/11/12, CLI-EX-1..4, CLI-BR-002/003/007/023). Scenario tests: CLI 33 checks, FEE 17/17, REC GLSB 12/12, REC TRDSTRT 16/16, GS-30 10/10, GS-33 12/12, CSH interest 30/30, REF data 44/44, DCLGEN compile 134/134 - all pass. Java: `mvn -o verify` green (51 tests) incl. CliSpContractIT 6/6, RefSpContractIT 5/5, CashSpContractIT 5/5, OrderSpContractIT 5/5 against PG.

### What exists
| Area | Built |
|---|---|
| COBOL batch/subroutines | WC: WCSU0010-0040 · REF: REFU0010/0300/0310/0320/0400, REFB1500 · CLI: CLIU1010/1020/2210/9900, CLIB1100/2100/2200/2300/2400/3400 · REF: REFB1100/1150/1700/2100/2200/2300/2400, REFU0150 · ORD: ORDB1000/1100/1300 · TRD: TRDB1400/2100/2300/2500/6100, TRDR4100, TRDU2310/2320 · STL: STLB1100/3100/5200/5400 · POS: POSB1200, POSR2490 · CSH: CSHB2200 · GLX: GLXB2000/5300 · FEE: FEEU1300, FEEB1300 · ADV: ADVB1100/3000 · REC: RECB1900/2400/3200 |
| COBOL DB2 SP (10) | CLISP002 open account, CLISP006 account inquiry · REFSP011/015 · CSHSP001/002 · ORDSP001 submit, ORDSP003 cancel, ORDSP004 what-if, ORDSP005 status (GixSQL → PG16 via spbridge; shared copybooks ORDCPVAL, WCSPWS, WCSPPROC) |
| JCL / PROCs / CA 7 | 63 jobs · 40 PROCs · 7 sort cards (incl. CLISALRT, CLISREVW) · 24 CA 7 stream members, 66 job definitions (`runtime/tools/gen_ca7.py`) |
| Datasets | 34 VSAM clusters, 179 GDG bases (`runtime/manifests/datasets.yaml`); stream `runtime/manifests/streams/DAILY.yaml` |
| Backup | `runtime/manifests/backup.yaml` (28 clusters) -> `runtime/tools/gen_backup.py [--check]` -> J<APP>Z<ABC>.jcl + P<APP>Z<ABC>.prc, <APP>U9900 verifiers (11 apps), restore members R<APP><ABC>.idcams, datasets/DAILY generated blocks. WCBKPROM (W/M/Y due check), WCL.WC.BKCTL.KSDS control records, JWCZREST on-request restore. |
| Runtime | `runtime/wcbuild.py`, `runtime/wcrun.py` (init/job/stream/days/golden/bdate/listcat/history/unload), `runtime/wcrt/*`, `runtime/spbridge/*` |
| PostgreSQL / DCLGEN | 16 schemas / 134 tables generated from the SRS `**DB2` lines (`database/tools/gen_ddl.py`), golden seed, `database/postgres/setup.sh`; 134 DCLGENs `mainframe/dclgen/` (`database/tools/gen_dclgen.py`) |
| Java | `java/pom.xml`. Modules: `wc-common`, `wc-copybook-mapper`, `wc-sp-client` (OrderSpClient, CashSpClient, RefSpClient, ClientSpClient), `wc-sp-ord` (8081), `wc-sp-csh`, `wc-sp-ref` (8083), `wc-sp-cli` (8084). 51 tests incl. contract ITs that run against real PG when `WC_PG_URL` is set |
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
(f) CLI (DONE, pushed e5cdcec):
- Layouts: CLICCLNT client master (600; CIP flags/score/status/dates, AML score/rating, EDD, watch status/entry/score, W-9/W-8/withholding, LNW, risk tolerance), CLICWTCH watch list (150), CLICMNT maintenance request (400), CLICALRT alert/worklist (200), CLICVDLK (CLIU1020/CLIU2210 linkage), CLIWCOMN/CLIPCOMN shared WS + paragraphs (account table, client->accounts SYNC/RSTA/RSTD/STAT ops, month/day add), CLIPALRT. CLICACCT filler now carries AC-ACCT-CHECK, AC-STATUS-DATE, AC-REGISTRATION.
- CLIU1020 verification digit (CLI-BR-001 Luhn over positions 3-10: AC00004417-2, AC00006120-0, AC00003388-6). CLIU2210 name normalise + Jaro-Winkler (p=0.1) + token-set equality (MARTHA/MARHTA 0.9611).
- JCLIMAIN 08:30 (when climaint.yaml): CM010 WCLAND -> CLI.IN.CLIMAINT(+1); CM020 CLIB1100 actions NC new client, OA open account, UP update, CL close, RA/RR restriction add/remove (maker-checker, RST-90D/RST-PDT not manual), CV CIP verify, AD watch-list adjudication (T/F, approver), ED EDD approve, KR KYC refresh. Rules CLI-BR-001/002 (mandatory, PO box)/003 (age)/005 (margin: agreement, IRA, LNW>=25000, risk>=3)/006 (advisory fee + S65/66, advisor active)/007 (dup TIN+DOB unless FORCE-NEW+approver)/020/021/030/031. IDs via WCSU0040 sequences CLI CLIENTID/ACCTNO (batch range 10001+). New accounts PENDING + RST-CIP 30 days unless CIP VER. Result line `CLIB1100 RESULT <reqid> <code> ...`.
- JCLIKYCS 21:00 (requires CLIMAIN, RECLIFE): CK010 CLIB2100 CIP score 40/30/20/10 (>=80 VER lifts RST-CIP, 60-79 DOC, <60 REJ->CLOSING; DOC expiry 30 days -> CLOSING + CIP-EXPR); CK020 CLIB2200 watch-list screen (JW>=0.92 or tokens+DOB equal; skips BL, no re-alert of FP/RV on the same entry; hit -> RV + RST-OFAC pending AD); CK030 CLIB2300 AML points + bands LOW/MED/HIGH, review cycle 12/24/36 months, HIGH w/o approval -> EDD REQ; CK040 SORT CLISALRT (branch, advisor, score desc, client) -> ALRTSRT.
- JCLIREVW 21:10: CLIB2400 review worklist (due within 30 days, KYC-OVRD >30 days overdue adds RST-KYC, PROFILE stale >36 months) -> SORT CLISREVW -> WORKLIST. JCLITAXD 21:15: CLIB3400 W-9/W-8 withholding flags BKUP/NRA, W8-EXPRG within 90 days (W-8 expiry = 31 Dec of sign year + 3).
- VSAM WCL.CLI.CLIMAST.KSDS, WCL.CLI.WATCHLST.KSDS; backups JCLIZMST (hash CC-LIQUID-NET-WORTH), JCLIZWLS. Seeds in database/seed/golden/reference.yaml (CLICLNT 11 clients incl. SP-contract clients CL00003095 LNW 20000 / CL00003096 CIP PEND; WATCHLST 7 entries).
- SPs: CLISP006 account inquiry (digit check 1001, 1404; restriction codes; OFAC/LEGL/ESCH block buy+sell, KYC/DECD/CIP block buy, non-OPEN blocks both). CLISP002 open account (idempotent via cli_sp_request_log; order client 1404/1031/1020 -> type 1005/1006/1000 -> advisor 1006 -> RST-OFAC 1021; AC + PG seq cli_account_seq (50000001+), Luhn digit, PENDING + RST-CIP when CIP not VER). DDL extension ddl/90_cli_ext.sql (cli_account.acct_check, cli_restriction.account_no, sequences). gen_pg_seed maps cli_client, cli_invest_profile, adv_advisor, fee_schedule (schedule_id truncated to 8 = VSAM X(8), E-07), cli_restriction from AC-RESTRICTION.
- Java: ClientSpClient + AccountInfo/OpenAccountRequest/OpenAccountResult in wc-sp-client; wc-sp-cli REST POST /api/cli/accounts (201, X-Request-Id idempotency; 422 business, 404, 400 bad type) and GET /api/cli/accounts/{AC........[-d]}[?check=d]. CliControllerTest 5, CliSpContractIT 6 (CLI-EX-1 digits, GS-11 frozen, GS-10 open + replay, GS-12 LNW, PENDING/RST-CIP, advisory fee).
- Golden: climaint feeds 20260318 (12 requests: MARCHETTI -> CL00010001/AC00010001-6, OKONKWO PEP/W-8, DRAKOVIC watch hit, PATEL margin 1005, digit 1001, dup 1007, minor 1003, PO box 1002) and 20260319 (AD T, ED, UP digits). Test `python3 tests/apps/cli/test_cli.py` (03-16..04-20: CIP expiry close 04-16, token-set hit, KYC-OVRD, W-9 BKUP, W-8 expired NRA, FP not re-alerted).
- CLI assumptions: SRS WCP.CLI.CLIMAST.KSDS -> WCL.CLI.CLIMAST.KSDS; existing WCL.CLI.ACCOUNT.KSDS kept (not renamed ACCTMAST); CLIB1100 is the batch twin of CL02/CL04 + CLISP001/002/009; CLI-DAILY (SRS 00:30) modelled at 21:00 before the date roll; status RESTRICTED stored as 'RESTRICT' (X(8)), RST-LEGAL as 'RST-LEGL'; SP stand-ins read adv_advisor/fee_schedule directly (ADVSP005/FEESP002 not built); CIP pending age not in PG so CLISP002 accepts PEND/DOC without the 30-day check; batch-opened accounts are not pushed to PG (PG = seed + SP opens only; no CDC/unload yet); SP-opened accounts are not in VSAM (no reverse sync).
- CLI still missing vs SRS: CLIO online (CL01-CL06, CICS), CLISP001 client create, 003 update, 004 restriction, 005 client inquiry, 007 household, 008 KYC status, 009 close; batch CLIB2500 (EDD workflow ageing), 3100/3200/3300 (address/SSI/household maintenance), 4100 (statement address extract), 5100-5300 (dormancy/escheat, JCLIDORM), JCLIACXT account extract; copybooks CLICPROF/CLICREST/CLICKYC/CLICSPLK; VSAM HHOLD/PROFILE/RESTRICT/SSI/KYCLOG (profile + restrictions currently live inside CLICCLNT/CLICACCT).
(g) CLI account sync (DONE, this run):
- CLIB4200 / JCLIASYN 21:20 after JCLITAXD, before backups (so SP-opened accounts land on the nightly VSAM copy). Two-way: VSAM-only -> INSERT cli_account + active cli_restriction; PG-only -> WRITE the KSDS (Luhn digit if missing); both sides -> BREAK on STATUS / ADVISOR / FEE-SCHED / RESTRICT (never auto-repair). Idempotent rerun. RC 0 in sync after inserts, RC 4 differences remain, RC 8 SQL/VSAM/control failure. SYNCRPT GDG WCL.CLI.JCLIASYN.SYNCRPT. No-ops RC 0 when DATASRC is unset (golden stays VSAM-only).
- DDL 90_cli_ext.sql: fee_schedule_id, unique account_no, view cli_account_sync and function cli_rst_codes (keeps COBOL SQL free of nested commas). CLISP002 now stores fee_schedule_id. gen_pg_seed maps AC-ADV-FEE-SCHED.
- Test `python3 tests/apps/cli/test_cliasyn.py` (needs local PG + DATASRC): batch-opened AC00019991 appears in PG with RST-CIP, SP-opened AC50009991 appears in VSAM, AC00004417 STATUS CLOSING vs OPEN is reported and left unrepaired, rerun inserts nothing / same BREAK / RC 4.
- GixSQL notes (also in Conventions): cursor names must be hyphen-free (PG DECLARE); under -std=ibm the generated cursor-init flag starts as LOW-VALUES and must be set to SPACE or DECLARE is skipped (-111); do not CLOSE a cursor before COMMIT (a failed CLOSE aborts the PG transaction and GixSQL's COMMIT then rolls back); executor sets GIXSQL_AUTOCOMMIT=OFF so DECLARE CURSOR has a transaction (SP bridge already did this).
### Increment log (feature-by-feature, newest last)
- CSH FDIC allocation (DONE): CSHB3400 / JCSHFDIC 20:27 after JCSHSWEP (CF010 alloc -> ALOCRAW, CF020 SORT CSHSBALC -> BANKALOC). Sweep summed per client + ownership category (IRA / SGL / JNT / CORP / TRST), active program banks (WCL.CSH.PGMBANK.KSDS, CSHCBANK, seeded 2 active + 1 suspended in csh.yaml) filled in PB-SEQ order up to $246,000, excess to MMF-OVFL (uninsured). RC 4 unknown account, RC 8 control (alloc != sweep, no bank). Backup JCSHZPBK. Test tests/apps/csh/test_cshfdic.py.
- CSH wire maker-checker GS-31 (CSH-BR-031/032, CSH-EX-4): 91_csh_ext.sql extends csh_wire_req (request_id unique, account, amount, beneficiary + added date, third_party/LOA, aml_review, callback_req, checkers_req, checker2, status PENDING/AWAIT2/APPROVED) + csh_wire_seq. CSHSP003 maker (1400/1404/1423 status+CIP/OFAC/LEGL/1422 available/1032 third party without LOA; AML HIGH third party -> aml_review; call-back if > 50,000 or beneficiary < 10 days; 2 checkers > 1,000,000; idempotent by request id). CSHSP005 checker (1404, 1409 not awaiting/already approved/concurrent, 1030 maker=checker or second=first, 1033 call-back unconfirmed; PENDING->APPROVED or PENDING->AWAIT2->APPROVED; optimistic update; replay by final checker = 0000). procs.yaml + bridge SQL; CashSpClient.requestWire/approveWire + WireRequest/WireApproval; wc-sp-csh POST /api/cash/{acct}/wires (201) and /api/cash/wires/{id}/approve (200/403/409/422). CashSpContractIT +4 (GS-31 same user 1030, 75k/4-day bene call-back, >1M two checkers, LOA/1422), CashControllerTest +3. Golden 106/0/0.
- CSH margin debit roll CSHB4100 / JCSHMRGN + PCSHMRGN (DAILY CSHMRGN 20:22 after CSHSWEP; CSHACCR now requires CSHMRGN so CSHB4200 accrues on the rolled debit; CA 7 regenerated). Margin account with agreement: cash debit -> margin bucket (MDRL); standing debit paid by free cash (MPAY) then sweep redemption (MPYS, CSH-BR-010). Cash/IRA accounts or no agreement: debit not rolled, reject CSH-BR-002 RC 4; unknown account CSH-BR-003 RC 4. Moves GDG WCL.CSH.JCSHMRGN.MOVES (150, HDR/TRL count+hash), net client balance preserved, no GL (15c3-3 reclass = CSHB7300). Rerun-safe. Test tests/apps/csh/test_cshmrgn.py (16 checks). Golden 106/0/0 (no-op on golden data).
- CSH cash journals CSHB5400 / JCSHJRNL + PCSHJRNL (CJ010 WCLAND journal.yaml -> WCL.CSH.IN.JOURNAL(+1) CSHCJRNL 200; CJ020 CSHB5400). DAILY CSHJRNL 20:10 when journal.yaml (before the sweep). Rules: replay by request id (journal log KSDS WCL.CSH.JOURNAL.KSDS, CSHCJLOG 150, every request logged PO/RJ; backup pair JCSHZJRN); CSH-BR-003 amount/accounts; CSH-BR-030 from/to OPEN, active RST-CIP/OFAC/LEGL blocks, amount <= available (cash credit + sweep - pending debit); CSH-BR-034 same client AUTO, else LOA + maker + different checker (MKCK); IRA in CN (current year)/CP (prior year until 15 April)/RO, CN/CP capped by REF IRA_CONTRIB_LIM 7,000 + IRA_CATCHUP_AMT 1,000 from age 50 with YTD rebuilt from the log; IRA out DN (60+)/DE; IRA->IRA TR same owner. Posting: cash first then sweep redemption (JNLD) / cash credit (JNLC), no GL. RC 4 on any reject. Test tests/apps/csh/test_cshjrnl.py (34 checks, 2 days, rerun replay). Golden 106/0/0.
- CSH ACH batch CSHB5200 / JCSHACH + PCSHACH (CA010 WCLAND ach.yaml -> WCL.CSH.IN.ACH(+1) CSHCACHR 200; CA020 CSHB5200). DAILY CSHACH 20:05 when ach.yaml. ACH ledger KSDS WCL.CSH.ACH.KSDS (CSHCACHL 150; backup pair JCSHZACH): replay guard, SC next-day deposits matured on their effective date (pending credit -> cash, CSH-BR-001), return matching, 10-day deposit hold. Entries: account OPEN + no RST-CIP/OFAC/LEGL, ABA routing check digit, CSH-BR-033 same-day only if submitted by 14:00 else effective RX-NEXT-DATE; W <= available, debited at acceptance (cash then sweep); D blocked during a hold. Returns R01/R02/R03/R04/R08/R10/R16/R29: deposit reversed (ACHR or pending dropped) + hold until bus date + 10; withdrawal re-credited. NACHA file WCL.CSH.JCSHACH.NACHA (94 bytes: 1, 5/6/8 per effective date, 9; txn 22/27, entry hash, debit/credit totals). Test tests/apps/csh/test_cshach.py (36 checks, 2 days + rerun). Golden 106/0/0.
- FEE AUM billing: FEEU2200 tier engine (TIER marginal / CLIF cliff) + FEEB2300 quarterly billing in advance (household tiers, new-account proration, $250 minimum, 2.5% cap, pro-rata allocation, invoice KSDS + rerun-safe) + JFEEBILL; GS-42 2617.81, GS-43 1495.89, GS-44 5880.00/4620.00 saving 1500.00; test_feebill 20 checks
NEXT (in order, each = COBOL family + JCL/PROC + clusters/GDGs + sort cards + backup.yaml entry + SPs + Java wrapper + test):
1. (DONE) REF, see (e).
2. (DONE core + account sync) CLI, see (f) and (g). Remainder listed in (f) last bullet - do CLISP001/005/009 + CLIB5100-5300 when ORD/CSH need them. The VSAM/PG master split is closed for accounts by JCLIASYN.
3. CSH remainder ((DONE) CSHB3400 FDIC allocation, (DONE) CSHSP003/005 wire maker-checker GS-31, (DONE) CSHB4100 margin debit roll, (DONE) CSHB5400 journals, (DONE) CSHB5200 ACH): money movement (5300 checks, 5500 limits, 5600 OFAC re-screen), CSHB7100 cash extract; CSHO5100 with the CICS simulator.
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

Inventory is far below the SRS §5 floors: 87 COBOL batch/subroutine programs + 12 SPs vs 584, 73 JCL vs 460, 50 PROCs vs 130, 8 sort cards vs 150, 38 clusters vs 112, 206 GDG bases vs 220, 134 tables vs 190, 7 Java modules vs 40. Those floors are the long-run target for every later phase.

**Resume checklist for the next run (start here):**
1. `cd /workspace/wealthcore && git pull` (or `git fetch && git merge origin/main`); on a fresh box follow Environment setup below.
2. `python3 runtime/wcbuild.py all` ; `bash database/postgres/setup.sh` (PG 5433, also regenerates SP wrappers) ; `python3 runtime/wcrun.py golden` -> expect 106 PASS / 0 FAIL.
3. Regression: `for t in tests/apps/*/test_*.py tests/batch/test_*.py tests/db/test_dclgen_compile.py; do python3 $t | tail -1; done` and `cd java && WC_PG_URL=jdbc:postgresql://localhost:5433/wealthcore mvn -q -o verify`.
4. Generators after manifest edits: `python3 runtime/tools/gen_vsam.py`, `gen_backup.py [--check]`, `gen_ca7.py [--check]`, `python3 database/tools/gen_pg_seed.py`, `gen_dclgen.py` after DDL changes.
5. Next app = ADV (advisory: model drift / rebalance proposals per PROGRESS order)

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
- gixpp mis-maps source lines (leaves an `EXEC SQL` line uncommented) when a second host-variable copybook is COPYed into WORKING-STORAGE; keep SP host variables inline (CSHSP001/002). It also failed on a host variable used twice plus a `' '` literal in one statement. A date difference (`CURRENT_DATE - TO_DATE(...)`) SELECTed INTO a COMP-5 host variable came back wrong (CSHSP003); return a CASE ... 'Y'/'N' flag instead.
- EXEC SQL: `gixpp -e -S -I copybooks -I dclgen -I /usr/local/share/gixsql/copy -P varchar -p`; `GIXSQL_AUTOCOMMIT=OFF` (executor now sets this for every cobcrun step, not only the SP bridge). Cursor names must be hyphen-free (Postgres DECLARE). Under -std=ibm the generated cursor-init flag is LOW-VALUES: MOVE SPACE to it before OPEN or DECLARE is skipped (SQLCODE -111). Do not CLOSE the cursor before COMMIT - a failed CLOSE aborts the PG transaction and GixSQL's COMMIT then rolls it back. The SP bridge exits with os._exit(0).

## Open issues
- CLI: JCLIASYN now syncs account masters both ways (inserts missing, reports field breaks, does not auto-repair). Clients, households, profiles and SSI are still unsynchronised. Connect with DATASRC=pgsql://localhost:5433/wealthcore (and DATASRC_USR/PWD); without DATASRC the job no-ops RC 0.
- CLI: AML/review/CIP nightly jobs run at 21:00 instead of SRS 00:30 (pre date-roll); revisit when the CA 7 calendar models after-midnight jobs.
- E-04: the local SP commits on its own connection (no connection sharing with the Java tx).
- E-05: the ORDSP001 order id uses the system date.
- Tables with "SHAPE PENDING" jsonb columns (in the SRS lists, but no columns given).
- The non-TRD cost centre is 000000 (item 6).
- dsnutil is not done.
- Backup naming: JXXXZabc/PXXXZabc pairs vs SRS J<APP>BKUP/PWCBKUP (see Next phase).
- Forward recovery after restore (re-applying *HIST updates) is not implemented; JWCZREST restores to the last backup point.
- The GT-003 cancel-reversal record (TR-REVERSAL-IND C) is never lifecycle-closed by RECB1900, which skips reversal records. Decide its close rule.
