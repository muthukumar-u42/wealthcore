      *================================================================*
      * REFCSECM - SECURITY MASTER  KSDS WCx.REF.SECMAST.KSDS  LRECL 1200 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  REF-SECMAST-REC.
           05  SM-SECURITY-ID           PIC X(12).
           05  SM-CUSIP                 PIC X(9).
           05  SM-ISIN                  PIC X(12).
           05  SM-SYMBOL                PIC X(10).
           05  SM-DESCRIPTION           PIC X(60).
           05  SM-ASSET-CLASS           PIC X(2).
               88  SM-EQUITY                VALUE 'EQ'.
               88  SM-ETF                   VALUE 'ET'.
               88  SM-CORP-BOND             VALUE 'CB'.
               88  SM-TREASURY              VALUE 'TS'.
               88  SM-MUTUAL-FUND           VALUE 'MF'.
               88  SM-IS-DEBT               VALUE 'CB' 'TS'.
           05  SM-SUB-TYPE              PIC X(12).
           05  SM-ISSUER-ID             PIC X(6).
           05  SM-EXCHANGE-MIC          PIC X(4).
           05  SM-COUNTRY               PIC X(2).
           05  SM-CURRENCY              PIC X(3).
           05  SM-STATUS                PIC X(8).
               88  SM-ACTIVE                VALUE 'ACTIVE'.
               88  SM-HALTED                VALUE 'HALTED'.
           05  SM-PRICE-MULT            PIC S9(5)V9(4)  COMP-3.
           05  SM-LOT-SIZE              PIC 9(5).
           05  SM-RISK-CLASS            PIC 9(1).
           05  SM-MARGINABLE            PIC X(1).
           05  SM-DTC-ELIGIBLE          PIC X(1).
           05  SM-CNS-ELIGIBLE          PIC X(1).
           05  SM-RESTRICTED            PIC X(1).
           05  SM-SEC31-COVERED         PIC X(1).
           05  SM-TAF-COVERED           PIC X(1).
           05  SM-LAST-PRICE            PIC S9(9)V9(6)  COMP-3.
           05  SM-PRICE-DATE            PIC 9(8).
           05  SM-PREV-PRICE            PIC S9(9)V9(6)  COMP-3.
           05  SM-ADV-20D               PIC 9(11).
           05  SM-SETTLE-CAL            PIC X(5).
           05  SM-REG201-FLAG           PIC X(1).
           05  SM-EASY-TO-BORROW        PIC X(1).
           05  SM-FRACTIONAL-OK         PIC X(1).
           05  SM-MATURITY-DATE         PIC 9(8).
      *    PRICE QUALITY (REFB2200 / REFB2300): OK, PR PENDING REVIEW,
      *    ST STALE (>= 5 BD UNCHANGED), FV FAIR-VALUE REVIEW (>= 10)
           05  SM-PRICE-STATUS          PIC X(2).
           05  SM-STALE-DAYS            PIC 9(3).
           05  SM-INACTIVE-DATE         PIC 9(8).
           05  SM-LAST-MAINT-DATE       PIC 9(8).
           05  FILLER                   PIC X(971).
