      *================================================================*
      * TRDSP003 - TRADE CANCEL / CORRECT REQUEST (MAKER, TR06)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : TRADE SUPPORT WORKSTATION (TR06 ONLINE / WC-SP-TRD).  *
      * IN  : REQUEST ID, TRADE ID, TYPE C CANCEL / R CANCEL+REBILL,   *
      *       MAKER USER + ROLE, REASON CODE + TEXT.                   *
      * OUT : CANCEL REQUEST ID (CX + YYYYMMDD + SEQ 6), STATUS PE.    *
      * THE REQUEST WAITS IN WCL_TRD.TRD_CANCEL_REQ FOR A CHECKER      *
      * (TRDSP004, TR07). APPROVED REQUESTS ARE LANDED AS CXLREQ       *
      * (TRDCCXLR) AND APPLIED BY TRDB6100 IN JTRDCXLP.                *
      * CHECKS: MAKER ROLE TRD-OPS (CTR-BR-020); TRADE IN THE MIRROR   *
      * (TRDB2900); NOT A CANCEL RECORD, NOT ALREADY CANCELLED (CX);   *
      * NO OTHER OPEN (PE/AP) REQUEST FOR THE TRADE.                   *
      * IDEMPOTENT ON THE REQUEST ID (TRD_SP_REQUEST_LOG, WC-SP-004).  *
      * RESULT : 0000 PENDING CHECKER; 1001 BAD INPUT; 1403 ROLE;      *
      *          1404 TRADE NOT FOUND; 1409 NOT CANCELLABLE / OPEN     *
      *          REQUEST EXISTS; 8XXX TECHNICAL.                       *
      * RULES  : CTR-BR-020, TRD-BR-052, WC-SP-002, WC-SP-004          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDSP003.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-TRADE-ID                PIC X(20).
       01  WS-H-CXL-ID                  PIC X(20).
       01  WS-H-TR-STATUS               PIC X(2).
       01  WS-H-REV-IND                 PIC X(1).
       01  WS-H-RQ-STATUS               PIC X(2).
       01  WS-H-TYPE                    PIC X(1).
       01  WS-H-MAKER                   PIC X(8).
       01  WS-H-ROLE                    PIC X(8).
       01  WS-H-REASON-CD               PIC X(4).
       01  WS-H-REASON                  PIC X(60).
       01  WS-H-TODAY                   PIC X(10).
       01  WS-H-SEQ                     PIC S9(9) COMP-3.
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'TRDSP003'.
       01  WS-SEQ-ED                    PIC 9(6).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-TRADE-ID                   PIC X(20).
       01  P-REQ-TYPE                   PIC X(1).
       01  P-MAKER                      PIC X(8).
       01  P-MAKER-ROLE                 PIC X(8).
       01  P-REASON-CD                  PIC X(4).
       01  P-REASON-TEXT                PIC X(60).
       01  P-CANCEL-REQ-ID              PIC X(16).
       01  P-STATUS                     PIC X(2).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-TRADE-ID P-REQ-TYPE
               P-MAKER P-MAKER-ROLE P-REASON-CD P-REASON-TEXT
               P-CANCEL-REQ-ID P-STATUS P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-STATUS P-CANCEL-REQ-ID
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG, COALESCE(REF_ID, ' ')
                 INTO :WS-H-CODE, :WS-H-MSG, :WS-H-CXL-ID
                 FROM WCL_TRD.TRD_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               PERFORM 1100-CURRENT-STATUS
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-CHECK-TRADE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3500-INSERT-REQUEST
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 4000-LOG-REQUEST
           END-IF
           GOBACK.
       1100-CURRENT-STATUS.
           IF WS-H-CXL-ID = SPACES
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT STATUS INTO :WS-H-RQ-STATUS
                 FROM WCL_TRD.TRD_CANCEL_REQ
                WHERE CANCEL_REQ_ID = :WS-H-CXL-ID
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CXL-ID TO P-CANCEL-REQ-ID
               MOVE WS-H-RQ-STATUS TO P-STATUS
           END-IF.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-TRADE-ID = SPACES
                   MOVE 'TRDSP003 TRADE ID IS REQUIRED' TO P-RESULT-MSG
               WHEN P-REQ-TYPE NOT = 'C' AND P-REQ-TYPE NOT = 'R'
                   MOVE 'TRDSP003 REQUEST TYPE MUST BE C OR R'
                     TO P-RESULT-MSG
               WHEN P-MAKER = SPACES
                   MOVE 'TRDSP003 MAKER USER IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-REASON-CD = SPACES
                   MOVE 'TRDSP003 REASON CODE IS REQUIRED'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
               EXIT PARAGRAPH
           END-IF
      *> RULE CTR-BR-020 THE MAKER OF A TRADE CANCEL HOLDS ROLE TRD-OPS
           IF P-MAKER-ROLE NOT = 'TRD-OPS'
               MOVE '1403' TO P-RESULT-CODE
               STRING 'CTR-BR-020 MAKER ' P-MAKER ' ROLE '
                      P-MAKER-ROLE ' - TRADE CANCEL NEEDS TRD-OPS'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       3000-CHECK-TRADE.
           MOVE P-TRADE-ID TO WS-H-TRADE-ID
           EXEC SQL
               SELECT COALESCE(STATUS, '  '),
                      COALESCE(REVERSAL_IND, ' ')
                 INTO :WS-H-TR-STATUS, :WS-H-REV-IND
                 FROM WCL_TRD.TRD_TRADE
                WHERE TRADE_ID = :WS-H-TRADE-ID
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'TRDSP003 TRADE ' P-TRADE-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
      *> RULE TRD-BR-052 A CANCEL RECORD IS NOT ITSELF CANCELLABLE;
      *> A CORRECTION IS CANCEL + NEW, SO CX TRADES ARE FINAL
           IF WS-H-REV-IND = 'C' OR WS-H-TR-STATUS = 'CX'
               MOVE '1409' TO P-RESULT-CODE
               STRING 'TRD-BR-052 TRADE ' P-TRADE-ID ' STATUS '
                      WS-H-TR-STATUS ' REVERSAL ' WS-H-REV-IND
                      ' CANNOT BE CANCELLED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT CANCEL_REQ_ID, STATUS
                 INTO :WS-H-CXL-ID, :WS-H-RQ-STATUS
                 FROM WCL_TRD.TRD_CANCEL_REQ
                WHERE TRADE_ID = :WS-H-TRADE-ID
                  AND STATUS IN ('PE', 'AP')
                FETCH FIRST 1 ROW ONLY
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 0
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'TRDSP003 TRADE ' P-TRADE-ID
                          ' ALREADY HAS OPEN REQUEST '
                          WS-H-CXL-ID(1:16) ' STATUS ' WS-H-RQ-STATUS
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 100
                   PERFORM 9000-SQL-ERROR
           END-EVALUATE.
       3500-INSERT-REQUEST.
           EXEC SQL
               SELECT NEXTVAL('WCL_TRD.TRD_CXL_REQ_SEQ'),
                      CAST(CURRENT_DATE AS CHAR(10))
                 INTO :WS-H-SEQ, :WS-H-TODAY
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-SEQ TO WS-SEQ-ED
           MOVE SPACES TO WS-H-CXL-ID
           STRING 'CX' WS-H-TODAY(1:4) WS-H-TODAY(6:2)
                  WS-H-TODAY(9:2) WS-SEQ-ED
               DELIMITED BY SIZE INTO WS-H-CXL-ID
           MOVE P-REQ-TYPE    TO WS-H-TYPE
           MOVE P-MAKER       TO WS-H-MAKER
           MOVE P-MAKER-ROLE  TO WS-H-ROLE
           MOVE P-REASON-CD   TO WS-H-REASON-CD
           MOVE P-REASON-TEXT TO WS-H-REASON
           EXEC SQL
               INSERT INTO WCL_TRD.TRD_CANCEL_REQ
                   (CANCEL_REQ_ID, TRADE_ID, REQ_TYPE, MAKER,
                    MAKER_ROLE, REASON_CD, REASON, STATUS,
                    REQUEST_DATE, MADE_TS, MAKER_REQUEST_ID)
               VALUES (:WS-H-CXL-ID, :WS-H-TRADE-ID, :WS-H-TYPE,
                    TRIM(:WS-H-MAKER), TRIM(:WS-H-ROLE),
                    :WS-H-REASON-CD, TRIM(:WS-H-REASON), 'PE',
                    CURRENT_DATE, CURRENT_TIMESTAMP, :WS-H-REQ)
           END-EXEC
      *    UNIQUE OPEN-REQUEST INDEX: A CONCURRENT MAKER WON THE RACE
           IF SQLSTATE = '23505'
               EXEC SQL ROLLBACK END-EXEC
               MOVE '1409' TO P-RESULT-CODE
               STRING 'TRDSP003 TRADE ' P-TRADE-ID
                      ' ALREADY HAS AN OPEN REQUEST'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-CXL-ID TO P-CANCEL-REQ-ID
           MOVE 'PE' TO P-STATUS
           STRING 'CANCEL REQUEST ' WS-H-CXL-ID(1:16) ' (' P-REQ-TYPE
                  ') FOR TRADE ' P-TRADE-ID ' PENDING CHECKER'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       4000-LOG-REQUEST.
           IF P-RESULT-CODE NOT = '0000'
               MOVE SPACES TO WS-H-CXL-ID
           END-IF
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_TRD.TRD_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, REF_ID, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP, NULLIF(:WS-H-CXL-ID, ' '),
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
