      *================================================================*
      * REFSP013 - ACCRUED INTEREST CALC STORED PROCEDURE              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ORDER ENTRY (BOND NET AMOUNT PREVIEW), ADVISOR        *
      *          PORTAL, SHADOW AccruedInterestService (TOLERANCE 0).  *
      * SAME ANSWER AS THE TRADE ENRICHMENT TRDB2100: BOND TERMS FROM  *
      * WCL_REF.REF_BOND_TERMS, PREVIOUS / NEXT COUPON FROM REFU0310,  *
      * DAY COUNT AND ROUNDING FROM REFU0300.                          *
      * IN  : SECURITY ID, SETTLEMENT DATE, FACE AMOUNT.               *
      * OUT : ACCRUED INTEREST (CENTS), ACCRUED DAYS, PERIOD DAYS,     *
      *       ACCRUAL START, NEXT COUPON, CONVENTION, ODD PERIOD FLAG. *
      * REF-BR-034 ODD FIRST COUPON (SETTLEMENT BEFORE THE FIRST       *
      * COUPON DATE): SHORT - ACCRUE FROM THE DATED DATE; LONG (DATED  *
      * DATE BEFORE THE FIRST QUASI-COUPON) - SUM THE QUASI-COUPON     *
      * PERIODS. ODD PERIODS ON ACT/ACT ARE COMPUTED HERE UNROUNDED    *
      * AND ROUNDED ONCE (REF-BR-033); OTHER CONVENTIONS ONLY NEED THE *
      * ACCRUAL START MOVED TO THE DATED DATE.                         *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 OK (AI 0 WHEN FLAT TRADING, REF-BR-035);         *
      *          1001 BAD ID / DATE / FACE, SETTLEMENT BEFORE THE      *
      *          DATED DATE OR ON/AFTER MATURITY; 1404 NO BOND TERMS;  *
      *          8XXX TECHNICAL.                                       *
      * RULES  : REF-BR-030..035                                       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFSP013.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY REFCDCNT.
       COPY REFCCPLK.
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-RATE                    PIC S9(3)V9(8) COMP-3.
       01  WS-H-FREQ                    PIC S9(9) COMP-3.
       01  WS-H-DC                      PIC X(4).
       01  WS-H-EOM                     PIC X(1).
       01  WS-H-FLAT                    PIC X(1).
       01  WS-H-DATED                   PIC X(10).
       01  WS-H-FIRST                   PIC X(10).
       01  WS-H-MAT                     PIC X(10).
       01  WS-SETTLE                    PIC 9(8).
       01  WS-DATED                     PIC 9(8).
       01  WS-FIRST                     PIC 9(8).
       01  WS-MAT                       PIC 9(8).
       01  WS-Q-PREV                    PIC 9(8).
       01  WS-Q-NEXT                    PIC 9(8).
       01  WS-Q-E                       PIC S9(7) COMP-3.
       01  WS-ODD                       PIC X(5) VALUE SPACES.
       01  WS-AI-WORK                   PIC S9(13)V9(10) COMP-3.
       01  WS-TOT-DAYS                  PIC S9(7) COMP-3.
       01  WS-E-AI                      PIC -(10)9.99.
       01  WS-E-DAYS                    PIC Z(4)9.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-SECURITY-ID                PIC X(12).
       01  P-SETTLE-DATE                PIC X(8).
       01  P-FACE                       PIC S9(11)V99
                                        SIGN LEADING SEPARATE.
       01  P-ACCRUED                    PIC S9(11)V99
                                        SIGN LEADING SEPARATE.
       01  P-DAYS                       PIC S9(5)
                                        SIGN LEADING SEPARATE.
       01  P-PERIOD-DAYS                PIC S9(5)
                                        SIGN LEADING SEPARATE.
       01  P-ACCRUAL-START              PIC X(8).
       01  P-NEXT-COUPON                PIC X(8).
       01  P-CONVENTION                 PIC X(4).
       01  P-ODD-PERIOD                 PIC X(5).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-SECURITY-ID
               P-SETTLE-DATE P-FACE P-ACCRUED P-DAYS P-PERIOD-DAYS
               P-ACCRUAL-START P-NEXT-COUPON P-CONVENTION P-ODD-PERIOD
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-ACCRUAL-START P-NEXT-COUPON P-CONVENTION
                          P-ODD-PERIOD P-RESULT-MSG
           MOVE 0 TO P-ACCRUED P-DAYS P-PERIOD-DAYS
           MOVE '0000' TO P-RESULT-CODE
           MOVE FUNCTION UPPER-CASE(P-SECURITY-ID) TO WS-H-SEC
           EVALUATE TRUE
               WHEN WS-H-SEC = SPACES
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'SECURITY ID IS REQUIRED' TO P-RESULT-MSG
               WHEN P-SETTLE-DATE IS NOT NUMERIC
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'SETTLEMENT DATE MUST BE YYYYMMDD'
                     TO P-RESULT-MSG
               WHEN P-FACE NOT > 0
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'FACE AMOUNT MUST BE POSITIVE' TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-SETTLE-DATE TO WS-SETTLE
           IF FUNCTION TEST-DATE-YYYYMMDD(WS-SETTLE) NOT = 0
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'SETTLEMENT DATE IS NOT A VALID DATE'
                 TO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 2000-TERMS
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-ACCRUE
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       2000-TERMS.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_REF.REF_BOND_TERMS
                WHERE SECURITY_ID = TRIM(:WS-H-SEC)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1404' TO P-RESULT-CODE
               STRING 'NO BOND TERMS FOR ' DELIMITED BY SIZE
                      WS-H-SEC DELIMITED BY SPACE
                      INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUPON_RATE, CAST(COUPON_FREQ AS INTEGER),
                      DAY_COUNT, COALESCE(EOM_FLAG, 'N'),
                      COALESCE(FLAT_FLAG, 'N'),
                      CAST(COALESCE(DATED_DATE, ISSUE_DATE)
                           AS CHAR(10)),
                      CAST(COALESCE(FIRST_CPN_DATE, ISSUE_DATE)
                           AS CHAR(10)),
                      CAST(MATURITY_DATE AS CHAR(10))
                 INTO :WS-H-RATE, :WS-H-FREQ, :WS-H-DC, :WS-H-EOM,
                      :WS-H-FLAT, :WS-H-DATED, :WS-H-FIRST, :WS-H-MAT
                 FROM WCL_REF.REF_BOND_TERMS
                WHERE SECURITY_ID = TRIM(:WS-H-SEC)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           STRING WS-H-DATED(1:4) WS-H-DATED(6:2) WS-H-DATED(9:2)
                  DELIMITED BY SIZE INTO WS-DATED
           STRING WS-H-FIRST(1:4) WS-H-FIRST(6:2) WS-H-FIRST(9:2)
                  DELIMITED BY SIZE INTO WS-FIRST
           STRING WS-H-MAT(1:4) WS-H-MAT(6:2) WS-H-MAT(9:2)
                  DELIMITED BY SIZE INTO WS-MAT
           MOVE WS-H-DC TO P-CONVENTION
           EVALUATE TRUE
               WHEN WS-SETTLE < WS-DATED
                   MOVE '1001' TO P-RESULT-CODE
                   STRING 'SETTLEMENT ' WS-SETTLE
                          ' IS BEFORE THE DATED DATE ' WS-DATED
                          DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN WS-SETTLE >= WS-MAT
                   MOVE '1001' TO P-RESULT-CODE
                   STRING 'SETTLEMENT ' WS-SETTLE
                          ' IS ON OR AFTER MATURITY ' WS-MAT
                          DELIMITED BY SIZE INTO P-RESULT-MSG
           END-EVALUATE.
       3000-ACCRUE.
           INITIALIZE REF-COUPON-PARMS
           MOVE WS-MAT    TO CP-MATURITY-DATE
           MOVE WS-H-FREQ TO CP-COUPON-FREQ
           MOVE WS-H-EOM  TO CP-EOM-FLAG
           MOVE WS-SETTLE TO CP-AS-OF-DATE
           CALL 'REFU0310' USING REF-COUPON-PARMS
           IF CP-RESULT NOT = '00'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'BOND TERMS HAVE NO COUPON SCHEDULE (FREQ 0)'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE CP-NEXT-COUPON TO P-NEXT-COUPON
           INITIALIZE REF-DAYCOUNT-PARMS
           MOVE WS-H-DC        TO DC-CONVENTION
           MOVE WS-H-EOM       TO DC-EOM-FLAG
           MOVE WS-H-FLAT      TO DC-FLAT-FLAG
           MOVE CP-PREV-COUPON TO DC-START-DATE
           MOVE WS-SETTLE      TO DC-END-DATE
           MOVE CP-NEXT-COUPON TO DC-PERIOD-END-DATE
           MOVE P-FACE         TO DC-FACE
           MOVE WS-H-RATE      TO DC-COUPON-RATE
           MOVE WS-H-FREQ      TO DC-COUPON-FREQ
      *> RULE REF-BR-034 ODD FIRST COUPON
           IF WS-SETTLE < WS-FIRST AND WS-DATED NOT = CP-PREV-COUPON
               IF WS-DATED > CP-PREV-COUPON
                   MOVE 'SHORT' TO WS-ODD
               ELSE
                   MOVE 'LONG' TO WS-ODD
               END-IF
           END-IF
           EVALUATE TRUE
               WHEN WS-H-FLAT = 'Y'
                   CONTINUE
               WHEN WS-ODD = SPACES OR NOT DC-ACT-ACT
                   IF WS-ODD NOT = SPACES
                       MOVE WS-DATED TO DC-START-DATE
                   END-IF
                   CALL 'REFU0300' USING REF-DAYCOUNT-PARMS
                   IF DC-RESULT NOT = '00'
                       MOVE '1001' TO P-RESULT-CODE
                       STRING 'DAY COUNT ' WS-H-DC ' NOT SUPPORTED'
                              DELIMITED BY SIZE INTO P-RESULT-MSG
                       EXIT PARAGRAPH
                   END-IF
               WHEN WS-ODD = 'SHORT'
                   PERFORM 3100-ACT-SHORT
               WHEN OTHER
                   PERFORM 3200-ACT-LONG
           END-EVALUATE
           MOVE WS-ODD        TO P-ODD-PERIOD
           MOVE DC-START-DATE TO P-ACCRUAL-START
           MOVE DC-ACCRUED    TO P-ACCRUED
           MOVE DC-DAYS       TO P-DAYS
           MOVE DC-PERIOD-DAYS TO P-PERIOD-DAYS
           IF WS-H-FLAT = 'Y'
               STRING 'REF-BR-035 ' DELIMITED BY SIZE
                      WS-H-SEC DELIMITED BY SPACE
                      ' TRADES FLAT - NO ACCRUED INTEREST'
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               MOVE DC-ACCRUED TO WS-E-AI
               MOVE DC-DAYS    TO WS-E-DAYS
               STRING WS-H-SEC DELIMITED BY SPACE
                      ' AI ' FUNCTION TRIM(WS-E-AI) ' ' WS-H-DC
                      ' ' FUNCTION TRIM(WS-E-DAYS) ' DAYS FROM '
                      DC-START-DATE ' TO ' WS-SETTLE
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
      *> SHORT FIRST COUPON ON ACT/ACT: DAYS FROM THE DATED DATE OVER
      *> THE FULL QUASI-COUPON PERIOD
       3100-ACT-SHORT.
           COMPUTE WS-Q-E = FUNCTION INTEGER-OF-DATE(CP-NEXT-COUPON)
                          - FUNCTION INTEGER-OF-DATE(CP-PREV-COUPON)
           MOVE WS-DATED TO DC-START-DATE
           COMPUTE DC-DAYS = FUNCTION INTEGER-OF-DATE(WS-SETTLE)
                           - FUNCTION INTEGER-OF-DATE(WS-DATED)
           MOVE WS-Q-E TO DC-PERIOD-DAYS
           COMPUTE WS-AI-WORK = DC-FACE * DC-COUPON-RATE
                              / DC-COUPON-FREQ * DC-DAYS / WS-Q-E
           COMPUTE DC-ACCRUED ROUNDED = WS-AI-WORK.
      *> LONG FIRST COUPON ON ACT/ACT: DATED DATE -> FIRST QUASI-COUPON
      *> OVER THE QUASI PERIOD BEFORE IT, PLUS QUASI-COUPON -> SETTLE
      *> OVER THE CURRENT QUASI PERIOD; ROUNDED ONCE
       3200-ACT-LONG.
           MOVE CP-PREV-COUPON TO WS-Q-NEXT
           COMPUTE WS-Q-E = FUNCTION INTEGER-OF-DATE(CP-NEXT-COUPON)
                          - FUNCTION INTEGER-OF-DATE(CP-PREV-COUPON)
           COMPUTE WS-AI-WORK = DC-FACE * DC-COUPON-RATE
                 / DC-COUPON-FREQ
                 * (FUNCTION INTEGER-OF-DATE(WS-SETTLE)
                  - FUNCTION INTEGER-OF-DATE(CP-PREV-COUPON)) / WS-Q-E
           MOVE WS-Q-E TO DC-PERIOD-DAYS
           INITIALIZE REF-COUPON-PARMS
           MOVE WS-MAT    TO CP-MATURITY-DATE
           MOVE WS-H-FREQ TO CP-COUPON-FREQ
           MOVE WS-H-EOM  TO CP-EOM-FLAG
           COMPUTE CP-AS-OF-DATE = FUNCTION DATE-OF-INTEGER(
                   FUNCTION INTEGER-OF-DATE(WS-Q-NEXT) - 1)
           CALL 'REFU0310' USING REF-COUPON-PARMS
           MOVE CP-PREV-COUPON TO WS-Q-PREV
           COMPUTE WS-Q-E = FUNCTION INTEGER-OF-DATE(WS-Q-NEXT)
                          - FUNCTION INTEGER-OF-DATE(WS-Q-PREV)
           COMPUTE WS-AI-WORK = WS-AI-WORK + DC-FACE * DC-COUPON-RATE
                 / DC-COUPON-FREQ
                 * (FUNCTION INTEGER-OF-DATE(WS-Q-NEXT)
                  - FUNCTION INTEGER-OF-DATE(WS-DATED)) / WS-Q-E
           MOVE WS-DATED TO DC-START-DATE
           COMPUTE DC-DAYS = FUNCTION INTEGER-OF-DATE(WS-SETTLE)
                           - FUNCTION INTEGER-OF-DATE(WS-DATED)
           COMPUTE DC-ACCRUED ROUNDED = WS-AI-WORK.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
