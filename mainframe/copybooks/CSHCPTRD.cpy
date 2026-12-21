      *================================================================*
      * CSHCPTRD - PENDING TRADE CASH (CSHB2100 DETAIL) LRECL 120.     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER BOOKED CLIENT TRADE NOT YET MOVED TO CASH,      *
      * SORTED BY SETTLEMENT DATE, ACCOUNT, TRADE ID ->                *
      * WCL.CSH.JCSHPROJ.PENDTRD(+1) (SETTLEMENT LADDER).              *
      * PT-SIDE B BUY (CASH OUT, PT-CASH-EFFECT NEGATIVE) / S SELL.    *
      * PT-DUE: DUE WHEN THE SETTLEMENT DATE IS ON OR BEFORE THE       *
      * BUSINESS DATE BUT CASH HAS NOT MOVED (FAILED / LATE), ELSE     *
      * OPEN.                                                          *
      *================================================================*
       01  CSH-PEND-TRADE-REC.
           05  PT-ACCOUNT-NO            PIC X(10).
           05  PT-SETTLE-DATE           PIC 9(8).
           05  PT-TRADE-ID              PIC X(20).
           05  PT-TRADE-DATE            PIC 9(8).
           05  PT-CLIENT-ID             PIC X(10).
           05  PT-SIDE                  PIC X(1).
           05  PT-NET-AMOUNT            PIC S9(13)V99   COMP-3.
           05  PT-CASH-EFFECT           PIC S9(13)V99   COMP-3.
           05  PT-STL-STATUS            PIC X(2).
           05  PT-CURR-STATUS           PIC X(2).
           05  PT-DUE                   PIC X(4).
           05  PT-BUS-DATE              PIC 9(8).
           05  PT-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(15).
