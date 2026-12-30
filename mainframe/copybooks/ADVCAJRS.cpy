      *================================================================*
      * ADVCAJRS - PRODUCTION ADJUSTMENT RESULT (ADVB1400)             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 160. ONE RECORD PER ADJUSTMENT REQUEST.                  *
      * AR-RESULT: LOAD APPROVED ADJUSTMENT LOADED INTO                *
      *              WCL.ADV.PROD.KSDS (SOURCE ADJS, STATUS L);        *
      *   DUP  PRODUCTION KEY ALREADY LOADED (RERUN), NOTHING ADDED;   *
      *   PEND NOT APPROVED (STATUS P OR R), NOT LOADED;               *
      *   STALE REQUEST OF ANOTHER BUSINESS DATE, NOT LOADED;          *
      *   REJ  REJECTED: UNKNOWN ADVISOR, ZERO AMOUNT, MAKER MISSING,  *
      *        CHECKER MISSING, OR CHECKER = MAKER. NOT LOADED.        *
      * FILES WCL.ADV.JADVADJS.ADJRES(+1) AND WCL.ADV.ADJSCUR ARE      *
      * FRAMED BY HD/TL (WCSU0030). AR-SORT-SEQ: 0 HD, 1 LOAD,         *
      * 2 DUP, 3 PEND/STALE/REJ, 4 TL.                                 *
      *================================================================*
       01  ADV-ADJUST-RES.
           05  AR-REC-TYPE              PIC X(2).
           05  AR-ADVISOR-ID            PIC X(8).
           05  AR-PERIOD                PIC 9(6).
           05  AR-ADJUST-ID             PIC X(16).
           05  AR-AMOUNT                PIC S9(13)V99 COMP-3.
           05  AR-REASON                PIC X(4).
           05  AR-MAKER                 PIC X(8).
           05  AR-CHECKER               PIC X(8).
           05  AR-STATUS                PIC X(1).
           05  AR-RESULT                PIC X(5).
           05  AR-REQ-BUS-DATE          PIC 9(8).
           05  AR-BUS-DATE              PIC 9(8).
           05  AR-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(61).
           05  AR-SORT-SEQ              PIC X(1).
