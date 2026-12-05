# Volume 04 — Local Windows Runtime
WealthCore SRS v2.0 · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0
> **ILLUSTRATIVE.** The local runtime is a compatibility layer for learning and experimentation. GnuCOBOL is **not** IBM Enterprise COBOL. The CICS simulation is **not** CICS. PostgreSQL is **not** DB2 (v1.11 §2.2 kept).

## 1. Prerequisites (pinned)
| Component | Version | Purpose |
|---|---|---|
| Windows 10/11 x64 | — | Host |
| GnuCOBOL | 3.2 (MSYS2/MinGW build with VBISAM or BDB indexed-file support) | Compile/run COBOL (`-std=ibm-strict`, `-fsign=EBCDIC` for tests only) |
| GixSQL | 1.0.x | Embedded SQL precompiler for GnuCOBOL → PostgreSQL |
| PostgreSQL | 16 | DB2-substitute database (schemas `wcl_ref`, `wcl_cli`, …) |
| JDK | 21 (Temurin) | Java estate |
| Maven | 3.9 | Java build |
| Python | 3.12 | Orchestrator, JCL interpreter, dataset/GDG/VSAM utilities, CICS sim |
| ActiveMQ Artemis | 2.3x | Queues/topics |

## 2. Directory layout
```
C:\wealthcore\
  src\cobol\<app>\        *.cbl            src\copy\  *.cpy (incl. WCTRDREC)
  src\jcl\<app>\          J*.jcl           src\proclib\ P*.proc
  src\sortcards\          *.srt            src\bms\    *.bms
  src\ddl\                db2\*.sql (reference)  pg\*.sql (local)
  src\ca7\                *.ca7 (samples)  → converted\*.yaml
  datasets\               simulated MVS datasets (one file per dataset/generation)
  catalog\catalog.db      SQLite catalog: dataset → path, DCB, GDG base, generation
  vsam\                   indexed files (.dat/.idx)
  runtime\                wcrun.py, jcl\, sort\, idcams\, cicssim\, spbridge\
  launch\                 *.cmd Windows launchers
  logs\                   SYSOUT per job/run id
```

## 3. Dataset and GDG simulation
| Rule | Requirement |
|---|---|
| WR-DS-01 | Dataset names follow `00` §6. `WCL` HLQ locally. Qualifier 3 = producing job (C-06). The catalog maps names to `datasets\WCL\TRD\JTRDAVGP\TRDOUT\G0042V00.dat`. |
| WR-DS-02 | DISP=(NEW,CATLG,DELETE), (OLD), (SHR), (MOD) are honoured. Abnormal-end disposition deletes NEW datasets (the restart test depends on it). |
| WR-DS-03 | GDG bases have LIMIT, SCRATCH/NOSCRATCH, EMPTY/NOEMPTY. Relative references (+1), (0), (−1) resolve at job start. (+1) becomes catalogued only at successful step end. |
| WR-DS-04 | Record formats FB/VB with LRECL, enforced on write. Line-sequential is used only for print (SYSOUT). |
| WR-DS-05 | `WCFILHDR` header/trailer checks are done by the COBOL programs (not by the runtime), exactly as on z/OS. |

## 4. VSAM simulation
GnuCOBOL `ORGANIZATION INDEXED` maps to KSDS (primary key + `ALTERNATE RECORD KEY WITH DUPLICATES` for AIX). ESDS = sequential with relative byte address emulated by record number. `idcams.py` supports `DEFINE CLUSTER/AIX/PATH`, `REPRO` (with FROMKEY/TOKEY), `PRINT`, `DELETE`, `LISTCAT`, `VERIFY`. Backups use REPRO to GDG generations (07 §5). File status codes match IBM values (00, 02, 10, 22, 23, 35, 39…).

## 5. DB2 → PostgreSQL (GixSQL)
**Precompile flow:** `gixpp -e -I src\copy -i X.cbl -o X.gix.cbl --esql-copy-ext=cpy --dbtype=pgsql` → `cobc -x/-m X.gix.cbl -lgixsql`. DCLGENs are generated from the reference DB2 DDL by `dclgen.py` (same host-variable layouts in both environments).

