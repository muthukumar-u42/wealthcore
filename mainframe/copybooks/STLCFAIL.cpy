      *================================================================*
      * STLCFAIL - STREET-SIDE FAIL / CLOSE-OUT RECORD (STL_FAIL)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  STL-FAIL-REC.
           05  SF-TRADE-ID              PIC X(20).
           05  SF-INSTR-ID              PIC X(16).
           05  SF-ACCOUNT-NO            PIC X(10).
           05  SF-SECURITY-ID           PIC X(12).
           05  SF-SIDE                  PIC X(2).
           05  SF-QTY                   PIC S9(13)V9(4) COMP-3.
           05  SF-PRINCIPAL             PIC S9(13)V99   COMP-3.
           05  SF-REASON                PIC X(4).
           05  SF-FAIL-DATE             PIC 9(8).
           05  SF-AGE-BD                PIC 9(3).
           05  SF-CLOSEOUT-DEADLINE     PIC 9(8).
           05  SF-STATUS                PIC X(1).
               88  SF-OPEN                  VALUE 'O'.
               88  SF-BOUGHT-IN             VALUE 'B'.
               88  SF-CLOSED                VALUE 'C'.
           05  SF-BUYIN-ID              PIC X(16).
           05  SF-BUYIN-PRICE           PIC S9(9)V9(6)  COMP-3.
           05  SF-BUYIN-PRINCIPAL       PIC S9(13)V99   COMP-3.
           05  SF-BUYIN-DATE            PIC 9(8).
           05  SF-BUYIN-SETTLE          PIC 9(8).
           05  SF-CLOSE-DATE            PIC 9(8).
           05  SF-ERR-MOVED-DATE        PIC 9(8).
           05  FILLER                   PIC X(35).
