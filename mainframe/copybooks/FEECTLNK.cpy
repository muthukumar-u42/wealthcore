      *================================================================*
      * FEECTLNK - LINKAGE FOR FEEU2200 ADVISORY TIER ENGINE           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  FEE-TIER-PARMS.
           05  FT-SCHED-ID              PIC X(8).
           05  FT-AUM                   PIC S9(13)V99   COMP-3.
      *    PERIOD DAYS / DAYS IN YEAR (ACTUAL/ACTUAL, FEE-BR-012)
           05  FT-DAYS                  PIC 9(3).
           05  FT-YEAR-DAYS             PIC 9(3).
           05  FT-ANNUAL                PIC S9(13)V9(4) COMP-3.
           05  FT-PERIOD-FEE            PIC S9(13)V99   COMP-3.
           05  FT-BLENDED-PCT           PIC S9(3)V9(4)  COMP-3.
           05  FT-RESULT                PIC X(2).
               88  FT-OK                    VALUE '00'.
               88  FT-NO-SCHEDULE           VALUE '23'.
               88  FT-BAD-METHOD            VALUE '90'.
