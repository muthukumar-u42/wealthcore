      *================================================================*
      * CLIO0300 - ACCOUNT LIST CL03 (MAP CLIM03A)                     *
      * REACHED FROM CLIENT SEARCH (A ON A ROW), CLIENT SUMMARY (PF5)  *
      * OR TYPED CL03.                                                 *
      * LISTS THE ACCOUNTS OF THE CONTEXT CLIENT (CLI_ACCOUNT) BY      *
      * ACCOUNT NUMBER, 8 PER PAGE, WITH TYPE, STATUS, OPEN DATE,      *
      * ADVISOR, BRANCH AND ACTIVE RESTRICTION CODES. A DIFFERENT      *
      * CLIENT ID TYPED -> THAT CLIENT'S ACCOUNTS. PF7 / PF8 PAGE      *
      * (KEYSET ON ACCOUNT NUMBER, PAGE KEYS IN TS QUEUE CL03+TERMID). *
      * S ON A ROW -> ACCOUNT DETAIL (CLIO0400), R -> RESTRICTIONS     *
      * (CLIO0500), C -> CLOSURE REQUEST (CLIO0800).                   *
      * PF2 CLIENT SUMMARY (CLIO0200), PF3 RETURN TO CC-RETURN-PGM.    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIO0300.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC3-ACCT-DECL EXTERNAL    PIC X(1).
       01  WS-XC3-RST-DECL EXTERNAL     PIC X(1).
       COPY CLICOMM.
       COPY CLIM0300.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-C-FOUND                   PIC X(1)  VALUE 'N'.
       01  WS-C-NAME                    PIC X(40).
       01  WS-L-N                       PIC 9(2) VALUE 0.
       01  WS-L-MORE                    PIC X(1) VALUE 'N'.
       01  WS-L-EOF                     PIC X(1) VALUE 'N'.
       01  WS-L-ID OCCURS 8             PIC X(10).
       01  WS-L-TAB.
           05  WS-L-ROW OCCURS 8.
               10  LT-ACCOUNT           PIC X(10).
               10  LT-TYPE              PIC X(2).
               10  LT-STATUS            PIC X(10).
               10  LT-OPEN              PIC X(10).
               10  LT-ADVISOR           PIC X(8).
               10  LT-BRANCH            PIC X(6).
       01  WS-F-ACCOUNT                 PIC X(10).
       01  WS-F-TYPE                    PIC X(2).
       01  WS-F-STATUS                  PIC X(10).
       01  WS-F-OPEN                    PIC X(10).
       01  WS-F-ADVISOR                 PIC X(8).
       01  WS-F-BRANCH                  PIC X(6).
       01  WS-R-ACCOUNT                 PIC X(10).
       01  WS-R-EOF                     PIC X(1) VALUE 'N'.
       01  WS-R-CODE                    PIC X(8).
       01  WS-R-TEXT                    PIC X(26).
       01  WS-AFTER                     PIC X(10).
       01  WS-QNAME                     PIC X(8).
       01  WS-KEY                       PIC X(10).
       01  WS-ITEM                      PIC S9(4) COMP.
       01  WS-PAGE-ED                   PIC Z9.
       01  WS-PAGE-TXT                  PIC X(60).
       01  WS-SEL                       PIC X(1).
       01  WS-SEL-N                     PIC 9(2).
       01  WS-SEL-CNT                   PIC 9(2).
       01  WS-SEL-ACT                   PIC X(1).
       01  WS-I                         PIC 9(2).
       01  WS-NXT                       PIC 9(2).
       01  WS-IN-CLIENT                 PIC X(10).
       01  WS-TARGET                    PIC X(8).
       01  WS-LINE.
           05  LN-ACCOUNT               PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-TYPE                  PIC X(2).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  LN-STATUS                PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-OPEN                  PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-ADVISOR               PIC X(8).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-BRANCH                PIC X(6).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-RST                   PIC X(22).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           MOVE SPACES TO WS-QNAME
           STRING 'CL03' EIBTRMID DELIMITED BY SIZE INTO WS-QNAME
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
           IF CC-RETURN-PGM = SPACES OR CC-RETURN-PGM = 'CLIO0300'
               MOVE 'CLIO0100' TO CC-RETURN-PGM
           END-IF
           IF CC-FROM-PGM NOT = 'CLIO0300'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CLIO0300' TO CC-FROM-PGM
           EXEC CICS RETURN TRANSID('CL03')
                COMMAREA(CLI-COMMAREA) LENGTH(LENGTH OF CLI-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO CC-STATE
           IF CC-CLIENT = SPACES
               MOVE 'TYPE A CLIENT ID' TO CC-MSG
               EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP)
               END-EXEC
               MOVE 0 TO WS-L-N CC-PAGE
           ELSE
               PERFORM 3000-LIST-FIRST
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP)
               END-EXEC
               MOVE SPACES TO CC-STATE
               MOVE 'CLIO0300' TO CC-FROM-PGM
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
             WHEN DFHPF2
               IF CC-CLIENT = SPACES
                   MOVE 'PF2 NEEDS A CLIENT' TO CC-MSG
                   PERFORM 3100-LIST-PAGE
                   PERFORM 5000-SEND
               ELSE
                   MOVE 'CLIO0200' TO WS-TARGET
                   PERFORM 2700-XCTL
               END-IF
             WHEN DFHPF8
               PERFORM 3200-LIST-NEXT
               PERFORM 5000-SEND
             WHEN DFHPF7
               PERFORM 3300-LIST-PREV
               PERFORM 5000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF2 PF3 PF7 PF8' TO CC-MSG
               PERFORM 3100-LIST-PAGE
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           EXEC CICS RECEIVE MAP('CLIM03A') MAPSET('CLIM0300')
                RESP(WS-RESP) END-EXEC
           MOVE SPACES TO WS-IN-CLIENT
           IF WS-RESP = 0 AND CLIDL > 0
               MOVE FUNCTION UPPER-CASE(CLIDI) TO WS-IN-CLIENT
           END-IF
           IF WS-IN-CLIENT NOT = SPACES
              AND WS-IN-CLIENT NOT = CC-CLIENT
               MOVE WS-IN-CLIENT TO CC-CLIENT
               MOVE SPACES TO CC-ACCOUNT
               PERFORM 3000-LIST-FIRST
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           PERFORM 2200-LIST-SELECT
           PERFORM 5000-SEND.

       2200-LIST-SELECT.
           PERFORM 3100-LIST-PAGE
           MOVE 0 TO WS-SEL-CNT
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
                   IF WS-SEL NOT = 'S' AND WS-SEL NOT = 'R'
                      AND WS-SEL NOT = 'C'
                       MOVE 'ONLY S (DETAIL), R (RESTRICTIONS) OR C (CLO
      -                     'SURE) IS VALID' TO CC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   IF WS-I > WS-L-N
                       MOVE 'NO ACCOUNT ON THAT LINE' TO CC-MSG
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
               MOVE 'SELECT ONE ACCOUNT AT A TIME' TO CC-MSG
             WHEN WS-SEL-CNT = 1
               MOVE WS-L-ID(WS-SEL-N) TO CC-ACCOUNT
               EVALUATE WS-SEL-ACT
                 WHEN 'R' MOVE 'CLIO0500' TO WS-TARGET
                 WHEN 'C' MOVE 'CLIO0800' TO WS-TARGET
                 WHEN OTHER MOVE 'CLIO0400' TO WS-TARGET
               END-EVALUATE
               PERFORM 2700-XCTL
             WHEN OTHER
               CONTINUE
           END-EVALUATE.

       2700-XCTL.
           MOVE SPACES TO CC-STATE
           IF CC-STACK-N < 6
               ADD 1 TO CC-STACK-N
               MOVE 'CLIO0300' TO CC-STACK(CC-STACK-N)
           END-IF
           MOVE 'CLIO0300' TO CC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CLI-COMMAREA)
                LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * ACCOUNT LIST (KEYSET PAGES OF 8)                               *
      *----------------------------------------------------------------*
       3000-LIST-FIRST.
           EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP) END-EXEC
           MOVE SPACES TO WS-KEY
           EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                RESP(WS-RESP) END-EXEC
           MOVE 1 TO CC-PAGE CC-TSQ-ITEMS
           PERFORM 3100-LIST-PAGE
           IF WS-L-N = 0 AND CC-MSG = SPACES AND WS-C-FOUND = 'Y'
               MOVE 'CLIENT HAS NO ACCOUNTS' TO CC-MSG
           END-IF.

       3100-LIST-PAGE.
           MOVE SPACES TO WS-AFTER
           IF CC-PAGE > 1
               MOVE CC-PAGE TO WS-ITEM
               EXEC CICS READQ TS QUEUE(WS-QNAME) INTO(WS-KEY)
                    ITEM(WS-ITEM) RESP(WS-RESP) END-EXEC
               IF WS-RESP = 0
                   MOVE WS-KEY TO WS-AFTER
               END-IF
           END-IF
           PERFORM 8000-CONNECT
           MOVE 0 TO WS-L-N
           MOVE 'N' TO WS-L-EOF WS-L-MORE WS-C-FOUND
           MOVE SPACES TO WS-C-NAME
           IF CC-CLIENT = SPACES
               EXIT PARAGRAPH
           END-IF
           IF WS-SQL-OK = 'Y'
               EXEC SQL
                   SELECT COALESCE(NAME, ' ') INTO :WS-C-NAME
                     FROM WCL_CLI.CLI_CLIENT
                    WHERE CLIENT_ID = :CC-CLIENT
               END-EXEC
               EVALUATE TRUE
                 WHEN SQLCODE = 0
                   MOVE 'Y' TO WS-C-FOUND
                 WHEN SQLCODE = 100
                   STRING 'CLIENT ' CC-CLIENT ' NOT FOUND'
                          DELIMITED BY SIZE INTO CC-MSG
                 WHEN OTHER
                   PERFORM 8900-SQL-ERROR
               END-EVALUATE
           END-IF
           IF WS-SQL-OK = 'Y' AND WS-C-FOUND = 'Y'
               PERFORM 8100-DECLARE-LIST
               EXEC SQL OPEN CACL END-EXEC
               PERFORM UNTIL WS-L-EOF = 'Y' OR WS-SQL-OK = 'N'
                   PERFORM 8200-FETCH-LIST
               END-PERFORM
               EXEC SQL CLOSE CACL END-EXEC
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
           END-IF.

       3200-LIST-NEXT.
           PERFORM 3100-LIST-PAGE
           IF WS-L-MORE = 'N'
               MOVE 'NO MORE ACCOUNTS' TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO CC-PAGE
           MOVE WS-L-ID(WS-L-N) TO WS-KEY
           IF CC-PAGE > CC-TSQ-ITEMS
               EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                    RESP(WS-RESP) END-EXEC
               MOVE CC-PAGE TO CC-TSQ-ITEMS
           ELSE
               MOVE CC-PAGE TO WS-ITEM
               EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                    ITEM(WS-ITEM) REWRITE RESP(WS-RESP) END-EXEC
           END-IF
           PERFORM 3100-LIST-PAGE.

       3300-LIST-PREV.
           IF CC-PAGE <= 1
               MOVE 'ALREADY AT THE FIRST PAGE' TO CC-MSG
               PERFORM 3100-LIST-PAGE
               EXIT PARAGRAPH
           END-IF
           SUBTRACT 1 FROM CC-PAGE
           PERFORM 3100-LIST-PAGE.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CLIM03AO
           MOVE WS-USERID TO USERIDO
           MOVE CC-CLIENT TO CLIDO
           MOVE WS-C-NAME TO CNAMEO
           MOVE 'S ACCOUNT    TY STATUS     OPENED     ADVISOR  BRANCH R
      -         'ESTRICTIONS' TO HDRO
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-L-N
               MOVE LT-TYPE(WS-I)    TO LN-TYPE
               MOVE LT-STATUS(WS-I)  TO LN-STATUS
               MOVE LT-OPEN(WS-I)    TO LN-OPEN
               MOVE LT-ADVISOR(WS-I) TO LN-ADVISOR
               MOVE LT-BRANCH(WS-I)  TO LN-BRANCH
               MOVE WS-L-ID(WS-I)    TO LN-ACCOUNT
               PERFORM 4200-RESTRICTIONS
               MOVE WS-R-TEXT TO LN-RST
               PERFORM 5300-PUT-LINE
           END-PERFORM
           COMPUTE WS-NXT = WS-L-N + 1
           PERFORM VARYING WS-I FROM WS-NXT BY 1 UNTIL WS-I > 8
               PERFORM 5400-PROTECT-SEL
           END-PERFORM
           MOVE CC-PAGE TO WS-PAGE-ED
           MOVE SPACES TO WS-PAGE-TXT
           STRING 'PAGE ' WS-PAGE-ED '  ' WS-L-N ' ACCOUNT(S) ON PAGE'
                  DELIMITED BY SIZE INTO WS-PAGE-TXT
           IF WS-L-MORE = 'Y'
               MOVE '  MORE' TO WS-PAGE-TXT(35:6)
           END-IF
           MOVE WS-PAGE-TXT TO PAGEO
           MOVE CC-MSG TO MSGO
           MOVE SPACES TO CC-MSG
           MOVE 'S=DETAIL R=RESTRICTIONS C=CLOSURE PF2=SUMMARY PF7/PF8=P
      -         'AGE PF3=BACK' TO KEYSO
           EXEC CICS SEND MAP('CLIM03A') MAPSET('CLIM0300') ERASE
           END-EXEC.

       5300-PUT-LINE.
           EVALUATE WS-I
             WHEN 1 MOVE WS-LINE TO LIN01O
             WHEN 2 MOVE WS-LINE TO LIN02O
             WHEN 3 MOVE WS-LINE TO LIN03O
             WHEN 4 MOVE WS-LINE TO LIN04O
             WHEN 5 MOVE WS-LINE TO LIN05O
             WHEN 6 MOVE WS-LINE TO LIN06O
             WHEN 7 MOVE WS-LINE TO LIN07O
             WHEN 8 MOVE WS-LINE TO LIN08O
           END-EVALUATE.

       5400-PROTECT-SEL.
           EVALUATE WS-I
             WHEN 1 MOVE DFHBMPRO TO SEL01A
             WHEN 2 MOVE DFHBMPRO TO SEL02A
             WHEN 3 MOVE DFHBMPRO TO SEL03A
             WHEN 4 MOVE DFHBMPRO TO SEL04A
             WHEN 5 MOVE DFHBMPRO TO SEL05A
             WHEN 6 MOVE DFHBMPRO TO SEL06A
             WHEN 7 MOVE DFHBMPRO TO SEL07A
             WHEN 8 MOVE DFHBMPRO TO SEL08A
           END-EVALUATE.

      *----------------------------------------------------------------*
      * SQL (READ ONLY)                                                *
      *----------------------------------------------------------------*
       4200-RESTRICTIONS.
           MOVE SPACES TO WS-R-TEXT
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               EXIT PARAGRAPH
           END-IF
           PERFORM 8300-DECLARE-RST
           MOVE WS-L-ID(WS-I) TO WS-R-ACCOUNT
           EXEC SQL OPEN CRSTA END-EXEC
           MOVE 'N' TO WS-R-EOF
           PERFORM UNTIL WS-R-EOF = 'Y' OR WS-SQL-OK = 'N'
               EXEC SQL FETCH CRSTA INTO :WS-R-CODE END-EXEC
               EVALUATE TRUE
                 WHEN SQLCODE = 100
                   MOVE 'Y' TO WS-R-EOF
                 WHEN SQLCODE NOT = 0
                   PERFORM 8900-SQL-ERROR
                   MOVE 'Y' TO WS-R-EOF
                 WHEN OTHER
                   IF WS-R-TEXT = SPACES
                       MOVE WS-R-CODE TO WS-R-TEXT
                   ELSE
                       STRING FUNCTION TRIM(WS-R-TEXT) ' '
                              FUNCTION TRIM(WS-R-CODE)
                              DELIMITED BY SIZE INTO WS-R-TEXT
                   END-IF
               END-EVALUATE
           END-PERFORM
           EXEC SQL CLOSE CRSTA END-EXEC
           EXEC SQL ROLLBACK END-EXEC.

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

       8100-DECLARE-LIST.
           IF WS-XC3-ACCT-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0300-CACL
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0300-CACL
           END-IF
           EXEC SQL
               DECLARE CACL CURSOR FOR
               SELECT ACCOUNT_NO, COALESCE(ACCT_TYPE, ' '),
                      COALESCE(STATUS, ' '),
                      COALESCE(CAST(OPEN_DATE AS CHAR(10)), ' '),
                      COALESCE(PRIMARY_ADVISOR_ID, ' '),
                      COALESCE(BRANCH, ' ')
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = :CC-CLIENT
                  AND (TRIM(:WS-AFTER) = ''
                       OR ACCOUNT_NO > :WS-AFTER)
                ORDER BY ACCOUNT_NO
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC3-ACCT-DECL
           END-IF.

       8200-FETCH-LIST.
           EXEC SQL
               FETCH CACL INTO :WS-F-ACCOUNT, :WS-F-TYPE,
                    :WS-F-STATUS, :WS-F-OPEN, :WS-F-ADVISOR,
                    :WS-F-BRANCH
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-L-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-L-EOF
             WHEN WS-L-N >= 8
               MOVE 'Y' TO WS-L-MORE WS-L-EOF
             WHEN OTHER
               ADD 1 TO WS-L-N
               MOVE WS-F-TYPE    TO LT-TYPE(WS-L-N)
               MOVE WS-F-STATUS  TO LT-STATUS(WS-L-N)
               MOVE WS-F-OPEN    TO LT-OPEN(WS-L-N)
               MOVE WS-F-ADVISOR TO LT-ADVISOR(WS-L-N)
               MOVE WS-F-BRANCH  TO LT-BRANCH(WS-L-N)
               MOVE WS-F-ACCOUNT TO LT-ACCOUNT(WS-L-N)
               MOVE WS-F-ACCOUNT TO WS-L-ID(WS-L-N)
           END-EVALUATE.

       8300-DECLARE-RST.
           IF WS-XC3-RST-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0300-CRSTA
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0300-CRSTA
           END-IF
           EXEC SQL
               DECLARE CRSTA CURSOR FOR
               SELECT CODE
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE ACCOUNT_NO = :WS-R-ACCOUNT
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= CURRENT_DATE)
                ORDER BY CODE
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC3-RST-DECL
           END-IF.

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
