      *================================================================*
      * CLISP002 - OPEN ACCOUNT STORED PROCEDURE                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT ONBOARDING SERVICE (GS-10), AFTER CLISP001.     *
      * VALIDATIONS IN SRS ORDER (CLI VOLUME SECTION 8):                *
      *   1 CLIENT EXISTS, NOT CLOSED, CIP VERIFIED OR STILL PENDING   *
      *   2 CLI-BR-005 MARGIN (AGREEMENT, NON-IRA, LNW >= 25,000, RISK *
      *     TOLERANCE >= 3) / CLI-BR-006 ADVISORY (FEE SCHEDULE KNOWN, *
      *     ADVISOR SERIES 65/66)                                       *
      *   3 PRIMARY ADVISOR ACTIVE IN ADV (ADVSP005 STAND-IN: READS    *
      *     WCL_ADV.ADV_ADVISOR)                                        *
      *   4 FEE SCHEDULE VALID (FEESP002 STAND-IN: WCL_FEE.FEE_SCHEDULE)
      *   5 RESTRICTIONS: A CLIENT FROZEN BY RST-OFAC GETS NO ACCOUNT   *
      * THEN ASSIGNS AC + 8 DIGITS (PG SEQUENCE, RANGE 50000001+ SO IT *
      * NEVER MEETS THE BATCH SEQCTL RANGE), THE VERIFICATION DIGIT    *
      * (CLIU1020) AND STATUS OPEN, OR PENDING WITH RST-CIP FOR 30     *
      * DAYS WHEN CIP IS NOT YET VERIFIED.                              *
      * IDEMPOTENT (WC-SP-004): THE SAME REQUEST ID RETURNS THE LOGGED *
      * RESULT (CLI_SP_REQUEST_LOG), ACCEPTED OR REJECTED.             *
      * RESULT : 0000 OK; 1005/1006/1020/1021/1031/1404/1000 BUSINESS  *
      *          REJECT WITH THE RULE ID FIRST IN THE MESSAGE; 8XXX    *
      * RULES  : CLI-BR-001, CLI-BR-005, CLI-BR-006, CLI-BR-020,        *
      *          CLI-BR-021, CLI-BR-031, WC-SP-002, WC-SP-004           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP002.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY CLICVDLK.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-SP                      PIC X(8) VALUE 'CLISP002'.
       01  WS-H-CLIENT                  PIC X(20).
       01  WS-H-ACCT                    PIC X(20).
       01  WS-H-CODE                    PIC X(40).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-CIP                     PIC X(40).
       01  WS-H-CSTATUS                 PIC X(40).
       01  WS-H-RISK                    PIC S9(9) COMP-5.
       01  WS-H-LNW                     PIC S9(13)V99 COMP-3.
       01  WS-H-ADV                     PIC X(20).
       01  WS-H-ASTATUS                 PIC X(40).
       01  WS-H-REGS                    PIC X(40).
       01  WS-H-BRANCH                  PIC X(40).
       01  WS-H-FEE                     PIC X(20).
       01  WS-H-TYPE                    PIC X(2).
       01  WS-H-LOT                     PIC X(4).
       01  WS-H-MARGIN                  PIC X(8).
       01  WS-H-CHECK                   PIC X(1).
       01  WS-H-STATUS                  PIC X(8).
       01  WS-H-JSON                    PIC X(500).
       01  WS-H-SEQ                     PIC 9(9).
       01  WS-H-CNT                     PIC S9(9) COMP-5.
       01  WS-H-RSTID                   PIC X(20).
       01  WS-CNT                       PIC S9(4) COMP.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-CLIENT-ID                  PIC X(10).
       01  P-ACCT-TYPE                  PIC X(2).
       01  P-ADVISOR-ID                 PIC X(8).
       01  P-FEE-SCHEDULE-ID            PIC X(8).
       01  P-LOT-METHOD                 PIC X(4).
       01  P-MARGIN-AGREEMENT           PIC X(8).
       01  P-REQUEST-JSON               PIC X(500).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-ACCT-CHECK                 PIC X(1).
       01  P-STATUS                     PIC X(8).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-CLIENT-ID P-ACCT-TYPE
               P-ADVISOR-ID P-FEE-SCHEDULE-ID P-LOT-METHOD
               P-MARGIN-AGREEMENT P-REQUEST-JSON P-ACCOUNT-NO
               P-ACCT-CHECK P-STATUS P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-ACCOUNT-NO P-ACCT-CHECK P-STATUS
                          P-RESULT-MSG
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT, NO 2ND ACCOUNT
           EXEC SQL
               SELECT COALESCE(ACCOUNT_NO, ' '), RESULT_CODE,
                      COALESCE(RESULT_MSG, ' ')
                 INTO :WS-H-ACCT, :WS-H-CODE, :WS-H-MSG
                 FROM WCL_CLI.CLI_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-ACCT TO P-ACCOUNT-NO
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               IF P-ACCOUNT-NO NOT = SPACES
                   PERFORM 1500-REPLAY-ACCOUNT
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-CLIENT
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-TYPE-RULES
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-ADVISOR
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 5000-RESTRICTIONS
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 6000-INSERT-ACCOUNT
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7000-LOG-REQUEST
           END-IF
           GOBACK.
       1500-REPLAY-ACCOUNT.
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           EXEC SQL
               SELECT COALESCE(ACCT_CHECK, ' '), COALESCE(STATUS, ' ')
                 INTO :WS-H-CHECK, :WS-H-STATUS
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CHECK  TO P-ACCT-CHECK
               MOVE WS-H-STATUS TO P-STATUS
           END-IF.
      *> RULE CLI-BR-020 CIP VERIFIED, OR PENDING (RESTRICTED) UNTIL
      *> VERIFIED; REJECTED / CLOSED CLIENTS GET NO ACCOUNT
       2000-CLIENT.
           MOVE P-CLIENT-ID TO WS-H-CLIENT
           EXEC SQL
               SELECT COALESCE(C.CIP_STATUS, ' '),
                      COALESCE(C.STATUS, ' '),
                      COALESCE(P.RISK_TOLERANCE, 0),
                      COALESCE(P.LIQUID_NET_WORTH, 0)
                 INTO :WS-H-CIP, :WS-H-CSTATUS, :WS-H-RISK, :WS-H-LNW
                 FROM WCL_CLI.CLI_CLIENT C
                 LEFT JOIN WCL_CLI.CLI_INVEST_PROFILE P
                   ON P.INVEST_PROFILE_ID = C.CLIENT_ID
                WHERE C.CLIENT_ID = TRIM(:WS-H-CLIENT)
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLI-BR-001 CLIENT ' P-CLIENT-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
               WHEN WS-H-CSTATUS = 'CLOSED'
                   MOVE '1031' TO P-RESULT-CODE
                   MOVE 'CLI-BR-031 CLIENT CLOSED' TO P-RESULT-MSG
               WHEN WS-H-CIP = 'REJ'
                   MOVE '1020' TO P-RESULT-CODE
                   MOVE 'CLI-BR-020 CIP REJECTED' TO P-RESULT-MSG
               WHEN WS-H-CIP NOT = 'VER' AND NOT = 'PEND'
                    AND NOT = 'DOC'
                   MOVE '1020' TO P-RESULT-CODE
                   MOVE 'CLI-BR-020 CIP NOT STARTED' TO P-RESULT-MSG
           END-EVALUATE.
       3000-TYPE-RULES.
           MOVE P-ACCT-TYPE TO WS-H-TYPE
           EVALUATE TRUE
               WHEN P-ACCT-TYPE = 'MG'
                   PERFORM 3100-MARGIN
               WHEN P-ACCT-TYPE = 'IR'
                   IF P-MARGIN-AGREEMENT NOT = SPACES
                       MOVE '1005' TO P-RESULT-CODE
                       MOVE 'CLI-BR-005 IRA CANNOT CARRY MARGIN (REG T)'
                         TO P-RESULT-MSG
                   END-IF
               WHEN P-ACCT-TYPE = 'AD'
                   PERFORM 3200-ADVISORY
               WHEN P-ACCT-TYPE = 'CA'
                   CONTINUE
               WHEN OTHER
                   MOVE '1000' TO P-RESULT-CODE
                   MOVE 'CLI-BR-002 ACCOUNT TYPE MUST BE CA, MG, IR, AD'
                     TO P-RESULT-MSG
           END-EVALUATE.
      *> RULE CLI-BR-005 MARGIN: AGREEMENT, LNW >= 25,000, RISK >= 3
       3100-MARGIN.
           EVALUATE TRUE
               WHEN P-MARGIN-AGREEMENT = SPACES
                   MOVE '1005' TO P-RESULT-CODE
                   MOVE 'CLI-BR-005 MARGIN AGREEMENT NOT SIGNED'
                     TO P-RESULT-MSG
               WHEN WS-H-LNW < 25000
                   MOVE '1005' TO P-RESULT-CODE
                   MOVE 'CLI-BR-005 LIQUID NET WORTH BELOW 25000'
                     TO P-RESULT-MSG
               WHEN WS-H-RISK < 3
                   MOVE '1005' TO P-RESULT-CODE
                   MOVE 'CLI-BR-005 RISK TOLERANCE BELOW 3'
                     TO P-RESULT-MSG
               WHEN OTHER
                   MOVE P-MARGIN-AGREEMENT TO WS-H-MARGIN
           END-EVALUATE.
      *> RULE CLI-BR-006 ADVISORY: FEE SCHEDULE KNOWN TO FEE
       3200-ADVISORY.
           MOVE P-FEE-SCHEDULE-ID TO WS-H-FEE
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_FEE.FEE_SCHEDULE
                WHERE SCHEDULE_ID = TRIM(:WS-H-FEE)
                  AND (EFF_TO IS NULL OR EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1006' TO P-RESULT-CODE
               STRING 'CLI-BR-006 FEE SCHEDULE ' P-FEE-SCHEDULE-ID
                      ' NOT FOUND' DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
      *> RULE CLI-BR-006 PRIMARY ADVISOR ACTIVE (65/66 FOR ADVISORY)
       4000-ADVISOR.
           MOVE P-ADVISOR-ID TO WS-H-ADV
           EXEC SQL
               SELECT COALESCE(STATUS, ' '),
                      COALESCE(REGISTRATIONS, ' '),
                      COALESCE(BRANCH, ' ')
                 INTO :WS-H-ASTATUS, :WS-H-REGS, :WS-H-BRANCH
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
           END-EXEC
           IF SQLCODE = 100 OR (SQLCODE = 0 AND
                                WS-H-ASTATUS NOT = 'ACTIVE')
               MOVE '1006' TO P-RESULT-CODE
               STRING 'CLI-BR-006 ADVISOR ' P-ADVISOR-ID
                      ' NOT ACTIVE IN ADV' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF P-ACCT-TYPE = 'AD'
               MOVE 0 TO WS-CNT
               INSPECT WS-H-REGS TALLYING WS-CNT FOR ALL 'S65'
                                                    ALL 'S66'
               IF WS-CNT = 0
                   MOVE '1006' TO P-RESULT-CODE
                   MOVE 'CLI-BR-006 ADVISOR LACKS SERIES 65/66'
                     TO P-RESULT-MSG
               END-IF
           END-IF.
      *> RULE CLI-BR-021 A CLIENT FROZEN BY A WATCH-LIST TRUE MATCH
       5000-RESTRICTIONS.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_RESTRICTION R
                 JOIN WCL_CLI.CLI_ACCOUNT A
                   ON A.ACCOUNT_NO = R.ACCOUNT_NO
                WHERE A.CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND R.CODE = 'RST-OFAC'
                  AND (R.EFF_TO IS NULL OR R.EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1021' TO P-RESULT-CODE
               MOVE 'CLI-BR-021 CLIENT BLOCKED - WATCH LIST TRUE MATCH'
                 TO P-RESULT-MSG
           END-IF.
      *> RULE CLI-BR-001 AC + 8 DIGITS AND THE LUHN VERIFICATION DIGIT
       6000-INSERT-ACCOUNT.
           EXEC SQL
               SELECT NEXTVAL('wcl_cli.cli_account_seq') INTO :WS-H-SEQ
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-H-ACCT
           STRING 'AC' WS-H-SEQ(2:8) DELIMITED BY SIZE INTO WS-H-ACCT
           MOVE WS-H-ACCT TO VD-ID
           CALL 'CLIU1020' USING CLI-VD-PARMS CLI-JW-PARMS
           MOVE VD-CHECK-DIGIT TO WS-H-CHECK
           IF WS-H-CIP = 'VER'
               MOVE 'OPEN' TO WS-H-STATUS
           ELSE
               MOVE 'PENDING' TO WS-H-STATUS
           END-IF
           MOVE P-LOT-METHOD TO WS-H-LOT
           IF WS-H-LOT = SPACES
               MOVE 'FIFO' TO WS-H-LOT
           END-IF
           IF P-ACCT-TYPE NOT = 'MG'
               MOVE SPACES TO WS-H-MARGIN
           END-IF
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_ACCOUNT
                   (ACCOUNT_NO, CLIENT_ID, ACCT_TYPE, OPEN_DATE,
                    STATUS, LOT_METHOD, SWEEP_FLAG, PRIMARY_ADVISOR_ID,
                    BRANCH, MARGIN_AGREEMENT_DATE, ACCT_CHECK,
                    FEE_SCHEDULE_ID)
               VALUES (:WS-H-ACCT, TRIM(:WS-H-CLIENT), :WS-H-TYPE,
                    CURRENT_DATE, :WS-H-STATUS, :WS-H-LOT, 'Y',
                    TRIM(:WS-H-ADV), TRIM(:WS-H-BRANCH),
                    TO_DATE(NULLIF(TRIM(:WS-H-MARGIN), ''),
                            'YYYYMMDD'),
                    :WS-H-CHECK,
                    NULLIF(TRIM(:WS-H-FEE), ''))
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *> RULE CLI-BR-020 UNVERIFIED CIP: RST-CIP FOR UP TO 30 DAYS
           IF WS-H-STATUS = 'PENDING'
               STRING WS-H-ACCT(1:10) 'RST-CIP' DELIMITED BY SIZE
                   INTO WS-H-RSTID
               EXEC SQL
                   INSERT INTO WCL_CLI.CLI_RESTRICTION
                       (RESTRICTION_ID, ACCOUNT_NO, CODE, REASON,
                        EFF_FROM, EFF_TO)
                   VALUES (:WS-H-RSTID, :WS-H-ACCT, 'RST-CIP',
                        'CIP NOT VERIFIED', CURRENT_DATE,
                        CURRENT_DATE + 30)
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
           END-IF
           MOVE WS-H-ACCT   TO P-ACCOUNT-NO
           MOVE WS-H-CHECK  TO P-ACCT-CHECK
           MOVE WS-H-STATUS TO P-STATUS
           STRING 'ACCOUNT ' WS-H-ACCT(1:10) '-' WS-H-CHECK
                  ' OPENED STATUS ' WS-H-STATUS
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       7000-LOG-REQUEST.
           MOVE P-ACCOUNT-NO  TO WS-H-ACCT
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG  TO WS-H-MSG
           MOVE P-REQUEST-JSON TO WS-H-JSON
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, REQUEST_JSON, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP,
                    NULLIF(TRIM(:WS-H-ACCT), ''), TRIM(:WS-H-CODE),
                    TRIM(:WS-H-MSG), TRIM(:WS-H-JSON),
                    CURRENT_TIMESTAMP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *    LOCAL ONLY: THE BRIDGE RUNS THE MODULE ON ITS OWN CONNECTION,
      *    SO IT COMMITS HERE. ON DB2 THE CALLER OWNS THE COMMIT
      *    (COMMIT ON RETURN NO, WC-SP-003).
           EXEC SQL COMMIT END-EXEC.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
