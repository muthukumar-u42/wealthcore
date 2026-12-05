      *================================================================*
      * CSHCACHL - ACH LEDGER KSDS WCx.CSH.ACH.KSDS LRECL 150          *
      *            KEY AL-REQUEST-ID. REPLAY GUARD, NEXT-DAY DEPOSITS  *
      *            (SC), RETURN MATCHING AND THE 10-DAY DEPOSIT HOLD   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-ACH-LEDGER.
           05  AL-REQUEST-ID            PIC X(16).
           05  AL-ACCOUNT-NO            PIC X(10).
           05  AL-DIRECTION             PIC X(1).
           05  AL-AMOUNT                PIC S9(13)V99   COMP-3.
           05  AL-SUBMIT-DATE           PIC 9(8).
           05  AL-EFF-DATE              PIC 9(8).
      *    SC SCHEDULED (NEXT-DAY DEPOSIT, PENDING CREDIT), PO POSTED,
      *    RT RETURNED, RJ REJECTED
           05  AL-STATUS                PIC X(2).
               88  AL-SCHEDULED             VALUE 'SC'.
               88  AL-POSTED                VALUE 'PO'.
               88  AL-RETURNED              VALUE 'RT'.
               88  AL-REJECTED              VALUE 'RJ'.
           05  AL-RULE-ID               PIC X(12).
           05  AL-RETURN-CODE           PIC X(3).
           05  AL-RETURN-DATE           PIC 9(8).
           05  AL-HOLD-UNTIL            PIC 9(8).
           05  AL-MOVE-ID               PIC X(16).
           05  AL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(34).
