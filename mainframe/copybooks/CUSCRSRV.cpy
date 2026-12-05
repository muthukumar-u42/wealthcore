      *================================================================*
      * CUSCRSRV - CUSTOMER RESERVE COMPUTATION (SEC 15C3-3 FORMULA)   *
      *            KSDS WCx.CUS.RESERVE.KSDS  LRECL 200, KEY CALC DATE *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * REQUIREMENT = MAX(0, CREDITS - DEBITS X 0.97) (CUS-BR-020);    *
      * DEPOSIT = REQUIREMENT - ON DEPOSIT BY 10:00 ET BD+2 (CUS-BR-021)*
      *================================================================*
       01  CUS-RESERVE-REC.
           05  RS-CALC-DATE             PIC 9(8).
           05  RS-FREE-CREDITS          PIC S9(13)V99   COMP-3.
           05  RS-SHORT-CREDITS         PIC S9(13)V99   COMP-3.
           05  RS-INTRANSIT-CREDITS     PIC S9(13)V99   COMP-3.
           05  RS-TOTAL-CREDITS         PIC S9(13)V99   COMP-3.
           05  RS-MARGIN-DEBITS         PIC S9(13)V99   COMP-3.
           05  RS-NET-DEBITS            PIC S9(13)V99   COMP-3.
           05  RS-REQUIREMENT           PIC S9(13)V99   COMP-3.
           05  RS-ON-DEPOSIT            PIC S9(13)V99   COMP-3.
           05  RS-DEPOSIT-REQ           PIC S9(13)V99   COMP-3.
           05  RS-WITHDRAW-OK           PIC S9(13)V99   COMP-3.
           05  RS-SWEEP-EXCLUDED        PIC S9(13)V99   COMP-3.
           05  RS-HOUSE-EXCLUDED        PIC S9(13)V99   COMP-3.
           05  RS-DEADLINE              PIC 9(8).
           05  RS-ACCT-CNT              PIC 9(7).
           05  RS-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(65).
