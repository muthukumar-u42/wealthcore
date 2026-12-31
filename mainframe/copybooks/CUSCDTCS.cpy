      *================================================================*
      * CUSCDTCS - DTC POSITION STATEMENT  WCL.CUS.DTCSTMT.KSDS        *
      *            LRECL 80, KEY DS-KEY (20)                           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE DTC POSITION PER SECURITY PER BUSINESS DATE. THE INPUT     *
      * FILE dtcstmt.dat USES THE SAME LAYOUT; DI-BUS-DATE MAY BE      *
      * ZERO, IN WHICH CASE THE RUN BUSINESS DATE IS STORED.           *
      *================================================================*
       01  CUS-DTCSTMT-REC.
           05  DS-KEY.
               10  DS-BUS-DATE          PIC 9(8).
               10  DS-SECURITY-ID       PIC X(12).
           05  DS-QTY                   PIC S9(13)V9(4) COMP-3.
           05  DS-LOCATION              PIC X(4).
           05  FILLER                   PIC X(47).
