      *================================================================*
      * ADVCAJIN - PRODUCTION ADJUSTMENT REQUEST, FROM adjreq.yaml     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE MANUAL PRODUCTION ADJUSTMENT (AD07 MAKER,       *
      * AD08 CHECKER). AJ-AMOUNT IS SIGNED: POSITIVE ADDS PRODUCTION   *
      * CREDIT, NEGATIVE REDUCES IT.                                   *
      * AJ-STATUS: A APPROVED, P PENDING, R REJECTED BY THE CHECKER.   *
      * AJ-BUS-DATE 0 = THE BUSINESS DATE OF THE RUN.                  *
      * FILE WCL.ADV.IN.ADJREQ(+1), FRAMED BY HD/TL (WCSU0030).        *
      *================================================================*
       01  ADV-ADJUST-REQ.
           05  AJ-REC-TYPE              PIC X(2).
           05  AJ-ADJUST-ID             PIC X(16).
           05  AJ-ADVISOR-ID            PIC X(8).
           05  AJ-AMOUNT                PIC S9(13)V99 COMP-3.
           05  AJ-REASON                PIC X(4).
           05  AJ-MAKER                 PIC X(8).
           05  AJ-CHECKER               PIC X(8).
           05  AJ-STATUS                PIC X(1).
           05  AJ-BUS-DATE              PIC 9(8).
           05  FILLER                   PIC X(87).
