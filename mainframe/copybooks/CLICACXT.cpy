      *================================================================*
      * CLICACXT - ACCOUNT EXTRACT  WCL.CLI.JCLIACXT.ACCTOUT  LRECL 300*
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * WRITTEN BY CLIB5100 (JCLIACXT), SORTED BY CLISACXT ON CLIENT,  *
      * ACCOUNT. ONE RECORD PER ACCOUNT ON WCL.CLI.ACCOUNT.KSDS WITH   *
      * THE CLIENT'S KYC / CIP / TAX ATTRIBUTES FROM CLIMAST. CONSUMED *
      * BY ORD, FEE, RPT, RSK AND JAVA. CHARACTER FIELDS ONLY (NO      *
      * PACKED AMOUNTS) SO THE FILE CAN BE READ BY ANY CONSUMER.       *
      *================================================================*
       01  CLI-ACCT-EXTRACT-REC.
           05  AX-ACCOUNT-NO            PIC X(10).
           05  AX-ACCT-CHECK            PIC 9(1).
           05  AX-CLIENT-ID             PIC X(10).
           05  AX-HOUSEHOLD-ID          PIC X(10).
           05  AX-ACCT-TYPE             PIC X(2).
           05  AX-STATUS                PIC X(8).
           05  AX-OPEN-DATE             PIC 9(8).
           05  AX-STATUS-DATE           PIC 9(8).
           05  AX-REGISTRATION          PIC X(6).
           05  AX-BRANCH                PIC X(6).
           05  AX-PRIMARY-ADV           PIC X(8).
           05  AX-REP-CODE              PIC X(8).
           05  AX-ADV-FEE-SCHED         PIC X(8).
           05  AX-COMM-SCHED-EQ         PIC X(8).
           05  AX-COMM-SCHED-FI         PIC X(8).
           05  AX-LOT-METHOD            PIC X(4).
           05  AX-SWEEP-FLAG            PIC X(1).
           05  AX-EDELIVERY             PIC X(1).
           05  AX-EMPLOYEE-FLAG         PIC X(1).
           05  AX-MARGIN-AGREEMENT      PIC X(1).
           05  AX-RES-STATE             PIC X(2).
           05  AX-SSI-ID                PIC X(12).
           05  AX-RESTRICTION           OCCURS 5 TIMES.
               10  AX-RST-CODE          PIC X(8).
           05  AX-RST-COUNT             PIC 9(1).
           05  AX-BUY-BLOCKED           PIC X(1).
           05  AX-SELL-BLOCKED          PIC X(1).
           05  AX-WDRL-BLOCKED          PIC X(1).
           05  AX-CLIENT-TYPE           PIC X(4).
           05  AX-CLIENT-STATUS         PIC X(8).
           05  AX-CIP-STATUS            PIC X(4).
           05  AX-RISK-RATING           PIC X(4).
           05  AX-WATCH-STATUS          PIC X(2).
           05  AX-PEP-FLAG              PIC X(1).
           05  AX-EDD-STATUS            PIC X(4).
           05  AX-WITHHOLD-FLAG         PIC X(4).
           05  AX-W9-STATUS             PIC X(4).
           05  AX-W8-EXPIRY             PIC 9(8).
           05  AX-NEXT-REVIEW-DATE      PIC 9(8).
           05  AX-RISK-TOLERANCE        PIC 9(1).
           05  AX-OBJECTIVE             PIC X(12).
           05  AX-TIME-HORIZON          PIC 9(2).
           05  AX-LIQUIDITY-NEED        PIC X(4).
           05  AX-CLIENT-AGE            PIC 9(3).
           05  AX-BUS-DATE              PIC 9(8).
           05  AX-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(28).
