      *================================================================*
      * FEECBLRX - BILLING EXTRACT TO RPT (FEEB7200)                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 250. ONE RECORD PER FEE INVOICE ISSUED ON THE BUSINESS   *
      * DATE, WITH THE BILLING DETAIL BEHIND IT FOR THE RPT STATEMENT  *
      * FEE DISCLOSURE (RPT-BR-004) AND THE VALUE-CHANGE FEES          *
      * (RPT-BR-002).                                                  *
      * BX-KIND: BILL (Q QUARTERLY, N NEW ACCOUNT) WITH BILLABLE AUM,  *
      *   HOUSEHOLD AUM, ANNUAL FEE ALLOCATED, DAYS, GROSS FEE,        *
      *   MINIMUM AND CAP ADJUSTMENTS (FEE-BR-013) AND NET FEE;        *
      *   RFND (T TERMINATION REFUND, FEE-BR-031); FLOW (F FLOW        *
      *   ADJUSTMENT, FEE-BR-032); OTHR.                               *
      * BX-RESULT: DETL BILLING DETAIL FOUND; NODT BILL INVOICE        *
      *   WITHOUT BILLING DETAIL; NA NOT A BILL.                       *
      * FILES WCL.FEE.JFEEBILX.BILLEXTR(+1) AND WCL.FEE.BILXCUR ARE    *
      * FRAMED BY HD/TL (WCSU0030). BX-SORT-SEQ: 0 HD, 1 BILL,         *
      * 2 RFND / FLOW, 3 OTHR, 4 TL.                                   *
      *================================================================*
       01  FEE-BILLING-EXTRACT.
           05  BX-REC-TYPE              PIC X(2).
           05  BX-CLIENT-ID             PIC X(10).
           05  BX-ACCOUNT-NO            PIC X(10).
           05  BX-HOUSEHOLD-ID          PIC X(10).
           05  BX-INVOICE-ID            PIC X(16).
           05  BX-PERIOD                PIC X(6).
           05  BX-BILL-TYPE             PIC X(1).
           05  BX-KIND                  PIC X(4).
           05  BX-STATUS                PIC X(2).
           05  BX-ACCT-TYPE             PIC X(2).
           05  BX-SCHED-ID              PIC X(8).
           05  BX-RESULT                PIC X(4).
           05  BX-BILLABLE-AUM          PIC S9(13)V99 COMP-3.
           05  BX-EXCLUDED-AUM          PIC S9(13)V99 COMP-3.
           05  BX-HH-AUM                PIC S9(13)V99 COMP-3.
           05  BX-ANNUAL-ALLOC          PIC S9(13)V99 COMP-3.
           05  BX-DAYS                  PIC 9(3).
           05  BX-YEAR-DAYS             PIC 9(3).
           05  BX-GROSS-FEE             PIC S9(13)V99 COMP-3.
           05  BX-MIN-ADJ               PIC S9(13)V99 COMP-3.
           05  BX-CAP-ADJ               PIC S9(13)V99 COMP-3.
           05  BX-NET-FEE               PIC S9(13)V99 COMP-3.
           05  BX-AMOUNT                PIC S9(13)V99 COMP-3.
           05  BX-ISSUE-DATE            PIC 9(8).
           05  BX-PERIOD-START          PIC 9(8).
           05  BX-PERIOD-END            PIC 9(8).
           05  BX-BUS-DATE              PIC 9(8).
           05  BX-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(48).
           05  BX-SORT-SEQ              PIC X(1).
