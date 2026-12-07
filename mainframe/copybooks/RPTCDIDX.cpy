      *================================================================*
      * RPTCDIDX - OFFICIAL DOCUMENT INDEX (RPT_DOC_INDEX)             *
      *            WCx.RPT.DOCINDX.KSDS LRECL 200, KEY DX-DOC-ID (25)  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * RPT-BR-061 EVERY OFFICIAL DOCUMENT IS INDEXED WITH A RETENTION *
      * CLASS. NOTICES, CONFIRMS AND STATEMENTS: 17A-4(B), MODELLED AS *
      * 6 YEARS; THE FIRST 2 YEARS ARE EASILY ACCESSIBLE (HOT TIER).   *
      * A LEGAL HOLD (DX-LEGAL-HOLD 'Y') OVERRIDES DELETION.           *
      * DOC ID = DOC TYPE (5) + ACCOUNT (10) + PERIOD (8) + SEQ (2).   *
      *================================================================*
       01  RPT-DOCINDX-REC.
           05  DX-DOC-ID.
               10  DX-DOC-TYPE          PIC X(5).
                   88  DX-MARGIN-CALL       VALUE 'MCALL'.
                   88  DX-LIQ-NOTICE        VALUE 'MLIQN'.
               10  DX-ACCOUNT-NO        PIC X(10).
               10  DX-PERIOD            PIC 9(8).
               10  DX-SEQ               PIC 9(2).
           05  DX-CLIENT-ID             PIC X(10).
           05  DX-CREATE-DATE           PIC 9(8).
           05  DX-RUN-ID                PIC X(16).
           05  DX-SOURCE-JOB            PIC X(8).
           05  DX-OBJECT-KEY            PIC X(44).
           05  DX-RET-CLASS             PIC X(8).
           05  DX-HOT-UNTIL             PIC 9(8).
           05  DX-RETAIN-UNTIL          PIC 9(8).
           05  DX-LEGAL-HOLD            PIC X(1).
               88  DX-ON-HOLD               VALUE 'Y'.
           05  DX-DELIVERY              PIC X(4).
               88  DX-MAIL                  VALUE 'MAIL'.
               88  DX-EDELIVERY             VALUE 'EDEL'.
               88  DX-HELD                  VALUE 'HOLD'.
           05  DX-AMOUNT                PIC S9(13)V99   COMP-3.
           05  DX-LINES                 PIC 9(4).
           05  DX-STATUS                PIC X(4).
               88  DX-PUBLISHED             VALUE 'PUBL'.
               88  DX-UNDELIVERED           VALUE 'HELD'.
           05  FILLER                   PIC X(44).
