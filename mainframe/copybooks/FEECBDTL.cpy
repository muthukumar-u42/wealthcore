      *================================================================*
      * FEECBDTL - BILLING DETAIL (FEE.JFEEBILL.BILLDTL) LRECL 200     *
      *            ONE ROW PER BILLED ACCOUNT AND PERIOD (FEE_BILL_    *
      *            DETAIL): HOUSEHOLD TIERS, PRORATION, MIN/CAP, NET   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  FEE-BILL-DETAIL.
           05  FD-PERIOD                PIC X(6).
           05  FD-ACCOUNT-NO            PIC X(10).
           05  FD-HOUSEHOLD-ID          PIC X(10).
           05  FD-SCHED-ID              PIC X(8).
      *    Q = QUARTERLY IN ADVANCE, N = NEW-ACCOUNT PRORATION
           05  FD-BILL-TYPE             PIC X(1).
           05  FD-BILLABLE-AUM          PIC S9(13)V99   COMP-3.
           05  FD-EXCLUDED-AUM          PIC S9(13)V99   COMP-3.
           05  FD-HH-AUM                PIC S9(13)V99   COMP-3.
           05  FD-HH-ANNUAL             PIC S9(13)V9(4) COMP-3.
           05  FD-SOLO-ANNUAL           PIC S9(13)V9(4) COMP-3.
           05  FD-ANNUAL-ALLOC          PIC S9(13)V99   COMP-3.
           05  FD-DAYS                  PIC 9(3).
           05  FD-YEAR-DAYS             PIC 9(3).
           05  FD-GROSS-FEE             PIC S9(13)V99   COMP-3.
           05  FD-MIN-ADJ               PIC S9(13)V99   COMP-3.
           05  FD-CAP-ADJ               PIC S9(13)V99   COMP-3.
           05  FD-NET-FEE               PIC S9(13)V99   COMP-3.
           05  FD-INVOICE-ID            PIC X(16).
           05  FD-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(45).
