      *================================================================*
      * CLICVLNK - LINKAGE FOR CLIU1010 ACCOUNT VALIDATION SERVICE     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CLI-VALID-PARMS.
           05  CV-ACCOUNT-NO            PIC X(10).
           05  CV-SIDE                  PIC X(2).
           05  CV-SOLICITED             PIC X(1).
           05  CV-AS-OF-DATE            PIC 9(8).
           05  CV-AML-RESULT            PIC X(2).
           05  CV-RESULT                PIC X(2).
               88  CV-OK                    VALUE '00'.
               88  CV-REJECT                VALUE '10'.
               88  CV-NOT-FOUND             VALUE '23'.
           05  CV-RULE-ID               PIC X(12).
           05  CV-MESSAGE               PIC X(80).
           05  CV-ACCOUNT-DATA          PIC X(600).
