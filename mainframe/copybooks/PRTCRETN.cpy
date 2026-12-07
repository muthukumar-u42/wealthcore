      *================================================================*
      * PRTCRETN - PERIOD-TO-DATE LINKED RETURNS                       *
      *            WCx.PRT.RETURNS.KSDS LRECL 200, KEY PF-KEY (19)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * TYPE M (PERIOD YYYYMM00) AND Y (PERIOD YYYY0000), UPDATED BY   *
      * PRTB2100 EVERY BUSINESS DAY: TWR = PRODUCT (1 + R_D) - 1       *
      * (PRT-BR-011). THE *-PRIOR FIELDS HOLD THE VALUES AS OF THE     *
      * PREVIOUS BUSINESS DAY SO A RERUN OF THE SAME DATE RE-LINKS     *
      * FROM THE SAME BASE (NO DOUBLE COUNTING). PERIODS UNDER 365     *
      * DAYS ARE CUMULATIVE, NOT ANNUALISED (PRT-BR-015).              *
      *================================================================*
       01  PRT-RETURN-REC.
           05  PF-KEY.
               10  PF-ACCOUNT-NO        PIC X(10).
               10  PF-PERIOD-TYPE       PIC X(1).
                   88  PF-MONTH             VALUE 'M'.
                   88  PF-YEAR              VALUE 'Y'.
               10  PF-PERIOD            PIC 9(8).
           05  PF-START-DATE            PIC 9(8).
           05  PF-LAST-DATE             PIC 9(8).
           05  PF-BMV                   PIC S9(13)V99   COMP-3.
           05  PF-EMV                   PIC S9(13)V99   COMP-3.
           05  PF-FLOWS                 PIC S9(13)V99   COMP-3.
           05  PF-FEES                  PIC S9(13)V99   COMP-3.
           05  PF-DAYS                  PIC 9(4).
           05  PF-TWR-NET               PIC S9(5)V9(10) COMP-3.
           05  PF-TWR-GROSS             PIC S9(5)V9(10) COMP-3.
           05  PF-PRIOR-DATE            PIC 9(8).
           05  PF-TWR-NET-PRIOR         PIC S9(5)V9(10) COMP-3.
           05  PF-TWR-GROSS-PRIOR       PIC S9(5)V9(10) COMP-3.
           05  PF-FLOWS-PRIOR           PIC S9(13)V99   COMP-3.
           05  PF-FEES-PRIOR            PIC S9(13)V99   COMP-3.
           05  PF-DAYS-PRIOR            PIC 9(4).
           05  PF-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(53).
