      *================================================================*
      * CSHCLRGM - LARGE CASH MOVEMENT (CSHR7200) LRECL 150.           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER LARGE ITEM OF THE BUSINESS DATE, WRITTEN TO THE *
      * CURRENT FILE WCL.CSH.LRGCUR (READ BY THE CSH DECISION REPORT): *
      *   LM-KIND MOVE  - ONE EXTERNAL MOVEMENT >= THRESHOLD           *
      *   LM-KIND AGG   - ACCOUNT WHOSE CREDITS OR DEBITS OF THE DAY   *
      *                   REACH THE THRESHOLD WITHOUT ONE LARGE MOVE   *
      *                   (POSSIBLE STRUCTURING)                       *
      *   LM-KIND WIRE  - WIRE REQUEST OF THE DAY NOT POSTED           *
      *                   (PENDING APPROVAL / REJECTED), >= THRESHOLD  *
      * LM-DIRECTION C CREDIT / D DEBIT. LM-AMOUNT SIGNED.             *
      *================================================================*
       01  CSH-LARGE-MOVE-REC.
           05  LM-ACCOUNT-NO            PIC X(10).
           05  LM-BUS-DATE              PIC 9(8).
           05  LM-KIND                  PIC X(4).
           05  LM-MOVE-ID               PIC X(16).
           05  LM-TYPE                  PIC X(4).
           05  LM-DIRECTION             PIC X(1).
           05  LM-AMOUNT                PIC S9(13)V99   COMP-3.
           05  LM-DAY-CREDITS           PIC S9(13)V99   COMP-3.
           05  LM-DAY-DEBITS            PIC S9(13)V99   COMP-3.
           05  LM-SOURCE-APP            PIC X(3).
           05  LM-SOURCE-REF            PIC X(20).
           05  LM-STATUS                PIC X(2).
           05  LM-THRESHOLD             PIC S9(13)V99   COMP-3.
           05  LM-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(34).
