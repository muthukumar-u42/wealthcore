      *================================================================*
      * PRTCDRFT - DAILY DRIFT PER MODELLED ACCOUNT                    *
      *            WCx.PRT.DRIFT.KSDS LRECL 300, KEY DR-KEY (18)       *
      *            (ALSO THE RECORD OF THE JPRTDRFT DRIFT FILE TO ORD) *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * PER BUCKET: ACTUAL WEIGHT, TARGET, DRIFT = ACTUAL - TARGET IN  *
      * POINTS, RELATIVE DRIFT = |DRIFT| / TARGET IN PERCENT, OUT OF   *
      * BAND (PRT-BR-020) AND TARGET TRADE = TARGET X AV - ACTUAL      *
      * (PRT-BR-030, BEFORE CASH RESERVE / MINIMUM TRADE).             *
      * DECISION (PRT-BR-021): IN-BAND, QUEUED (OUT OF BAND, AV >=     *
      * MODEL MINIMUM), BELOWMIN (OUT OF BAND, AV < MINIMUM), DEFERRED *
      * (OUT OF BAND WITH A PENDING CASH FLOW), NO-VALUE.              *
      *================================================================*
       01  PRT-DRIFT-REC.
           05  DR-KEY.
               10  DR-ACCOUNT-NO        PIC X(10).
               10  DR-DATE              PIC 9(8).
           05  DR-MODEL-ID              PIC X(8).
           05  DR-ACCT-VALUE            PIC S9(13)V99   COMP-3.
           05  DR-PENDING-FLOW          PIC S9(13)V99   COMP-3.
           05  DR-BUCKET                OCCURS 3 TIMES.
               10  DR-BKT-ID            PIC X(2).
               10  DR-BKT-MV            PIC S9(13)V99   COMP-3.
               10  DR-ACT-PCT           PIC S9(3)V9(4)  COMP-3.
               10  DR-TGT-PCT           PIC S9(3)V99    COMP-3.
               10  DR-DRIFT-PTS         PIC S9(3)V9(4)  COMP-3.
               10  DR-REL-PCT           PIC S9(5)V99    COMP-3.
               10  DR-BAND-ABS          PIC S9(3)V99    COMP-3.
               10  DR-BAND-REL          PIC S9(3)V99    COMP-3.
               10  DR-OUT-FLAG          PIC X(1).
               10  DR-TRADE-AMT         PIC S9(13)V99   COMP-3.
           05  DR-OUT-CNT               PIC 9(1).
           05  DR-DECISION              PIC X(8).
               88  DR-IN-BAND               VALUE 'IN-BAND '.
               88  DR-QUEUED                VALUE 'QUEUED  '.
               88  DR-BELOW-MIN             VALUE 'BELOWMIN'.
               88  DR-DEFERRED              VALUE 'DEFERRED'.
               88  DR-NO-VALUE              VALUE 'NO-VALUE'.
           05  DR-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(113).
