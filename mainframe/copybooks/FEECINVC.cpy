      *================================================================*
      * FEECINVC - ADVISORY INVOICE KSDS WCx.FEE.INVOICE.KSDS LRECL 150*
      *            KEY ACCOUNT + PERIOD + BILL TYPE (RERUN GUARD)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  FEE-INVOICE-REC.
           05  FI-KEY.
               10  FI-ACCOUNT-NO        PIC X(10).
               10  FI-PERIOD            PIC X(6).
               10  FI-BILL-TYPE         PIC X(1).
           05  FI-INVOICE-ID            PIC X(16).
           05  FI-HOUSEHOLD-ID          PIC X(10).
           05  FI-AMOUNT                PIC S9(13)V99   COMP-3.
      *    IS ISSUED, PD PAID (FEEB3100), WO WRITTEN OFF
           05  FI-STATUS                PIC X(2).
           05  FI-ISSUE-DATE            PIC 9(8).
           05  FI-PERIOD-START          PIC 9(8).
           05  FI-PERIOD-END            PIC 9(8).
           05  FI-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(57).
