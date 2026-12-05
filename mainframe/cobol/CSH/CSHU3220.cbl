      *================================================================*
      * CSHU3220 - INTEREST ACCRUAL ENGINE (BALANCE-DAY SEGMENTS)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * SHARED BY CSHB3200 (SWEEP, ACT/365) AND CSHB4200 (MARGIN,      *
      * ACT/360). ADDS AL-BALANCE FOR EACH CALENDAR DAY AFTER          *
      * CA-LAST-ACCR-DATE THROUGH AL-THRU-DATE TO THE OPEN SEGMENT.    *
      * A NEW RATE OR DAY BASIS CLOSES THE SEGMENT FIRST. INTEREST IS  *
      * KEPT AT 6 DP AND ROUNDED TO CENTS ONLY AT POSTING (CSHB3300 /  *
      * CSHB4300), SO A MONTH OF ONE-DAY RUNS GIVES THE SAME RESULT AS *
      * ONE CALCULATION OVER THE MONTH (CSH-EX-2: 13.159038).          *
      * RESULT 00 ACCRUED, 04 NOTHING TO ACCRUE, 12 THRU-DATE OUTSIDE  *
      * THE RECORD'S MONTH OR BAD BASIS CODE.                          *
      * RULES : CSH-BR-012, CSH-BR-021                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHU3220.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-START-INT                 PIC S9(9) COMP.
       01  WS-THRU-INT                  PIC S9(9) COMP.
       01  WS-NDAYS                     PIC S9(5) COMP.
       01  WS-BASIS                     PIC 9(3).
       01  WS-YEAR                      PIC 9(4).
       01  WS-OLD-MTD                   PIC S9(9)V9(6) COMP-3.
       01  WS-SEG-ACCR                  PIC S9(9)V9(6) COMP-3.
       01  WS-BAL-DAYS                  PIC S9(15)V99  COMP-3.
       LINKAGE SECTION.
       COPY CSHCACCR.
       COPY CSHCACL.
       PROCEDURE DIVISION USING CSH-ACCRUAL-REC CSH-ACCR-PARMS.
       0000-MAIN.
           MOVE 0 TO AL-DAYS-ADDED AL-DELTA
           IF AL-THRU-DATE(1:6) NOT = CA-PERIOD
               MOVE '12' TO AL-RESULT
               GOBACK
           END-IF
           IF CA-LAST-ACCR-DATE = 0
               COMPUTE WS-START-INT =
                   FUNCTION INTEGER-OF-DATE(CA-FIRST-ACCR-DATE)
           ELSE
               COMPUTE WS-START-INT =
                   FUNCTION INTEGER-OF-DATE(CA-LAST-ACCR-DATE) + 1
           END-IF
           COMPUTE WS-THRU-INT = FUNCTION INTEGER-OF-DATE(AL-THRU-DATE)
           IF WS-THRU-INT < WS-START-INT
               MOVE '04' TO AL-RESULT
               GOBACK
           END-IF
           COMPUTE WS-NDAYS = WS-THRU-INT - WS-START-INT + 1
      *> RULE CSH-BR-012 ACTUAL/365, 366 IN LEAP YEARS (SWEEP CREDIT)
      *> RULE CSH-BR-021 ACTUAL/360 (MARGIN DEBIT)
           MOVE AL-THRU-DATE(1:4) TO WS-YEAR
           EVALUATE AL-BASIS-CODE
               WHEN 'A360'
                   MOVE 360 TO WS-BASIS
               WHEN 'A365'
                   IF FUNCTION MOD(WS-YEAR, 4) = 0 AND
                      (FUNCTION MOD(WS-YEAR, 100) NOT = 0 OR
                       FUNCTION MOD(WS-YEAR, 400) = 0)
                       MOVE 366 TO WS-BASIS
                   ELSE
                       MOVE 365 TO WS-BASIS
                   END-IF
               WHEN OTHER
                   MOVE '12' TO AL-RESULT
                   GOBACK
           END-EVALUATE
           MOVE CA-MTD-ACCR TO WS-OLD-MTD
           IF CA-DAYS > 0 AND
              (AL-RATE NOT = CA-SEG-RATE OR WS-BASIS NOT = CA-SEG-BASIS)
               PERFORM 1000-CLOSE-SEGMENT
           END-IF
           MOVE AL-RATE  TO CA-SEG-RATE
           MOVE WS-BASIS TO CA-SEG-BASIS
           COMPUTE WS-BAL-DAYS = AL-BALANCE * WS-NDAYS
           ADD WS-BAL-DAYS TO CA-SEG-BAL-DAYS
           ADD WS-NDAYS TO CA-DAYS
           PERFORM 2000-SEG-ACCRUAL
           COMPUTE CA-MTD-ACCR = CA-CLOSED-ACCR + WS-SEG-ACCR
           IF CA-FIRST-ACCR-DATE = 0
               COMPUTE CA-FIRST-ACCR-DATE =
                   FUNCTION DATE-OF-INTEGER(WS-START-INT)
           END-IF
           MOVE AL-THRU-DATE TO CA-LAST-ACCR-DATE
           MOVE AL-BALANCE   TO CA-LAST-BAL
           MOVE WS-NDAYS     TO AL-DAYS-ADDED
           COMPUTE AL-DELTA = CA-MTD-ACCR - WS-OLD-MTD
           MOVE '00' TO AL-RESULT
           GOBACK.
       1000-CLOSE-SEGMENT.
           PERFORM 2000-SEG-ACCRUAL
           ADD WS-SEG-ACCR TO CA-CLOSED-ACCR
           MOVE 0 TO CA-SEG-BAL-DAYS.
       2000-SEG-ACCRUAL.
           IF CA-SEG-BASIS = 0
               MOVE 0 TO WS-SEG-ACCR
           ELSE
               COMPUTE WS-SEG-ACCR ROUNDED =
                   CA-SEG-BAL-DAYS * CA-SEG-RATE / 100 / CA-SEG-BASIS
           END-IF.
