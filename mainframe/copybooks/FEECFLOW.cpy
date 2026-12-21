      *================================================================*
      * FEECFLOW - SIGNIFICANT FLOW ADJUSTMENT (FEEB2500)              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER SIGNIFICANT FLOW GROUP OF AN         *
      * ADVISORY ACCOUNT (FEE-BR-032): RESULT ADJ (NEW), DUP (ALREADY  *
      * STORED, RERUN), NOVL (NO VALUATION), NOSC (SCHEDULE UNKNOWN).  *
      * ALSO THE RECORD OF WCL.FEE.FLOWADJ.KSDS, KEY FL-KEY (26) =     *
      * ACCOUNT + FLOW END DATE + FLOW START DATE.                     *
      * FILES WCL.FEE.JFEEFLOW.FLOWADJ(+1) AND WCL.FEE.FLOWCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). FL-SORT-SEQ: 0 HD, 1 ADJ/DUP,      *
      * 2 NOVL/NOSC, 3 TL.                                             *
      *================================================================*
       01  FEE-FLOW-REC.
           05  FL-KEY.
               10  FL-ACCOUNT-NO        PIC X(10).
               10  FL-FLOW-END          PIC 9(8).
               10  FL-FLOW-START        PIC 9(8).
           05  FL-BUS-DATE              PIC 9(8).
           05  FL-HOUSEHOLD-ID          PIC X(10).
           05  FL-PERIOD                PIC X(6).
           05  FL-SCHED-ID              PIC X(8).
           05  FL-RESULT                PIC X(4).
           05  FL-FLOW-CNT              PIC 9(3).
           05  FL-BD-SPAN               PIC 9(3).
           05  FL-NET-FLOW              PIC S9(13)V99   COMP-3.
           05  FL-AUM-BEFORE            PIC S9(13)V99   COMP-3.
           05  FL-AUM-AFTER             PIC S9(13)V99   COMP-3.
           05  FL-ANN-BEFORE            PIC S9(13)V9(4) COMP-3.
           05  FL-ANN-AFTER             PIC S9(13)V9(4) COMP-3.
           05  FL-DAYS-LEFT             PIC 9(3).
           05  FL-YEAR-DAYS             PIC 9(3).
           05  FL-ADJUST                PIC S9(13)V99   COMP-3.
           05  FL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(9).
           05  FL-SORT-SEQ              PIC X(1).
