      *================================================================*
      * REFCSECV - VENDOR SECURITY MASTER RECORD (FEED + SECDELTA)     *
      *            LRECL 800 (REF VOLUME SECTION 8)                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * VS-ACTION A ADD, C CHANGE, S STATUS CHANGE, I INACTIVATE.      *
      * NUMERICS ARE ZONED SIGN LEADING SEPARATE (VENDOR TEXT FILE).   *
      * SORT KEY (REFSSECV): SECURITY 3,12  ACTION-SEQ 2,1 (VS-SEQ)   *
      *================================================================*
       01  REF-SECVEND-REC.
           05  VS-REC-TYPE              PIC X(2).
           05  VS-SECURITY-ID           PIC X(12).
           05  VS-SEQ                   PIC 9(3).
           05  VS-ACTION                PIC X(1).
               88  VS-ADD                   VALUE 'A'.
               88  VS-CHANGE                VALUE 'C'.
               88  VS-STATUS-CHG            VALUE 'S'.
               88  VS-INACTIVATE            VALUE 'I'.
           05  VS-CUSIP                 PIC X(9).
           05  VS-ISIN                  PIC X(12).
           05  VS-SYMBOL                PIC X(10).
           05  VS-DESCRIPTION           PIC X(60).
           05  VS-ASSET-CLASS           PIC X(2).
           05  VS-SUB-TYPE              PIC X(12).
           05  VS-ISSUER-ID             PIC X(6).
           05  VS-EXCHANGE-MIC          PIC X(4).
           05  VS-COUNTRY               PIC X(2).
           05  VS-CURRENCY              PIC X(3).
           05  VS-STATUS                PIC X(8).
           05  VS-PRICE-MULT            PIC S9(5)V9(4)
                                        SIGN LEADING SEPARATE.
           05  VS-LOT-SIZE              PIC 9(5).
           05  VS-RISK-CLASS            PIC 9(1).
           05  VS-MARGINABLE            PIC X(1).
           05  VS-DTC-ELIGIBLE          PIC X(1).
           05  VS-CNS-ELIGIBLE          PIC X(1).
           05  VS-SETTLE-CAL            PIC X(5).
           05  VS-MATURITY-DATE         PIC 9(8).
           05  VS-EFF-DATE              PIC 9(8).
           05  FILLER                   PIC X(614).
