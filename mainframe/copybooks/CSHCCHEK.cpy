      *================================================================*
      * CSHCCHEK - CHECK REQUEST (CSH.IN.CHECKS) LRECL 200             *
      *            WCFILHDR FRAMED; ONE RECORD = ONE CHECK REQUEST     *
      *            (CSHB5300 CHECK ISSUE, CS08, CSH-BR-030/032)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-CHECK-REQ.
           05  CR-REC-TYPE              PIC X(2).
           05  CR-REQUEST-ID            PIC X(16).
           05  CR-ACCOUNT-NO            PIC X(10).
           05  CR-AMOUNT                PIC S9(13)V99   COMP-3.
           05  CR-PAYEE-NAME            PIC X(40).
           05  CR-PAYEE-TYPE            PIC X(1).
               88  CR-PAYEE-OWNER           VALUE 'O'.
               88  CR-PAYEE-THIRD           VALUE 'T'.
           05  CR-DELIVERY              PIC X(1).
               88  CR-DELIVERY-OK           VALUE 'M' 'P' 'O'.
           05  CR-IRA-CODE              PIC X(2).
           05  CR-LOA-REF               PIC X(20).
           05  CR-AML-REVIEW            PIC X(1).
           05  CR-MAKER                 PIC X(8).
           05  CR-CHECKER               PIC X(8).
           05  CR-MEMO                  PIC X(40).
           05  FILLER                   PIC X(43).
