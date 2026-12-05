      *================================================================*
      * TRDCEXEC - EXECUTION RECORD (EXECIN/EXECVAL) LRECL 150         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  TRD-EXEC-REC.
           05  EX-REC-TYPE              PIC X(2).
           05  EX-ORDER-ID              PIC X(16).
           05  EX-EXEC-TIME             PIC 9(9).
           05  EX-EXEC-ID               PIC X(16).
           05  EX-TRADE-ID              PIC X(20).
           05  EX-EXEC-QTY              PIC 9(13)V9(4).
           05  EX-EXEC-PRICE            PIC 9(9)V9(6).
           05  EX-EXEC-MIC              PIC X(4).
           05  EX-TRADE-DATE            PIC 9(8).
           05  EX-ASOF-FLAG             PIC X(1).
           05  EX-STATUS                PIC X(2).
           05  FILLER                   PIC X(40).
