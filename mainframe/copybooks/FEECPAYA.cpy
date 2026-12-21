      *================================================================*
      * FEECPAYA - DESIGNATED FEE PAYING ACCOUNT (FEEB3200)            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 100, KEY PA-ACCOUNT-NO (THE BILLED ACCOUNT).             *
      * WCL.FEE.PAYACCT.KSDS: THE ACCOUNT THAT PAYS THE ADVISORY FEES  *
      * OF THE BILLED ACCOUNT WHEN ITS OWN CASH / SWEEP IS NOT ENOUGH  *
      * (FEE-BR-040 (2)). PA-CONSENT = Y ONLY WITH THE WRITTEN        *
      * CONSENT OF THE PAYING ACCOUNT HOLDER (PA-CONSENT-REF).        *
      * EFFECTIVE PA-EFF-DATE .. PA-END-DATE (0 = OPEN ENDED).         *
      *================================================================*
       01  FEE-PAYACCT-REC.
           05  PA-ACCOUNT-NO            PIC X(10).
           05  PA-PAYER-ACCT            PIC X(10).
           05  PA-CONSENT               PIC X(1).
           05  PA-CONSENT-REF           PIC X(20).
           05  PA-EFF-DATE              PIC 9(8).
           05  PA-END-DATE              PIC 9(8).
           05  PA-STATUS                PIC X(1).
           05  PA-MAKER                 PIC X(8).
           05  PA-CHECKER               PIC X(8).
           05  FILLER                   PIC X(26).
