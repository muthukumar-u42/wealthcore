      *================================================================*
      * FEECPAYR - PAYING ACCOUNT COLLECTION RESULT (FEEB3200)         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER INVOICE FEEB3100 LEFT UNCOLLECTED    *
      * (LIQD / ALRT / WOFF) ON THE BUSINESS DATE.                     *
      * PR-RESULT: PPAY DEBITED FROM THE DESIGNATED PAYING ACCOUNT;    *
      *   NOPY NO DESIGNATION IN FORCE; BLKI BLOCKED (IRA BILLED       *
      *   ACCOUNT, FEE-BR-041); NOCN NO WRITTEN CONSENT; DIFFH PAYER   *
      *   NOT IN THE SAME HOUSEHOLD; SELF PAYER = BILLED ACCOUNT;      *
      *   NOAC PAYER UNKNOWN OR WITHOUT A CASH BALANCE; INSF PAYER     *
      *   CASH / SWEEP NOT ENOUGH; DONE INVOICE NO LONGER OPEN.        *
      * FILES WCL.FEE.JFEEPAYR.PAYRES(+1) AND WCL.FEE.PAYRCUR ARE      *
      * FRAMED BY HD/TL (WCSU0030). PR-SORT-SEQ: 0 HD, 1 PPAY,         *
      * 2 BLOCKED / REJECTED DESIGNATIONS, 3 NOPY / INSF / DONE, 4 TL. *
      *================================================================*
       01  FEE-PAYRES-REC.
           05  PR-ACCOUNT-NO            PIC X(10).
           05  PR-PERIOD                PIC X(6).
           05  PR-BILL-TYPE             PIC X(1).
           05  PR-INVOICE-ID            PIC X(16).
           05  PR-PAYER-ACCT            PIC X(10).
           05  PR-BUS-DATE              PIC 9(8).
           05  PR-COLL-RESULT           PIC X(4).
           05  PR-RESULT                PIC X(4).
           05  PR-ACCT-TYPE             PIC X(2).
           05  PR-AGE-DAYS              PIC 9(3).
           05  PR-AMOUNT                PIC S9(13)V99 COMP-3.
           05  PR-FROM-CASH             PIC S9(13)V99 COMP-3.
           05  PR-FROM-SWEEP            PIC S9(13)V99 COMP-3.
           05  PR-PAYER-AVAIL           PIC S9(13)V99 COMP-3.
           05  PR-MOVE-ID               PIC X(16).
           05  PR-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(14).
           05  PR-SORT-SEQ              PIC X(1).
