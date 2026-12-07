      *================================================================*
      * CPACHSNP - RECORD-DATE HOLDER SNAPSHOT                         *
      *            WCx.CPA.HOLDSNAP.KSDS LRECL 100, KEY HS-KEY (26)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE ROW PER EVENT AND HOLDER: THE SETTLED (SD) POSITION AT EOD *
      * OF THE RECORD DATE (CPA-BR-010/012). ENTITLEMENT ENGINES READ  *
      * ONLY THIS FILE, NEVER THE LIVE POSITION.                       *
      *================================================================*
       01  CPA-HOLDSNAP-REC.
           05  HS-KEY.
               10  HS-EVENT-ID          PIC X(16).
               10  HS-ACCOUNT-NO        PIC X(10).
           05  HS-SECURITY-ID           PIC X(12).
           05  HS-SETTLED-QTY           PIC S9(13)V9(4) COMP-3.
           05  HS-TD-QTY                PIC S9(13)V9(4) COMP-3.
           05  HS-RECORD-DATE           PIC 9(8).
           05  HS-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(20).
