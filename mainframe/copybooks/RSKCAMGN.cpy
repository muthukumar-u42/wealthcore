      *================================================================*
      * RSKCAMGN - DAILY ACCOUNT MARGIN (RSK_ACCT_MARGIN)              *
      *            WCx.RSK.ACCTMGN.KSDS LRECL 300, KEY MG-KEY (18)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * RSK-BR-004 EQUITY = MV LONG + CREDITS - DEBIT - MV SHORT (THE  *
      * PRT TRADE-DATE ACCOUNT VALUE). EXCESS = EQUITY - HOUSE (THE    *
      * SUM OF MAX(FINRA, HOUSE) PER POSITION). STATUS: OK, CALL       *
      * (EXCESS < 0, RSK-BR-021), LIQD (EXCESS < 0 AND EQUITY < 25% OF *
      * MV LONG), UNSC (DEBIT WITH NO COLLATERAL), NOVL (NO VALUATION).*
      * SELL AMOUNT = DEFICIENCY / EFFECTIVE HOUSE RATE (HOUSE REQ /   *
      * MV LONG). MG-SMA IS CARRIED BY THE SMA STEP (RSK-BR-010).      *
      *================================================================*
       01  RSK-ACCTMGN-REC.
           05  MG-KEY.
               10  MG-ACCOUNT-NO        PIC X(10).
               10  MG-DATE              PIC 9(8).
           05  MG-ACCT-TYPE             PIC X(2).
           05  MG-POS-CNT               PIC 9(5).
           05  MG-MV-LONG               PIC S9(13)V99   COMP-3.
           05  MG-MV-SHORT              PIC S9(13)V99   COMP-3.
           05  MG-CASH-NET              PIC S9(13)V99   COMP-3.
           05  MG-PENDING-TRADE         PIC S9(13)V99   COMP-3.
           05  MG-EQUITY                PIC S9(13)V99   COMP-3.
           05  MG-REGT-REQ              PIC S9(13)V99   COMP-3.
           05  MG-MAINT-REQ             PIC S9(13)V99   COMP-3.
           05  MG-HOUSE-REQ             PIC S9(13)V99   COMP-3.
           05  MG-EXCESS                PIC S9(13)V99   COMP-3.
           05  MG-EQUITY-PCT            PIC S9(5)V99    COMP-3.
           05  MG-HOUSE-RATE            PIC S9(3)V9(4)  COMP-3.
           05  MG-DEFICIENCY            PIC S9(13)V99   COMP-3.
           05  MG-SELL-AMT              PIC S9(13)V99   COMP-3.
           05  MG-FINRA-MIN             PIC S9(13)V99   COMP-3.
           05  MG-SMA                   PIC S9(13)V99   COMP-3.
           05  MG-STATUS                PIC X(4).
               88  MG-OK                    VALUE 'OK  '.
               88  MG-CALL                  VALUE 'CALL'.
               88  MG-LIQD                  VALUE 'LIQD'.
               88  MG-UNSC                  VALUE 'UNSC'.
               88  MG-NOVL                  VALUE 'NOVL'.
           05  MG-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(143).
