      *================================================================*
      * ADVCHAIR - DISCOUNT AND SMALL-TICKET HAIRCUT (ADVU3300)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER PRODUCTION LEG OF THE PRIOR          *
      * COMPENSATION MONTH (ADV-BR-016 / ADV-BR-017).                  *
      * HC-RESULT: GRID  GRID RATE;                                    *
      *            SMLL  SMALL-TICKET FLAT RATE;                       *
      *            HAIR  GRID RATE LESS THE DEEP-DISCOUNT HAIRCUT;     *
      *            NOGD  ADVISOR OR GRID NOT FOUND.                    *
      * FILES WCL.ADV.JADVHAIR.HAIRCUT(+1) AND WCL.ADV.HAIRCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). HC-SORT-SEQ: 0 HD, 1 GRID,         *
      * 2 SMLL, 3 HAIR, 4 NOGD, 5 TL.                                  *
      *================================================================*
       01  ADV-HAIRCUT-REC.
           05  HC-REC-TYPE              PIC X(2).
           05  HC-ADVISOR-ID            PIC X(8).
           05  HC-PERIOD                PIC 9(6).
           05  HC-TRADE-ID              PIC X(20).
           05  HC-LEG-NO                PIC 9(1).
           05  HC-SOURCE                PIC X(4).
           05  HC-COMMISSION            PIC S9(9)V99 COMP-3.
           05  HC-DISCOUNT              PIC S9(9)V99 COMP-3.
           05  HC-DISC-PCT              PIC S9(3)V9(4) COMP-3.
           05  HC-GRID-RATE             PIC S9(1)V9(4) COMP-3.
           05  HC-RATE                  PIC S9(1)V9(4) COMP-3.
           05  HC-RESULT                PIC X(4).
           05  HC-BUS-DATE              PIC 9(8).
           05  HC-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(58).
           05  HC-SORT-SEQ              PIC X(1).
