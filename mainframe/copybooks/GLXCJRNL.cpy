      *================================================================*
      * GLXCJRNL - JOURNAL LINE (JRNLOUT / JRNLHIST) LRECL 200         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  GLX-JOURNAL-LINE.
           05  JL-JOURNAL-ID            PIC X(16).
           05  JL-LINE-NO               PIC 9(3).
           05  JL-POST-DATE             PIC 9(8).
           05  JL-ORIG-DATE             PIC 9(8).
           05  JL-PERIOD                PIC 9(6).
           05  JL-SOURCE-APP            PIC X(3).
           05  JL-TEMPLATE-ID           PIC X(16).
           05  JL-TRADE-ID              PIC X(20).
           05  JL-SOURCE-REF            PIC X(20).
           05  JL-GL-ACCT               PIC X(10).
           05  JL-COST-CTR              PIC X(6).
           05  JL-DRCR                  PIC X(1).
           05  JL-AMOUNT                PIC S9(13)V99   COMP-3.
           05  JL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(59).
