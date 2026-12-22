      *================================================================*
      * FEECACFR - ACCOUNT FEE RESULT (FEEB4100..FEEB4300)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER ACCOUNT FEE DECISION OF THE RUN.     *
      * AR-RESULT: CHRG CHARGED, WAIV WAIVED (HOUSEHOLD AUM >=         *
      *   100,000), INSF NOT ENOUGH CASH / SWEEP, DUP ALREADY DECIDED  *
      *   FOR THE PERIOD, NONE NO FEE (INACTIVITY FEE NONE), NOAC NO   *
      *   CASH BALANCE, SKIP NOT AN ASSESSMENT DAY.                    *
      * FILES WCL.FEE.<JOB>.<RESULT>(+1) AND THE CURRENT COPY ARE      *
      * FRAMED BY HD/TL (WCSU0030). AR-SORT-SEQ: 0 HD, 1 CHRG,         *
      * 2 INSF / NOAC, 3 WAIV / DUP / NONE, 4 TL.                      *
      *================================================================*
       01  FEE-ACCTRES-REC.
           05  AR-ACCOUNT-NO            PIC X(10).
           05  AR-FEE-TYPE              PIC X(4).
           05  AR-PERIOD                PIC X(6).
           05  AR-HOUSEHOLD-ID          PIC X(10).
           05  AR-BUS-DATE              PIC 9(8).
           05  AR-RESULT                PIC X(4).
           05  AR-ACCT-TYPE             PIC X(2).
           05  AR-HH-AUM                PIC S9(13)V99 COMP-3.
           05  AR-FEE                   PIC S9(13)V99 COMP-3.
           05  AR-FROM-CASH             PIC S9(13)V99 COMP-3.
           05  AR-FROM-SWEEP            PIC S9(13)V99 COMP-3.
           05  AR-AVAILABLE             PIC S9(13)V99 COMP-3.
           05  AR-MOVE-ID               PIC X(16).
           05  AR-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(33).
           05  AR-SORT-SEQ              PIC X(1).
