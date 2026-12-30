      *================================================================*
      * ADVCT12R - T12 ROLL RESULT (ADVB1500)                          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER ADVISOR ON THE FIRST BUSINESS DAY    *
      * OF THE MONTH. ADV-BR-013: T12 = PRODUCTION CREDIT OF THE 12    *
      * COMPLETED MONTHS BEFORE THE PAYOUT MONTH.                      *
      * T2-RESULT: ROLL T12 ROLLED: ADDED THE NEW COMPLETED MONTH AND  *
      *              SUBTRACTED THE MONTH THAT LEFT THE WINDOW;        *
      *   KEEP THE MONTH LEAVING THE WINDOW IS ON OR BEFORE THE        *
      *        CONVERSION PERIOD 202602, WHOSE PRODUCTION IS NOT IN    *
      *        WCL.ADV.PROD.KSDS: T12 UNCHANGED, AS-OF ADVANCED;       *
      *   DONE T12 ALREADY ROLLED TO THE PRIOR MONTH (RERUN).          *
      * FILES WCL.ADV.JADVT12R.T12ROLL(+1) AND WCL.ADV.T12RCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). T2-SORT-SEQ: 0 HD, 1 ROLL,         *
      * 2 KEEP, 3 DONE, 4 TL.                                          *
      *================================================================*
       01  ADV-T12-ROLL-REC.
           05  T2-REC-TYPE              PIC X(2).
           05  T2-ADVISOR-ID            PIC X(8).
           05  T2-PAY-PERIOD            PIC 9(6).
           05  T2-ASOF-BEFORE           PIC 9(6).
           05  T2-ASOF-AFTER            PIC 9(6).
           05  T2-OLD-T12               PIC S9(13)V99 COMP-3.
           05  T2-ADDED                 PIC S9(13)V99 COMP-3.
           05  T2-DROPPED               PIC S9(13)V99 COMP-3.
           05  T2-NEW-T12               PIC S9(13)V99 COMP-3.
           05  T2-RESULT                PIC X(4).
           05  T2-BUS-DATE              PIC 9(8).
           05  T2-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(61).
           05  T2-SORT-SEQ              PIC X(1).
