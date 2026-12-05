      *================================================================*
      * POSCPOSM - POSITION MASTER KSDS WCx.POS.POSMAST.KSDS LRECL 200 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  POS-POSITION-REC.
           05  PM-KEY.
               10  PM-ACCOUNT-NO        PIC X(10).
               10  PM-SECURITY-ID       PIC X(12).
           05  PM-TD-QTY                PIC S9(13)V9(4) COMP-3.
           05  PM-SD-QTY                PIC S9(13)V9(4) COMP-3.
           05  PM-PENDING-BUY           PIC S9(13)V9(4) COMP-3.
           05  PM-PENDING-SELL          PIC S9(13)V9(4) COMP-3.
           05  PM-SHORT-QTY             PIC S9(13)V9(4) COMP-3.
           05  PM-TOTAL-BASIS           PIC S9(13)V99   COMP-3.
           05  PM-OPEN-LOT-CNT          PIC 9(5).
           05  PM-LAST-ACTIVITY         PIC 9(8).
           05  PM-LAST-TRADE-ID         PIC X(20).
           05  FILLER                   PIC X(97).
