      *================================================================*
      * REFCDCNT - LINKAGE FOR REFU0300 DAY COUNT / ACCRUED INTEREST    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULES: REF-BR-030..035                                         *
      *================================================================*
       01  REF-DAYCOUNT-PARMS.
           05  DC-CONVENTION            PIC X(4).
               88  DC-30-360                VALUE '3036'.
               88  DC-ACT-ACT               VALUE 'AAIC'.
               88  DC-ACT-360               VALUE 'A360'.
               88  DC-ACT-365               VALUE 'A365'.
           05  DC-EOM-FLAG              PIC X(1).
           05  DC-FLAT-FLAG             PIC X(1).
           05  DC-START-DATE            PIC 9(8).
           05  DC-END-DATE              PIC 9(8).
           05  DC-PERIOD-END-DATE       PIC 9(8).
           05  DC-FACE                  PIC S9(13)V99  COMP-3.
           05  DC-COUPON-RATE           PIC S9(3)V9(8) COMP-3.
           05  DC-COUPON-FREQ           PIC 9(2).
           05  DC-DAYS                  PIC S9(7)      COMP-3.
           05  DC-PERIOD-DAYS           PIC S9(7)      COMP-3.
           05  DC-ACCRUED               PIC S9(11)V99  COMP-3.
           05  DC-RESULT                PIC X(2).
