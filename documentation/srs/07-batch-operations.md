# Volume 07 — Batch Operations: JCL, PROCs, GDGs, Backup, CA 7, Checkpoint/Restart
WealthCore SRS v2.0 · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0

## 1. JCL and PROC standards (v1.11 kept; JCL/PROC source is authoritative for the batch model)
| Rule | Requirement |
|---|---|
| BO-001 | Job name `J` + 3-char app + 4-char function (`JTRDAVGP`); its main PROC is `P` + the same 7 chars (`PTRDAVGP`). |
| BO-002 | Step names `STEPnnn` in increments of 10; PROC steps `PSnnn`. Every updating step is restartable (§7). |
| BO-003 | Return codes: 0 OK, 4 warning (rejects within threshold), 8 error (rejects over threshold or control mismatch, downstream held), 12 severe, 16 fatal. User abends: `U0100` file control mismatch, `U0200` DB2 error, `U0221` allocation residual out of tolerance, `U0300` business-date mismatch, `U0400` checkpoint/restart inconsistency. |
| BO-004 | Every job's first step is `WCJINIT` (reads `WCBUSDT`, opens a `WCRUNCTL` row, assigns the run ID). The last step is `WCJTERM` (closes the run, writes control totals). |
| BO-005 | Symbolic parameters: `&HLQ` (WCP/WCQ/WCD/WCL), `&APP`, `&BDATE`, `&RUNSEQ`. No hard-coded HLQs. |
| BO-006 | Rejects are written to `…<JOB>.REJECTS(+1)` in `WCERRREC` format, with the rule ID. |

```jcl
//JTRDAVGP JOB (WC,TRD),'TRD AVG PRICE/BOOK',CLASS=B,MSGCLASS=X,
//         NOTIFY=&SYSUID
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
//         SET HLQ=WCP,APP=TRD
//STEP010  EXEC WCJINIT,JOB=JTRDAVGP
//STEP020  EXEC PTRDAVGP,HLQ=&HLQ
//STEP090  EXEC WCJTERM,JOB=JTRDAVGP
```
```jcl
//PTRDAVGP PROC HLQ=WCP
//PS010    EXEC PGM=SORT
//SORTIN   DD DSN=&HLQ..TRD.JTRDEXLD.EXECVAL(0),DISP=SHR
//SORTOUT  DD DSN=&&EXECSRT,DISP=(NEW,PASS),SPACE=(CYL,(50,10))
//SYSIN    DD DSN=&HLQ..SORTLIB(TRDS2100),DISP=SHR
//PS020    EXEC PGM=IKJEFT01,PARM='%DSNRUN TRDB2100'
//EXECIN   DD DSN=&&EXECSRT,DISP=(OLD,DELETE)
//TRDOUT   DD DSN=&HLQ..TRD.JTRDAVGP.TRDOUT(+1),
//            DISP=(NEW,CATLG,DELETE),DCB=(RECFM=FB,LRECL=3000)
//REJECTS  DD DSN=&HLQ..TRD.JTRDAVGP.REJECTS(+1),
//            DISP=(NEW,CATLG,DELETE),DCB=(RECFM=FB,LRECL=400)
//PS030    EXEC PGM=IKJEFT01,PARM='%DSNRUN TRDB2300',COND=(4,LT)
//PS040    EXEC PGM=IKJEFT01,PARM='%DSNRUN TRDB2500',COND=(4,LT)
//GLPOST   DD DSN=&HLQ..TRD.JTRDAVGP.GLPOSTIN(+1),
//            DISP=(NEW,CATLG,DELETE),DCB=(RECFM=FB,LRECL=250)
```
Sort card `TRDS2100`: `SORT FIELDS=(1,16,CH,A,17,8,ZD,A)` (order ID, execution time).

## 2. Program/step inventory pattern
Each application volume lists its jobs. Floors (00 §5): 460 jobs, 130 PROCs, 150 sort cards. The AI build derives the full job list as: per application × {load, validate, process, post, extract, report, backup, purge, month-end, year-end, restart utility} × the functions in the volume.

## 3. Dataset naming (corrected, C-06)
`HLQ.APP.JOBNAME.DDNAME[.LEVEL][.GnnnnV00]`. **Qualifier 3 is always the producing JCL job (`JXXXABCD`)**, never the PROC (v1.11 §9.1 example corrected). Examples: `WCP.TRD.JTRDAVGP.TRDOUT.G0042V00`; `WCP.POS.JPOSBKUP.LOTMAST.DLY.G0012V00`; `WCP.REF.JREFPRCL.PRICEIN` (non-GDG inbound landing file, written by the Java gateway and treated as produced by the job that consumes it).

