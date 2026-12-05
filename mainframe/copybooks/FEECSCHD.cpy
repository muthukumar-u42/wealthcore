      *================================================================*
      * FEECSCHD - COMMISSION/FEE SCHEDULE KSDS WCx.FEE.SCHEDULE.KSDS  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  FEE-SCHEDULE-REC.
           05  FS-SCHED-ID              PIC X(8).
           05  FS-DESCRIPTION           PIC X(30).
           05  FS-METHOD                PIC X(4).
               88  FS-TIERED-PCT            VALUE 'TIER'.
               88  FS-PER-THOUSAND          VALUE 'PERK'.
               88  FS-ZERO                  VALUE 'ZERO'.
               88  FS-CLIFF                 VALUE 'CLIF'.
           05  FS-TIER-CNT              PIC 9(1).
           05  FS-TIER                  OCCURS 5 TIMES.
               10  FS-TIER-SIZE         PIC S9(13)V99   COMP-3.
               10  FS-TIER-RATE         PIC S9(3)V9(8)  COMP-3.
           05  FS-PER-1000              PIC S9(5)V99    COMP-3.
           05  FS-MIN                   PIC S9(7)V99    COMP-3.
           05  FS-MAX                   PIC S9(7)V99    COMP-3.
           05  FS-EFF-FROM              PIC 9(8).
           05  FS-EFF-TO                PIC 9(8).
           05  FILLER                   PIC X(57).
