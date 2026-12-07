      *================================================================*
      * PRTCVALD - DAILY POSITION VALUATION                            *
      *            WCx.PRT.VALDLY.KSDS LRECL 200, KEY VD-KEY (30)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE ROW PER ACCOUNT, BUSINESS DATE AND SECURITY (PRTB1100).    *
      * MV = QTY X PRICE X PRICE-MULT (PRT-BR-001), CLEAN; DEBT ADDS   *
      * AI TO THE BUSINESS DATE FOR THE DIRTY VALUE. TD BASIS FOR      *
      * PERFORMANCE, SD BASIS FOR CUSTODY (PRT-BR-004).                *
      * PRICE FLAG (PRT-BR-002): SPACES PRICED TODAY / CARRIED,        *
      * PRC-HELD PENDING REVIEW -> PRIOR APPROVED PRICE, FV-REVW STALE *
      * >= 10 DAYS, NO-PRICE NO USABLE PRICE (VALUED AT ZERO).         *
      *================================================================*
       01  PRT-VALDLY-REC.
           05  VD-KEY.
               10  VD-ACCOUNT-NO        PIC X(10).
               10  VD-VAL-DATE          PIC 9(8).
               10  VD-SECURITY-ID       PIC X(12).
           05  VD-ASSET-CLASS           PIC X(2).
           05  VD-BUCKET                PIC X(2).
               88  VD-BKT-EQUITY            VALUE 'EQ'.
               88  VD-BKT-FIXED             VALUE 'FI'.
           05  VD-TD-QTY                PIC S9(13)V9(4) COMP-3.
           05  VD-SD-QTY                PIC S9(13)V9(4) COMP-3.
           05  VD-SHORT-QTY             PIC S9(13)V9(4) COMP-3.
           05  VD-PRICE                 PIC S9(9)V9(6)  COMP-3.
           05  VD-PRICE-DATE            PIC 9(8).
           05  VD-PRICE-MULT            PIC S9(5)V9(4)  COMP-3.
           05  VD-MV-TD                 PIC S9(13)V99   COMP-3.
           05  VD-MV-SD                 PIC S9(13)V99   COMP-3.
           05  VD-SHORT-MV              PIC S9(13)V99   COMP-3.
           05  VD-AI                    PIC S9(11)V99   COMP-3.
           05  VD-MV-DIRTY              PIC S9(13)V99   COMP-3.
           05  VD-BASIS                 PIC S9(13)V99   COMP-3.
           05  VD-UNREAL                PIC S9(13)V99   COMP-3.
           05  VD-PRICE-FLAG            PIC X(8).
               88  VD-PRICE-OK              VALUE SPACES.
               88  VD-PRICE-HELD            VALUE 'PRC-HELD'.
               88  VD-FV-REVIEW             VALUE 'FV-REVW '.
               88  VD-NO-PRICE              VALUE 'NO-PRICE'.
           05  VD-STALE-DAYS            PIC 9(3).
           05  VD-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(36).
