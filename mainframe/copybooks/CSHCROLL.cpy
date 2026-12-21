      *================================================================*
      * CSHCROLL - BALANCE ROLL CONTROL (WCL.CSH.ROLLCTL.KSDS) LRECL 100
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER ACCOUNT: BUSINESS DATE OF THE LAST BALANCE ROLL *
      * (CSHB2300), ITS OPENING AND CLOSING CASH NET. A RERUN ON THE   *
      * SAME DATE KEEPS THE OPENING AND DOES NOT APPEND THE HISTORY.   *
      *================================================================*
       01  CSH-ROLLCTL-REC.
           05  RL-ACCOUNT-NO            PIC X(10).
           05  RL-BUS-DATE              PIC 9(8).
           05  RL-OPEN-NET              PIC S9(13)V99   COMP-3.
           05  RL-CLOSE-NET             PIC S9(13)V99   COMP-3.
           05  RL-RUN-ID                PIC X(16).
           05  RL-RERUNS                PIC 9(3).
           05  FILLER                   PIC X(47).
