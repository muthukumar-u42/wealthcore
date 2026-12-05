      *================================================================*
      * PROGRAM : FEEU2200                                             *
      * TITLE   : ADVISORY FEE TIER ENGINE (MARGINAL / CLIFF)          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLED BY FEEB2300 (BILLING RUN) AND THE WHAT-IF SP. SCHEDULE  *
      * FROM WCx.FEE.SCHED.KSDS (DD FEESCHD), TIERS AS SLICE SIZES     *
      * (0 = UNLIMITED LAST TIER):                                     *
      *  TIER  ANNUAL = SUM OF EACH AUM SLICE X ITS RATE (FEE-BR-011) *
      *  CLIF  ANNUAL = WHOLE AUM X THE RATE OF THE TIER REACHED       *
      * ANNUAL KEPT AT 4 DP; PERIOD FEE = ROUND HALF UP(ANNUAL X DAYS /*
      * YEAR DAYS, 2) (FEE-BR-012). BLENDED % = ANNUAL / AUM X 100.    *
      * RULES  : FEE-BR-011, FEE-BR-012                                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEU2200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SCHED-FILE ASSIGN TO FEESCHD
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS SCF-KEY
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  SCHED-FILE.
       01  SCF-REC.
           05  SCF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-OPEN                      PIC X(1) VALUE 'N'.
       01  WS-I                         PIC 9(2) COMP.
       01  WS-REMAIN                    PIC S9(13)V99    COMP-3.
       01  WS-SLICE                     PIC S9(13)V99    COMP-3.
       01  WS-UPPER                     PIC S9(15)V99    COMP-3.
       01  WS-RATE                      PIC S9(3)V9(8)   COMP-3.
       COPY FEECSCHD.
       LINKAGE SECTION.
       COPY FEECTLNK.
       PROCEDURE DIVISION USING FEE-TIER-PARMS.
       0000-MAIN.
           MOVE '00' TO FT-RESULT
           MOVE 0 TO FT-ANNUAL FT-PERIOD-FEE FT-BLENDED-PCT
           IF WS-OPEN = 'N'
               OPEN INPUT SCHED-FILE
               MOVE 'Y' TO WS-OPEN
           END-IF
           MOVE FT-SCHED-ID TO SCF-KEY
           READ SCHED-FILE INTO FEE-SCHEDULE-REC
               INVALID KEY
                   MOVE '23' TO FT-RESULT
                   GOBACK
           END-READ
           EVALUATE FS-METHOD
               WHEN 'TIER' PERFORM 1000-MARGINAL
               WHEN 'CLIF' PERFORM 2000-CLIFF
               WHEN OTHER
                   MOVE '90' TO FT-RESULT
                   GOBACK
           END-EVALUATE
      *> RULE FEE-BR-012 PERIOD FEE ACTUAL/ACTUAL, ROUNDED ONCE HALF UP
           IF FT-YEAR-DAYS > 0
               COMPUTE FT-PERIOD-FEE ROUNDED =
                   FT-ANNUAL * FT-DAYS / FT-YEAR-DAYS
           END-IF
           IF FT-AUM > 0
               COMPUTE FT-BLENDED-PCT ROUNDED =
                   FT-ANNUAL * 100 / FT-AUM
           END-IF
           GOBACK.
      *> RULE FEE-BR-011 MARGINAL TIERS: EACH SLICE AT ITS OWN RATE
       1000-MARGINAL.
           MOVE FT-AUM TO WS-REMAIN
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > FS-TIER-CNT OR WS-REMAIN <= 0
               IF FS-TIER-SIZE(WS-I) = 0
                  OR FS-TIER-SIZE(WS-I) > WS-REMAIN
                   MOVE WS-REMAIN TO WS-SLICE
               ELSE
                   MOVE FS-TIER-SIZE(WS-I) TO WS-SLICE
               END-IF
               COMPUTE FT-ANNUAL = FT-ANNUAL
                                 + WS-SLICE * FS-TIER-RATE(WS-I)
               SUBTRACT WS-SLICE FROM WS-REMAIN
           END-PERFORM.
      *> RULE FEE-BR-011 CLIFF: WHOLE AUM AT THE RATE OF TIER REACHED
       2000-CLIFF.
           MOVE 0 TO WS-UPPER
           MOVE 0 TO WS-RATE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > FS-TIER-CNT
               MOVE FS-TIER-RATE(WS-I) TO WS-RATE
               IF FS-TIER-SIZE(WS-I) = 0
                   MOVE FS-TIER-CNT TO WS-I
               ELSE
                   ADD FS-TIER-SIZE(WS-I) TO WS-UPPER
                   IF FT-AUM <= WS-UPPER
                       MOVE FS-TIER-CNT TO WS-I
                   END-IF
               END-IF
           END-PERFORM
           COMPUTE FT-ANNUAL = FT-AUM * WS-RATE.
