      *================================================================*
      * CUSCLOCN - CUSTODY LOCATION KSDS WCx.CUS.LOCMAST.KSDS LRECL 120 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CUS-LOCATION-REC.
           05  CL-KEY.
               10  CL-ACCOUNT-NO        PIC X(10).
               10  CL-SECURITY-ID       PIC X(12).
               10  CL-LOCATION          PIC X(4).
                   88  CL-LOC-DTC           VALUE 'DTC '.
                   88  CL-LOC-TRANSFER      VALUE 'TRAN'.
                   88  CL-LOC-SEGREGATED    VALUE 'SEGR'.
           05  CL-QTY                   PIC S9(13)V9(4) COMP-3.
           05  CL-RESTRICTED            PIC X(1).
           05  CL-REASON                PIC X(30).
           05  FILLER                   PIC X(54).
