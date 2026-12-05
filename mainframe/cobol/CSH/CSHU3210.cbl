      *================================================================*
      * CSHU3210 - TIER RATE RESOLVER (SWEEP CREDIT / MARGIN DEBIT)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLED BY CSHB3200 / CSHB4200 / CSHSP001. THE RATETIER KSDS IS *
      * LOADED ONCE PER RUN UNIT (MAX 20 TIERS). SELECTS THE TIER OF   *
      * THE REQUESTED TYPE WITH THE HIGHEST FLOOR <= BALANCE AMONG     *
      * TIERS EFFECTIVE ON THE AS-OF DATE.                              *
      *   SW: RATE = TIER RATE (WHOLE BALANCE, NON-BLENDED)             *
      *   MI: RATE = RP-BASE-RATE + TIER SPREAD                         *
      * RESULT 00 OK, 23 NO TIER (RATE 0), 35 RATETIER NOT AVAILABLE.   *
      * RULES : CSH-BR-011, CSH-BR-020                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHU3210.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT RATE-FILE ASSIGN TO RATETIER
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS RTF-KEY FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  RATE-FILE.
       01  RTF-REC.
           05  RTF-KEY                  PIC X(4).
           05  FILLER                   PIC X(76).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-LOADED                    PIC X(1) VALUE 'N'.
       01  WS-EOF                       PIC X(1).
       01  WS-I                         PIC 9(2) COMP.
       01  WS-BEST                      PIC 9(2) COMP.
       01  WS-ABS-BAL                   PIC S9(13)V99 COMP-3.
       01  WS-TIER-CNT                  PIC 9(2) COMP VALUE 0.
       01  WS-TIERS.
           05  WS-TIER OCCURS 20 TIMES.
               10  WT-TYPE              PIC X(2).
               10  WT-SEQ               PIC 9(2).
               10  WT-FLOOR             PIC S9(13)V99 COMP-3.
               10  WT-RATE              PIC S9(3)V9(6) COMP-3.
               10  WT-EFF-FROM          PIC 9(8).
       COPY CSHCRATE.
       LINKAGE SECTION.
       COPY CSHCRTL.
       PROCEDURE DIVISION USING CSH-RATE-PARMS.
       0000-MAIN.
           MOVE 0 TO RP-RATE RP-TIER-SEQ
           IF WS-LOADED = 'N'
               PERFORM 1000-LOAD
               IF WS-LOADED = 'N'
                   MOVE '35' TO RP-RESULT
                   GOBACK
               END-IF
           END-IF
           MOVE RP-BALANCE TO WS-ABS-BAL
           IF WS-ABS-BAL < 0
               COMPUTE WS-ABS-BAL = 0 - WS-ABS-BAL
           END-IF
      *> RULE CSH-BR-011 HIGHEST FLOOR <= BALANCE, WHOLE BALANCE AT IT
           MOVE 0 TO WS-BEST
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TIER-CNT
               IF WT-TYPE(WS-I) = RP-TYPE AND
                  WT-EFF-FROM(WS-I) <= RP-AS-OF-DATE AND
                  WT-FLOOR(WS-I) <= WS-ABS-BAL
                   IF WS-BEST = 0
                       MOVE WS-I TO WS-BEST
                   ELSE
                       IF WT-FLOOR(WS-I) > WT-FLOOR(WS-BEST) OR
                          (WT-FLOOR(WS-I) = WT-FLOOR(WS-BEST) AND
                           WT-EFF-FROM(WS-I) > WT-EFF-FROM(WS-BEST))
                           MOVE WS-I TO WS-BEST
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-BEST = 0
               MOVE '23' TO RP-RESULT
               GOBACK
           END-IF
           MOVE WT-SEQ(WS-BEST) TO RP-TIER-SEQ
      *> RULE CSH-BR-020 MARGIN RATE = BASE RATE + TIER SPREAD
           IF RP-TYPE = 'MI'
               COMPUTE RP-RATE = RP-BASE-RATE + WT-RATE(WS-BEST)
           ELSE
               MOVE WT-RATE(WS-BEST) TO RP-RATE
           END-IF
           MOVE '00' TO RP-RESULT
           GOBACK.
       1000-LOAD.
           OPEN INPUT RATE-FILE
           IF WS-FS NOT = '00'
               GOBACK
           END-IF
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ RATE-FILE INTO CSH-RATE-TIER-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF = 'N' AND WS-TIER-CNT < 20
                   ADD 1 TO WS-TIER-CNT
                   MOVE RT-TYPE      TO WT-TYPE(WS-TIER-CNT)
                   MOVE RT-TIER-SEQ  TO WT-SEQ(WS-TIER-CNT)
                   MOVE RT-FLOOR     TO WT-FLOOR(WS-TIER-CNT)
                   MOVE RT-RATE      TO WT-RATE(WS-TIER-CNT)
                   MOVE RT-EFF-FROM  TO WT-EFF-FROM(WS-TIER-CNT)
               END-IF
           END-PERFORM
           CLOSE RATE-FILE
           MOVE 'Y' TO WS-LOADED.
