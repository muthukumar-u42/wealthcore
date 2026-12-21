      *================================================================*
      * CSHCCHKREG - CHECK REGISTER WCL.CSH.JCSHCHEK.CHKREG LRECL 200  *
      *              ONE RECORD PER ISSUED CHECK (CSHB5300), SORTED    *
      *              BY CHECK NUMBER (CSHSCHKR) FOR THE CHECK PRINT    *
      *              AND THE BANK POSITIVE-PAY FILE                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-CHECK-REG.
           05  CG-CHECK-NO              PIC 9(10).
           05  CG-ACCOUNT-NO            PIC X(10).
           05  CG-CLIENT-ID             PIC X(10).
           05  CG-AMOUNT                PIC S9(13)V99   COMP-3.
           05  CG-PAYEE-NAME            PIC X(40).
           05  CG-PAYEE-TYPE            PIC X(1).
           05  CG-DELIVERY              PIC X(1).
           05  CG-IRA-CODE              PIC X(2).
           05  CG-APPROVAL              PIC X(4).
           05  CG-ISSUE-DATE            PIC 9(8).
           05  CG-REQUEST-ID            PIC X(16).
           05  CG-MOVE-ID               PIC X(16).
           05  CG-SWEEP-REDEEM          PIC S9(13)V99   COMP-3.
           05  CG-MEMO                  PIC X(40).
           05  CG-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(10).
