      *================================================================*
      * POSCRELF - LOT RELIEF RECORD  KSDS WCx.POS.RELIEF.KSDS LRECL 200 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  POS-RELIEF-REC.
           05  RL-KEY.
               10  RL-SELL-TRADE-ID     PIC X(20).
               10  RL-SEQ               PIC 9(3).
           05  RL-LOT-KEY               PIC X(46).
           05  RL-QTY                   PIC S9(13)V9(4) COMP-3.
           05  RL-BASIS                 PIC S9(13)V99   COMP-3.
           05  RL-PROCEEDS              PIC S9(13)V99   COMP-3.
           05  RL-GAIN-ST               PIC S9(13)V99   COMP-3.
           05  RL-GAIN-LT               PIC S9(13)V99   COMP-3.
           05  RL-WASH-DISALLOWED       PIC S9(11)V99   COMP-3.
           05  RL-TERM                  PIC X(1).
           05  RL-METHOD                PIC X(4).
           05  RL-STATUS                PIC X(1).
               88  RL-ACTIVE                VALUE 'A'.
               88  RL-REVERSED              VALUE 'R'.
           05  RL-BUS-DATE              PIC 9(8).
           05  FILLER                   PIC X(69).
