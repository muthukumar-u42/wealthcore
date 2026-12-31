      *================================================================*
      * ADVCRECV - ADVISOR RECEIVABLE RECOVERY (ADVB4200)              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER STORED PAYOUT RECEIVABLE (ADV-BR-041)*
      * RV-RESULT: NEW  RECEIVABLE OF THE COMPENSATION MONTH, NOT YET  *
      *              IN RECOVERY;                                      *
      *   RECV RECOVERY IN PROGRESS (1 OR 2 MONTHS AFTER THE ORIGIN);  *
      *   DONE RECOVERED, 3 OR MORE MONTHS AFTER THE ORIGIN.           *
      * RECOVERY IS IN THREE EQUAL INSTALMENTS; THE THIRD TAKES THE    *
      * ROUNDING REMAINDER.                                            *
      * FILES WCL.ADV.JADVRECV.RECEIV(+1) AND WCL.ADV.RECVCUR ARE      *
      * FRAMED BY HD/TL (WCSU0030). RV-SORT-SEQ: 0 HD, 1 NEW,          *
      * 2 RECV, 3 DONE, 4 TL.                                          *
      *================================================================*
       01  ADV-RECEIVABLE-REC.
           05  RV-REC-TYPE              PIC X(2).
           05  RV-ADVISOR-ID            PIC X(8).
           05  RV-ORIG-PERIOD           PIC 9(6).
           05  RV-ASOF-PERIOD           PIC 9(6).
           05  RV-RECEIVABLE            PIC S9(9)V99 COMP-3.
           05  RV-INSTALMENT            PIC S9(9)V99 COMP-3.
           05  RV-RECOVERED             PIC S9(9)V99 COMP-3.
           05  RV-REMAINING             PIC S9(9)V99 COMP-3.
           05  RV-MONTHS                PIC 9(2).
           05  RV-RESULT                PIC X(4).
           05  RV-BUS-DATE              PIC 9(8).
           05  RV-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(73).
           05  RV-SORT-SEQ              PIC X(1).
