      *================================================================*
      * CSHSP004 - CORPORATE-ACTION CASH POSTING STORED PROCEDURE      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CPA PAY-DATE POSTING (ONLINE / REPROCESSING), THE     *
      *          JOURNAL OF CPA-BR-050: CASH GOES TO CSH.              *
      * IN  : ACCOUNT, CPA EVENT ID, NET CASH AMOUNT, VALUE DATE       *
      *       YYYYMMDD (BLANK = THE EVENT PAY DATE), MOVEMENT TYPE     *
      *       (BLANK = CDIV; ALSO CILC CASH IN LIEU, RDMP REDEMPTION,  *
      *       MRGC MERGER CASH, SPNC SPIN-OFF CASH IN LIEU).           *
      * OUT : MOVEMENT ID, CASH BALANCE AFTER, AVAILABLE CASH AFTER.   *
      * ORDER: AMOUNT > 0 AND TYPE KNOWN (1400) -> EVENT EXISTS, HAS   *
      *   A PAY DATE, VALUE DATE VALID (1404/1400) -> ACCOUNT (1404)   *
      *   -> ENTITLEMENT OF THE ACCOUNT FOR THE EVENT (1404) ->       *
      *   CPA-BR-051 ENTITLEMENT HELD-SHORT IS NOT PAID (1451) ->      *
      *   AMOUNT = ENTITLEMENT NET CASH (1409, CPA-BR-050) -> THE      *
      *   EVENT IS NOT ALREADY POSTED TO THE ACCOUNT (1409).           *
      * POSTING: THE LATEST CSH_BALANCE ROW IS CREDITED IN THE FREE-   *
      *   CASH BUCKET (A ROW OF THE VALUE DATE IS INSERTED, COPYING    *
      *   THE LATEST BUCKETS, WHEN THE LATEST ROW IS OLDER); A CDIV-   *
      *   STYLE MOVEMENT IS WRITTEN (SOURCE CPA, SOURCE REF = EVENT    *
      *   ID, STATUS PO) AS CPAB4100 DOES IN BATCH.                    *
      * IDEMPOTENT (WC-SP-004): THE SAME REQUEST ID RETURNS THE        *
      *   MOVEMENT ALREADY POSTED (CSH_SP_REQUEST_LOG).                *
      * COMMITS LOCALLY (SP BRIDGE CONNECTION).                        *
      * RULES  : CPA-BR-050, CPA-BR-051, CSH-BR-001, WC-SP-002/004     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHSP004.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> HOST VARIABLES FOR CSHPSBAL (INLINE: GIXPP MIS-MAPS LINES WHEN
      *> A SECOND HOST-VARIABLE COPYBOOK IS INCLUDED IN WORKING-STORAGE)
       01  WS-FOUND                     PIC X(1).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-ASOF                    PIC X(8).
       01  WS-H-ACCT-STATUS             PIC X(10).
       01  WS-H-ACCT-TYPE               PIC X(2).
       01  WS-H-BUS-DATE                PIC X(10).
       01  WS-H-CASH                    PIC S9(13)V99 COMP-3.
       01  WS-H-SWEEP                   PIC S9(13)V99 COMP-3.
       01  WS-H-MARGIN                  PIC S9(13)V99 COMP-3.
       01  WS-H-SHORT                   PIC S9(13)V99 COMP-3.
       01  WS-H-PEND-CR                 PIC S9(13)V99 COMP-3.
       01  WS-H-PEND-DR                 PIC S9(13)V99 COMP-3.
       01  WS-AVAILABLE                 PIC S9(13)V99 COMP-3.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-EVENT                   PIC X(20).
       01  WS-H-TYPE                    PIC X(4).
       01  WS-H-AMT                     PIC S9(13)V99 COMP-3.
       01  WS-H-VDATE                   PIC X(8).
       01  WS-H-LOG-ACCT                PIC X(20).
       01  WS-H-LOG-CODE                PIC X(40).
       01  WS-H-LOG-JSON                PIC X(200).
       01  WS-H-PAY-DATE                PIC X(8).
       01  WS-H-EVT-STATUS              PIC X(40).
       01  WS-H-ENT-STATUS              PIC X(40).
       01  WS-H-NET                     PIC S9(13)V99 COMP-3.
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-MOVE-ID                 PIC X(20).
       01  WS-H-SEQ                     PIC S9(15) COMP-3.
       01  WS-H-LATEST                  PIC X(8).
       01  WS-MOVE-ID                   PIC X(20).
       01  WS-CASH-AFTER                PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-NET                    PIC -(12)9.99.
       01  WS-ED-CASH                   PIC -(12)9.99.
       01  WS-ED-SEQ                    PIC 9(7).
       01  WS-ED-AVL                    PIC -(12)9.99.
       01  WS-REPLAY.
           05  FILLER                   PIC X(5).
           05  WR-MOVE-ID               PIC X(20).
           05  FILLER                   PIC X(6).
           05  WR-CASH                  PIC -(12)9.99.
           05  FILLER                   PIC X(6).
           05  WR-AVAIL                 PIC -(12)9.99.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-EVENT-ID                   PIC X(20).
       01  P-AMOUNT                     PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-VALUE-DATE                 PIC X(8).
       01  P-MOVE-TYPE                  PIC X(4).
       01  P-MOVE-ID                    PIC X(20).
       01  P-CASH-AFTER                 PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-AVAIL-AFTER                PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-EVENT-ID
               P-AMOUNT P-VALUE-DATE P-MOVE-TYPE P-MOVE-ID
               P-CASH-AFTER P-AVAIL-AFTER P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-MOVE-ID P-RESULT-MSG
           MOVE 0      TO P-CASH-AFTER P-AVAIL-AFTER
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 0100-VALIDATE
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-REPLAY
           IF P-MOVE-ID NOT = SPACES OR P-RESULT-CODE NOT = '0000'
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-CHECK-EVENT
           IF P-RESULT-CODE = '0000'
               MOVE P-ACCOUNT-NO TO WS-H-ACCT
               MOVE SPACES       TO WS-H-ASOF
               PERFORM 2000-READ-BALANCE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-CHECK-ENTITLEMENT
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-POST
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 5000-LOG-REQUEST
           END-IF
           IF P-RESULT-CODE = '0000'
               EXEC SQL COMMIT END-EXEC
           ELSE
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           GOBACK.
       0100-VALIDATE.
           IF P-AMOUNT NOT > 0
               MOVE '1400' TO P-RESULT-CODE
               MOVE 'CPA-BR-050 CA CASH AMOUNT MUST BE POSITIVE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-EVENT-ID = SPACES
               MOVE '1400' TO P-RESULT-CODE
               MOVE 'CSH-BR-003 CPA EVENT ID REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-MOVE-TYPE = SPACES
               MOVE 'CDIV' TO WS-H-TYPE
           ELSE
               MOVE P-MOVE-TYPE TO WS-H-TYPE
           END-IF
           IF WS-H-TYPE NOT = 'CDIV' AND WS-H-TYPE NOT = 'CILC'
              AND WS-H-TYPE NOT = 'RDMP' AND WS-H-TYPE NOT = 'MRGC'
              AND WS-H-TYPE NOT = 'SPNC'
               MOVE '1400' TO P-RESULT-CODE
               STRING 'CPA-BR-050 UNKNOWN CA CASH TYPE ' WS-H-TYPE
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF
           IF P-VALUE-DATE NOT = SPACES
              AND P-VALUE-DATE NOT NUMERIC
               MOVE '1400' TO P-RESULT-CODE
               MOVE 'CSH-BR-003 VALUE DATE MUST BE YYYYMMDD'
                 TO P-RESULT-MSG
           END-IF.
       1100-REPLAY.
           MOVE P-REQUEST-ID TO WS-H-REQ
           EXEC SQL
               SELECT ACCOUNT_NO, RESULT_CODE, REQUEST_JSON
                 INTO :WS-H-LOG-ACCT, :WS-H-LOG-CODE, :WS-H-LOG-JSON
                 FROM WCL_CSH.CSH_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
                  AND SP_NAME = 'CSHSP004'
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 0
                   IF WS-H-LOG-ACCT(1:10) NOT = P-ACCOUNT-NO
                       MOVE '1409' TO P-RESULT-CODE
                       MOVE 'WC-SP-004 REQUEST ID ALREADY USED FOR'
                         TO P-RESULT-MSG
                       MOVE ' ANOTHER ACCOUNT'
                         TO P-RESULT-MSG(38:)
                       EXIT PARAGRAPH
                   END-IF
                   MOVE WS-H-LOG-JSON TO WS-REPLAY
                   MOVE WR-MOVE-ID    TO P-MOVE-ID
                   COMPUTE P-CASH-AFTER  =
                       FUNCTION NUMVAL(WR-CASH)
                   COMPUTE P-AVAIL-AFTER =
                       FUNCTION NUMVAL(WR-AVAIL)
                   STRING 'CA CASH ' DELIMITED BY SIZE
                          WR-MOVE-ID DELIMITED BY SPACE
                          ' ALREADY POSTED (REPLAY)'
                          DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 100
                   PERFORM 9000-SQL-ERROR
           END-EVALUATE.
       2000-CHECK-EVENT.
           MOVE P-EVENT-ID TO WS-H-EVENT
           EXEC SQL
               SELECT COALESCE(TO_CHAR(PAY_DATE, 'YYYYMMDD'), ' '),
                      COALESCE(STATUS, ' ')
                 INTO :WS-H-PAY-DATE, :WS-H-EVT-STATUS
                 FROM WCL_CPA.CPA_EVENT
                WHERE EVENT_ID = TRIM(:WS-H-EVENT)
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'CPA-BR-050 EVENT ' DELIMITED BY SIZE
                      WS-H-EVENT DELIMITED BY SPACE
                      ' NOT FOUND' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF P-VALUE-DATE = SPACES
               MOVE WS-H-PAY-DATE TO WS-H-VDATE
           ELSE
               MOVE P-VALUE-DATE TO WS-H-VDATE
           END-IF
           IF WS-H-VDATE = SPACES
               MOVE '1400' TO P-RESULT-CODE
               STRING 'CPA-BR-050 EVENT ' DELIMITED BY SIZE
                      WS-H-EVENT DELIMITED BY SPACE
                      ' HAS NO PAY DATE - VALUE DATE REQUIRED'
                      DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE TO_CHAR(TO_DATE(:WS-H-VDATE, 'YYYYMMDD'),
                      'YYYYMMDD') = :WS-H-VDATE
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE '1400' TO P-RESULT-CODE
               STRING 'CSH-BR-003 VALUE DATE ' WS-H-VDATE
                      ' IS NOT A CALENDAR DATE' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
           END-IF.
       3000-CHECK-ENTITLEMENT.
           EXEC SQL
               SELECT COALESCE(STATUS, ' '), COALESCE(NET_CASH, 0)
                 INTO :WS-H-ENT-STATUS, :WS-H-NET
                 FROM WCL_CPA.CPA_ENTITLEMENT
                WHERE EVENT_ID = TRIM(:WS-H-EVENT)
                  AND ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'CPA-BR-050 ACCOUNT ' WS-H-ACCT
                      ' HAS NO ENTITLEMENT FOR EVENT '
                      DELIMITED BY SIZE
                      WS-H-EVENT DELIMITED BY SPACE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *> RULE CPA-BR-051: A SHORT DTC ALLOCATION HOLDS THE PAYMENTS
           IF WS-H-ENT-STATUS(1:10) = 'HELD-SHORT'
               MOVE '1451' TO P-RESULT-CODE
               STRING 'CPA-BR-051 ENTITLEMENT HELD-SHORT FOR EVENT '
                      DELIMITED BY SIZE
                      WS-H-EVENT DELIMITED BY SPACE
                      ' - PAYMENT HELD' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE P-AMOUNT TO WS-H-AMT
           IF WS-H-AMT NOT = WS-H-NET
               MOVE WS-H-AMT TO WS-ED-AMT
               MOVE WS-H-NET TO WS-ED-NET
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CPA-BR-050 AMOUNT '
                      FUNCTION TRIM(WS-ED-AMT)
                      ' DIFFERS FROM ENTITLED NET '
                      FUNCTION TRIM(WS-ED-NET) DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CSH.CSH_MOVEMENT
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND SOURCE_APP = 'CPA'
                  AND TRIM(SOURCE_REF) = TRIM(:WS-H-EVENT)
                  AND COALESCE(STATUS, ' ') <> 'RV'
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CPA-BR-050 EVENT ' DELIMITED BY SIZE
                      WS-H-EVENT DELIMITED BY SPACE
                      ' ALREADY POSTED TO ' WS-H-ACCT
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       4000-POST.
           EXEC SQL
               SELECT COALESCE(TO_CHAR(MAX(BUS_DATE), 'YYYYMMDD'), ' ')
                 INTO :WS-H-LATEST
                 FROM WCL_CSH.CSH_BALANCE
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-LATEST NOT = SPACES AND WS-H-LATEST >= WS-H-VDATE
               EXEC SQL
                   UPDATE WCL_CSH.CSH_BALANCE
                      SET CASH_BAL = COALESCE(CASH_BAL, 0) + :WS-H-AMT,
                          UPD_TS = CURRENT_TIMESTAMP,
                          UPD_SEQ = UPD_SEQ + 1
                    WHERE ACCOUNT_NO = :WS-H-ACCT
                      AND BUS_DATE = TO_DATE(:WS-H-LATEST, 'YYYYMMDD')
               END-EXEC
           ELSE
               EXEC SQL
                   INSERT INTO WCL_CSH.CSH_BALANCE
                       (ACCOUNT_NO, BUS_DATE, CASH_BAL, MARGIN_BAL,
                        SHORT_BAL, SWEEP_BAL, PENDING_CREDIT,
                        PENDING_DEBIT, RUN_ID)
                   VALUES (:WS-H-ACCT,
                        TO_DATE(:WS-H-VDATE, 'YYYYMMDD'),
                        :WS-H-CASH + :WS-H-AMT, :WS-H-MARGIN,
                        :WS-H-SHORT, :WS-H-SWEEP, :WS-H-PEND-CR,
                        :WS-H-PEND-DR, 'CSHSP004')
               END-EXEC
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT NEXTVAL('WCL_CSH.CSH_MOVE_SEQ') INTO :WS-H-SEQ
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-SEQ TO WS-H-CNT
           MOVE SPACES TO WS-MOVE-ID
           STRING 'M' WS-H-VDATE(3:6) 'S'
               DELIMITED BY SIZE INTO WS-MOVE-ID
           MOVE WS-H-SEQ TO WS-ED-SEQ
           MOVE WS-ED-SEQ TO WS-MOVE-ID(9:7)
           EXEC SQL
               INSERT INTO WCL_CSH.CSH_MOVEMENT
                   (MOVE_ID, ACCOUNT_NO, TYPE, AMOUNT, VALUE_DATE,
                    SOURCE_APP, SOURCE_REF, STATUS, RUN_ID)
               VALUES (:WS-MOVE-ID, :WS-H-ACCT, :WS-H-TYPE, :WS-H-AMT,
                    TO_DATE(:WS-H-VDATE, 'YYYYMMDD'), 'CPA',
                    TRIM(:WS-H-EVENT), 'PO', 'CSHSP004')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-H-ASOF
           PERFORM 2000-READ-BALANCE
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-CASH-AFTER = WS-H-CASH
           MOVE WS-MOVE-ID    TO P-MOVE-ID
           MOVE WS-CASH-AFTER TO P-CASH-AFTER
           MOVE WS-AVAILABLE  TO P-AVAIL-AFTER
           MOVE WS-H-AMT      TO WS-ED-AMT
           MOVE WS-CASH-AFTER TO WS-ED-CASH
           MOVE WS-AVAILABLE  TO WS-ED-AVL
           STRING 'CA CASH ' DELIMITED BY SIZE
                  WS-MOVE-ID DELIMITED BY SPACE
                  ' ' WS-H-TYPE ' ' DELIMITED BY SIZE
                  FUNCTION TRIM(WS-ED-AMT) ' POSTED TO ' WS-H-ACCT
                  ' VALUE ' WS-H-VDATE ' CASH '
                  FUNCTION TRIM(WS-ED-CASH) ' AVAILABLE '
                  FUNCTION TRIM(WS-ED-AVL) DELIMITED BY SIZE
               INTO P-RESULT-MSG.
       5000-LOG-REQUEST.
           MOVE WS-CASH-AFTER TO WS-ED-CASH
           MOVE WS-AVAILABLE  TO WS-ED-AVL
           MOVE SPACES TO WS-H-LOG-JSON
           STRING 'MOVE=' WS-MOVE-ID ' CASH=' WS-ED-CASH
                  ' AVAIL=' WS-ED-AVL DELIMITED BY SIZE
               INTO WS-H-LOG-JSON
           EXEC SQL
               INSERT INTO WCL_CSH.CSH_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, REQUEST_JSON, CREATED_TS, RUN_ID)
               VALUES (:WS-H-REQ, 'CSHSP004', TRIM(:WS-H-ACCT),
                    '0000',
                    :P-RESULT-MSG, :WS-H-LOG-JSON, CURRENT_TIMESTAMP,
                    'CSHSP004')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF.
       COPY WCSPPROC.
       COPY CSHPSBAL.
       9999-END-OF-PROGRAM.
           GOBACK.
