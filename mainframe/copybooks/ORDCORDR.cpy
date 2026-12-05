      *================================================================*
      * ORDCORDR - ORDER INPUT RECORD (ORDIN)  LRECL 300  DISPLAY ONLY *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  ORD-ORDER-IN-REC.
           05  OI-REC-TYPE              PIC X(2).
           05  OI-ORDER-ID              PIC X(16).
           05  OI-REQUEST-ID            PIC X(20).
           05  OI-CHANNEL               PIC X(2).
           05  OI-ACCOUNT-NO            PIC X(10).
           05  OI-SIDE                  PIC X(2).
           05  OI-SECURITY-ID           PIC X(12).
           05  OI-ORDER-TYPE            PIC X(2).
           05  OI-LIMIT-PRICE           PIC 9(9)V9(6).
           05  OI-TIF                   PIC X(3).
           05  OI-ORDER-QTY             PIC 9(13)V9(4).
           05  OI-SOLICITED             PIC X(1).
           05  OI-DISCRETION            PIC X(1).
           05  OI-CAPACITY              PIC X(1).
           05  OI-ENTERED-BY            PIC X(8).
           05  OI-ORDER-DATE            PIC 9(8).
           05  OI-ORDER-TIME            PIC 9(9).
           05  OI-CORREL-ID             PIC X(36).
           05  OI-WARN-ACK              PIC X(1).
           05  OI-OVERRIDE-BY           PIC X(8).
           05  OI-OVERRIDE-ROLE         PIC X(8).
           05  OI-OVERRIDE-REASON       PIC X(4).
           05  FILLER                   PIC X(114).
