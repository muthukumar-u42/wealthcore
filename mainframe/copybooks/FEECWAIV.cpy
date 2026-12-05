      *================================================================*
      * FEECWAIV - COMMISSION DISCOUNT / WAIVER REQUEST                *
      *            KSDS WCx.FEE.WAIVER.KSDS  LRECL 150  KEY FW-ORDER-ID *
      *            (ALSO THE LANDED FEED WCx.FEE.IN.WAIVER, FE04 / SP   *
      *            FEESP005 MAKER + FEESP006 CHECKER)                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULES: FEE-BR-002, CTR-BR-020 (06 MAKER-CHECKER #13 / #29)     *
      *================================================================*
       01  FEE-WAIVER-REC.
           05  FW-REC-TYPE              PIC X(2).
           05  FW-ORDER-ID              PIC X(16).
           05  FW-REQUEST-ID            PIC X(16).
           05  FW-TYPE                  PIC X(1).
               88  FW-DISCOUNT              VALUE 'D'.
               88  FW-FULL-WAIVER           VALUE 'W'.
           05  FW-DISC-PCT              PIC 9(3)V99.
           05  FW-REASON-CD             PIC X(2).
           05  FW-MAKER                 PIC X(8).
           05  FW-MAKER-ROLE            PIC X(8).
           05  FW-CHECKER               PIC X(8).
           05  FW-CHECKER-ROLE          PIC X(8).
           05  FW-REQUEST-DATE          PIC 9(8).
           05  FW-STATUS                PIC X(1).
               88  FW-PENDING               VALUE 'P'.
               88  FW-APPLIED               VALUE 'A'.
               88  FW-REJECTED              VALUE 'R'.
           05  FW-TRADE-ID              PIC X(20).
           05  FW-SCHED-COMM            PIC S9(9)V99    COMP-3.
           05  FW-DISCOUNT-AMT          PIC S9(9)V99    COMP-3.
           05  FW-APPLIED-DATE          PIC 9(8).
           05  FW-REJECT-RULE           PIC X(10).
           05  FILLER                   PIC X(17).
