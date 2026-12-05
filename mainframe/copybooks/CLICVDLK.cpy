      *================================================================*
      * CLICVDLK - CALL INTERFACE FOR CLIU1020 (VERIFICATION DIGIT)    *
      *            AND CLIU2210 (NAME SIMILARITY)                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CLI-VD-PARMS.
           05  VD-ID                    PIC X(10).
           05  VD-CHECK-DIGIT           PIC 9(1).
           05  VD-RESULT                PIC X(2).
       01  CLI-JW-PARMS.
           05  JW-NAME-1                PIC X(60).
           05  JW-NAME-2                PIC X(60).
           05  JW-SCORE                 PIC 9V9(4).
           05  JW-TOKENS-EQUAL          PIC X(1).
