      *================================================================*
      * CSHU2400 - CASH BUCKET ALLOCATOR                               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLED BY CSHB2200 FOR EVERY SETTLED CLIENT TRADE. DECIDES     *
      * WHICH BUCKETS OF CSH-BALANCE-REC CARRY THE SETTLEMENT CASH AND *
      * RETURNS THE UPDATED BUCKETS (LINKAGE CSHPBALC).                *
      *  BUY (B, BC):                                                  *
      *   MARGIN ACCOUNT, MARGINABLE SECURITY, CASH BUCKET <= 0:       *
      *     THE WHOLE DEBIT GOES TO THE MARGIN BUCKET (TYPE 2).        *
      *   OTHERWISE TYPE 1: FREE CASH, THEN SWEEP REDEMPTION           *
      *     (CSH-BR-010); A REMAINING SHORTFALL IS A MARGIN DEBIT ON A *
      *     MARGIN ACCOUNT, OR A TYPE 1 OVERDRAFT (REG T, RESULT 04)   *
      *     ON ANY OTHER ACCOUNT.                                      *
      *   NON-MARGINABLE SECURITIES ALWAYS SETTLE IN TYPE 1.           *
      *  SELL (S): MARGIN ACCOUNT WITH A MARGIN DEBIT -> THE PROCEEDS  *
      *     REPAY THE DEBIT FIRST, THE REST TO CASH; OTHERWISE TO THE  *
      *     SWEEP WHEN THE ACCOUNT SWEEPS OR HAS NO CASH, ELSE CASH.   *
      *  SHORT SALE (SS): PROCEEDS HELD IN THE SHORT BUCKET (TYPE 3),  *
      *     NEVER AVAILABLE (CSH-BR-022).                              *
      *  BUY TO COVER IS A BUY (B / BC).                               *
      * RESULT 08: MARGINABLE FLAG NOT Y/N, TREATED AS MARGINABLE.     *
      * RESULT 12: SIDE NOT B/BC/S/SS OR AMOUNT NEGATIVE: NO CHANGE.   *
      * RULES : CSH-BR-002, CSH-BR-010, CSH-BR-011, CSH-BR-022         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHU2400.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-NEED                      PIC S9(13)V99 COMP-3.
       01  WS-TYPE1-OK                  PIC X(1).
       LINKAGE SECTION.
       COPY CSHPBALC.
       PROCEDURE DIVISION USING CSH-BUCKET-PARMS.
       0000-MAIN.
           MOVE 0 TO BA-FROM-CASH BA-FROM-SWEEP BA-TO-MARGIN
                     BA-FROM-SHORT BA-TO-SHORT BA-SWEEP-REDEEM
                     BA-MOVE-AMT
           MOVE SPACES TO BA-BUCKET
           MOVE '00' TO BA-RESULT
           IF BA-AMOUNT < 0
               MOVE '12' TO BA-RESULT
               GOBACK
           END-IF
           EVALUATE BA-SIDE
               WHEN 'B '
               WHEN 'BC'
                   PERFORM 2000-BUY
               WHEN 'S '
                   PERFORM 3000-SELL
               WHEN 'SS'
                   PERFORM 4000-SHORT-SALE
               WHEN OTHER
                   MOVE '12' TO BA-RESULT
           END-EVALUATE
           GOBACK.
      *> RULE CSH-BR-002 MARGIN ACCOUNT + MARGINABLE SECURITY: MARGIN
      *> BUCKET UNLESS THE CASH BUCKET HAS A CREDIT BALANCE
       2000-BUY.
           MOVE 'Y' TO WS-TYPE1-OK
           IF BA-MARGINABLE NOT = 'Y' AND BA-MARGINABLE NOT = 'N'
               MOVE '08' TO BA-RESULT
           END-IF
           IF BA-ACCT-TYPE = 'MG' AND BA-MARGINABLE NOT = 'N'
              AND BA-CASH-BAL <= 0
               MOVE 'N' TO WS-TYPE1-OK
           END-IF
           IF WS-TYPE1-OK = 'N'
               ADD BA-AMOUNT TO BA-MARGIN-DEBIT
               MOVE BA-AMOUNT TO BA-TO-MARGIN
               MOVE 'M' TO BA-BUCKET
           ELSE
               PERFORM 2100-TYPE1
           END-IF
           COMPUTE BA-MOVE-AMT = 0 - BA-AMOUNT.
      *> RULE CSH-BR-010 DEBIT ORDER: FREE CASH, SWEEP REDEMPTION, THEN
      *> MARGIN LOAN (MARGIN ACCOUNTS ONLY)
       2100-TYPE1.
           MOVE BA-AMOUNT TO WS-NEED
           IF BA-CASH-BAL > 0
               IF BA-CASH-BAL >= WS-NEED
                   MOVE WS-NEED TO BA-FROM-CASH
               ELSE
                   MOVE BA-CASH-BAL TO BA-FROM-CASH
               END-IF
           END-IF
           SUBTRACT BA-FROM-CASH FROM WS-NEED BA-CASH-BAL
           IF WS-NEED > 0 AND BA-SWEEP-BAL > 0
               IF BA-SWEEP-BAL >= WS-NEED
                   MOVE WS-NEED TO BA-FROM-SWEEP
               ELSE
                   MOVE BA-SWEEP-BAL TO BA-FROM-SWEEP
               END-IF
               SUBTRACT BA-FROM-SWEEP FROM WS-NEED BA-SWEEP-BAL
           END-IF
           MOVE 'C' TO BA-BUCKET
           IF BA-FROM-SWEEP > 0
               MOVE 'S' TO BA-BUCKET
           END-IF
           MOVE BA-FROM-SWEEP TO BA-SWEEP-REDEEM
           IF WS-NEED > 0
               IF BA-ACCT-TYPE = 'MG'
                   ADD WS-NEED TO BA-MARGIN-DEBIT
                   MOVE WS-NEED TO BA-TO-MARGIN
                   MOVE 'M' TO BA-BUCKET
               ELSE
      *> RULE CSH-BR-011 A CASH ACCOUNT MAY NOT GO NEGATIVE (REG T)
                   SUBTRACT WS-NEED FROM BA-CASH-BAL
                   MOVE 'C' TO BA-BUCKET
                   IF BA-RESULT = '00'
                       MOVE '04' TO BA-RESULT
                   END-IF
               END-IF
           END-IF.
       3000-SELL.
           IF BA-ACCT-TYPE = 'MG' AND BA-MARGIN-DEBIT > 0
               IF BA-MARGIN-DEBIT >= BA-AMOUNT
                   SUBTRACT BA-AMOUNT FROM BA-MARGIN-DEBIT
                   MOVE BA-AMOUNT TO BA-TO-MARGIN
               ELSE
                   COMPUTE BA-CASH-BAL = BA-CASH-BAL
                       + BA-AMOUNT - BA-MARGIN-DEBIT
                   MOVE BA-MARGIN-DEBIT TO BA-TO-MARGIN
                   MOVE 0 TO BA-MARGIN-DEBIT
               END-IF
               MOVE 'M' TO BA-BUCKET
           ELSE
               IF BA-SWEEP-BAL > 0 OR BA-CASH-BAL = 0
                   ADD BA-AMOUNT TO BA-SWEEP-BAL
                   MOVE 'S' TO BA-BUCKET
               ELSE
                   ADD BA-AMOUNT TO BA-CASH-BAL
                   MOVE 'C' TO BA-BUCKET
               END-IF
           END-IF
           MOVE BA-AMOUNT TO BA-MOVE-AMT.
      *> RULE CSH-BR-022 SHORT-SALE PROCEEDS HELD IN THE SHORT BUCKET
       4000-SHORT-SALE.
           ADD BA-AMOUNT TO BA-SHORT-BAL
           MOVE BA-AMOUNT TO BA-TO-SHORT
           MOVE 'H' TO BA-BUCKET
           MOVE BA-AMOUNT TO BA-MOVE-AMT.
