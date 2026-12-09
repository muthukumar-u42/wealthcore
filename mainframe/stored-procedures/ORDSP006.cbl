      *================================================================*
      * ORDSP006 - ORDER BLOTTER PAGE STORED PROCEDURE                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR WORKSTATION BLOTTER (SAME LIST AS OE03 /      *
      *          ORDO0400 ON THE 3270).                                *
      * IN  : SCOPE A (ACCOUNT) OR U (ENTERED-BY USER) + VALUE,        *
      *       STATUS FILTER (BLANK = ALL, OP = OPEN: NW/SA/RT/PF, OR   *
      *       ONE STATUS), AFTER KEY (BLANK = FIRST PAGE), PAGE SIZE   *
      *       (0 = 20, MAXIMUM 20).                                    *
      * OUT : ROW COUNT, MORE FLAG, NEXT KEY (LAST ORDER ID OF THE     *
      *       PAGE) AND THE ROWS, NEWEST FIRST, 100 BYTES EACH:        *
      *         1 ORDER ID X16      17 ACCOUNT X10    27 SIDE X2       *
      *        29 SECURITY X12      41 QTY 9(12).9(4) 58 TYPE X2       *
      *        60 LIMIT 9(9).9(6)   76 TIF X3         79 STATUS X2     *
      *        81 ENTERED BY X8     89 CREATED YYYYMMDDHHMM            *
      * KEYSET PAGING ON ORDER ID (O + YYMMDD + SEQUENCE, SO ORDER-ID  *
      * ORDER IS ENTRY ORDER): A PAGE IS STABLE WHILE NEW ORDERS       *
      * ARRIVE. ONE CURSOR, N + 1 FETCHES TO SET THE MORE FLAG.        *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 (ALSO WITH 0 ROWS); 1001 BAD SCOPE / STATUS /    *
      *          PAGE SIZE; 8XXX TECHNICAL.                            *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDSP006.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-CBLOT-DECLARED            PIC X(1) VALUE 'N'.
       01  WS-H-SCOPE                   PIC X(1).
       01  WS-H-VALUE                   PIC X(10).
       01  WS-H-ST                      PIC X(2).
       01  WS-H-AFTER                   PIC X(16).
       01  WS-H-ORDER-ID                PIC X(16).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-SIDE                    PIC X(2).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-H-TYPE                    PIC X(2).
       01  WS-H-LIMIT                   PIC S9(9)V9(6) COMP-3.
       01  WS-H-TIF                     PIC X(3).
       01  WS-H-STATUS                  PIC X(2).
       01  WS-H-USER                    PIC X(8).
       01  WS-H-CREATED                 PIC X(19).
       01  WS-MSG                       PIC X(100).
       01  WS-SIZE                      PIC 9(3).
       01  WS-N                         PIC 9(3) VALUE 0.
       01  WS-FETCHED                   PIC 9(3) VALUE 0.
       01  WS-POS                       PIC 9(4).
       01  WS-ROW.
           05  WR-ORDER-ID              PIC X(16).
           05  WR-ACCT                  PIC X(10).
           05  WR-SIDE                  PIC X(2).
           05  WR-SEC                   PIC X(12).
           05  WR-QTY                   PIC 9(12).9(4).
           05  WR-TYPE                  PIC X(2).
           05  WR-LIMIT                 PIC 9(9).9(6).
           05  WR-TIF                   PIC X(3).
           05  WR-STATUS                PIC X(2).
           05  WR-USER                  PIC X(8).
           05  WR-CREATED               PIC X(12).
       01  WS-E-N                       PIC Z9.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-SCOPE                      PIC X(1).
       01  P-SCOPE-VALUE                PIC X(10).
       01  P-STATUS-FILTER              PIC X(2).
       01  P-AFTER-KEY                  PIC X(16).
       01  P-PAGE-SIZE                  PIC S9(3)
                                        SIGN LEADING SEPARATE.
       01  P-COUNT                      PIC S9(3)
                                        SIGN LEADING SEPARATE.
       01  P-MORE                       PIC X(1).
       01  P-NEXT-KEY                   PIC X(16).
       01  P-ROWS                       PIC X(2000).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-SCOPE P-SCOPE-VALUE
               P-STATUS-FILTER P-AFTER-KEY P-PAGE-SIZE P-COUNT P-MORE
               P-NEXT-KEY P-ROWS P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
      *> PER-CALL STATE: WORKING-STORAGE SURVIVES BETWEEN CALLS (DB2
      *> PROGRAM TYPE SUB, OR THE CICS REGION KEEPING THE MODULE)
           MOVE 0 TO WS-FETCHED WS-N
           MOVE SPACES TO P-NEXT-KEY P-ROWS P-RESULT-MSG
           MOVE 'N' TO P-MORE
           MOVE 0 TO P-COUNT
           MOVE '0000' TO P-RESULT-CODE
           MOVE FUNCTION UPPER-CASE(P-SCOPE) TO WS-H-SCOPE
           MOVE FUNCTION UPPER-CASE(P-SCOPE-VALUE) TO WS-H-VALUE
           MOVE FUNCTION UPPER-CASE(P-STATUS-FILTER) TO WS-H-ST
           MOVE P-AFTER-KEY TO WS-H-AFTER
           EVALUATE TRUE
               WHEN WS-H-SCOPE NOT = 'A' AND WS-H-SCOPE NOT = 'U'
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'SCOPE MUST BE A (ACCOUNT) OR U (ENTERED BY)'
                     TO P-RESULT-MSG
               WHEN WS-H-VALUE = SPACES
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'SCOPE VALUE IS REQUIRED' TO P-RESULT-MSG
               WHEN WS-H-ST NOT = SPACES AND WS-H-ST NOT = 'OP'
                AND WS-H-ST NOT = 'NW' AND WS-H-ST NOT = 'SA'
                AND WS-H-ST NOT = 'SR' AND WS-H-ST NOT = 'RT'
                AND WS-H-ST NOT = 'PF' AND WS-H-ST NOT = 'FL'
                AND WS-H-ST NOT = 'CX'
                   MOVE '1001' TO P-RESULT-CODE
                   STRING 'STATUS FILTER ' WS-H-ST ' IS NOT AN ORDER'
                          ' STATUS (NW SA SR RT PF FL CX OR OP)'
                          DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN P-PAGE-SIZE < 0 OR P-PAGE-SIZE > 20
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'PAGE SIZE MUST BE 1-20 (0 = 20)'
                     TO P-RESULT-MSG
           END-EVALUATE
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
       2000-PAGE.
      *> GIXSQL CURSOR-INIT FLAG HAS NO VALUE (SEE CLIB4200): CLEAR IT
      *> ON THE FIRST CALL ONLY - A SECOND DECLARE IN A PROCESS THAT
      *> KEEPS THE MODULE (CICS REGION) FAILS WITH SQLCODE -110
           IF WS-CBLOT-DECLARED = 'N'
               MOVE SPACE TO GIXSQL-CI-F-ORDSP006-CBLOT
               MOVE 'Y' TO WS-CBLOT-DECLARED
           END-IF
           EXEC SQL
               DECLARE CBLOT CURSOR FOR
                 SELECT ORDER_ID, ACCOUNT_NO, SIDE, SECURITY_ID, QTY,
                        ORDER_TYPE, COALESCE(LIMIT_PX, 0), TIF, STATUS,
                        COALESCE(ENTERED_BY, ' '),
                        COALESCE(CAST(CREATED_TS AS CHAR(19)), ' ')
                   FROM WCL_ORD.ORD_ORDER
                  WHERE ((:WS-H-SCOPE = 'A'
                          AND ACCOUNT_NO = TRIM(:WS-H-VALUE))
                      OR (:WS-H-SCOPE = 'U'
                          AND ENTERED_BY = TRIM(:WS-H-VALUE)))
                    AND (TRIM(:WS-H-ST) = ''
                      OR (TRIM(:WS-H-ST) = 'OP'
                          AND STATUS IN ('NW', 'SA', 'RT', 'PF'))
                      OR STATUS = TRIM(:WS-H-ST))
                    AND (TRIM(:WS-H-AFTER) = ''
                      OR ORDER_ID < TRIM(:WS-H-AFTER))
                  ORDER BY ORDER_ID DESC
           END-EXEC
           EXEC SQL OPEN CBLOT END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL WS-FETCHED > WS-SIZE
               EXEC SQL
                   FETCH CBLOT INTO
                       :WS-H-ORDER-ID, :WS-H-ACCT, :WS-H-SIDE,
                       :WS-H-SEC, :WS-H-QTY, :WS-H-TYPE, :WS-H-LIMIT,
                       :WS-H-TIF, :WS-H-STATUS, :WS-H-USER,
                       :WS-H-CREATED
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
      *> CLOSE BEFORE 0000-MAIN'S ROLLBACK: GIXSQL FORGETS A CURSOR
      *> ONLY ON CLOSE OR COMMIT, SO A CALLER THAT KEEPS THE MODULE
      *> LOADED (THE CICS REGION, ORDO0400) WOULD FAIL THE NEXT OPEN.
      *> READ-ONLY UNIT OF WORK: A FAILED CLOSE COSTS NOTHING HERE
      *> (THE CLIB4200 CAVEAT IS ABOUT A COMMIT THAT FOLLOWS IT).
           EXEC SQL CLOSE CBLOT END-EXEC
           MOVE WS-N TO P-COUNT WS-E-N
           MOVE SPACES TO WS-MSG
           STRING FUNCTION TRIM(WS-E-N) ' ORDERS FOR '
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
           MOVE WS-H-ORDER-ID TO WR-ORDER-ID P-NEXT-KEY
           MOVE WS-H-ACCT     TO WR-ACCT
           MOVE WS-H-SIDE     TO WR-SIDE
           MOVE WS-H-SEC      TO WR-SEC
           MOVE WS-H-QTY      TO WR-QTY
           MOVE WS-H-TYPE     TO WR-TYPE
           MOVE WS-H-LIMIT    TO WR-LIMIT
           MOVE WS-H-TIF      TO WR-TIF
           MOVE WS-H-STATUS   TO WR-STATUS
           MOVE WS-H-USER     TO WR-USER
           MOVE SPACES TO WR-CREATED
           IF WS-H-CREATED NOT = SPACES
               STRING WS-H-CREATED(1:4) WS-H-CREATED(6:2)
                      WS-H-CREATED(9:2) WS-H-CREATED(12:2)
                      WS-H-CREATED(15:2) DELIMITED BY SIZE
                      INTO WR-CREATED
           END-IF
           COMPUTE WS-POS = (WS-N - 1) * 100 + 1
           MOVE WS-ROW TO P-ROWS(WS-POS:100).
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