## 4. GDG lifecycle
| Class | Examples | LIMIT | Options |
|---|---|---:|---|
| Daily interface | `TRDOUT`, `POSOUT`, `CASHOUT`, `GLPOSTIN` | 10 | SCRATCH, NOEMPTY |
| Rejects | `*.REJECTS` | 30 | SCRATCH |
| Trade-record image | `WCP.TRD.JTRDXTRC.TRADEREC` | 30 | NOSCRATCH (rolled-off generations are archived by `JTRDARCH`) |
| Month-end extracts | `*.ME*` | 13 | SCRATCH |
| Backups | see §5 | 10/8/13/7 | SCRATCH after archive verification |
**BO-GDG-01:** A (+1) generation is catalogued only when its step ends RC ≤ 4. On abend it is deleted (DISP=(NEW,CATLG,DELETE)), so a restart writes (+1) again without gaps.
**BO-GDG-02:** Consumers read (0) unless the stream is a catch-up run, which uses absolute generation numbers recorded in `WCRUNCTL`.

## 5. Backup and archival hierarchy (completed, C-07)
| Level | Frequency | Trigger | Retention (generations) | Covers |
|---|---|---|---:|---|
| Daily | Every business day | `BACKUP-DAILY` stream (01:30 ET) | **10** | 2 weeks |
| Weekly | Every **5 business days** (cycle counter in `WCBUSDT`, not calendar Fridays) | The daily backup on cycle day 5 is promoted (REPRO copy) | **8** | ≈ 8 weeks |
| Monthly | Every **4 weekly** cycles (= 20 business days) | The weekly backup on cycle 4 is promoted | **13** | ≈ 1 year |
| Yearly | Every **13 monthly** archives (= 260 business days) | The monthly backup on cycle 13 is promoted | **7** | ≈ 7 years (≥ SEC 17a-4 6 years) |
| Rule | Requirement |
|---|---|
| BO-BK-01 | Every application backs up at least its key VSAM KSDS clusters and its DB2 tables (DB2 image copies simulated by unload to GDG) at each level. |
| BO-BK-02 | Promotion happens only after REPRO verification (record count + hash equal to source). |
| BO-BK-03 | Restore procedure: DELETE/DEFINE cluster → REPRO from the chosen generation → forward recovery by re-applying the day's update logs (ESDS `*HIST`) up to the target run ID. |
| BO-BK-04 | Cycle counters continue across calendar months and years. The business-day cycle number = days since the estate epoch (2026-01-02 = cycle day 1). |
**Worked example (GS-33):** after the 20-business-day reference run (2026-03-02 … 2026-03-27, with the epoch reset to 2026-03-02 for the test), daily backup generations = 10 (days 11–20), weekly = 4 (days 5, 10, 15, 20), monthly = 1 (day 20), yearly = 0.

