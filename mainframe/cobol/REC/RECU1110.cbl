      *================================================================*
      * RECU1110 - RECON MATCH KEY BUILDER                             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLED BY THE RECON EXTRACTORS SO BOTH SIDES OF A RECON BUILD  *
      * THE SAME NORMALISED KEY (REC-BR-011):                          *
      *   TS TRADE VS STREET  TRADE DATE + CUSIP + B/S + QTY + CONTRA  *
      *   PO POSITION         ACCOUNT OR LOCATION + CUSIP              *
      *   CA CASH             ACCOUNT + VALUE DATE + AMOUNT + REFERENCE*
      * SIDE CODES ARE FOLDED TO THE STREET DIRECTION (B, BC -> B;     *
      * S, SS, SL -> S); QUANTITY/AMOUNT ARE EDITED UNSIGNED, FIXED    *
      * WIDTH, SO A BYTE COMPARE OF TWO KEYS IS A FIELD COMPARE.       *
      * RC 8 = UNKNOWN KEY TYPE (KEY RETURNED AS SPACES).              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECU1110.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-SIDE                      PIC X(1).
       01  WS-QTY-ED                    PIC 9(13).9(4).
       01  WS-AMT-ED                    PIC 9(13).99.
       01  WS-ABS-QTY                   PIC S9(13)V9(4) COMP-3.
       01  WS-ABS-AMT                   PIC S9(13)V99   COMP-3.
       LINKAGE SECTION.
       COPY RECCKEYL.
       PROCEDURE DIVISION USING REC-KEY-PARMS.
       0000-MAIN.
           MOVE SPACES TO KB-KEY-OUT
           MOVE 0 TO KB-RC
           EVALUATE KB-KEY-TYPE
               WHEN 'TS'
                   PERFORM 1000-TRADE-STREET
               WHEN 'PO'
                   PERFORM 2000-POSITION
               WHEN 'CA'
                   PERFORM 3000-CASH
               WHEN OTHER
                   MOVE 8 TO KB-RC
           END-EVALUATE
           GOBACK.
      *> RULE REC-BR-011 TRADE VS STREET KEY
       1000-TRADE-STREET.
           EVALUATE KB-SIDE
               WHEN 'B '
               WHEN 'BC'
                   MOVE 'B' TO WS-SIDE
               WHEN OTHER
                   MOVE 'S' TO WS-SIDE
           END-EVALUATE
           COMPUTE WS-ABS-QTY = FUNCTION ABS(KB-QTY)
           MOVE WS-ABS-QTY TO WS-QTY-ED
           STRING KB-TRADE-DATE KB-CUSIP WS-SIDE WS-QTY-ED KB-CONTRA
               DELIMITED BY SIZE INTO KB-KEY-OUT.
      *> RULE REC-BR-011 POSITION KEY (ACCOUNT, OR LOCATION, + CUSIP)
       2000-POSITION.
           IF KB-ACCOUNT NOT = SPACES
               STRING 'AC' KB-ACCOUNT KB-CUSIP
                   DELIMITED BY SIZE INTO KB-KEY-OUT
           ELSE
               STRING 'LC' KB-LOCATION '      ' KB-CUSIP
                   DELIMITED BY SIZE INTO KB-KEY-OUT
           END-IF.
      *> RULE REC-BR-011 CASH KEY
       3000-CASH.
           COMPUTE WS-ABS-AMT = FUNCTION ABS(KB-AMOUNT)
           MOVE WS-ABS-AMT TO WS-AMT-ED
           IF KB-AMOUNT < 0
               MOVE 'D' TO WS-SIDE
           ELSE
               MOVE 'C' TO WS-SIDE
           END-IF
           STRING KB-ACCOUNT KB-VALUE-DATE WS-SIDE WS-AMT-ED KB-REF
               DELIMITED BY SIZE INTO KB-KEY-OUT.
