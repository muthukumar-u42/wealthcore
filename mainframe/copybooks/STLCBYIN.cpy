      *================================================================*
      * STLCBYIN - BUY-IN EXECUTION REPORT (BUYINRPT) LRECL 150        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  STL-BUYIN-REC.
           05  BY-REC-TYPE              PIC X(2).
           05  BY-BUYIN-ID              PIC X(16).
           05  BY-ORIG-TRADE-ID         PIC X(20).
           05  BY-ACCOUNT-NO            PIC X(10).
           05  BY-SECURITY-ID           PIC X(12).
           05  BY-QTY                   PIC 9(13)V9(4).
           05  BY-PRICE                 PIC 9(9)V9(6).
           05  BY-EXEC-DATE             PIC 9(8).
           05  FILLER                   PIC X(50).
