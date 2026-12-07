      *================================================================*
      * ORDSP007 - ACKNOWLEDGE SUITABILITY WARNING STORED PROCEDURE    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ORDER ENTRY PORTAL - WARNING ACKNOWLEDGEMENT CAPTURE. *
      * IN  : REQUEST ID, ORDER ID, RULE ID (ONE ORD-BR-03X OR 'ALL'), *
      *       ACK TYPE, USER, ACK TEXT.                                *
      * OUT : WARNINGS STILL OPEN, ORDER SUITABILITY RESULT.           *
      * AN ORDER THAT ORDSP001 HELD (SUIT_RESULT WH, STATUS NW) KEEPS  *
      * ONE WA ROW PER WARNING IN ORD_CHECK_RESULT. EACH WARNING NEEDS *
      * A CLIENT ACKNOWLEDGEMENT (TYPE C) WHEN THE ORDER IS UNSOLICITED*
      * OR AN ADVISOR RATIONALE (TYPE R, TEXT REQUIRED) WHEN IT IS     *
      * SOLICITED. WHEN THE LAST ONE IS ACKNOWLEDGED THE ORDER BECOMES *
      * SUIT_RESULT WA (WARNED + ACKNOWLEDGED) AND MAY BE ROUTED.      *
      * IDEMPOTENT ON THE REQUEST ID (ORD_SP_REQUEST_LOG, WC-SP-004);  *
      * EVERY ACKNOWLEDGEMENT IS RECORDED IN ORD_ORDER_EVENT.          *
      * RESULT : 0000 RECORDED; 1001 BAD INPUT / WRONG ACK TYPE;       *
      *          1404 ORDER OR WARNING NOT FOUND; 1409 ORDER NOT OPEN  *
      *          OR WARNING ALREADY ACKNOWLEDGED; 8XXX TECHNICAL.      *
      * RULES  : ORD-BR-030..036 (WA HANDLING), WC-SP-002, WC-SP-004   *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDSP007.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ORDER-ID                PIC X(16).
       01  WS-H-STATUS                  PIC X(2).
       01  WS-H-SOLICITED               PIC X(1).
       01  WS-H-SUIT                    PIC X(2).
       01  WS-H-RULE                    PIC X(10).
       01  WS-H-ACK-TYPE                PIC X(1).
       01  WS-H-USER                    PIC X(8).
       01  WS-H-TEXT                    PIC X(120).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'ORDSP007'.
       01  WS-H-EVT-ID                  PIC X(20).
       01  WS-H-PAYLOAD                 PIC X(400).
       01  WS-H-OPEN                    PIC S9(9) COMP-3.
       01  WS-H-ACKED                   PIC S9(9) COMP-3.
       01  WS-H-ROWS                    PIC S9(9) COMP-3.
       01  WS-H-BEFORE                  PIC S9(9) COMP-3.
       01  WS-OPEN-ED                   PIC Z9.
       01  WS-ROWS-ED                   PIC Z9.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ORDER-ID                   PIC X(16).
       01  P-RULE-ID                    PIC X(10).
       01  P-ACK-TYPE                   PIC X(1).
       01  P-ACK-BY                     PIC X(8).
       01  P-ACK-TEXT                   PIC X(120).
       01  P-REMAINING                  PIC S9(4)
                                        SIGN LEADING SEPARATE.
       01  P-SUIT-RESULT                PIC X(2).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ORDER-ID P-RULE-ID
               P-ACK-TYPE P-ACK-BY P-ACK-TEXT P-REMAINING
               P-SUIT-RESULT P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-SUIT-RESULT
           MOVE 0 TO P-REMAINING
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
           MOVE P-ORDER-ID   TO WS-H-ORDER-ID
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
               PERFORM 3000-CURRENT-STATE
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-ACKNOWLEDGE
      *    A BUSINESS REJECT STILL REPORTS WHAT IS OPEN ON THE ORDER
           IF P-RESULT-CODE(1:1) = '1'
               PERFORM 3000-CURRENT-STATE
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 4000-LOG-REQUEST
           ELSE
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           GOBACK.
       2000-ACKNOWLEDGE.
           PERFORM 2100-VALIDATE-INPUT
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT STATUS, COALESCE(SOLICITED, 'U'),
                      COALESCE(SUIT_RESULT, 'PA')
                 INTO :WS-H-STATUS, :WS-H-SOLICITED, :WS-H-SUIT
                 FROM WCL_ORD.ORD_ORDER
                WHERE ORDER_ID = :WS-H-ORDER-ID
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'ORDSP007 ORDER ' P-ORDER-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
           MOVE WS-H-SUIT TO P-SUIT-RESULT
           PERFORM 2200-CHECK-ORDER
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           PERFORM 2300-CHECK-WARNING
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           PERFORM 2400-RECORD-ACK
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           PERFORM 2500-RELEASE-OR-REPORT.
       2100-VALIDATE-INPUT.
           MOVE P-RULE-ID  TO WS-H-RULE
           MOVE P-ACK-TYPE TO WS-H-ACK-TYPE
           MOVE P-ACK-BY   TO WS-H-USER
           MOVE P-ACK-TEXT TO WS-H-TEXT
           EVALUATE TRUE
               WHEN P-ORDER-ID = SPACES
                   STRING 'ORDSP007 ORDER ID IS REQUIRED'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN WS-H-RULE NOT = 'ALL'
                AND WS-H-RULE(1:8) NOT = 'ORD-BR-0'
                   STRING 'ORDSP007 RULE ID ' P-RULE-ID
                          ' MUST BE A SUITABILITY RULE OR ALL'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN WS-H-ACK-TYPE NOT = 'C' AND WS-H-ACK-TYPE NOT = 'R'
                   STRING 'ORDSP007 ACK TYPE ' P-ACK-TYPE
                          ' MUST BE C (CLIENT) OR R (ADVISOR RATIONALE)'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN WS-H-USER = SPACES
                   STRING 'ORDSP007 ACKNOWLEDGING USER IS REQUIRED'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN WS-H-ACK-TYPE = 'R' AND WS-H-TEXT = SPACES
                   STRING 'ORDSP007 AN ADVISOR RATIONALE NEEDS ITS TEXT'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF.
      *> ONLY A HELD (WH), STILL UNROUTED (NW) ORDER TAKES ACKS
       2200-CHECK-ORDER.
           IF WS-H-STATUS NOT = 'NW'
               MOVE '1409' TO P-RESULT-CODE
               STRING 'ORDSP007 ORDER ' P-ORDER-ID ' STATUS '
                      WS-H-STATUS
                      ' IS NO LONGER OPEN FOR ACKNOWLEDGEMENT'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EVALUATE WS-H-SUIT
               WHEN 'WH'
                   CONTINUE
               WHEN 'WA'
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'ORDSP007 ORDER ' P-ORDER-ID
                          ' WARNINGS ARE ALREADY ACKNOWLEDGED'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN OTHER
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'ORDSP007 ORDER ' P-ORDER-ID
                          ' HAS NO SUITABILITY WARNINGS (RESULT '
                          WS-H-SUIT ')'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
           END-EVALUATE
      *> RULE ORD-BR-030 WA: CLIENT ACK FOR UNSOLICITED, ADVISOR
      *> RATIONALE FOR SOLICITED
           IF WS-H-SOLICITED = 'S' AND WS-H-ACK-TYPE NOT = 'R'
               MOVE '1001' TO P-RESULT-CODE
               STRING 'ORDSP007 SOLICITED ORDER ' P-ORDER-ID
                      ' NEEDS AN ADVISOR RATIONALE (ACK TYPE R)'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF
           IF WS-H-SOLICITED NOT = 'S' AND WS-H-ACK-TYPE NOT = 'C'
               MOVE '1001' TO P-RESULT-CODE
               STRING 'ORDSP007 UNSOLICITED ORDER ' P-ORDER-ID
                      ' NEEDS THE CLIENT ACKNOWLEDGEMENT (ACK TYPE C)'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
      *> THE NAMED WARNING MUST EXIST AND STILL BE OPEN
       2300-CHECK-WARNING.
           IF WS-H-RULE = 'ALL'
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*),
                      COUNT(ACK_TS)
                 INTO :WS-H-ROWS, :WS-H-ACKED
                 FROM WCL_ORD.ORD_CHECK_RESULT
                WHERE ORDER_ID = :WS-H-ORDER-ID
                  AND RULE_ID  = :WS-H-RULE
                  AND RESULT   = 'WA'
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EVALUATE TRUE
               WHEN WS-H-ROWS = 0
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'ORDSP007 ORDER ' P-ORDER-ID ' HAS NO '
                          P-RULE-ID ' WARNING'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN WS-H-ACKED > 0
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'ORDSP007 ' P-RULE-ID ' ON ORDER ' P-ORDER-ID
                          ' IS ALREADY ACKNOWLEDGED'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
           END-EVALUATE.
       2400-RECORD-ACK.
      *    OPEN WARNINGS BEFORE: GIXSQL LEAVES SQLERRD(3) UNSET, SO THE
      *    NUMBER ACKNOWLEDGED IS BEFORE - AFTER (2500)
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-BEFORE
                 FROM WCL_ORD.ORD_CHECK_RESULT
                WHERE ORDER_ID = :WS-H-ORDER-ID
                  AND RESULT   = 'WA'
                  AND ACK_TS IS NULL
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-RULE = 'ALL'
               EXEC SQL
                   UPDATE WCL_ORD.ORD_CHECK_RESULT
                      SET ACK_TYPE = :WS-H-ACK-TYPE,
                          ACK_BY   = :WS-H-USER,
                          ACK_TEXT = NULLIF(TRIM(:WS-H-TEXT), ''),
                          ACK_TS   = CURRENT_TIMESTAMP,
                          ACK_REQUEST_ID = :WS-H-REQ,
                          UPD_TS   = CURRENT_TIMESTAMP,
                          UPD_SEQ  = UPD_SEQ + 1
                    WHERE ORDER_ID = :WS-H-ORDER-ID
                      AND RESULT   = 'WA'
                      AND ACK_TS IS NULL
               END-EXEC
           ELSE
               EXEC SQL
                   UPDATE WCL_ORD.ORD_CHECK_RESULT
                      SET ACK_TYPE = :WS-H-ACK-TYPE,
                          ACK_BY   = :WS-H-USER,
                          ACK_TEXT = NULLIF(TRIM(:WS-H-TEXT), ''),
                          ACK_TS   = CURRENT_TIMESTAMP,
                          ACK_REQUEST_ID = :WS-H-REQ,
                          UPD_TS   = CURRENT_TIMESTAMP,
                          UPD_SEQ  = UPD_SEQ + 1
                    WHERE ORDER_ID = :WS-H-ORDER-ID
                      AND RULE_ID  = :WS-H-RULE
                      AND RESULT   = 'WA'
                      AND ACK_TS IS NULL
               END-EXEC
           END-IF
           EVALUATE TRUE
      *        ALL WITH NOTHING OPEN, OR A CONCURRENT ACK WON THE ROW
               WHEN SQLCODE = 100
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'ORDSP007 ORDER ' P-ORDER-ID
                          ' HAS NO OPEN WARNING TO ACKNOWLEDGE'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
           END-EVALUATE.
      *> LAST WARNING ACKNOWLEDGED -> RELEASE THE HOLD (WH -> WA)
       2500-RELEASE-OR-REPORT.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-OPEN
                 FROM WCL_ORD.ORD_CHECK_RESULT
                WHERE ORDER_ID = :WS-H-ORDER-ID
                  AND RESULT   = 'WA'
                  AND ACK_TS IS NULL
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-OPEN = 0
               EXEC SQL
                   UPDATE WCL_ORD.ORD_ORDER
                      SET SUIT_RESULT = 'WA',
                          UPD_TS = CURRENT_TIMESTAMP,
                          UPD_SEQ = UPD_SEQ + 1
                    WHERE ORDER_ID = :WS-H-ORDER-ID
                      AND STATUS = 'NW'
                      AND SUIT_RESULT = 'WH'
               END-EXEC
               IF SQLCODE = 100
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'ORDSP007 ORDER ' P-ORDER-ID
                          ' CHANGED DURING ACKNOWLEDGEMENT - RETRY'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXEC SQL ROLLBACK END-EXEC
                   EXIT PARAGRAPH
               END-IF
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
               MOVE 'WA' TO WS-H-SUIT
           END-IF
           COMPUTE WS-H-ROWS = WS-H-BEFORE - WS-H-OPEN
           MOVE WS-H-OPEN TO WS-OPEN-ED
           MOVE WS-H-ROWS TO WS-ROWS-ED
           MOVE SPACES TO WS-H-EVT-ID WS-H-PAYLOAD
           STRING 'E' WS-H-REQ(1:19) DELIMITED BY SIZE
               INTO WS-H-EVT-ID
           STRING '{"orderId":"' WS-H-ORDER-ID
                  '","event":"SUIT-ACK","rule":"'
                  FUNCTION TRIM(WS-H-RULE) '","type":"' WS-H-ACK-TYPE
                  '","by":"' FUNCTION TRIM(WS-H-USER)
                  '","acknowledged":' FUNCTION TRIM(WS-ROWS-ED)
                  ',"open":' FUNCTION TRIM(WS-OPEN-ED)
                  ',"suit":"' WS-H-SUIT '"}'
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
           MOVE WS-H-OPEN TO P-REMAINING
           MOVE WS-H-SUIT TO P-SUIT-RESULT
           IF WS-H-OPEN = 0
               STRING 'ORDER ' P-ORDER-ID ' ' FUNCTION TRIM(WS-ROWS-ED)
                      ' WARNING(S) ACKNOWLEDGED - SUITABILITY WA,'
                      ' RELEASED FOR ROUTING'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               STRING 'ORDER ' P-ORDER-ID ' ' FUNCTION TRIM(WS-ROWS-ED)
                      ' WARNING(S) ACKNOWLEDGED - '
                      FUNCTION TRIM(WS-OPEN-ED) ' STILL OPEN'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
      *> REPLAY: REPORT THE ORDER AS IT STANDS NOW
       3000-CURRENT-STATE.
           EXEC SQL
               SELECT COALESCE(O.SUIT_RESULT, 'PA'),
                      COUNT(C.RULE_ID)
                 INTO :WS-H-SUIT, :WS-H-OPEN
                 FROM WCL_ORD.ORD_ORDER O
                 LEFT JOIN WCL_ORD.ORD_CHECK_RESULT C
                   ON C.ORDER_ID = O.ORDER_ID
                  AND C.RESULT = 'WA'
                  AND C.ACK_TS IS NULL
                WHERE O.ORDER_ID = :WS-H-ORDER-ID
                GROUP BY O.SUIT_RESULT
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-SUIT TO P-SUIT-RESULT
               MOVE WS-H-OPEN TO P-REMAINING
           END-IF.
       4000-LOG-REQUEST.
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
