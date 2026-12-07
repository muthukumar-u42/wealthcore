      *================================================================*
      * RSKCU110 - RSKU1110 SECURITY REQUIREMENT PERCENT (LINKAGE)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  RSK-U1110-AREA.
           05  RU-IN.
               10  RU-ASSET-CLASS       PIC X(2).
               10  RU-SUB-TYPE          PIC X(12).
               10  RU-SIDE              PIC X(1).
               10  RU-MARGINABLE        PIC X(1).
               10  RU-SEC-STATUS        PIC X(8).
               10  RU-RISK-CLASS        PIC 9(1).
               10  RU-PRICE             PIC S9(9)V9(6)  COMP-3.
               10  RU-CONC-PCT          PIC S9(3)V99    COMP-3.
               10  RU-SQ-FOUND          PIC X(1).
               10  RU-SQ-INIT-PCT       PIC S9(3)V99    COMP-3.
               10  RU-SQ-MAINT-PCT      PIC S9(3)V99    COMP-3.
               10  RU-SQ-HOUSE-PCT      PIC S9(3)V99    COMP-3.
               10  RU-SQ-LEVERAGE       PIC 9(1)V9.
               10  RU-SQ-REASON         PIC X(8).
           05  RU-OUT.
               10  RU-INIT-PCT          PIC S9(3)V99    COMP-3.
               10  RU-MAINT-PCT         PIC S9(3)V99    COMP-3.
               10  RU-HOUSE-PCT         PIC S9(3)V99    COMP-3.
               10  RU-APPLIED-PCT       PIC S9(3)V99    COMP-3.
               10  RU-PER-SHARE         PIC S9(3)V99    COMP-3.
               10  RU-REASON            PIC X(8).
