      *================================================================*
      * GLXCBAL - GL BALANCE  KSDS WCx.GLX.BALANCE.KSDS  LRECL 150     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  GLX-BALANCE-REC.
           05  GB-KEY.
               10  GB-GL-ACCT           PIC X(10).
               10  GB-COST-CTR          PIC X(6).
               10  GB-PERIOD            PIC 9(6).
           05  GB-OPENING               PIC S9(15)V99   COMP-3.
           05  GB-DR-TOTAL              PIC S9(15)V99   COMP-3.
           05  GB-CR-TOTAL              PIC S9(15)V99   COMP-3.
           05  GB-CLOSING               PIC S9(15)V99   COMP-3.
           05  GB-LAST-POST-DATE        PIC 9(8).
           05  FILLER                   PIC X(84).
