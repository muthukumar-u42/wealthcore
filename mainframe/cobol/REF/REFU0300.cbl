      *================================================================*
      * PROGRAM : REFU0300                                             *
      * TITLE   : DAY-COUNT CONVENTIONS AND ACCRUED INTEREST            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CONVENTIONS: '3036' 30/360 US BOND BASIS, 'AAIC' ACTUAL/ACTUAL  *
      * (ICMA), 'A360' ACTUAL/360, 'A365' ACTUAL/365 FIXED.            *
      * SHARED BY TRDB2100 (TRADE AI), REFSP013 AND POSB3600.          *
      * RULES: REF-BR-030, REF-BR-031, REF-BR-032, REF-BR-033,         *
      *        REF-BR-035                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFU0300.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-D1.
           05  WS-Y1                    PIC 9(4).
           05  WS-M1                    PIC 9(2).
           05  WS-DD1                   PIC 9(2).
       01  WS-D1-N REDEFINES WS-D1      PIC 9(8).
       01  WS-D2.
           05  WS-Y2                    PIC 9(4).
           05  WS-M2                    PIC 9(2).
           05  WS-DD2                   PIC 9(2).
       01  WS-D2-N REDEFINES WS-D2      PIC 9(8).
       01  WS-DAY1                      PIC S9(3) COMP.
       01  WS-DAY2                      PIC S9(3) COMP.
       01  WS-NEXT-DAY                  PIC 9(8).
       01  WS-INT                       PIC S9(9) COMP.
       01  WS-AI-WORK                   PIC S9(13)V9(10) COMP-3.
       LINKAGE SECTION.
       COPY REFCDCNT.
       PROCEDURE DIVISION USING REF-DAYCOUNT-PARMS.
       0000-MAIN.
           MOVE '00' TO DC-RESULT
           MOVE 0 TO DC-DAYS DC-PERIOD-DAYS DC-ACCRUED
      *> RULE REF-BR-035 FLAT-TRADING / DEFAULTED BONDS ACCRUE NOTHING
           IF DC-FLAT-FLAG = 'Y'
               GOBACK
           END-IF
           MOVE DC-START-DATE TO WS-D1-N
           MOVE DC-END-DATE   TO WS-D2-N
           EVALUATE TRUE
               WHEN DC-30-360  PERFORM 1000-THIRTY-360
               WHEN DC-ACT-ACT PERFORM 2000-ACT-ACT
               WHEN DC-ACT-360 PERFORM 3000-ACT-360
               WHEN DC-ACT-365 PERFORM 4000-ACT-365
               WHEN OTHER      MOVE '99' TO DC-RESULT
           END-EVALUATE
           GOBACK.
      *----------------------------------------------------------------*
      *> RULE REF-BR-030 30/360: DAYS = 360(Y2-Y1)+30(M2-M1)+(D2-D1);
      *> D1 = MIN(D1,30); IF D1 = 30 AND D2 = 31 THEN D2 = 30; IF D1 IS
      *> THE LAST DAY OF FEBRUARY AND THE EOM FLAG IS Y THEN D1 = 30.
      *> RULE REF-BR-033 ACCRUE FROM LAST COUPON (INCLUSIVE) TO SETTLE
      *> (EXCLUSIVE), ROUNDED HALF-UP TO THE CENT ONCE PER TRADE.
      *----------------------------------------------------------------*
       1000-THIRTY-360.
           MOVE WS-DD1 TO WS-DAY1
           MOVE WS-DD2 TO WS-DAY2
           IF DC-EOM-FLAG = 'Y' AND WS-M1 = 2
               COMPUTE WS-INT = FUNCTION INTEGER-OF-DATE(WS-D1-N) + 1
               COMPUTE WS-NEXT-DAY = FUNCTION DATE-OF-INTEGER(WS-INT)
               IF WS-NEXT-DAY(5:2) = '03'
                   MOVE 30 TO WS-DAY1
               END-IF
           END-IF
           IF WS-DAY1 > 30
               MOVE 30 TO WS-DAY1
           END-IF
           IF WS-DAY1 = 30 AND WS-DAY2 = 31
               MOVE 30 TO WS-DAY2
           END-IF
           COMPUTE DC-DAYS = 360 * (WS-Y2 - WS-Y1)
                           + 30 * (WS-M2 - WS-M1)
                           + (WS-DAY2 - WS-DAY1)
           IF DC-COUPON-FREQ > 0
               COMPUTE DC-PERIOD-DAYS = 360 / DC-COUPON-FREQ
           END-IF
           COMPUTE WS-AI-WORK = DC-FACE * DC-COUPON-RATE * DC-DAYS
                              / 360
           COMPUTE DC-ACCRUED ROUNDED = WS-AI-WORK.
      *----------------------------------------------------------------*
      *> RULE REF-BR-031 ACT/ACT (ICMA): AI = FACE X (C/F) X DAYS FROM
      *> LAST COUPON TO SETTLEMENT / DAYS IN THE COUPON PERIOD
      *----------------------------------------------------------------*
       2000-ACT-ACT.
           COMPUTE DC-DAYS = FUNCTION INTEGER-OF-DATE(DC-END-DATE)
                           - FUNCTION INTEGER-OF-DATE(DC-START-DATE)
           COMPUTE DC-PERIOD-DAYS =
                   FUNCTION INTEGER-OF-DATE(DC-PERIOD-END-DATE)
                 - FUNCTION INTEGER-OF-DATE(DC-START-DATE)
           IF DC-PERIOD-DAYS <= 0 OR DC-COUPON-FREQ = 0
               MOVE '10' TO DC-RESULT
           ELSE
               COMPUTE WS-AI-WORK = DC-FACE * DC-COUPON-RATE
                                  / DC-COUPON-FREQ * DC-DAYS
                                  / DC-PERIOD-DAYS
               COMPUTE DC-ACCRUED ROUNDED = WS-AI-WORK
           END-IF.
      *> RULE REF-BR-032 ACT/360 MONEY MARKET AND CDS
       3000-ACT-360.
           COMPUTE DC-DAYS = FUNCTION INTEGER-OF-DATE(DC-END-DATE)
                           - FUNCTION INTEGER-OF-DATE(DC-START-DATE)
           MOVE 360 TO DC-PERIOD-DAYS
           COMPUTE WS-AI-WORK = DC-FACE * DC-COUPON-RATE * DC-DAYS
                              / 360
           COMPUTE DC-ACCRUED ROUNDED = WS-AI-WORK.
      *> RULE REF-BR-032 ACT/365 FIXED (SWEEP/MARGIN WHERE SPECIFIED)
       4000-ACT-365.
           COMPUTE DC-DAYS = FUNCTION INTEGER-OF-DATE(DC-END-DATE)
                           - FUNCTION INTEGER-OF-DATE(DC-START-DATE)
           MOVE 365 TO DC-PERIOD-DAYS
           COMPUTE WS-AI-WORK = DC-FACE * DC-COUPON-RATE * DC-DAYS
                              / 365
           COMPUTE DC-ACCRUED ROUNDED = WS-AI-WORK.
