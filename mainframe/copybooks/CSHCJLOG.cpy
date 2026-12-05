      *================================================================*
      * CSHCJLOG - CASH JOURNAL LOG KSDS WCx.CSH.JOURNAL.KSDS LRECL 150*
      *            KEY JL-REQUEST-ID. ONE ROW PER PROCESSED REQUEST     *
      *            (POSTED OR REJECTED): REPLAY GUARD AND IRA          *
      *            CONTRIBUTION YEAR-TO-DATE SOURCE (CSHB5400)         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-JOURNAL-LOG.
           05  JL-REQUEST-ID            PIC X(16).
           05  JL-FROM-ACCT             PIC X(10).
           05  JL-TO-ACCT               PIC X(10).
           05  JL-AMOUNT                PIC S9(13)V99   COMP-3.
           05  JL-IRA-CODE              PIC X(2).
           05  JL-TAX-YEAR              PIC 9(4).
           05  JL-STATUS                PIC X(2).
               88  JL-POSTED                VALUE 'PO'.
               88  JL-REJECTED              VALUE 'RJ'.
           05  JL-APPROVAL              PIC X(4).
           05  JL-RULE-ID               PIC X(12).
           05  JL-BUS-DATE              PIC 9(8).
           05  JL-DEBIT-MOVE            PIC X(16).
           05  JL-CREDIT-MOVE           PIC X(16).
           05  JL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(26).
