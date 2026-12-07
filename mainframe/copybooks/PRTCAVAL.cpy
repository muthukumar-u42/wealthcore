      *================================================================*
      * PRTCAVAL - DAILY ACCOUNT VALUE AND DAILY RETURN                *
      *            WCx.PRT.ACCTVAL.KSDS LRECL 300, KEY AV-KEY (18)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * VALUE PART (PRTB1100, PRT-BR-003):                             *
      *   AV = SUM LONG MV + CASH + SWEEP - MARGIN DEBIT - SHORT MV    *
      *   + PENDING TRADE CASH (TD BASIS, PRT-BR-004: TRADES ON THE    *
      *   TD POSITION WHOSE CASH HAS NOT SETTLED - BUYS OWE, SELLS ARE *
      *   OWED). AV-ACCT-VALUE-SD = SETTLED BASIS, NO PENDING CASH.    *
      *   PENDING FLOW = ACH CREDITS NOT YET POSTED (CB-PENDING-*).    *
      *   FLOWS = TODAY'S EXTERNAL CASH MOVES (ACH, JOURNALS), FEES =  *
      *   ADVISORY FEE DEBITS, INCOME = DIVIDENDS (NOT FLOWS).         *
      * RETURN PART (PRTB2100, PRT-BR-010 / 016):                      *
      *   R = (EMV - BMV - CF) / (BMV + CF), FLOWS AT START OF DAY,    *
      *   NET OF FEE; GROSS ADDS THE FEES BACK. RETURNS ARE FRACTIONS. *
      *   PERF STATUS: CALC, INCP (FIRST VALUATION, NO BMV), ZERO      *
      *   (BMV + CF <= 0, NO MEANINGFUL RETURN).                       *
      *================================================================*
       01  PRT-ACCTVAL-REC.
           05  AV-KEY.
               10  AV-ACCOUNT-NO        PIC X(10).
               10  AV-VAL-DATE          PIC 9(8).
           05  AV-ACCT-TYPE             PIC X(2).
           05  AV-POS-CNT               PIC 9(5).
           05  AV-FLAG-CNT              PIC 9(5).
           05  AV-MV-TD                 PIC S9(13)V99   COMP-3.
           05  AV-MV-SD                 PIC S9(13)V99   COMP-3.
           05  AV-SHORT-MV              PIC S9(13)V99   COMP-3.
           05  AV-AI                    PIC S9(11)V99   COMP-3.
           05  AV-EQ-MV                 PIC S9(13)V99   COMP-3.
           05  AV-FI-MV                 PIC S9(13)V99   COMP-3.
           05  AV-CASH                  PIC S9(13)V99   COMP-3.
           05  AV-SWEEP                 PIC S9(13)V99   COMP-3.
           05  AV-MARGIN-DEBIT          PIC S9(13)V99   COMP-3.
           05  AV-PENDING-FLOW          PIC S9(13)V99   COMP-3.
           05  AV-PENDING-TRADE         PIC S9(13)V99   COMP-3.
           05  AV-ACCT-VALUE            PIC S9(13)V99   COMP-3.
           05  AV-ACCT-VALUE-SD         PIC S9(13)V99   COMP-3.
           05  AV-UNREAL                PIC S9(13)V99   COMP-3.
           05  AV-FLOW-IN               PIC S9(13)V99   COMP-3.
           05  AV-FLOW-OUT              PIC S9(13)V99   COMP-3.
           05  AV-FEES                  PIC S9(13)V99   COMP-3.
           05  AV-INCOME                PIC S9(13)V99   COMP-3.
           05  AV-VALUE-RUN-ID          PIC X(16).
           05  AV-PRIOR-DATE            PIC 9(8).
           05  AV-BMV                   PIC S9(13)V99   COMP-3.
           05  AV-RET-NET               PIC S9(3)V9(10) COMP-3.
           05  AV-RET-GROSS             PIC S9(3)V9(10) COMP-3.
           05  AV-MTD-NET               PIC S9(3)V9(10) COMP-3.
           05  AV-YTD-NET               PIC S9(3)V9(10) COMP-3.
           05  AV-LARGE-FLOW            PIC X(1).
           05  AV-PERF-STATUS           PIC X(4).
               88  AV-PERF-CALC             VALUE 'CALC'.
               88  AV-PERF-INCP             VALUE 'INCP'.
               88  AV-PERF-ZERO             VALUE 'ZERO'.
           05  AV-PERF-RUN-ID           PIC X(16).
           05  FILLER                   PIC X(46).
