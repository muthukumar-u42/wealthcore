      *================================================================*
      * RECB1100 - GENERIC RECON MATCHER (DRIVEN BY REC DEFINITION)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * PARM = RECON ID. READS THE DEFINITION (RECDEFN), LOADS THE     *
      * SORTED SIDE A / SIDE B ITEMS OF THAT RECON AND MATCHES THEM IN *
      * PASSES, EACH ON THE RESIDUAL OF THE PREVIOUS (REC-BR-001..004):*
      *  1 EXACT      KEY EQUAL, QTY AND AMOUNT EQUAL                  *
      *  2 TOLERANCE  KEY EQUAL, QTY/AMOUNT/PRICE WITHIN REC-BR-010    *
      *               (RECU1120); A KEY HIT OUTSIDE TOLERANCE IS       *
      *               REMEMBERED AS THE BREAK CATEGORY QTY/AMOUNT/PRICE*
      *  3 ONE-MANY   ONE ITEM = SUM OF 2..MAX ITEMS ON THE OTHER SIDE *
      *               WITH THE SAME SECONDARY KEY (E.G. CNS NET VS THE *
      *               TRADES IT NETS, REC-BR-021)                      *
      *  4 AGG-MATCH  SUM A = SUM B BY SECONDARY KEY AND DIRECTION     *
      *               WITHIN TOLERANCE; ITEMS KEPT FOR AUDIT           *
      * MATCHED ITEMS -> MATCHES(+1) (ONE ROW PER ITEM, SHARED GROUP). *
      * UNMATCHED ITEMS -> BREAKS ON RECBRK (REC-BR-005/030): KEYED    *
      * '<PREFIX> <ITEM ID>'; AN OPEN BREAK FOR THE SAME ITEM IS       *
      * REFRESHED, NOT DUPLICATED. RC 4 WHEN ANY BREAK IS RAISED.      *
      * RULES : REC-BR-001..005, REC-BR-010, REC-BR-030                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECB1100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DEFN-FILE    ASSIGN TO RECDEFN
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS RDF-KEY FILE STATUS IS WS-FS-RD.
           SELECT ITEM-FILE    ASSIGN TO RECITEMS
               ORGANIZATION IS SEQUENTIAL.
           SELECT MATCH-FILE   ASSIGN TO MATCHES
               ORGANIZATION IS SEQUENTIAL.
           SELECT BRK-FILE     ASSIGN TO RECBRK
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS BKF-KEY FILE STATUS IS WS-FS-BK.
           SELECT RPT-FILE     ASSIGN TO MATCHRPT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  DEFN-FILE.
       01  RDF-REC.
           05  RDF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  ITEM-FILE RECORDING MODE F.
       01  ITEM-IN                      PIC X(200).
       FD  MATCH-FILE RECORDING MODE F.
       01  MATCH-OUT                    PIC X(120).
       FD  BRK-FILE.
       01  BKF-REC.
           05  BKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(234).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-RD                     PIC X(2).
       01  WS-FS-BK                     PIC X(2).
       01  WS-RECON                     PIC X(8).
       01  WS-MAX                       PIC S9(4) COMP VALUE 2000.
      *    SIDE TABLES (S = 1 SIDE A, S = 2 SIDE B)
       01  WS-SIDES.
           05  WS-SD OCCURS 2.
               10  WS-N                 PIC S9(4) COMP.
               10  WS-IT OCCURS 2000.
                   15  WS-IT-KEY        PIC X(60).
                   15  WS-IT-ID         PIC X(24).
                   15  WS-IT-SEC        PIC X(24).
                   15  WS-IT-QTY        PIC S9(13)V9(4) COMP-3.
                   15  WS-IT-AMT        PIC S9(13)V99   COMP-3.
                   15  WS-IT-PRC        PIC S9(9)V9(6)  COMP-3.
                   15  WS-IT-GRP        PIC 9(7).
                   15  WS-IT-PASS       PIC 9(1).
                   15  WS-IT-HIT        PIC S9(4) COMP.
                   15  WS-IT-CAT        PIC X(10).
       01  WS-S                         PIC S9(4) COMP.
       01  WS-O                         PIC S9(4) COMP.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-K                         PIC S9(4) COMP.
       01  WS-P                         PIC 9(1).
       01  WS-GRP                       PIC 9(7) VALUE 0.
       01  WS-TYPE                      PIC X(10).
       01  WS-OK                        PIC X(1).
       01  WS-CAT                       PIC X(10).
       01  WS-SUM-QTY                   PIC S9(13)V9(4) COMP-3.
       01  WS-SUM-AMT                   PIC S9(13)V99   COMP-3.
       01  WS-SUM-QTY2                  PIC S9(13)V9(4) COMP-3.
       01  WS-SUM-AMT2                  PIC S9(13)V99   COMP-3.
       01  WS-CNT                       PIC S9(4) COMP.
       01  WS-CNT2                      PIC S9(4) COMP.
       01  WS-AMT-TOL                   PIC S9(9)V99    COMP-3.
       01  WS-PICK-TAB.
           05  WS-PICK                  PIC S9(4) COMP OCCURS 6.
       01  WS-PASS-CNT                  PIC 9(7) OCCURS 4.
       01  WS-BRK-NEW                   PIC 9(7) VALUE 0.
       01  WS-BRK-REF                   PIC 9(7) VALUE 0.
       01  WS-ITEM-KEY                  PIC X(40).
      *    OPEN BREAKS OF THIS RECON (LOADED ONCE): ITEM KEY -> ID
       01  WS-OB-N                      PIC S9(4) COMP VALUE 0.
       01  WS-OB-TAB.
           05  WS-OB OCCURS 2000.
               10  WS-OB-KEY            PIC X(40).
               10  WS-OB-ID             PIC X(16).
       01  WS-E-QTY                     PIC -(12)9.
       01  WS-E-AMT                     PIC -(12)9.99.
       01  WS-E-CNT                     PIC Z(6)9.
       01  WS-LINE                      PIC X(133).
       COPY RECCDEFN.
       COPY RECCITEM.
       COPY RECCMTCH.
       COPY RECCBRK.
       COPY RECCTOLL.
       COPY WCSEQLNK.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RECB1100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           MOVE RX-PARM(1:8) TO WS-RECON
           OPEN INPUT DEFN-FILE ITEM-FILE
           OPEN I-O BRK-FILE
           OPEN OUTPUT MATCH-FILE RPT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-RD NOT = '00' OR WS-FS-BK NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RECDEFN OR RECBRK'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE WS-RECON TO RDF-KEY
           READ DEFN-FILE INTO REC-DEFN-REC
               INVALID KEY
                   MOVE 'U0102' TO RX-ABEND-CODE
                   MOVE 'RECON DEFINITION NOT FOUND (PARM)'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           PERFORM 1000-LOAD
           PERFORM 1500-LOAD-OPEN-BREAKS
           MOVE 0 TO WS-PASS-CNT(1) WS-PASS-CNT(2) WS-PASS-CNT(3)
                     WS-PASS-CNT(4)
           IF RD-PASS-ON(1) = 'Y'
               PERFORM 2000-PASS-EXACT
           END-IF
           IF RD-PASS-ON(2) = 'Y'
               PERFORM 3000-PASS-TOLERANCE
           END-IF
           IF RD-PASS-ON(3) = 'Y'
               MOVE 1 TO WS-S  MOVE 2 TO WS-O
               PERFORM 4000-PASS-ONE-MANY
               MOVE 2 TO WS-S  MOVE 1 TO WS-O
               PERFORM 4000-PASS-ONE-MANY
           END-IF
           IF RD-PASS-ON(4) = 'Y'
               PERFORM 5000-PASS-AGGREGATE
           END-IF
           PERFORM 6000-WRITE-MATCHES
           PERFORM 7000-BREAKS
           PERFORM 8000-SUMMARY
           CLOSE DEFN-FILE ITEM-FILE BRK-FILE MATCH-FILE RPT-FILE
                 REJECT-FILE AUDHIST-FILE
           IF WS-BRK-NEW + WS-BRK-REF > 0 AND WS-MAX-SEV < 4
               MOVE 4 TO WS-MAX-SEV
           END-IF
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-LOAD.
           MOVE 0 TO WS-N(1) WS-N(2)
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ ITEM-FILE INTO REC-ITEM-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF = 'N' AND RI-RECON-ID = WS-RECON
                   ADD 1 TO WS-READ-CNT
                   IF RI-SIDE-A
                       MOVE 1 TO WS-S
                   ELSE
                       MOVE 2 TO WS-S
                   END-IF
                   IF WS-N(WS-S) >= WS-MAX
                       MOVE 'U0103' TO RX-ABEND-CODE
                       MOVE 'RECON ITEM TABLE FULL (2000 PER SIDE)'
                         TO RX-ABEND-REASON
                       PERFORM 9900-ABEND
                   END-IF
                   ADD 1 TO WS-N(WS-S)
                   MOVE WS-N(WS-S) TO WS-I
                   MOVE RI-KEY     TO WS-IT-KEY(WS-S WS-I)
                   MOVE RI-ITEM-ID TO WS-IT-ID(WS-S WS-I)
                   MOVE RI-SEC-KEY TO WS-IT-SEC(WS-S WS-I)
                   MOVE RI-QTY     TO WS-IT-QTY(WS-S WS-I)
                   MOVE RI-AMOUNT  TO WS-IT-AMT(WS-S WS-I)
                   MOVE RI-PRICE   TO WS-IT-PRC(WS-S WS-I)
                   MOVE 0 TO WS-IT-GRP(WS-S WS-I) WS-IT-PASS(WS-S WS-I)
                             WS-IT-HIT(WS-S WS-I)
                   MOVE SPACES TO WS-IT-CAT(WS-S WS-I)
               END-IF
           END-PERFORM.
       1500-LOAD-OPEN-BREAKS.
           MOVE LOW-VALUES TO BKF-KEY
           START BRK-FILE KEY IS NOT LESS THAN BKF-KEY
               INVALID KEY EXIT PARAGRAPH
           END-START
           MOVE '00' TO WS-FS-BK
           PERFORM UNTIL WS-FS-BK NOT = '00'
               READ BRK-FILE NEXT RECORD INTO REC-BREAK-REC
                   AT END MOVE '10' TO WS-FS-BK
               END-READ
               IF WS-FS-BK = '00' AND BK-RECON-ID = WS-RECON
                  AND BK-STATUS NOT = 'RS' AND BK-STATUS NOT = 'CL'
                  AND WS-OB-N < 2000
                   ADD 1 TO WS-OB-N
                   MOVE BK-ITEM-KEY TO WS-OB-KEY(WS-OB-N)
                   MOVE BK-BREAK-ID TO WS-OB-ID(WS-OB-N)
               END-IF
           END-PERFORM
           MOVE '00' TO WS-FS-BK.
      *> RULE REC-BR-001 PASS 1: KEY, QUANTITY AND AMOUNT ALL EQUAL
       2000-PASS-EXACT.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N(1)
               PERFORM VARYING WS-J FROM 1 BY 1
                       UNTIL WS-J > WS-N(2) OR WS-IT-GRP(1 WS-I) > 0
                   IF WS-IT-GRP(2 WS-J) = 0
                      AND WS-IT-KEY(1 WS-I) = WS-IT-KEY(2 WS-J)
                      AND WS-IT-QTY(1 WS-I) = WS-IT-QTY(2 WS-J)
                      AND WS-IT-AMT(1 WS-I) = WS-IT-AMT(2 WS-J)
                       ADD 1 TO WS-GRP
                       MOVE 1 TO WS-P
                       PERFORM 2900-PAIR
                   END-IF
               END-PERFORM
           END-PERFORM.
       2900-PAIR.
           MOVE WS-GRP TO WS-IT-GRP(1 WS-I) WS-IT-GRP(2 WS-J)
           MOVE WS-P   TO WS-IT-PASS(1 WS-I) WS-IT-PASS(2 WS-J)
           ADD 1 TO WS-PASS-CNT(WS-P).
      *> RULE REC-BR-002 PASS 2: KEY EQUAL, FIELDS WITHIN TOLERANCE
      *> RULE REC-BR-010 QTY / AMOUNT ABSOLUTE, PRICE RELATIVE PERCENT
       3000-PASS-TOLERANCE.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N(1)
               PERFORM VARYING WS-J FROM 1 BY 1
                       UNTIL WS-J > WS-N(2) OR WS-IT-GRP(1 WS-I) > 0
                   IF WS-IT-GRP(1 WS-I) = 0 AND WS-IT-GRP(2 WS-J) = 0
                      AND WS-IT-KEY(1 WS-I) = WS-IT-KEY(2 WS-J)
                       PERFORM 3100-COMPARE
                       IF WS-OK = 'Y'
                           ADD 1 TO WS-GRP
                           MOVE 2 TO WS-P
                           PERFORM 2900-PAIR
                       ELSE
                           MOVE WS-J   TO WS-IT-HIT(1 WS-I)
                           MOVE WS-CAT TO WS-IT-CAT(1 WS-I)
                           MOVE WS-I   TO WS-IT-HIT(2 WS-J)
                           MOVE WS-CAT TO WS-IT-CAT(2 WS-J)
                       END-IF
                   END-IF
               END-PERFORM
           END-PERFORM.
       3100-COMPARE.
           MOVE 'Y' TO WS-OK
           MOVE 'A' TO TL-TYPE
           MOVE WS-IT-QTY(1 WS-I) TO TL-VAL-A
           MOVE WS-IT-QTY(2 WS-J) TO TL-VAL-B
           MOVE RD-QTY-TOL TO TL-TOL
           CALL 'RECU1120' USING REC-TOL-PARMS
           IF TL-OUT
               MOVE 'N' TO WS-OK  MOVE 'QTY' TO WS-CAT
               EXIT PARAGRAPH
           END-IF
           MOVE WS-IT-AMT(1 WS-I) TO TL-VAL-A
           MOVE WS-IT-AMT(2 WS-J) TO TL-VAL-B
           MOVE RD-AMT-TOL TO TL-TOL
           CALL 'RECU1120' USING REC-TOL-PARMS
           IF TL-OUT
               MOVE 'N' TO WS-OK  MOVE 'AMOUNT' TO WS-CAT
               EXIT PARAGRAPH
           END-IF
           IF WS-IT-PRC(1 WS-I) NOT = 0 AND WS-IT-PRC(2 WS-J) NOT = 0
               MOVE 'P' TO TL-TYPE
               MOVE WS-IT-PRC(1 WS-I) TO TL-VAL-A
               MOVE WS-IT-PRC(2 WS-J) TO TL-VAL-B
               MOVE RD-PRICE-TOL-PCT TO TL-TOL
               CALL 'RECU1120' USING REC-TOL-PARMS
               IF TL-OUT
                   MOVE 'N' TO WS-OK  MOVE 'PRICE' TO WS-CAT
               END-IF
           END-IF.
      *> RULE REC-BR-003 PASS 3: ONE ITEM ON SIDE WS-S = SUM OF 2..MAX
      *> UNMATCHED ITEMS ON SIDE WS-O WITH THE SAME SECONDARY KEY
       4000-PASS-ONE-MANY.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N(WS-S)
               IF WS-IT-GRP(WS-S WS-I) = 0
                  AND WS-IT-SEC(WS-S WS-I) NOT = SPACES
                   MOVE 0 TO WS-CNT WS-SUM-QTY WS-SUM-AMT
                   MOVE 'Y' TO WS-OK
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > WS-N(WS-O)
                       IF WS-IT-GRP(WS-O WS-J) = 0
                          AND WS-IT-SEC(WS-O WS-J) =
                              WS-IT-SEC(WS-S WS-I)
                           ADD 1 TO WS-CNT
                           IF WS-CNT > RD-MAX-GROUP
                               MOVE 'N' TO WS-OK
                           ELSE
                               MOVE WS-J TO WS-PICK(WS-CNT)
                               ADD WS-IT-QTY(WS-O WS-J) TO WS-SUM-QTY
                               ADD WS-IT-AMT(WS-O WS-J) TO WS-SUM-AMT
                           END-IF
                       END-IF
                   END-PERFORM
                   IF WS-OK = 'Y' AND WS-CNT >= 2
                       COMPUTE WS-AMT-TOL = RD-AMT-TOL * WS-CNT
                       MOVE 'A' TO TL-TYPE
                       MOVE WS-IT-QTY(WS-S WS-I) TO TL-VAL-A
                       MOVE WS-SUM-QTY TO TL-VAL-B
                       MOVE RD-QTY-TOL TO TL-TOL
                       CALL 'RECU1120' USING REC-TOL-PARMS
                       IF TL-IN
                           MOVE WS-IT-AMT(WS-S WS-I) TO TL-VAL-A
                           MOVE WS-SUM-AMT TO TL-VAL-B
                           MOVE WS-AMT-TOL TO TL-TOL
                           CALL 'RECU1120' USING REC-TOL-PARMS
                       END-IF
                       IF TL-IN
                           ADD 1 TO WS-GRP
                           MOVE WS-GRP TO WS-IT-GRP(WS-S WS-I)
                           MOVE 3 TO WS-IT-PASS(WS-S WS-I)
                           PERFORM VARYING WS-K FROM 1 BY 1
                                   UNTIL WS-K > WS-CNT
                               MOVE WS-GRP TO
                                   WS-IT-GRP(WS-O WS-PICK(WS-K))
                               MOVE 3 TO
                                   WS-IT-PASS(WS-O WS-PICK(WS-K))
                           END-PERFORM
                           ADD 1 TO WS-PASS-CNT(3)
                           MOVE WS-IT-QTY(WS-S WS-I) TO WS-E-QTY
                           MOVE WS-CNT TO WS-E-CNT
                           DISPLAY 'RECB1100 ' WS-RECON ' PASS 3 '
                               'ONE-MANY ' WS-IT-SEC(WS-S WS-I)
                               ' QTY ' FUNCTION TRIM(WS-E-QTY)
                               ' = ' FUNCTION TRIM(WS-E-CNT) ' ITEMS'
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE REC-BR-004 PASS 4: SUM A = SUM B BY SECONDARY KEY (SEC
      *> + SETTLE DATE) AND DIRECTION, WITHIN TOLERANCE -> AGG-MATCH
       5000-PASS-AGGREGATE.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N(1)
               IF WS-IT-GRP(1 WS-I) = 0
                  AND WS-IT-SEC(1 WS-I) NOT = SPACES
                   MOVE 0 TO WS-CNT WS-SUM-QTY WS-SUM-AMT
                             WS-CNT2 WS-SUM-QTY2 WS-SUM-AMT2
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > WS-N(1)
                       IF WS-IT-GRP(1 WS-J) = 0
                          AND WS-IT-SEC(1 WS-J) = WS-IT-SEC(1 WS-I)
                           ADD 1 TO WS-CNT
                           ADD WS-IT-QTY(1 WS-J) TO WS-SUM-QTY
                           ADD WS-IT-AMT(1 WS-J) TO WS-SUM-AMT
                       END-IF
                   END-PERFORM
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > WS-N(2)
                       IF WS-IT-GRP(2 WS-J) = 0
                          AND WS-IT-SEC(2 WS-J) = WS-IT-SEC(1 WS-I)
                           ADD 1 TO WS-CNT2
                           ADD WS-IT-QTY(2 WS-J) TO WS-SUM-QTY2
                           ADD WS-IT-AMT(2 WS-J) TO WS-SUM-AMT2
                       END-IF
                   END-PERFORM
                   IF WS-CNT2 > 0
                      AND ((WS-SUM-QTY > 0 AND WS-SUM-QTY2 > 0)
                        OR (WS-SUM-QTY < 0 AND WS-SUM-QTY2 < 0)
                        OR (WS-SUM-QTY = 0 AND WS-SUM-QTY2 = 0))
                       PERFORM 5100-AGG-TEST
                   END-IF
               END-IF
           END-PERFORM.
       5100-AGG-TEST.
           COMPUTE WS-AMT-TOL = RD-AMT-TOL * (WS-CNT + WS-CNT2)
           MOVE 'A' TO TL-TYPE
           MOVE WS-SUM-QTY TO TL-VAL-A
           MOVE WS-SUM-QTY2 TO TL-VAL-B
           MOVE RD-QTY-TOL TO TL-TOL
           CALL 'RECU1120' USING REC-TOL-PARMS
           IF TL-IN
               MOVE WS-SUM-AMT TO TL-VAL-A
               MOVE WS-SUM-AMT2 TO TL-VAL-B
               MOVE WS-AMT-TOL TO TL-TOL
               CALL 'RECU1120' USING REC-TOL-PARMS
           END-IF
           IF TL-OUT
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-GRP
           MOVE WS-IT-SEC(1 WS-I) TO WS-ITEM-KEY
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > 2
               PERFORM VARYING WS-J FROM 1 BY 1
                       UNTIL WS-J > WS-N(WS-S)
                   IF WS-IT-GRP(WS-S WS-J) = 0
                      AND WS-IT-SEC(WS-S WS-J) = WS-ITEM-KEY(1:24)
                       MOVE WS-GRP TO WS-IT-GRP(WS-S WS-J)
                       MOVE 4 TO WS-IT-PASS(WS-S WS-J)
                   END-IF
               END-PERFORM
           END-PERFORM
           ADD 1 TO WS-PASS-CNT(4)
           MOVE WS-SUM-QTY TO WS-E-QTY
           DISPLAY 'RECB1100 ' WS-RECON ' PASS 4 AGG-MATCH '
               WS-ITEM-KEY(1:24) ' QTY ' FUNCTION TRIM(WS-E-QTY).
       6000-WRITE-MATCHES.
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > 2
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-N(WS-S)
                   IF WS-IT-GRP(WS-S WS-I) > 0
                       INITIALIZE REC-MATCH-REC
                       MOVE WS-RECON TO MT-RECON-ID
                       MOVE RX-BUS-DATE TO MT-BUS-DATE
                       MOVE WS-IT-GRP(WS-S WS-I) TO MT-GROUP-ID
                       MOVE WS-IT-PASS(WS-S WS-I) TO MT-PASS
                       EVALUATE MT-PASS
                           WHEN 1 MOVE 'EXACT'     TO MT-TYPE
                           WHEN 2 MOVE 'TOLERANCE' TO MT-TYPE
                           WHEN 3 MOVE 'ONE-MANY'  TO MT-TYPE
                           WHEN 4 MOVE 'AGG-MATCH' TO MT-TYPE
                       END-EVALUATE
                       IF WS-S = 1
                           MOVE 'A' TO MT-SIDE
                       ELSE
                           MOVE 'B' TO MT-SIDE
                       END-IF
                       MOVE WS-IT-ID(WS-S WS-I)  TO MT-ITEM-ID
                       MOVE WS-IT-SEC(WS-S WS-I) TO MT-SEC-KEY
                       MOVE WS-IT-QTY(WS-S WS-I) TO MT-QTY
                       MOVE WS-IT-AMT(WS-S WS-I) TO MT-AMOUNT
                       WRITE MATCH-OUT FROM REC-MATCH-REC
                       ADD 1 TO WS-WRITE-CNT
                   END-IF
               END-PERFORM
           END-PERFORM.
      *> RULE REC-BR-005 UNMATCHED AFTER ALL PASSES -> BREAK
      *> RULE REC-BR-030 CATEGORY: KEY HIT OUTSIDE TOLERANCE -> QTY /
      *> AMOUNT / PRICE; NO COUNTER-ITEM -> MISSING-B (A ONLY) OR
      *> MISSING-A (B ONLY)
       7000-BREAKS.
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > 2
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-N(WS-S)
                   IF WS-IT-GRP(WS-S WS-I) = 0
                       PERFORM 7100-ONE-BREAK
                   END-IF
               END-PERFORM
           END-PERFORM.
       7100-ONE-BREAK.
      *    A KEY-HIT PAIR RAISES ONE BREAK, CARRIED BY THE SIDE A ITEM
           IF WS-S = 2 AND WS-IT-HIT(2 WS-I) > 0
               MOVE WS-IT-HIT(2 WS-I) TO WS-J
               IF WS-IT-GRP(1 WS-J) = 0
                   EXIT PARAGRAPH
               END-IF
               MOVE 0 TO WS-IT-HIT(2 WS-I)
           END-IF
           IF WS-S = 1 AND WS-IT-HIT(1 WS-I) > 0
               MOVE WS-IT-HIT(1 WS-I) TO WS-J
               IF WS-IT-GRP(2 WS-J) > 0
                   MOVE 0 TO WS-IT-HIT(1 WS-I)
               END-IF
           END-IF
           MOVE SPACES TO WS-ITEM-KEY
           STRING RD-BRK-PREFIX DELIMITED BY SPACE
               ' ' WS-IT-ID(WS-S WS-I)
               DELIMITED BY SIZE INTO WS-ITEM-KEY
           INITIALIZE REC-BREAK-REC
           IF WS-IT-HIT(WS-S WS-I) > 0
               MOVE WS-IT-CAT(WS-S WS-I) TO BK-CATEGORY
               MOVE WS-IT-HIT(1 WS-I) TO WS-J
               MOVE WS-IT-AMT(1 WS-I) TO BK-SIDE-A-VAL
               MOVE WS-IT-AMT(2 WS-J) TO BK-SIDE-B-VAL
           ELSE
               IF WS-S = 1
                   MOVE 'MISSING-B' TO BK-CATEGORY
                   MOVE WS-IT-AMT(1 WS-I) TO BK-SIDE-A-VAL
               ELSE
                   MOVE 'MISSING-A' TO BK-CATEGORY
                   MOVE WS-IT-AMT(2 WS-I) TO BK-SIDE-B-VAL
               END-IF
           END-IF
           COMPUTE BK-DIFF = BK-SIDE-A-VAL - BK-SIDE-B-VAL
           MOVE WS-ITEM-KEY TO BK-ITEM-KEY
           PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > WS-OB-N
                      OR WS-OB-KEY(WS-K) = WS-ITEM-KEY
               CONTINUE
           END-PERFORM
           IF WS-K <= WS-OB-N
               PERFORM 7200-REFRESH
           ELSE
               PERFORM 7300-NEW-BREAK
           END-IF.
       7200-REFRESH.
           MOVE BK-CATEGORY   TO WS-CAT
           MOVE BK-SIDE-A-VAL TO WS-SUM-AMT
           MOVE BK-SIDE-B-VAL TO WS-SUM-AMT2
           MOVE WS-OB-ID(WS-K) TO BKF-KEY
           READ BRK-FILE INTO REC-BREAK-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           MOVE WS-CAT      TO BK-CATEGORY
           MOVE WS-SUM-AMT  TO BK-SIDE-A-VAL
           MOVE WS-SUM-AMT2 TO BK-SIDE-B-VAL
           COMPUTE BK-DIFF = BK-SIDE-A-VAL - BK-SIDE-B-VAL
           MOVE RX-RUN-ID TO BK-RUN-ID
           REWRITE BKF-REC FROM REC-BREAK-REC
           ADD 1 TO WS-BRK-REF
           DISPLAY 'RECB1100 ' WS-RECON ' BREAK ' BK-BREAK-ID
                   ' REFRESHED ' BK-CATEGORY ' ' BK-ITEM-KEY.
       7300-NEW-BREAK.
           MOVE 'REC' TO SQP-APP
           MOVE 'BREAKID' TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SPACES TO BK-BREAK-ID
           STRING 'BK' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO BK-BREAK-ID
           MOVE WS-RECON TO BK-RECON-ID
           MOVE RX-BUS-DATE TO BK-FIRST-SEEN
           MOVE 0 TO BK-AGE-BD
           MOVE '0-1  ' TO BK-BUCKET
           MOVE RD-OWNER-ROLE TO BK-OWNER-ROLE
           MOVE 'OP' TO BK-STATUS
           MOVE RD-RULE-ID TO BK-RULE-ID
           MOVE RX-RUN-ID TO BK-RUN-ID
           WRITE BKF-REC FROM REC-BREAK-REC
               INVALID KEY
                   MOVE 'REC-BR-030' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE BK-BREAK-ID TO ER-RECORD-KEY
                   MOVE 'DUPLICATE BREAK ID' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-WRITE
           ADD 1 TO WS-BRK-NEW
           IF WS-OB-N < 2000
               ADD 1 TO WS-OB-N
               MOVE BK-ITEM-KEY TO WS-OB-KEY(WS-OB-N)
               MOVE BK-BREAK-ID TO WS-OB-ID(WS-OB-N)
           END-IF
           MOVE BK-DIFF TO WS-E-AMT
           DISPLAY 'RECB1100 ' WS-RECON ' BREAK ' BK-BREAK-ID
                   ' OPENED ' BK-CATEGORY ' ' BK-ITEM-KEY
                   ' DIFF ' FUNCTION TRIM(WS-E-AMT).
       8000-SUMMARY.
           MOVE SPACES TO WS-LINE
           STRING '1RECB1100  RECON ' WS-RECON ' ' RD-DESCRIPTION
               ' BUS DATE ' RX-BUS-DATE
               DELIMITED BY SIZE INTO WS-LINE
           WRITE RPT-REC FROM WS-LINE
           MOVE WS-N(1) TO WS-E-CNT
           MOVE SPACES TO WS-LINE
           STRING ' SIDE A ITEMS ' WS-E-CNT DELIMITED BY SIZE
               INTO WS-LINE
           WRITE RPT-REC FROM WS-LINE
           MOVE WS-N(2) TO WS-E-CNT
           MOVE SPACES TO WS-LINE
           STRING ' SIDE B ITEMS ' WS-E-CNT DELIMITED BY SIZE
               INTO WS-LINE
           WRITE RPT-REC FROM WS-LINE
           PERFORM VARYING WS-P FROM 1 BY 1 UNTIL WS-P > 4
               MOVE WS-PASS-CNT(WS-P) TO WS-E-CNT
               MOVE SPACES TO WS-LINE
               STRING ' PASS ' WS-P ' MATCH GROUPS ' WS-E-CNT
                   DELIMITED BY SIZE INTO WS-LINE
               WRITE RPT-REC FROM WS-LINE
               DISPLAY 'RECB1100 ' WS-RECON ' PASS ' WS-P
                       ' GROUPS ' WS-E-CNT
           END-PERFORM
           MOVE SPACES TO WS-LINE
           STRING ' BREAKS OPENED ' WS-BRK-NEW ' REFRESHED '
               WS-BRK-REF DELIMITED BY SIZE INTO WS-LINE
           WRITE RPT-REC FROM WS-LINE
           DISPLAY 'RECB1100 ' WS-RECON ' MATCH GROUPS ' WS-GRP
                   ' BREAKS OPENED ' WS-BRK-NEW ' REFRESHED '
                   WS-BRK-REF
           MOVE WS-GRP TO WS-CTL-COUNT.
       COPY WCPSTD.
