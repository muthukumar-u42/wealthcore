      *================================================================*
      * CLIO0400 - ACCOUNT DETAIL CL04 (MAP CLIM04A)                   *
      * REACHED FROM THE ACCOUNT LIST OR CLIENT SUMMARY (S ON A ROW)   *
      * OR TYPED CL04.                                                 *
      * SHOWS THE ACCOUNT MASTER (CLI_ACCOUNT) AND ITS CLIENT, THE     *
      * CLISP006 ACCOUNT INQUIRY (CHECK DIGIT, AML RATING, CIP,        *
      * ACTIVE RESTRICTIONS, BUYS / SELLS BLOCKED - CLI-BR-030/031)    *
      * AND THE RESTRICTION HISTORY (CLI_RESTRICTION, ACTIVE AND      *
      * ENDED, NEWEST FIRST, 6 ROWS).                                  *
      * A DIFFERENT ACCOUNT TYPED -> THAT ACCOUNT.                     *
      * PF5 RESTRICTIONS (CLIO0500), PF6 CLOSURE REQUEST (CLIO0800),   *
      * PF2 CLIENT SUMMARY (CLIO0200), PF3 RETURN TO CC-RETURN-PGM.    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIO0400.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC4-RST-DECL EXTERNAL     PIC X(1).
       COPY CLICOMM.
       COPY CLIM0400.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-A-CLIENT                  PIC X(10).
       01  WS-A-TYPE                    PIC X(2).
       01  WS-A-STATUS                  PIC X(10).
       01  WS-A-OPEN                    PIC X(10).
       01  WS-A-REG                     PIC X(20).
       01  WS-A-ADV                     PIC X(8).
       01  WS-A-BRANCH                  PIC X(6).
       01  WS-A-LOT                     PIC X(6).
       01  WS-A-SWEEP                   PIC X(1).
       01  WS-A-SWPGM                   PIC X(10).
       01  WS-A-OPT                     PIC X(2).
       01  WS-A-MARGIN                  PIC X(10).
       01  WS-C-NAME                    PIC X(40).
       01  WS-R-N                       PIC 9(2) VALUE 0.
       01  WS-R-EOF                     PIC X(1) VALUE 'N'.
       01  WS-R-MORE                    PIC X(1) VALUE 'N'.
       01  WS-R-TAB.
           05  WS-R-ROW OCCURS 6.
               10  RT-CODE              PIC X(8).
               10  RT-REASON            PIC X(30).
               10  RT-FROM              PIC X(10).
               10  RT-TO                PIC X(10).
       01  WS-G-CODE                    PIC X(8).
       01  WS-G-REASON                  PIC X(30).
       01  WS-G-FROM                    PIC X(10).
       01  WS-G-TO                      PIC X(10).
       01  WS-I                         PIC 9(2).
       01  WS-IN-ACCT                   PIC X(10).
       01  WS-TARGET                    PIC X(8).
       01  WS-TODAY                     PIC X(10).
       01  WS-LINE.
           05  RL-CODE                  PIC X(8).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  RL-STATE                 PIC X(8).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  RL-FROM                  PIC X(10).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  RL-TO                    PIC X(10).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  RL-REASON                PIC X(30).
      *> CLISP006 PARAMETERS
       01  Q-REQUEST-ID                 PIC X(36).
       01  Q-ACCOUNT                    PIC X(10).
       01  Q-CHECK-IN                   PIC X(1) VALUE ' '.
       01  Q-CLIENT                     PIC X(10).
       01  Q-ACCT-TYPE                  PIC X(2).
       01  Q-STATUS                     PIC X(8).
       01  Q-CHECK-DIGIT                PIC X(1).
       01  Q-AML                        PIC X(4).
       01  Q-CIP                        PIC X(4).
       01  Q-RESTRICTIONS               PIC X(45).
       01  Q-BUY-BLOCKED                PIC X(1).
       01  Q-SELL-BLOCKED               PIC X(1).
       01  SP-RESULT-CODE               PIC X(4).
       01  SP-RESULT-MSG                PIC X(200).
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
           IF CC-RETURN-PGM = SPACES OR CC-RETURN-PGM = 'CLIO0400'
               MOVE 'CLIO0100' TO CC-RETURN-PGM
           END-IF
           IF CC-FROM-PGM NOT = 'CLIO0400'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CLIO0400' TO CC-FROM-PGM
           EXEC CICS RETURN TRANSID('CL04')
                COMMAREA(CLI-COMMAREA) LENGTH(LENGTH OF CLI-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO CC-STATE
           IF CC-ACCOUNT = SPACES
               MOVE 'TYPE AN ACCOUNT NUMBER' TO CC-MSG
           ELSE
               PERFORM 4000-READ-ACCOUNT
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE SPACES TO CC-STATE
               MOVE 'CLIO0400' TO CC-FROM-PGM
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
             WHEN DFHPF5
               MOVE 'CLIO0500' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF6
               MOVE 'CLIO0800' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF2
               MOVE 'CLIO0200' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF2 PF3 PF5 PF6' TO CC-MSG
               PERFORM 4000-READ-ACCOUNT
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           EXEC CICS RECEIVE MAP('CLIM04A') MAPSET('CLIM0400')
                RESP(WS-RESP) END-EXEC
           MOVE SPACES TO WS-IN-ACCT
           IF WS-RESP = 0 AND ACCTL > 0
               MOVE FUNCTION UPPER-CASE(ACCTI) TO WS-IN-ACCT
           END-IF
           IF WS-IN-ACCT NOT = SPACES
              AND WS-IN-ACCT NOT = CC-ACCOUNT
               MOVE WS-IN-ACCT TO CC-ACCOUNT
           END-IF
           PERFORM 4000-READ-ACCOUNT
           PERFORM 5000-SEND.

       2700-GOTO.
           PERFORM 4000-READ-ACCOUNT
           IF WS-FOUND NOT = 'Y'
               IF CC-MSG = SPACES
                   MOVE 'ENTER AN ACCOUNT FIRST' TO CC-MSG
               END-IF
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO CC-STATE
           IF CC-STACK-N < 6
               ADD 1 TO CC-STACK-N
               MOVE 'CLIO0400' TO CC-STACK(CC-STACK-N)
           END-IF
           MOVE 'CLIO0400' TO CC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CLI-COMMAREA)
                LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * READ ACCOUNT                                                   *
      *----------------------------------------------------------------*
       4000-READ-ACCOUNT.
           MOVE 'N' TO WS-FOUND
           MOVE 0 TO WS-R-N
           MOVE 'N' TO WS-R-MORE
           IF CC-ACCOUNT = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COALESCE(A.CLIENT_ID, ' '),
                      COALESCE(A.ACCT_TYPE, ' '),
                      COALESCE(A.STATUS, ' '),
                      COALESCE(CAST(A.OPEN_DATE AS CHAR(10)), ' '),
                      COALESCE(A.REGISTRATION, ' '),
                      COALESCE(A.PRIMARY_ADVISOR_ID, ' '),
                      COALESCE(A.BRANCH, ' '),
                      COALESCE(A.LOT_METHOD, ' '),
                      COALESCE(A.SWEEP_FLAG, ' '),
                      COALESCE(A.SWEEP_PROGRAM, ' '),
                      COALESCE(A.OPTIONS_LEVEL, ' '),
                      COALESCE(CAST(A.MARGIN_AGREEMENT_DATE
                               AS CHAR(10)), ' '),
                      COALESCE(C.NAME, ' ')
                 INTO :WS-A-CLIENT, :WS-A-TYPE, :WS-A-STATUS,
                      :WS-A-OPEN, :WS-A-REG, :WS-A-ADV, :WS-A-BRANCH,
                      :WS-A-LOT, :WS-A-SWEEP, :WS-A-SWPGM, :WS-A-OPT,
                      :WS-A-MARGIN, :WS-C-NAME
                 FROM WCL_CLI.CLI_ACCOUNT A
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = A.CLIENT_ID
                WHERE A.ACCOUNT_NO = :CC-ACCOUNT
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               STRING 'ACCOUNT ' CC-ACCOUNT ' NOT FOUND'
                      DELIMITED BY SIZE INTO CC-MSG
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-EVALUATE
           MOVE 'Y' TO WS-FOUND
           IF WS-A-CLIENT NOT = SPACES
               MOVE WS-A-CLIENT TO CC-CLIENT
           END-IF
           PERFORM 8300-DECLARE-RST
           EXEC SQL OPEN CRSTH END-EXEC
           MOVE 'N' TO WS-R-EOF
           PERFORM UNTIL WS-R-EOF = 'Y' OR WS-SQL-OK = 'N'
               PERFORM 8400-FETCH-RST
           END-PERFORM
           EXEC SQL CLOSE CRSTH END-EXEC
           EXEC SQL
               SELECT CAST(CURRENT_DATE AS CHAR(10))
                 INTO :WS-TODAY
           END-EXEC
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 4500-INQUIRY.

       4500-INQUIRY.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO Q-REQUEST-ID
           STRING 'CL04' WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO Q-REQUEST-ID
           MOVE CC-ACCOUNT TO Q-ACCOUNT
           MOVE ' ' TO Q-CHECK-IN
           MOVE SPACES TO Q-CLIENT Q-ACCT-TYPE Q-STATUS Q-CHECK-DIGIT
                          Q-AML Q-CIP Q-RESTRICTIONS Q-BUY-BLOCKED
                          Q-SELL-BLOCKED SP-RESULT-CODE SP-RESULT-MSG
           CALL 'CLISP006' USING Q-REQUEST-ID Q-ACCOUNT Q-CHECK-IN
                Q-CLIENT Q-ACCT-TYPE Q-STATUS Q-CHECK-DIGIT Q-AML
                Q-CIP Q-RESTRICTIONS Q-BUY-BLOCKED Q-SELL-BLOCKED
                SP-RESULT-CODE SP-RESULT-MSG
           END-CALL
           IF SP-RESULT-CODE NOT = '0000' AND CC-MSG = SPACES
               STRING 'CLISP006 ' SP-RESULT-CODE ': ' SP-RESULT-MSG
                      DELIMITED BY SIZE INTO CC-MSG
           END-IF.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CLIM04AO
           MOVE WS-USERID TO USERIDO
           MOVE CC-ACCOUNT TO ACCTO
           MOVE '  CODE     STATE     FROM        TO          REASON'
             TO RHDRO
           IF WS-FOUND = 'Y'
               MOVE WS-A-TYPE TO ATYPEO
               MOVE WS-A-STATUS TO STATO
               MOVE WS-A-OPEN TO OPENO
               MOVE WS-A-CLIENT TO CLIDO
               MOVE WS-C-NAME TO CNAMEO
               MOVE WS-A-REG TO REGO
               MOVE WS-A-ADV TO ADVO
               MOVE WS-A-BRANCH TO BRNO
               MOVE WS-A-LOT TO LOTO
               MOVE WS-A-SWEEP TO SWEEPO
               MOVE WS-A-SWPGM TO SWPGMO
               MOVE WS-A-OPT TO OPTO
               MOVE WS-A-MARGIN TO MRGNO
               IF SP-RESULT-CODE = '0000'
                   MOVE Q-CHECK-DIGIT TO DIGITO
                   MOVE Q-AML TO AMLO
                   MOVE Q-CIP TO CIPO
                   MOVE Q-BUY-BLOCKED TO BUYBO
                   MOVE Q-SELL-BLOCKED TO SELBO
                   IF Q-RESTRICTIONS = SPACES
                       MOVE 'NONE' TO ARSTO
                   ELSE
                       MOVE Q-RESTRICTIONS TO ARSTO
                   END-IF
               END-IF
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-R-N
                   MOVE RT-CODE(WS-I)   TO RL-CODE
                   MOVE RT-FROM(WS-I)   TO RL-FROM
                   MOVE RT-TO(WS-I)     TO RL-TO
                   MOVE RT-REASON(WS-I) TO RL-REASON
                   IF RT-TO(WS-I) = SPACES
                      OR RT-TO(WS-I) >= WS-TODAY
                       MOVE 'ACTIVE' TO RL-STATE
                   ELSE
                       MOVE 'ENDED' TO RL-STATE
                   END-IF
                   PERFORM 5300-PUT-LINE
               END-PERFORM
               IF WS-R-N = 0 AND CC-MSG = SPACES
                   MOVE 'NO RESTRICTIONS ON THIS ACCOUNT' TO CC-MSG
               END-IF
           END-IF
           MOVE CC-MSG TO MSGO
           MOVE SPACES TO CC-MSG
           MOVE 'ENTER=REFRESH/ACCOUNT PF5=RESTRICTIONS PF6=CLOSURE PF2=
      -         'SUMMARY PF3=BACK' TO KEYSO
           EXEC CICS SEND MAP('CLIM04A') MAPSET('CLIM0400') ERASE
           END-EXEC.

       5300-PUT-LINE.
           EVALUATE WS-I
             WHEN 1 MOVE WS-LINE TO RLIN01O
             WHEN 2 MOVE WS-LINE TO RLIN02O
             WHEN 3 MOVE WS-LINE TO RLIN03O
             WHEN 4 MOVE WS-LINE TO RLIN04O
             WHEN 5 MOVE WS-LINE TO RLIN05O
             WHEN 6 MOVE WS-LINE TO RLIN06O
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

       8300-DECLARE-RST.
           IF WS-XC4-RST-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0400-CRSTH
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0400-CRSTH
           END-IF
           EXEC SQL
               DECLARE CRSTH CURSOR FOR
               SELECT COALESCE(CODE, ' '),
                      LEFT(COALESCE(REASON, ' '), 30),
                      COALESCE(CAST(EFF_FROM AS CHAR(10)), ' '),
                      COALESCE(CAST(EFF_TO AS CHAR(10)), ' ')
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE ACCOUNT_NO = :CC-ACCOUNT
                ORDER BY EFF_FROM DESC, CODE
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC4-RST-DECL
           END-IF.

       8400-FETCH-RST.
           EXEC SQL
               FETCH CRSTH INTO :WS-G-CODE, :WS-G-REASON, :WS-G-FROM,
                    :WS-G-TO
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-R-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-R-EOF
             WHEN WS-R-N >= 6
               MOVE 'Y' TO WS-R-MORE WS-R-EOF
             WHEN OTHER
               ADD 1 TO WS-R-N
               MOVE WS-G-CODE   TO RT-CODE(WS-R-N)
               MOVE WS-G-REASON TO RT-REASON(WS-R-N)
               MOVE WS-G-FROM   TO RT-FROM(WS-R-N)
               MOVE WS-G-TO     TO RT-TO(WS-R-N)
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
