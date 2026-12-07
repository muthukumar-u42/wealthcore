      *================================================================*
      * CLISP009 - ACCOUNT RESTRICTION ADD / REMOVE (CL04)             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT SERVICING (JAVA) AFTER ITS CL04 MAKER-CHECKER  *
      *          APPROVAL; THE APPROVER IS PASSED AS THE USER.         *
      * IN  : REQUEST ID, ACCOUNT, ACTION A ADD / R REMOVE, CODE,      *
      *       REASON (REQUIRED ON ADD), END DATE (BLANK = OPEN-ENDED), *
      *       USER.                                                    *
      * OUT : RESTRICTION ID (ACCOUNT + CODE), ACTIVE CODES AFTER THE  *
      *       CHANGE (AS ORDSP001 / CLISP006 SEE THEM).                *
      * CLI-BR-030 CODES: RST-OFAC, RST-LEGL (COURT ORDER), RST-FRZE,  *
      * RST-DECD (DECEASED), RST-ESCH (ESCHEAT HOLD) ARE MAINTAINED    *
      * HERE. RST-CIP (CIP FLOW, CLI-BR-020), RST-KYC (PERIODIC REVIEW *
      * CLI-BR-023, LIFTED BY CLISP005), RST-90D AND RST-PDT (SET BY   *
      * RSK) ARE SYSTEM-OWNED AND REFUSED. AN ACCOUNT HOLDS AT MOST 5  *
      * ACTIVE RESTRICTIONS (AC-RST OCCURS 5 ON CLIACCT). A CLOSED     *
      * ACCOUNT IS NOT MAINTAINED (CLI-BR-031).                        *
      * REMOVE ENDS THE ROW YESTERDAY (EFF_TO), KEEPING THE HISTORY;   *
      * RE-ADDING A CODE REOPENS ITS ROW.                              *
      * IDEMPOTENT ON THE REQUEST ID (CLI_SP_REQUEST_LOG, WC-SP-004).  *
      * RESULT : 0000 DONE; 1001 BAD INPUT; 1030 SYSTEM-OWNED CODE;    *
      *          1031 ACCOUNT CLOSED; 1404 ACCOUNT / ACTIVE CODE NOT   *
      *          FOUND; 1409 ALREADY ACTIVE / 5 SLOTS USED; 8XXX.      *
      * RULES  : CLI-BR-030, CLI-BR-031, WC-SP-002, WC-SP-004          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP009.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-CODE-RST                PIC X(8).
       01  WS-H-RST-ID                  PIC X(20).
       01  WS-H-REASON                  PIC X(120).
       01  WS-H-USER                    PIC X(8).
       01  WS-H-EFF-TO                  PIC X(10).
       01  WS-H-TODAY                   PIC X(10).
       01  WS-H-TODAY8                  PIC X(8).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-CODES                   PIC X(200).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'CLISP009'.
       01  WS-E-CNT                     PIC 9.
      *    CLI-BR-030 CODE TABLE: M = MAINTAINED HERE, S = SYSTEM-OWNED
       01  WS-CODE-TABLE.
           05  FILLER  PIC X(9) VALUE 'RST-OFACM'.
           05  FILLER  PIC X(9) VALUE 'RST-LEGLM'.
           05  FILLER  PIC X(9) VALUE 'RST-FRZEM'.
           05  FILLER  PIC X(9) VALUE 'RST-DECDM'.
           05  FILLER  PIC X(9) VALUE 'RST-ESCHM'.
           05  FILLER  PIC X(9) VALUE 'RST-CIP S'.
           05  FILLER  PIC X(9) VALUE 'RST-KYC S'.
           05  FILLER  PIC X(9) VALUE 'RST-90D S'.
           05  FILLER  PIC X(9) VALUE 'RST-PDT S'.
       01  WS-CODES REDEFINES WS-CODE-TABLE.
           05  WS-CD OCCURS 9 TIMES.
               10  WS-CD-CODE           PIC X(8).
               10  WS-CD-OWNER          PIC X(1).
       01  WS-I                         PIC 9(2).
       01  WS-OWNER                     PIC X(1).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-ACTION                     PIC X(1).
       01  P-RST-CODE                   PIC X(8).
       01  P-REASON                     PIC X(120).
       01  P-EFF-TO                     PIC X(8).
       01  P-USER                       PIC X(8).
       01  P-RESTRICTION-ID             PIC X(20).
       01  P-ACTIVE-CODES               PIC X(60).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-ACTION
               P-RST-CODE P-REASON P-EFF-TO P-USER P-RESTRICTION-ID
               P-ACTIVE-CODES P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-RESTRICTION-ID P-ACTIVE-CODES
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           EXEC SQL
               SELECT CAST(CURRENT_DATE AS CHAR(10)) INTO :WS-H-TODAY
           END-EXEC
           STRING WS-H-TODAY(1:4) WS-H-TODAY(6:2) WS-H-TODAY(9:2)
               DELIMITED BY SIZE INTO WS-H-TODAY8
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG
                 INTO :WS-H-CODE, :WS-H-MSG
                 FROM WCL_CLI.CLI_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               PERFORM 5000-ACTIVE-CODES
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2500-ACCOUNT
           END-IF
           IF P-RESULT-CODE = '0000'
               IF P-ACTION = 'A'
                   PERFORM 3000-ADD
               ELSE
                   PERFORM 3500-REMOVE
               END-IF
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 5000-ACTIVE-CODES
               PERFORM 4000-LOG-REQUEST
           END-IF
           GOBACK.
       2000-VALIDATE.
           MOVE SPACE TO WS-OWNER
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 9
               IF WS-CD-CODE(WS-I) = P-RST-CODE
                   MOVE WS-CD-OWNER(WS-I) TO WS-OWNER
               END-IF
           END-PERFORM
           EVALUATE TRUE
               WHEN P-ACCOUNT-NO = SPACES
                   MOVE 'CLISP009 ACCOUNT IS REQUIRED' TO P-RESULT-MSG
               WHEN P-ACTION NOT = 'A' AND P-ACTION NOT = 'R'
                   MOVE 'CLISP009 ACTION MUST BE A OR R'
                     TO P-RESULT-MSG
               WHEN WS-OWNER = SPACE
                   STRING 'CLI-BR-030 UNKNOWN RESTRICTION CODE '
                          P-RST-CODE DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               WHEN P-USER = SPACES
                   MOVE 'CLISP009 USER IS REQUIRED' TO P-RESULT-MSG
               WHEN P-ACTION = 'A' AND P-REASON = SPACES
                   MOVE 'CLISP009 A RESTRICTION NEEDS A REASON'
                     TO P-RESULT-MSG
               WHEN P-ACTION = 'A' AND P-EFF-TO NOT = SPACES
                    AND (P-EFF-TO IS NOT NUMERIC
                         OR P-EFF-TO < WS-H-TODAY8)
                   MOVE 'CLISP009 END DATE MUST BE YYYYMMDD, NOT PAST'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
               EXIT PARAGRAPH
           END-IF
      *> RULE CLI-BR-030 SYSTEM-OWNED CODES ARE SET / LIFTED BY THEIR
      *> OWNING PROCESS, NOT BY MANUAL MAINTENANCE
           IF WS-OWNER = 'S'
               MOVE '1030' TO P-RESULT-CODE
               EVALUATE P-RST-CODE
                   WHEN 'RST-CIP '
                       STRING 'CLI-BR-030 RST-CIP IS SET AND LIFTED BY'
                              ' THE CIP PROCESS (CLI-BR-020)'
                           DELIMITED BY SIZE INTO P-RESULT-MSG
                   WHEN 'RST-KYC '
                       STRING 'CLI-BR-030 RST-KYC IS SET BY PERIODIC'
                              ' REVIEW (CLI-BR-023), LIFTED BY CLISP005'
                           DELIMITED BY SIZE INTO P-RESULT-MSG
                   WHEN OTHER
                       STRING 'CLI-BR-030 ' FUNCTION TRIM(P-RST-CODE)
                              ' IS SET BY RSK ONLY'
                           DELIMITED BY SIZE INTO P-RESULT-MSG
               END-EVALUATE
           END-IF.
       2500-ACCOUNT.
           EXEC SQL
               SELECT COALESCE(STATUS, ' ') INTO :WS-H-STATUS
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLISP009 ACCOUNT ' P-ACCOUNT-NO ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
      *> RULE CLI-BR-031 A CLOSED ACCOUNT IS NOT MAINTAINED
           IF WS-H-STATUS = 'CLOSED'
               MOVE '1031' TO P-RESULT-CODE
               STRING 'CLI-BR-031 ACCOUNT ' P-ACCOUNT-NO ' IS CLOSED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-H-RST-ID
           STRING FUNCTION TRIM(P-ACCOUNT-NO)
                  FUNCTION TRIM(P-RST-CODE)
               DELIMITED BY SIZE INTO WS-H-RST-ID
           MOVE P-RST-CODE TO WS-H-CODE-RST.
       3000-ADD.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND TRIM(CODE) = TRIM(:WS-H-CODE-RST)
                  AND (EFF_TO IS NULL OR EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CLISP009 ' P-RST-CODE ' IS ALREADY ACTIVE ON '
                      P-ACCOUNT-NO DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND (EFF_TO IS NULL OR EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *> RULE CLI-BR-030 AT MOST 5 ACTIVE RESTRICTIONS (AC-RST SLOTS)
           IF WS-H-CNT >= 5
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CLI-BR-030 ACCOUNT ' P-ACCOUNT-NO
                      ' ALREADY HOLDS 5 ACTIVE RESTRICTIONS'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-EFF-TO = SPACES
               MOVE '9999-12-31' TO WS-H-EFF-TO
           ELSE
               STRING P-EFF-TO(1:4) '-' P-EFF-TO(5:2) '-'
                      P-EFF-TO(7:2) DELIMITED BY SIZE
                   INTO WS-H-EFF-TO
           END-IF
           MOVE SPACES TO WS-H-REASON
           STRING FUNCTION TRIM(P-REASON) ' (BY '
                  FUNCTION TRIM(P-USER) ')'
               DELIMITED BY SIZE INTO WS-H-REASON
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_RESTRICTION
                   (RESTRICTION_ID, ACCOUNT_NO, CODE, REASON,
                    EFF_FROM, EFF_TO)
               VALUES (:WS-H-RST-ID, :WS-H-ACCT, :WS-H-CODE-RST,
                    TRIM(:WS-H-REASON), CURRENT_DATE,
                    CAST(:WS-H-EFF-TO AS DATE))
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
           MOVE WS-H-RST-ID TO P-RESTRICTION-ID
           STRING P-RST-CODE ' ADDED TO ' P-ACCOUNT-NO ' UNTIL '
                  WS-H-EFF-TO DELIMITED BY SIZE
               INTO P-RESULT-MSG.
       3500-REMOVE.
           MOVE P-USER TO WS-H-USER
           EXEC SQL
               UPDATE WCL_CLI.CLI_RESTRICTION
                  SET EFF_TO = CURRENT_DATE - 1,
                      REASON = LEFT(COALESCE(REASON, '') || ' / LIFTED'
                               || ' BY ' || TRIM(:WS-H-USER), 120),
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND TRIM(CODE) = TRIM(:WS-H-CODE-RST)
                  AND (EFF_TO IS NULL OR EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'CLISP009 ' P-RST-CODE ' IS NOT ACTIVE ON '
                      P-ACCOUNT-NO DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-RST-ID TO P-RESTRICTION-ID
           STRING P-RST-CODE ' LIFTED ON ' P-ACCOUNT-NO ' BY '
                  P-USER DELIMITED BY SIZE
               INTO P-RESULT-MSG.
       5000-ACTIVE-CODES.
           EXEC SQL
               SELECT WCL_CLI.CLI_RST_CODES(:WS-H-ACCT, :WS-H-TODAY8)
                 INTO :WS-H-CODES
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODES TO P-ACTIVE-CODES
           END-IF.
       4000-LOG-REQUEST.
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP, :WS-H-ACCT,
                    :WS-H-CODE, :WS-H-MSG, CURRENT_TIMESTAMP)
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
