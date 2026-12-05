      *================================================================*
      * PROGRAM : FEEU1300                                             *
      * TITLE   : COMMISSION SCHEDULE ENGINE (FEESP001 SHARED LOGIC)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * FEE OWNS COMMISSION SCHEDULES. TRD CALLS THIS MODULE PER        *
      * ALLOCATED ACCOUNT (TRD-BR-022). THE SAME MODULE BACKS FEESP001  *
      * (WC-SP-005 SINGLE RULE IMPLEMENTATION).                         *
      * SCHEDULE KSDS WCx.FEE.SCHEDULE.KSDS (DD FEESCHD)                *
      * RULES: TRD-BR-030, TRD-BR-031, TRD-BR-032, FEE-BR-001           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEU1300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SCHED-FILE ASSIGN TO FEESCHD
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS FSF-KEY
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  SCHED-FILE.
       01  SCHED-FREC.
           05  FSF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-OPEN                      PIC X(1) VALUE 'N'.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-REMAIN                    PIC S9(13)V99    COMP-3.
       01  WS-TIER-AMT                  PIC S9(13)V99    COMP-3.
       01  WS-COMM-RAW                  PIC S9(11)V9(10) COMP-3.
       01  WS-BONDS                     PIC S9(11)V9(4)  COMP-3.
       COPY FEECSCHD.
       LINKAGE SECTION.
       COPY FEECCLNK.
       PROCEDURE DIVISION USING FEE-COMM-PARMS.
       0000-MAIN.
           MOVE '00' TO FC-RESULT
           MOVE 0 TO FC-COMMISSION FC-UNCAPPED
           MOVE SPACES TO FC-WAIVER-CD
      *> RULE TRD-BR-032 ADVISORY/WRAP ACCOUNTS PAY NO COMMISSION
           IF FC-ACCT-TYPE = 'AD'
               MOVE 'WR' TO FC-WAIVER-CD
               GOBACK
           END-IF
           IF FC-ACCT-TYPE = 'HO'
               MOVE 'HO' TO FC-WAIVER-CD
               GOBACK
           END-IF
           IF WS-OPEN = 'N'
               OPEN INPUT SCHED-FILE
               MOVE 'Y' TO WS-OPEN
           END-IF
           IF FSF-KEY NOT = FC-SCHED-ID OR FS-SCHED-ID NOT =
              FC-SCHED-ID
               MOVE FC-SCHED-ID TO FSF-KEY
               READ SCHED-FILE INTO FEE-SCHEDULE-REC
                   INVALID KEY
                       MOVE '23' TO FC-RESULT
                       MOVE SPACES TO FS-SCHED-ID
                       GOBACK
               END-READ
           END-IF
           EVALUATE TRUE
               WHEN FS-TIERED-PCT    PERFORM 1000-TIERED
               WHEN FS-PER-THOUSAND  PERFORM 2000-PER-THOUSAND
               WHEN FS-ZERO          MOVE 'ZR' TO FC-WAIVER-CD
               WHEN OTHER            MOVE '23' TO FC-RESULT
           END-EVALUATE
           GOBACK.
      *----------------------------------------------------------------*
      *> RULE TRD-BR-030 TIERED BY PRINCIPAL: EACH TIER RATE APPLIES TO
      *> THE SLICE OF PRINCIPAL INSIDE THE TIER; THE TIER SUM IS ROUNDED
      *> HALF-UP TO THE CENT ONCE, THEN THE MIN/MAX IS APPLIED.
      *> EXAMPLE EQ-STD-01: 0.30% / 0.20% / 0.10% AT 25,000 / 50,000,
      *> MIN 35.00, MAX 500.00 -> GT-001 52,716.00 GIVES 127.72.
      *----------------------------------------------------------------*
       1000-TIERED.
           MOVE FC-PRINCIPAL TO WS-REMAIN
           MOVE 0 TO WS-COMM-RAW
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > FS-TIER-CNT OR WS-REMAIN <= 0
               IF FS-TIER-SIZE(WS-I) = 0 OR
                  FS-TIER-SIZE(WS-I) > WS-REMAIN
                   MOVE WS-REMAIN TO WS-TIER-AMT
               ELSE
                   MOVE FS-TIER-SIZE(WS-I) TO WS-TIER-AMT
               END-IF
               COMPUTE WS-COMM-RAW = WS-COMM-RAW +
                       WS-TIER-AMT * FS-TIER-RATE(WS-I)
               SUBTRACT WS-TIER-AMT FROM WS-REMAIN
           END-PERFORM
           COMPUTE FC-UNCAPPED ROUNDED = WS-COMM-RAW
           MOVE FC-UNCAPPED TO FC-COMMISSION
           PERFORM 3000-MIN-MAX.
      *> RULE TRD-BR-031 BONDS: RATE PER $1,000 FACE (FI-STD-01 $2.50,
      *> TREASURIES $1.00), MINIMUM $25.00
       2000-PER-THOUSAND.
           COMPUTE WS-BONDS = FC-FACE-QTY / 1000
           COMPUTE FC-UNCAPPED ROUNDED = WS-BONDS * FS-PER-1000
           MOVE FC-UNCAPPED TO FC-COMMISSION
           PERFORM 3000-MIN-MAX.
       3000-MIN-MAX.
           IF FC-COMMISSION < FS-MIN
               MOVE FS-MIN TO FC-COMMISSION
           END-IF
           IF FS-MAX > 0 AND FC-COMMISSION > FS-MAX
               MOVE FS-MAX TO FC-COMMISSION
           END-IF.
