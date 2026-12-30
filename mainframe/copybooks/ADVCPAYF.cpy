      *================================================================*
      * ADVCPAYF - PAYOUT FILE TO PAYROLL (ADVB7100)                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 160. ONE RECORD PER STORED PAYOUT OF THE PRIOR COMP      *
      * MONTH (SIMULATED PAYROLL FEED).                                *
      * PF-RESULT: PAY  PAYOUT INCLUDED IN THE PAYROLL FILE.           *
      * PF-TAXABLE = NET PAY + DEFERRED + NOTE FORGIVEN THIS PERIOD.   *
      * FILES WCL.ADV.JADVPAYF.PAYFILE(+1) AND WCL.ADV.PAYFCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). PF-SORT-SEQ: 0 HD, 1 PAY,          *
      * 4 TL.                                                          *
      *================================================================*
       01  ADV-PAYFILE-REC.
           05  PF-REC-TYPE              PIC X(2).
           05  PF-ADVISOR-ID            PIC X(8).
           05  PF-BRANCH                PIC X(6).
           05  PF-PERIOD                PIC 9(6).
           05  PF-PAY-DATE              PIC 9(8).
           05  PF-NET                   PIC S9(9)V99 COMP-3.
           05  PF-DEFERRED              PIC S9(9)V99 COMP-3.
           05  PF-RECEIVABLE            PIC S9(9)V99 COMP-3.
           05  PF-NOTE-FORG             PIC S9(9)V99 COMP-3.
           05  PF-SUNSET-ADJ            PIC S9(9)V99 COMP-3.
           05  PF-TAXABLE               PIC S9(9)V99 COMP-3.
           05  PF-STATUS                PIC X(4).
           05  PF-BUS-DATE              PIC 9(8).
           05  PF-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(65).
           05  PF-SORT-SEQ              PIC X(1).
