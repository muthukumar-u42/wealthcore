      *================================================================*
      * CUSCSEGR - SEGREGATION REQUIREMENT KSDS LRECL 120              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE ACCOUNT AND SECURITY. WCL.CUS.SEGREQ.KSDS.                 *
      * SQ-BASIS FULL: FULLY PAID, 100% OF THE SETTLED LONG (BR-010).  *
      * SQ-BASIS EXCS: MARGIN EXCESS ALLOCATED BY DESCENDING MV,      *
      * WHOLE SHARES ROUNDED UP (CUS-BR-011, CUS-BR-012).              *
      * DEFICIT = MAX(0, REQUIRED - SEGREGATED IN GOOD CONTROL).       *
      *================================================================*
       01  CUS-SEGREQ-REC.
           05  SQ-KEY.
               10  SQ-ACCOUNT-NO        PIC X(10).
               10  SQ-SECURITY-ID       PIC X(12).
           05  SQ-BUS-DATE              PIC 9(8).
           05  SQ-QTY-REQUIRED          PIC S9(13)V9(4) COMP-3.
           05  SQ-QTY-SEGREGATED        PIC S9(13)V9(4) COMP-3.
           05  SQ-DEFICIT               PIC S9(13)V9(4) COMP-3.
           05  SQ-MV                    PIC S9(13)V99 COMP-3.
           05  SQ-BASIS                 PIC X(4).
           05  FILLER                   PIC X(54).
