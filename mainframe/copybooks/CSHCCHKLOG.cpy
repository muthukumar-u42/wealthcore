      *================================================================*
      * CSHCCHKLOG - CHECK LOG KSDS WCL.CSH.CHECKS.KSDS LRECL 150      *
      *              KEY CK-REQUEST-ID; ONE RECORD PER CHECK REQUEST   *
      *              (ISSUED IS OR REJECTED RJ), CSHB5300              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-CHECK-LOG.
           05  CK-REQUEST-ID            PIC X(16).
           05  CK-ACCOUNT-NO            PIC X(10).
           05  CK-AMOUNT                PIC S9(13)V99   COMP-3.
           05  CK-CHECK-NO              PIC 9(10).
           05  CK-PAYEE-TYPE            PIC X(1).
           05  CK-DELIVERY              PIC X(1).
           05  CK-IRA-CODE              PIC X(2).
           05  CK-STATUS                PIC X(2).
               88  CK-ISSUED                VALUE 'IS'.
               88  CK-REJECTED              VALUE 'RJ'.
           05  CK-APPROVAL              PIC X(4).
           05  CK-RULE-ID               PIC X(12).
           05  CK-BUS-DATE              PIC 9(8).
           05  CK-MOVE-ID               PIC X(16).
           05  CK-RUN-ID                PIC X(16).
           05  CK-PAYEE-NAME            PIC X(40).
           05  FILLER                   PIC X(4).
