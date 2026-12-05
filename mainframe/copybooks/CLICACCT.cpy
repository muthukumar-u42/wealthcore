      *================================================================*
      * CLICACCT - ACCOUNT MASTER KSDS WCx.CLI.ACCTMAST.KSDS LRECL 600 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CLI-ACCOUNT-REC.
           05  AC-ACCOUNT-NO            PIC X(10).
           05  AC-CLIENT-ID             PIC X(10).
           05  AC-HOUSEHOLD-ID          PIC X(10).
           05  AC-ACCT-TYPE             PIC X(2).
               88  AC-CASH                  VALUE 'CA'.
               88  AC-MARGIN                VALUE 'MG'.
               88  AC-IRA                   VALUE 'IR'.
               88  AC-ADVISORY              VALUE 'AD'.
               88  AC-HOUSE                 VALUE 'HO'.
           05  AC-STATUS                PIC X(8).
               88  AC-OPEN                  VALUE 'OPEN'.
           05  AC-OPEN-DATE             PIC 9(8).
           05  AC-RESTRICTION           OCCURS 5 TIMES.
               10  AC-RST-CODE          PIC X(8).
               10  AC-RST-EXPIRY        PIC 9(8).
           05  AC-RISK-TOLERANCE        PIC 9(1).
           05  AC-OBJECTIVE             PIC X(12).
           05  AC-TIME-HORIZON          PIC 9(2).
           05  AC-LIQUIDITY-NEED        PIC X(4).
           05  AC-LOT-METHOD            PIC X(4).
           05  AC-SWEEP-FLAG            PIC X(1).
           05  AC-PRIMARY-ADV           PIC X(8).
           05  AC-REP-CODE              PIC X(8).
           05  AC-BRANCH                PIC X(6).
           05  AC-EMPLOYEE-FLAG         PIC X(1).
           05  AC-CONC-EXEMPT           PIC X(1).
           05  AC-EDELIVERY             PIC X(1).
           05  AC-STMT-IN-LIEU          PIC X(1).
           05  AC-RES-STATE             PIC X(2).
           05  AC-PROFILE-DATE          PIC 9(8).
           05  AC-KYC-NEXT-REVIEW       PIC 9(8).
           05  AC-AML-RATING            PIC X(4).
           05  AC-WATCH-HIT             PIC X(1).
               88  AC-WATCH-TRUE-MATCH      VALUE 'T'.
           05  AC-TIN-STATUS            PIC X(1).
           05  AC-NRA-FLAG              PIC X(1).
           05  AC-SSI-ID                PIC X(12).
           05  AC-GFV-COUNT             PIC 9(2).
           05  AC-MARGIN-AGREEMENT      PIC X(1).
           05  AC-ADV-FEE-SCHED         PIC X(8).
           05  AC-COMM-SCHED-EQ         PIC X(8).
           05  AC-COMM-SCHED-FI         PIC X(8).
           05  AC-CLIENT-AGE            PIC 9(3).
           05  AC-HH-AUM                PIC S9(13)V99   COMP-3.
           05  AC-AVG-EQUITY-12M        PIC S9(13)V99   COMP-3.
           05  AC-PURCHASES-12M         PIC S9(13)V99   COMP-3.
           05  AC-COSTS-12M             PIC S9(11)V99   COMP-3.
           05  AC-ACCT-CHECK            PIC 9(1).
           05  AC-STATUS-DATE           PIC 9(8).
           05  AC-REGISTRATION          PIC X(6).
           05  FILLER                   PIC X(309).
