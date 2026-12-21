      *================================================================*
      * CSHSP006 - CASH ACTIVITY STORED PROCEDURE                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT PORTAL / ADVISOR WORKSTATION, THE API FORM OF  *
      *          THE CASH ACTIVITY BROWSE CS04 (CSHO0400).             *
      * IN  : ACCOUNT, MOVEMENT TYPE FILTER (BLANK = ALL), FROM / TO   *
      *       VALUE DATE YYYYMMDD (BLANK = OPEN), AFTER KEY (BLANK =   *
      *       FIRST PAGE), PAGE SIZE (0 = 20, MAXIMUM 20).             *
      * OUT : TOTALS OVER THE WHOLE FILTER: MOVEMENTS, CREDITS (SUM OF *
      *       POSITIVE AMOUNTS), DEBITS (SUM OF NEGATIVE AMOUNTS, AS A *
      *       POSITIVE NUMBER), NET; THE PAGE: ROW COUNT, MORE FLAG,   *
      *       NEXT KEY AND THE ROWS, NEWEST VALUE DATE FIRST, THEN     *
      *       NEWEST MOVEMENT ID, 100 BYTES EACH:                      *
      *         1 MOVEMENT ID X(20)  21 VALUE DATE YYYYMMDD            *
      *        29 TYPE X(8)          37 AMOUNT -(12)9.99               *
      *        53 SOURCE APP X(8)    61 SOURCE REF X(30)               *
      *        91 STATUS X(4)        95 FILLER                         *
      * KEYSET PAGING: THE AFTER KEY IS YYYYMMDD + MOVEMENT ID OF THE  *
      * LAST ROW OF THE PREVIOUS PAGE (28 BYTES), SO A PAGE IS STABLE  *
      * WHILE NEW MOVEMENTS ARRIVE. REVERSED MOVEMENTS (STATUS RV) ARE *
      * NOT LISTED. ONE CURSOR, N + 1 FETCHES TO SET THE MORE FLAG.    *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 (ALSO WITH 0 ROWS); 1400 BAD DATE / PAGE SIZE /  *
      *          AFTER KEY / RANGE; 1404 ACCOUNT NOT FOUND; 8XXX.      *
      * RULES  : CSH-BR-003, WC-SP-002/004                           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHSP006.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-CACT-DECLARED             PIC X(1) VALUE 'N'.
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-TYPE                    PIC X(8).
       01  WS-H-FROM                    PIC X(8).
       01  WS-H-TO                      PIC X(8).
       01  WS-H-AFT-DATE                PIC X(8).
       01  WS-H-AFT-MOVE                PIC X(20).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-TOTAL                   PIC S9(9) COMP-3.
       01  WS-H-CREDITS                 PIC S9(13)V99 COMP-3.
       01  WS-H-DEBITS                  PIC S9(13)V99 COMP-3.
       01  WS-H-NET                     PIC S9(13)V99 COMP-3.
       01  WS-H-MOVE-ID                 PIC X(20).
       01  WS-H-VDATE                   PIC X(8).
       01  WS-H-MTYPE                   PIC X(40).
       01  WS-H-AMT                     PIC S9(13)V99 COMP-3.
       01  WS-H-SRC-APP                 PIC X(40).
       01  WS-H-SRC-REF                 PIC X(40).
       01  WS-H-STATUS                  PIC X(40).
       01  WS-SIZE                      PIC 9(3).
       01  WS-N                         PIC 9(3) VALUE 0.
       01  WS-FETCHED                   PIC 9(3) VALUE 0.
       01  WS-POS                       PIC 9(4).
       01  WS-DATE-OK                   PIC X(1).
       01  WS-ROW.
           05  WR-MOVE-ID               PIC X(20).
           05  WR-VDATE                 PIC X(8).
           05  WR-TYPE                  PIC X(8).
           05  WR-AMOUNT                PIC -(12)9.99.
           05  WR-SRC-APP               PIC X(8).
           05  WR-SRC-REF               PIC X(30).
           05  WR-STATUS                PIC X(4).
           05  FILLER                   PIC X(6).
       01  WS-MSG                       PIC X(100).
       01  WS-E-N                       PIC Z9.
       01  WS-E-TOTAL                   PIC ZZZZZZZZ9.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-TYPE-FILTER                PIC X(8).
       01  P-FROM-DATE                  PIC X(8).
       01  P-TO-DATE                    PIC X(8).
       01  P-AFTER-KEY                  PIC X(28).
       01  P-PAGE-SIZE                  PIC S9(3)
                                        SIGN LEADING SEPARATE.
       01  P-TOTAL                      PIC S9(9)
                                        SIGN LEADING SEPARATE.
       01  P-CREDITS                    PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-DEBITS                     PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-NET                        PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-COUNT                      PIC S9(3)
                                        SIGN LEADING SEPARATE.
       01  P-MORE                       PIC X(1).
       01  P-NEXT-KEY                   PIC X(28).
       01  P-ROWS                       PIC X(2000).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-TYPE-FILTER
               P-FROM-DATE P-TO-DATE P-AFTER-KEY P-PAGE-SIZE P-TOTAL
               P-CREDITS P-DEBITS P-NET P-COUNT P-MORE P-NEXT-KEY
               P-ROWS P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
      *> PER-CALL STATE: WORKING-STORAGE SURVIVES BETWEEN CALLS
           MOVE 0 TO WS-FETCHED WS-N
           MOVE SPACES TO P-NEXT-KEY P-ROWS P-RESULT-MSG P-MORE
           MOVE 0 TO P-COUNT P-TOTAL P-CREDITS P-DEBITS P-NET
           MOVE 'N' TO P-MORE
           MOVE '0000' TO P-RESULT-CODE
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           MOVE FUNCTION UPPER-CASE(P-TYPE-FILTER) TO WS-H-TYPE
           MOVE P-FROM-DATE  TO WS-H-FROM
           MOVE P-TO-DATE    TO WS-H-TO
           MOVE P-AFTER-KEY(1:8)  TO WS-H-AFT-DATE
           MOVE P-AFTER-KEY(9:20) TO WS-H-AFT-MOVE
           PERFORM 0100-VALIDATE
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1000-CHECK-DATES
           IF P-RESULT-CODE = '0000'
               PERFORM 1500-CHECK-ACCOUNT
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 1800-TOTALS
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 2000-PAGE
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       0100-VALIDATE.
           EVALUATE TRUE
               WHEN P-ACCOUNT-NO = SPACES
                   MOVE '1400' TO P-RESULT-CODE
                   MOVE 'CSH-BR-003 ACCOUNT NUMBER IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-PAGE-SIZE < 0 OR P-PAGE-SIZE > 20
                   MOVE '1400' TO P-RESULT-CODE
                   MOVE 'PAGE SIZE MUST BE 1-20 (0 = 20)'
                     TO P-RESULT-MSG
               WHEN P-FROM-DATE NOT = SPACES
                AND P-FROM-DATE NOT NUMERIC
                   MOVE '1400' TO P-RESULT-CODE
                   MOVE 'CSH-BR-003 FROM DATE MUST BE YYYYMMDD'
                     TO P-RESULT-MSG
               WHEN P-TO-DATE NOT = SPACES
                AND P-TO-DATE NOT NUMERIC
                   MOVE '1400' TO P-RESULT-CODE
                   MOVE 'CSH-BR-003 TO DATE MUST BE YYYYMMDD'
                     TO P-RESULT-MSG
               WHEN P-AFTER-KEY NOT = SPACES
                AND (WS-H-AFT-DATE NOT NUMERIC
                     OR WS-H-AFT-MOVE = SPACES)
                   MOVE '1400' TO P-RESULT-CODE
                   MOVE 'AFTER KEY MUST BE YYYYMMDD + MOVEMENT ID'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-CODE = '0000'
              AND P-FROM-DATE NOT = SPACES AND P-TO-DATE NOT = SPACES
              AND P-FROM-DATE > P-TO-DATE
               MOVE '1400' TO P-RESULT-CODE
               MOVE 'CSH-BR-003 FROM DATE IS AFTER TO DATE'
                 TO P-RESULT-MSG
           END-IF
           MOVE P-PAGE-SIZE TO WS-SIZE
           IF WS-SIZE = 0
               MOVE 20 TO WS-SIZE
           END-IF.
       1000-CHECK-DATES.
           IF WS-H-FROM NOT = SPACES
               MOVE WS-H-FROM TO WS-H-VDATE
               PERFORM 1100-VALID-DATE
               IF WS-DATE-OK = 'N' AND P-RESULT-CODE = '0000'
                   MOVE '1400' TO P-RESULT-CODE
                   STRING 'CSH-BR-003 FROM DATE ' WS-H-FROM
                          ' IS NOT A CALENDAR DATE' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               END-IF
           END-IF
           IF P-RESULT-CODE = '0000' AND WS-H-TO NOT = SPACES
               MOVE WS-H-TO TO WS-H-VDATE
               PERFORM 1100-VALID-DATE
               IF WS-DATE-OK = 'N' AND P-RESULT-CODE = '0000'
                   MOVE '1400' TO P-RESULT-CODE
                   STRING 'CSH-BR-003 TO DATE ' WS-H-TO
                          ' IS NOT A CALENDAR DATE' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               END-IF
           END-IF
           IF P-RESULT-CODE = '0000' AND P-AFTER-KEY NOT = SPACES
               MOVE WS-H-AFT-DATE TO WS-H-VDATE
               PERFORM 1100-VALID-DATE
               IF WS-DATE-OK = 'N' AND P-RESULT-CODE = '0000'
                   MOVE '1400' TO P-RESULT-CODE
                   MOVE 'AFTER KEY DATE IS NOT A CALENDAR DATE'
                     TO P-RESULT-MSG
               END-IF
           END-IF.
       1100-VALID-DATE.
           MOVE 'N' TO WS-DATE-OK
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE TO_CHAR(TO_DATE(:WS-H-VDATE, 'YYYYMMDD'),
                      'YYYYMMDD') = :WS-H-VDATE
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE '1400' TO P-RESULT-CODE
               STRING 'CSH-BR-003 DATE ' WS-H-VDATE
                      ' IS NOT A CALENDAR DATE' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE 'Y' TO WS-DATE-OK
           END-IF.
       1500-CHECK-ACCOUNT.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1404' TO P-RESULT-CODE
               STRING 'CSH ACCOUNT ' WS-H-ACCT ' NOT FOUND'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       1800-TOTALS.
           EXEC SQL
               SELECT COUNT(*),
                      COALESCE(SUM(CASE WHEN AMOUNT > 0 THEN AMOUNT
                                   ELSE 0 END), 0),
                      COALESCE(SUM(CASE WHEN AMOUNT < 0 THEN -AMOUNT
                                   ELSE 0 END), 0),
                      COALESCE(SUM(AMOUNT), 0)
                 INTO :WS-H-TOTAL, :WS-H-CREDITS, :WS-H-DEBITS,
                      :WS-H-NET
                 FROM WCL_CSH.CSH_MOVEMENT
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND COALESCE(STATUS, ' ') <> 'RV'
                  AND (TRIM(:WS-H-TYPE) = ''
                       OR TRIM(TYPE) = TRIM(:WS-H-TYPE))
                  AND (TRIM(:WS-H-FROM) = ''
                       OR VALUE_DATE >= TO_DATE(:WS-H-FROM, 'YYYYMMDD'))
                  AND (TRIM(:WS-H-TO) = ''
                       OR VALUE_DATE <= TO_DATE(:WS-H-TO, 'YYYYMMDD'))
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-TOTAL   TO P-TOTAL
           MOVE WS-H-CREDITS TO P-CREDITS
           MOVE WS-H-DEBITS  TO P-DEBITS
           MOVE WS-H-NET     TO P-NET.
       2000-PAGE.
      *> GIXSQL CURSOR-INIT FLAG HAS NO VALUE (SEE CLIB4200): CLEAR IT
      *> ON THE FIRST CALL ONLY
           IF WS-CACT-DECLARED = 'N'
               MOVE SPACE TO GIXSQL-CI-F-CSHSP006-CACT
               MOVE 'Y' TO WS-CACT-DECLARED
           END-IF
           EXEC SQL
               DECLARE CACT CURSOR FOR
                 SELECT MOVE_ID, TO_CHAR(VALUE_DATE, 'YYYYMMDD'),
                        COALESCE(TYPE, ' '), COALESCE(AMOUNT, 0),
                        COALESCE(SOURCE_APP, ' '),
                        COALESCE(SOURCE_REF, ' '),
                        COALESCE(STATUS, ' ')
                   FROM WCL_CSH.CSH_MOVEMENT
                  WHERE ACCOUNT_NO = :WS-H-ACCT
                    AND COALESCE(STATUS, ' ') <> 'RV'
                    AND (TRIM(:WS-H-TYPE) = ''
                         OR TRIM(TYPE) = TRIM(:WS-H-TYPE))
                    AND (TRIM(:WS-H-FROM) = ''
                         OR VALUE_DATE >=
                            TO_DATE(:WS-H-FROM, 'YYYYMMDD'))
                    AND (TRIM(:WS-H-TO) = ''
                         OR VALUE_DATE <= TO_DATE(:WS-H-TO, 'YYYYMMDD'))
                    AND (TRIM(:WS-H-AFT-DATE) = ''
                         OR VALUE_DATE <
                            TO_DATE(:WS-H-AFT-DATE, 'YYYYMMDD')
                         OR (VALUE_DATE =
                             TO_DATE(:WS-H-AFT-DATE, 'YYYYMMDD')
                             AND MOVE_ID < TRIM(:WS-H-AFT-MOVE)))
                  ORDER BY VALUE_DATE DESC, MOVE_ID DESC
           END-EXEC
           EXEC SQL OPEN CACT END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL WS-FETCHED > WS-SIZE
               EXEC SQL
                   FETCH CACT INTO
                       :WS-H-MOVE-ID, :WS-H-VDATE, :WS-H-MTYPE,
                       :WS-H-AMT, :WS-H-SRC-APP, :WS-H-SRC-REF,
                       :WS-H-STATUS
               END-EXEC
               IF SQLCODE = 100
                   EXIT PERFORM
               END-IF
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
               ADD 1 TO WS-FETCHED
               IF WS-FETCHED > WS-SIZE
                   MOVE 'Y' TO P-MORE
               ELSE
                   PERFORM 2100-ADD-ROW
               END-IF
           END-PERFORM
      *> CLOSE BEFORE THE ROLLBACK: GIXSQL FORGETS A CURSOR ONLY ON
      *> CLOSE OR COMMIT (SEE ORDSP006)
           EXEC SQL CLOSE CACT END-EXEC
           MOVE WS-N TO P-COUNT WS-E-N
           MOVE WS-H-TOTAL TO WS-E-TOTAL
           MOVE SPACES TO WS-MSG
           STRING FUNCTION TRIM(WS-E-N) ' OF '
                  FUNCTION TRIM(WS-E-TOTAL) ' MOVEMENTS FOR '
                  DELIMITED BY SIZE
                  WS-H-ACCT DELIMITED BY SPACE
                  INTO WS-MSG
           IF P-MORE = 'Y'
               STRING WS-MSG DELIMITED BY '  '
                      ' - MORE AFTER ' P-NEXT-KEY
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               MOVE WS-MSG TO P-RESULT-MSG
           END-IF.
       2100-ADD-ROW.
           ADD 1 TO WS-N
           MOVE SPACES TO WS-ROW
           MOVE WS-H-MOVE-ID TO WR-MOVE-ID
           MOVE WS-H-VDATE   TO WR-VDATE
           MOVE WS-H-MTYPE   TO WR-TYPE
           MOVE WS-H-AMT     TO WR-AMOUNT
           MOVE WS-H-SRC-APP TO WR-SRC-APP
           MOVE WS-H-SRC-REF TO WR-SRC-REF
           MOVE WS-H-STATUS  TO WR-STATUS
           STRING WR-VDATE WR-MOVE-ID DELIMITED BY SIZE
               INTO P-NEXT-KEY
           COMPUTE WS-POS = (WS-N - 1) * 100 + 1
           MOVE WS-ROW TO P-ROWS(WS-POS:100).
       COPY WCSPPROC.
       9999-END-OF-PROGRAM.
           GOBACK.
