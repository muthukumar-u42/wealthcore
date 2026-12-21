      *================================================================*
      * CSHCOFAC - BENEFICIARY OFAC RE-SCREEN RESULT (CSHB5600)        *
      *            WCL.CSH.JCSHOFAC.OFACRES(+1) LRECL 200              *
      *            ONE RECORD PER ACTIVE BENEFICIARY SCREENED          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * OF-RESULT  CLR  NO WATCH-LIST MATCH                            *
      *            HIT  NEW HIT (JARO-WINKLER >= 0.92 OR TOKEN SET +   *
      *                 DOB, CLI-BR-021) - COMPLIANCE REVIEW           *
      *            RVW  HIT ALREADY REPORTED ON AN EARLIER DAY         *
      * OF-PRIO    1 HIT / 2 RVW / 3 CLR (SORT ORDER OF THE RESULT)   *
      * OF-ACCT-ACTION  NONE / RSTOFAC (ACCOUNT ALREADY RST-OFAC) /    *
      *                 CLOSED (ACCOUNT CLOSED)                        *
      *================================================================*
       01  CSH-OFAC-RES.
           05  OF-BENEF-ID              PIC X(20).
           05  OF-BUS-DATE              PIC 9(8).
           05  OF-ACCOUNT-NO            PIC X(10).
           05  OF-CLIENT-ID             PIC X(10).
           05  OF-TIER                  PIC X(1).
           05  OF-NAME                  PIC X(40).
           05  OF-RELATION              PIC X(8).
           05  OF-DOB                   PIC 9(8).
           05  OF-SHARE                 PIC S9(3)V99    COMP-3.
           05  OF-ACCT-STATUS           PIC X(8).
           05  OF-RESULT                PIC X(4).
           05  OF-WATCH-ENTRY           PIC X(10).
           05  OF-WATCH-PROGRAM         PIC X(10).
           05  OF-SCORE                 PIC 9V9(4).
           05  OF-MATCH-TYPE            PIC X(4).
           05  OF-ACCT-ACTION           PIC X(7).
           05  OF-HIT-DATE              PIC 9(8).
           05  OF-RUN-ID                PIC X(16).
           05  OF-PRIO                  PIC 9(1).
           05  FILLER                   PIC X(19).
