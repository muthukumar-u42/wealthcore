      *================================================================*
      * ORDCSUIT - LINKAGE FOR ORDB1100 SUITABILITY / REG BI ENGINE    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  ORD-SUIT-PARMS.
           05  SU-SOLICITED             PIC X(1).
           05  SU-SIDE                  PIC X(2).
           05  SU-WARN-ACK              PIC X(1).
           05  SU-OVERRIDE-BY           PIC X(8).
           05  SU-OVERRIDE-ROLE         PIC X(8).
           05  SU-ENTERED-BY            PIC X(8).
           05  SU-RISK-TOLERANCE        PIC 9(1).
           05  SU-SEC-RISK-CLASS        PIC 9(1).
           05  SU-OBJECTIVE             PIC X(12).
           05  SU-SEC-SUB-TYPE          PIC X(12).
           05  SU-ASSET-CLASS           PIC X(2).
           05  SU-PROFILE-DATE          PIC 9(8).
           05  SU-AS-OF-DATE            PIC 9(8).
           05  SU-LIQUIDITY-NEED        PIC X(4).
           05  SU-CLIENT-AGE            PIC 9(3).
           05  SU-TIME-HORIZON          PIC 9(2).
           05  SU-MATURITY-DATE         PIC 9(8).
           05  SU-CONC-EXEMPT           PIC X(1).
           05  SU-ISSUER-MV             PIC S9(13)V99   COMP-3.
           05  SU-ACCOUNT-MV            PIC S9(13)V99   COMP-3.
           05  SU-EST-PRINCIPAL         PIC S9(13)V99   COMP-3.
           05  SU-CASH-AFTER            PIC S9(13)V99   COMP-3.
           05  SU-AVG-EQUITY-12M        PIC S9(13)V99   COMP-3.
           05  SU-PURCHASES-12M         PIC S9(13)V99   COMP-3.
           05  SU-COSTS-12M             PIC S9(11)V99   COMP-3.
           05  SU-RESULT                PIC X(2).
               88  SU-PASS                  VALUE 'PA'.
               88  SU-WARN-ACKED            VALUE 'WA'.
               88  SU-OVERRIDDEN            VALUE 'OV'.
               88  SU-FAIL                  VALUE 'FA'.
           05  SU-CONC-PCT-POST         PIC S9(3)V9(4)  COMP-3.
           05  SU-HIT-CNT               PIC S9(4)       COMP.
           05  SU-HIT                   OCCURS 5 TIMES.
               10  SU-HIT-RULE          PIC X(8).
               10  SU-HIT-SEVERITY      PIC X(2).
           05  SU-REVIEW-QUEUE          PIC X(1).
           05  SU-MESSAGE               PIC X(80).
