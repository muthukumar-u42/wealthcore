      *================================================================*
      * TRDSP002 - TRADE CONFIRM REPRINT REQUEST (TR05)                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : SERVICE DESK / ADVISOR WORKSTATION (TR05 ONLINE).     *
      * IN  : REQUEST ID, TRADE ID, REQUESTED BY, DELIVERY M (MAIL) /  *
      *       E (E-DELIVERY).                                          *
      * OUT : REPRINT ID (RP + YYYYMMDD + SEQ 6), CONFIRM NUMBER.      *
      * A REPRINT REPRODUCES THE RULE 10B-10 CONFIRM ALREADY ISSUED    *
      * (TRD-BR-050): THE TRADE MUST CARRY A CONFIRM NUMBER. A CANCEL  *
      * RECORD REPRINTS ITS CANCEL CONFIRM (TRD-BR-052). ONE QUEUED    *
      * REPRINT PER TRADE. THE REQUEST IS A WCL_TRD.TRD_CONFIRM ROW    *
      * (PAYLOAD TYPE REPRINT, STATUS QUEUED) FOR THE CONFIRM STREAM.  *
      * IDEMPOTENT ON THE REQUEST ID (TRD_SP_REQUEST_LOG, WC-SP-004).  *
      * RESULT : 0000 QUEUED; 1001 BAD INPUT; 1404 TRADE NOT FOUND;    *
      *          1409 NOT YET CONFIRMED / REPRINT ALREADY QUEUED;      *
      *          8XXX TECHNICAL.                                       *
      * RULES  : TRD-BR-050, TRD-BR-052, WC-SP-002, WC-SP-004          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDSP002.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-TRADE-ID                PIC X(20).
       01  WS-H-CONF-NO                 PIC X(12).
       01  WS-H-REV-IND                 PIC X(1).
       01  WS-H-RP-ID                   PIC X(20).
       01  WS-H-TODAY                   PIC X(10).
       01  WS-H-SEQ                     PIC S9(9) COMP-3.
       01  WS-H-PAYLOAD                 PIC X(300).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'TRDSP002'.
       01  WS-SEQ-ED                    PIC 9(6).
      *    CONFIRM KIND IN THE PAYLOAD: TRADE OR CANCEL (TRD-BR-052)
       01  WS-KIND                      PIC X(6).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-TRADE-ID                   PIC X(20).
       01  P-REQUESTED-BY               PIC X(8).
       01  P-DELIVERY                   PIC X(1).
       01  P-REPRINT-ID                 PIC X(16).
       01  P-CONFIRM-NO                 PIC X(12).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-TRADE-ID
               P-REQUESTED-BY P-DELIVERY P-REPRINT-ID P-CONFIRM-NO
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-REPRINT-ID P-CONFIRM-NO
                          WS-H-RP-ID
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG, COALESCE(REF_ID, ' ')
                 INTO :WS-H-CODE, :WS-H-MSG, :WS-H-RP-ID
                 FROM WCL_TRD.TRD_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               MOVE WS-H-RP-ID TO P-REPRINT-ID
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-CHECK-TRADE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3500-QUEUE-REPRINT
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 4000-LOG-REQUEST
           END-IF
           GOBACK.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-TRADE-ID = SPACES
                   MOVE 'TRDSP002 TRADE ID IS REQUIRED' TO P-RESULT-MSG
               WHEN P-REQUESTED-BY = SPACES
                   MOVE 'TRDSP002 REQUESTED-BY USER IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-DELIVERY NOT = 'M' AND P-DELIVERY NOT = 'E'
                   MOVE 'TRDSP002 DELIVERY MUST BE M OR E'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF.
       3000-CHECK-TRADE.
           MOVE P-TRADE-ID TO WS-H-TRADE-ID
           EXEC SQL
               SELECT COALESCE(CONFIRM_NO, ' '),
                      COALESCE(REVERSAL_IND, ' ')
                 INTO :WS-H-CONF-NO, :WS-H-REV-IND
                 FROM WCL_TRD.TRD_TRADE
                WHERE TRADE_ID = :WS-H-TRADE-ID
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'TRDSP002 TRADE ' P-TRADE-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
      *> RULE TRD-BR-050 ONLY AN ISSUED CONFIRM CAN BE REPRINTED
           IF WS-H-CONF-NO = SPACES
               MOVE '1409' TO P-RESULT-CODE
               STRING 'TRD-BR-050 TRADE ' P-TRADE-ID
                      ' HAS NO CONFIRM YET (ISSUED BY T+1)'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-CONF-NO TO P-CONFIRM-NO
           EXEC SQL
               SELECT CONFIRM_ID INTO :WS-H-RP-ID
                 FROM WCL_TRD.TRD_CONFIRM
                WHERE JSONB_EXTRACT_PATH_TEXT(PAYLOAD, 'type')
                      = 'REPRINT'
                  AND JSONB_EXTRACT_PATH_TEXT(PAYLOAD, 'tradeId')
                      = TRIM(:WS-H-TRADE-ID)
                  AND JSONB_EXTRACT_PATH_TEXT(PAYLOAD, 'status')
                      = 'QUEUED'
                FETCH FIRST 1 ROW ONLY
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 0
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'TRDSP002 REPRINT ' WS-H-RP-ID(1:16)
                          ' ALREADY QUEUED FOR TRADE ' P-TRADE-ID
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   MOVE SPACES TO WS-H-RP-ID
               WHEN SQLCODE NOT = 100
                   PERFORM 9000-SQL-ERROR
           END-EVALUATE.
       3500-QUEUE-REPRINT.
           EXEC SQL
               SELECT NEXTVAL('WCL_TRD.TRD_CONFIRM_REQ_SEQ'),
                      CAST(CURRENT_DATE AS CHAR(10))
                 INTO :WS-H-SEQ, :WS-H-TODAY
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-SEQ TO WS-SEQ-ED
           MOVE SPACES TO WS-H-RP-ID WS-H-PAYLOAD
           STRING 'RP' WS-H-TODAY(1:4) WS-H-TODAY(6:2)
                  WS-H-TODAY(9:2) WS-SEQ-ED
               DELIMITED BY SIZE INTO WS-H-RP-ID
      *> RULE TRD-BR-052 A CANCEL RECORD CARRIES THE CANCEL CONFIRM
           IF WS-H-REV-IND = 'C'
               MOVE 'CANCEL' TO WS-KIND
           ELSE
               MOVE 'TRADE ' TO WS-KIND
           END-IF
           STRING '{"type":"REPRINT","tradeId":"'
                  FUNCTION TRIM(WS-H-TRADE-ID)
                  '","confirmNo":"' FUNCTION TRIM(WS-H-CONF-NO)
                  '","confirmKind":"' FUNCTION TRIM(WS-KIND)
                  '","requestedBy":"' FUNCTION TRIM(P-REQUESTED-BY)
                  '","delivery":"' P-DELIVERY
                  '","requestId":"' FUNCTION TRIM(WS-H-REQ)
                  '","status":"QUEUED"}'
               DELIMITED BY SIZE INTO WS-H-PAYLOAD
           EXEC SQL
               INSERT INTO WCL_TRD.TRD_CONFIRM (CONFIRM_ID, PAYLOAD)
               VALUES (:WS-H-RP-ID, CAST(:WS-H-PAYLOAD AS JSONB))
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-RP-ID TO P-REPRINT-ID
           STRING 'REPRINT ' WS-H-RP-ID(1:16) ' OF '
                  FUNCTION TRIM(WS-KIND) ' CONFIRM ' WS-H-CONF-NO
                  ' QUEUED (' P-DELIVERY ')'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       4000-LOG-REQUEST.
           IF P-RESULT-CODE NOT = '0000'
               MOVE SPACES TO WS-H-RP-ID
           END-IF
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_TRD.TRD_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, REF_ID, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP, NULLIF(:WS-H-RP-ID, ' '),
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
