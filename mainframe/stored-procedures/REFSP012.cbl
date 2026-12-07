      *================================================================*
      * REFSP012 - PRICE AS OF STORED PROCEDURE                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ORDER ENTRY (NOTIONAL CHECK), ADVISOR PORTAL, CLIENT  *
      *          PORTAL (HOLDING VALUE), RISK WHAT-IF.                 *
      * SOURCE : WCL_REF.REF_PRICE, LOADED EACH DAY BY JREFPRXT        *
      *          (REFB2600) FROM THE VALIDATED PRICE FILE - THE SAME   *
      *          PRICE THE BATCH VALUED WITH.                          *
      * IN  : SECURITY ID, AS-OF DATE (BLANK = TODAY).                 *
      * OUT : PRICE, PRICE DATE, SOURCE, HIERARCHY RANK, STATUS,       *
      *       BASIS, STALE FLAG, BUSINESS DAYS OLD, PENDING FLAG.      *
      * BASIS  : AS-OF        PRICE DATED THE AS-OF DATE               *
      *          CARRIED-FWD  NO PRICE ON THE DATE - LATEST EARLIER    *
      *                       PRICE CARRIED FORWARD, FLAGGED STALE     *
      *                       (REF-BR-020 LEVEL 4)                     *
      *          PRIOR-USABLE A NEWER PRICE IS PENDING-REVIEW, SO THE  *
      *                       PRIOR PRICE STANDS (REF-BR-021)          *
      * STALE  : THE ROW'S FLAG (REF-BR-023 ST / FV); CARRIED-FWD      *
      *          RAISES IT TO ST; UNCHANGED DAYS + DAYS CARRIED >= 10  *
      *          RAISES IT TO FV (FAIR VALUE REVIEW).                  *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 OK; 1001 BAD ID / DATE; 1404 UNKNOWN SECURITY,   *
      *          NO PRICE ON OR BEFORE THE DATE, OR ONLY PENDING-      *
      *          REVIEW PRICES; 8XXX TECHNICAL.                        *
      * RULES  : REF-BR-020, REF-BR-021, REF-BR-023                    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFSP012.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-ASOF                    PIC X(8).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-LATEST                  PIC X(10).
       01  WS-H-USED                    PIC X(10).
       01  WS-H-USED8                   PIC X(8).
       01  WS-H-PRICE                   PIC S9(9)V9(6) COMP-3.
       01  WS-H-SRC                     PIC X(4).
       01  WS-H-RANK                    PIC S9(9) COMP-3.
       01  WS-H-STATUS                  PIC X(16).
       01  WS-H-STALE                   PIC X(2).
       01  WS-H-UNCH                    PIC S9(9) COMP-3.
       01  WS-H-OLD                     PIC S9(9) COMP-3.
       01  WS-D9                        PIC 9(8).
       01  WS-TODAY                     PIC X(21).
       01  WS-E-PRICE                   PIC -(9)9.9(6).
       01  WS-E-OLD                     PIC Z(4)9.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-SECURITY-ID                PIC X(12).
       01  P-AS-OF                      PIC X(8).
       01  P-PRICE                      PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  P-PRICE-DATE                 PIC X(8).
       01  P-SOURCE                     PIC X(4).
       01  P-SOURCE-RANK                PIC S9(1)
                                        SIGN LEADING SEPARATE.
       01  P-STATUS                     PIC X(16).
       01  P-BASIS                      PIC X(12).
       01  P-STALE-FLAG                 PIC X(2).
       01  P-DAYS-OLD                   PIC S9(5)
                                        SIGN LEADING SEPARATE.
       01  P-PENDING                    PIC X(1).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-SECURITY-ID P-AS-OF
               P-PRICE P-PRICE-DATE P-SOURCE P-SOURCE-RANK P-STATUS
               P-BASIS P-STALE-FLAG P-DAYS-OLD P-PENDING
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-PRICE-DATE P-SOURCE P-STATUS P-BASIS
                          P-STALE-FLAG P-RESULT-MSG
           MOVE 'N' TO P-PENDING
           MOVE 0 TO P-PRICE P-SOURCE-RANK P-DAYS-OLD
           MOVE '0000' TO P-RESULT-CODE
           MOVE FUNCTION UPPER-CASE(P-SECURITY-ID) TO WS-H-SEC
           IF WS-H-SEC = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'SECURITY ID IS REQUIRED' TO P-RESULT-MSG
               GOBACK
           END-IF
           MOVE P-AS-OF TO WS-H-ASOF
           IF WS-H-ASOF = SPACES
               MOVE FUNCTION CURRENT-DATE TO WS-TODAY
               MOVE WS-TODAY(1:8) TO WS-H-ASOF
           END-IF
           IF WS-H-ASOF IS NOT NUMERIC
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'AS-OF DATE MUST BE YYYYMMDD' TO P-RESULT-MSG
               GOBACK
           END-IF
           MOVE WS-H-ASOF TO WS-D9
           IF FUNCTION TEST-DATE-YYYYMMDD(WS-D9) NOT = 0
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'AS-OF DATE IS NOT A VALID DATE' TO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 2000-SECURITY
           IF P-RESULT-CODE = '0000'
               PERFORM 2100-LATEST
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-USABLE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-AGE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 5000-ANSWER
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       2000-SECURITY.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_REF.REF_SECURITY
                WHERE SECURITY_ID = TRIM(:WS-H-SEC)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1404' TO P-RESULT-CODE
               STRING 'SECURITY ' DELIMITED BY SIZE
                      WS-H-SEC DELIMITED BY SPACE
                      ' NOT FOUND' DELIMITED BY SIZE
                      INTO P-RESULT-MSG
           END-IF.
      *> NEWEST PRICE ON OR BEFORE THE DATE, WHATEVER ITS STATUS
       2100-LATEST.
           EXEC SQL
               SELECT COUNT(*),
                      COALESCE(CAST(MAX(PRICE_DATE) AS CHAR(10)), ' ')
                 INTO :WS-H-CNT, :WS-H-LATEST
                 FROM WCL_REF.REF_PRICE
                WHERE SECURITY_ID = TRIM(:WS-H-SEC)
                  AND PRICE_DATE <= TO_DATE(:WS-H-ASOF, 'YYYYMMDD')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1404' TO P-RESULT-CODE
               STRING 'REF-BR-020 NO PRICE FOR ' DELIMITED BY SIZE
                      WS-H-SEC DELIMITED BY SPACE
                      ' ON OR BEFORE ' WS-H-ASOF
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
      *> RULE REF-BR-021 A PENDING-REVIEW PRICE IS NEVER USED
       3000-USABLE.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_REF.REF_PRICE
                WHERE SECURITY_ID = TRIM(:WS-H-SEC)
                  AND PRICE_DATE <= TO_DATE(:WS-H-ASOF, 'YYYYMMDD')
                  AND COALESCE(USABLE, 'Y') <> 'N'
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1404' TO P-RESULT-CODE
               STRING 'REF-BR-021 ' DELIMITED BY SIZE
                      WS-H-SEC DELIMITED BY SPACE
                      ' HAS ONLY PENDING-REVIEW PRICES ON OR BEFORE '
                      WS-H-ASOF DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT PRICE, CAST(PRICE_DATE AS CHAR(10)), SOURCE,
                      COALESCE(SOURCE_RANK, 0),
                      COALESCE(STATUS, ' '),
                      COALESCE(STALE_FLAG, ' '),
                      COALESCE(UNCHANGED_DAYS, 0)
                 INTO :WS-H-PRICE, :WS-H-USED, :WS-H-SRC, :WS-H-RANK,
                      :WS-H-STATUS, :WS-H-STALE, :WS-H-UNCH
                 FROM WCL_REF.REF_PRICE
                WHERE SECURITY_ID = TRIM(:WS-H-SEC)
                  AND PRICE_DATE <= TO_DATE(:WS-H-ASOF, 'YYYYMMDD')
                  AND COALESCE(USABLE, 'Y') <> 'N'
                ORDER BY PRICE_DATE DESC
                LIMIT 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF
           STRING WS-H-USED(1:4) WS-H-USED(6:2) WS-H-USED(9:2)
                  DELIMITED BY SIZE INTO WS-H-USED8.
      *> BUSINESS DAYS BETWEEN THE PRICE DATE AND THE AS-OF DATE ON
      *> THE NYSE CALENDAR; CALENDAR DAYS OUTSIDE THE LOADED YEARS
       4000-AGE.
           EXEC SQL
               SELECT COALESCE(
                   (SELECT A.BUS_DAY_SEQ FROM WCL_REF.REF_CALENDAR A
                     WHERE A.CAL_ID = 'NYSE'
                       AND A.CAL_DATE = TO_DATE(:WS-H-ASOF, 'YYYYMMDD'))
                 - (SELECT B.BUS_DAY_SEQ FROM WCL_REF.REF_CALENDAR B
                     WHERE B.CAL_ID = 'NYSE'
                       AND B.CAL_DATE = TO_DATE(:WS-H-USED8,
                                                'YYYYMMDD')),
                   TO_DATE(:WS-H-ASOF, 'YYYYMMDD')
                 - TO_DATE(:WS-H-USED8, 'YYYYMMDD'))
                 INTO :WS-H-OLD
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF.
       5000-ANSWER.
           MOVE WS-H-PRICE  TO P-PRICE
           MOVE WS-H-USED8  TO P-PRICE-DATE
           MOVE WS-H-SRC    TO P-SOURCE
           MOVE WS-H-RANK   TO P-SOURCE-RANK
           MOVE WS-H-STATUS TO P-STATUS
           MOVE WS-H-OLD    TO P-DAYS-OLD
           MOVE WS-H-STALE  TO P-STALE-FLAG
           EVALUATE TRUE
               WHEN WS-H-USED = WS-H-LATEST AND WS-H-USED8 = WS-H-ASOF
                   MOVE 'AS-OF' TO P-BASIS
               WHEN WS-H-USED NOT = WS-H-LATEST
                   MOVE 'PRIOR-USABLE' TO P-BASIS
                   MOVE 'Y' TO P-PENDING
               WHEN OTHER
                   MOVE 'CARRIED-FWD' TO P-BASIS
           END-EVALUATE
      *> RULE REF-BR-023 STALE / FAIR VALUE REVIEW
           IF P-BASIS NOT = 'AS-OF' AND P-STALE-FLAG = SPACES
               MOVE 'ST' TO P-STALE-FLAG
           END-IF
           IF P-BASIS NOT = 'AS-OF' AND WS-H-UNCH + WS-H-OLD >= 10
               MOVE 'FV' TO P-STALE-FLAG
           END-IF
           MOVE WS-H-PRICE TO WS-E-PRICE
           MOVE WS-H-OLD   TO WS-E-OLD
           STRING WS-H-SEC DELIMITED BY SPACE
                  ' ' FUNCTION TRIM(WS-E-PRICE) ' ON ' P-PRICE-DATE
                  ' ' DELIMITED BY SIZE
                  P-BASIS DELIMITED BY SPACE
                  ' (' FUNCTION TRIM(WS-E-OLD) ' BUS DAYS OLD)'
                  DELIMITED BY SIZE INTO P-RESULT-MSG.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
