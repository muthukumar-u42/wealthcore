      *================================================================*
      * FEECCLNK - LINKAGE FOR FEEU1300 COMMISSION SCHEDULE ENGINE     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  FEE-COMM-PARMS.
           05  FC-SCHED-ID              PIC X(8).
           05  FC-ACCT-TYPE             PIC X(2).
           05  FC-ASSET-CLASS           PIC X(2).
           05  FC-PRINCIPAL             PIC S9(13)V99   COMP-3.
           05  FC-FACE-QTY              PIC S9(13)V9(4) COMP-3.
           05  FC-COMMISSION            PIC S9(9)V99    COMP-3.
           05  FC-UNCAPPED              PIC S9(9)V99    COMP-3.
           05  FC-WAIVER-CD             PIC X(2).
           05  FC-RESULT                PIC X(2).
               88  FC-OK                    VALUE '00'.
               88  FC-NO-SCHEDULE           VALUE '23'.
