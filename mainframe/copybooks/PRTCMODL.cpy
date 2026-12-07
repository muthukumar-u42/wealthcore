      *================================================================*
      * PRTCMODL - MODEL PORTFOLIO AND ITS ASSET-CLASS TARGETS         *
      *            WCx.PRT.MODEL.KSDS LRECL 200, KEY MD-MODEL-ID (8)   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * THREE BUCKETS EQ (EQ/ET/MF), FI (CB/TS), CA (CASH + SWEEP).    *
      * BAND-ABS IN PERCENTAGE POINTS (DEFAULT 5.00), BAND-REL IN      *
      * PERCENT OF THE TARGET (DEFAULT 25.00) - PRT-BR-020. MIN VALUE  *
      * FOR THE REBALANCE QUEUE (DEFAULT 25,000.00) - PRT-BR-021.      *
      * MAINTAINED ONLINE BY PR02 (INVESTMENT COMMITTEE, MAKER-CHECKER)*
      *================================================================*
       01  PRT-MODEL-REC.
           05  MD-MODEL-ID              PIC X(8).
           05  MD-NAME                  PIC X(30).
           05  MD-RISK-LEVEL            PIC 9(1).
           05  MD-STATUS                PIC X(1).
               88  MD-ACTIVE                VALUE 'A'.
           05  MD-MIN-VALUE             PIC S9(11)V99   COMP-3.
           05  MD-TARGET-CNT            PIC 9(1).
           05  MD-TARGET                OCCURS 3 TIMES.
               10  MD-TGT-BUCKET        PIC X(2).
               10  MD-TGT-PCT           PIC S9(3)V99    COMP-3.
               10  MD-BAND-ABS          PIC S9(3)V99    COMP-3.
               10  MD-BAND-REL          PIC S9(3)V99    COMP-3.
           05  MD-EFF-DATE              PIC 9(8).
           05  MD-APPROVED-BY           PIC X(8).
           05  FILLER                   PIC X(103).
