      *================================================================*
      * POSB1200 - TRADE-DATE POSITION AND TAX-LOT UPDATE              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPOSTDUP STEP PO010 (POS-EOD). FOR EVERY BOOKED TRADE NOT   *
      * YET APPLIED TO POSITIONS:                                       *
      *  BUY  -> OPEN A TAX LOT (BASIS = NET - ACCRUED INTEREST), LO.   *
      *  SELL -> RELIEVE LOTS BY THE ACCOUNT METHOD (FIFO/LIFO/HIFO),   *
      *          ALLOCATE NET PROCEEDS BY QUANTITY (LAST LOT TAKES THE  *
      *          REMAINDER), SPLIT GAIN LONG/SHORT TERM, RELIEF RECORDS,*
      *          LR.                                                    *
      *  CANCEL RECORD -> UNDO THE ORIGINAL: REINSTATE RELIEVED LOTS    *
      *          (LI) OR CLOSE THE LOT OPENED BY A CANCELLED BUY.       *
      * POSITION MASTER TD QTY / BASIS / LOT COUNT KEPT IN STEP.        *
      * I-O: TRDMAST, POSMAST, LOTMAST, RELIEF  READ: CLIACCT          *
      * OUT: LOTACT(+1), REJECTS                                        *
      * RULES : POS-BR-001, POS-BR-010..014, POS-BR-020, CTR-BR-021    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. POSB1200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PSF-KEY FILE STATUS IS WS-FS-PS.
           SELECT LOT-FILE     ASSIGN TO LOTMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS LTF-KEY FILE STATUS IS WS-FS-LT.
           SELECT RELIEF-FILE  ASSIGN TO RELIEF
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS RLF-KEY FILE STATUS IS WS-FS-RL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT LOTACT-FILE  ASSIGN TO LOTACT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  POS-FILE.
       01  PSF-REC.
           05  PSF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  LOT-FILE.
       01  LTF-REC.
           05  LTF-KEY                  PIC X(46).
           05  FILLER                   PIC X(204).
       FD  RELIEF-FILE.
       01  RLF-REC.
           05  RLF-KEY                  PIC X(23).
           05  FILLER                   PIC X(177).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  LOTACT-FILE RECORDING MODE F.
       01  LOTACT-REC                   PIC X(3000).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-PS                     PIC X(2).
       01  WS-FS-LT                     PIC X(2).
       01  WS-FS-RL                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-LOT-END                   PIC X(1).
       01  WS-POS-FOUND                 PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-SEQ                       PIC 9(3).
       01  WS-METHOD                    PIC X(4).
       01  WS-REMAIN                    PIC S9(13)V9(4) COMP-3.
       01  WS-TAKE                      PIC S9(13)V9(4) COMP-3.
       01  WS-BASIS                     PIC S9(13)V99   COMP-3.
       01  WS-PROCEEDS                  PIC S9(13)V99   COMP-3.
       01  WS-PROC-LEFT                 PIC S9(13)V99   COMP-3.
       01  WS-PROC-TOTAL                PIC S9(13)V99   COMP-3.
       01  WS-TOT-BASIS                 PIC S9(13)V99   COMP-3.
       01  WS-TOT-ST                    PIC S9(13)V99   COMP-3.
       01  WS-TOT-LT                    PIC S9(13)V99   COMP-3.
       01  WS-ANNIV                     PIC 9(8).
       01  WS-ANNIV-R REDEFINES WS-ANNIV.
           05  WS-AN-YYYY               PIC 9(4).
           05  WS-AN-MMDD               PIC 9(4).
       01  WS-SAVE-TRADE                PIC X(3000).
       01  WS-LA-CNT                    PIC 9(9) VALUE 0.
       01  WS-LA-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
      *    OPEN LOTS OF ONE ACCOUNT/SECURITY IN RELIEF ORDER
       01  WS-LOTS.
           05  WS-LOT-CNT               PIC S9(4) COMP VALUE 0.
           05  WS-LOT OCCURS 100 TIMES.
               10  WS-L-KEY             PIC X(46).
               10  WS-L-DATE            PIC 9(8).
               10  WS-L-BPS             PIC S9(9)V9(6) COMP-3.
               10  WS-L-QTY             PIC S9(13)V9(4) COMP-3.
       01  WS-SWAP                      PIC X(71).
       01  WS-BETTER                    PIC X(1).
       COPY WCTRDREC.
       COPY POSCPOSM.
       COPY POSCLOTM.
       COPY POSCRELF.
       COPY CLICACCT.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'POSB1200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACCT-FILE
           OPEN I-O TRDMAST-FILE POS-FILE LOT-FILE RELIEF-FILE
           OPEN OUTPUT LOTACT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-PS NOT = '00' OR
              WS-FS-LT NOT = '00' OR WS-FS-RL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST/POSMAST/LOTMAST/RELIEF'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO TMF-KEY
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   ADD 1 TO WS-READ-CNT
                   IF TR-LOT-ACTION = SPACE AND TR-FILLED-QTY > 0
                      AND TR-TRADE-DATE <= RX-BUS-DATE
                      AND TR-NET-AMOUNT NOT = 0
                      AND TR-CURR-STATUS NOT = 'CX'
                      AND TR-CURR-STATUS NOT = 'FL'
                      AND TR-CURR-STATUS NOT = 'PF'
                       PERFORM 2000-APPLY
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           CLOSE TRDMAST-FILE POS-FILE LOT-FILE RELIEF-FILE ACCT-FILE
                 LOTACT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       2000-APPLY.
           MOVE TR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY INITIALIZE CLI-ACCOUNT-REC
           END-READ
           MOVE AC-LOT-METHOD TO WS-METHOD
           IF WS-METHOD = SPACES
               MOVE 'FIFO' TO WS-METHOD
           END-IF
           PERFORM 2900-READ-POSITION
           EVALUATE TRUE
               WHEN TR-REVERSAL-IND = 'C'
                   PERFORM 5000-CANCEL
               WHEN TR-SIDE = 'B ' OR TR-SIDE = 'BC'
                   PERFORM 3000-OPEN-LOT
               WHEN OTHER
                   PERFORM 4000-RELIEVE
           END-EVALUATE.
       2900-READ-POSITION.
           MOVE TR-ACCOUNT-NO  TO PM-ACCOUNT-NO
           MOVE TR-SECURITY-ID TO PM-SECURITY-ID
           MOVE PM-KEY TO PSF-KEY
           READ POS-FILE INTO POS-POSITION-REC
               INVALID KEY
                   MOVE 'N' TO WS-POS-FOUND
                   INITIALIZE POS-POSITION-REC
                   MOVE TR-ACCOUNT-NO  TO PM-ACCOUNT-NO
                   MOVE TR-SECURITY-ID TO PM-SECURITY-ID
               NOT INVALID KEY
                   MOVE 'Y' TO WS-POS-FOUND
           END-READ.
       2950-WRITE-POSITION.
           MOVE RX-BUS-DATE TO PM-LAST-ACTIVITY
           MOVE TR-TRADE-ID TO PM-LAST-TRADE-ID
           MOVE POS-POSITION-REC TO PSF-REC
           IF WS-POS-FOUND = 'Y'
               REWRITE PSF-REC
           ELSE
               WRITE PSF-REC
               MOVE 'Y' TO WS-POS-FOUND
           END-IF.
      *----------------------------------------------------------------*
      *> RULE POS-BR-010 A BUY OPENS ONE LOT; BASIS = PRINCIPAL + CHARGES
      *> (ACCRUED INTEREST IS NOT BASIS - TRACKED AS PURCHASED AI)
       3000-OPEN-LOT.
           INITIALIZE POS-LOT-REC
           MOVE TR-ACCOUNT-NO  TO LM-ACCOUNT-NO
           MOVE TR-SECURITY-ID TO LM-SECURITY-ID
           MOVE TR-TRADE-DATE  TO LM-ACQUIRED-DATE
           PERFORM 3100-NEXT-LOT-SEQ
           STRING 'L' TR-TRADE-DATE(3:6) 'AC' TR-ACCOUNT-NO(7:4)
                  WS-SEQ DELIMITED BY SIZE INTO LM-LOT-ID
           MOVE TR-TRADE-ID    TO LM-OPEN-TRADE-ID LM-LAST-TRADE-ID
           MOVE TR-TRADE-DATE  TO LM-HOLDING-START
           MOVE TR-FILLED-QTY  TO LM-QTY-OPEN LM-QTY-ORIG
           COMPUTE LM-BASIS-TOTAL = TR-NET-AMOUNT - TR-ACCRUED-INT
           COMPUTE LM-BASIS-PS ROUNDED = LM-BASIS-TOTAL / LM-QTY-ORIG
           MOVE 'C'            TO LM-COVERED
           MOVE 'TRADE'        TO LM-SOURCE
           MOVE 'OPEN'         TO LM-STATUS
           MOVE POS-LOT-REC TO LTF-REC
           WRITE LTF-REC
               INVALID KEY
                   MOVE 'POS-BR-010' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'DUPLICATE LOT KEY - LOT NOT OPENED'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-WRITE
           ADD TR-FILLED-QTY  TO PM-TD-QTY
           ADD LM-BASIS-TOTAL TO PM-TOTAL-BASIS
           ADD 1 TO PM-OPEN-LOT-CNT
           PERFORM 2950-WRITE-POSITION
           MOVE 'O'            TO TR-LOT-ACTION
           MOVE WS-METHOD      TO TR-LOT-METHOD
           MOVE LM-LOT-ID      TO TR-LOT-ID
           MOVE 0              TO TR-LOTS-RELIEVED
           MOVE LM-BASIS-TOTAL TO TR-COST-BASIS
           MOVE LM-BASIS-PS    TO TR-BASIS-PER-UNIT
           MOVE 'C'            TO TR-COVERED-IND
           MOVE PM-TD-QTY      TO TR-POS-QTY-AFTER
           MOVE 'LO' TO SP-NEW-STATUS
           PERFORM 6000-FINISH.
      *    LOT SEQUENCE: NEXT FREE NUMBER FOR ACCOUNT/SECURITY/DATE
       3100-NEXT-LOT-SEQ.
           MOVE 1 TO WS-SEQ
           MOVE LM-KEY TO LTF-KEY
           MOVE LOW-VALUES TO LTF-KEY(31:16)
           MOVE 'N' TO WS-LOT-END
           START LOT-FILE KEY IS NOT LESS THAN LTF-KEY
               INVALID KEY MOVE 'Y' TO WS-LOT-END
           END-START
           PERFORM UNTIL WS-LOT-END = 'Y'
               READ LOT-FILE NEXT RECORD
                   AT END MOVE 'Y' TO WS-LOT-END
               END-READ
               IF WS-LOT-END = 'N'
                   IF LTF-KEY(1:30) = LM-KEY(1:30)
                       ADD 1 TO WS-SEQ
                   ELSE
                       MOVE 'Y' TO WS-LOT-END
                   END-IF
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      *> RULE POS-BR-011 RELIEF ORDER: FIFO OLDEST, LIFO NEWEST, HIFO
      *> HIGHEST BASIS PER SHARE FIRST
      *> RULE POS-BR-012 NET PROCEEDS ALLOCATED BY QUANTITY, THE LAST
      *> LOT RELIEVED ABSORBS THE ROUNDING REMAINDER
      *> RULE POS-BR-013 LONG TERM WHEN SOLD AFTER THE 1-YEAR ANNIVERSARY
       4000-RELIEVE.
           PERFORM 4100-LOAD-LOTS
           PERFORM 4200-ORDER-LOTS
           MOVE 0 TO WS-REMAIN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LOT-CNT
               ADD WS-L-QTY(WS-I) TO WS-REMAIN
           END-PERFORM
      *> RULE POS-BR-001 A LONG SALE CANNOT EXCEED THE OPEN LOTS
           IF WS-REMAIN < TR-FILLED-QTY AND TR-SIDE NOT = 'SS'
               MOVE 'POS-BR-001' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'SELL EXCEEDS OPEN LOTS - NOT RELIEVED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE TR-FILLED-QTY TO WS-REMAIN
           MOVE TR-NET-AMOUNT TO WS-PROC-LEFT WS-PROC-TOTAL
           MOVE 0 TO WS-TOT-BASIS WS-TOT-ST WS-TOT-LT WS-SEQ
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-LOT-CNT OR WS-REMAIN = 0
               PERFORM 4300-RELIEVE-ONE
           END-PERFORM
           SUBTRACT TR-FILLED-QTY FROM PM-TD-QTY
           SUBTRACT WS-TOT-BASIS  FROM PM-TOTAL-BASIS
           PERFORM 2950-WRITE-POSITION
           MOVE 'R'          TO TR-LOT-ACTION
           MOVE WS-METHOD    TO TR-LOT-METHOD
           MOVE WS-SEQ       TO TR-LOTS-RELIEVED
           MOVE WS-TOT-BASIS TO TR-COST-BASIS
           COMPUTE TR-BASIS-PER-UNIT ROUNDED =
               WS-TOT-BASIS / TR-FILLED-QTY
           MOVE WS-TOT-ST    TO TR-RGL-ST
           MOVE WS-TOT-LT    TO TR-RGL-LT
           MOVE PM-TD-QTY    TO TR-POS-QTY-AFTER
           MOVE 'C'          TO TR-COVERED-IND
           MOVE 'LR' TO SP-NEW-STATUS
           PERFORM 6000-FINISH.
       4100-LOAD-LOTS.
           MOVE 0 TO WS-LOT-CNT
           MOVE SPACES TO LTF-KEY
           MOVE TR-ACCOUNT-NO  TO LTF-KEY(1:10)
           MOVE TR-SECURITY-ID TO LTF-KEY(11:12)
           MOVE LOW-VALUES TO LTF-KEY(23:24)
           MOVE 'N' TO WS-LOT-END
           START LOT-FILE KEY IS NOT LESS THAN LTF-KEY
               INVALID KEY MOVE 'Y' TO WS-LOT-END
           END-START
           PERFORM UNTIL WS-LOT-END = 'Y'
               READ LOT-FILE NEXT RECORD INTO POS-LOT-REC
                   AT END MOVE 'Y' TO WS-LOT-END
               END-READ
               IF WS-LOT-END = 'N'
                   IF LM-ACCOUNT-NO NOT = TR-ACCOUNT-NO OR
                      LM-SECURITY-ID NOT = TR-SECURITY-ID
                       MOVE 'Y' TO WS-LOT-END
                   ELSE
                       IF LM-OPEN AND LM-QTY-OPEN > 0
                          AND WS-LOT-CNT < 100
                           ADD 1 TO WS-LOT-CNT
                           MOVE LM-KEY TO WS-L-KEY(WS-LOT-CNT)
                           MOVE LM-ACQUIRED-DATE
                             TO WS-L-DATE(WS-LOT-CNT)
                           MOVE LM-BASIS-PS TO WS-L-BPS(WS-LOT-CNT)
                           MOVE LM-QTY-OPEN TO WS-L-QTY(WS-LOT-CNT)
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
      *    THE KEY ORDER IS ALREADY FIFO; LIFO/HIFO RE-ORDER (SMALL N)
       4200-ORDER-LOTS.
           IF WS-METHOD = 'FIFO'
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I >= WS-LOT-CNT
               PERFORM VARYING WS-J FROM WS-I BY 1
                       UNTIL WS-J > WS-LOT-CNT
                   MOVE 'N' TO WS-BETTER
                   IF WS-METHOD = 'LIFO' AND
                      WS-L-DATE(WS-J) > WS-L-DATE(WS-I)
                       MOVE 'Y' TO WS-BETTER
                   END-IF
                   IF WS-METHOD = 'HIFO' AND
                      WS-L-BPS(WS-J) > WS-L-BPS(WS-I)
                       MOVE 'Y' TO WS-BETTER
                   END-IF
                   IF WS-BETTER = 'Y'
                       MOVE WS-LOT(WS-I) TO WS-SWAP
                       MOVE WS-LOT(WS-J) TO WS-LOT(WS-I)
                       MOVE WS-SWAP      TO WS-LOT(WS-J)
                   END-IF
               END-PERFORM
           END-PERFORM.
       4300-RELIEVE-ONE.
           MOVE WS-L-KEY(WS-I) TO LTF-KEY
           READ LOT-FILE INTO POS-LOT-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF LM-QTY-OPEN > WS-REMAIN
               MOVE WS-REMAIN TO WS-TAKE
           ELSE
               MOVE LM-QTY-OPEN TO WS-TAKE
           END-IF
           IF WS-TAKE = LM-QTY-OPEN
               MOVE LM-BASIS-TOTAL TO WS-BASIS
           ELSE
               COMPUTE WS-BASIS ROUNDED =
                   LM-BASIS-TOTAL * WS-TAKE / LM-QTY-OPEN
           END-IF
           SUBTRACT WS-TAKE FROM WS-REMAIN
           IF WS-REMAIN = 0
               MOVE WS-PROC-LEFT TO WS-PROCEEDS
           ELSE
               COMPUTE WS-PROCEEDS ROUNDED =
                   WS-PROC-TOTAL * WS-TAKE / TR-FILLED-QTY
           END-IF
           SUBTRACT WS-PROCEEDS FROM WS-PROC-LEFT
           ADD 1 TO WS-SEQ
           INITIALIZE POS-RELIEF-REC
           MOVE TR-TRADE-ID TO RL-SELL-TRADE-ID
           MOVE WS-SEQ      TO RL-SEQ
           MOVE LM-KEY      TO RL-LOT-KEY
           MOVE WS-TAKE     TO RL-QTY
           MOVE WS-BASIS    TO RL-BASIS
           MOVE WS-PROCEEDS TO RL-PROCEEDS
           MOVE WS-METHOD   TO RL-METHOD
           MOVE 'A'         TO RL-STATUS
           MOVE RX-BUS-DATE TO RL-BUS-DATE
           MOVE LM-ACQUIRED-DATE TO WS-ANNIV
           ADD 1 TO WS-AN-YYYY
           IF TR-TRADE-DATE > WS-ANNIV
               MOVE 'L' TO RL-TERM
               COMPUTE RL-GAIN-LT = WS-PROCEEDS - WS-BASIS
               ADD RL-GAIN-LT TO WS-TOT-LT
           ELSE
               MOVE 'S' TO RL-TERM
               COMPUTE RL-GAIN-ST = WS-PROCEEDS - WS-BASIS
               ADD RL-GAIN-ST TO WS-TOT-ST
           END-IF
           MOVE POS-RELIEF-REC TO RLF-REC
           WRITE RLF-REC
               INVALID KEY REWRITE RLF-REC
           END-WRITE
           ADD WS-BASIS TO WS-TOT-BASIS
           SUBTRACT WS-TAKE  FROM LM-QTY-OPEN
           SUBTRACT WS-BASIS FROM LM-BASIS-TOTAL
           MOVE TR-TRADE-ID TO LM-LAST-TRADE-ID
           IF LM-QTY-OPEN = 0
               MOVE 'CLOSED' TO LM-STATUS
               MOVE TR-TRADE-DATE TO LM-CLOSE-DATE
               SUBTRACT 1 FROM PM-OPEN-LOT-CNT
           END-IF
           MOVE POS-LOT-REC TO LTF-REC
           REWRITE LTF-REC
           DISPLAY 'POSB1200 ' TR-TRADE-ID ' RELIEVE ' LM-LOT-ID
                   ' QTY ' WS-TAKE ' BASIS ' WS-BASIS
                   ' PROCEEDS ' WS-PROCEEDS ' ' RL-TERM.
      *----------------------------------------------------------------*
      *> RULE CTR-BR-021 A CANCEL UNDOES THE ORIGINAL'S POSITION EFFECT:
      *> RELIEVED LOTS ARE REINSTATED (LI) AND THE GAIN REVERSED; A
      *> CANCELLED BUY CLOSES THE LOT IT OPENED
       5000-CANCEL.
           MOVE WC-TRADE-RECORD TO WS-SAVE-TRADE
           MOVE TR-ORIG-TRADE-ID TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY
                   MOVE WS-SAVE-TRADE TO WC-TRADE-RECORD
                   MOVE 'CTR-BR-021' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'CANCEL WITHOUT ITS ORIGINAL TRADE'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   PERFORM 5900-REPOSITION
                   EXIT PARAGRAPH
           END-READ
           MOVE TR-LOT-ACTION TO WS-SWAP(1:1)
           MOVE TR-RGL-ST     TO WS-TOT-ST
           MOVE TR-RGL-LT     TO WS-TOT-LT
           MOVE TR-COST-BASIS TO WS-TOT-BASIS
           MOVE TR-LOT-ID     TO WS-SWAP(2:16)
           MOVE WS-SAVE-TRADE TO WC-TRADE-RECORD
           EVALUATE WS-SWAP(1:1)
               WHEN 'R'
                   PERFORM 5100-REINSTATE
                   ADD TR-FILLED-QTY TO PM-TD-QTY
                   ADD WS-TOT-BASIS  TO PM-TOTAL-BASIS
                   MOVE 'I' TO TR-LOT-ACTION
                   COMPUTE TR-RGL-ST = 0 - WS-TOT-ST
                   COMPUTE TR-RGL-LT = 0 - WS-TOT-LT
                   MOVE 'LI' TO SP-NEW-STATUS
               WHEN 'O'
                   PERFORM 5200-CLOSE-BUY-LOT
                   SUBTRACT TR-FILLED-QTY FROM PM-TD-QTY
                   SUBTRACT WS-TOT-BASIS  FROM PM-TOTAL-BASIS
                   MOVE 'R' TO TR-LOT-ACTION
                   MOVE 'LR' TO SP-NEW-STATUS
               WHEN OTHER
      *            ORIGINAL NEVER REACHED POSITIONS: NOTHING TO UNDO
                   MOVE 'I' TO TR-LOT-ACTION
                   MOVE 'LI' TO SP-NEW-STATUS
           END-EVALUATE
           MOVE WS-TOT-BASIS TO TR-COST-BASIS
           PERFORM 2950-WRITE-POSITION
           MOVE PM-TD-QTY TO TR-POS-QTY-AFTER
           PERFORM 6000-FINISH
           PERFORM 5900-REPOSITION.
       5100-REINSTATE.
           MOVE 0 TO WS-SEQ
           MOVE SPACES TO RLF-KEY
           MOVE TR-ORIG-TRADE-ID TO RLF-KEY(1:20)
           MOVE '000' TO RLF-KEY(21:3)
           MOVE 'N' TO WS-LOT-END
           START RELIEF-FILE KEY IS NOT LESS THAN RLF-KEY
               INVALID KEY MOVE 'Y' TO WS-LOT-END
           END-START
           PERFORM UNTIL WS-LOT-END = 'Y'
               READ RELIEF-FILE NEXT RECORD INTO POS-RELIEF-REC
                   AT END MOVE 'Y' TO WS-LOT-END
               END-READ
               IF WS-LOT-END = 'N'
                   IF RL-SELL-TRADE-ID NOT = TR-ORIG-TRADE-ID
                       MOVE 'Y' TO WS-LOT-END
                   ELSE
                       IF RL-ACTIVE
                           PERFORM 5150-REINSTATE-ONE
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           MOVE WS-SEQ TO TR-LOTS-RELIEVED.
       5150-REINSTATE-ONE.
           MOVE RL-LOT-KEY TO LTF-KEY
           READ LOT-FILE INTO POS-LOT-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF LM-CLOSED
               ADD 1 TO PM-OPEN-LOT-CNT
           END-IF
           ADD RL-QTY   TO LM-QTY-OPEN
           ADD RL-BASIS TO LM-BASIS-TOTAL
           MOVE 'OPEN' TO LM-STATUS
           MOVE 0 TO LM-CLOSE-DATE
           MOVE TR-TRADE-ID TO LM-LAST-TRADE-ID
           MOVE POS-LOT-REC TO LTF-REC
           REWRITE LTF-REC
           MOVE 'R' TO RL-STATUS
           MOVE POS-RELIEF-REC TO RLF-REC
           REWRITE RLF-REC
           ADD 1 TO WS-SEQ
           DISPLAY 'POSB1200 ' TR-TRADE-ID ' REINSTATE ' LM-LOT-ID
                   ' QTY ' RL-QTY ' BASIS ' RL-BASIS.
       5200-CLOSE-BUY-LOT.
           MOVE SPACES TO LTF-KEY
           MOVE TR-ACCOUNT-NO  TO LTF-KEY(1:10)
           MOVE TR-SECURITY-ID TO LTF-KEY(11:12)
           MOVE LOW-VALUES TO LTF-KEY(23:24)
           MOVE 'N' TO WS-LOT-END
           START LOT-FILE KEY IS NOT LESS THAN LTF-KEY
               INVALID KEY MOVE 'Y' TO WS-LOT-END
           END-START
           PERFORM UNTIL WS-LOT-END = 'Y'
               READ LOT-FILE NEXT RECORD INTO POS-LOT-REC
                   AT END MOVE 'Y' TO WS-LOT-END
               END-READ
               IF WS-LOT-END = 'N'
                   IF LM-ACCOUNT-NO NOT = TR-ACCOUNT-NO
                       MOVE 'Y' TO WS-LOT-END
                   ELSE
                       IF LM-LOT-ID = WS-SWAP(2:16)
                           MOVE 0 TO LM-QTY-OPEN
                           MOVE 'CLOSED' TO LM-STATUS
                           MOVE RX-BUS-DATE TO LM-CLOSE-DATE
                           MOVE TR-TRADE-ID TO LM-LAST-TRADE-ID
                           MOVE POS-LOT-REC TO LTF-REC
                           REWRITE LTF-REC
                           SUBTRACT 1 FROM PM-OPEN-LOT-CNT
                           MOVE 'Y' TO WS-LOT-END
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
      *    THE RANDOM READ OF THE ORIGINAL MOVED THE TRDMAST POSITION
       5900-REPOSITION.
           MOVE TR-TRADE-ID TO TMF-KEY
           START TRDMAST-FILE KEY IS GREATER THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START.
      *----------------------------------------------------------------*
       6000-FINISH.
           MOVE 'POS' TO SP-STAGE
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-COST-BASIS TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'POSITION UPDATE REJECTED BY STATE TABLE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           MOVE TR-TRADE-ID TO TMF-KEY
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           WRITE LOTACT-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT WS-LA-CNT
           ADD TR-COST-BASIS TO WS-LA-HASH
           DISPLAY 'POSB1200 ' TR-TRADE-ID ' ' TR-LOT-ACTION ' '
                   TR-LOT-ID ' BASIS ' TR-COST-BASIS ' ST ' TR-RGL-ST
                   ' LT ' TR-RGL-LT.
       8100-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'LOTACT'      TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO LOTACT-REC
           WRITE LOTACT-REC.
       8200-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE WS-LA-CNT     TO FH-CTL-COUNT
           MOVE WS-LA-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO LOTACT-REC
           WRITE LOTACT-REC
           MOVE WS-LA-CNT  TO WS-CTL-COUNT
           MOVE WS-LA-HASH TO WS-CTL-AMOUNT.
       COPY WCPSTD.
