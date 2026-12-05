      *================================================================*
      * ORDSP001 - SUBMIT ORDER (COBOL DB2 STORED PROCEDURE)           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : JAVA ADVISOR WORKSTATION VIA WC-SP-CLIENT              *
      *          (CALL WCL_ORD.ORDSP001(...)) -> WC-SPBRIDGE -> HERE.   *
      * DB2    : WLM-MANAGED EXTERNAL PROCEDURE, PARAMETER STYLE        *
      *          GENERAL, COMMIT ON RETURN NO. LOCALLY: GIXSQL ON PG16. *
      * FUNCTION:                                                       *
      *   IDEMPOTENT ON P-REQUEST-ID (WC-SP-004): A REPEAT RETURNS THE  *
      *   FIRST RESULT. VALIDATES QTY (ORD-BR-001), LIMIT PRICE         *
      *   (ORD-BR-002), TIF (ORD-BR-003), ACCOUNT OPEN (ORD-BR-010),    *
      *   SECURITY ACTIVE (ORD-BR-012). ACCEPTED -> ORD_ORDER ROW,       *
      *   STATUS NW, ORDER ID O + YYMMDD + 9-DIGIT SEQUENCE.            *
      * RESULT : 0000 OK; 1xxx BUSINESS REJECT (RULE ID IN MESSAGE);    *
      *          8xxx TECHNICAL (WC-SP-002).                            *
      * RULES  : ORD-BR-001/002/003/010/012, WC-SP-002, WC-SP-004       *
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
               PERFORM 3000-INSERT-ORDER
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
       2000-VALIDATE.
           MOVE P-QTY TO WS-H-QTY
           MOVE P-LIMIT-PX TO WS-H-LIMIT
      *> RULE ORD-BR-001 QUANTITY > 0
           IF WS-H-QTY NOT > 0
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ORD-BR-001 QUANTITY MUST BE GREATER THAN ZERO'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
      *> RULE ORD-BR-002 LM ORDERS NEED A LIMIT PRICE
           IF P-ORDER-TYPE = 'LM' AND WS-H-LIMIT NOT > 0
               MOVE '1002' TO P-RESULT-CODE
               MOVE 'ORD-BR-002 LIMIT ORDER REQUIRES A LIMIT PRICE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
      *> RULE ORD-BR-003 MARKET ORDERS ONLY DAY OR IOC
           IF P-ORDER-TYPE = 'MK' AND P-TIF NOT = 'DAY' AND
              P-TIF NOT = 'IOC'
               MOVE '1003' TO P-RESULT-CODE
               MOVE 'ORD-BR-003 MARKET ORDERS ARE DAY OR IOC ONLY'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
      *> RULE ORD-BR-010 ACCOUNT MUST BE OPEN
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           EXEC SQL
               SELECT STATUS INTO :WS-H-STATUS
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1010' TO P-RESULT-CODE
                   STRING 'ORD-BR-010 ACCOUNT ' P-ACCOUNT-NO
                          ' NOT FOUND' DELIMITED BY SIZE
                     INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               WHEN WS-H-STATUS NOT = 'OPEN'
                   MOVE '1010' TO P-RESULT-CODE
                   STRING 'ORD-BR-010 ACCOUNT ' P-ACCOUNT-NO
                          ' IS NOT OPEN' DELIMITED BY SIZE
                     INTO P-RESULT-MSG
                   EXIT PARAGRAPH
           END-EVALUATE
      *> RULE ORD-BR-012 SECURITY MUST BE ACTIVE
           MOVE P-SECURITY-ID TO WS-H-SEC
           EXEC SQL
               SELECT STATUS INTO :WS-H-STATUS
                 FROM WCL_REF.REF_SECURITY
                WHERE SECURITY_ID = :WS-H-SEC
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1012' TO P-RESULT-CODE
                   STRING 'ORD-BR-012 SECURITY ' P-SECURITY-ID
                          ' NOT FOUND' DELIMITED BY SIZE
                     INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
               WHEN WS-H-STATUS NOT = 'ACTIVE'
                   MOVE '1012' TO P-RESULT-CODE
                   STRING 'ORD-BR-012 SECURITY ' P-SECURITY-ID
                          ' IS NOT ACTIVE' DELIMITED BY SIZE
                     INTO P-RESULT-MSG
           END-EVALUATE.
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
           EXEC SQL
               INSERT INTO WCL_ORD.ORD_ORDER
                   (ORDER_ID, ACCOUNT_NO, SIDE, SECURITY_ID, QTY,
                    ORDER_TYPE, LIMIT_PX, TIF, STATUS, ENTERED_BY,
                    CHANNEL, SOLICITED, CREATED_TS)
               VALUES (:WS-H-ORDER-ID, :WS-H-ACCT, :WS-H-SIDE,
                    :WS-H-SEC, :WS-H-QTY, :WS-H-TYPE, :WS-H-LIMIT,
                    :WS-H-TIF, 'NW', :WS-H-USER, :WS-H-CHAN,
                    :WS-H-SOL, CURRENT_TIMESTAMP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ORDER-ID TO P-ORDER-ID
           MOVE '0000' TO P-RESULT-CODE
           STRING 'ORDER ' WS-H-ORDER-ID ' ACCEPTED STATUS NW'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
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
