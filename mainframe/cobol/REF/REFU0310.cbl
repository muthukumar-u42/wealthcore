      *================================================================*
      * PROGRAM : REFU0310                                             *
      * TITLE   : COUPON SCHEDULE - PREVIOUS/NEXT COUPON FOR A DATE     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * STEPS BACK FROM MATURITY BY 12/FREQ MONTHS UNTIL THE COUPON     *
      * DATE IS ON OR BEFORE THE AS-OF (SETTLEMENT) DATE. EOM BONDS     *
      * KEEP THE LAST DAY OF THE MONTH. USED FOR AI AND YIELD (DSC/E).  *
      * RULES: REF-BR-033 (ACCRUAL START), REF-BR-036 (DSC, E)          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFU0310.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CPN.
           05  WS-CY                    PIC 9(4).
           05  WS-CM                    PIC 9(2).
           05  WS-CD                    PIC 9(2).
       01  WS-CPN-N REDEFINES WS-CPN    PIC 9(8).
       01  WS-MAT-DAY                   PIC 9(2).
       01  WS-MONTHS                    PIC S9(3) COMP.
       01  WS-PREV-N                    PIC 9(8).
       01  WS-MM                        PIC S9(4) COMP.
       01  WS-GUARD                     PIC S9(4) COMP.
       01  WS-TEST                      PIC 9(8).
       01  WS-INT                       PIC S9(9) COMP.
       LINKAGE SECTION.
       COPY REFCCPLK.
       PROCEDURE DIVISION USING REF-COUPON-PARMS.
       0000-MAIN.
           MOVE '00' TO CP-RESULT
           MOVE 0 TO CP-REMAINING-CPNS
           IF CP-COUPON-FREQ = 0 OR CP-MATURITY-DATE = 0
               MOVE '10' TO CP-RESULT
               GOBACK
           END-IF
           COMPUTE WS-MONTHS = 12 / CP-COUPON-FREQ
           MOVE CP-MATURITY-DATE TO WS-CPN-N
           MOVE WS-CD TO WS-MAT-DAY
           MOVE CP-MATURITY-DATE TO CP-NEXT-COUPON
           MOVE 0 TO WS-GUARD
           PERFORM UNTIL WS-CPN-N <= CP-AS-OF-DATE OR WS-GUARD > 400
               MOVE WS-CPN-N TO CP-NEXT-COUPON
               ADD 1 TO CP-REMAINING-CPNS
               PERFORM 1000-STEP-BACK
               ADD 1 TO WS-GUARD
           END-PERFORM
           MOVE WS-CPN-N TO CP-PREV-COUPON
           GOBACK.
       1000-STEP-BACK.
           COMPUTE WS-MM = WS-CM - WS-MONTHS
           IF WS-MM <= 0
               ADD 12 TO WS-MM
               SUBTRACT 1 FROM WS-CY
           END-IF
           MOVE WS-MM TO WS-CM
           MOVE WS-MAT-DAY TO WS-CD
           IF CP-EOM-FLAG = 'Y'
               MOVE 31 TO WS-CD
           END-IF
      *    CLAMP THE DAY TO THE LAST VALID DAY OF THE TARGET MONTH
           PERFORM UNTIL FUNCTION TEST-DATE-YYYYMMDD(WS-CPN-N) = 0
               SUBTRACT 1 FROM WS-CD
           END-PERFORM.
