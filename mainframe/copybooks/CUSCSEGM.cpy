      *================================================================*
      * CUSCSEGM - MEMO SEGREGATION REQUEST  LRECL 100                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE MEMO SEGREGATION REQUEST. MS-ACTION S MOVES MS-QTY FROM    *
      * MS-LOCATION TO SEGR. MS-ACTION R RELEASES MS-QTY FROM SEGR     *
      * BACK TO MS-LOCATION. THE PHYSICAL DEPOSITORY POSITION IS NOT   *
      * CHANGED; THE STOCK RECORD RECORDS THE MEMO DESIGNATION.        *
      * CUSB1400 POSTS A DOUBLE-ENTRY MOVEMENT (CUS-BR-002).           *
      *================================================================*
       01  CUS-SEGM-REQ.
           05  MS-REF                   PIC X(20).
           05  MS-ACCOUNT-NO            PIC X(10).
           05  MS-SECURITY-ID           PIC X(12).
           05  MS-LOCATION              PIC X(4).
           05  MS-ACTION                PIC X(1).
           05  MS-QTY                   PIC S9(13)V9(4) COMP-3.
           05  MS-BUS-DATE              PIC 9(8).
           05  FILLER                   PIC X(36).
