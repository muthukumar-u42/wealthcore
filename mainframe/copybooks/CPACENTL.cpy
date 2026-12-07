      *================================================================*
      * CPACENTL - ENTITLEMENT PER EVENT AND ACCOUNT                   *
      *            WCx.CPA.ENTL.KSDS LRECL 200, KEY EN-KEY (26)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CASH: GROSS = ROUND(ELIGIBLE X RATE, 2) PER POSITION           *
      * (CPA-BR-020), WITHHOLDING PER CPA-BR-021 (IRA EXEMPT, NRA 30%  *
      * OR TREATY, BACKUP 24%), NET = GROSS - WHT.                     *
      * STOCK: ENTITLED = FLOOR(NEW TOTAL), FRACTION -> CASH IN LIEU   *
      * (CPA-BR-030). STATUS CALC -> PAID (PAY-DATE POSTING).          *
      *================================================================*
       01  CPA-ENTL-REC.
           05  EN-KEY.
               10  EN-EVENT-ID          PIC X(16).
               10  EN-ACCOUNT-NO        PIC X(10).
           05  EN-SECURITY-ID           PIC X(12).
           05  EN-EVENT-TYPE            PIC X(4).
           05  EN-ELIGIBLE-QTY          PIC S9(13)V9(4) COMP-3.
           05  EN-ENTITLED-QTY          PIC S9(13)V9(4) COMP-3.
           05  EN-FRAC-QTY              PIC S9(5)V9(4)  COMP-3.
           05  EN-CIL-AMOUNT            PIC S9(11)V99   COMP-3.
           05  EN-GROSS-CASH            PIC S9(13)V99   COMP-3.
           05  EN-WHT-CODE              PIC X(4).
               88  EN-WHT-NONE              VALUE 'NONE'.
               88  EN-WHT-IRA               VALUE 'IRA '.
               88  EN-WHT-BACKUP            VALUE 'BKUP'.
               88  EN-WHT-NRA               VALUE 'NRA '.
               88  EN-WHT-TREATY            VALUE 'TRTY'.
           05  EN-WHT-RATE              PIC S9(3)V9(4)  COMP-3.
           05  EN-WHT-AMOUNT            PIC S9(13)V99   COMP-3.
           05  EN-NET-CASH              PIC S9(13)V99   COMP-3.
           05  EN-PAY-DATE              PIC 9(8).
           05  EN-STATUS                PIC X(4).
               88  EN-CALC                  VALUE 'CALC'.
               88  EN-PAID                  VALUE 'PAID'.
               88  EN-HELD-SHORT            VALUE 'HELD'.
           05  EN-CALC-DATE             PIC 9(8).
           05  EN-RUN-ID                PIC X(16).
           05  EN-PAID-RUN-ID           PIC X(16).
           05  FILLER                   PIC X(44).
