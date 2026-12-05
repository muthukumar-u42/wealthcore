      *================================================================*
      * GLXCPOST - GL POSTING REQUEST (GLPOSTIN) LRECL 250 (GLX-BR-001) *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  GLX-POST-REQ.
           05  GP-REC-TYPE              PIC X(2).
           05  GP-SOURCE-APP            PIC X(3).
           05  GP-EVENT                 PIC X(8).
           05  GP-PRODUCT               PIC X(2).
           05  GP-CAPACITY              PIC X(1).
           05  GP-ACCT-TYPE             PIC X(2).
           05  GP-COST-CTR              PIC X(6).
           05  GP-TRADE-ID              PIC X(20).
           05  GP-SOURCE-REF            PIC X(20).
           05  GP-BUS-DATE              PIC 9(8).
           05  GP-ORIG-DATE             PIC 9(8).
           05  GP-RUN-ID                PIC X(16).
           05  GP-REVERSAL-IND          PIC X(1).
           05  GP-AMOUNTS.
               10  GP-AMT-PRINCIPAL     PIC S9(13)V99   COMP-3.
               10  GP-AMT-AI            PIC S9(13)V99   COMP-3.
               10  GP-AMT-COMM          PIC S9(13)V99   COMP-3.
               10  GP-AMT-SEC           PIC S9(13)V99   COMP-3.
               10  GP-AMT-TAF           PIC S9(13)V99   COMP-3.
               10  GP-AMT-NET           PIC S9(13)V99   COMP-3.
               10  GP-AMT-OTHER         PIC S9(13)V99   COMP-3.
               10  GP-AMT-ALT           PIC S9(13)V99   COMP-3.
           05  FILLER                   PIC X(89).
