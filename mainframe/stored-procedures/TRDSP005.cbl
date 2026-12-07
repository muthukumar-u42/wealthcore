      *================================================================*
      * TRDSP005 - TRADE BLOTTER PAGE STORED PROCEDURE                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR WORKSTATION / REPORTING PORTAL TRADE BLOTTER. *
      * IN  : SCOPE A (ACCOUNT) OR V (PRIMARY ADVISOR) + VALUE, TRADE  *
      *       DATE FROM / TO (YYYYMMDD, BLANK = OPEN), STATUS FILTER   *
      *       (BLANK = ALL, OR ONE TRADE STATUS), AFTER KEY (BLANK =   *
      *       FIRST PAGE), PAGE SIZE (0 = 20, MAXIMUM 20).             *
      * OUT : ROW COUNT, MORE FLAG, NEXT KEY (TRADE DATE + TRADE ID OF *
      *       THE LAST ROW, 28 BYTES) AND THE ROWS, NEWEST TRADE DATE  *
      *       FIRST, 100 BYTES EACH:                                   *
      *         1 TRADE ID X20      21 TRADE DATE 9(8) 29 ACCOUNT X10  *
      *        39 SIDE X2           41 SECURITY X12                    *
      *        53 FILLED QTY 9(12).9(4)                                *
      *        70 NET AMOUNT -9(13).99 (CANCEL RECORDS SHOW AS BOOKED) *
      *        87 STATUS X2         89 STAGE X3   92 SETTLE DATE 9(8)  *
      *       100 REVERSAL IND X1 (C = CANCEL RECORD)                  *
      * KEYSET PAGING ON (TRADE DATE, TRADE ID) DESCENDING: A PAGE IS  *
      * STABLE WHILE THE NIGHTLY MIRROR (JTRDDBMR) ADDS TRADES.        *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 (ALSO WITH 0 ROWS); 1001 BAD SCOPE / DATES /     *
      *          STATUS / PAGE SIZE / KEY; 8XXX TECHNICAL.             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDSP005.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-SCOPE                   PIC X(1).
       01  WS-H-VALUE                   PIC X(10).
       01  WS-H-FROM                    PIC X(8).
       01  WS-H-TO                      PIC X(8).
       01  WS-H-ST                      PIC X(2).
       01  WS-H-AFTER-DATE              PIC X(8).
       01  WS-H-AFTER-ID                PIC X(20).
       01  WS-H-TRADE                   PIC X(20).
       01  WS-H-TDATE                   PIC X(10).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-SIDE                    PIC X(2).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-H-NET                     PIC S9(13)V99 COMP-3.
       01  WS-H-STATUS                  PIC X(2).
       01  WS-H-STAGE                   PIC X(3).
       01  WS-H-SDATE                   PIC X(10).
       01  WS-H-REV                     PIC X(1).
       01  WS-MSG                       PIC X(100).
       01  WS-SIZE                      PIC 9(3).
       01  WS-N                         PIC 9(3) VALUE 0.
       01  WS-FETCHED                   PIC 9(3) VALUE 0.
       01  WS-POS                       PIC 9(4).
       01  WS-ROW.
           05  WR-TRADE                 PIC X(20).
           05  WR-TDATE                 PIC X(8).
           05  WR-ACCT                  PIC X(10).
           05  WR-SIDE                  PIC X(2).
           05  WR-SEC                   PIC X(12).
           05  WR-QTY                   PIC 9(12).9(4).
           05  WR-NET                   PIC -9(13).99.
           05  WR-STATUS                PIC X(2).
           05  WR-STAGE                 PIC X(3).
           05  WR-SDATE                 PIC X(8).
           05  WR-REV                   PIC X(1).
       01  WS-E-N                       PIC Z9.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-SCOPE                      PIC X(1).
       01  P-SCOPE-VALUE                PIC X(10).
       01  P-DATE-FROM                  PIC X(8).
       01  P-DATE-TO                    PIC X(8).
       01  P-STATUS-FILTER              PIC X(2).
       01  P-AFTER-KEY                  PIC X(28).
       01  P-PAGE-SIZE                  PIC S9(3)
                                        SIGN LEADING SEPARATE.
       01  P-COUNT                      PIC S9(3)
                                        SIGN LEADING SEPARATE.
       01  P-MORE                       PIC X(1).
       01  P-NEXT-KEY                   PIC X(28).
       01  P-ROWS                       PIC X(2000).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-SCOPE P-SCOPE-VALUE
               P-DATE-FROM P-DATE-TO P-STATUS-FILTER P-AFTER-KEY
               P-PAGE-SIZE P-COUNT P-MORE P-NEXT-KEY P-ROWS
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-NEXT-KEY P-ROWS P-RESULT-MSG
           MOVE 'N' TO P-MORE
           MOVE 0 TO P-COUNT
           MOVE '0000' TO P-RESULT-CODE
           MOVE FUNCTION UPPER-CASE(P-SCOPE) TO WS-H-SCOPE
           MOVE FUNCTION UPPER-CASE(P-SCOPE-VALUE) TO WS-H-VALUE
           MOVE FUNCTION UPPER-CASE(P-STATUS-FILTER) TO WS-H-ST
           MOVE P-DATE-FROM TO WS-H-FROM
           MOVE P-DATE-TO   TO WS-H-TO
           MOVE P-AFTER-KEY(1:8)  TO WS-H-AFTER-DATE
           MOVE P-AFTER-KEY(9:20) TO WS-H-AFTER-ID
           PERFORM 1500-VALIDATE
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-PAGE-SIZE TO WS-SIZE
           IF WS-SIZE = 0
               MOVE 20 TO WS-SIZE
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 2000-PAGE
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       1500-VALIDATE.
           EVALUATE TRUE
               WHEN WS-H-SCOPE NOT = 'A' AND WS-H-SCOPE NOT = 'V'
                   MOVE 'SCOPE MUST BE A (ACCOUNT) OR V (ADVISOR)'
                     TO P-RESULT-MSG
               WHEN WS-H-VALUE = SPACES
                   MOVE 'SCOPE VALUE IS REQUIRED' TO P-RESULT-MSG
               WHEN WS-H-FROM NOT = SPACES AND WS-H-FROM NOT NUMERIC
                   MOVE 'DATE FROM MUST BE YYYYMMDD' TO P-RESULT-MSG
               WHEN WS-H-TO NOT = SPACES AND WS-H-TO NOT NUMERIC
                   MOVE 'DATE TO MUST BE YYYYMMDD' TO P-RESULT-MSG
               WHEN WS-H-FROM NOT = SPACES AND WS-H-TO NOT = SPACES
                AND WS-H-FROM > WS-H-TO
                   MOVE 'DATE FROM IS AFTER DATE TO' TO P-RESULT-MSG
               WHEN WS-H-ST NOT = SPACES AND WS-H-ST NOT ALPHABETIC
                   MOVE 'STATUS FILTER MUST BE A 2-LETTER TRADE STATUS'
                     TO P-RESULT-MSG
               WHEN P-AFTER-KEY NOT = SPACES
                AND WS-H-AFTER-DATE NOT NUMERIC
                   MOVE 'AFTER KEY IS NOT A KEY RETURNED BY TRDSP005'
                     TO P-RESULT-MSG
               WHEN P-PAGE-SIZE < 0 OR P-PAGE-SIZE > 20
                   MOVE 'PAGE SIZE MUST BE 1-20 (0 = 20)'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF.
       2000-PAGE.
      *> GIXSQL CURSOR-INIT FLAG HAS NO VALUE (SEE CLIB4200)
           MOVE SPACE TO GIXSQL-CI-F-TRDSP005-CTBLOT
           EXEC SQL
               DECLARE CTBLOT CURSOR FOR
                 SELECT TRADE_ID, CAST(TRADE_DATE AS CHAR(10)),
                        ACCOUNT_NO, SIDE, SECURITY_ID,
                        COALESCE(FILLED_QTY, 0),
                        COALESCE(NET_AMOUNT, 0),
                        STATUS, COALESCE(STAGE, ' '),
                        COALESCE(CAST(SETTLE_DATE AS CHAR(10)), ' '),
                        COALESCE(REVERSAL_IND, ' ')
                   FROM WCL_TRD.TRD_TRADE
                  WHERE ((:WS-H-SCOPE = 'A'
                          AND ACCOUNT_NO = TRIM(:WS-H-VALUE))
                      OR (:WS-H-SCOPE = 'V'
                          AND ADVISOR_ID = TRIM(:WS-H-VALUE)))
                    AND (TRIM(:WS-H-FROM) = ''
                      OR TRADE_DATE >=
                         TO_DATE(:WS-H-FROM, 'YYYYMMDD'))
                    AND (TRIM(:WS-H-TO) = ''
                      OR TRADE_DATE <= TO_DATE(:WS-H-TO, 'YYYYMMDD'))
                    AND (TRIM(:WS-H-ST) = ''
                      OR STATUS = TRIM(:WS-H-ST))
                    AND (TRIM(:WS-H-AFTER-DATE) = ''
                      OR (TRADE_DATE, TRADE_ID) <
                         (TO_DATE(:WS-H-AFTER-DATE, 'YYYYMMDD'),
                          TRIM(:WS-H-AFTER-ID)))
                  ORDER BY TRADE_DATE DESC, TRADE_ID DESC
           END-EXEC
           EXEC SQL OPEN CTBLOT END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL WS-FETCHED > WS-SIZE
               EXEC SQL
                   FETCH CTBLOT INTO
                       :WS-H-TRADE, :WS-H-TDATE, :WS-H-ACCT,
                       :WS-H-SIDE, :WS-H-SEC, :WS-H-QTY, :WS-H-NET,
                       :WS-H-STATUS, :WS-H-STAGE, :WS-H-SDATE,
                       :WS-H-REV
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
      *> NO CLOSE: THE ROLLBACK ENDS THE CURSOR (SEE CLIB4200)
           MOVE WS-N TO P-COUNT WS-E-N
           MOVE SPACES TO WS-MSG
           STRING FUNCTION TRIM(WS-E-N) ' TRADES FOR '
                  WS-H-SCOPE ' ' DELIMITED BY SIZE
                  WS-H-VALUE DELIMITED BY SPACE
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
           MOVE WS-H-TRADE  TO WR-TRADE
           MOVE SPACES TO WR-TDATE WR-SDATE
           STRING WS-H-TDATE(1:4) WS-H-TDATE(6:2) WS-H-TDATE(9:2)
               DELIMITED BY SIZE INTO WR-TDATE
           IF WS-H-SDATE NOT = SPACES
               STRING WS-H-SDATE(1:4) WS-H-SDATE(6:2) WS-H-SDATE(9:2)
                   DELIMITED BY SIZE INTO WR-SDATE
           END-IF
           MOVE WS-H-ACCT   TO WR-ACCT
           MOVE WS-H-SIDE   TO WR-SIDE
           MOVE WS-H-SEC    TO WR-SEC
           MOVE WS-H-QTY    TO WR-QTY
           MOVE WS-H-NET    TO WR-NET
           MOVE WS-H-STATUS TO WR-STATUS
           MOVE WS-H-STAGE  TO WR-STAGE
           MOVE WS-H-REV    TO WR-REV
           MOVE WR-TDATE    TO P-NEXT-KEY(1:8)
           MOVE WR-TRADE    TO P-NEXT-KEY(9:20)
           COMPUTE WS-POS = (WS-N - 1) * 100 + 1
           MOVE WS-ROW TO P-ROWS(WS-POS:100).
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
