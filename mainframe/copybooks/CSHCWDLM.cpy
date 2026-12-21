      *================================================================*
      * CSHCWDLM - WITHDRAWAL LIMIT REVIEW RECORD (CSHB5500)           *
      *            WCL.CSH.JCSHWDLM.WDLREV(+1) LRECL 250               *
      *            ONE RECORD PER ACCOUNT WITH A WITHDRAWAL (ACH       *
      *            WITHDRAWAL ACHW, CHECK CHKD, JOURNAL DEBIT JNLD)     *
      *            VALUED ON THE BUSINESS DATE                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * WL-RESULT  OK    WITHIN THE LIMITS                             *
      *            EXCP  LIMIT BREACH / BLOCKED WITHDRAWAL (SEV 4)     *
      *            REVW  MARGIN CAP NOT VERIFIABLE / RAPID MOVEMENT    *
      *                  (SEV 2, AML / MARGIN DESK REVIEW)             *
      * WL-RULE-ID CSH-BR-030 LIMIT OR BLOCK, SV-05 RAPID MOVEMENT     *
      *================================================================*
       01  CSH-WDL-REVIEW.
           05  WL-ACCOUNT-NO            PIC X(10).
           05  WL-BUS-DATE              PIC 9(8).
           05  WL-CLIENT-ID             PIC X(10).
           05  WL-ACCT-TYPE             PIC X(2).
           05  WL-ACCT-STATUS           PIC X(8).
           05  WL-ACH-AMT               PIC S9(13)V99   COMP-3.
           05  WL-CHECK-AMT             PIC S9(13)V99   COMP-3.
           05  WL-JRNL-AMT              PIC S9(13)V99   COMP-3.
           05  WL-TOTAL-WD              PIC S9(13)V99   COMP-3.
           05  WL-WD-CNT                PIC 9(5).
           05  WL-CASH-AVAIL            PIC S9(13)V99   COMP-3.
           05  WL-MARGIN-CAP            PIC S9(13)V99   COMP-3.
           05  WL-MARGIN-DATE           PIC 9(8).
           05  WL-LIMIT                 PIC S9(13)V99   COMP-3.
           05  WL-DEPOSIT-AMT           PIC S9(13)V99   COMP-3.
           05  WL-DEPOSIT-DATE          PIC 9(8).
           05  WL-THIRD-AMT             PIC S9(13)V99   COMP-3.
           05  WL-RESULT                PIC X(4).
           05  WL-REASON                PIC X(8).
           05  WL-RULE-ID               PIC X(12).
           05  WL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(79).
