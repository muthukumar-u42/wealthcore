      *================================================================*
      * CLIO0500 - RESTRICTION MAINTENANCE CL05 (MAP CLIM05A)          *
      * REACHED FROM THE ACCOUNT LIST (R ON A ROW) OR ACCOUNT DETAIL   *
      * (PF5), OR TYPED CL05.                                          *
      * SHOWS THE ACCOUNT, ITS ACTIVE RESTRICTION CODES (CLISP006) AND *
      * THE RESTRICTION HISTORY (CLI_RESTRICTION, 6 ROWS).             *
      * PF5 APPLIES THE ENTRY THROUGH CLISP009 (RESTRICTION ADD /      *
      * REMOVE, CLI-BR-030/031): ACTION A ADD / R REMOVE, CODE,        *
      * REASON (REQUIRED ON ADD), END DATE YYYYMMDD (BLANK =           *
      * OPEN-ENDED). SYSTEM-OWNED CODES ARE REFUSED BY CLISP009.       *
      * A DIFFERENT ACCOUNT TYPED + ENTER -> THAT ACCOUNT.             *
      * PF4 ACCOUNT DETAIL (CLIO0400), PF2 CLIENT SUMMARY (CLIO0200),  *
      * PF3 RETURN TO THE CALLER (RETURN STACK).                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIO0500.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC5-RST-DECL EXTERNAL     PIC X(1).
       COPY CLICOMM.
       COPY CLIM0500.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-KEEP-ENTRY                PIC X(1)  VALUE 'N'.
       01  WS-A-CLIENT                  PIC X(10).
       01  WS-A-STATUS                  PIC X(10).
       01  WS-C-NAME                    PIC X(40).
       01  WS-R-N                       PIC 9(2) VALUE 0.
       01  WS-R-EOF                     PIC X(1) VALUE 'N'.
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
       01  WS-TODAY                     PIC X(10).
       01  WS-IN-ACCT                   PIC X(10).
       01  WS-IN-ACT                    PIC X(1).
       01  WS-IN-CODE                   PIC X(8).
       01  WS-IN-REASON                 PIC X(60).
       01  WS-IN-EFFTO                  PIC X(8).
       01  WS-TARGET                    PIC X(8).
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
      *> CLISP009 PARAMETERS
       01  R-REQUEST-ID                 PIC X(36).
       01  R-ACCOUNT                    PIC X(10).
       01  R-ACTION                     PIC X(1).
       01  R-CODE                       PIC X(8).
       01  R-REASON                     PIC X(120).
       01  R-EFF-TO                     PIC X(8).
       01  R-USER                       PIC X(8).
       01  R-RST-ID                     PIC X(20).
       01  R-ACTIVE                     PIC X(60).
       01  R-RESULT-CODE                PIC X(4).
       01  R-RESULT-MSG                 PIC X(200).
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
           IF CC-FROM-PGM NOT = 'CLIO0500'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CLIO0500' TO CC-FROM-PGM
           EXEC CICS RETURN TRANSID('CL05')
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
               MOVE 'CLIO0500' TO CC-FROM-PGM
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
               PERFORM 2300-APPLY
             WHEN DFHPF4
               MOVE 'CLIO0400' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF2
               MOVE 'CLIO0200' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF2 PF3 PF4 PF5' TO CC-MSG
               PERFORM 4000-READ-ACCOUNT
               PERFORM 5000-SEND
           END-EVALUATE.

       2200-RECEIVE.
           EXEC CICS RECEIVE MAP('CLIM05A') MAPSET('CLIM0500')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           IF ACCTL > 0
               MOVE FUNCTION UPPER-CASE(ACCTI) TO WS-IN-ACCT
           END-IF
           IF ACTL > 0
               MOVE FUNCTION UPPER-CASE(ACTI) TO WS-IN-ACT
           END-IF
           IF CODEL > 0
               MOVE FUNCTION UPPER-CASE(CODEI) TO WS-IN-CODE
           END-IF
           IF REASONL > 0
               MOVE REASONI TO WS-IN-REASON
           END-IF
           IF EFFTOL > 0
               MOVE EFFTOI TO WS-IN-EFFTO
           END-IF.

       2100-ENTER.
           MOVE SPACES TO WS-IN-ACCT WS-IN-ACT WS-IN-CODE
                          WS-IN-REASON WS-IN-EFFTO
           PERFORM 2200-RECEIVE
           IF WS-IN-ACCT NOT = SPACES
              AND WS-IN-ACCT NOT = CC-ACCOUNT
               MOVE WS-IN-ACCT TO CC-ACCOUNT
           END-IF
           IF WS-IN-ACT NOT = SPACES OR WS-IN-CODE NOT = SPACES
              OR WS-IN-REASON NOT = SPACES
              OR WS-IN-EFFTO NOT = SPACES
               MOVE 'Y' TO WS-KEEP-ENTRY
               MOVE 'ENTRY NOT APPLIED - PRESS PF5 TO APPLY' TO CC-MSG
           END-IF
           PERFORM 4000-READ-ACCOUNT
           PERFORM 5000-SEND.

       2300-APPLY.
           MOVE SPACES TO WS-IN-ACCT WS-IN-ACT WS-IN-CODE
                          WS-IN-REASON WS-IN-EFFTO
           PERFORM 2200-RECEIVE
           IF WS-IN-ACCT NOT = SPACES
              AND WS-IN-ACCT NOT = CC-ACCOUNT
               MOVE WS-IN-ACCT TO CC-ACCOUNT
           END-IF
           PERFORM 4000-READ-ACCOUNT
           IF WS-FOUND NOT = 'Y'
               IF CC-MSG = SPACES
                   MOVE 'ENTER AN ACCOUNT FIRST' TO CC-MSG
               END-IF
               MOVE 'Y' TO WS-KEEP-ENTRY
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           EVALUATE TRUE
             WHEN WS-IN-ACT = SPACES
               MOVE 'ENTER ACTION A (ADD) OR R (REMOVE)' TO CC-MSG
             WHEN WS-IN-ACT NOT = 'A' AND WS-IN-ACT NOT = 'R'
               MOVE 'ACTION MUST BE A (ADD) OR R (REMOVE)' TO CC-MSG
             WHEN WS-IN-CODE = SPACES
               MOVE 'ENTER A RESTRICTION CODE' TO CC-MSG
             WHEN WS-IN-ACT = 'A' AND WS-IN-REASON = SPACES
               MOVE 'A REASON IS REQUIRED TO ADD A RESTRICTION'
                 TO CC-MSG
             WHEN WS-IN-EFFTO NOT = SPACES
              AND WS-IN-EFFTO NOT NUMERIC
               MOVE 'END DATE MUST BE YYYYMMDD' TO CC-MSG
             WHEN WS-IN-ACT = 'R' AND WS-IN-EFFTO NOT = SPACES
               MOVE 'END DATE IS NOT USED ON REMOVE' TO CC-MSG
           END-EVALUATE
           IF CC-MSG NOT = SPACES
               MOVE 'Y' TO WS-KEEP-ENTRY
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           PERFORM 4600-CALL-CLISP009
           IF R-RESULT-CODE = '0000'
               MOVE SPACES TO WS-IN-ACT WS-IN-CODE WS-IN-REASON
                              WS-IN-EFFTO
               STRING 'CLISP009: ' FUNCTION TRIM(R-RESULT-MSG)
                      DELIMITED BY SIZE INTO CC-MSG
               PERFORM 4000-READ-ACCOUNT
           ELSE
               MOVE 'Y' TO WS-KEEP-ENTRY
               STRING 'CLISP009 ' R-RESULT-CODE ': '
                      FUNCTION TRIM(R-RESULT-MSG)
                      DELIMITED BY SIZE INTO CC-MSG
           END-IF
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
               MOVE 'CLIO0500' TO CC-STACK(CC-STACK-N)
           END-IF
           MOVE 'CLIO0500' TO CC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CLI-COMMAREA)
                LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * READ ACCOUNT                                                   *
      *----------------------------------------------------------------*
       4000-READ-ACCOUNT.
           MOVE 'N' TO WS-FOUND
           MOVE 0 TO WS-R-N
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
                      COALESCE(A.STATUS, ' '),
                      COALESCE(C.NAME, ' ')
                 INTO :WS-A-CLIENT, :WS-A-STATUS, :WS-C-NAME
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
           EXEC SQL OPEN CRST5 END-EXEC
           MOVE 'N' TO WS-R-EOF
           PERFORM UNTIL WS-R-EOF = 'Y' OR WS-SQL-OK = 'N'
               PERFORM 8400-FETCH-RST
           END-PERFORM
           EXEC SQL CLOSE CRST5 END-EXEC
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
           PERFORM 4700-REQUEST-ID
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

       4600-CALL-CLISP009.
           PERFORM 4700-REQUEST-ID
           MOVE Q-REQUEST-ID TO R-REQUEST-ID
           MOVE CC-ACCOUNT TO R-ACCOUNT
           MOVE WS-IN-ACT TO R-ACTION
           MOVE WS-IN-CODE TO R-CODE
           MOVE WS-IN-REASON TO R-REASON
           MOVE WS-IN-EFFTO TO R-EFF-TO
           MOVE WS-USERID TO R-USER
           MOVE SPACES TO R-RST-ID R-ACTIVE R-RESULT-CODE R-RESULT-MSG
           CALL 'CLISP009' USING R-REQUEST-ID R-ACCOUNT R-ACTION
                R-CODE R-REASON R-EFF-TO R-USER R-RST-ID R-ACTIVE
                R-RESULT-CODE R-RESULT-MSG
           END-CALL.

       4700-REQUEST-ID.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO Q-REQUEST-ID
           STRING 'CL05' WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO Q-REQUEST-ID.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CLIM05AO
           MOVE WS-USERID TO USERIDO
           MOVE CC-ACCOUNT TO ACCTO
           MOVE '  CODE     STATE     FROM        TO          REASON'
             TO RHDRO
           IF WS-KEEP-ENTRY = 'Y'
               MOVE WS-IN-ACT TO ACTO
               MOVE WS-IN-CODE TO CODEO
               MOVE WS-IN-REASON TO REASONO
               MOVE WS-IN-EFFTO TO EFFTOO
           END-IF
           IF WS-FOUND = 'Y'
               MOVE WS-A-STATUS TO STATO
               MOVE WS-A-CLIENT TO CLIDO
               MOVE WS-C-NAME TO CNAMEO
               IF SP-RESULT-CODE = '0000'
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
           END-IF
           MOVE CC-MSG TO MSGO
           MOVE SPACES TO CC-MSG
           MOVE 'ENTER=ACCT PF5=APPLY PF4=DETAIL PF2=SUMMARY PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CLIM05A') MAPSET('CLIM0500') ERASE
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
      * SQL (READ ONLY; CLISP009 WRITES)                               *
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
           IF WS-XC5-RST-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0500-CRST5
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0500-CRST5
           END-IF
           EXEC SQL
               DECLARE CRST5 CURSOR FOR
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
               MOVE 'X' TO WS-XC5-RST-DECL
           END-IF.

       8400-FETCH-RST.
           EXEC SQL
               FETCH CRST5 INTO :WS-G-CODE, :WS-G-REASON, :WS-G-FROM,
                    :WS-G-TO
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-R-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-R-EOF
             WHEN WS-R-N >= 6
               MOVE 'Y' TO WS-R-EOF
             WHEN OTHER
               ADD 1 TO WS-R-N
               MOVE WS-G-CODE   TO RT-CODE(WS-R-N)
               MOVE WS-G-REASON TO RT-REASON(WS-R-N)
               MOVE WS-G-FROM   TO RT-FROM(WS-R-N)
               IF WS-G-TO = '9999-12-31'
                   MOVE SPACES TO RT-TO(WS-R-N)
               ELSE
                   MOVE WS-G-TO TO RT-TO(WS-R-N)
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
