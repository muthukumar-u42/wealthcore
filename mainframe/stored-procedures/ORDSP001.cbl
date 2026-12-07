      *================================================================*
      * ORDSP001 - SUBMIT ORDER (COBOL DB2 STORED PROCEDURE)           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : JAVA ADVISOR WORKSTATION VIA WC-SP-CLIENT             *
      *          (CALL WCL_ORD.ORDSP001(...)) -> WC-SPBRIDGE -> HERE.  *
      * DB2    : WLM-MANAGED EXTERNAL PROCEDURE, PARAMETER STYLE       *
      *          GENERAL, COMMIT ON RETURN NO. LOCALLY: GIXSQL ON PG16.
      * FUNCTION:                                                      *
      *   IDEMPOTENT ON P-REQUEST-ID (WC-SP-004): A REPEAT RETURNS THE *
      *   FIRST RESULT. VALIDATES QTY (ORD-BR-001), LIMIT PRICE        *
      *   (ORD-BR-002), TIF (ORD-BR-003), ACCOUNT OPEN (ORD-BR-010),   *
      *   SECURITY ACTIVE (ORD-BR-012), THEN SUITABILITY (ORD-BR-030.. *
      *   036) WITH THE BATCH ENGINE ORDB1100 (ORDCPSUI): FA REJECTS   *
      *   (CODE 1030-1036); WARNINGS HOLD THE ORDER (SUIT_RESULT WH,   *
      *   ONE WA ROW PER HIT IN ORD_CHECK_RESULT) UNTIL ORDSP007       *
      *   ACKNOWLEDGES THEM. ACCEPTED -> ORD_ORDER ROW, STATUS NW,     *
      *   ORDER ID O + YYMMDD + 9-DIGIT SEQUENCE.                      *
      * RESULT : 0000 OK; 1xxx BUSINESS REJECT (RULE ID IN MESSAGE);   *
      *          8xxx TECHNICAL (WC-SP-002).                           *
      * RULES  : ORD-BR-001/002/003/010/012/030-036, WC-SP-002/004/005 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDSP001.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       01  WS-CONNECTED                 PIC X(1) VALUE 'N'.
       01  WS-DATASRC                   PIC X(64).
       01  WS-DBUSR                     PIC X(64).
       01  WS-DBPWD                     PIC X(64).
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-CLASS                   PIC X(4).
       01  WS-H-ORDER-ID                PIC X(16).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SEQ                     PIC 9(9).
       01  WS-H-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-H-LIMIT                   PIC S9(9)V9(6) COMP-3.
       01  WS-H-SIDE                    PIC X(2).
       01  WS-H-TYPE                    PIC X(2).
       01  WS-H-TIF                     PIC X(3).
       01  WS-H-SOL                     PIC X(1).
       01  WS-H-USER                    PIC X(8).
       01  WS-H-CHAN                    PIC X(2).
       01  WS-H-SP                      PIC X(8) VALUE 'ORDSP001'.
       01  WS-DATE                      PIC 9(8).
       01  WS-CNT                       PIC S9(9) COMP-5.
       01  WS-E-SQLCODE                 PIC -9(9).
       01  WS-H-SUIT                    PIC X(2).
       01  WS-H-RULE                    PIC X(10).
       01  WS-H-SEV                     PIC X(2).
       01  WS-H-VALUE                   PIC S9(13)V99 COMP-3.
       01  WS-H-THRESH                  PIC X(40).
       01  WS-I                         PIC S9(4) COMP.
       COPY ORDCSHVR.
       COPY ORDCSUIT.
      *> GIXPP 1.0.21 LEAVES THE LAST WORKING-STORAGE COPY ACTIVE (AND
      *> COBC EXPANDS IT TWICE) WHEN A SECTION HEADER FOLLOWS IT, SO A
      *> DATA ITEM MUST CLOSE THE SECTION.
       01  WS-END-OF-WS                 PIC X(1).
       LINKAGE SECTION.
       COPY ORDCSP01.
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-SIDE
               P-SECURITY-ID P-QTY P-ORDER-TYPE P-LIMIT-PX P-TIF
               P-SOLICITED P-ENTERED-BY P-CHANNEL P-ORDER-ID
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-ORDER-ID P-RESULT-MSG
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT, NO SECOND ORDER
           EXEC SQL
               SELECT ORDER_ID, RESULT_CODE, RESULT_MSG
                 INTO :WS-H-ORDER-ID, :WS-H-CODE, :WS-H-MSG
                 FROM WCL_ORD.ORD_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-ORDER-ID TO P-ORDER-ID
               MOVE WS-H-CODE     TO P-RESULT-CODE
               MOVE WS-H-MSG      TO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2500-SUITABILITY
           END-IF
      *> RULE ORD-BR-030..036 A FAILED SUITABILITY CHECK REJECTS
           IF P-RESULT-CODE = '0000' AND SU-FAIL
               MOVE WS-S-RULE-CODE TO P-RESULT-CODE
               STRING WS-S-RULE-ID ' SUITABILITY FAIL - HITS: '
                      WS-S-RULES DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-INSERT-ORDER
           END-IF
           IF P-RESULT-CODE = '0000' AND SU-RESULT = 'WH'
               PERFORM 3500-CHECK-ROWS
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 4000-LOG-REQUEST
           END-IF
           GOBACK.
       1000-CONNECT.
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
           IF SQLCODE NOT = 0
               MOVE '8001' TO P-RESULT-CODE
               MOVE SQLCODE TO WS-E-SQLCODE
               STRING 'WC-SP-002 DATABASE CONNECT FAILED SQLCODE '
                      WS-E-SQLCODE DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               MOVE 'Y' TO WS-CONNECTED
           END-IF.
      *> RULE WC-SP-005 SHARED VALIDATION PARAGRAPHS
       COPY ORDCPVAL.
       COPY ORDCPSUI.
       3000-INSERT-ORDER.
           EXEC SQL
               SELECT NEXTVAL('wcl_ord.ord_order_seq') INTO :WS-H-SEQ
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION CURRENT-DATE(1:8) TO WS-DATE
           STRING 'O' WS-DATE(3:6) WS-H-SEQ DELIMITED BY SIZE
             INTO WS-H-ORDER-ID
           MOVE P-SIDE TO WS-H-SIDE
           MOVE P-ORDER-TYPE TO WS-H-TYPE
           MOVE P-TIF TO WS-H-TIF
           MOVE P-SOLICITED TO WS-H-SOL
           MOVE P-ENTERED-BY TO WS-H-USER
           MOVE P-CHANNEL TO WS-H-CHAN
           MOVE SU-RESULT TO WS-H-SUIT
           EXEC SQL
               INSERT INTO WCL_ORD.ORD_ORDER
                   (ORDER_ID, ACCOUNT_NO, SIDE, SECURITY_ID, QTY,
                    ORDER_TYPE, LIMIT_PX, TIF, STATUS, ENTERED_BY,
                    CHANNEL, SOLICITED, CREATED_TS, SUIT_RESULT)
               VALUES (:WS-H-ORDER-ID, :WS-H-ACCT, :WS-H-SIDE,
                    :WS-H-SEC, :WS-H-QTY, :WS-H-TYPE, :WS-H-LIMIT,
                    :WS-H-TIF, 'NW', :WS-H-USER, :WS-H-CHAN,
                    :WS-H-SOL, CURRENT_TIMESTAMP, :WS-H-SUIT)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ORDER-ID TO P-ORDER-ID
           MOVE '0000' TO P-RESULT-CODE
           IF SU-RESULT = 'WH'
               STRING 'ORDER ' WS-H-ORDER-ID ' ACCEPTED STATUS NW - '
                      'HELD FOR ACKNOWLEDGEMENT (ORDSP007): '
                      WS-S-RULES DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               STRING 'ORDER ' WS-H-ORDER-ID ' ACCEPTED STATUS NW'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
      *> ONE WA ROW PER WARNING; ORDSP007 CLEARS THEM
       3500-CHECK-ROWS.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > SU-HIT-CNT OR WS-I > 5
                      OR P-RESULT-CODE NOT = '0000'
               MOVE SPACES TO WS-H-RULE
               STRING 'ORD-BR-' SU-HIT-RULE(WS-I)(6:3)
                      DELIMITED BY SIZE INTO WS-H-RULE
               MOVE SU-HIT-SEVERITY(WS-I) TO WS-H-SEV
               MOVE -1 TO WS-H-VALUE
               EVALUATE SU-HIT-RULE(WS-I)(6:3)
                   WHEN '030'
                       COMPUTE WS-H-VALUE = SU-SEC-RISK-CLASS
                                          - SU-RISK-TOLERANCE
                       MOVE 'RISK CLASS <= TOLERANCE + 1'
                         TO WS-H-THRESH
                   WHEN '031'
                       MOVE SU-CONC-PCT-POST TO WS-H-VALUE
                       MOVE 'ISSUER <= 20% OF ACCOUNT MV'
                         TO WS-H-THRESH
                   WHEN '032'
                       MOVE 'NO LEVERAGED/INVERSE/PENNY FOR INCOME'
                         TO WS-H-THRESH
                   WHEN '033'
                       MOVE 'PROFILE UPDATED WITHIN 36 MONTHS'
                         TO WS-H-THRESH
                   WHEN '034'
                       MOVE 'CASH AFTER TRADE >= 5% OF MV'
                         TO WS-H-THRESH
                   WHEN '035'
                       MOVE 'AGE 75+ HORIZON < 3Y: BOND <= 10Y'
                         TO WS-H-THRESH
                   WHEN OTHER
                       MOVE 'TURNOVER <= 4.0 AND COST/EQUITY <= 15%'
                         TO WS-H-THRESH
               END-EVALUATE
               EXEC SQL
                   INSERT INTO WCL_ORD.ORD_CHECK_RESULT
                       (ORDER_ID, RULE_ID, RESULT, VALUE, THRESHOLD)
                   VALUES (:WS-H-ORDER-ID, TRIM(:WS-H-RULE), :WS-H-SEV,
                        NULLIF(:WS-H-VALUE, -1), TRIM(:WS-H-THRESH))
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
               END-IF
           END-PERFORM.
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
      *    LOCAL ONLY: THE BRIDGE RUNS THE MODULE ON ITS OWN CONNECTION,
      *    SO IT COMMITS HERE. ON DB2 THE CALLER OWNS THE COMMIT
      *    (COMMIT ON RETURN NO, JV-SP-01).
           EXEC SQL COMMIT END-EXEC.
       9000-SQL-ERROR.
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE '8002' TO P-RESULT-CODE
           MOVE SPACES TO P-RESULT-MSG
           STRING 'WC-SP-002 SQL ERROR SQLCODE ' WS-E-SQLCODE
               DELIMITED BY SIZE INTO P-RESULT-MSG
           EXEC SQL ROLLBACK END-EXEC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK (GO TO + PARAGRAPH)
      *> AFTER THE LAST LINE OF THE PROGRAM. KEEP THIS EMPTY PARAGRAPH
      *> LAST SO THAT BLOCK NEVER LANDS INSIDE A PERFORMED PARAGRAPH.
       9999-END-OF-PROGRAM.
           GOBACK.
