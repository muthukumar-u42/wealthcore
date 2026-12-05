      *================================================================*
      * CSHCACL  - CALL INTERFACE FOR CSHU3220 (ACCRUAL ENGINE)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ACCRUES AL-BALANCE AT AL-RATE (ANNUAL %) FOR EVERY CALENDAR    *
      * DAY CA-LAST-ACCR-DATE+1 .. AL-THRU-DATE (SAME MONTH AS THE     *
      * RECORD - THE CALLER SPLITS AT MONTH END). AL-BASIS-CODE        *
      * A365 = ACTUAL/365 (366 IN LEAP YEARS), A360 = ACTUAL/360.      *
      * RETURNS THE DAYS ADDED AND THE CHANGE IN CA-MTD-ACCR.          *
      *================================================================*
       01  CSH-ACCR-PARMS.
           05  AL-BALANCE               PIC S9(13)V99   COMP-3.
           05  AL-RATE                  PIC S9(3)V9(6)  COMP-3.
           05  AL-BASIS-CODE            PIC X(4).
           05  AL-THRU-DATE             PIC 9(8).
           05  AL-DAYS-ADDED            PIC 9(3).
           05  AL-DELTA                 PIC S9(9)V9(6)  COMP-3.
           05  AL-RESULT                PIC X(2).
               88  AL-OK                    VALUE '00'.
               88  AL-NOTHING-TO-DO         VALUE '04'.
               88  AL-BAD-PERIOD            VALUE '12'.
