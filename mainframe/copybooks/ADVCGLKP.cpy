      *================================================================*
      * ADVCGLKP - PAYOUT GRID LOOKUP (ADVU3100)                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER ADVISOR (ADV-BR-020 / ADV-BR-021).   *
      * GL-RESULT: RATE  GRID RATE FOR T12 AT THE START OF THE MONTH;  *
      *            NOGD  GRID MISSING OR THE GRID HAS NO TIERS.        *
      * FILES WCL.ADV.JADVGLKP.GRIDLOOK(+1) AND WCL.ADV.GLKPCUR ARE    *
      * FRAMED BY HD/TL (WCSU0030). GL-SORT-SEQ: 0 HD, 1 RATE,         *
      * 2 NOGD, 4 TL.                                                  *
      *================================================================*
       01  ADV-GRID-LOOKUP-REC.
           05  GL-REC-TYPE              PIC X(2).
           05  GL-ADVISOR-ID            PIC X(8).
           05  GL-GRID-ID               PIC X(10).
           05  GL-T12                   PIC S9(11)V99 COMP-3.
           05  GL-FLOOR                 PIC S9(11)V99 COMP-3.
           05  GL-RATE                  PIC S9(1)V9(4) COMP-3.
           05  GL-TIER                  PIC 9(1).
           05  GL-RESULT                PIC X(4).
           05  GL-BUS-DATE              PIC 9(8).
           05  GL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(83).
           05  GL-SORT-SEQ              PIC X(1).
