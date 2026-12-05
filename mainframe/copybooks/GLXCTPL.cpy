      *================================================================*
      * GLXCTPL - POSTING TEMPLATE KSDS WCx.GLX.TEMPLATE.KSDS LRECL 300 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  GLX-TEMPLATE-REC.
           05  TP-KEY.
               10  TP-EVENT             PIC X(8).
               10  TP-PRODUCT           PIC X(2).
               10  TP-CAPACITY          PIC X(1).
           05  TP-TEMPLATE-ID           PIC X(16).
           05  TP-DESCRIPTION           PIC X(40).
           05  TP-LINE-CNT              PIC 9(1).
           05  TP-LINE                  OCCURS 8 TIMES.
               10  TP-GL-ACCT           PIC X(10).
               10  TP-DRCR              PIC X(1).
               10  TP-AMT-ROLE          PIC X(4).
               10  TP-CC-RULE           PIC X(1).
           05  FILLER                   PIC X(106).
