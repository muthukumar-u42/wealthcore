      *================================================================*
      * ORDSP003 - CANCEL ORDER STORED PROCEDURE                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR WORKSTATION / ORDER ENTRY PORTAL (OE02 ONLINE).
      * IN  : REQUEST ID, ORDER ID, USER, REASON.  OUT: NEW STATUS.    *
      * AN ORDER IS CANCELLABLE WHILE IT IS NOT YET EXECUTED: STATUS NW,
      * SA OR RT (ORDER STATES IN THE WCSU0010 TABLE). PF/FL ARE WORKED
      * BY TRD (TRADE CANCEL TRDSP003, MAKER-CHECKER); SR/CX ARE FINAL.
      * IDEMPOTENT ON THE REQUEST ID (ORD_SP_REQUEST_LOG, WC-SP-004);  *
      * THE CANCEL IS RECORDED IN ORD_ORDER_EVENT.                     *
      * RESULT : 0000 CANCELLED; 1404 NOT FOUND; 1409 NOT CANCELLABLE; *
      *          8XXX TECHNICAL.                                       *
      * RULES  : CTR-BR-003, WC-SP-002, WC-SP-004                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDSP003.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ORDER-ID                PIC X(16).
       01  WS-H-STATUS                  PIC X(2).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'ORDSP003'.
       01  WS-H-EVT-ID                  PIC X(20).
       01  WS-H-PAYLOAD                 PIC X(300).
       01  WS-H-USER                    PIC X(8).
       01  WS-H-REASON                  PIC X(40).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ORDER-ID                   PIC X(16).
       01  P-ENTERED-BY                 PIC X(8).
       01  P-REASON                     PIC X(40).
       01  P-STATUS                     PIC X(2).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ORDER-ID
               P-ENTERED-BY P-REASON P-STATUS P-RESULT-CODE
               P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-STATUS
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG
                 INTO :WS-H-CODE, :WS-H-MSG
                 FROM WCL_ORD.ORD_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               PERFORM 1100-CURRENT-STATUS
               GOBACK
           END-IF
           PERFORM 2000-CANCEL
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 4000-LOG-REQUEST
           END-IF
           GOBACK.
       1100-CURRENT-STATUS.
           MOVE P-ORDER-ID TO WS-H-ORDER-ID
           EXEC SQL
               SELECT STATUS INTO :WS-H-STATUS
                 FROM WCL_ORD.ORD_ORDER
                WHERE ORDER_ID = :WS-H-ORDER-ID
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-STATUS TO P-STATUS
           END-IF.
       2000-CANCEL.
           MOVE P-ORDER-ID TO WS-H-ORDER-ID
           EXEC SQL
               SELECT STATUS INTO :WS-H-STATUS
                 FROM WCL_ORD.ORD_ORDER
                WHERE ORDER_ID = :WS-H-ORDER-ID
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'ORDSP003 ORDER ' P-ORDER-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
           MOVE WS-H-STATUS TO P-STATUS
      *> RULE CTR-BR-003 ONLY UNEXECUTED ORDERS (NW/SA/RT) MAY GO TO CX
           IF WS-H-STATUS NOT = 'NW' AND WS-H-STATUS NOT = 'SA'
              AND WS-H-STATUS NOT = 'RT'
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CTR-BR-003 ORDER ' P-ORDER-ID ' STATUS '
                      WS-H-STATUS ' CANNOT BE CANCELLED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               UPDATE WCL_ORD.ORD_ORDER
                  SET STATUS = 'CX', UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE ORDER_ID = :WS-H-ORDER-ID
                  AND STATUS = :WS-H-STATUS
           END-EXEC
      *    OPTIMISTIC: THE ROW MUST STILL HOLD THE STATUS JUST READ
           IF SQLCODE = 100
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CTR-BR-003 ORDER ' P-ORDER-ID
                      ' CHANGED STATUS DURING CANCEL - RETRY'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE P-ENTERED-BY TO WS-H-USER
           MOVE P-REASON TO WS-H-REASON
           MOVE SPACES TO WS-H-EVT-ID WS-H-PAYLOAD
           STRING 'E' WS-H-REQ(1:19) DELIMITED BY SIZE
               INTO WS-H-EVT-ID
           STRING '{"orderId":"' WS-H-ORDER-ID '","event":"CANCEL",'
                  '"from":"' WS-H-STATUS '","to":"CX","by":"'
                  WS-H-USER '","reason":"'
                  FUNCTION TRIM(WS-H-REASON) '"}'
               DELIMITED BY SIZE INTO WS-H-PAYLOAD
           EXEC SQL
               INSERT INTO WCL_ORD.ORD_ORDER_EVENT
                   (ORDER_EVENT_ID, PAYLOAD)
               VALUES (:WS-H-EVT-ID, CAST(:WS-H-PAYLOAD AS JSONB))
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE 'CX' TO P-STATUS
           MOVE '0000' TO P-RESULT-CODE
           STRING 'ORDER ' P-ORDER-ID ' CANCELLED (WAS ' WS-H-STATUS
                  ')' DELIMITED BY SIZE INTO P-RESULT-MSG.
       4000-LOG-REQUEST.
           MOVE P-ORDER-ID TO WS-H-ORDER-ID
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_ORD.ORD_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ORDER_ID, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP, :WS-H-ORDER-ID,
                    :WS-H-CODE, :WS-H-MSG, CURRENT_TIMESTAMP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *    LOCAL ONLY: OWN CONNECTION -> COMMIT HERE (SEE ORDSP001).
           EXEC SQL COMMIT END-EXEC.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK (GO TO + PARAGRAPH)
      *> AFTER THE LAST LINE OF THE PROGRAM. KEEP THIS EMPTY PARAGRAPH
      *> LAST SO THAT BLOCK NEVER LANDS INSIDE A PERFORMED PARAGRAPH.
       9999-END-OF-PROGRAM.
           GOBACK.
