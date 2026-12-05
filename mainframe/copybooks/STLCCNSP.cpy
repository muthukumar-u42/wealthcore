      *================================================================*
      * STLCCNSP - CNS NET POSITION PROJECTION (WCL.STL.CNSPROJ.KSDS)  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * ONE RECORD PER SETTLE DATE + SECURITY (STL_CNS_POSITION).      *
      * NET QTY = SUM BUYS - SUM SELLS (STL-BR-020): > 0 RECEIVE FROM  *
      * NSCC, < 0 DELIVER. NET MONEY = SELL MONEY - BUY MONEY AT       *
      * CONTRACT (PRINCIPAL) VALUES. LRECL 200.                        *
      *================================================================*
       01  STL-CNSP-REC.
           05  CP-KEY.
               10  CP-SETTLE-DATE       PIC 9(8).
               10  CP-SECURITY-ID       PIC X(12).
           05  CP-BUY-QTY               PIC S9(13)V9(4) COMP-3.
           05  CP-SELL-QTY              PIC S9(13)V9(4) COMP-3.
           05  CP-NET-QTY               PIC S9(13)V9(4) COMP-3.
           05  CP-BUY-MONEY             PIC S9(13)V99   COMP-3.
           05  CP-SELL-MONEY            PIC S9(13)V99   COMP-3.
           05  CP-NET-MONEY             PIC S9(13)V99   COMP-3.
           05  CP-BUY-CNT               PIC S9(7)       COMP-3.
           05  CP-SELL-CNT              PIC S9(7)       COMP-3.
           05  CP-HOUSE-CNT             PIC S9(7)       COMP-3.
           05  CP-DIRECTION             PIC X(1).
               88  CP-RECEIVE               VALUE 'R'.
               88  CP-DELIVER               VALUE 'D'.
               88  CP-FLAT                  VALUE 'F'.
           05  CP-STATUS                PIC X(2).
               88  CP-PROJECTED             VALUE 'PJ'.
               88  CP-SETTLED               VALUE 'ST'.
           05  CP-PROJ-DATE             PIC 9(8).
           05  CP-RUN-ID                PIC X(16).
           05  CP-LAST-UPD-TS           PIC X(26).
           05  FILLER                   PIC X(64).
