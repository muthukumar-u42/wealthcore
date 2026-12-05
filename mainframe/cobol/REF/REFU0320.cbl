      *================================================================*
      * REFU0320 - BOND YIELD TO REDEMPTION (STREET CONVENTION)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * SOLVES  DIRTY = SUM C/F / (1+Y/F)**(K-1+W) + R / (1+Y/F)**(N-1+W)*
      * FOR Y BY BISECTION ON [-0.50, 2.00] (80 ITERATIONS, TOLERANCE  *
      * FAR BELOW 0.00005%). W = DSC / E (DAYS SETTLE->NEXT COUPON OVER *
      * THE COUPON PERIOD) USING THE BOND'S DAY COUNT (REFU0300) AND    *
      * THE COUPON SCHEDULE (REFU0310). USED FOR CONFIRMS (TRD-BR-050,  *
      * YTM / YIELD-TO-WORST) AND POS CONSTANT-YIELD AMORTISATION.      *
      * RULES : TRD-BR-050, REF-BR-030, POS-BR-060                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFU0320.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-C                         PIC S9(5)V9(13) COMP-3.
       01  WS-F                         PIC S9(5)V9(13) COMP-3.
       01  WS-W                         PIC S9(5)V9(13) COMP-3.
       01  WS-N                         PIC S9(5)V9(13) COMP-3.
       01  WS-R                         PIC S9(5)V9(13) COMP-3.
       01  WS-DIRTY                     PIC S9(5)V9(13) COMP-3.
       01  WS-LO                        PIC S9(5)V9(13) COMP-3.
       01  WS-HI                        PIC S9(5)V9(13) COMP-3.
       01  WS-MID                       PIC S9(5)V9(13) COMP-3.
       01  WS-PV                        PIC S9(5)V9(13) COMP-3.
       01  WS-PV-LO                     PIC S9(5)V9(13) COMP-3.
       01  WS-Y                         PIC S9(5)V9(13) COMP-3.
       01  WS-BASE                      PIC S9(5)V9(13) COMP-3.
       01  WS-LNB                       PIC S9(5)V9(13) COMP-3.
       01  WS-EXPN                      PIC S9(5)V9(13) COMP-3.
       01  WS-DISC                      PIC S9(5)V9(13) COMP-3.
       01  WS-K                         PIC S9(4) COMP.
       01  WS-KP                        PIC S9(4) COMP-3.
       01  WS-IT                        PIC S9(4) COMP.
       01  WS-A                         PIC S9(5) COMP-3.
       01  WS-E                         PIC S9(5) COMP-3.
       01  WS-PCT                       PIC S9(5)V9(8) COMP-3.
       COPY REFCCPLK.
       COPY REFCDCNT.
       LINKAGE SECTION.
       COPY REFCYLD.
       PROCEDURE DIVISION USING REF-YIELD-PARMS.
       0000-MAIN.
           MOVE '00' TO YL-RESULT
           MOVE 0 TO YL-YIELD-PCT YL-AI-PER-100 YL-PERIODS
           IF YL-COUPON-FREQ = 0 OR YL-REDEMP-DATE <= YL-SETTLE-DATE
               MOVE '10' TO YL-RESULT
               GOBACK
           END-IF
           INITIALIZE REF-COUPON-PARMS
           MOVE YL-REDEMP-DATE TO CP-MATURITY-DATE
           MOVE YL-COUPON-FREQ TO CP-COUPON-FREQ
           MOVE YL-EOM-FLAG    TO CP-EOM-FLAG
           MOVE YL-SETTLE-DATE TO CP-AS-OF-DATE
           CALL 'REFU0310' USING REF-COUPON-PARMS
           MOVE CP-REMAINING-CPNS TO YL-PERIODS
      *    ACCRUED DAYS A AND PERIOD LENGTH E ON THE BOND'S CONVENTION
           INITIALIZE REF-DAYCOUNT-PARMS
           MOVE YL-DAY-COUNT     TO DC-CONVENTION
           MOVE YL-EOM-FLAG      TO DC-EOM-FLAG
           MOVE 'N'              TO DC-FLAT-FLAG
           MOVE CP-PREV-COUPON   TO DC-START-DATE
           MOVE YL-SETTLE-DATE   TO DC-END-DATE
           MOVE CP-NEXT-COUPON   TO DC-PERIOD-END-DATE
           MOVE 100              TO DC-FACE
           MOVE YL-COUPON-RATE   TO DC-COUPON-RATE
           MOVE YL-COUPON-FREQ   TO DC-COUPON-FREQ
           CALL 'REFU0300' USING REF-DAYCOUNT-PARMS
           MOVE DC-DAYS        TO WS-A
           MOVE DC-PERIOD-DAYS TO WS-E
           IF WS-E = 0
               MOVE '10' TO YL-RESULT
               GOBACK
           END-IF
           COMPUTE YL-AI-PER-100 ROUNDED =
               100 * YL-COUPON-RATE / YL-COUPON-FREQ * WS-A / WS-E
           COMPUTE WS-F = YL-COUPON-FREQ
           MOVE YL-COUPON-RATE TO WS-C
           COMPUTE WS-C = WS-C * 100 / WS-F
           COMPUTE WS-W = (WS-E - WS-A) / WS-E
           COMPUTE WS-N = CP-REMAINING-CPNS
           COMPUTE WS-R = YL-REDEMP-VALUE
           COMPUTE WS-DIRTY = YL-CLEAN-PRICE + YL-AI-PER-100
           MOVE -0.5 TO WS-LO
           MOVE 2.0  TO WS-HI
           MOVE WS-LO TO WS-Y
           PERFORM 1000-PV
           MOVE WS-PV TO WS-PV-LO
           MOVE WS-HI TO WS-Y
           PERFORM 1000-PV
           IF (WS-PV-LO - WS-DIRTY) * (WS-PV - WS-DIRTY) > 0
               MOVE '10' TO YL-RESULT
               GOBACK
           END-IF
           PERFORM VARYING WS-IT FROM 1 BY 1 UNTIL WS-IT > 80
               COMPUTE WS-MID = (WS-LO + WS-HI) / 2
               MOVE WS-MID TO WS-Y
               PERFORM 1000-PV
      *        PV FALLS AS YIELD RISES
               IF WS-PV > WS-DIRTY
                   MOVE WS-MID TO WS-LO
               ELSE
                   MOVE WS-MID TO WS-HI
               END-IF
           END-PERFORM
           COMPUTE WS-PCT = (WS-LO + WS-HI) / 2 * 100
           COMPUTE YL-YIELD-PCT ROUNDED = WS-PCT
           GOBACK.
       1000-PV.
      *    BASE ** X EVALUATED AS EXP(X * LN(BASE)) IN 13-DP DECIMAL (KEEPS PRODUCTS INSIDE 31 DIGITS)
           COMPUTE WS-BASE = 1 + WS-Y / WS-F
           COMPUTE WS-LNB = FUNCTION LOG(WS-BASE)
           MOVE 0 TO WS-PV
           PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > CP-REMAINING-CPNS
      *        (PERIOD INDEX MOVED TO DECIMAL FIRST: MIXING THE BINARY
      *        LOOP INDEX INTO THIS EXPRESSION IS NOT PORTABLE)
               MOVE WS-K TO WS-KP
               COMPUTE WS-EXPN = (WS-W + WS-KP - 1) * WS-LNB
               COMPUTE WS-DISC = FUNCTION EXP(WS-EXPN)
               COMPUTE WS-PV = WS-PV + WS-C / WS-DISC
           END-PERFORM
           COMPUTE WS-EXPN = (WS-W + WS-N - 1) * WS-LNB
           COMPUTE WS-DISC = FUNCTION EXP(WS-EXPN)
           COMPUTE WS-PV = WS-PV + WS-R / WS-DISC.
