      *================================================================*
      * RSKCPREQ - DAILY POSITION MARGIN REQUIREMENT                   *
      *            WCx.RSK.POSREQ.KSDS LRECL 200, KEY PQ-KEY (31)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE ROW PER MARGIN ACCOUNT, DATE, SECURITY AND SIDE (L LONG /  *
      * S SHORT). PERCENTS FROM RSKU1110 (RSK-BR-001/002/003);         *
      * APPLIED = MAX(FINRA, HOUSE); REQUIREMENTS IN DOLLARS. A SHORT  *
      * REQUIREMENT IS MAX(PER-SHARE MINIMUM X QTY, PERCENT X MV).     *
      * PQ-REASON: BASE, NONMRG, LEVETF, CONC30, CONC50, IGBOND,       *
      * HYBOND, SHORT, SHORTLO OR THE SECREQ OVERRIDE REASON.          *
      *================================================================*
       01  RSK-POSREQ-REC.
           05  PQ-KEY.
               10  PQ-ACCOUNT-NO        PIC X(10).
               10  PQ-DATE              PIC 9(8).
               10  PQ-SECURITY-ID       PIC X(12).
               10  PQ-SIDE              PIC X(1).
                   88  PQ-LONG              VALUE 'L'.
                   88  PQ-SHORT             VALUE 'S'.
           05  PQ-ASSET-CLASS           PIC X(2).
           05  PQ-SUB-TYPE              PIC X(12).
           05  PQ-QTY                   PIC S9(13)V9(4) COMP-3.
           05  PQ-PRICE                 PIC S9(9)V9(6)  COMP-3.
           05  PQ-MV                    PIC S9(13)V99   COMP-3.
           05  PQ-CONC-PCT              PIC S9(3)V99    COMP-3.
           05  PQ-INIT-PCT              PIC S9(3)V99    COMP-3.
           05  PQ-MAINT-PCT             PIC S9(3)V99    COMP-3.
           05  PQ-HOUSE-PCT             PIC S9(3)V99    COMP-3.
           05  PQ-APPLIED-PCT           PIC S9(3)V99    COMP-3.
           05  PQ-REGT-REQ              PIC S9(13)V99   COMP-3.
           05  PQ-MAINT-REQ             PIC S9(13)V99   COMP-3.
           05  PQ-HOUSE-REQ             PIC S9(13)V99   COMP-3.
           05  PQ-REASON                PIC X(8).
           05  PQ-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(67).
