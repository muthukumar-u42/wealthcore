      *================================================================*
      * CSHPBALC - BUCKET ALLOCATOR LINKAGE (CSHU2400)                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER FILLS BA-ACCT-TYPE, BA-SIDE, BA-MARGINABLE (Y/N/U) AND  *
      * BA-AMOUNT (POSITIVE NET) AND THE BUCKETS BEFORE THE MOVE.      *
      * CSHU2400 RETURNS THE BUCKETS AFTER THE MOVE, THE ALLOCATIONS,  *
      * BA-BUCKET (C / S / M / H / X), BA-MOVE-AMT (SIGNED, CLIENT     *
      * VIEW) AND BA-SWEEP-REDEEM.                                     *
      * BA-RESULT: 00 OK, 04 CASH ACCOUNT OVERDRAWN (TYPE 1 NEGATIVE), *
      *            08 MARGINABLE FLAG UNKNOWN (TREATED AS MARGINABLE), *
      *            12 INVALID SIDE OR AMOUNT.                          *
      * BUCKETS: TYPE 1 CASH, TYPE 2 MARGIN, TYPE 3 SHORT, SWEEP.      *
      *================================================================*
       01  CSH-BUCKET-PARMS.
           05  BA-ACCT-TYPE             PIC X(2).
           05  BA-SIDE                  PIC X(2).
           05  BA-MARGINABLE            PIC X(1).
           05  BA-AMOUNT                PIC S9(13)V99   COMP-3.
           05  BA-CASH-BAL              PIC S9(13)V99   COMP-3.
           05  BA-SWEEP-BAL             PIC S9(13)V99   COMP-3.
           05  BA-MARGIN-DEBIT          PIC S9(13)V99   COMP-3.
           05  BA-SHORT-BAL             PIC S9(13)V99   COMP-3.
           05  BA-FROM-CASH             PIC S9(13)V99   COMP-3.
           05  BA-FROM-SWEEP            PIC S9(13)V99   COMP-3.
           05  BA-TO-MARGIN             PIC S9(13)V99   COMP-3.
      *    BA-TO-MARGIN ON A SELL = PART OF THE PROCEEDS THAT REPAID
      *    THE MARGIN DEBIT
           05  BA-FROM-SHORT            PIC S9(13)V99   COMP-3.
           05  BA-TO-SHORT              PIC S9(13)V99   COMP-3.
           05  BA-SWEEP-REDEEM          PIC S9(13)V99   COMP-3.
           05  BA-MOVE-AMT              PIC S9(13)V99   COMP-3.
           05  BA-BUCKET                PIC X(1).
           05  BA-RESULT                PIC X(2).
           05  FILLER                   PIC X(20).
