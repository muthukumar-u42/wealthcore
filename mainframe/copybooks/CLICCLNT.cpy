      *================================================================*
      * CLICCLNT - CLIENT MASTER KSDS WCx.CLI.CLIENT.KSDS  LRECL 600   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER CLIENT (CL + 8 DIGITS, CLI-BR-001). ACCOUNTS    *
      * (CLICACCT) CARRY THE CLIENT ID; RESTRICTIONS, AML RATING AND   *
      * WATCH STATUS ARE MIRRORED ON EACH ACCOUNT FOR ORD (CLIU1010).  *
      * CIP MATCH FLAGS COME FROM THE SIMULATED VENDOR AT INTAKE.      *
      *================================================================*
       01  CLI-CLIENT-REC.
           05  CC-CLIENT-ID             PIC X(10).
           05  CC-CLIENT-TYPE           PIC X(4).
               88  CC-INDIVIDUAL            VALUE 'IND'.
               88  CC-JOINT                 VALUE 'JNT'.
               88  CC-ENTITY                VALUE 'ENT'.
               88  CC-TRUST                 VALUE 'TRST'.
           05  CC-STATUS                PIC X(8).
           05  CC-LAST-NAME             PIC X(30).
           05  CC-FIRST-NAME            PIC X(30).
           05  CC-DOB                   PIC 9(8).
           05  CC-TAX-ID-HASH           PIC X(16).
           05  CC-TIN-TYPE              PIC X(4).
           05  CC-CITIZENSHIP           PIC X(2).
           05  CC-RESIDENCE             PIC X(2).
           05  CC-ADDR-LINE1            PIC X(40).
           05  CC-ADDR-CITY             PIC X(20).
           05  CC-ADDR-STATE            PIC X(2).
           05  CC-ADDR-ZIP              PIC X(10).
           05  CC-EMPLOYMENT            PIC X(4).
           05  CC-OCCUPATION-CLASS      PIC X(4).
               88  CC-CASH-INTENSIVE        VALUE 'CASH'.
           05  CC-TRUSTED-CONTACT       PIC X(1).
               88  CC-TC-GIVEN              VALUE 'Y'.
               88  CC-TC-DECLINED           VALUE 'D'.
           05  CC-PEP-FLAG              PIC X(1).
           05  CC-HIGH-RISK-JURIS       PIC X(1).
           05  CC-BEARER-SHARES         PIC X(1).
           05  CC-WIRES-OVER-1M         PIC X(1).
           05  CC-CIP-NAME-MATCH        PIC X(1).
           05  CC-CIP-DOB-MATCH         PIC X(1).
           05  CC-CIP-ADDR-MATCH        PIC X(1).
           05  CC-CIP-TIN-VALID         PIC X(1).
           05  CC-CIP-SCORE             PIC 9(3).
           05  CC-CIP-STATUS            PIC X(4).
               88  CC-CIP-PENDING           VALUE 'PEND'.
               88  CC-CIP-VERIFIED          VALUE 'VER'.
               88  CC-CIP-DOCUMENTARY       VALUE 'DOC'.
               88  CC-CIP-REJECTED          VALUE 'REJ'.
           05  CC-CIP-START-DATE        PIC 9(8).
           05  CC-CIP-DATE              PIC 9(8).
           05  CC-AML-SCORE             PIC 9(3).
           05  CC-RISK-RATING           PIC X(4).
           05  CC-EDD-STATUS            PIC X(4).
               88  CC-EDD-REQUIRED          VALUE 'REQ'.
               88  CC-EDD-APPROVED          VALUE 'APPR'.
           05  CC-LAST-REVIEW-DATE      PIC 9(8).
           05  CC-NEXT-REVIEW-DATE      PIC 9(8).
           05  CC-WATCH-STATUS          PIC X(2).
               88  CC-WATCH-CLEAR           VALUE 'N '.
               88  CC-WATCH-REVIEW          VALUE 'RV'.
               88  CC-WATCH-BLOCKED         VALUE 'BL'.
               88  CC-WATCH-FALSE-POS       VALUE 'FP'.
           05  CC-WATCH-ENTRY-ID        PIC X(10).
           05  CC-WATCH-SCORE           PIC 9V9(4).
           05  CC-W9-STATUS             PIC X(4).
               88  CC-W9-CERTIFIED          VALUE 'CERT'.
           05  CC-W8-SIGN-DATE          PIC 9(8).
           05  CC-W8-EXPIRY             PIC 9(8).
           05  CC-WITHHOLD-FLAG         PIC X(4).
               88  CC-WH-NONE               VALUE 'NONE'.
               88  CC-WH-BACKUP             VALUE 'BKUP'.
               88  CC-WH-NRA                VALUE 'NRA '.
           05  CC-LIQUID-NET-WORTH      PIC S9(13)V99   COMP-3.
           05  CC-RISK-TOLERANCE        PIC 9(1).
           05  CC-PROFILE-DATE          PIC 9(8).
           05  CC-CREATED-DATE          PIC 9(8).
           05  CC-LAST-MAINT-DATE       PIC 9(8).
           05  FILLER                   PIC X(273).
