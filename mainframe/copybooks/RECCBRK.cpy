      *================================================================*
      * RECCBRK - RECON BREAK RECORD  KSDS WCx.REC.BREAKS.KSDS LRECL 250 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  REC-BREAK-REC.
           05  BK-BREAK-ID              PIC X(16).
           05  BK-RECON-ID              PIC X(8).
           05  BK-CATEGORY              PIC X(10).
           05  BK-ITEM-KEY              PIC X(40).
           05  BK-SIDE-A-VAL            PIC S9(13)V99   COMP-3.
           05  BK-SIDE-B-VAL            PIC S9(13)V99   COMP-3.
           05  BK-DIFF                  PIC S9(13)V99   COMP-3.
           05  BK-FIRST-SEEN            PIC 9(8).
           05  BK-AGE-BD                PIC 9(5).
           05  BK-BUCKET                PIC X(5).
           05  BK-OWNER-ROLE            PIC X(8).
           05  BK-STATUS                PIC X(2).
           05  BK-RULE-ID               PIC X(12).
           05  BK-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(96).
