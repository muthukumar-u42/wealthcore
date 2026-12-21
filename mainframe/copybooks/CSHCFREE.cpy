      *================================================================*
      * CSHCFREE - 15c3-3 FREE-CREDIT FILE TO GLX (CSHB7300) LRECL 200 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * FRAMED WITH WCFILHDR (HD / TL). ONE FC RECORD PER CASH BALANCE *
      * ACCOUNT. FC-CLASS:                                            *
      *   CUST  CUSTOMER ACCOUNT                                      *
      *   HOUS  HOUSE (AC-ACCT-TYPE HO) - EXCLUDED FROM THE CREDITS   *
      *   NOCL  BALANCE WITHOUT A CLI ACCOUNT - TREATED AS CUSTOMER   *
      * FC-FREE-CREDIT  = CASH BALANCE IF CREDIT, ELSE 0 (CUS-BR-020)  *
      * FC-SHORT-CREDIT = ABSOLUTE SHORT-BUCKET BALANCE               *
      * FC-INTRANSIT    = PENDING CREDIT IF POSITIVE                  *
      * FC-CREDIT-TOTAL = FREE CREDIT + SHORT CREDIT + IN-TRANSIT     *
      *                   (0 FOR HOUSE ACCOUNTS)                      *
      * FC-SWEEP-EXCL   = SWEEP BALANCE AT THE PROGRAM BANKS          *
      *                   (CUS-BR-022, NOT A FIRM CREDIT)             *
      * FC-MARGIN-DEBIT = MARGIN DEBIT (CUSTOMER DEBIT)               *
      * FC-SORT-SEQ     = 1 HEADER / 2 DATA / 3 TRAILER               *
      *================================================================*
       01  CSH-FREE-CREDIT-REC.
           05  FC-REC-TYPE              PIC X(2).
           05  FC-ACCOUNT-NO            PIC X(10).
           05  FC-BUS-DATE              PIC 9(8).
           05  FC-CLIENT-ID             PIC X(10).
           05  FC-ACCT-TYPE             PIC X(2).
           05  FC-ACCT-STATUS           PIC X(8).
           05  FC-CLASS                 PIC X(4).
           05  FC-CASH-BAL              PIC S9(13)V99   COMP-3.
           05  FC-SWEEP-BAL             PIC S9(13)V99   COMP-3.
           05  FC-MARGIN-DEBIT          PIC S9(13)V99   COMP-3.
           05  FC-SHORT-BAL             PIC S9(13)V99   COMP-3.
           05  FC-PENDING-CREDIT        PIC S9(13)V99   COMP-3.
           05  FC-PENDING-DEBIT         PIC S9(13)V99   COMP-3.
           05  FC-FREE-CREDIT           PIC S9(13)V99   COMP-3.
           05  FC-SHORT-CREDIT          PIC S9(13)V99   COMP-3.
           05  FC-INTRANSIT             PIC S9(13)V99   COMP-3.
           05  FC-CREDIT-TOTAL          PIC S9(13)V99   COMP-3.
           05  FC-SWEEP-EXCL            PIC S9(13)V99   COMP-3.
           05  FC-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(51).
           05  FC-SORT-SEQ              PIC X(1).
