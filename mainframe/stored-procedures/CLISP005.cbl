      *================================================================*
      * CLISP005 - RECORD KYC RESULT (CL06 / COMPLIANCE)               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT ONBOARDING / COMPLIANCE (JAVA). THE ONLINE     *
      *          COUNTERPART OF THE CLIB1100 MAINTENANCE CODES:        *
      *   CV CIP DOCUMENTARY VERIFIED (CLI-BR-020): ONLY WHEN CIP IS   *
      *      DOC OR PEND; CIP -> VER; RST-CIP LIFTED (EFF_TO =         *
      *      YESTERDAY) AND PENDING ACCOUNTS OF THE CLIENT -> OPEN.    *
      *   AD AML WATCH-LIST DECISION (CLI-BR-021): DECISION T / F AND  *
      *      A CMP-AML APPROVER; T TRUE MATCH -> RST-OFAC ON EVERY     *
      *      ACCOUNT OF THE CLIENT (OPEN -> RESTRICTED); F FALSE       *
      *      POSITIVE -> EVENT ONLY.                                   *
      *   ED EDD APPROVED (CLI-BR-022): APPROVER REQUIRED; EVENT ONLY  *
      *      (CLI_CLIENT HAS NO EDD COLUMN IN PG).                     *
      *   KR PERIODIC KYC REVIEW COMPLETED (CLI-BR-023): THE CYCLE     *
      *      RESTARTS - NEXT REVIEW = TODAY + 12 MONTHS (HIGH), 24     *
      *      (MED) OR 36 (LOW); RST-KYC LIFTED ON EVERY ACCOUNT OF THE *
      *      CLIENT ("RST-KYC ... LIFTED BY CLISP005").                *
      * IN  : REQUEST ID, CLIENT, RESULT TYPE, DECISION (AD), APPROVER,*
      *       NOTE.                                                    *
      * OUT : CIP STATUS AFTER THE CALL, NEXT REVIEW DATE (KR), EVENT  *
      *       ID, NUMBER OF RESTRICTIONS LIFTED, NUMBER OF ACCOUNTS    *
      *       CHANGED (OPENED OR RESTRICTED).                          *
      * EVERY RESULT WRITES A CLI_KYC_EVENT ROW (PAYLOAD JSON).        *
      * PG LIMIT: CLI_CLIENT HAS NO WATCH-STATUS COLUMN, SO AN OPEN    *
      * WATCH HIT CANNOT BE CHECKED HERE (CLIB1100 CHECKS IT ON VSAM). *
      * A CLOSED CLIENT IS NOT MAINTAINED (CLI-BR-031).                *
      * IDEMPOTENT ON THE REQUEST ID (CLI_SP_REQUEST_LOG, WC-SP-004);  *
      * THE OUTPUTS OF THE FIRST CALL ARE KEPT IN REQUEST_JSON.        *
      * RESULT : 0000 DONE; 1001 BAD INPUT; 1020 CIP NOT AWAITING      *
      *          DOCUMENTS; 1021 AML DECISION; 1022 EDD APPROVER;      *
      *          1031 CLIENT CLOSED; 1404 CLIENT NOT FOUND; 8XXX.      *
      *          CLI-BR-030, CLI-BR-031, WC-SP-002, WC-SP-004          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP005.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-CLIENT                  PIC X(10).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-CIP                     PIC X(4).
       01  WS-H-RISK                    PIC X(4).
       01  WS-H-TYPE                    PIC X(2).
       01  WS-H-DECISION                PIC X(1).
       01  WS-H-APPROVER                PIC X(8).
       01  WS-H-NOTE                    PIC X(120).
       01  WS-H-CODE-RST                PIC X(8).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-RST-ID                  PIC X(20).
       01  WS-H-NEXT                    PIC X(10).
       01  WS-H-MONTHS                  PIC S9(4) COMP-3.
       01  WS-H-PAYLOAD                 PIC X(1000).
       01  WS-H-EVT                     PIC X(20).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-JSON                    PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'CLISP005'.
       01  WS-H-TODAY                   PIC X(10).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-LIFTED                    PIC S9(9) COMP-3.
       01  WS-CHANGED                   PIC S9(9) COMP-3.
       01  WS-EOF                       PIC X(1).
       01  WS-CACS5-DECLARED            PIC X(1) VALUE 'N'.
       01  WS-ED-CNT                    PIC ZZZ9.
       01  WS-NOW                       PIC X(21).
       01  WS-REPLAY.
           05  WS-RP-CIP                PIC X(4).
           05  WS-RP-NEXT               PIC X(10).
           05  WS-RP-EVT                PIC X(20).
           05  WS-RP-LIFT               PIC X(4).
           05  WS-RP-CHG                PIC X(4).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-CLIENT-ID                  PIC X(10).
       01  P-RESULT-TYPE                PIC X(2).
       01  P-DECISION                   PIC X(1).
       01  P-APPROVER                   PIC X(8).
       01  P-NOTE                       PIC X(120).
       01  P-CIP-STATUS                 PIC X(4).
       01  P-NEXT-REVIEW                PIC X(10).
       01  P-EVENT-ID                   PIC X(20).
       01  P-LIFTED                     PIC X(4).
       01  P-ACCOUNTS-CHANGED           PIC X(4).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-CLIENT-ID P-RESULT-TYPE
               P-DECISION P-APPROVER P-NOTE P-CIP-STATUS
               P-NEXT-REVIEW P-EVENT-ID P-LIFTED P-ACCOUNTS-CHANGED
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-CIP-STATUS P-NEXT-REVIEW
                          P-EVENT-ID P-LIFTED P-ACCOUNTS-CHANGED
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-NORMALISE
           MOVE P-REQUEST-ID TO WS-H-REQ
           MOVE P-CLIENT-ID TO WS-H-CLIENT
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
                   MOVE WS-RP-CIP   TO P-CIP-STATUS
                   MOVE WS-RP-NEXT  TO P-NEXT-REVIEW
                   MOVE WS-RP-EVT   TO P-EVENT-ID
                   MOVE WS-RP-LIFT  TO P-LIFTED
                   MOVE WS-RP-CHG   TO P-ACCOUNTS-CHANGED
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           MOVE 0 TO WS-LIFTED WS-CHANGED
           MOVE SPACES TO WS-H-NEXT
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2500-CLIENT
           END-IF
           IF P-RESULT-CODE = '0000'
               EVALUATE WS-H-TYPE
                   WHEN 'CV' PERFORM 3000-CIP-DOCUMENTARY
                   WHEN 'AD' PERFORM 4000-AML-DECISION
                   WHEN 'ED' PERFORM 5000-EDD-APPROVED
                   WHEN 'KR' PERFORM 6000-KYC-REVIEWED
               END-EVALUATE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 6500-WRITE-EVENT
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 7000-OUTPUTS
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-CLIENT-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-RESULT-TYPE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-DECISION REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-APPROVER REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-NOTE REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(P-CLIENT-ID) TO P-CLIENT-ID
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-RESULT-TYPE))
             TO P-RESULT-TYPE
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-DECISION))
             TO P-DECISION
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-APPROVER))
             TO P-APPROVER
           MOVE P-RESULT-TYPE TO WS-H-TYPE
           MOVE P-DECISION TO WS-H-DECISION
           MOVE P-APPROVER TO WS-H-APPROVER
           MOVE P-NOTE TO WS-H-NOTE.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-REQUEST-ID = SPACES
                   MOVE 'CLISP005 REQUEST ID IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-CLIENT-ID = SPACES
                   MOVE 'CLISP005 CLIENT IS REQUIRED' TO P-RESULT-MSG
               WHEN WS-H-TYPE NOT = 'CV' AND NOT = 'AD'
                    AND NOT = 'ED' AND NOT = 'KR'
                   MOVE 'CLISP005 RESULT TYPE MUST BE CV AD ED KR'
                     TO P-RESULT-MSG
               WHEN WS-H-APPROVER = SPACES
                   MOVE 'CLISP005 APPROVER IS REQUIRED' TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF.
       2500-CLIENT.
           EXEC SQL
               SELECT COALESCE(STATUS, ' '),
                      COALESCE(CIP_STATUS, ' '),
                      COALESCE(RISK_RATING, ' ')
                 INTO :WS-H-STATUS, :WS-H-CIP, :WS-H-RISK
                 FROM WCL_CLI.CLI_CLIENT
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLISP005 CLIENT ' P-CLIENT-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
      *> RULE CLI-BR-031 A CLOSED CLIENT IS NOT MAINTAINED
           IF WS-H-STATUS = 'CLOSED'
               MOVE '1031' TO P-RESULT-CODE
               STRING 'CLI-BR-031 CLIENT ' P-CLIENT-ID ' IS CLOSED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
      *> RULE CLI-BR-020 DOCUMENTARY VERIFICATION COMPLETES CIP
       3000-CIP-DOCUMENTARY.
           IF WS-H-CIP NOT = 'DOC' AND NOT = 'PEND'
               MOVE '1020' TO P-RESULT-CODE
               STRING 'CLI-BR-020 CIP NOT AWAITING DOCUMENTS (CIP '
                      FUNCTION TRIM(WS-H-CIP) ')'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               UPDATE WCL_CLI.CLI_CLIENT
                  SET CIP_STATUS = 'VER',
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE 'VER' TO WS-H-CIP
           MOVE 'RST-CIP' TO WS-H-CODE-RST
           PERFORM 8000-LIFT-RESTRICTION
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND STATUS = 'PENDING'
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-CNT TO WS-CHANGED
           EXEC SQL
               UPDATE WCL_CLI.CLI_ACCOUNT
                  SET STATUS = 'OPEN',
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND STATUS = 'PENDING'
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-LIFTED TO WS-ED-CNT
           STRING 'CLI-BR-020 CIP VERIFIED (DOCUMENTARY) FOR '
                  FUNCTION TRIM(P-CLIENT-ID) ', RST-CIP LIFTED ON '
                  FUNCTION TRIM(WS-ED-CNT) ' ACCOUNT(S)'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
      *> RULE CLI-BR-021 COMPLIANCE DECISION ON A WATCH-LIST HIT
       4000-AML-DECISION.
           IF WS-H-DECISION NOT = 'T' AND NOT = 'F'
               MOVE '1021' TO P-RESULT-CODE
               MOVE 'CLI-BR-021 DECISION MUST BE T OR F' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-DECISION = 'F'
               STRING 'CLI-BR-021 FALSE POSITIVE RECORDED FOR '
                      FUNCTION TRIM(P-CLIENT-ID) ' BY '
                      FUNCTION TRIM(WS-H-APPROVER)
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-EOF
      *> GIXSQL CURSOR-INIT FLAG HAS NO VALUE UNDER -STD=IBM (SEE
      *> ORDSP006): CLEAR IT ON THE FIRST CALL OF THE PROCESS ONLY
           IF WS-CACS5-DECLARED = 'N'
               MOVE SPACE TO GIXSQL-CI-F-CLISP005-CACS5
               MOVE 'Y' TO WS-CACS5-DECLARED
           END-IF
           EXEC SQL DECLARE CACS5 CURSOR FOR
               SELECT ACCOUNT_NO
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND STATUS NOT IN ('CLOSED', 'CLOSING')
                ORDER BY ACCOUNT_NO
           END-EXEC
           EXEC SQL OPEN CACS5 END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL WS-EOF = 'Y' OR P-RESULT-CODE NOT = '0000'
               EXEC SQL FETCH CACS5 INTO :WS-H-ACCT END-EXEC
               EVALUATE TRUE
                   WHEN SQLCODE = 100
                       MOVE 'Y' TO WS-EOF
                   WHEN SQLCODE NOT = 0
                       PERFORM 9000-SQL-ERROR
                   WHEN OTHER
                       PERFORM 4100-FREEZE-ACCOUNT
               END-EVALUATE
           END-PERFORM
      *> NO CLOSE BEFORE COMMIT: A FAILED CLOSE ABORTS THE PG
      *> TRANSACTION (PROGRESS GOTCHAS); THE CURSOR ENDS WITH IT
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-CHANGED TO WS-ED-CNT
           STRING 'CLI-BR-021 TRUE MATCH: ' FUNCTION TRIM(P-CLIENT-ID)
                  ' BLOCKED, RST-OFAC ON '
                  FUNCTION TRIM(WS-ED-CNT) ' ACCOUNT(S)'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       4100-FREEZE-ACCOUNT.
           MOVE SPACES TO WS-H-RST-ID
           STRING FUNCTION TRIM(WS-H-ACCT) 'RST-OFAC'
               DELIMITED BY SIZE INTO WS-H-RST-ID
           MOVE WS-H-APPROVER TO WS-H-CODE
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_RESTRICTION
                   (RESTRICTION_ID, ACCOUNT_NO, CODE, REASON,
                    EFF_FROM, EFF_TO)
               VALUES (:WS-H-RST-ID, TRIM(:WS-H-ACCT), 'RST-OFAC',
                    'CLI-BR-021 TRUE WATCH-LIST MATCH', CURRENT_DATE,
                    DATE '9999-12-31')
               ON CONFLICT ON CONSTRAINT CLI_RESTRICTION_PK
               DO UPDATE SET REASON = EXCLUDED.REASON,
                    EFF_FROM = EXCLUDED.EFF_FROM,
                    EFF_TO = EXCLUDED.EFF_TO,
                    UPD_TS = CURRENT_TIMESTAMP,
                    UPD_SEQ = CLI_RESTRICTION.UPD_SEQ + 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-CHANGED
           EXEC SQL
               UPDATE WCL_CLI.CLI_ACCOUNT
                  SET STATUS = 'RESTRICTED',
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND STATUS = 'OPEN'
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 9000-SQL-ERROR
           END-IF.
      *> RULE CLI-BR-022 HIGH RISK NEEDS EDD APPROVAL (ROLE CMP-AML)
       5000-EDD-APPROVED.
           STRING 'CLI-BR-022 EDD APPROVED FOR '
                  FUNCTION TRIM(P-CLIENT-ID) ' BY '
                  FUNCTION TRIM(WS-H-APPROVER)
               DELIMITED BY SIZE INTO P-RESULT-MSG.
      *> RULE CLI-BR-023 COMPLETED REVIEW RESTARTS THE CYCLE AND LIFTS
      *> RST-KYC
       6000-KYC-REVIEWED.
           EVALUATE FUNCTION TRIM(WS-H-RISK)
               WHEN 'HIGH' MOVE 12 TO WS-H-MONTHS
               WHEN 'MED'  MOVE 24 TO WS-H-MONTHS
               WHEN OTHER  MOVE 36 TO WS-H-MONTHS
           END-EVALUATE
           EXEC SQL
               SELECT CAST(CAST(CURRENT_DATE
                      + CAST(CAST(:WS-H-MONTHS AS VARCHAR) || ' MONTHS'
                            AS INTERVAL) AS DATE) AS CHAR(10))
                 INTO :WS-H-NEXT
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE 'RST-KYC' TO WS-H-CODE-RST
           PERFORM 8000-LIFT-RESTRICTION
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-LIFTED TO WS-ED-CNT
           STRING 'CLI-BR-023 KYC REVIEW COMPLETED FOR '
                  FUNCTION TRIM(P-CLIENT-ID) ', NEXT REVIEW '
                  WS-H-NEXT ', RST-KYC LIFTED ON '
                  FUNCTION TRIM(WS-ED-CNT) ' ACCOUNT(S)'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
      *> LIFT = END THE ACTIVE RESTRICTION YESTERDAY, HISTORY KEPT
       8000-LIFT-RESTRICTION.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_RESTRICTION R
                 JOIN WCL_CLI.CLI_ACCOUNT A
                   ON A.ACCOUNT_NO = R.ACCOUNT_NO
                WHERE A.CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND TRIM(R.CODE) = TRIM(:WS-H-CODE-RST)
                  AND (R.EFF_TO IS NULL OR R.EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-CNT TO WS-LIFTED
           EXEC SQL
               UPDATE WCL_CLI.CLI_RESTRICTION R
                  SET EFF_TO = CURRENT_DATE - 1,
                      REASON = LEFT(COALESCE(R.REASON, '')
                               || ' / LIFTED BY CLISP005', 120),
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = R.UPD_SEQ + 1
                 FROM WCL_CLI.CLI_ACCOUNT A
                WHERE A.ACCOUNT_NO = R.ACCOUNT_NO
                  AND A.CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND TRIM(R.CODE) = TRIM(:WS-H-CODE-RST)
                  AND (R.EFF_TO IS NULL OR R.EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 9000-SQL-ERROR
           END-IF.
       6500-WRITE-EVENT.
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO WS-H-EVT
           STRING 'K5' WS-NOW(3:14) WS-H-REQ(33:4)
               DELIMITED BY SIZE INTO WS-H-EVT
           EXEC SQL
               SELECT CAST(JSONB_BUILD_OBJECT(
                   'client_id', TRIM(:WS-H-CLIENT),
                   'type', 'KYC_RESULT',
                   'source', 'CLISP005',
                   'result_type', TRIM(:WS-H-TYPE),
                   'decision', NULLIF(TRIM(:WS-H-DECISION), CHR(32)),
                   'approver', TRIM(:WS-H-APPROVER),
                   'note', NULLIF(TRIM(:WS-H-NOTE), CHR(32)),
                   'cip_status', TRIM(:WS-H-CIP),
                   'next_review', NULLIF(TRIM(:WS-H-NEXT), CHR(32)),
                   'restrictions_lifted', CAST(:WS-LIFTED AS INTEGER),
                   'accounts_changed', CAST(:WS-CHANGED AS INTEGER),
                   'date', :WS-H-TODAY,
                   'request_id', TRIM(:WS-H-REQ)) AS VARCHAR(1000))
                 INTO :WS-H-PAYLOAD
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_KYC_EVENT
                   (KYC_EVENT_ID, PAYLOAD, UPD_TS, UPD_SEQ)
               VALUES (:WS-H-EVT, CAST(:WS-H-PAYLOAD AS JSONB),
                       CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-EVT TO P-EVENT-ID.
       7000-OUTPUTS.
           MOVE WS-H-CIP  TO P-CIP-STATUS
           MOVE WS-H-NEXT TO P-NEXT-REVIEW
           MOVE WS-LIFTED TO WS-ED-CNT
           MOVE WS-ED-CNT TO P-LIFTED
           INSPECT P-LIFTED REPLACING LEADING SPACE BY '0'
           MOVE WS-CHANGED TO WS-ED-CNT
           MOVE WS-ED-CNT TO P-ACCOUNTS-CHANGED
           INSPECT P-ACCOUNTS-CHANGED REPLACING LEADING SPACE BY '0'.
       7100-LOG-REQUEST.
           MOVE SPACES TO WS-H-JSON
           IF P-RESULT-CODE = '0000'
               MOVE P-CIP-STATUS TO WS-RP-CIP
               MOVE P-NEXT-REVIEW TO WS-RP-NEXT
               MOVE P-EVENT-ID TO WS-RP-EVT
               MOVE P-LIFTED TO WS-RP-LIFT
               MOVE P-ACCOUNTS-CHANGED TO WS-RP-CHG
               MOVE WS-REPLAY TO WS-H-JSON
           END-IF
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, REQUEST_JSON, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP,
                    NULLIF(TRIM(:WS-H-CLIENT), CHR(32)),
                    TRIM(:WS-H-CODE), TRIM(:WS-H-MSG),
                    NULLIF(TRIM(:WS-H-JSON), CHR(32)),
                    CURRENT_TIMESTAMP)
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
