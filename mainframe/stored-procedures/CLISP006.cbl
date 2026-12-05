      *================================================================*
      * CLISP006 - ACCOUNT INQUIRY STORED PROCEDURE                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ORDER ENTRY (ACCOUNT/KYC/RESTRICTIONS, 02 FLOW 1),     *
      *          CLIENT SERVICING, WIRE AND ACATS DESKS.               *
      * IN  : ACCOUNT NUMBER AND THE VERIFICATION DIGIT. THE DIGIT IS  *
      *       REQUIRED ON CLIENT-KEYED REQUESTS (CLI-BR-001); INTERNAL *
      *       CALLERS PASS ' ' AND GET THE DIGIT BACK.                 *
      * OUT : CLIENT, TYPE, STATUS, DIGIT, CLIENT AML RATING AND CIP   *
      *       STATUS, ACTIVE RESTRICTION CODES AND WHETHER BUYS /      *
      *       SELLS ARE BLOCKED (CLI-BR-030 BLOCKED FUNCTIONS):        *
      *         RST-OFAC RST-LEGL RST-ESCH  BUY + SELL                 *
      *         RST-KYC  RST-DECD RST-CIP   BUY (LIQUIDATIONS ONLY)    *
      *         STATUS OTHER THAN OPEN      BUY + SELL (CLI-BR-031)    *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 OK; 1001 CLI-BR-001 DIGIT MISMATCH; 1404 NOT     *
      *          FOUND; 8XXX TECHNICAL                                  *
      * RULES  : CLI-BR-001, CLI-BR-030, CLI-BR-031, WC-SP-002          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP006.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY CLICVDLK.
       01  WS-H-ACCT                    PIC X(20).
       01  WS-H-CLIENT                  PIC X(20).
       01  WS-H-TYPE                    PIC X(40).
       01  WS-H-STATUS                  PIC X(40).
       01  WS-H-RATING                  PIC X(40).
       01  WS-H-CIP                     PIC X(40).
       01  WS-H-RSTS                    PIC X(200).
       01  WS-CNT                       PIC S9(4) COMP.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-CHECK-IN                   PIC X(1).
       01  P-CLIENT-ID                  PIC X(10).
       01  P-ACCT-TYPE                  PIC X(2).
       01  P-STATUS                     PIC X(8).
       01  P-CHECK-DIGIT                PIC X(1).
       01  P-AML-RATING                 PIC X(4).
       01  P-CIP-STATUS                 PIC X(4).
       01  P-RESTRICTIONS               PIC X(45).
       01  P-BUY-BLOCKED                PIC X(1).
       01  P-SELL-BLOCKED               PIC X(1).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-CHECK-IN
               P-CLIENT-ID P-ACCT-TYPE P-STATUS P-CHECK-DIGIT
               P-AML-RATING P-CIP-STATUS P-RESTRICTIONS P-BUY-BLOCKED
               P-SELL-BLOCKED P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-CLIENT-ID P-ACCT-TYPE P-STATUS
                          P-CHECK-DIGIT P-AML-RATING P-CIP-STATUS
                          P-RESTRICTIONS P-RESULT-MSG
           MOVE 'Y' TO P-BUY-BLOCKED P-SELL-BLOCKED
           MOVE '0000' TO P-RESULT-CODE
      *> RULE CLI-BR-001 LUHN VERIFICATION DIGIT OVER THE 8 DIGITS
           MOVE FUNCTION UPPER-CASE(P-ACCOUNT-NO) TO VD-ID
           CALL 'CLIU1020' USING CLI-VD-PARMS CLI-JW-PARMS
           IF VD-RESULT NOT = '00' OR VD-ID(1:2) NOT = 'AC'
               MOVE '1001' TO P-RESULT-CODE
               STRING 'CLI-BR-001 ACCOUNT NUMBER MUST BE AC + 8 DIGITS'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               GOBACK
           END-IF
           MOVE VD-CHECK-DIGIT TO P-CHECK-DIGIT
           IF P-CHECK-IN NOT = SPACE AND P-CHECK-IN NOT = P-CHECK-DIGIT
               MOVE '1001' TO P-RESULT-CODE
               STRING 'CLI-BR-001 VERIFICATION DIGIT MISMATCH FOR '
                      VD-ID DELIMITED BY SIZE INTO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE VD-ID TO WS-H-ACCT
           EXEC SQL
               SELECT A.CLIENT_ID, COALESCE(A.ACCT_TYPE, ' '),
                      COALESCE(A.STATUS, ' '),
                      COALESCE(C.RISK_RATING, ' '),
                      COALESCE(C.CIP_STATUS, ' ')
                 INTO :WS-H-CLIENT, :WS-H-TYPE, :WS-H-STATUS,
                      :WS-H-RATING, :WS-H-CIP
                 FROM WCL_CLI.CLI_ACCOUNT A
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = A.CLIENT_ID
                WHERE A.ACCOUNT_NO = TRIM(:WS-H-ACCT)
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'ACCOUNT ' VD-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   GOBACK
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   GOBACK
           END-EVALUATE
      *> RULE CLI-BR-030 ACTIVE RESTRICTIONS (EFFECTIVE TODAY)
           EXEC SQL
               SELECT COALESCE(STRING_AGG(TRIM(CODE), ' '
                               ORDER BY CODE), ' ')
                 INTO :WS-H-RSTS
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE ACCOUNT_NO = TRIM(:WS-H-ACCT)
                  AND (EFF_FROM IS NULL OR EFF_FROM <= CURRENT_DATE)
                  AND (EFF_TO IS NULL OR EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               GOBACK
           END-IF
           MOVE WS-H-CLIENT TO P-CLIENT-ID
           MOVE WS-H-TYPE   TO P-ACCT-TYPE
           MOVE WS-H-STATUS TO P-STATUS
           MOVE WS-H-RATING TO P-AML-RATING
           MOVE WS-H-CIP    TO P-CIP-STATUS
           MOVE WS-H-RSTS   TO P-RESTRICTIONS
           PERFORM 2000-BLOCKS
           STRING 'ACCOUNT ' VD-ID '-' P-CHECK-DIGIT ' ' P-STATUS
                  ' BUY-BLOCKED ' P-BUY-BLOCKED
                  ' SELL-BLOCKED ' P-SELL-BLOCKED
               DELIMITED BY SIZE INTO P-RESULT-MSG
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
      *> RULE CLI-BR-030 BLOCKED FUNCTIONS PER RESTRICTION CODE
      *> RULE CLI-BR-031 ONLY AN OPEN ACCOUNT TRADES
       2000-BLOCKS.
           IF P-STATUS NOT = 'OPEN'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO P-BUY-BLOCKED P-SELL-BLOCKED
           MOVE 0 TO WS-CNT
           INSPECT WS-H-RSTS TALLYING WS-CNT FOR ALL 'RST-OFAC'
                                                ALL 'RST-LEGL'
                                                ALL 'RST-ESCH'
           IF WS-CNT > 0
               MOVE 'Y' TO P-BUY-BLOCKED P-SELL-BLOCKED
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-CNT
           INSPECT WS-H-RSTS TALLYING WS-CNT FOR ALL 'RST-KYC'
                                                ALL 'RST-DECD'
                                                ALL 'RST-CIP'
           IF WS-CNT > 0
               MOVE 'Y' TO P-BUY-BLOCKED
           END-IF.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
