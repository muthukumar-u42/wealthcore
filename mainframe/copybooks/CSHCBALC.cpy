      *================================================================*
      * CSHCBALC - FDIC BANK ALLOCATION RECORD (CSH_BANK_ALLOC) LR 100 *
      *            WCx.CSH.JCSHFDIC.BANKALOC(+1)                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER CLIENT + OWNERSHIP CATEGORY + BANK. BA-BANK-ID  *
      * 'MMF-OVFL' WITH BA-INSURED 'N' IS THE OVERFLOW MONEY FUND.     *
      *================================================================*
       01  CSH-BANK-ALLOC-REC.
           05  BA-BUS-DATE              PIC 9(8).
           05  BA-CLIENT-ID             PIC X(10).
           05  BA-CATEGORY              PIC X(4).
           05  BA-BANK-SEQ              PIC 9(2).
           05  BA-BANK-ID               PIC X(8).
           05  BA-AMOUNT                PIC S9(13)V99   COMP-3.
           05  BA-INSURED               PIC X(1).
           05  BA-ACCT-COUNT            PIC 9(3).
           05  BA-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(40).
