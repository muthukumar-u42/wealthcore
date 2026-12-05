      *================================================================*
      * POSCLOTM - TAX LOT MASTER  KSDS WCx.POS.LOTMAST.KSDS  LRECL 250 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  POS-LOT-REC.
           05  LM-KEY.
               10  LM-ACCOUNT-NO        PIC X(10).
               10  LM-SECURITY-ID       PIC X(12).
               10  LM-ACQUIRED-DATE     PIC 9(8).
               10  LM-LOT-ID            PIC X(16).
           05  LM-OPEN-TRADE-ID         PIC X(20).
           05  LM-HOLDING-START         PIC 9(8).
           05  LM-QTY-OPEN              PIC S9(13)V9(4) COMP-3.
           05  LM-QTY-ORIG              PIC S9(13)V9(4) COMP-3.
           05  LM-BASIS-TOTAL           PIC S9(13)V99   COMP-3.
           05  LM-BASIS-PS              PIC S9(9)V9(6)  COMP-3.
           05  LM-COVERED               PIC X(1).
           05  LM-WASH-ADJ              PIC S9(11)V99   COMP-3.
           05  LM-SOURCE                PIC X(8).
           05  LM-STATUS                PIC X(6).
               88  LM-OPEN                  VALUE 'OPEN'.
               88  LM-CLOSED                VALUE 'CLOSED'.
           05  LM-LAST-TRADE-ID         PIC X(20).
           05  LM-CLOSE-DATE            PIC 9(8).
           05  FILLER                   PIC X(92).
