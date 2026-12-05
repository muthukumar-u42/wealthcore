      *================================================================*
      * PROGRAM : TRDU2310                                             *
      * TITLE   : SEC SECTION 31 TRANSACTION FEE                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * FEE = CEIL-TO-CENT(PRINCIPAL X RATE / 1,000,000) ON SELLS OF    *
      * COVERED SECURITIES. RATE = REF PARAMETER SEC31_RATE BY TRADE    *
      * DATE (ILLUSTRATIVE 27.80 PER MILLION, ASSUMPTION A-03).         *
      * RULES: TRD-BR-033, WC-NUM-001 (REGULATORY FEES ROUND UP)        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDU2310.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-RAW-CENTS                 PIC S9(13)V9(10) COMP-3.
       01  WS-INT-CENTS                 PIC S9(13)       COMP-3.
       COPY REFCPLNK.
       LINKAGE SECTION.
       01  SEC-FEE-PARMS.
           05  SF-SIDE                  PIC X(2).
           05  SF-COVERED               PIC X(1).
           05  SF-TRADE-DATE            PIC 9(8).
           05  SF-PRINCIPAL             PIC S9(13)V99   COMP-3.
           05  SF-FEE                   PIC S9(7)V99    COMP-3.
           05  SF-RESULT                PIC X(2).
       PROCEDURE DIVISION USING SEC-FEE-PARMS.
      *> RULE TRD-BR-033 SELLS (S, SS) OF COVERED SECURITIES ONLY
       0000-MAIN.
           MOVE 0 TO SF-FEE
           MOVE '00' TO SF-RESULT
           IF (SF-SIDE NOT = 'S ' AND SF-SIDE NOT = 'SS')
              OR SF-COVERED NOT = 'Y'
               GOBACK
           END-IF
           MOVE 'SEC31_RATE' TO PP-PARAM-ID
           MOVE SF-TRADE-DATE TO PP-AS-OF-DATE
           CALL 'REFU0400' USING REF-PARM-PARMS
           IF NOT PP-OK
               MOVE PP-RESULT TO SF-RESULT
               GOBACK
           END-IF
      *> RULE WC-NUM-001 REGULATORY FEES ROUND UP TO THE NEXT CENT
           COMPUTE WS-RAW-CENTS = SF-PRINCIPAL * PP-VALUE / 10000
           MOVE WS-RAW-CENTS TO WS-INT-CENTS
           IF WS-RAW-CENTS > WS-INT-CENTS
               ADD 1 TO WS-INT-CENTS
           END-IF
           COMPUTE SF-FEE = WS-INT-CENTS / 100
           GOBACK.
