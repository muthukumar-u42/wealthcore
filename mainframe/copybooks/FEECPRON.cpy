      *================================================================*
      * FEECPRON - PRORATION / TERMINATION REFUND (FEEB2400) LRECL 150 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER CLOSED ADVISORY ACCOUNT WHOSE CLOSURE DATE IS   *
      * IN THE BILLING QUARTER, WRITTEN TO WCL.FEE.PRONCUR (READ BY    *
      * THE FEE DECISION REPORT) AND SORTED TO                         *
      * WCL.FEE.JFEEPROR.PRORATE(+1).                                  *
      *   PN-RESULT REF  REFUND INVOICE WRITTEN (BILL TYPE T)          *
      *   PN-RESULT DUP  REFUND ALREADY ISSUED (RERUN)                 *
      *   PN-RESULT NOIV NO QUARTERLY INVOICE FOR THE ACCOUNT          *
      *   PN-RESULT ZERO NO DAYS LEFT AFTER THE CLOSURE                *
      *   PN-RESULT PAID INVOICE ALREADY PAID - REFUND STILL ISSUED    *
      * PN-SORT-SEQ 1 REF/PAID, 2 DUP, 3 NOIV/ZERO                     *
      *================================================================*
       01  FEE-PRORATE-REC.
           05  PN-ACCOUNT-NO            PIC X(10).
           05  PN-BUS-DATE              PIC 9(8).
           05  PN-HOUSEHOLD-ID          PIC X(10).
           05  PN-PERIOD                PIC X(6).
           05  PN-RESULT                PIC X(4).
           05  PN-CLOSE-DATE            PIC 9(8).
           05  PN-PERIOD-START          PIC 9(8).
           05  PN-PERIOD-END            PIC 9(8).
           05  PN-Q-DAYS                PIC 9(3).
           05  PN-DAYS-LEFT             PIC 9(3).
           05  PN-FEE-Q                 PIC S9(13)V99   COMP-3.
           05  PN-REFUND                PIC S9(13)V99   COMP-3.
           05  PN-INVOICE-ID            PIC X(16).
           05  PN-REFUND-ID             PIC X(16).
           05  PN-INV-STATUS            PIC X(2).
           05  PN-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(15).
           05  PN-SORT-SEQ              PIC X(1).
