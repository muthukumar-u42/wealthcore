      *================================================================*
      * RECCITEM - RECON ITEM (SIDE A / SIDE B EXTRACT)  LRECL 200     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * WRITTEN BY THE RECON-TYPE EXTRACTORS (RECB2100 ...), SORTED BY *
      * RECSITEM (RECON, SIDE, KEY, ITEM) AND MATCHED BY RECB1100.     *
      * RI-KEY IS BUILT BY RECU1110 (REC-BR-011); RI-SEC-KEY IS THE    *
      * SECONDARY KEY FOR PASS 3/4 (E.G. SECURITY + SETTLE DATE).      *
      *================================================================*
       01  REC-ITEM-REC.
           05  RI-RECON-ID              PIC X(8).
           05  RI-SIDE                  PIC X(1).
               88  RI-SIDE-A                VALUE 'A'.
               88  RI-SIDE-B                VALUE 'B'.
           05  RI-KEY                   PIC X(60).
           05  RI-ITEM-ID               PIC X(24).
           05  RI-SEC-KEY               PIC X(24).
           05  RI-QTY                   PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
           05  RI-AMOUNT                PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
           05  RI-PRICE                 PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
           05  RI-REF                   PIC X(20).
           05  RI-SOURCE                PIC X(8).
           05  FILLER                   PIC X(5).
