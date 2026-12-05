      *================================================================*
      * WCDATEWK - DATE WORK AREA (NO SYSTEM CLOCK IN BUSINESS LOGIC)   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * WC-CAL-002: HOLIDAYS COME ONLY FROM REFU0010 / REF CALENDAR    *
      *================================================================*
       01  WC-DATE-WORK.
           05  DW-DATE-8                PIC 9(8).
           05  DW-DATE-R REDEFINES DW-DATE-8.
               10  DW-YYYY              PIC 9(4).
               10  DW-MM                PIC 9(2).
               10  DW-DD                PIC 9(2).
           05  DW-INT-DATE              PIC S9(9) COMP.
           05  DW-DOW                   PIC 9(1).
           05  DW-TS-26                 PIC X(26).
           05  DW-CURR-DT.
               10  DW-CD-YYYYMMDD       PIC 9(8).
               10  DW-CD-HHMMSSHH       PIC 9(8).
               10  FILLER               PIC X(5).
