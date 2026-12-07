      *================================================================*
      * CLISP007 - ACCOUNT CLOSURE (CL08)                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT SERVICING (JAVA), CL08 ACCOUNT CLOSURE.        *
      * IN  : REQUEST ID, ACCOUNT, ACTION C START CLOSING / F FINALISE,*
      *       FINAL CHECK ISSUED Y/N, USER.                            *
      * OUT : ACCOUNT STATUS AFTER THE CALL, BLOCKER LIST (EACH WITH   *
      *       ITS COUNT) WHEN THE ACCOUNT CANNOT MOVE.                 *
      * CLI-BR-031 STATUS FLOW PENDING -> OPEN -> (RESTRICTED) ->      *
      * CLOSING -> CLOSED. C MOVES OPEN / RESTRICTED TO CLOSING, F     *
      * (RESTRICT, THE 8-BYTE ACCOUNT-MASTER SPELLING, IS ACCEPTED),   *
      * MOVES CLOSING TO CLOSED. BOTH NEED, AT THAT MOMENT:            *
      *   POSITIONS  NO NON-ZERO TD / SD / SHORT QUANTITY (POS)        *
      *   CASH       ZERO CASH + SWEEP ON THE LATEST BALANCE (CSH),    *
      *              WAIVED WHEN THE FINAL CHECK HAS BEEN ISSUED       *
      *   ORDERS     NO WORKING ORDER NW / SA / RT / PF (ORD)          *
      *   FAILS      NO OPEN OR BOUGHT-IN FAIL O / B (STL)             *
      *   CPA        NO UNPAID ENTITLEMENT CALC / HELD (CPA)           *
      * IDEMPOTENT ON THE REQUEST ID (CLI_SP_REQUEST_LOG, WC-SP-004).  *
      * RESULT : 0000 DONE; 1001 BAD INPUT; 1031 ALREADY CLOSED;       *
      *          1404 ACCOUNT NOT FOUND; 1409 WRONG STATUS FOR THE     *
      *          ACTION OR BLOCKERS OUTSTANDING; 8XXX.                 *
      * RULES  : CLI-BR-031, WC-SP-002, WC-SP-004                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP007.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-NEW-STATUS              PIC X(10).
       01  WS-H-USER                    PIC X(8).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-CASH                    PIC S9(15)V99 COMP-3.
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'CLISP007'.
       01  WS-E-CNT                     PIC 9.
       01  WS-CNT-ED                    PIC Z(8)9.
       01  WS-CASH-ED                   PIC -(12)9.99.
       01  WS-PTR                       PIC 9(3).
       01  WS-BLOCKED                   PIC X(1).
           88  WS-HAS-BLOCKER               VALUE 'Y'.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-ACTION                     PIC X(1).
       01  P-FINAL-CHECK                PIC X(1).
       01  P-USER                       PIC X(8).
       01  P-STATUS                     PIC X(10).
       01  P-BLOCKERS                   PIC X(80).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-ACTION
               P-FINAL-CHECK P-USER P-STATUS P-BLOCKERS
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-STATUS P-BLOCKERS
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           MOVE P-USER TO WS-H-USER
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG
                 INTO :WS-H-CODE, :WS-H-MSG
                 FROM WCL_CLI.CLI_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               PERFORM 2600-READ-STATUS
               MOVE WS-H-STATUS TO P-STATUS
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2500-ACCOUNT
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-BLOCKERS
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3500-MOVE-STATUS
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 4000-LOG-REQUEST
           END-IF
           GOBACK.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-ACCOUNT-NO = SPACES
                   MOVE 'CLISP007 ACCOUNT IS REQUIRED' TO P-RESULT-MSG
               WHEN P-ACTION NOT = 'C' AND P-ACTION NOT = 'F'
                   MOVE 'CLISP007 ACTION MUST BE C (CLOSING) OR F'
                     TO P-RESULT-MSG
               WHEN P-FINAL-CHECK NOT = 'Y' AND P-FINAL-CHECK NOT = 'N'
                   MOVE 'CLISP007 FINAL CHECK FLAG MUST BE Y OR N'
                     TO P-RESULT-MSG
               WHEN P-USER = SPACES
                   MOVE 'CLISP007 USER IS REQUIRED' TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF.
       2500-ACCOUNT.
           PERFORM 2600-READ-STATUS
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLISP007 ACCOUNT ' P-ACCOUNT-NO ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
           MOVE WS-H-STATUS TO P-STATUS
      *> RULE CLI-BR-031 STATUS FLOW
           EVALUATE TRUE
               WHEN WS-H-STATUS = 'CLOSED'
                   MOVE '1031' TO P-RESULT-CODE
                   STRING 'CLI-BR-031 ACCOUNT ' P-ACCOUNT-NO
                          ' IS ALREADY CLOSED' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               WHEN P-ACTION = 'C'
                AND WS-H-STATUS NOT = 'OPEN'
                AND WS-H-STATUS NOT = 'RESTRICTED'
                AND WS-H-STATUS NOT = 'RESTRICT'
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'CLI-BR-031 ONLY AN OPEN OR RESTRICTED '
                          'ACCOUNT CAN START CLOSING; '
                          P-ACCOUNT-NO ' IS '
                          FUNCTION TRIM(WS-H-STATUS)
                          DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN P-ACTION = 'F' AND WS-H-STATUS NOT = 'CLOSING'
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'CLI-BR-031 ONLY A CLOSING ACCOUNT CAN BE '
                          'CLOSED; ' P-ACCOUNT-NO ' IS '
                          FUNCTION TRIM(WS-H-STATUS)
                          DELIMITED BY SIZE INTO P-RESULT-MSG
           END-EVALUATE.
       2600-READ-STATUS.
           EXEC SQL
               SELECT COALESCE(STATUS, ' ') INTO :WS-H-STATUS
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC.
      *> RULE CLI-BR-031 CLOSING NEEDS ZERO POSITIONS AND CASH (OR A
      *> FINAL CHECK), NO OPEN ORDERS, FAILS OR PENDING ENTITLEMENTS
       3000-BLOCKERS.
           MOVE 'N' TO WS-BLOCKED
           MOVE 1 TO WS-PTR
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_POS.POS_POSITION
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND (COALESCE(TD_QTY, 0) <> 0
                       OR COALESCE(SD_QTY, 0) <> 0
                       OR COALESCE(SHORT_QTY, 0) <> 0)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               PERFORM 3100-ADD-POSITIONS
           END-IF
           MOVE 0 TO WS-H-CASH
           EXEC SQL
               SELECT COALESCE(SUM(COALESCE(CASH_BAL, 0)
                                 + COALESCE(SWEEP_BAL, 0)), 0)
                 INTO :WS-H-CASH
                 FROM WCL_CSH.CSH_BALANCE_LATEST
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CASH NOT = 0 AND P-FINAL-CHECK NOT = 'Y'
               MOVE 'Y' TO WS-BLOCKED
               MOVE WS-H-CASH TO WS-CASH-ED
               STRING 'CASH(' FUNCTION TRIM(WS-CASH-ED) ') '
                   DELIMITED BY SIZE
                   INTO P-BLOCKERS WITH POINTER WS-PTR
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_ORD.ORD_ORDER
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND STATUS IN ('NW', 'SA', 'RT', 'PF')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE WS-H-CNT TO WS-CNT-ED
               MOVE 'Y' TO WS-BLOCKED
               STRING 'ORDERS(' FUNCTION TRIM(WS-CNT-ED) ') '
                   DELIMITED BY SIZE
                   INTO P-BLOCKERS WITH POINTER WS-PTR
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_STL.STL_FAIL
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND STATUS IN ('O', 'B')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE WS-H-CNT TO WS-CNT-ED
               MOVE 'Y' TO WS-BLOCKED
               STRING 'FAILS(' FUNCTION TRIM(WS-CNT-ED) ') '
                   DELIMITED BY SIZE
                   INTO P-BLOCKERS WITH POINTER WS-PTR
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CPA.CPA_ENTITLEMENT
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND TRIM(STATUS) IN ('CALC', 'HELD')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE WS-H-CNT TO WS-CNT-ED
               MOVE 'Y' TO WS-BLOCKED
               STRING 'CPA(' FUNCTION TRIM(WS-CNT-ED) ') '
                   DELIMITED BY SIZE
                   INTO P-BLOCKERS WITH POINTER WS-PTR
           END-IF
           IF WS-HAS-BLOCKER
               MOVE '1409' TO P-RESULT-CODE
               IF P-ACTION = 'C'
                   STRING 'CLI-BR-031 ' P-ACCOUNT-NO
                          ' CANNOT START CLOSING: '
                          FUNCTION TRIM(P-BLOCKERS)
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               ELSE
                   STRING 'CLI-BR-031 ' P-ACCOUNT-NO ' CANNOT CLOSE: '
                          FUNCTION TRIM(P-BLOCKERS)
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               END-IF
           END-IF.
       3100-ADD-POSITIONS.
           MOVE WS-H-CNT TO WS-CNT-ED
           MOVE 'Y' TO WS-BLOCKED
           STRING 'POSITIONS(' FUNCTION TRIM(WS-CNT-ED) ') '
               DELIMITED BY SIZE
               INTO P-BLOCKERS WITH POINTER WS-PTR.
       3500-MOVE-STATUS.
           IF P-ACTION = 'C'
               MOVE 'CLOSING' TO WS-H-NEW-STATUS
           ELSE
               MOVE 'CLOSED' TO WS-H-NEW-STATUS
           END-IF
           EXEC SQL
               UPDATE WCL_CLI.CLI_ACCOUNT
                  SET STATUS = :WS-H-NEW-STATUS,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = COALESCE(UPD_SEQ, 0) + 1
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND STATUS = :WS-H-STATUS
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-NEW-STATUS TO P-STATUS
           STRING 'ACCOUNT ' P-ACCOUNT-NO ' '
                  FUNCTION TRIM(WS-H-STATUS) ' -> '
                  FUNCTION TRIM(WS-H-NEW-STATUS) ' BY '
                  FUNCTION TRIM(P-USER)
                  DELIMITED BY SIZE INTO P-RESULT-MSG
           IF P-FINAL-CHECK = 'Y'
               STRING FUNCTION TRIM(P-RESULT-MSG)
                      ' (FINAL CHECK ISSUED)'
                   DELIMITED BY SIZE INTO WS-H-MSG
               MOVE WS-H-MSG TO P-RESULT-MSG
           END-IF.
       4000-LOG-REQUEST.
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP, :WS-H-ACCT,
                    :WS-H-CODE, :WS-H-MSG, CURRENT_TIMESTAMP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *    LOCAL ONLY: OWN CONNECTION -> COMMIT HERE (SEE ORDSP001).
           EXEC SQL COMMIT END-EXEC.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
