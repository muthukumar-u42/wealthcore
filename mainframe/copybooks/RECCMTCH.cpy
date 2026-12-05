      *================================================================*
      * RECCMTCH - RECON MATCH RESULT (ONE RECORD PER MATCHED ITEM)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * WRITTEN BY RECB1100 (REC_MATCH), READ BY RECB3400 AUTO-RESOLVE.*
      * ITEMS OF ONE MATCH GROUP SHARE MT-GROUP-ID. LRECL 120.         *
      *================================================================*
       01  REC-MATCH-REC.
           05  MT-RECON-ID              PIC X(8).
           05  MT-BUS-DATE              PIC 9(8).
           05  MT-GROUP-ID              PIC 9(7).
           05  MT-PASS                  PIC 9(1).
           05  MT-TYPE                  PIC X(10).
           05  MT-SIDE                  PIC X(1).
           05  MT-ITEM-ID               PIC X(24).
           05  MT-SEC-KEY               PIC X(24).
           05  MT-QTY                   PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
           05  MT-AMOUNT                PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
           05  FILLER                   PIC X(3).
