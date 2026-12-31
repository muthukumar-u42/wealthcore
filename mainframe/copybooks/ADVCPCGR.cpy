      *================================================================*
      * ADVCPCGR - FEE-BASED PLATFORM CHARGE (ADVU3400)                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER FEE-BASED PRODUCTION LEG.            *
      * ADV-BR-024: PLATFORM = AUM X 0.05% X DAYS/365, DEDUCTED FROM   *
      * THE FEE CREDIT BEFORE THE GRID APPLIES.                        *
      * PC-RESULT: PLAT  PLATFORM DEDUCTED AND GRID APPLIED;           *
      *            NOAU  NO BILLING DETAIL FOR THE ACCOUNT AND INVOICE;*
      *            NOGD  ADVISOR OR GRID NOT FOUND.                    *
      * FILES WCL.ADV.JADVPCGR.PLATFORM(+1) AND WCL.ADV.PCGRCUR ARE    *
      * FRAMED BY HD/TL (WCSU0030). PC-SORT-SEQ: 0 HD, 1 PLAT,         *
      * 2 NOAU, 3 NOGD, 4 TL.                                          *
      *================================================================*
       01  ADV-PLATFORM-REC.
           05  PC-REC-TYPE              PIC X(2).
           05  PC-ADVISOR-ID            PIC X(8).
           05  PC-ACCOUNT-NO            PIC X(10).
           05  PC-INVOICE-ID            PIC X(16).
           05  PC-LEG-NO                PIC 9(1).
           05  PC-PERIOD                PIC X(6).
           05  PC-ROLE                  PIC X(1).
           05  PC-SPLIT-PCT             PIC S9(3)V9(4) COMP-3.
           05  PC-CREDIT                PIC S9(13)V99 COMP-3.
           05  PC-AUM                   PIC S9(13)V99 COMP-3.
           05  PC-DAYS                  PIC 9(3).
           05  PC-PLATFORM              PIC S9(9)V99 COMP-3.
           05  PC-NET                   PIC S9(13)V99 COMP-3.
           05  PC-RATE                  PIC S9(1)V9(4) COMP-3.
           05  PC-PAYOUT                PIC S9(9)V99 COMP-3.
           05  PC-RESULT                PIC X(4).
           05  PC-BUS-DATE              PIC 9(8).
           05  PC-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(31).
           05  PC-SORT-SEQ              PIC X(1).
