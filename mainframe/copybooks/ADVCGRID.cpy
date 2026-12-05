      *================================================================*
      * ADVCGRID - PAYOUT GRID  KSDS WCx.ADV.GRID.KSDS  LRECL 150      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  ADV-GRID-REC.
           05  GR-GRID-ID               PIC X(10).
           05  GR-DESCRIPTION           PIC X(30).
           05  GR-TIER-CNT              PIC 9(1).
           05  GR-TIER                  OCCURS 6 TIMES.
               10  GR-TIER-FLOOR        PIC S9(11)V99   COMP-3.
               10  GR-TIER-RATE         PIC S9(1)V9(4)  COMP-3.
           05  GR-SMALL-TICKET-LIMIT    PIC S9(7)V99    COMP-3.
           05  GR-SMALL-TICKET-RATE     PIC S9(1)V9(4)  COMP-3.
           05  GR-HAIRCUT-DISC-PCT      PIC S9(3)V9(4)  COMP-3.
           05  GR-HAIRCUT-RATE          PIC S9(1)V9(4)  COMP-3.
           05  GR-GUARANTEE-RATE        PIC S9(1)V9(4)  COMP-3.
           05  GR-DEFER-THRESHOLD       PIC S9(9)V99    COMP-3.
           05  GR-DEFER-PCT             PIC S9(1)V9(4)  COMP-3.
           05  FILLER                   PIC X(32).
