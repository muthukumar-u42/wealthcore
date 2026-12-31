      *================================================================*
      * CUSCXFER - LOCATION TRANSFER REQUEST  LRECL 100                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE REQUEST TO MOVE A QUANTITY FROM ONE LOCATION TO ANOTHER    *
      * FOR AN ACCOUNT AND SECURITY. XR-METHOD IS FREE OR DVP.         *
      * CUSB1300 POSTS A DOUBLE-ENTRY MOVEMENT (CUS-BR-002).           *
      *================================================================*
       01  CUS-XFER-REQ.
           05  XR-REF                   PIC X(20).
           05  XR-ACCOUNT-NO            PIC X(10).
           05  XR-SECURITY-ID           PIC X(12).
           05  XR-FROM-LOC              PIC X(4).
           05  XR-TO-LOC                PIC X(4).
           05  XR-QTY                   PIC S9(13)V9(4) COMP-3.
           05  XR-METHOD                PIC X(4).
           05  XR-BUS-DATE              PIC 9(8).
           05  FILLER                   PIC X(29).
