      *================================================================*
      * CLIB4200 - VSAM ACCOUNT MASTER <-> POSTGRES CLI_ACCOUNT SYNC   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIASYN STEP AS010. NIGHTLY TWO-WAY RECONCILIATION:       *
      *   VSAM-ONLY ACCOUNT  -> INSERT INTO WCL_CLI.CLI_ACCOUNT        *
      *                        (AND ACTIVE CLI_RESTRICTION ROWS)       *
      *   PG-ONLY ACCOUNT    -> WRITE TO WCL.CLI.ACCOUNT.KSDS          *
      *   BOTH               -> FLAG FIELD DIFFERENCES AS BREAKS       *
      *                        (STATUS, RESTRICTIONS, ADVISOR,         *
      *                         FEE SCHEDULE). NEVER AUTO-REPAIR.      *
      * IDEMPOTENT: A RERUN INSERTS NOTHING ALREADY PRESENT AND        *
      * RE-REPORTS THE SAME BREAKS (NO UPDATES ON EITHER SIDE).        *
      * SKIP: IF DATASRC IS UNSET THE STEP ENDS RC 0 (GOLDEN /         *
      * VSAM-ONLY BOXES).                                              *
      * RC 0 IN SYNC (AFTER INSERTS); RC 4 BREAKS REMAIN; RC 8         *
      * CONTROL / SQL / VSAM FAILURE.                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB4200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT RPT-FILE     ASSIGN TO SYNCRPT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ACT-FILE.
       01  ACTF-REC.
           05  ACTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CLICVDLK.
       COPY WCSPWS.
       01  WS-FS-ACT                    PIC X(2) VALUE '00'.
       01  WS-SKIP                      PIC X(1) VALUE 'N'.
       01  WS-SQL-OK                    PIC X(1) VALUE 'Y'.
       01  WS-I                         PIC S9(5) COMP VALUE 0.
       01  WS-J                         PIC S9(5) COMP VALUE 0.
       01  WS-K                         PIC S9(5) COMP VALUE 0.
       01  WS-IX                        PIC S9(5) COMP VALUE 0.
       01  WS-V-N                       PIC S9(5) COMP VALUE 0.
       01  WS-P-N                       PIC S9(5) COMP VALUE 0.
       01  WS-CNT-INS-P                 PIC 9(5) VALUE 0.
       01  WS-CNT-INS-V                 PIC 9(5) VALUE 0.
       01  WS-CNT-BRK                   PIC 9(5) VALUE 0.
       01  WS-DISP-N                    PIC Z(4)9.
       01  WS-D-V                       PIC Z(4)9.
       01  WS-D-P                       PIC Z(4)9.
       01  WS-D-IP                      PIC Z(4)9.
       01  WS-D-IV                      PIC Z(4)9.
       01  WS-D-B                       PIC Z(4)9.
       01  WS-LEN                       PIC S9(3) COMP VALUE 0.
       01  WS-DISP-RC                   PIC 9(4) VALUE 0.
       01  WS-LINE                      PIC X(200).
       01  WS-BUS-X                     PIC X(8).
       01  WS-RST-STR                   PIC X(45).
       01  WS-RST-OTH                   PIC X(45).
       01  WS-RST-TAB.
           05  WS-RST-CD                PIC X(8) OCCURS 5 TIMES.
       01  WS-RST-TMP                   PIC X(8).
       01  WS-STAT-A                    PIC X(8).
       01  WS-STAT-B                    PIC X(8).
       01  WS-H-ACCT                    PIC X(20).
       01  WS-H-CLIENT                  PIC X(20).
       01  WS-H-TYPE                    PIC X(40).
       01  WS-H-STATUS                  PIC X(40).
       01  WS-H-OPEN                    PIC X(8).
       01  WS-H-LOT                     PIC X(40).
       01  WS-H-SWEEP                   PIC X(4).
       01  WS-H-ADV                     PIC X(20).
       01  WS-H-BRANCH                  PIC X(40).
       01  WS-H-CHECK                   PIC X(4).
       01  WS-H-FEE                     PIC X(20).
       01  WS-H-REG                     PIC X(40).
       01  WS-H-RSTS                    PIC X(80).
       01  WS-H-RSTID                   PIC X(20).
       01  WS-H-RSTCD                   PIC X(8).
       01  WS-H-EXP                     PIC X(8).
       01  WS-H-RUN                     PIC X(16).
       01  WS-H-REASON                  PIC X(20).
       01  WS-H-CNT                     PIC S9(9) COMP-5.
       01  WS-V-TAB.
           05  WS-V-ROW OCCURS 3000 TIMES.
               10  WS-V-ACCT            PIC X(10).
               10  WS-V-CLIENT          PIC X(10).
               10  WS-V-TYPE            PIC X(2).
               10  WS-V-STATUS          PIC X(8).
               10  WS-V-OPEN            PIC X(8).
               10  WS-V-LOT             PIC X(4).
               10  WS-V-SWEEP           PIC X(1).
               10  WS-V-ADV             PIC X(8).
               10  WS-V-BRANCH          PIC X(6).
               10  WS-V-CHECK           PIC X(1).
               10  WS-V-FEE             PIC X(8).
               10  WS-V-REG             PIC X(6).
               10  WS-V-RSTS            PIC X(45).
       01  WS-P-TAB.
           05  WS-P-ROW OCCURS 3000 TIMES.
               10  WS-P-ACCT            PIC X(10).
               10  WS-P-CLIENT          PIC X(10).
               10  WS-P-TYPE            PIC X(2).
               10  WS-P-STATUS          PIC X(8).
               10  WS-P-OPEN            PIC X(8).
               10  WS-P-LOT             PIC X(4).
               10  WS-P-SWEEP           PIC X(1).
               10  WS-P-ADV             PIC X(8).
               10  WS-P-BRANCH          PIC X(6).
               10  WS-P-CHECK           PIC X(1).
               10  WS-P-FEE             PIC X(8).
               10  WS-P-REG             PIC X(6).
               10  WS-P-RSTS            PIC X(45).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB4200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O ACT-FILE
           OPEN OUTPUT RPT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-ACT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE TO WS-BUS-X
           PERFORM 1000-CONNECT
           IF WS-SKIP = 'Y'
               MOVE 'CLIB4200 SKIP NO DATASRC (RC 0)' TO WS-LINE
               PERFORM 8800-PUT-LINE
               PERFORM 9800-RUN-TERM
               GOBACK
           END-IF
           IF WS-SQL-OK = 'N'
               PERFORM 9800-RUN-TERM
               GOBACK
           END-IF
           PERFORM 2000-LOAD-VSAM
           IF WS-SQL-OK = 'Y'
               PERFORM 3000-LOAD-PG
           END-IF
           IF WS-SQL-OK = 'Y'
               PERFORM 4000-RECONCILE
           END-IF
           IF WS-SQL-OK = 'Y'
               EXEC SQL COMMIT END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9100-SQL-FAIL
               END-IF
           END-IF
           PERFORM 8000-TOTALS
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-CONNECT.
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           IF WS-DATASRC = SPACES
               MOVE 'Y' TO WS-SKIP
               EXIT PARAGRAPH
           END-IF
           DISPLAY 'DATASRC_USR' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBUSR FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_PWD' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBPWD FROM ENVIRONMENT-VALUE
           EXEC SQL
               CONNECT TO :WS-DATASRC USER :WS-DBUSR USING :WS-DBPWD
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-CONNECTED.
       2000-LOAD-VSAM.
           MOVE LOW-VALUES TO ACTF-KEY
           START ACT-FILE KEY IS >= ACTF-KEY
           IF WS-FS-ACT NOT = '00' AND WS-FS-ACT NOT = '23'
               MOVE 'VSAM START FAILED' TO ER-MESSAGE
               PERFORM 9110-CTL-FAIL
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL WS-FS-ACT = '10' OR WS-FS-ACT = '23'
               READ ACT-FILE NEXT RECORD
                   AT END
                       MOVE '10' TO WS-FS-ACT
                       EXIT PERFORM
               END-READ
               IF WS-FS-ACT NOT = '00'
                   EXIT PERFORM
               END-IF
               ADD 1 TO WS-V-N
               ADD 1 TO WS-READ-CNT
               IF WS-V-N > 3000
                   MOVE 'VSAM ACCOUNT TABLE OVERFLOW' TO ER-MESSAGE
                   PERFORM 9110-CTL-FAIL
                   EXIT PARAGRAPH
               END-IF
               MOVE ACTF-REC TO CLI-ACCOUNT-REC
               MOVE WS-V-N TO WS-I
               MOVE AC-ACCOUNT-NO    TO WS-V-ACCT  (WS-I)
               MOVE AC-CLIENT-ID     TO WS-V-CLIENT(WS-I)
               MOVE AC-ACCT-TYPE     TO WS-V-TYPE  (WS-I)
               PERFORM 8700-NORM-STATUS
               MOVE WS-STAT-A        TO WS-V-STATUS(WS-I)
               MOVE AC-OPEN-DATE     TO WS-V-OPEN  (WS-I)
               MOVE AC-LOT-METHOD    TO WS-V-LOT   (WS-I)
               MOVE AC-SWEEP-FLAG    TO WS-V-SWEEP (WS-I)
               MOVE AC-PRIMARY-ADV   TO WS-V-ADV   (WS-I)
               MOVE AC-BRANCH        TO WS-V-BRANCH(WS-I)
               MOVE AC-ACCT-CHECK    TO WS-V-CHECK (WS-I)
               MOVE AC-ADV-FEE-SCHED TO WS-V-FEE   (WS-I)
               MOVE AC-REGISTRATION  TO WS-V-REG   (WS-I)
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 5
                   MOVE SPACES TO WS-RST-CD(WS-J)
                   IF AC-RST-CODE(WS-J) NOT = SPACES
                       IF AC-RST-EXPIRY(WS-J) = 0
                           OR AC-RST-EXPIRY(WS-J) = 99991231
                           OR AC-RST-EXPIRY(WS-J) >= RX-BUS-DATE
                           MOVE AC-RST-CODE(WS-J) TO WS-RST-CD(WS-J)
                       END-IF
                   END-IF
               END-PERFORM
               PERFORM 8750-PACK-RSTS
               MOVE WS-RST-STR TO WS-V-RSTS(WS-I)
           END-PERFORM.
       3000-LOAD-PG.
      *> GixSQL cursor-init flag has no VALUE; -std=ibm WS is LOW-VALUES
      *> so 'IF FLAG = SPACE' would skip DECLARE (SQLCODE -111).
           MOVE SPACE TO GIXSQL-CI-F-CLIB4200-CACCT
           EXEC SQL
               DECLARE CACCT CURSOR FOR
                 SELECT ACCOUNT_NO,
                        CLIENT_ID,
                        ACCT_TYPE,
                        STATUS,
                        OPEN_YMD,
                        LOT_METHOD,
                        SWEEP_FLAG,
                        PRIMARY_ADVISOR_ID,
                        BRANCH,
                        ACCT_CHECK,
                        FEE_SCHEDULE_ID,
                        REGISTRATION
                   FROM WCL_CLI.CLI_ACCOUNT_SYNC
                  ORDER BY ACCOUNT_NO
           END-EXEC
           EXEC SQL OPEN CACCT END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE RX-BUS-DATE TO WS-BUS-X
           PERFORM UNTIL SQLCODE NOT = 0
               EXEC SQL
                   FETCH CACCT INTO
                       :WS-H-ACCT, :WS-H-CLIENT, :WS-H-TYPE,
                       :WS-H-STATUS, :WS-H-OPEN, :WS-H-LOT,
                       :WS-H-SWEEP, :WS-H-ADV, :WS-H-BRANCH,
                       :WS-H-CHECK, :WS-H-FEE, :WS-H-REG
               END-EXEC
               IF SQLCODE = 100
                   EXIT PERFORM
               END-IF
               IF SQLCODE NOT = 0
                   PERFORM 9100-SQL-FAIL
                   EXIT PERFORM
               END-IF
               ADD 1 TO WS-P-N
               ADD 1 TO WS-READ-CNT
               IF WS-P-N > 3000
                   MOVE 'PG ACCOUNT TABLE OVERFLOW' TO ER-MESSAGE
                   PERFORM 9110-CTL-FAIL
                   EXIT PERFORM
               END-IF
               MOVE WS-P-N TO WS-I
               MOVE WS-H-ACCT   TO WS-P-ACCT  (WS-I)
               MOVE WS-H-CLIENT TO WS-P-CLIENT(WS-I)
               MOVE WS-H-TYPE   TO WS-P-TYPE  (WS-I)
               MOVE WS-H-STATUS TO AC-STATUS
               PERFORM 8700-NORM-STATUS
               MOVE WS-STAT-A   TO WS-P-STATUS(WS-I)
               MOVE WS-H-OPEN   TO WS-P-OPEN  (WS-I)
               MOVE WS-H-LOT    TO WS-P-LOT   (WS-I)
               MOVE WS-H-SWEEP  TO WS-P-SWEEP (WS-I)
               MOVE WS-H-ADV    TO WS-P-ADV   (WS-I)
               MOVE WS-H-BRANCH TO WS-P-BRANCH(WS-I)
               MOVE WS-H-CHECK  TO WS-P-CHECK (WS-I)
               MOVE WS-H-FEE    TO WS-P-FEE   (WS-I)
               MOVE WS-H-REG    TO WS-P-REG   (WS-I)
               MOVE WS-P-ACCT(WS-I) TO WS-H-ACCT
               EXEC SQL
                   SELECT WCL_CLI.CLI_RST_CODES(:WS-H-ACCT, :WS-BUS-X)
                     INTO :WS-H-RSTS
               END-EXEC
               IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
                   PERFORM 9100-SQL-FAIL
                   EXIT PERFORM
               END-IF
               MOVE WS-H-RSTS TO WS-P-RSTS(WS-I)
           END-PERFORM
      *> Do not CLOSE here: a failed CLOSE aborts the Postgres
      *> transaction and GixSQL's COMMIT then silently rolls back.
      *> GixSQL closes cursors itself when COMMIT is issued.
       4000-RECONCILE.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-V-N
               OR WS-SQL-OK = 'N'
               MOVE 0 TO WS-IX
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-P-N
                   IF WS-P-ACCT(WS-K) = WS-V-ACCT(WS-I)
                       MOVE WS-K TO WS-IX
                       MOVE WS-P-N TO WS-K
                   END-IF
               END-PERFORM
               IF WS-IX = 0
                   PERFORM 5000-INS-PG
               ELSE
                   PERFORM 6000-COMPARE
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-P-N
               OR WS-SQL-OK = 'N'
               MOVE 0 TO WS-IX
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-V-N
                   IF WS-V-ACCT(WS-K) = WS-P-ACCT(WS-I)
                       MOVE WS-K TO WS-IX
                       MOVE WS-V-N TO WS-K
                   END-IF
               END-PERFORM
               IF WS-IX = 0
                   PERFORM 5500-INS-VSAM
               END-IF
           END-PERFORM.
       5000-INS-PG.
           MOVE WS-V-ACCT  (WS-I) TO WS-H-ACCT
           MOVE WS-V-CLIENT(WS-I) TO WS-H-CLIENT
           MOVE WS-V-TYPE  (WS-I) TO WS-H-TYPE
           MOVE WS-V-STATUS(WS-I) TO WS-H-STATUS
           MOVE WS-V-OPEN  (WS-I) TO WS-H-OPEN
           MOVE WS-V-LOT   (WS-I) TO WS-H-LOT
           MOVE WS-V-SWEEP (WS-I) TO WS-H-SWEEP
           MOVE WS-V-ADV   (WS-I) TO WS-H-ADV
           MOVE WS-V-BRANCH(WS-I) TO WS-H-BRANCH
           MOVE WS-V-CHECK (WS-I) TO WS-H-CHECK
           MOVE WS-V-FEE   (WS-I) TO WS-H-FEE
           MOVE WS-V-REG   (WS-I) TO WS-H-REG
           MOVE RX-RUN-ID         TO WS-H-RUN
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_ACCOUNT
                   (ACCOUNT_NO, CLIENT_ID, ACCT_TYPE, REGISTRATION,
                    OPEN_DATE, STATUS, LOT_METHOD, SWEEP_FLAG,
                    PRIMARY_ADVISOR_ID, BRANCH, ACCT_CHECK,
                    FEE_SCHEDULE_ID, RUN_ID)
               VALUES (TRIM(:WS-H-ACCT), TRIM(:WS-H-CLIENT),
                    TRIM(:WS-H-TYPE),
                    NULLIF(TRIM(:WS-H-REG), ''),
                    TO_DATE(NULLIF(TRIM(:WS-H-OPEN), '00000000'),
                            'YYYYMMDD'),
                    TRIM(:WS-H-STATUS),
                    NULLIF(TRIM(:WS-H-LOT), ''),
                    NULLIF(TRIM(:WS-H-SWEEP), ''),
                    NULLIF(TRIM(:WS-H-ADV), ''),
                    NULLIF(TRIM(:WS-H-BRANCH), ''),
                    NULLIF(TRIM(:WS-H-CHECK), ''),
                    NULLIF(TRIM(:WS-H-FEE), ''),
                    :WS-H-RUN)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           PERFORM 5100-INS-PG-RSTS
           ADD 1 TO WS-CNT-INS-P
           ADD 1 TO WS-WRITE-CNT
           MOVE SPACES TO WS-LINE
           STRING 'CLIB4200 INS-PG  ' WS-V-ACCT(WS-I) ' '
                  WS-V-CLIENT(WS-I) ' ' WS-V-STATUS(WS-I)
               DELIMITED BY SIZE INTO WS-LINE
           PERFORM 8800-PUT-LINE.
       5100-INS-PG-RSTS.
           MOVE 'CLI-SYNC' TO WS-H-REASON
           MOVE WS-V-RSTS(WS-I) TO WS-RST-STR
           MOVE 1 TO WS-J
           PERFORM UNTIL WS-J > 45
               IF WS-RST-STR(WS-J:1) = SPACE
                   ADD 1 TO WS-J
               ELSE
                   MOVE SPACES TO WS-H-RSTCD
                   MOVE 1 TO WS-K
                   PERFORM UNTIL WS-J > 45
                       OR WS-RST-STR(WS-J:1) = SPACE
                       OR WS-K > 8
                       MOVE WS-RST-STR(WS-J:1) TO WS-H-RSTCD(WS-K:1)
                       ADD 1 TO WS-J
                       ADD 1 TO WS-K
                   END-PERFORM
                   IF WS-H-RSTCD NOT = SPACES
                       PERFORM 5110-INS-ONE-RST
                   END-IF
               END-IF
           END-PERFORM.
       5110-INS-ONE-RST.
           MOVE SPACES TO WS-H-RSTID
           STRING WS-V-ACCT(WS-I) WS-H-RSTCD
               DELIMITED BY SIZE INTO WS-H-RSTID
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE RESTRICTION_ID = TRIM(:WS-H-RSTID)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               EXIT PARAGRAPH
           END-IF
           MOVE WS-V-ACCT(WS-I) TO WS-H-ACCT
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_RESTRICTION
                   (RESTRICTION_ID, ACCOUNT_NO, CODE, REASON,
                    EFF_FROM, RUN_ID)
               VALUES (TRIM(:WS-H-RSTID), TRIM(:WS-H-ACCT),
                    TRIM(:WS-H-RSTCD), TRIM(:WS-H-REASON),
                    TO_DATE(:WS-BUS-X, 'YYYYMMDD'),
                    :WS-H-RUN)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
           END-IF.
       5500-INS-VSAM.
           INITIALIZE CLI-ACCOUNT-REC
           MOVE WS-P-ACCT  (WS-I) TO AC-ACCOUNT-NO
           MOVE WS-P-CLIENT(WS-I) TO AC-CLIENT-ID
           MOVE WS-P-TYPE  (WS-I) TO AC-ACCT-TYPE
           MOVE WS-P-STATUS(WS-I) TO AC-STATUS
           IF WS-P-OPEN(WS-I) NUMERIC
               MOVE WS-P-OPEN(WS-I) TO AC-OPEN-DATE
           END-IF
           MOVE WS-P-LOT   (WS-I) TO AC-LOT-METHOD
           MOVE WS-P-SWEEP (WS-I) TO AC-SWEEP-FLAG
           MOVE WS-P-ADV   (WS-I) TO AC-PRIMARY-ADV
           MOVE WS-P-BRANCH(WS-I) TO AC-BRANCH
           MOVE WS-P-FEE   (WS-I) TO AC-ADV-FEE-SCHED
           MOVE WS-P-REG   (WS-I) TO AC-REGISTRATION
           IF WS-P-CHECK(WS-I) = SPACE
               MOVE AC-ACCOUNT-NO TO VD-ID
               CALL 'CLIU1020' USING CLI-VD-PARMS CLI-JW-PARMS
               MOVE VD-CHECK-DIGIT TO AC-ACCT-CHECK
           ELSE
               MOVE WS-P-CHECK(WS-I) TO AC-ACCT-CHECK
           END-IF
           MOVE WS-P-RSTS(WS-I) TO WS-RST-STR
           MOVE 1 TO WS-J
           MOVE 1 TO WS-K
           PERFORM UNTIL WS-J > 45 OR WS-K > 5
               IF WS-RST-STR(WS-J:1) = SPACE
                   ADD 1 TO WS-J
               ELSE
                   MOVE SPACES TO AC-RST-CODE(WS-K)
                   MOVE 1 TO WS-IX
                   PERFORM UNTIL WS-J > 45
                       OR WS-RST-STR(WS-J:1) = SPACE
                       OR WS-IX > 8
                       MOVE WS-RST-STR(WS-J:1)
                           TO AC-RST-CODE(WS-K)(WS-IX:1)
                       ADD 1 TO WS-J
                       ADD 1 TO WS-IX
                   END-PERFORM
                   MOVE 99991231 TO AC-RST-EXPIRY(WS-K)
                   ADD 1 TO WS-K
               END-IF
           END-PERFORM
           MOVE CLI-ACCOUNT-REC TO ACTF-REC
           WRITE ACTF-REC
           IF WS-FS-ACT NOT = '00'
               MOVE SPACES TO ER-MESSAGE
               STRING 'VSAM WRITE FAILED FS=' WS-FS-ACT
                      ' ACCT=' AC-ACCOUNT-NO
                   DELIMITED BY SIZE INTO ER-MESSAGE
               PERFORM 9110-CTL-FAIL
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-CNT-INS-V
           ADD 1 TO WS-WRITE-CNT
           MOVE SPACES TO WS-LINE
           STRING 'CLIB4200 INS-VS  ' WS-P-ACCT(WS-I) ' '
                  WS-P-CLIENT(WS-I) ' ' WS-P-STATUS(WS-I)
               DELIMITED BY SIZE INTO WS-LINE
           PERFORM 8800-PUT-LINE.
       6000-COMPARE.
           IF WS-V-STATUS(WS-I) NOT = WS-P-STATUS(WS-IX)
               MOVE 'STATUS' TO ER-FIELD-NAME
               PERFORM 6100-BREAK
           END-IF
           IF WS-V-ADV(WS-I) NOT = WS-P-ADV(WS-IX)
               MOVE 'ADVISOR' TO ER-FIELD-NAME
               PERFORM 6100-BREAK
           END-IF
           IF WS-V-FEE(WS-I) NOT = WS-P-FEE(WS-IX)
               MOVE 'FEE-SCHED' TO ER-FIELD-NAME
               PERFORM 6100-BREAK
           END-IF
           IF WS-V-RSTS(WS-I) NOT = WS-P-RSTS(WS-IX)
               MOVE 'RESTRICT' TO ER-FIELD-NAME
               PERFORM 6100-BREAK
           END-IF.
       6100-BREAK.
           ADD 1 TO WS-CNT-BRK
           MOVE 4 TO ER-SEVERITY
           MOVE 'CLI-SYNC' TO ER-RULE-ID
           MOVE WS-V-ACCT(WS-I) TO ER-RECORD-KEY
           MOVE SPACES TO ER-MESSAGE WS-LINE
           EVALUATE ER-FIELD-NAME
               WHEN 'STATUS'
                   STRING 'VSAM=' WS-V-STATUS(WS-I)
                          ' PG=' WS-P-STATUS(WS-IX)
                       DELIMITED BY SIZE INTO ER-MESSAGE
               WHEN 'ADVISOR'
                   STRING 'VSAM=' WS-V-ADV(WS-I)
                          ' PG=' WS-P-ADV(WS-IX)
                       DELIMITED BY SIZE INTO ER-MESSAGE
               WHEN 'FEE-SCHED'
                   STRING 'VSAM=' WS-V-FEE(WS-I)
                          ' PG=' WS-P-FEE(WS-IX)
                       DELIMITED BY SIZE INTO ER-MESSAGE
               WHEN OTHER
                   STRING 'VSAM=' WS-V-RSTS(WS-I)
                          ' PG=' WS-P-RSTS(WS-IX)
                       DELIMITED BY SIZE INTO ER-MESSAGE
           END-EVALUATE
           STRING 'CLIB4200 BREAK   ' WS-V-ACCT(WS-I) ' '
                  ER-FIELD-NAME(1:9) ' ' ER-MESSAGE
               DELIMITED BY SIZE INTO WS-LINE
           PERFORM 8800-PUT-LINE
           PERFORM 9200-WRITE-REJECT.
       8000-TOTALS.
           MOVE WS-V-N TO WS-D-V
           MOVE WS-P-N TO WS-D-P
           MOVE WS-CNT-INS-P TO WS-D-IP
           MOVE WS-CNT-INS-V TO WS-D-IV
           MOVE WS-CNT-BRK TO WS-D-B
           MOVE SPACES TO WS-LINE
           STRING 'CLIB4200 TOTALS  VSAM=' WS-D-V
                  ' PG=' WS-D-P
                  ' INS-PG=' WS-D-IP
                  ' INS-VS=' WS-D-IV
                  ' BREAK=' WS-D-B
               DELIMITED BY SIZE INTO WS-LINE
           PERFORM 8800-PUT-LINE
           MOVE WS-MAX-SEV TO WS-DISP-RC
           MOVE SPACES TO WS-LINE
           STRING 'CLIB4200 RC ' WS-DISP-RC
               DELIMITED BY SIZE INTO WS-LINE
           PERFORM 8800-PUT-LINE.
       8700-NORM-STATUS.
           MOVE AC-STATUS TO WS-STAT-A
           IF WS-STAT-A(1:8) = 'RESTRICT'
               MOVE 'RESTRICT' TO WS-STAT-A
           END-IF.
       8750-PACK-RSTS.
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 4
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 4
                   IF WS-K < 5
                       AND WS-RST-CD(WS-K) > WS-RST-CD(WS-K + 1)
                       MOVE WS-RST-CD(WS-K) TO WS-RST-TMP
                       MOVE WS-RST-CD(WS-K + 1) TO WS-RST-CD(WS-K)
                       MOVE WS-RST-TMP TO WS-RST-CD(WS-K + 1)
                   END-IF
               END-PERFORM
           END-PERFORM
           MOVE SPACES TO WS-RST-STR
           MOVE 1 TO WS-K
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 5
               MOVE 0 TO WS-LEN
               PERFORM VARYING WS-IX FROM 8 BY -1 UNTIL WS-IX < 1
                   IF WS-RST-CD(WS-J)(WS-IX:1) NOT = SPACE
                       MOVE WS-IX TO WS-LEN
                       MOVE 1 TO WS-IX
                   END-IF
               END-PERFORM
               IF WS-LEN > 0
                   IF WS-K > 1 AND WS-K <= 45
                       MOVE SPACE TO WS-RST-STR(WS-K:1)
                       ADD 1 TO WS-K
                   END-IF
                   MOVE WS-RST-CD(WS-J)(1:WS-LEN)
                       TO WS-RST-STR(WS-K:WS-LEN)
                   ADD WS-LEN TO WS-K
               END-IF
           END-PERFORM.
       8800-PUT-LINE.
           WRITE RPT-REC FROM WS-LINE
           DISPLAY WS-LINE
           MOVE SPACES TO WS-LINE.
       9100-SQL-FAIL.
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE SPACES TO ER-MESSAGE
           STRING 'SQL ERROR SQLCODE ' WS-E-SQLCODE
                  ' ' SQLSTATE ' ' SQLERRMC
               DELIMITED BY SIZE INTO ER-MESSAGE
           EXEC SQL ROLLBACK END-EXEC
           PERFORM 9110-CTL-FAIL.
       9110-CTL-FAIL.
           MOVE 'N' TO WS-SQL-OK
           MOVE 8 TO ER-SEVERITY
           MOVE 'CLI-SYNC' TO ER-RULE-ID
           MOVE 'CONTROL' TO ER-RECORD-KEY
           MOVE SPACES TO WS-LINE
           STRING 'CLIB4200 CONTROL ' ER-MESSAGE
               DELIMITED BY SIZE INTO WS-LINE
           PERFORM 8800-PUT-LINE
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
       9999-END-OF-PROGRAM.
           GOBACK.
