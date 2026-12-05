      *================================================================*
      * CSHCBALM - CASH BALANCE MASTER KSDS WCx.CSH.BALMAST.KSDS       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-BALANCE-REC.
           05  CB-ACCOUNT-NO            PIC X(10).
           05  CB-CASH-BAL              PIC S9(13)V99   COMP-3.
           05  CB-SWEEP-BAL             PIC S9(13)V99   COMP-3.
           05  CB-MARGIN-DEBIT          PIC S9(13)V99   COMP-3.
           05  CB-SHORT-BAL             PIC S9(13)V99   COMP-3.
           05  CB-PENDING-CREDIT        PIC S9(13)V99   COMP-3.
           05  CB-PENDING-DEBIT         PIC S9(13)V99   COMP-3.
           05  CB-LAST-MOVE-DATE        PIC 9(8).
           05  FILLER                   PIC X(134).
