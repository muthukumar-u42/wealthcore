      *================================================================*
      * WCBUSDT  - BUSINESS-DATE RECORD (LRECL 80)  SET BY JREFCALR    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULES: WC-CAL-001..003, REF-BR-012, BO-BK-04                   *
      *================================================================*
       01  WC-BUSDT-REC.
           05  BD-REC-TYPE              PIC X(2).
               88  BD-IS-BUSDT              VALUE 'BD'.
           05  BD-CURR-DATE             PIC 9(8).
           05  BD-PRIOR-DATE            PIC 9(8).
           05  BD-NEXT-DATE             PIC 9(8).
           05  BD-MONTH-END-FLAG        PIC X(1).
               88  BD-MONTH-END             VALUE 'Y'.
           05  BD-QTR-END-FLAG          PIC X(1).
               88  BD-QTR-END               VALUE 'Y'.
           05  BD-YEAR-END-FLAG         PIC X(1).
               88  BD-YEAR-END              VALUE 'Y'.
           05  BD-EARLY-CLOSE-FLAG      PIC X(1).
               88  BD-EARLY-CLOSE           VALUE 'Y'.
           05  BD-FIRST-BD-MONTH-FLAG   PIC X(1).
               88  BD-FIRST-BD-OF-MONTH     VALUE 'Y'.
           05  BD-CYCLE-DAY             PIC 9(5).
           05  BD-WEEK-CYCLE            PIC 9(1).
           05  BD-MONTH-CYCLE           PIC 9(1).
           05  BD-YEAR-CYCLE            PIC 9(2).
           05  BD-EOD-CUTOFF-HHMM       PIC 9(4).
           05  BD-COMP-PERIOD           PIC 9(6).
           05  BD-GL-PERIOD             PIC 9(6).
           05  FILLER                   PIC X(24).
