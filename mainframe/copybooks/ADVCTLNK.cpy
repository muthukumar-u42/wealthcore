      *================================================================*
      * ADVCTLNK - ADVU3200 TIER-CROSSING LINKAGE (ADV-BR-021/022)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * IN : AT-T12-START (T12 AT THE START OF THE MONTH), AT-MONTH-   *
      *      PROD (NET MONTH PRODUCTION) + THE GRID RECORD (ADVCGRID). *
      * OUT: AT-RATE-START, AT-RATE-END, AT-UPLIFT (PRODUCTION ABOVE    *
      *      EACH CROSSED FLOOR X THE RATE STEP, ROUNDED HALF-UP 2DP), *
      *      AT-CROSS-CNT, AT-RESULT 00 OK / 90 GRID HAS NO TIERS.     *
      *================================================================*
       01  ADV-TIER-LINK.
           05  AT-T12-START             PIC S9(11)V99   COMP-3.
           05  AT-MONTH-PROD            PIC S9(11)V99   COMP-3.
           05  AT-RATE-START            PIC S9(1)V9(4)  COMP-3.
           05  AT-RATE-END              PIC S9(1)V9(4)  COMP-3.
           05  AT-UPLIFT                PIC S9(9)V99    COMP-3.
           05  AT-CROSS-CNT             PIC 9(1).
           05  AT-RESULT                PIC X(2).
               88  AT-OK                    VALUE '00'.
