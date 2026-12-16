      *================================================================*
      * CLISP004 - ADD SSI (STANDING SETTLEMENT INSTRUCTION, CL05)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT SERVICING (JAVA) AFTER THE CL05 MAKER-CHECKER  *
      *          APPROVAL AND THE CALL-BACK VERIFICATION.              *
      * IN  : REQUEST ID, SCOPE A ACCOUNT-SPECIFIC / C CLIENT DEFAULT, *
      *       ACCOUNT (SCOPE A) OR CLIENT (SCOPE C), ASSET CLASS EQ /  *
      *       FI / OPT / MF / ALL, METHOD DTC / DVP / FED / WIRE, DTC  *
      *       PARTICIPANT (4 DIGITS; REQUIRED FOR DTC / DVP), AGENT    *
      *       BANK ID (BIC 8 OR 11, OR ABA 9 DIGITS), AGENT ACCOUNT,   *
      *       BENEFICIARY NAME, MAKER, CHECKER, CALL-BACK Y.           *
      * OUT : SSI ID (12 CHARACTERS, AS AC-SSI-ID / TR-SSI-ID), THE    *
      *       SSI ID IT REPLACED (BLANK WHEN NONE), ACCOUNT AND CLIENT.*
      * THE SSI IS STORED IN CLI_SSI (PAYLOAD JSON). CLI_SSI IS        *
      * "SHAPE PENDING" IN THE SRS; THE PAYLOAD KEYS ARE DEFINED HERE:*
      * scope, account_no, client_id, asset_class, method, dtc_part,  *
      * agent_id, agent_account, beneficiary, status, eff_from,       *
      * eff_to, maker, checker, callback, request_id.                  *
      * SSI ID: SIA + 8 ACCOUNT DIGITS + CLASS LETTER (A/E/F/O/M) FOR  *
      * AN ACCOUNT, SIC + 8 CLIENT DIGITS + CLASS LETTER FOR A CLIENT.*
      * CONTROLS: MAKER AND CHECKER ARE REQUIRED AND MUST DIFFER      *
      * (06-SECURITY CONTROL 5, MAKER-CHECKER); CALL-BACK MUST BE Y    *
      * (STL-BR-012 FRAUD CONTROL). A CLOSED ACCOUNT / CLIENT IS NOT   *
      * MAINTAINED (CLI-BR-031); AN ACCOUNT WITH AN ACTIVE RST-OFAC OR *
      * RST-FRZE RESTRICTION GETS NO NEW SSI.                          *
      * ADDING AN SSI FOR A SCOPE AND ASSET CLASS THAT ALREADY HAS AN  *
      * ACTIVE ONE REPLACES IT: THE OLD ROW GETS STATUS REPLACED AND   *
      * EFF_TO = YESTERDAY (HISTORY KEPT), THE NEW ROW IS ACTIVE.      *
      * IDEMPOTENT ON THE REQUEST ID (CLI_SP_REQUEST_LOG, WC-SP-004);  *
      * THE OUTPUTS OF THE FIRST CALL ARE KEPT IN REQUEST_JSON.        *
      * RESULT : 0000 DONE; 1001 BAD INPUT; 1030 MAKER = CHECKER OR    *
      *          CALL-BACK MISSING; 1031 CLOSED; 1032 ACCOUNT          *
      *          RESTRICTED; 1404 ACCOUNT / CLIENT NOT FOUND; 8XXX.    *
      * RULES  : STL-BR-012, CLI-BR-031, WC-SP-002, WC-SP-004          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP004.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-CLIENT                  PIC X(10).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-CLASS                   PIC X(4).
       01  WS-H-CLASS-L                 PIC X(1).
       01  WS-H-METHOD                  PIC X(4).
       01  WS-H-DTC                     PIC X(4).
       01  WS-H-AGENT                   PIC X(11).
       01  WS-H-AGENT-ACCT              PIC X(20).
       01  WS-H-BENE                    PIC X(40).
       01  WS-H-MAKER                   PIC X(8).
       01  WS-H-CHECKER                 PIC X(8).
       01  WS-H-SSI                     PIC X(12).
       01  WS-H-OLD-SSI                 PIC X(12).
       01  WS-H-PAYLOAD                 PIC X(1000).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-JSON                    PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'CLISP004'.
       01  WS-H-TODAY                   PIC X(10).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-I                         PIC 9(2).
       01  WS-LEN                       PIC 9(2).
       01  WS-OK                        PIC X(1).
       01  WS-LETTER                    PIC X(1).
       01  WS-REPLAY.
           05  WS-RP-SSI                PIC X(12).
           05  WS-RP-OLD                PIC X(12).
           05  WS-RP-ACCT               PIC X(10).
           05  WS-RP-CLIENT             PIC X(10).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-SCOPE                      PIC X(1).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-CLIENT-ID                  PIC X(10).
       01  P-ASSET-CLASS                PIC X(4).
       01  P-METHOD                     PIC X(4).
       01  P-DTC-PART                   PIC X(4).
       01  P-AGENT-ID                   PIC X(11).
       01  P-AGENT-ACCOUNT              PIC X(20).
       01  P-BENEFICIARY                PIC X(40).
       01  P-MAKER                      PIC X(8).
       01  P-CHECKER                    PIC X(8).
       01  P-CALLBACK                   PIC X(1).
       01  P-SSI-ID                     PIC X(12).
       01  P-REPLACED-SSI-ID            PIC X(12).
       01  P-OUT-ACCOUNT                PIC X(10).
       01  P-OUT-CLIENT                 PIC X(10).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-SCOPE P-ACCOUNT-NO
               P-CLIENT-ID P-ASSET-CLASS P-METHOD P-DTC-PART
               P-AGENT-ID P-AGENT-ACCOUNT P-BENEFICIARY P-MAKER
               P-CHECKER P-CALLBACK P-SSI-ID P-REPLACED-SSI-ID
               P-OUT-ACCOUNT P-OUT-CLIENT P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-SSI-ID P-REPLACED-SSI-ID
                          P-OUT-ACCOUNT P-OUT-CLIENT
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-NORMALISE
           MOVE P-REQUEST-ID TO WS-H-REQ
           EXEC SQL
               SELECT CAST(CURRENT_DATE AS CHAR(10)) INTO :WS-H-TODAY
           END-EXEC
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT AND OUTPUTS
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG,
                      COALESCE(REQUEST_JSON, ' ')
                 INTO :WS-H-CODE, :WS-H-MSG, :WS-H-JSON
                 FROM WCL_CLI.CLI_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               IF WS-H-JSON NOT = SPACES
                   MOVE WS-H-JSON TO WS-REPLAY
                   MOVE WS-RP-SSI    TO P-SSI-ID
                   MOVE WS-RP-OLD    TO P-REPLACED-SSI-ID
                   MOVE WS-RP-ACCT   TO P-OUT-ACCOUNT
                   MOVE WS-RP-CLIENT TO P-OUT-CLIENT
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2500-OWNER
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-RESTRICTIONS
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-BUILD-ID
               PERFORM 5000-WRITE
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-SCOPE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ACCOUNT-NO REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-CLIENT-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ASSET-CLASS REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-METHOD REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-DTC-PART REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-AGENT-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-AGENT-ACCOUNT REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-BENEFICIARY REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-MAKER REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-CHECKER REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-CALLBACK REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(P-SCOPE) TO P-SCOPE
           MOVE FUNCTION UPPER-CASE(P-ACCOUNT-NO) TO P-ACCOUNT-NO
           MOVE FUNCTION UPPER-CASE(P-CLIENT-ID) TO P-CLIENT-ID
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-ASSET-CLASS))
             TO P-ASSET-CLASS
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-METHOD))
             TO P-METHOD
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-AGENT-ID))
             TO P-AGENT-ID
           MOVE FUNCTION UPPER-CASE(P-CALLBACK) TO P-CALLBACK
           MOVE FUNCTION UPPER-CASE(P-MAKER) TO P-MAKER
           MOVE FUNCTION UPPER-CASE(P-CHECKER) TO P-CHECKER
           MOVE FUNCTION TRIM(P-DTC-PART) TO P-DTC-PART.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-REQUEST-ID = SPACES
                   MOVE 'CLISP004 REQUEST ID IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-SCOPE NOT = 'A' AND P-SCOPE NOT = 'C'
                   STRING 'CLISP004 SCOPE MUST BE A (ACCOUNT) OR C'
                          ' (CLIENT DEFAULT)' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               WHEN P-SCOPE = 'A' AND P-ACCOUNT-NO = SPACES
                   MOVE 'CLISP004 ACCOUNT IS REQUIRED FOR SCOPE A'
                     TO P-RESULT-MSG
               WHEN P-SCOPE = 'C' AND P-CLIENT-ID = SPACES
                   MOVE 'CLISP004 CLIENT IS REQUIRED FOR SCOPE C'
                     TO P-RESULT-MSG
               WHEN P-ASSET-CLASS NOT = 'EQ' AND NOT = 'FI'
                    AND NOT = 'OPT' AND NOT = 'MF' AND NOT = 'ALL'
                   MOVE 'CLISP004 ASSET CLASS MUST BE EQ FI OPT MF ALL'
                     TO P-RESULT-MSG
               WHEN P-METHOD NOT = 'DTC' AND NOT = 'DVP'
                    AND NOT = 'FED' AND NOT = 'WIRE'
                   MOVE 'CLISP004 METHOD MUST BE DTC DVP FED WIRE'
                     TO P-RESULT-MSG
               WHEN P-AGENT-ID = SPACES
                   MOVE 'CLISP004 AGENT BANK ID IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-AGENT-ACCOUNT = SPACES
                   MOVE 'CLISP004 AGENT ACCOUNT IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-BENEFICIARY = SPACES
                   MOVE 'CLISP004 BENEFICIARY NAME IS REQUIRED'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG = SPACES
               PERFORM 2100-CHECK-DTC
           END-IF
           IF P-RESULT-MSG = SPACES
               PERFORM 2200-CHECK-AGENT
           END-IF
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-MAKER))
             TO WS-H-MAKER
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-CHECKER))
             TO WS-H-CHECKER
      *> CONTROL 5 (06-SECURITY): SSI CHANGE IS MAKER-CHECKER, OPS-SUP
           IF WS-H-MAKER = SPACES OR WS-H-CHECKER = SPACES
               MOVE '1030' TO P-RESULT-CODE
               MOVE 'CLISP004 MAKER AND CHECKER ARE REQUIRED'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-MAKER = WS-H-CHECKER
               MOVE '1030' TO P-RESULT-CODE
               STRING 'CLISP004 MAKER AND CHECKER MUST DIFFER ('
                      FUNCTION TRIM(WS-H-MAKER) ')'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
      *> RULE STL-BR-012 CALL-BACK VERIFICATION (FRAUD CONTROL)
           IF P-CALLBACK NOT = 'Y'
               MOVE '1030' TO P-RESULT-CODE
               MOVE 'STL-BR-012 SSI NEEDS CALL-BACK VERIFICATION (Y)'
                 TO P-RESULT-MSG
           END-IF.
       2100-CHECK-DTC.
           IF P-METHOD = 'DTC' OR P-METHOD = 'DVP'
               IF P-DTC-PART = SPACES
                   MOVE 'CLISP004 DTC PARTICIPANT REQUIRED FOR DTC/DVP'
                     TO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF P-DTC-PART NOT = SPACES
               IF P-DTC-PART IS NOT NUMERIC
                   MOVE 'CLISP004 DTC PARTICIPANT MUST BE 4 DIGITS'
                     TO P-RESULT-MSG
               END-IF
           END-IF.
      *> AGENT: ABA ROUTING NUMBER (9 DIGITS) OR BIC (8 OR 11 LETTERS
      *> AND DIGITS, FIRST 6 LETTERS)
       2200-CHECK-AGENT.
           MOVE 0 TO WS-LEN
           INSPECT P-AGENT-ID TALLYING WS-LEN
               FOR CHARACTERS BEFORE INITIAL SPACE
           MOVE 'Y' TO WS-OK
           IF WS-LEN = 9 AND P-AGENT-ID(1:9) IS NUMERIC
               EXIT PARAGRAPH
           END-IF
           IF WS-LEN NOT = 8 AND WS-LEN NOT = 11
               MOVE 'N' TO WS-OK
           ELSE
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEN
                   MOVE P-AGENT-ID(WS-I:1) TO WS-LETTER
                   IF WS-I <= 6
                       IF WS-LETTER < 'A' OR WS-LETTER > 'Z'
                           MOVE 'N' TO WS-OK
                       END-IF
                   ELSE
                       IF NOT ((WS-LETTER >= 'A' AND WS-LETTER <= 'Z')
                           OR (WS-LETTER >= '0' AND WS-LETTER <= '9'))
                           MOVE 'N' TO WS-OK
                       END-IF
                   END-IF
               END-PERFORM
           END-IF
           IF WS-OK = 'N'
               MOVE 'CLISP004 AGENT ID MUST BE AN ABA (9 DIGITS) OR BIC'
                 TO P-RESULT-MSG
           END-IF.
       2500-OWNER.
           MOVE SPACES TO WS-H-ACCT WS-H-CLIENT
           IF P-SCOPE = 'A'
               MOVE P-ACCOUNT-NO TO WS-H-ACCT
               EXEC SQL
                   SELECT COALESCE(CLIENT_ID, ' '),
                          COALESCE(STATUS, ' ')
                     INTO :WS-H-CLIENT, :WS-H-STATUS
                     FROM WCL_CLI.CLI_ACCOUNT
                    WHERE ACCOUNT_NO = TRIM(:WS-H-ACCT)
               END-EXEC
               IF SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLISP004 ACCOUNT ' P-ACCOUNT-NO ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
           ELSE
               MOVE P-CLIENT-ID TO WS-H-CLIENT
               EXEC SQL
                   SELECT COALESCE(STATUS, ' ') INTO :WS-H-STATUS
                     FROM WCL_CLI.CLI_CLIENT
                    WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
               END-EXEC
               IF SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLISP004 CLIENT ' P-CLIENT-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *> RULE CLI-BR-031 A CLOSED ACCOUNT / CLIENT IS NOT MAINTAINED
           IF WS-H-STATUS = 'CLOSED'
               MOVE '1031' TO P-RESULT-CODE
               IF P-SCOPE = 'A'
                   STRING 'CLI-BR-031 ACCT ' P-ACCOUNT-NO ' IS CLOSED'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               ELSE
                   STRING 'CLI-BR-031 CLIENT ' P-CLIENT-ID ' IS CLOSED'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               END-IF
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ACCT   TO P-OUT-ACCOUNT
           MOVE WS-H-CLIENT TO P-OUT-CLIENT.
      *> A FROZEN ACCOUNT (RST-OFAC, RST-FRZE) GETS NO NEW SETTLEMENT
      *> INSTRUCTION; SCOPE C CHECKS EVERY ACCOUNT OF THE CLIENT
       3000-RESTRICTIONS.
           IF P-SCOPE = 'A'
               EXEC SQL
                   SELECT COUNT(*) INTO :WS-H-CNT
                     FROM WCL_CLI.CLI_RESTRICTION
                    WHERE ACCOUNT_NO = TRIM(:WS-H-ACCT)
                      AND TRIM(CODE) IN ('RST-OFAC', 'RST-FRZE')
                      AND (EFF_TO IS NULL OR EFF_TO >= CURRENT_DATE)
               END-EXEC
           ELSE
               EXEC SQL
                   SELECT COUNT(*) INTO :WS-H-CNT
                     FROM WCL_CLI.CLI_RESTRICTION R
                     JOIN WCL_CLI.CLI_ACCOUNT A
                       ON A.ACCOUNT_NO = R.ACCOUNT_NO
                    WHERE A.CLIENT_ID = TRIM(:WS-H-CLIENT)
                      AND TRIM(R.CODE) IN ('RST-OFAC', 'RST-FRZE')
                      AND (R.EFF_TO IS NULL
                           OR R.EFF_TO >= CURRENT_DATE)
               END-EXEC
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1032' TO P-RESULT-CODE
               MOVE 'CLI-BR-030 RST-OFAC / RST-FRZE ACTIVE - NO NEW SSI'
                 TO P-RESULT-MSG
           END-IF.
       4000-BUILD-ID.
           MOVE P-ASSET-CLASS TO WS-H-CLASS
           EVALUATE WS-H-CLASS
               WHEN 'EQ'  MOVE 'E' TO WS-H-CLASS-L
               WHEN 'FI'  MOVE 'F' TO WS-H-CLASS-L
               WHEN 'OPT' MOVE 'O' TO WS-H-CLASS-L
               WHEN 'MF'  MOVE 'M' TO WS-H-CLASS-L
               WHEN OTHER MOVE 'A' TO WS-H-CLASS-L
           END-EVALUATE
           MOVE SPACES TO WS-H-SSI
           IF P-SCOPE = 'A'
               STRING 'SIA' WS-H-ACCT(3:8) WS-H-CLASS-L
                   DELIMITED BY SIZE INTO WS-H-SSI
           ELSE
               STRING 'SIC' WS-H-CLIENT(3:8) WS-H-CLASS-L
                   DELIMITED BY SIZE INTO WS-H-SSI
           END-IF
           MOVE P-METHOD TO WS-H-METHOD
           MOVE P-DTC-PART TO WS-H-DTC
           MOVE P-AGENT-ID TO WS-H-AGENT
           MOVE P-AGENT-ACCOUNT TO WS-H-AGENT-ACCT
           MOVE P-BENEFICIARY TO WS-H-BENE.
       5000-WRITE.
           MOVE SPACES TO WS-H-OLD-SSI
      *> THE ACTIVE SSI OF THE SAME SCOPE, OWNER AND ASSET CLASS
           IF P-SCOPE = 'A'
               EXEC SQL
                   SELECT SSI_ID INTO :WS-H-OLD-SSI
                     FROM WCL_CLI.CLI_SSI
                    WHERE PAYLOAD ->> 'scope' = 'A'
                      AND PAYLOAD ->> 'account_no' = TRIM(:WS-H-ACCT)
                      AND PAYLOAD ->> 'asset_class' = TRIM(:WS-H-CLASS)
                      AND PAYLOAD ->> 'status' = 'ACTIVE'
               END-EXEC
           ELSE
               EXEC SQL
                   SELECT SSI_ID INTO :WS-H-OLD-SSI
                     FROM WCL_CLI.CLI_SSI
                    WHERE PAYLOAD ->> 'scope' = 'C'
                      AND PAYLOAD ->> 'client_id' = TRIM(:WS-H-CLIENT)
                      AND PAYLOAD ->> 'asset_class' = TRIM(:WS-H-CLASS)
                      AND PAYLOAD ->> 'status' = 'ACTIVE'
               END-EXEC
           END-IF
           IF SQLCODE = 100
               MOVE SPACES TO WS-H-OLD-SSI
           ELSE
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF WS-H-OLD-SSI NOT = SPACES
      *> KEEP THE OLD VERSION UNDER A HISTORY KEY (SSI ID + '-' + SEQ)
               EXEC SQL
                   INSERT INTO WCL_CLI.CLI_SSI
                       (SSI_ID, PAYLOAD, UPD_TS, UPD_SEQ)
                   SELECT LEFT(SSI_ID, 12) || '-'
                          || LPAD(CAST(UPD_SEQ AS VARCHAR), 4, '0')
                          || 'H',
                          PAYLOAD || JSONB_BUILD_OBJECT(
                              'status', 'REPLACED',
                              'eff_to', CAST(CURRENT_DATE - 1
                                        AS CHAR(10)),
                              'replaced_by', TRIM(:WS-H-SSI)),
                          CURRENT_TIMESTAMP, 1
                     FROM WCL_CLI.CLI_SSI
                    WHERE SSI_ID = TRIM(:WS-H-OLD-SSI)
                   ON CONFLICT ON CONSTRAINT CLI_SSI_PK
                   DO UPDATE SET PAYLOAD = EXCLUDED.PAYLOAD,
                        UPD_TS = CURRENT_TIMESTAMP,
                        UPD_SEQ = CLI_SSI.UPD_SEQ + 1
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
               MOVE WS-H-OLD-SSI TO P-REPLACED-SSI-ID
           END-IF
           PERFORM 5100-BUILD-PAYLOAD
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SSI
                   (SSI_ID, PAYLOAD, UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-SSI), CAST(:WS-H-PAYLOAD AS JSONB),
                       CURRENT_TIMESTAMP, 1)
               ON CONFLICT ON CONSTRAINT CLI_SSI_PK
               DO UPDATE SET PAYLOAD = EXCLUDED.PAYLOAD,
                    UPD_TS = CURRENT_TIMESTAMP,
                    UPD_SEQ = CLI_SSI.UPD_SEQ + 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-SSI TO P-SSI-ID
           IF WS-H-OLD-SSI = SPACES
               STRING 'SSI ' WS-H-SSI ' ADDED ('
                      FUNCTION TRIM(WS-H-CLASS) ' '
                      FUNCTION TRIM(WS-H-METHOD) ') CHECKED BY '
                      FUNCTION TRIM(WS-H-CHECKER)
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               STRING 'SSI ' WS-H-SSI ' REPLACED '
                      FUNCTION TRIM(WS-H-OLD-SSI) ' ('
                      FUNCTION TRIM(WS-H-CLASS) ' '
                      FUNCTION TRIM(WS-H-METHOD) ')'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       5100-BUILD-PAYLOAD.
           EXEC SQL
               SELECT CAST(JSONB_BUILD_OBJECT(
                   'scope', :P-SCOPE,
                   'account_no', NULLIF(TRIM(:WS-H-ACCT), CHR(32)),
                   'client_id', TRIM(:WS-H-CLIENT),
                   'asset_class', TRIM(:WS-H-CLASS),
                   'method', TRIM(:WS-H-METHOD),
                   'dtc_part', NULLIF(TRIM(:WS-H-DTC), CHR(32)),
                   'agent_id', TRIM(:WS-H-AGENT),
                   'agent_account', TRIM(:WS-H-AGENT-ACCT),
                   'beneficiary', TRIM(:WS-H-BENE),
                   'status', 'ACTIVE',
                   'eff_from', :WS-H-TODAY,
                   'eff_to', NULL,
                   'maker', TRIM(:WS-H-MAKER),
                   'checker', TRIM(:WS-H-CHECKER),
                   'callback', 'Y',
                   'request_id', TRIM(:WS-H-REQ)) AS VARCHAR(1000))
                 INTO :WS-H-PAYLOAD
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF.
       7100-LOG-REQUEST.
           MOVE SPACES TO WS-H-JSON
           IF P-RESULT-CODE = '0000'
               MOVE P-SSI-ID TO WS-RP-SSI
               MOVE P-REPLACED-SSI-ID TO WS-RP-OLD
               MOVE P-OUT-ACCOUNT TO WS-RP-ACCT
               MOVE P-OUT-CLIENT TO WS-RP-CLIENT
               MOVE WS-REPLAY TO WS-H-JSON
           END-IF
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, REQUEST_JSON, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP,
                    COALESCE(NULLIF(TRIM(:WS-H-ACCT), CHR(32)),
                             NULLIF(TRIM(:WS-H-CLIENT), CHR(32))),
                    TRIM(:WS-H-CODE), TRIM(:WS-H-MSG),
                   NULLIF(TRIM(:WS-H-JSON), CHR(32)), CURRENT_TIMESTAMP)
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
