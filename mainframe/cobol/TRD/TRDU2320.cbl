      *================================================================*
      * PROGRAM : TRDU2320                                             *
      * TITLE   : FINRA TRADING ACTIVITY FEE (TAF)                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * EQUITY: CEIL-TO-CENT(QTY X TAF_PER_SHARE), CAPPED AT TAF_MAX.   *
      * BONDS : CEIL-TO-CENT(BONDS X TAF_PER_BOND), CAPPED AT           *
      *         TAF_BOND_MAX. SELLS ONLY. PARAMETERS FROM REF.          *
      * RULES: TRD-BR-034 (GS-08 CAP: 60,000 SH -> 8.30)                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDU2320.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-UNITS                     PIC S9(13)V9(4)  COMP-3.
       01  WS-RATE                      PIC S9(9)V9(8)   COMP-3.
       01  WS-CAP                       PIC S9(9)V9(8)   COMP-3.
       01  WS-RAW-CENTS                 PIC S9(13)V9(10) COMP-3.
       01  WS-INT-CENTS                 PIC S9(13)       COMP-3.
       COPY REFCPLNK.
       LINKAGE SECTION.
       01  TAF-PARMS.
           05  TF-SIDE                  PIC X(2).
           05  TF-COVERED               PIC X(1).
           05  TF-ASSET-CLASS           PIC X(2).
           05  TF-TRADE-DATE            PIC 9(8).
           05  TF-QTY                   PIC S9(13)V9(4) COMP-3.
           05  TF-FEE                   PIC S9(7)V99    COMP-3.
           05  TF-RESULT                PIC X(2).
       PROCEDURE DIVISION USING TAF-PARMS.
       0000-MAIN.
           MOVE 0 TO TF-FEE
           MOVE '00' TO TF-RESULT
           IF (TF-SIDE NOT = 'S ' AND TF-SIDE NOT = 'SS')
               GOBACK
           END-IF
           MOVE TF-TRADE-DATE TO PP-AS-OF-DATE
      *> RULE TRD-BR-034 BONDS USE A SEPARATE PER-BOND RATE AND CAP
           IF TF-ASSET-CLASS = 'CB'
               COMPUTE WS-UNITS = TF-QTY / 1000
               MOVE 'TAF_PER_BOND' TO PP-PARAM-ID
               CALL 'REFU0400' USING REF-PARM-PARMS
               MOVE PP-VALUE TO WS-RATE
               MOVE 'TAF_BOND_MAX' TO PP-PARAM-ID
               CALL 'REFU0400' USING REF-PARM-PARMS
               MOVE PP-VALUE TO WS-CAP
           ELSE
               IF TF-COVERED NOT = 'Y'
                   GOBACK
               END-IF
               MOVE TF-QTY TO WS-UNITS
               MOVE 'TAF_PER_SHARE' TO PP-PARAM-ID
               CALL 'REFU0400' USING REF-PARM-PARMS
               MOVE PP-VALUE TO WS-RATE
               MOVE 'TAF_MAX' TO PP-PARAM-ID
               CALL 'REFU0400' USING REF-PARM-PARMS
               MOVE PP-VALUE TO WS-CAP
           END-IF
           IF NOT PP-OK
               MOVE PP-RESULT TO TF-RESULT
               GOBACK
           END-IF
           COMPUTE WS-RAW-CENTS = WS-UNITS * WS-RATE * 100
           MOVE WS-RAW-CENTS TO WS-INT-CENTS
           IF WS-RAW-CENTS > WS-INT-CENTS
               ADD 1 TO WS-INT-CENTS
           END-IF
           COMPUTE TF-FEE = WS-INT-CENTS / 100
           IF TF-FEE > WS-CAP
               MOVE WS-CAP TO TF-FEE
           END-IF
           GOBACK.
