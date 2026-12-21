      *================================================================*
      * FEECCOLL - FEE COLLECTION RESULT (FEEB3100)                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER OPEN FEE INVOICE (STATUS IS) THAT IS *
      * DUE FOR COLLECTION (ISSUED BEFORE THE BUSINESS DATE).          *
      * CL-RESULT: PAID DEBITED FROM CASH / SWEEP OF THE BILLED        *
      *   ACCOUNT; LIQD NOT ENOUGH CASH / SWEEP, LIQUIDATION PROPOSAL; *
      *   ALRT UNCOLLECTED 30 DAYS OR MORE (ADVISOR ALERT); WOFF       *
      *   UNCOLLECTED 60 DAYS OR MORE (WRITE-OFF REVIEW); RFND REFUND  *
      *   INVOICE LEFT TO THE REFUND RUN (FEEB3300); SKIP NOT YET DUE. *
      * FILES WCL.FEE.JFEECOLL.COLLECT(+1) AND WCL.FEE.COLLCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). CL-SORT-SEQ: 0 HD, 1 PAID,         *
      * 2 LIQD / ALRT / WOFF, 3 RFND / SKIP, 4 TL.                     *
      *================================================================*
       01  FEE-COLLECT-REC.
           05  CL-ACCOUNT-NO            PIC X(10).
           05  CL-PERIOD                PIC X(6).
           05  CL-BILL-TYPE             PIC X(1).
           05  CL-INVOICE-ID            PIC X(16).
           05  CL-HOUSEHOLD-ID          PIC X(10).
           05  CL-BUS-DATE              PIC 9(8).
           05  CL-ISSUE-DATE            PIC 9(8).
           05  CL-AGE-DAYS              PIC 9(3).
           05  CL-RESULT                PIC X(4).
           05  CL-ACCT-TYPE             PIC X(2).
           05  CL-AMOUNT                PIC S9(13)V99 COMP-3.
           05  CL-FROM-CASH             PIC S9(13)V99 COMP-3.
           05  CL-FROM-SWEEP            PIC S9(13)V99 COMP-3.
           05  CL-AVAILABLE             PIC S9(13)V99 COMP-3.
           05  CL-SHORTFALL             PIC S9(13)V99 COMP-3.
           05  CL-MOVE-ID               PIC X(16).
           05  CL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(9).
           05  CL-SORT-SEQ              PIC X(1).
