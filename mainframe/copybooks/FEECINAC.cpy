      *================================================================*
      * FEECINAC - INACTIVITY FEE CONTROL RESULT (FEEB4200)            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER OPEN ACCOUNT (NOT HOUSE).            *
      * IA-ACTIVITY: ACTV ACTIVE, INAC INACTIVE (NO CLIENT-INITIATED   *
      *   CASH MOVEMENT AND NO POSITION ACTIVITY FOR 3 YEARS OR MORE,  *
      *   CLI-BR-032 DEFAULT), NEWA OPENED LESS THAN 3 YEARS AGO.      *
      * IA-RESULT: NONE NO INACTIVITY FEE (FEE-BR-050: INACTIVITY FEE  *
      *   NONE); VIOL AN INACTIVITY FEE WAS CHARGED (MOVEMENT TYPE     *
      *   IACT OR ACCOUNT FEE LEDGER INAC CHARGED) - REJECT SEV 4.     *
      * FILES WCL.FEE.JFEEINAC.INACTV(+1) AND WCL.FEE.INACCUR ARE      *
      * FRAMED BY HD/TL (WCSU0030). IA-SORT-SEQ: 0 HD, 1 VIOL,         *
      * 2 INAC, 3 ACTV / NEWA, 4 TL.                                   *
      *================================================================*
       01  FEE-INACT-REC.
           05  IA-ACCOUNT-NO            PIC X(10).
           05  IA-HOUSEHOLD-ID          PIC X(10).
           05  IA-ACCT-TYPE             PIC X(2).
           05  IA-ACCT-STATUS           PIC X(8).
           05  IA-BUS-DATE              PIC 9(8).
           05  IA-OPEN-DATE             PIC 9(8).
           05  IA-LAST-CLIENT           PIC 9(8).
           05  IA-LAST-POSITION         PIC 9(8).
           05  IA-LAST-ACTIVITY         PIC 9(8).
           05  IA-INACTIVE-DAYS         PIC 9(5).
           05  IA-ACTIVITY              PIC X(4).
           05  IA-RESULT                PIC X(4).
           05  IA-FEE-CHARGED           PIC S9(13)V99 COMP-3.
           05  IA-FEE-CNT               PIC 9(3).
           05  IA-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(39).
           05  IA-SORT-SEQ              PIC X(1).
