      *================================================================*
      * RSKCSREQ - SECURITY MARGIN REQUIREMENT OVERRIDE (RSK_SEC_REQ)  *
      *            WCx.RSK.SECREQ.KSDS LRECL 100, KEY SQ-SECURITY-ID   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * MAINTAINED BY THE RISK MANAGER (RK03, MAKER-CHECKER). RAISES   *
      * (NEVER LOWERS) THE RULE-DERIVED REG T / FINRA / HOUSE PERCENT  *
      * OF A SECURITY (RSK-BR-003); SQ-LEVERAGE = LEVERAGED ETF FACTOR *
      * (HOUSE AND FINRA = 25% X FACTOR).                              *
      *================================================================*
       01  RSK-SECREQ-REC.
           05  SQ-SECURITY-ID           PIC X(12).
           05  SQ-INIT-PCT              PIC S9(3)V99    COMP-3.
           05  SQ-MAINT-PCT             PIC S9(3)V99    COMP-3.
           05  SQ-HOUSE-PCT             PIC S9(3)V99    COMP-3.
           05  SQ-LEVERAGE              PIC 9(1)V9.
           05  SQ-REASON                PIC X(8).
           05  SQ-EFF-DATE              PIC 9(8).
           05  SQ-APPROVED-BY           PIC X(8).
           05  SQ-STATUS                PIC X(1).
               88  SQ-ACTIVE                VALUE 'A'.
           05  FILLER                   PIC X(52).
