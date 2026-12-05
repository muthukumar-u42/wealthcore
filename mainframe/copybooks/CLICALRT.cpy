      *================================================================*
      * CLICALRT - KYC / AML ALERT AND REVIEW WORKLIST RECORD          *
      *            LRECL 200 (GDG, TO THE JAVA SURVEILLANCE DASHBOARD  *
      *            AND ONBOARDING WORKLIST)                             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * SORT KEY (CLISALRT): BRANCH 1,6  ADVISOR 7,8  DUE 15,8         *
      *================================================================*
       01  CLI-ALERT-REC.
           05  AL-BRANCH                PIC X(6).
           05  AL-ADVISOR-ID            PIC X(8).
           05  AL-DUE-DATE              PIC 9(8).
           05  AL-CLIENT-ID             PIC X(10).
           05  AL-ACCOUNT-NO            PIC X(10).
           05  AL-ALERT-TYPE            PIC X(8).
           05  AL-RULE-ID               PIC X(10).
           05  AL-SCORE                 PIC 9(3)V9(4).
           05  AL-DETAIL                PIC X(80).
           05  AL-BUS-DATE              PIC 9(8).
           05  AL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(29).
