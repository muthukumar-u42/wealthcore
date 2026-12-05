      *================================================================*
      * PROGRAM : REFU0010                                             *
      * TITLE   : BUSINESS-DAY CALENDAR SERVICES (ADD-BUS-DAYS ETC.)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALENDAR KSDS WCx.REF.CALENDAR.KSDS (DD REFCAL), KEY CAL-ID +   *
      * DATE. CALENDARS: NYSE (EQUITIES/ETF/FUNDS), SIFMA (BONDS).      *
      * NO PROGRAM MAY HARD-CODE HOLIDAYS (WC-CAL-002).                 *
      * SHARED BY BATCH, CICS AND STORED PROCEDURE REFSP010.           *
      * RULES: WC-CAL-001, WC-CAL-002, REF-BR-010, REF-BR-011,         *
      *        REF-BR-012                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFU0010.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CAL-FILE ASSIGN TO REFCAL
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS CAF-KEY
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  CAL-FILE.
       01  CAL-FREC.
           05  CAF-KEY                  PIC X(13).
           05  FILLER                   PIC X(67).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-OPEN                      PIC X(1) VALUE 'N'.
       01  WS-INT                       PIC S9(9) COMP.
       01  WS-INT-END                   PIC S9(9) COMP.
       01  WS-DATE                      PIC 9(8).
       01  WS-STEP                      PIC S9(1) COMP.
       01  WS-REMAIN                    PIC S9(5) COMP.
       01  WS-GUARD                     PIC S9(5) COMP.
       COPY REFCCAL.
       LINKAGE SECTION.
       COPY WCCALLNK.
       PROCEDURE DIVISION USING WC-CAL-PARMS.
       0000-MAIN.
           MOVE '00' TO CL-RESULT
           IF WS-OPEN = 'N'
               OPEN INPUT CAL-FILE
               IF WS-FS NOT = '00'
                   MOVE '35' TO CL-RESULT
                   GOBACK
               END-IF
               MOVE 'Y' TO WS-OPEN
           END-IF
           IF CL-CALENDAR-ID = SPACES
               MOVE 'NYSE ' TO CL-CALENDAR-ID
           END-IF
           EVALUATE TRUE
               WHEN CL-FN-ADD   PERFORM 1000-ADD-BUS-DAYS
               WHEN CL-FN-PRIOR
                   MOVE -1 TO CL-DAYS
                   PERFORM 1000-ADD-BUS-DAYS
               WHEN CL-FN-ISBD  PERFORM 2000-INFO
               WHEN CL-FN-INFO  PERFORM 2000-INFO
               WHEN CL-FN-COUNT PERFORM 3000-COUNT
               WHEN OTHER       MOVE '99' TO CL-RESULT
           END-EVALUATE
           GOBACK.
      *----------------------------------------------------------------*
      *> RULE REF-BR-010 STEP ONE CALENDAR DAY AT A TIME, COUNTING ONLY
      *> DAYS FLAGGED IS-BUS-DAY = 'Y' IN THE REQUESTED CALENDAR.
      *> RULE REF-BR-011 A NON-BUSINESS START DATE IS FIRST ROLLED
      *> FORWARD (AS-OF TRADES) BEFORE COUNTING FORWARD.
      *----------------------------------------------------------------*
       1000-ADD-BUS-DAYS.
           COMPUTE WS-INT = FUNCTION INTEGER-OF-DATE(CL-DATE-IN)
           MOVE CL-DATE-IN TO WS-DATE
           IF CL-DAYS > 0
               PERFORM 8000-READ-DAY
               PERFORM UNTIL CA-IS-BUS-DAY = 'Y' OR CL-RESULT
                             NOT = '00'
                   ADD 1 TO WS-INT
                   COMPUTE WS-DATE = FUNCTION DATE-OF-INTEGER(WS-INT)
                   PERFORM 8000-READ-DAY
               END-PERFORM
               MOVE 1 TO WS-STEP
               MOVE CL-DAYS TO WS-REMAIN
           ELSE
               MOVE -1 TO WS-STEP
               COMPUTE WS-REMAIN = 0 - CL-DAYS
           END-IF
           MOVE 0 TO WS-GUARD
           PERFORM UNTIL WS-REMAIN = 0 OR CL-RESULT NOT = '00'
               ADD WS-STEP TO WS-INT
               COMPUTE WS-DATE = FUNCTION DATE-OF-INTEGER(WS-INT)
               PERFORM 8000-READ-DAY
               IF CA-IS-BUS-DAY = 'Y'
                   SUBTRACT 1 FROM WS-REMAIN
               END-IF
               ADD 1 TO WS-GUARD
               IF WS-GUARD > 3000
                   MOVE '98' TO CL-RESULT
               END-IF
           END-PERFORM
           MOVE WS-DATE TO CL-DATE-OUT
           PERFORM 2100-SET-FLAGS.
      *> RULE REF-BR-012 MONTH/QUARTER/YEAR-END FLAGS = LAST BUSINESS
      *> DAY OF THE PERIOD (PRE-COMPUTED BY REFB1500 INTO THE CALENDAR)
       2000-INFO.
           MOVE CL-DATE-IN TO WS-DATE
           PERFORM 8000-READ-DAY
           MOVE WS-DATE TO CL-DATE-OUT
           PERFORM 2100-SET-FLAGS.
       2100-SET-FLAGS.
           MOVE CA-IS-BUS-DAY  TO CL-IS-BUS-DAY
           MOVE CA-EARLY-CLOSE TO CL-EARLY-CLOSE
           MOVE CA-MONTH-END   TO CL-MONTH-END
           MOVE CA-QTR-END     TO CL-QTR-END
           MOVE CA-YEAR-END    TO CL-YEAR-END.
      *> BUSINESS DAYS AFTER DATE-IN UP TO AND INCLUDING DATE-IN-2
      *> (USED FOR FAIL AGE, BREAK AGE AND HOLDING-PERIOD REPORTS)
       3000-COUNT.
           MOVE 0 TO CL-COUNT-OUT
           COMPUTE WS-INT = FUNCTION INTEGER-OF-DATE(CL-DATE-IN)
           COMPUTE WS-INT-END = FUNCTION INTEGER-OF-DATE(CL-DATE-IN-2)
           PERFORM UNTIL WS-INT >= WS-INT-END OR CL-RESULT NOT = '00'
               ADD 1 TO WS-INT
               COMPUTE WS-DATE = FUNCTION DATE-OF-INTEGER(WS-INT)
               PERFORM 8000-READ-DAY
               IF CA-IS-BUS-DAY = 'Y'
                   ADD 1 TO CL-COUNT-OUT
               END-IF
           END-PERFORM.
       8000-READ-DAY.
           MOVE CL-CALENDAR-ID TO CA-CAL-ID
           MOVE WS-DATE        TO CA-DATE
           MOVE CA-KEY         TO CAF-KEY
           READ CAL-FILE INTO REF-CALENDAR-REC
               INVALID KEY
                   MOVE '23' TO CL-RESULT
                   MOVE 'N'  TO CA-IS-BUS-DAY
           END-READ.
