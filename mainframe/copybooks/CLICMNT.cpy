      *================================================================*
      * CLICMNT  - CLIENT / ACCOUNT MAINTENANCE REQUEST (CLIMAINT)     *
      *            LRECL 400, WCFILHDR FRAMED                           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * FROM THE JAVA ONBOARDING SERVICE / BRANCH OPERATIONS:          *
      *  NC NEW CLIENT       OA OPEN ACCOUNT      UP PROFILE UPDATE    *
      *  CL CLOSE ACCOUNT    RA RESTRICTION ADD   RR RESTRICTION REMOVE*
      *  CV CIP DOCUMENTARY VERIFIED  AD AML DECISION (T TRUE MATCH,   *
      *  F FALSE POSITIVE)   ED EDD APPROVED      KR KYC REVIEW DONE   *
      * ACCOUNT-KEYED REQUESTS CARRY THE VERIFICATION DIGIT            *
      * (MT-ACCT-CHECK, CLI-BR-001).                                   *
      *================================================================*
       01  CLI-MAINT-REC.
           05  MT-REC-TYPE              PIC X(2).
           05  MT-REQUEST-ID            PIC X(20).
           05  MT-ACTION                PIC X(2).
           05  MT-CLIENT-ID             PIC X(10).
           05  MT-ACCOUNT-NO            PIC X(10).
           05  MT-ACCT-CHECK            PIC X(1).
           05  MT-CLIENT-TYPE           PIC X(4).
           05  MT-LAST-NAME             PIC X(30).
           05  MT-FIRST-NAME            PIC X(30).
           05  MT-DOB                   PIC 9(8).
           05  MT-TAX-ID-HASH           PIC X(16).
           05  MT-TIN-TYPE              PIC X(4).
           05  MT-CITIZENSHIP           PIC X(2).
           05  MT-RESIDENCE             PIC X(2).
           05  MT-ADDR-LINE1            PIC X(40).
           05  MT-ADDR-CITY             PIC X(20).
           05  MT-ADDR-STATE            PIC X(2).
           05  MT-ADDR-ZIP              PIC X(10).
           05  MT-EMPLOYMENT            PIC X(4).
           05  MT-OCCUPATION-CLASS      PIC X(4).
           05  MT-TRUSTED-CONTACT       PIC X(1).
           05  MT-PEP-FLAG              PIC X(1).
           05  MT-HIGH-RISK-JURIS       PIC X(1).
           05  MT-BEARER-SHARES         PIC X(1).
           05  MT-WIRES-OVER-1M         PIC X(1).
           05  MT-CIP-FLAGS             PIC X(4).
           05  MT-W9-STATUS             PIC X(4).
           05  MT-W8-SIGN-DATE          PIC 9(8).
           05  MT-LIQUID-NET-WORTH      PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
           05  MT-RISK-TOLERANCE        PIC 9(1).
           05  MT-OBJECTIVE             PIC X(12).
           05  MT-ACCT-TYPE             PIC X(2).
               88  MT-REGISTRATION-IRA      VALUE 'IR'.
           05  MT-MARGIN-AGREEMENT      PIC 9(8).
           05  MT-ADVISOR-ID            PIC X(8).
           05  MT-FEE-SCHED             PIC X(8).
           05  MT-LOT-METHOD            PIC X(4).
           05  MT-SWEEP-FLAG            PIC X(1).
           05  MT-RST-CODE              PIC X(8).
           05  MT-RST-EXPIRY            PIC 9(8).
           05  MT-DECISION              PIC X(1).
           05  MT-FORCE-NEW             PIC X(1).
           05  MT-APPROVED-BY           PIC X(8).
           05  FILLER                   PIC X(72).
