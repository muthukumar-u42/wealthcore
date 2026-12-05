      *================================================================*
      * CSHCBANK - SWEEP PROGRAM BANK KSDS WCx.CSH.PGMBANK.KSDS LR 80  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * BANKS ARE FILLED IN PB-SEQ ORDER UP TO PB-CAP EACH (CSH-BR-013 *
      * $246,000 PER BANK PER OWNERSHIP CATEGORY). ONLY STATUS A BANKS *
      * RECEIVE DEPOSITS. EXCESS GOES TO THE OVERFLOW MMF (UNINSURED). *
      *================================================================*
       01  CSH-PGM-BANK-REC.
           05  PB-KEY.
               10  PB-SEQ               PIC 9(2).
           05  PB-BANK-ID               PIC X(8).
           05  PB-NAME                  PIC X(40).
           05  PB-CAP                   PIC S9(13)V99   COMP-3.
           05  PB-STATUS                PIC X(1).
               88  PB-ACTIVE                VALUE 'A'.
           05  FILLER                   PIC X(21).
