      *================================================================*
      * REFCCAL - CALENDAR  KSDS WCx.REF.CALENDAR.KSDS  LRECL 80       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  REF-CALENDAR-REC.
           05  CA-KEY.
               10  CA-CAL-ID            PIC X(5).
               10  CA-DATE              PIC 9(8).
           05  CA-IS-BUS-DAY            PIC X(1).
           05  CA-EARLY-CLOSE           PIC X(1).
           05  CA-MONTH-END             PIC X(1).
           05  CA-QTR-END               PIC X(1).
           05  CA-YEAR-END              PIC X(1).
           05  CA-BUS-DAY-SEQ           PIC 9(7).
           05  CA-HOLIDAY-NAME          PIC X(30).
           05  FILLER                   PIC X(25).
