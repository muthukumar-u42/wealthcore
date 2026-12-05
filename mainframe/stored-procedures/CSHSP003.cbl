      *================================================================*
      * CSHSP003 - WIRE REQUEST (MAKER) STORED PROCEDURE               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : MONEY-MOVEMENT REQUEST UI (CLIENT / ADVISOR), CS01.   *
      * IN  : ACCOUNT, AMOUNT, BENEFICIARY + DATE IT WAS ADDED,        *
      *       THIRD-PARTY FLAG + LOA REFERENCE, MAKER USER ID.         *
      * OUT : WIRE ID, STATUS PENDING, CALL-BACK REQUIRED Y/N,         *
      *       NUMBER OF CHECKERS REQUIRED (1/2).                       *
      * ORDER: AMOUNT > 0 (1400) -> ACCOUNT (1404) -> OPEN AND NO      *
      *   RST-CIP/RST-OFAC/RST-LEGL (1423, CSH-BR-030) -> AVAILABLE    *
      *   (1422) -> THIRD PARTY NEEDS LOA (1032, CSH-BR-032).          *
      * CSH-BR-031: CALL-BACK WHEN AMOUNT > 50,000 OR THE BENEFICIARY  *
      *   IS NEWER THAN 10 DAYS (OR UNDATED); 2 CHECKERS > 1,000,000.  *
      * CSH-BR-032: THIRD PARTY + CLIENT AML RATING HIGH -> AML REVIEW *
      *   FLAG (THE CHECKER SEES IT; APPROVAL ITSELF IS CSHSP005).     *
      * IDEMPOTENT (WC-SP-004): THE SAME REQUEST ID RETURNS THE WIRE   *
      * ALREADY CREATED. COMMITS LOCALLY (SP BRIDGE CONNECTION).       *
      * RULES  : CSH-BR-030, CSH-BR-031, CSH-BR-032, WC-SP-002/004     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHSP003.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-ASOF                    PIC X(8).
       01  WS-H-ACCT-STATUS             PIC X(10).
       01  WS-H-ACCT-TYPE               PIC X(2).
       01  WS-H-BUS-DATE                PIC X(10).
       01  WS-H-CASH                    PIC S9(13)V99 COMP-3.
       01  WS-H-SWEEP                   PIC S9(13)V99 COMP-3.
       01  WS-H-MARGIN                  PIC S9(13)V99 COMP-3.
       01  WS-H-SHORT                   PIC S9(13)V99 COMP-3.
       01  WS-H-PEND-CR                 PIC S9(13)V99 COMP-3.
       01  WS-H-PEND-DR                 PIC S9(13)V99 COMP-3.
       01  WS-AVAILABLE                 PIC S9(13)V99 COMP-3.
       01  WS-FOUND                     PIC X(1).
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-WIRE                    PIC X(20).
       01  WS-H-STATUS                  PIC X(8).
       01  WS-H-CBREQ                   PIC X(1).
       01  WS-H-NCHK                    PIC X(1).
       01  WS-H-AMLREV                  PIC X(1).
       01  WS-H-AMT                     PIC S9(13)V99 COMP-3.
       01  WS-H-BENE                    PIC X(12).
       01  WS-H-BADD                    PIC X(8).
       01  WS-H-3P                      PIC X(1).
       01  WS-H-LOA                     PIC X(20).
       01  WS-H-MAKER                   PIC X(8).
       01  WS-H-RATING                  PIC X(8).
       01  WS-H-CNT                     PIC S9(9) COMP-5.
       01  WS-H-NEWBENE                 PIC X(1).
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-REQ                    PIC -(12)9.99.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-AMOUNT                     PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-BENE-ID                    PIC X(12).
       01  P-BENE-ADDED                 PIC X(8).
       01  P-THIRD-PARTY                PIC X(1).
       01  P-LOA-REF                    PIC X(20).
       01  P-MAKER                      PIC X(8).
       01  P-WIRE-ID                    PIC X(20).
       01  P-STATUS                     PIC X(8).
       01  P-CALLBACK-REQ               PIC X(1).
       01  P-CHECKERS-REQ               PIC X(1).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-AMOUNT
               P-BENE-ID P-BENE-ADDED P-THIRD-PARTY P-LOA-REF P-MAKER
               P-WIRE-ID P-STATUS P-CALLBACK-REQ P-CHECKERS-REQ
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-WIRE-ID P-STATUS P-CALLBACK-REQ
                          P-CHECKERS-REQ P-RESULT-MSG
           MOVE '0000' TO P-RESULT-CODE
           IF P-AMOUNT NOT > 0
               MOVE '1400' TO P-RESULT-CODE
               MOVE 'CSH-BR-031 WIRE AMOUNT MUST BE POSITIVE'
                 TO P-RESULT-MSG
               GOBACK
           END-IF
           IF P-MAKER = SPACES
               MOVE '1400' TO P-RESULT-CODE
               MOVE 'CSH-BR-031 MAKER USER ID REQUIRED' TO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-REPLAY
           IF P-WIRE-ID NOT = SPACES OR P-RESULT-CODE NOT = '0000'
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           MOVE SPACES       TO WS-H-ASOF
           PERFORM 2000-READ-BALANCE
           IF WS-FOUND = 'Y'
               PERFORM 3000-CHECKS
           END-IF
           IF WS-FOUND = 'Y' AND P-RESULT-CODE = '0000'
               PERFORM 4000-CREATE
           END-IF
           IF P-RESULT-CODE = '0000'
               EXEC SQL COMMIT END-EXEC
           ELSE
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           GOBACK.
       1100-REPLAY.
           MOVE P-REQUEST-ID TO WS-H-REQ
           EXEC SQL
               SELECT WIRE_REQ_ID, STATUS, CALLBACK_REQ, CHECKERS_REQ
                 INTO :WS-H-WIRE, :WS-H-STATUS, :WS-H-CBREQ,
                      :WS-H-NCHK
                 FROM WCL_CSH.CSH_WIRE_REQ
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 0
                   MOVE WS-H-WIRE   TO P-WIRE-ID
                   MOVE WS-H-STATUS TO P-STATUS
                   MOVE WS-H-CBREQ  TO P-CALLBACK-REQ
                   MOVE WS-H-NCHK   TO P-CHECKERS-REQ
                   STRING 'WIRE ' DELIMITED BY SIZE
                          WS-H-WIRE DELIMITED BY SPACE
                          ' ALREADY REQUESTED (REPLAY) STATUS '
                          WS-H-STATUS DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 100
                   PERFORM 9000-SQL-ERROR
           END-EVALUATE.
       3000-CHECKS.
      *> RULE CSH-BR-030 RESTRICTIONS AND STATUS BLOCK WITHDRAWALS
           IF WS-H-ACCT-STATUS NOT = 'OPEN'
               MOVE '1423' TO P-RESULT-CODE
               STRING 'CSH-BR-030 WIRES BLOCKED: ACCOUNT STATUS '
                      WS-H-ACCT-STATUS DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND CODE IN ('RST-CIP', 'RST-OFAC', 'RST-LEGL')
                  AND (EFF_TO IS NULL OR EFF_TO >= CURRENT_DATE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1423' TO P-RESULT-CODE
               MOVE 'CSH-BR-030 WIRES BLOCKED: CIP/OFAC/LEGAL RESTRICT'
                   TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-AMOUNT > WS-AVAILABLE
               MOVE P-AMOUNT TO WS-ED-REQ
               MOVE WS-AVAILABLE TO WS-ED-AMT
               MOVE '1422' TO P-RESULT-CODE
               STRING 'CSH-BR-030 WIRE ' WS-ED-REQ
                      ' EXCEEDS AVAILABLE ' WS-ED-AMT
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
      *> RULE CSH-BR-032 THIRD-PARTY WIRES NEED A SIGNED LOA
           MOVE 'N' TO WS-H-AMLREV
           IF P-THIRD-PARTY = 'Y'
               IF P-LOA-REF = SPACES
                   MOVE '1032' TO P-RESULT-CODE
                   MOVE 'CSH-BR-032 THIRD-PARTY WIRE NEEDS A SIGNED LOA'
                       TO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
               EXEC SQL
                   SELECT COALESCE(C.RISK_RATING, ' ')
                     INTO :WS-H-RATING
                     FROM WCL_CLI.CLI_ACCOUNT A
                     JOIN WCL_CLI.CLI_CLIENT C
                       ON C.CLIENT_ID = A.CLIENT_ID
                    WHERE A.ACCOUNT_NO = :WS-H-ACCT
               END-EXEC
               IF SQLCODE = 0 AND WS-H-RATING = 'HIGH'
                   MOVE 'Y' TO WS-H-AMLREV
               END-IF
           END-IF
      *> RULE CSH-BR-031 CALL-BACK AND SECOND-CHECKER REQUIREMENTS
           MOVE 'N' TO WS-H-CBREQ
           IF P-AMOUNT > 50000
               MOVE 'Y' TO WS-H-CBREQ
           END-IF
           IF P-BENE-ADDED = SPACES OR P-BENE-ADDED NOT NUMERIC
               MOVE 'Y' TO WS-H-CBREQ
           ELSE
               MOVE P-BENE-ADDED TO WS-H-BADD
               EXEC SQL
                   SELECT CASE WHEN CURRENT_DATE
                               - TO_DATE(:WS-H-BADD, 'YYYYMMDD') < 10
                          THEN 'Y' ELSE 'N' END
                     INTO :WS-H-NEWBENE
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
               IF WS-H-NEWBENE = 'Y'
                   MOVE 'Y' TO WS-H-CBREQ
               END-IF
           END-IF
           MOVE '1' TO WS-H-NCHK
           IF P-AMOUNT > 1000000
               MOVE '2' TO WS-H-NCHK
           END-IF.
       4000-CREATE.
           EXEC SQL
               SELECT 'WR' || LPAD(NEXTVAL('WCL_CSH.CSH_WIRE_SEQ')
                                   ::TEXT, 10, '0')
                 INTO :WS-H-WIRE
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE P-AMOUNT      TO WS-H-AMT
           MOVE P-BENE-ID     TO WS-H-BENE
           MOVE P-THIRD-PARTY TO WS-H-3P
           MOVE P-LOA-REF     TO WS-H-LOA
           MOVE P-MAKER       TO WS-H-MAKER
           IF P-BENE-ADDED = SPACES OR P-BENE-ADDED NOT NUMERIC
               MOVE SPACES TO WS-H-BADD
           END-IF
           EXEC SQL
               INSERT INTO WCL_CSH.CSH_WIRE_REQ
                   (WIRE_REQ_ID, REQUEST_ID, ACCOUNT_NO, AMOUNT,
                    BENEFICIARY_ID, BENE_ADDED, THIRD_PARTY, LOA_REF,
                    AML_REVIEW, CALLBACK_REQ, CHECKERS_REQ, MAKER,
                    CALLBACK_DONE, STATUS, CREATED_TS)
               VALUES (:WS-H-WIRE, :WS-H-REQ, :WS-H-ACCT, :WS-H-AMT,
                    TRIM(:WS-H-BENE),
                    TO_DATE(NULLIF(TRIM(:WS-H-BADD), ''), 'YYYYMMDD'),
                    :WS-H-3P, NULLIF(TRIM(:WS-H-LOA), ''),
                    :WS-H-AMLREV, :WS-H-CBREQ, :WS-H-NCHK,
                    TRIM(:WS-H-MAKER), 'N', 'PENDING',
                    CURRENT_TIMESTAMP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-WIRE  TO P-WIRE-ID
           MOVE 'PENDING'  TO P-STATUS
           MOVE WS-H-CBREQ TO P-CALLBACK-REQ
           MOVE WS-H-NCHK  TO P-CHECKERS-REQ
           STRING 'WIRE ' DELIMITED BY SIZE
                  WS-H-WIRE DELIMITED BY SPACE
                  ' PENDING CHECKERS ' WS-H-NCHK
                  ' CALL-BACK ' WS-H-CBREQ ' AML-REVIEW ' WS-H-AMLREV
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       COPY WCSPPROC.
       COPY CSHPSBAL.
       9999-END-OF-PROGRAM.
           GOBACK.
