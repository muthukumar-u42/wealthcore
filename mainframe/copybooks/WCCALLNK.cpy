      *================================================================*
      * WCCALLNK - LINKAGE FOR REFU0010 BUSINESS-DAY SERVICES          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULES: WC-CAL-002, REF-BR-010, REF-BR-011, REF-BR-012          *
      *================================================================*
       01  WC-CAL-PARMS.
           05  CL-FUNCTION              PIC X(4).
               88  CL-FN-ADD                VALUE 'ADD '.
               88  CL-FN-PRIOR              VALUE 'PRIR'.
               88  CL-FN-ISBD               VALUE 'ISBD'.
               88  CL-FN-COUNT              VALUE 'CNT '.
               88  CL-FN-INFO               VALUE 'INFO'.
           05  CL-CALENDAR-ID           PIC X(5).
           05  CL-DATE-IN               PIC 9(8).
           05  CL-DATE-IN-2             PIC 9(8).
           05  CL-DAYS                  PIC S9(5) COMP-3.
           05  CL-DATE-OUT              PIC 9(8).
           05  CL-COUNT-OUT             PIC S9(5) COMP-3.
           05  CL-IS-BUS-DAY            PIC X(1).
           05  CL-EARLY-CLOSE           PIC X(1).
           05  CL-MONTH-END             PIC X(1).
           05  CL-QTR-END               PIC X(1).
           05  CL-YEAR-END              PIC X(1).
           05  CL-RESULT                PIC X(2).
               88  CL-OK                    VALUE '00'.
               88  CL-NOT-FOUND             VALUE '23'.
