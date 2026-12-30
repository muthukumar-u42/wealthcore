      *================================================================*
      * ADVCTRLD - TRAIL CREDIT LOAD RESULT (ADVB1300)                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 180. ONE RECORD PER ADVISOR LEG OF A TRAIL RECEIPT.      *
      * TL-ALLOC:  CRED ALLOCATED BY THE SPLIT AGREEMENT;              *
      *            DFLT NO ACTIVE SPLIT AGREEMENT, 100% TO THE         *
      *                 PRIMARY ADVISOR;                               *
      *            NONE RECEIPT NOT ALLOCATED (STALE OR REJECTED).     *
      * TL-RESULT: LOAD LOADED INTO WCL.ADV.PROD.KSDS (SOURCE TRAL);   *
      *   DUP PRODUCTION KEY ALREADY LOADED (RERUN), NOTHING ADDED;    *
      *   STALE RECEIPT OF ANOTHER DATE, NOT LOADED;                   *
      *   REJ  REJECTED (UNKNOWN ACCOUNT, AMOUNT NOT POSITIVE,         *
      *        SPLIT LEGS NOT 100%), NOT LOADED.                       *
      * FILES WCL.ADV.JADVTRAL.TRAILLD(+1) AND WCL.ADV.TRLLCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). TL-SORT-SEQ: 0 HD, 1 LOAD,         *
      * 2 DUP, 3 STALE OR REJ, 4 TL.                                   *
      *================================================================*
       01  ADV-TRAIL-LOAD-REC.
           05  TL-REC-TYPE              PIC X(2).
           05  TL-ADVISOR-ID            PIC X(8).
           05  TL-PERIOD                PIC 9(6).
           05  TL-RECEIPT-ID            PIC X(16).
           05  TL-LEG-NO                PIC 9(1).
           05  TL-ACCOUNT-NO            PIC X(10).
           05  TL-FUND-ID               PIC X(12).
           05  TL-ROLE                  PIC X(1).
           05  TL-SPLIT-PCT             PIC S9(3)V9(4) COMP-3.
           05  TL-RECEIVED              PIC S9(13)V99 COMP-3.
           05  TL-CREDIT                PIC S9(13)V99 COMP-3.
           05  TL-ALLOC                 PIC X(4).
           05  TL-RESULT                PIC X(5).
           05  TL-RECEIPT-DATE          PIC 9(8).
           05  TL-BUS-DATE              PIC 9(8).
           05  TL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(62).
           05  TL-SORT-SEQ              PIC X(1).
