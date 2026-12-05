      *================================================================*
      * CSHCAOUT - DAILY ACCRUAL DETAIL (ACCROUT GDG) LRECL 100        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * ONE LINE PER ACCOUNT/TYPE/PERIOD ACCRUED IN A RUN (CSH_INT_   *
      * ACCRUAL SHAPE: ACCOUNT, DATE, BALANCE, RATE, ACCRUAL 6 DP).   *
      *================================================================*
       01  CSH-ACCR-OUT.
           05  AO-ACCOUNT-NO            PIC X(10).
           05  AO-TYPE                  PIC X(2).
           05  AO-BUS-DATE              PIC 9(8).
           05  AO-PERIOD                PIC 9(6).
           05  AO-BALANCE               PIC S9(13)V99   COMP-3.
           05  AO-RATE                  PIC S9(3)V9(6)  COMP-3.
           05  AO-DAYS                  PIC 9(3).
           05  AO-ACCRUAL               PIC S9(9)V9(6)  COMP-3.
           05  AO-MTD                   PIC S9(9)V9(6)  COMP-3.
           05  AO-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(26).
