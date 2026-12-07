      *================================================================*
      * ORDSP002 - AMEND ORDER STORED PROCEDURE                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR WORKSTATION / ORDER ENTRY PORTAL (OE02 ONLINE).
      * IN  : REQUEST ID, ORDER ID, NEW QTY (0 = KEEP), NEW LIMIT      *
      *       PRICE (0 = KEEP), NEW TIF (BLANK = KEEP), USER, REASON.  *
      * OUT : NEW STATUS.                                              *
      * AMENDABLE WHILE NOT YET EXECUTED (NW / SA / RT, CTR-BR-003 -   *
      * THE SAME STATES AS CANCEL). THE AMENDED ORDER IS RE-VALIDATED  *
      * WITH THE SUBMIT RULES (ORDCPVAL, WC-SP-005: ORD-BR-001/002/003,*
      * ACCOUNT OPEN, SECURITY ACTIVE). A CHANGED ORDER IS A NEW RISK, *
      * SO SA / RT GO BACK TO NW FOR THE PRE-TRADE CHECKS AGAIN; FOR   *
      * RT THE ROUTER (ORDO0300) SENDS THE CANCEL / REPLACE.           *
      * THE UPDATE IS OPTIMISTIC ON STATUS + UPD_SEQ. FROM / TO VALUES *
      * GO TO ORD_ORDER_EVENT. IDEMPOTENT ON THE REQUEST ID            *
      * (ORD_SP_REQUEST_LOG, WC-SP-004).                               *
      * RESULT : 0000 AMENDED; 1001 NOTHING TO AMEND; 1001-1012 FROM   *
      *          THE SUBMIT RULES; 1404 NOT FOUND; 1409 NOT AMENDABLE  *
      *          OR CHANGED MEANWHILE; 8XXX TECHNICAL.                 *
      * RULES  : CTR-BR-003, ORD-BR-001/002/003/010/012, WC-SP-004/005 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDSP002.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> THE AMENDED ORDER IN THE SUBMIT LAYOUT FOR THE SHARED RULES
       COPY ORDCSP01.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ORDER-ID                PIC X(16).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-OLD-STATUS              PIC X(2).
       01  WS-H-SIDE                    PIC X(2).
       01  WS-H-TYPE                    PIC X(2).
       01  WS-H-TIF                     PIC X(3).
       01  WS-H-OLD-TIF                 PIC X(3).
       01  WS-H-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-H-OLD-QTY                 PIC S9(13)V9(4) COMP-3.
       01  WS-H-LIMIT                   PIC S9(9)V9(6) COMP-3.
       01  WS-H-OLD-LIMIT               PIC S9(9)V9(6) COMP-3.
       01  WS-H-SEQ                     PIC S9(9) COMP-3.
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'ORDSP002'.
       01  WS-H-EVT-ID                  PIC X(20).
       01  WS-H-PAYLOAD                 PIC X(400).
       01  WS-H-USER                    PIC X(8).
       01  WS-H-REASON                  PIC X(40).
       01  WS-H-NEW-STATUS              PIC X(2).
       01  WS-E-QTY1                    PIC -(13)9.9(4).
       01  WS-E-QTY2                    PIC -(13)9.9(4).
       01  WS-E-PX1                     PIC -(9)9.9(6).
       01  WS-E-PX2                     PIC -(9)9.9(6).
       LINKAGE SECTION.
       01  A-REQUEST-ID                 PIC X(36).
       01  A-ORDER-ID                   PIC X(16).
       01  A-QTY                        PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
       01  A-LIMIT-PX                   PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  A-TIF                        PIC X(3).
       01  A-ENTERED-BY                 PIC X(8).
       01  A-REASON                     PIC X(40).
       01  A-STATUS                     PIC X(2).
       01  A-RESULT-CODE                PIC X(4).
       01  A-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING A-REQUEST-ID A-ORDER-ID A-QTY
               A-LIMIT-PX A-TIF A-ENTERED-BY A-REASON A-STATUS
               A-RESULT-CODE A-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG A-STATUS
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE = '0000'
               MOVE A-REQUEST-ID TO WS-H-REQ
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
               ELSE
                   PERFORM 2000-AMEND
                   IF P-RESULT-CODE(1:1) NOT = '8'
                       PERFORM 4000-LOG-REQUEST
                   END-IF
               END-IF
           END-IF
           MOVE P-RESULT-CODE TO A-RESULT-CODE
           MOVE P-RESULT-MSG  TO A-RESULT-MSG
           GOBACK.
       1100-CURRENT-STATUS.
           MOVE A-ORDER-ID TO WS-H-ORDER-ID
           EXEC SQL
               SELECT STATUS INTO :WS-H-STATUS
                 FROM WCL_ORD.ORD_ORDER
                WHERE ORDER_ID = :WS-H-ORDER-ID
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-STATUS TO A-STATUS
           END-IF.
       2000-AMEND.
           MOVE A-ORDER-ID TO WS-H-ORDER-ID
           EXEC SQL
               SELECT ACCOUNT_NO, SIDE, SECURITY_ID, QTY, ORDER_TYPE,
                      COALESCE(LIMIT_PX, 0), TIF, STATUS, UPD_SEQ,
                      COALESCE(SOLICITED, 'N'), COALESCE(CHANNEL, ' ')
                 INTO :WS-H-ACCT, :WS-H-SIDE, :WS-H-SEC, :WS-H-OLD-QTY,
                      :WS-H-TYPE, :WS-H-OLD-LIMIT, :WS-H-OLD-TIF,
                      :WS-H-OLD-STATUS, :WS-H-SEQ, :P-SOLICITED,
                      :P-CHANNEL
                 FROM WCL_ORD.ORD_ORDER
                WHERE ORDER_ID = :WS-H-ORDER-ID
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'ORDSP002 ORDER ' A-ORDER-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
           MOVE WS-H-OLD-STATUS TO A-STATUS
      *> RULE CTR-BR-003 ONLY UNEXECUTED ORDERS (NW/SA/RT) CHANGE
           IF WS-H-OLD-STATUS NOT = 'NW' AND WS-H-OLD-STATUS NOT = 'SA'
              AND WS-H-OLD-STATUS NOT = 'RT'
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CTR-BR-003 ORDER ' A-ORDER-ID ' STATUS '
                      WS-H-OLD-STATUS ' CANNOT BE AMENDED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ACCT     TO P-ACCOUNT-NO
           MOVE WS-H-SIDE     TO P-SIDE
           MOVE WS-H-SEC      TO P-SECURITY-ID
           MOVE WS-H-TYPE     TO P-ORDER-TYPE
           MOVE A-ENTERED-BY  TO P-ENTERED-BY
           MOVE WS-H-OLD-QTY  TO P-QTY
           MOVE WS-H-OLD-LIMIT TO P-LIMIT-PX
           MOVE WS-H-OLD-TIF  TO P-TIF
           IF A-QTY NOT = 0
               MOVE A-QTY TO P-QTY
           END-IF
           IF A-LIMIT-PX NOT = 0
               MOVE A-LIMIT-PX TO P-LIMIT-PX
           END-IF
           IF A-TIF NOT = SPACES
               MOVE FUNCTION UPPER-CASE(A-TIF) TO P-TIF
           END-IF
           IF P-QTY = WS-H-OLD-QTY AND P-LIMIT-PX = WS-H-OLD-LIMIT
              AND P-TIF = WS-H-OLD-TIF
               MOVE '1001' TO P-RESULT-CODE
               STRING 'ORDSP002 ORDER ' A-ORDER-ID
                      ' NOTHING TO AMEND (SAME QTY, LIMIT AND TIF)'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-TYPE = 'MK' AND A-LIMIT-PX NOT = 0
               MOVE '1002' TO P-RESULT-CODE
               MOVE 'ORD-BR-002 A MARKET ORDER HAS NO LIMIT PRICE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
      *> RULE WC-SP-005 THE AMENDED ORDER PASSES THE SUBMIT RULES
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           PERFORM 3000-UPDATE.
       COPY ORDCPVAL.
       3000-UPDATE.
           MOVE P-QTY      TO WS-H-QTY
           MOVE P-LIMIT-PX TO WS-H-LIMIT
           MOVE P-TIF      TO WS-H-TIF
           MOVE 'NW'       TO WS-H-NEW-STATUS
           EXEC SQL
               UPDATE WCL_ORD.ORD_ORDER
                  SET QTY = :WS-H-QTY,
                      LIMIT_PX = NULLIF(:WS-H-LIMIT, 0),
                      TIF = :WS-H-TIF,
                      STATUS = :WS-H-NEW-STATUS,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE ORDER_ID = :WS-H-ORDER-ID
                  AND STATUS = :WS-H-OLD-STATUS
                  AND UPD_SEQ = :WS-H-SEQ
           END-EXEC
      *    OPTIMISTIC: THE ROW MUST STILL BE THE VERSION JUST READ
           IF SQLCODE = 100
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CTR-BR-003 ORDER ' A-ORDER-ID
                      ' CHANGED DURING AMEND - RETRY'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE A-ENTERED-BY TO WS-H-USER
           MOVE A-REASON TO WS-H-REASON
           MOVE WS-H-OLD-QTY   TO WS-E-QTY1
           MOVE WS-H-QTY       TO WS-E-QTY2
           MOVE WS-H-OLD-LIMIT TO WS-E-PX1
           MOVE WS-H-LIMIT     TO WS-E-PX2
           MOVE SPACES TO WS-H-EVT-ID WS-H-PAYLOAD
           STRING 'E' WS-H-REQ(1:19) DELIMITED BY SIZE
               INTO WS-H-EVT-ID
           STRING '{"orderId":"' WS-H-ORDER-ID '","event":"AMEND",'
                  '"fromStatus":"' WS-H-OLD-STATUS '","toStatus":"NW",'
                  '"fromQty":' FUNCTION TRIM(WS-E-QTY1)
                  ',"toQty":' FUNCTION TRIM(WS-E-QTY2)
                  ',"fromLimit":' FUNCTION TRIM(WS-E-PX1)
                  ',"toLimit":' FUNCTION TRIM(WS-E-PX2)
                  ',"fromTif":"' WS-H-OLD-TIF '","toTif":"' WS-H-TIF
                  '","by":"' WS-H-USER '","reason":"'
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
           MOVE 'NW' TO A-STATUS
           MOVE '0000' TO P-RESULT-CODE
           IF WS-H-OLD-STATUS = 'RT'
               STRING 'ORDER ' A-ORDER-ID ' AMENDED (WAS RT) - BACK TO'
                      ' NW, CANCEL/REPLACE TO THE VENUE'
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               STRING 'ORDER ' A-ORDER-ID ' AMENDED (WAS '
                      WS-H-OLD-STATUS ') - BACK TO NW FOR PRE-TRADE'
                      ' CHECKS' DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       4000-LOG-REQUEST.
           MOVE A-ORDER-ID TO WS-H-ORDER-ID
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
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
