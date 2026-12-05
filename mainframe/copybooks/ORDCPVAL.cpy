      *================================================================*
      * ORDCPVAL - ORDER FIELD/ACCOUNT/SECURITY VALIDATION (PROCEDURE) *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * WC-SP-005: ONE RULE IMPLEMENTATION SHARED BY ORDSP001 (SUBMIT) *
      * AND ORDSP004 (WHAT-IF). THE INCLUDING PROGRAM DEFINES THE      *
      * ORDCSP01 LINKAGE, THE WS-H-* HOST VARIABLES AND 9000-SQL-ERROR.*
      * RESULT: P-RESULT-CODE 0000 OR 1XXX + RULE ID IN P-RESULT-MSG.  *
      *================================================================*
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