## 6. CA 7 streams (24) — samples
| # | Stream | Trigger | Key jobs |
|---|---|---|---|
| 1 | PREOPEN | after DATEROLL | `JCPAEXDT`, `JSTLSETL` (overnight), `JSTLCLOS`, `JCUSDTCL`, `JCUSDEFR`, `JRECAGE` |
| 2 | INTRADAY-ORD | every 15 min 09:30–16:00 | `JORDSURV` |
| 3 | INTRADAY-STL | 15:45 | `JSTLSETL` (day cycle) |
| 4 | REF-EOD | 17:30 / price file arrival | `JREFSECL`, `JREFPRCL`, `JREFPRXT` |
| 5 | TRD-EOD | 18:45 | `JTRDEXLD`, `JTRDAVGP`, `JTRDCONF`, `JTRDXTRC`, `JTRDCXLP` |
| 6 | STL-EOD | `JTRDXTRC` complete | `JSTLINST`, `JSTLCNSP`, `JSTLFAIL` |
| 7 | POS-EOD | `JTRDXTRC` | `JPOSTDUP`, `JPOSSDRL`, `JPOSWASH`, `JPOSXTRC`, `JPOSSNAP` |
| 8 | CSH-EOD | `JTRDXTRC` | `JCSHPROJ`, `JCSHSWEP`, `JCSHACCR`, `JCSHXTRC` |
| 9 | CPA-EOD | 19:00 | `JCPAANNL`, `JCPARCDT`, `JCPAENTL`, `JCPAELEC`, `JCPAPAYD`, `JCPABASF` |
| 10 | CUS-EOD | POS-EOD | `JCUSSTKR`, `JCUSSEGC` |
| 11 | PRT-EOD | `JPOSXTRC` + `JREFPRXT` | `JPRTVALU`, `JPRTPERF`, `JPRTDRFT`, `JPRTRBAL` |
| 12 | RSK-EOD | PRT-EOD + CSH-EOD | `JRSKMRGN`, `JRSKCALL`, `JRSKDTRD`, `JRSKCONC`, `JRSKVAR` |
| 13 | GLX-EOD | each subledger post | `JGLXPOST` ×4, `JGLXPROF`, `JGLXTBAL` |
| 14 | REC-EOD | all extracts + Java shadow file | `JRECTRDS`, `JRECPOSN`, `JRECCASH`, `JRECGLSB`, `JRECSHDW`, `JRECLIFE` |
| 15 | FEE-DAILY | CSH-EOD | `JFEEFLOW`, `JFEEPROD` |
| 16 | ADV-DAILY | TRD-EOD + FEE-DAILY | `JADVPRDL` |
| 17 | RPT-DAILY | REC-EOD | `JRPTMIS`, `JRPTNOTC`, `JRPTCONF`, `JRPTIDX` |
| 18 | CLI-DAILY | 00:30 | `JCLIKYCS`, `JCLIREVW`, `JCLIACXT`, `JCLITAXD` |
| 19 | BACKUP-DAILY | all EOD streams complete | `J<APP>BKUP` ×16, promotion jobs `JWCBKPRW/M/Y` |
| 20 | DATEROLL | BACKUP-DAILY | `JREFCALR` |
| 21 | WEEKLY | Friday close + cycle day 5 | `JCUSRSRV`, `JSECSODR`, weekly promotion |
| 22 | MONTH-END | month-end flag | `JGLXACCR`, `JADVACCR`, `JPOSAMRT`, `JPRTMPRF`, `JCSHMINT` (BD+1), `JGLXREVR`, `JGLXCLOS`, `JADVPAYC`, `JRPTSTMD/STMP`, `JRPTFOCS`, `JCLIDORM` |
| 23 | QUARTER-END | quarter-end flag | `JFEEAUMC`, `JFEEBILL`, `JFEEINVC`, `JFEECOLL` |
| 24 | YEAR-END | year-end flag | `JGLXYEND`, `JRPTTAXB/D/I`, `JRPTTAXC`, `JADVDEFC`, `JREFCALR` (calendar extend) |

Sample CA 7 definition (illustrative):
```
JOB=JTRDAVGP  SYSTEM=WCTRD  SCHID=001  CLASS=B
  REQUIREMENTS: JOB=JTRDEXLD ; DSN=WCP.TRD.JTRDEXLD.EXECVAL(0)
  TRIGGERS:     JTRDCONF, JTRDXTRC
  CALENDAR:     WCNYSE   (business days)   DUETIME=1845  LEADTM=0030
  EARLYCLOSE:   OFFSET=-0300
```

## 7. Checkpoint, restart and recovery (v1.11 kept, detailed)
| Rule | Requirement |
|---|---|
| BO-CR-01 | Updating programs commit every *n* logical units (`WCRUNCTL.commit_freq`, default 500). In the **same** unit of work they update `WCRUNCTL`: last key processed, records read/written/rejected, control amounts (Σ net, Σ Dr, Σ Cr). |
| BO-CR-02 | Sequential outputs written before an abend are discarded (GDG delete). On restart the program re-reads the input from the start, **skips to the last committed key**, and regenerates output for the skipped range from DB2 (each program documents a "regenerate-from-DB2" paragraph) or writes output only after the final commit (two-phase pattern: DB2 staging table → final extract step). |
| BO-CR-03 | VSAM updates are logged to the app's `*HIST` ESDS with the run ID. On restart, entries after the last commit are backed out with before-images. |
| BO-CR-04 | Financial consistency check at each commit: Σ Dr = Σ Cr for journals generated; trade count × net amount totals match the input control record. A mismatch → `U0400`. |
| BO-CR-05 | Restart is invoked as `RESTART=STEPnnn` (JCL) plus the program's automatic checkpoint detection (`WCRUNCTL.status = 'A'` abended). Restarting a completed run is refused. |
| BO-CR-06 | Idempotency: re-running a completed job for the same business date requires an Ops Console request with maker-checker (SoD-06/31) and runs in "rerun" mode, which first reverses that run's postings. |
**GS-30:** inject an abend after commit 7 of `JTRDAVGP` (3,500 trades processed), restart, and the final `TRDOUT`, `GLPOSTIN`, DB2 `TRD_TRADE` contents and control totals are byte-identical to an uninterrupted run.
