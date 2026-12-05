      *================================================================*
      * CSHCMOVE - CASH MOVEMENT RECORD (MOVES KSDS / CASHOUT) LRECL 150 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-MOVE-REC.
           05  MV-MOVE-ID               PIC X(16).
           05  MV-ACCOUNT-NO            PIC X(10).
           05  MV-TYPE                  PIC X(4).
           05  MV-BUCKET                PIC X(1).
           05  MV-AMOUNT                PIC S9(13)V99   COMP-3.
           05  MV-SWEEP-REDEEM          PIC S9(13)V99   COMP-3.
           05  MV-BAL-AFTER             PIC S9(13)V99   COMP-3.
           05  MV-VALUE-DATE            PIC 9(8).
           05  MV-SOURCE-APP            PIC X(3).
           05  MV-SOURCE-REF            PIC X(20).
           05  MV-STATUS                PIC X(2).
           05  MV-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(46).
