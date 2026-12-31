      *================================================================*
      * ADVCDEFR - DEFERRED COMPENSATION AND VESTING (ADVB5100)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER ADVISOR AND PLAN YEAR WITH DEFERRED  *
      * COMPENSATION ON THE STORED PAYOUT (ADV-BR-050).                *
      * DF-RESULT: UNVS UNVESTED, VEST VESTED (BUSINESS DATE ON OR     *
      *   AFTER 31 DECEMBER OF PLAN YEAR + 3), TERM ADVISOR TERMINATED *
      *   BEFORE VESTING. THE MASTER HAS NO VOLUNTARY-TERMINATION FLAG,*
      *   SO A TERMINATED BALANCE IS REPORTED AND NOT FORFEITED.       *
      * FILES WCL.ADV.JADVDEFC.DEFERRAL(+1) AND WCL.ADV.DEFCCUR ARE    *
      * FRAMED BY HD/TL (WCSU0030). DF-SORT-SEQ: 0 HD, 1 UNVS,         *
      * 2 VEST, 3 TERM, 4 TL.                                          *
      *================================================================*
       01  ADV-DEFERRAL-REC.
           05  DF-REC-TYPE              PIC X(2).
           05  DF-ADVISOR-ID            PIC X(8).
           05  DF-PLAN-YEAR             PIC 9(4).
           05  DF-DEFERRED              PIC S9(11)V99 COMP-3.
           05  DF-VEST-DATE             PIC 9(8).
           05  DF-TERM-DATE             PIC 9(8).
           05  DF-RESULT                PIC X(4).
           05  DF-BUS-DATE              PIC 9(8).
           05  DF-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(84).
           05  DF-SORT-SEQ              PIC X(1).
