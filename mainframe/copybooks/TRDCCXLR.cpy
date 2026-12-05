      *================================================================*
      * TRDCCXLR - TRADE CANCEL/CORRECT REQUEST (CXLREQ) LRECL 200     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  TRD-CANCEL-REQ-REC.
           05  CX-REC-TYPE              PIC X(2).
           05  CX-REQUEST-ID            PIC X(16).
           05  CX-TRADE-ID              PIC X(20).
           05  CX-TYPE                  PIC X(1).
               88  CX-IS-CANCEL             VALUE 'C'.
               88  CX-IS-REBILL             VALUE 'R'.
           05  CX-MAKER                 PIC X(8).
           05  CX-MAKER-ROLE            PIC X(8).
           05  CX-CHECKER               PIC X(8).
           05  CX-CHECKER-ROLE          PIC X(8).
           05  CX-REASON-CD             PIC X(4).
           05  CX-REASON-TEXT           PIC X(60).
           05  CX-REQUEST-DATE          PIC 9(8).
           05  FILLER                   PIC X(57).
