      *================================================================*
      * CLIO0700 - HOUSEHOLD VIEW CL07 (MAP CLIM07A)                   *
      * REACHED FROM THE CLIENT SUMMARY (PF6) OR TYPED CL07.           *
      * SHOWS THE HOUSEHOLD A CLIENT BELONGS TO (CLI_HH_MEMBER,        *
      * PAYLOAD client_id / household_id / role; CLI_HOUSEHOLD PAYLOAD *
      * name / consent) AND ITS MEMBERS WITH ROLE, CLIENT NAME,        *
      * STATUS, ACCOUNT COUNT AND ADVISORY (AD) ACCOUNT COUNT.         *
      * TOTALS: MEMBERS, ACCOUNTS, ADVISORY ACCOUNTS; FEE-BR-021 LIMIT *
      * OF 20 ACCOUNTS PER HOUSEHOLD FOR FEE AGGREGATION (CLI-BR-041). *
      * A CLIENT ID TYPED -> THAT CLIENT'S HOUSEHOLD; A HOUSEHOLD ID   *
      * TYPED -> THAT HOUSEHOLD. PF7/PF8 PAGE THE MEMBERS (8 ROWS).    *
      * S ON A MEMBER -> CLIENT SUMMARY (CLIO0200), A -> ACCOUNT LIST  *
      * (CLIO0300). PF2 CLIENT SUMMARY, PF3 RETURN (RETURN STACK).     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIO0700.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC7-MEM-DECL EXTERNAL     PIC X(1).
       COPY CLICOMM.
       COPY CLIM0700.
       01  WS-PAD7                      PIC X(1).
       01  WS-PAD7B                     PIC X(1).
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-HH-FOUND                  PIC X(1)  VALUE 'N'.
       01  WS-C-NAME                    PIC X(40).
       01  WS-HH-ID                     PIC X(20).
       01  WS-HH-NAME                   PIC X(30).
       01  WS-HH-CONSENT                PIC X(1).
       01  WS-IN-CLID                   PIC X(10).
       01  WS-IN-HHID                   PIC X(20).
       01  WS-TARGET                    PIC X(8).
       01  WS-PAGE                      PIC 9(4) VALUE 1.
       01  WS-SKIP                      PIC S9(9) VALUE 0.
       01  WS-SEEN                      PIC S9(9) VALUE 0.
       01  WS-M-N                       PIC 9(2) VALUE 0.
       01  WS-M-EOF                     PIC X(1) VALUE 'N'.
       01  WS-M-MORE                    PIC X(1) VALUE 'N'.
       01  WS-M-TAB.
           05  WS-M-ROW OCCURS 8.
               10  MT-CLIENT            PIC X(10).
               10  MT-ROLE              PIC X(10).
               10  MT-NAME              PIC X(30).
               10  MT-STATUS            PIC X(8).
               10  MT-ACCTS             PIC S9(9).
               10  MT-ADV               PIC S9(9).
       01  WS-G-CLIENT                  PIC X(10).
       01  WS-G-ROLE                    PIC X(10).
       01  WS-G-NAME                    PIC X(30).
       01  WS-G-STATUS                  PIC X(8).
       01  WS-T-MEM                     PIC S9(9) VALUE 0.
       01  WS-T-ACCT                    PIC S9(9) VALUE 0.
       01  WS-T-ADV                     PIC S9(9) VALUE 0.
       01  WS-N-ACCT                    PIC S9(9) VALUE 0.
       01  WS-N-ADV                     PIC S9(9) VALUE 0.
       01  WS-I                         PIC 9(2).
       01  WS-SEL                       PIC X(1).
       01  WS-SEL-N                     PIC 9(2).
       01  WS-SEL-CNT                   PIC 9(2).
       01  WS-SEL-ACT                   PIC X(1).
       01  WS-ED4                       PIC ZZZ9.
       01  WS-ED2                       PIC Z9.
       01  WS-EDP                       PIC ZZ9.
       01  WS-LINE.
           05  ML-CLIENT                PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  ML-ROLE                  PIC X(8).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  ML-NAME                  PIC X(28).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  ML-STATUS                PIC X(8).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  ML-ACCTS                 PIC ZZ9.
           05  FILLER                   PIC X(3) VALUE SPACES.
           05  ML-ADV                   PIC ZZ9.
       01  WS-PAGE-TXT                  PIC X(60).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
               INITIALIZE CLI-COMMAREA
               SET CC-VALID TO TRUE
               MOVE 'CLIO0100' TO CC-RETURN-PGM
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO CLI-COMMAREA
               IF NOT CC-VALID
                   EXEC CICS ABEND ABCODE('CCA1') END-EXEC
               END-IF
           END-IF
           IF CC-FROM-PGM NOT = 'CLIO0700'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CLIO0700' TO CC-FROM-PGM
           EXEC CICS RETURN TRANSID('CL07')
                COMMAREA(CLI-COMMAREA) LENGTH(LENGTH OF CLI-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO CC-STATE
           MOVE 1 TO CC-PAGE
           IF CC-CLIENT = SPACES
               MOVE 'TYPE A CLIENT ID OR A HOUSEHOLD ID' TO CC-MSG
           ELSE
               PERFORM 4000-READ-HOUSEHOLD
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE SPACES TO CC-STATE
               MOVE 'CLIO0700' TO CC-FROM-PGM
               IF CC-STACK-N > 0
                   MOVE CC-STACK(CC-STACK-N) TO CC-RETURN-PGM
                   SUBTRACT 1 FROM CC-STACK-N
               ELSE
                   MOVE 'CLIO0100' TO CC-RETURN-PGM
               END-IF
               EXEC CICS XCTL PROGRAM(CC-RETURN-PGM)
                    COMMAREA(CLI-COMMAREA)
                    LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-ENTER
             WHEN DFHPF7
               PERFORM 4000-READ-HOUSEHOLD
               IF CC-PAGE > 1
                   SUBTRACT 1 FROM CC-PAGE
                   PERFORM 4000-READ-HOUSEHOLD
               ELSE
                   MOVE 'FIRST PAGE' TO CC-MSG
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF8
               PERFORM 4000-READ-HOUSEHOLD
               IF WS-M-MORE = 'Y'
                   ADD 1 TO CC-PAGE
                   PERFORM 4000-READ-HOUSEHOLD
               ELSE
                   MOVE 'LAST PAGE' TO CC-MSG
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF2
               MOVE 'CLIO0200' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF2 PF3 PF7 PF8' TO CC-MSG
               PERFORM 4000-READ-HOUSEHOLD
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           MOVE SPACES TO WS-IN-CLID WS-IN-HHID
           EXEC CICS RECEIVE MAP('CLIM07A') MAPSET('CLIM0700')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP = 0
               IF CLIDL > 0
                   MOVE FUNCTION UPPER-CASE(CLIDI) TO WS-IN-CLID
               END-IF
               IF HHIDL > 0
                   MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(HHIDI))
                     TO WS-IN-HHID
               END-IF
           END-IF
           IF WS-IN-HHID NOT = SPACES
               MOVE 1 TO CC-PAGE
               PERFORM 4100-READ-BY-HH
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           IF WS-IN-CLID NOT = SPACES
              AND WS-IN-CLID NOT = CC-CLIENT
               MOVE WS-IN-CLID TO CC-CLIENT
               MOVE SPACES TO CC-ACCOUNT
               MOVE 1 TO CC-PAGE
               PERFORM 4000-READ-HOUSEHOLD
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           PERFORM 4000-READ-HOUSEHOLD
           PERFORM 2200-MEMBER-SELECT
           PERFORM 5000-SEND.

       2200-MEMBER-SELECT.
           MOVE 0 TO WS-SEL-CNT
           MOVE SPACES TO WS-SEL-ACT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 8
               MOVE SPACES TO WS-SEL
               EVALUATE WS-I
                 WHEN 1 IF SEL01L > 0 MOVE SEL01I TO WS-SEL END-IF
                 WHEN 2 IF SEL02L > 0 MOVE SEL02I TO WS-SEL END-IF
                 WHEN 3 IF SEL03L > 0 MOVE SEL03I TO WS-SEL END-IF
                 WHEN 4 IF SEL04L > 0 MOVE SEL04I TO WS-SEL END-IF
                 WHEN 5 IF SEL05L > 0 MOVE SEL05I TO WS-SEL END-IF
                 WHEN 6 IF SEL06L > 0 MOVE SEL06I TO WS-SEL END-IF
                 WHEN 7 IF SEL07L > 0 MOVE SEL07I TO WS-SEL END-IF
                 WHEN 8 IF SEL08L > 0 MOVE SEL08I TO WS-SEL END-IF
               END-EVALUATE
               IF WS-SEL NOT = SPACES
                   MOVE FUNCTION UPPER-CASE(WS-SEL) TO WS-SEL
                   IF WS-SEL NOT = 'S' AND WS-SEL NOT = 'A'
                       MOVE 'ONLY S (SUMMARY) OR A (ACCOUNTS) IS VALID'
                         TO CC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   IF WS-I > WS-M-N
                       MOVE 'NO MEMBER ON THAT LINE' TO CC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   ADD 1 TO WS-SEL-CNT
                   MOVE WS-I TO WS-SEL-N
                   MOVE WS-SEL TO WS-SEL-ACT
               END-IF
           END-PERFORM
           EVALUATE TRUE
             WHEN CC-MSG NOT = SPACES
               CONTINUE
             WHEN WS-SEL-CNT > 1
               MOVE 'SELECT ONE MEMBER AT A TIME' TO CC-MSG
             WHEN WS-SEL-CNT = 1
               MOVE MT-CLIENT(WS-SEL-N) TO CC-CLIENT
               MOVE SPACES TO CC-ACCOUNT CC-STATE
               IF CC-STACK-N < 6
                   ADD 1 TO CC-STACK-N
                   MOVE 'CLIO0700' TO CC-STACK(CC-STACK-N)
               END-IF
               MOVE 'CLIO0700' TO CC-FROM-PGM
               IF WS-SEL-ACT = 'A'
                   MOVE 'CLIO0300' TO WS-TARGET
               ELSE
                   MOVE 'CLIO0200' TO WS-TARGET
               END-IF
               EXEC CICS XCTL PROGRAM(WS-TARGET)
                    COMMAREA(CLI-COMMAREA)
                    LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC
           END-EVALUATE.

       2700-GOTO.
           PERFORM 4000-READ-HOUSEHOLD
           IF WS-FOUND NOT = 'Y'
               IF CC-MSG = SPACES
                   MOVE 'ENTER A CLIENT ID FIRST' TO CC-MSG
               END-IF
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO CC-STATE
           IF CC-STACK-N < 6
               ADD 1 TO CC-STACK-N
               MOVE 'CLIO0700' TO CC-STACK(CC-STACK-N)
           END-IF
           MOVE 'CLIO0700' TO CC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CLI-COMMAREA)
                LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * READ HOUSEHOLD                                                 *
      *----------------------------------------------------------------*
       4000-READ-HOUSEHOLD.
           MOVE 'N' TO WS-FOUND WS-HH-FOUND WS-M-MORE
           MOVE 0 TO WS-M-N WS-T-MEM WS-T-ACCT WS-T-ADV
           MOVE SPACES TO WS-HH-ID WS-HH-NAME WS-HH-CONSENT
           IF CC-PAGE < 1
               MOVE 1 TO CC-PAGE
           END-IF
           IF CC-CLIENT = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COALESCE(NAME, ' ')
                 INTO :WS-C-NAME
                 FROM WCL_CLI.CLI_CLIENT
                WHERE CLIENT_ID = :CC-CLIENT
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               STRING 'CLIENT ' CC-CLIENT ' NOT FOUND'
                      DELIMITED BY SIZE INTO CC-MSG
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-EVALUATE
           MOVE 'Y' TO WS-FOUND
           EXEC SQL
               SELECT COALESCE(PAYLOAD ->> 'household_id', ' ')
                 INTO :WS-HH-ID
                 FROM WCL_CLI.CLI_HH_MEMBER
                WHERE PAYLOAD ->> 'client_id' = :CC-CLIENT
                ORDER BY HH_MEMBER_ID
                LIMIT 1
           END-EXEC
           IF SQLCODE = 100
               IF CC-MSG = SPACES
                   STRING 'CLIENT ' CC-CLIENT
                          ' IS NOT IN A HOUSEHOLD'
                          DELIMITED BY SIZE INTO CC-MSG
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 4200-LOAD-HOUSEHOLD.

      *> HOUSEHOLD ID TYPED: SHOW THAT HOUSEHOLD
       4100-READ-BY-HH.
           MOVE 'N' TO WS-HH-FOUND WS-M-MORE
           MOVE 0 TO WS-M-N WS-T-MEM WS-T-ACCT WS-T-ADV
           MOVE WS-IN-HHID TO WS-HH-ID
           MOVE SPACES TO WS-HH-NAME WS-HH-CONSENT
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*)
                 INTO :WS-T-MEM
                 FROM WCL_CLI.CLI_HH_MEMBER
                WHERE PAYLOAD ->> 'household_id' = :WS-HH-ID
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-T-MEM = 0
               STRING 'HOUSEHOLD ' FUNCTION TRIM(WS-HH-ID)
                      ' NOT FOUND' DELIMITED BY SIZE INTO CC-MSG
               MOVE SPACES TO WS-HH-ID
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-T-MEM
           EXEC SQL
               SELECT COALESCE(PAYLOAD ->> 'client_id',
                      ' ')
                 INTO :CC-CLIENT
                 FROM WCL_CLI.CLI_HH_MEMBER
                WHERE PAYLOAD ->> 'household_id' = :WS-HH-ID
                ORDER BY HH_MEMBER_ID
                LIMIT 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-C-NAME
           MOVE 'Y' TO WS-FOUND
           EXEC SQL
               SELECT COALESCE(NAME, ' ')
                 INTO :WS-C-NAME
                 FROM WCL_CLI.CLI_CLIENT
                WHERE CLIENT_ID = :CC-CLIENT
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 8900-SQL-ERROR
           END-IF
           PERFORM 4200-LOAD-HOUSEHOLD.

       4200-LOAD-HOUSEHOLD.
           MOVE 'Y' TO WS-HH-FOUND
           EXEC SQL
               SELECT LEFT(COALESCE(PAYLOAD ->> 'name',
                      ' '), 30),
                      COALESCE(PAYLOAD ->> 'consent', ' ')
                 INTO :WS-HH-NAME, :WS-HH-CONSENT
                 FROM WCL_CLI.CLI_HOUSEHOLD
                WHERE HOUSEHOLD_ID = :WS-HH-ID
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 8900-SQL-ERROR
           END-IF
           PERFORM 8300-DECLARE-MEM
           EXEC SQL OPEN CMEM7 END-EXEC
           MOVE 'N' TO WS-M-EOF
           MOVE 0 TO WS-SEEN
           COMPUTE WS-SKIP = (CC-PAGE - 1) * 8
           PERFORM UNTIL WS-M-EOF = 'Y' OR WS-SQL-OK = 'N'
               PERFORM 8400-FETCH-MEM
           END-PERFORM
           EXEC SQL CLOSE CMEM7 END-EXEC
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
           END-IF.

       4300-COUNT-ACCOUNTS.
           MOVE 0 TO WS-N-ACCT WS-N-ADV
           EXEC SQL
               SELECT COUNT(*)
                 INTO :WS-N-ACCT
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = :WS-G-CLIENT
                  AND STATUS NOT IN ('CLOSED')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           END-IF
           EXEC SQL
               SELECT COUNT(*)
                 INTO :WS-N-ADV
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = :WS-G-CLIENT
                  AND STATUS NOT IN ('CLOSED')
                  AND ACCT_TYPE = 'AD'
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           END-IF.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CLIM07AO
           MOVE WS-USERID TO USERIDO
           MOVE CC-CLIENT TO CLIDO
           MOVE '  CLIENT ID  ROLE     NAME' TO MHDRO
           MOVE 'STATUS' TO MHDRO(50:6)
           MOVE 'ACCTS  AD' TO MHDRO(59:9)
           IF WS-FOUND = 'Y'
               MOVE WS-C-NAME TO CNAMEO
           END-IF
           IF WS-HH-FOUND = 'Y'
               MOVE WS-HH-ID TO HHIDO
               MOVE WS-HH-NAME TO HHNAMEO
               IF WS-HH-CONSENT = 'Y'
                   MOVE 'CONSENT Y' TO CONSENTO
               ELSE
                   MOVE 'CONSENT N' TO CONSENTO
               END-IF
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-M-N
                   MOVE SPACES TO WS-LINE
                   MOVE MT-CLIENT(WS-I) TO ML-CLIENT
                   MOVE MT-ROLE(WS-I)   TO ML-ROLE
                   MOVE MT-NAME(WS-I)   TO ML-NAME
                   MOVE MT-STATUS(WS-I) TO ML-STATUS
                   MOVE MT-ACCTS(WS-I)  TO ML-ACCTS
                   MOVE MT-ADV(WS-I)    TO ML-ADV
                   PERFORM 5300-PUT-LINE
               END-PERFORM
               MOVE WS-T-MEM TO WS-ED4
               MOVE WS-ED4 TO TMEMO
               MOVE WS-T-ACCT TO WS-ED4
               MOVE WS-ED4 TO TACCTO
               MOVE WS-T-ADV TO WS-ED4
               MOVE WS-ED4 TO TADVO
               IF WS-T-ACCT > 20
                   MOVE 'OVER THE FEE-BR-021 LIMIT OF 20 ACCOUNTS'
                     TO TLIMO
               ELSE
                   MOVE 'WITHIN THE FEE-BR-021 LIMIT' TO TLIMO
               END-IF
               MOVE SPACES TO WS-PAGE-TXT
               MOVE CC-PAGE TO WS-EDP
               STRING 'PAGE ' WS-EDP DELIMITED BY SIZE
                      INTO WS-PAGE-TXT
               END-STRING
               IF WS-M-MORE = 'Y'
                   STRING WS-PAGE-TXT DELIMITED BY '  '
                          '  MORE' DELIMITED BY SIZE
                          INTO WS-PAGE-TXT
                   END-STRING
               END-IF
               MOVE WS-PAGE-TXT TO PAGEO
           END-IF
           MOVE CC-MSG TO MSGO
           MOVE SPACES TO CC-MSG
           MOVE 'S=SUMMARY A=ACCOUNTS PF2=SUMMARY PF7/PF8=PAGE PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CLIM07A') MAPSET('CLIM0700') ERASE
           END-EXEC.

       5300-PUT-LINE.
           EVALUATE WS-I
             WHEN 1 MOVE WS-LINE TO MLIN01O
             WHEN 2 MOVE WS-LINE TO MLIN02O
             WHEN 3 MOVE WS-LINE TO MLIN03O
             WHEN 4 MOVE WS-LINE TO MLIN04O
             WHEN 5 MOVE WS-LINE TO MLIN05O
             WHEN 6 MOVE WS-LINE TO MLIN06O
             WHEN 7 MOVE WS-LINE TO MLIN07O
             WHEN 8 MOVE WS-LINE TO MLIN08O
           END-EVALUATE.

      *----------------------------------------------------------------*
      * SQL (READ ONLY)                                                *
      *----------------------------------------------------------------*
       8000-CONNECT.
           MOVE 'Y' TO WS-SQL-OK
           IF WS-CONNECTED = 'Y'
               EXIT PARAGRAPH
           END-IF
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_USR' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBUSR FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_PWD' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBPWD FROM ENVIRONMENT-VALUE
           EXEC SQL
               CONNECT TO :WS-DATASRC USER :WS-DBUSR USING :WS-DBPWD
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-CONNECTED
           ELSE
               PERFORM 8900-SQL-ERROR
           END-IF.

       8300-DECLARE-MEM.
           IF WS-XC7-MEM-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0700-CMEM7
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0700-CMEM7
           END-IF
           EXEC SQL
               DECLARE CMEM7 CURSOR FOR
               SELECT COALESCE(M.PAYLOAD ->> 'client_id', ' '),
                      LEFT(COALESCE(M.PAYLOAD ->> 'role', ' '), 10),
                      LEFT(COALESCE(C.NAME, ' '), 30),
                      COALESCE(C.STATUS, ' ')
                 FROM WCL_CLI.CLI_HH_MEMBER M
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = M.PAYLOAD ->> 'client_id'
                WHERE M.PAYLOAD ->> 'household_id' = :WS-HH-ID
                ORDER BY M.HH_MEMBER_ID
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC7-MEM-DECL
           END-IF.

       8400-FETCH-MEM.
           EXEC SQL
               FETCH CMEM7 INTO :WS-G-CLIENT, :WS-G-ROLE, :WS-G-NAME,
                    :WS-G-STATUS
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-M-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-M-EOF
             WHEN OTHER
               PERFORM 4300-COUNT-ACCOUNTS
               ADD 1 TO WS-T-MEM
               ADD WS-N-ACCT TO WS-T-ACCT
               ADD WS-N-ADV TO WS-T-ADV
               ADD 1 TO WS-SEEN
               IF WS-SEEN > WS-SKIP
                   IF WS-M-N < 8
                       ADD 1 TO WS-M-N
                       MOVE WS-G-CLIENT TO MT-CLIENT(WS-M-N)
                       MOVE WS-G-ROLE   TO MT-ROLE(WS-M-N)
                       MOVE WS-G-NAME   TO MT-NAME(WS-M-N)
                       MOVE WS-G-STATUS TO MT-STATUS(WS-M-N)
                       MOVE WS-N-ACCT   TO MT-ACCTS(WS-M-N)
                       MOVE WS-N-ADV    TO MT-ADV(WS-M-N)
                   ELSE
                       MOVE 'Y' TO WS-M-MORE
                   END-IF
               END-IF
           END-EVALUATE.

       8900-SQL-ERROR.
           MOVE 'N' TO WS-SQL-OK
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE SPACES TO WS-DB-ERR
           STRING 'DATABASE ERROR SQLCODE ' WS-E-SQLCODE
                  DELIMITED BY SIZE INTO WS-DB-ERR
           EXEC SQL ROLLBACK END-EXEC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
