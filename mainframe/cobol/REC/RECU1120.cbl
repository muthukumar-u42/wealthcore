      *================================================================*
      * RECU1120 - RECON TOLERANCE EVALUATOR                           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * REC-BR-010: TL-TYPE A = ABSOLUTE |A - B| <= TOL (QUANTITY,     *
      * CASH, NET AMOUNT, ACCRUED INTEREST; TOL 0 = EXACT).            *
      * TL-TYPE P = RELATIVE |A - B| / |A| X 100 <= TOL PERCENT, SIDE A*
      * IS THE REFERENCE (PRICE: REF VS CUSTODIAN, REC-EX-3:           *
      * 42.30 VS 42.10 = 0.473% IN; 42.30 VS 42.00 = 0.709% OUT).      *
      * A = 0 WITH B NOT 0 UNDER TYPE P IS ALWAYS OUT OF TOLERANCE.    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECU1120.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-ABS-DIFF                  PIC S9(13)V9(6) COMP-3.
       LINKAGE SECTION.
       COPY RECCTOLL.
       PROCEDURE DIVISION USING REC-TOL-PARMS.
       0000-MAIN.
           COMPUTE TL-DIFF = TL-VAL-A - TL-VAL-B
           COMPUTE WS-ABS-DIFF = FUNCTION ABS(TL-DIFF)
           MOVE 0 TO TL-PCT
           MOVE 'N' TO TL-WITHIN
           EVALUATE TL-TYPE
               WHEN 'P'
                   IF TL-VAL-A = 0
                       IF TL-VAL-B = 0
                           MOVE 'Y' TO TL-WITHIN
                       END-IF
                   ELSE
                       COMPUTE TL-PCT ROUNDED =
                           WS-ABS-DIFF * 100 / FUNCTION ABS(TL-VAL-A)
                       IF TL-PCT <= TL-TOL
                           MOVE 'Y' TO TL-WITHIN
                       END-IF
                   END-IF
               WHEN OTHER
                   IF WS-ABS-DIFF <= TL-TOL
                       MOVE 'Y' TO TL-WITHIN
                   END-IF
           END-EVALUATE
           GOBACK.