| Topic | DB2 for z/OS | PostgreSQL 16 local | Rule |
|---|---|---|---|
| CHAR comparison | Pads with blanks | `char(n)` pads; `varchar` does not | Use `CHAR` for keys in both |
| DECIMAL | `DECIMAL(p,s)` | `numeric(p,s)` | Same p,s |
| TIMESTAMP text | `YYYY-MM-DD-HH.MM.SS.NNNNNN` | ISO | Host variables X(26) in DB2 format; GixSQL conversion function `wc_ts_db2()` |
| Row limiting | `FETCH FIRST n ROWS ONLY` | Same | Allowed |
| Isolation | `WITH UR` | Ignored (READ COMMITTED) | Allowed in source; no-op locally |
| Current date | `CURRENT DATE` | `CURRENT_DATE` | **Forbidden** in business logic: use the business date |
| SQLCODE | +100, −803 dup, −811 multi-row, −911/−913 deadlock/timeout | Mapped by GixSQL | Programs test SQLCODE only, never SQLSTATE text |
| Identity/sequence | `GENERATED ALWAYS AS IDENTITY` / sequences | Same | Sequences named `<APP>_SEQ_<ENTITY>` |
| Cursors | `WITH HOLD`, `WITH RETURN` | Supported (procedures return refcursor) | SP result sets are mapped by `wc-spbridge` |
| Stored procedures | External COBOL in WLM | PostgreSQL procedure wrapper → `wc-spbridge` → GnuCOBOL module | §6 |

## 6. Stored-procedure bridge (`wc-spbridge`) — ILLUSTRATIVE
A PostgreSQL procedure with the same name and parameters as the DB2 procedure (`CALL wcp.clisp002(...)`) calls a small native extension or PL/Python (`plpython3u`) shim. The shim loads the GnuCOBOL module (`CLISP002.dll`) through libcob, marshals the parameters into the linkage section (`PARAMETER STYLE GENERAL WITH NULLS`: parameters + an indicator array), runs it inside the caller's transaction (the COBOL module's embedded SQL uses the same connection via GixSQL connection sharing), and returns OUT parameters and an optional refcursor. Java code is identical across environments (only the JDBC URL differs).

## 7. CICS/BMS simulation (`wc-cicssim`) — ILLUSTRATIVE
- A translator converts `EXEC CICS … END-EXEC` to `CALL 'WCCICS' USING <function block> …`. Supported commands: SEND/RECEIVE MAP, SEND TEXT, RETURN [TRANSID COMMAREA], LINK, XCTL, READ/WRITE/REWRITE/DELETE (FILE → VSAM sim), STARTBR/READNEXT/READPREV/ENDBR, READQ/WRITEQ TS, SYNCPOINT [ROLLBACK], ASKTIME, FORMATTIME, HANDLE ABEND, ASSIGN USERID.
- BMS macros (`DFHMSD/DFHMDI/DFHMDF`) are compiled by `bms2cpy.py` into the symbolic-map copybook (same layout as the real BMS assembler output) and an HTML/JSON screen definition.
- The terminal is a browser-based 24×80 emulator served by the simulator; PF keys, attribute bytes, MDT and cursor positioning are emulated. Pseudo-conversational transactions are mandatory (COMMAREA ≤ 32 KB).
- Security: the simulated sign-on maps users to the RACF-style profiles (06) and enforces transaction-level access.

## 8. Orchestrator and launchers
- `wcrun job JTRDAVGP --date 20260316 [--restart STEP030]` runs one JCL job via the interpreter (subset: JOB, EXEC PGM=/PROC=, DD DSN/DISP/DCB/SYSOUT/DUMMY/*, instream data, SET, symbolic parameters, INCLUDE, COND=, IF/THEN/ELSE/ENDIF, RESTART=). Return codes and abend codes (Sxxx/Uxxxx) are reported like JES.
- `wcrun stream EOD --date 20260316` runs a CA 7-converted stream (YAML: jobs, predecessors, triggers, dataset triggers, time windows, early-close offsets).
- `wcrun days 20260302 20260327` runs 20 consecutive business days (the GS reference run), including backups and the date roll.
- SORT emulator: DFSORT subset (SORT/MERGE FIELDS, INCLUDE/OMIT COND, INREC/OUTREC BUILD, SUM FIELDS, OUTFIL with headers/trailers).
- Launchers: `launch\eod.cmd`, `launch\month-end.cmd`, `launch\java-up.cmd` (starts Artemis + Spring Boot apps), `launch\cics.cmd`, `launch\reset-data.cmd` (reload synthetic data, 05).
- **Restart:** the orchestrator writes `WCRUNCTL` status; a failed job can be restarted from the failing step (or from the last checkpoint inside the program, 07 §7). An Ops Console restart request (maker-checker) is a file the orchestrator polls.

## 9. Build
`python runtime\wcbuild.py all` → generates DCLGENs, precompiles (GixSQL), translates CICS, compiles COBOL (`cobc`), builds BMS maps, then `mvn -q -DskipTests=false verify` for Java. Output goes to `bin\` (rebuildable; not a protected folder). The inventory report and rule/lineage catalogs (WC-DOC-001) are produced in `reports\`.
