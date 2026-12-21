      *================================================================*
      * CSHCHIST - CASH BALANCE HISTORY (WCL.CSH.CASHHIST.ESDS) LRECL 200.
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * WRITTEN BY CSHB2300 BALANCE ROLL: ONE RECORD PER ACCOUNT AND   *
      * BUSINESS DATE WITH THE CLOSING BUCKETS, THE OPENING CASH NET   *
      * OF THE DAY (CLOSING OF THE PREVIOUS ROLL), THE DAY NET AND THE *
      * ROLL RECONCILIATION RESULT (NEW / OK / BREAK, REC-BR-010).     *
      *================================================================*
       01  CSH-CASH-HIST-REC.
           05  CH-ACCOUNT-NO            PIC X(10).
           05  CH-BUS-DATE              PIC 9(8).
           05  CH-CLIENT-ID             PIC X(10).
           05  CH-ACCT-TYPE             PIC X(2).
           05  CH-ACCT-STATUS           PIC X(8).
           05  CH-CASH-BAL              PIC S9(13)V99   COMP-3.
           05  CH-SWEEP-BAL             PIC S9(13)V99   COMP-3.
           05  CH-MARGIN-DEBIT          PIC S9(13)V99   COMP-3.
           05  CH-SHORT-BAL             PIC S9(13)V99   COMP-3.
           05  CH-PENDING-CREDIT        PIC S9(13)V99   COMP-3.
           05  CH-PENDING-DEBIT         PIC S9(13)V99   COMP-3.
           05  CH-CASH-NET              PIC S9(13)V99   COMP-3.
           05  CH-OPEN-NET              PIC S9(13)V99   COMP-3.
           05  CH-DAY-NET               PIC S9(13)V99   COMP-3.
           05  CH-DAY-CNT               PIC 9(5).
           05  CH-RECON                 PIC X(5).
           05  CH-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(64).
