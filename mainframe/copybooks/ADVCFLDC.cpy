      *================================================================*
      * ADVCFLDC - FEE-BASED PRODUCTION CREDIT LOAD RESULT (ADVB1200)  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER ADVISOR LEG OF THE FEE-BASED         *
      * PRODUCTION EXTRACT WCL.FEE.JFEEPROD.FEEPROD(0) (FEEB7100) OF   *
      * THE BUSINESS DATE.                                             *
      * FL-RESULT: LOAD LOADED INTO WCL.ADV.PROD.KSDS (SOURCE FEE);    *
      *   DUP PRODUCTION KEY ALREADY LOADED (RERUN), NOTHING ADDED;    *
      *   STALE LEG OF ANOTHER BUSINESS DATE, NOT LOADED;              *
      *   REJ  CREDIT NOT POSITIVE, REJECTED SEV 4, NOT LOADED.        *
      * FILES WCL.ADV.JADVFEEB.FEELOAD(+1) AND WCL.ADV.FEELCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). FL-SORT-SEQ: 0 HD, 1 LOAD,         *
      * 2 DUP, 3 STALE OR REJ, 4 TL.                                   *
      *================================================================*
       01  ADV-FEELOAD-REC.
           05  FL-REC-TYPE              PIC X(2).
           05  FL-ADVISOR-ID            PIC X(8).
           05  FL-PERIOD                PIC 9(6).
           05  FL-INVOICE-ID            PIC X(16).
           05  FL-LEG-NO                PIC 9(1).
           05  FL-ACCOUNT-NO            PIC X(10).
           05  FL-ROLE                  PIC X(1).
           05  FL-SPLIT-PCT             PIC S9(3)V9(4) COMP-3.
           05  FL-COLLECTED             PIC S9(13)V99 COMP-3.
           05  FL-CREDIT                PIC S9(13)V99 COMP-3.
           05  FL-FEE-SOURCE            PIC X(4).
           05  FL-RESULT                PIC X(4).
           05  FL-LEG-BUS-DATE          PIC 9(8).
           05  FL-BUS-DATE              PIC 9(8).
           05  FL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(45).
           05  FL-SORT-SEQ              PIC X(1).
