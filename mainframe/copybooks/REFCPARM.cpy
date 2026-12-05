      *================================================================*
      * REFCPARM - REG/FEE PARAMETERS KSDS WCx.REF.PARMS.KSDS LRECL 120 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  REF-PARM-REC.
           05  PM-KEY.
               10  PM-PARAM-ID          PIC X(16).
               10  PM-EFF-FROM          PIC 9(8).
           05  PM-EFF-TO                PIC 9(8).
           05  PM-VALUE                 PIC S9(9)V9(8)  COMP-3.
           05  PM-APPROVED-BY           PIC X(8).
           05  PM-DESCRIPTION           PIC X(40).
           05  FILLER                   PIC X(31).
