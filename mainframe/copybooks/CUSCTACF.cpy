      *================================================================*
      * CUSCTACF - TRANSFER AGENT / DRS CONFIRMATION  LRECL 100        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE TRANSFER-AGENT CONFIRMATION. TC-TYPE LGRM IS LEGEND        *
      * REMOVAL. TC-TYPE DRS  IS A DRS CONFIRMATION. BOTH RELEASE      *
      * RESTRICTED SHARES FROM TRAN TO DTC (CUS-BR-003).               *
      *================================================================*
       01  CUS-TACF-REQ.
           05  TC-REF                   PIC X(20).
           05  TC-ACCOUNT-NO            PIC X(10).
           05  TC-SECURITY-ID           PIC X(12).
           05  TC-TYPE                  PIC X(4).
           05  TC-QTY                   PIC S9(13)V9(4) COMP-3.
           05  TC-BUS-DATE              PIC 9(8).
           05  FILLER                   PIC X(37).
