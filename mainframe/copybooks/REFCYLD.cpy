      *================================================================*
      * REFCYLD - LINKAGE FOR REFU0320 BOND YIELD (STREET CONVENTION)  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
      *    INPUT : SETTLEMENT DATE, REDEMPTION DATE (MATURITY OR CALL), *
      *            REDEMPTION VALUE PER 100, COUPON (FRACTION), FREQ,   *
      *            DAY COUNT, EOM FLAG, CLEAN PRICE PER 100            *
      *    OUTPUT: YIELD IN PERCENT (4 DP, HALF-UP), ACCRUED PER 100   *
       01  REF-YIELD-PARMS.
           05  YL-SETTLE-DATE           PIC 9(8).
           05  YL-REDEMP-DATE           PIC 9(8).
           05  YL-REDEMP-VALUE          PIC S9(5)V9(4)  COMP-3.
           05  YL-COUPON-RATE           PIC S9(3)V9(8)  COMP-3.
           05  YL-COUPON-FREQ           PIC 9(2).
           05  YL-DAY-COUNT             PIC X(4).
           05  YL-EOM-FLAG              PIC X(1).
           05  YL-CLEAN-PRICE           PIC S9(5)V9(6)  COMP-3.
           05  YL-YIELD-PCT             PIC S9(3)V9(4)  COMP-3.
           05  YL-AI-PER-100            PIC S9(5)V9(6)  COMP-3.
           05  YL-PERIODS               PIC 9(4).
           05  YL-RESULT                PIC X(2).
               88  YL-OK                    VALUE '00'.
               88  YL-NO-SOLUTION           VALUE '10'.
