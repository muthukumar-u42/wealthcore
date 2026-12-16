      *================================================================*
      * CLIO0800 - CLOSURE REQUEST CL08 (MAP CLIM08A)                  *
      * REACHED FROM THE ACCOUNT LIST (C ON A ROW) OR ACCOUNT DETAIL   *
      * (PF6), OR TYPED CL08.                                          *
      * SHOWS THE ACCOUNT, ITS STATUS AND THE CLOSURE BLOCKERS AS THEY *
      * STAND NOW (CLI-BR-031, THE CHECKS CLISP007 MAKES):             *
      *   POSITIONS  NON-ZERO TD / SD / SHORT QUANTITY (POS)           *
      *   CASH       CASH + SWEEP ON THE LATEST BALANCE (CSH)          *
      *   ORDERS     WORKING ORDERS NW / SA / RT / PF (ORD)            *
      *   FAILS      OPEN OR BOUGHT-IN FAILS O / B (STL)               *
      *   CPA        UNPAID ENTITLEMENTS CALC / HELD (CPA)             *
      * PF5 SUBMITS THE REQUEST TO CLISP007: ACTION C START CLOSING    *
      * (OPEN / RESTRICTED -> CLOSING), F FINALISE (CLOSING ->         *
      * CLOSED); FINAL CHECK Y WAIVES THE CASH BLOCKER. CLISP007       *
      * RE-CHECKS THE BLOCKERS AND REFUSES WHEN ANY IS OUTSTANDING.    *
      * A DIFFERENT ACCOUNT TYPED + ENTER -> THAT ACCOUNT.             *
      * PF4 ACCOUNT DETAIL (CLIO0400), PF2 CLIENT SUMMARY (CLIO0200),  *
      * PF3 RETURN TO THE CALLER (RETURN STACK).                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIO0800.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY CLICOMM.
       COPY CLIM0800.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-KEEP-ENTRY                PIC X(1)  VALUE 'N'.
       01  WS-A-CLIENT                  PIC X(10).
       01  WS-A-TYPE                    PIC X(2).
       01  WS-A-STATUS                  PIC X(10).
       01  WS-C-NAME                    PIC X(40).
       01  WS-B-POS                     PIC S9(9) VALUE 0.
       01  WS-B-ORD                     PIC S9(9) VALUE 0.
       01  WS-B-FAIL                    PIC S9(9) VALUE 0.
       01  WS-B-CPA                     PIC S9(9) VALUE 0.
       01  WS-B-CASH                    PIC S9(13)V99 VALUE 0.
       01  WS-BLOCK-N                   PIC 9(2) VALUE 0.
       01  WS-IN-ACCT                   PIC X(10).
       01  WS-IN-ACT                    PIC X(1).
       01  WS-IN-FCHK                   PIC X(1).
       01  WS-TARGET                    PIC X(8).
       01  WS-I                         PIC 9(2).
       01  WS-ED-CNT                    PIC ZZZ,ZZZ,ZZ9.
       01  WS-ED-CASH                   PIC ---,---,---,--9.99.
       01  WS-LINE.
           05  BL-NAME                  PIC X(12).
           05  BL-VALUE                 PIC X(20).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  BL-STATE                 PIC X(10).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  BL-TEXT                  PIC X(31).
       01  WS-RES                       PIC X(77).
      *> CLISP007 PARAMETERS
       01  K-REQUEST-ID                 PIC X(36).
       01  K-ACCOUNT                    PIC X(10).
       01  K-ACTION                     PIC X(1).
       01  K-FINAL-CHECK                PIC X(1).
       01  K-USER                       PIC X(8).
       01  K-STATUS                     PIC X(10).
       01  K-BLOCKERS                   PIC X(80).
       01  K-RESULT-CODE                PIC X(4).
       01  K-RESULT-MSG                 PIC X(200).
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
           MOVE SPACES TO WS-RES
           IF CC-FROM-PGM NOT = 'CLIO0800'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CLIO0800' TO CC-FROM-PGM
           EXEC CICS RETURN TRANSID('CL08')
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
               MOVE 'CLIO0800' TO CC-FROM-PGM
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
               PERFORM 2300-SUBMIT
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
           MOVE SPACES TO WS-IN-ACCT WS-IN-ACT WS-IN-FCHK
           EXEC CICS RECEIVE MAP('CLIM08A') MAPSET('CLIM0800')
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
           IF FCHKL > 0
               MOVE FUNCTION UPPER-CASE(FCHKI) TO WS-IN-FCHK
           END-IF.

       2100-ENTER.
           PERFORM 2200-RECEIVE
           IF WS-IN-ACCT NOT = SPACES
              AND WS-IN-ACCT NOT = CC-ACCOUNT
               MOVE WS-IN-ACCT TO CC-ACCOUNT
           ELSE
               IF WS-IN-ACT NOT = SPACES
                  OR WS-IN-FCHK NOT = SPACES
                   MOVE 'Y' TO WS-KEEP-ENTRY
                   MOVE 'REQUEST NOT SUBMITTED - PRESS PF5 TO SUBMIT'
                     TO CC-MSG
               END-IF
           END-IF
           PERFORM 4000-READ-ACCOUNT
           PERFORM 5000-SEND.

       2300-SUBMIT.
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
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           EVALUATE TRUE
             WHEN WS-IN-ACT = SPACES
               MOVE 'ENTER ACTION C (START CLOSING) OR F (FINALISE)'
                 TO CC-MSG
             WHEN WS-IN-ACT NOT = 'C' AND WS-IN-ACT NOT = 'F'
               MOVE 'ACTION MUST BE C (START CLOSING) OR F (FINALISE)'
                 TO CC-MSG
             WHEN WS-IN-FCHK NOT = SPACES AND WS-IN-FCHK NOT = 'Y'
              AND WS-IN-FCHK NOT = 'N'
               MOVE 'FINAL CHECK MUST BE Y OR N' TO CC-MSG
           END-EVALUATE
           IF CC-MSG NOT = SPACES
               MOVE 'Y' TO WS-KEEP-ENTRY
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           IF WS-IN-FCHK = SPACES
               MOVE 'N' TO WS-IN-FCHK
           END-IF
           PERFORM 4600-CALL-CLISP007
           MOVE SPACES TO WS-RES
           IF K-RESULT-CODE = '0000'
               MOVE SPACES TO WS-IN-ACT WS-IN-FCHK
               STRING 'CLISP007: ' FUNCTION TRIM(K-RESULT-MSG)
                      DELIMITED BY SIZE INTO CC-MSG
               STRING 'RESULT 0000  STATUS NOW '
                      FUNCTION TRIM(K-STATUS)
                      DELIMITED BY SIZE INTO WS-RES
           ELSE
               MOVE 'Y' TO WS-KEEP-ENTRY
               STRING 'CLISP007 ' K-RESULT-CODE ': '
                      FUNCTION TRIM(K-RESULT-MSG)
                      DELIMITED BY SIZE INTO CC-MSG
               IF K-BLOCKERS NOT = SPACES
                   STRING 'BLOCKERS: ' FUNCTION TRIM(K-BLOCKERS)
                          DELIMITED BY SIZE INTO WS-RES
               END-IF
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
               MOVE 'CLIO0800' TO CC-STACK(CC-STACK-N)
           END-IF
           MOVE 'CLIO0800' TO CC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CLI-COMMAREA)
                LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * READ ACCOUNT AND BLOCKERS                                      *
      *----------------------------------------------------------------*
       4000-READ-ACCOUNT.
           MOVE 'N' TO WS-FOUND
           MOVE 0 TO WS-B-POS WS-B-ORD WS-B-FAIL WS-B-CPA WS-B-CASH
                     WS-BLOCK-N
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
                      COALESCE(C.NAME, ' ')
                 INTO :WS-A-CLIENT, :WS-A-TYPE, :WS-A-STATUS,
                      :WS-C-NAME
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
           EXEC SQL
               SELECT COUNT(*)
                 INTO :WS-B-POS
                 FROM WCL_POS.POS_POSITION
                WHERE ACCOUNT_NO = :CC-ACCOUNT
                  AND (COALESCE(TD_QTY, 0) <> 0
                       OR COALESCE(SD_QTY, 0) <> 0
                       OR COALESCE(SHORT_QTY, 0) <> 0)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           END-IF
           EXEC SQL
               SELECT COALESCE(SUM(COALESCE(CASH_BAL, 0)
                                 + COALESCE(SWEEP_BAL, 0)), 0)
                 INTO :WS-B-CASH
                 FROM WCL_CSH.CSH_BALANCE_LATEST
                WHERE ACCOUNT_NO = :CC-ACCOUNT
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           END-IF
           EXEC SQL
               SELECT COUNT(*)
                 INTO :WS-B-ORD
                 FROM WCL_ORD.ORD_ORDER
                WHERE ACCOUNT_NO = :CC-ACCOUNT
                  AND STATUS IN ('NW', 'SA', 'RT', 'PF')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           END-IF
           EXEC SQL
               SELECT COUNT(*)
                 INTO :WS-B-FAIL
                 FROM WCL_STL.STL_FAIL
                WHERE ACCOUNT_NO = :CC-ACCOUNT
                  AND STATUS IN ('O', 'B')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           END-IF
           EXEC SQL
               SELECT COUNT(*)
                 INTO :WS-B-CPA
                 FROM WCL_CPA.CPA_ENTITLEMENT
                WHERE ACCOUNT_NO = :CC-ACCOUNT
                  AND TRIM(STATUS) IN ('CALC', 'HELD')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
           END-IF.

       4600-CALL-CLISP007.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO K-REQUEST-ID
           STRING 'CL08' WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO K-REQUEST-ID
           MOVE CC-ACCOUNT TO K-ACCOUNT
           MOVE WS-IN-ACT TO K-ACTION
           MOVE WS-IN-FCHK TO K-FINAL-CHECK
           MOVE WS-USERID TO K-USER
           MOVE SPACES TO K-STATUS K-BLOCKERS K-RESULT-CODE
                          K-RESULT-MSG
           CALL 'CLISP007' USING K-REQUEST-ID K-ACCOUNT K-ACTION
                K-FINAL-CHECK K-USER K-STATUS K-BLOCKERS
                K-RESULT-CODE K-RESULT-MSG
           END-CALL.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CLIM08AO
           MOVE WS-USERID TO USERIDO
           MOVE CC-ACCOUNT TO ACCTO
           MOVE '  BLOCKER     COUNT/AMOUNT        STATE       MEANING'
             TO BHDRO
           IF WS-KEEP-ENTRY = 'Y'
               MOVE WS-IN-ACT TO ACTO
               MOVE WS-IN-FCHK TO FCHKO
           END-IF
           MOVE WS-RES TO RESO
           IF WS-FOUND = 'Y'
               MOVE WS-A-STATUS TO STATO
               MOVE WS-A-TYPE TO ATYPEO
               MOVE WS-A-CLIENT TO CLIDO
               MOVE WS-C-NAME TO CNAMEO
               PERFORM 5100-BLOCKER-LINES
               EVALUATE TRUE
                 WHEN WS-A-STATUS = 'CLOSED'
                   MOVE 'ACCOUNT IS CLOSED' TO ELIGO
                 WHEN WS-BLOCK-N > 0
                   MOVE 'BLOCKED - CLEAR THE BLOCKERS BEFORE CLOSURE'
                     TO ELIGO
                 WHEN WS-A-STATUS = 'CLOSING'
                   MOVE 'READY TO FINALISE (ACTION F)' TO ELIGO
                 WHEN OTHER
                   MOVE 'READY TO START CLOSING (ACTION C)' TO ELIGO
               END-EVALUATE
           END-IF
           MOVE CC-MSG TO MSGO
           MOVE SPACES TO CC-MSG
           MOVE 'ENTER=ACCT PF5=SUBMIT PF4=DETAIL PF2=SUMMARY PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CLIM08A') MAPSET('CLIM0800') ERASE
           END-EXEC.

       5100-BLOCKER-LINES.
           MOVE SPACES TO WS-LINE
           MOVE 'POSITIONS' TO BL-NAME
           MOVE WS-B-POS TO WS-ED-CNT
           MOVE WS-ED-CNT TO BL-VALUE
           MOVE 'NON-ZERO POSITIONS' TO BL-TEXT
           IF WS-B-POS > 0
               MOVE 'BLOCKING' TO BL-STATE
               ADD 1 TO WS-BLOCK-N
           ELSE
               MOVE 'CLEAR' TO BL-STATE
           END-IF
           MOVE 1 TO WS-I
           PERFORM 5300-PUT-LINE
           MOVE SPACES TO WS-LINE
           MOVE 'CASH+SWEEP' TO BL-NAME
           MOVE WS-B-CASH TO WS-ED-CASH
           MOVE WS-ED-CASH TO BL-VALUE
           MOVE 'WAIVED IF FINAL CHECK ISSUED' TO BL-TEXT
           IF WS-B-CASH NOT = 0
               MOVE 'BLOCKING' TO BL-STATE
               ADD 1 TO WS-BLOCK-N
           ELSE
               MOVE 'CLEAR' TO BL-STATE
           END-IF
           MOVE 2 TO WS-I
           PERFORM 5300-PUT-LINE
           MOVE SPACES TO WS-LINE
           MOVE 'ORDERS' TO BL-NAME
           MOVE WS-B-ORD TO WS-ED-CNT
           MOVE WS-ED-CNT TO BL-VALUE
           MOVE 'WORKING ORDERS' TO BL-TEXT
           IF WS-B-ORD > 0
               MOVE 'BLOCKING' TO BL-STATE
               ADD 1 TO WS-BLOCK-N
           ELSE
               MOVE 'CLEAR' TO BL-STATE
           END-IF
           MOVE 3 TO WS-I
           PERFORM 5300-PUT-LINE
           MOVE SPACES TO WS-LINE
           MOVE 'FAILS' TO BL-NAME
           MOVE WS-B-FAIL TO WS-ED-CNT
           MOVE WS-ED-CNT TO BL-VALUE
           MOVE 'OPEN / BOUGHT-IN FAILS' TO BL-TEXT
           IF WS-B-FAIL > 0
               MOVE 'BLOCKING' TO BL-STATE
               ADD 1 TO WS-BLOCK-N
           ELSE
               MOVE 'CLEAR' TO BL-STATE
           END-IF
           MOVE 4 TO WS-I
           PERFORM 5300-PUT-LINE
           MOVE SPACES TO WS-LINE
           MOVE 'CPA' TO BL-NAME
           MOVE WS-B-CPA TO WS-ED-CNT
           MOVE WS-ED-CNT TO BL-VALUE
           MOVE 'UNPAID ENTITLEMENTS' TO BL-TEXT
           IF WS-B-CPA > 0
               MOVE 'BLOCKING' TO BL-STATE
               ADD 1 TO WS-BLOCK-N
           ELSE
               MOVE 'CLEAR' TO BL-STATE
           END-IF
           MOVE 5 TO WS-I
           PERFORM 5300-PUT-LINE.

       5300-PUT-LINE.
           EVALUATE WS-I
             WHEN 1 MOVE WS-LINE TO BLIN01O
             WHEN 2 MOVE WS-LINE TO BLIN02O
             WHEN 3 MOVE WS-LINE TO BLIN03O
             WHEN 4 MOVE WS-LINE TO BLIN04O
             WHEN 5 MOVE WS-LINE TO BLIN05O
           END-EVALUATE.

      *----------------------------------------------------------------*
      * SQL (READ ONLY; CLISP007 WRITES)                               *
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

       8900-SQL-ERROR.
           MOVE 'N' TO WS-SQL-OK
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE SPACES TO WS-DB-ERR
           STRING 'DATABASE ERROR SQLCODE ' WS-E-SQLCODE
                  DELIMITED BY SIZE INTO WS-DB-ERR
           EXEC SQL ROLLBACK END-EXEC.
       9999-END-OF-PROGRAM.
           GOBACK.
