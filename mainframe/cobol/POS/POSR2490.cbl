      *================================================================*
      * POSR2490 - LOT RELIEF METHOD COMPARISON (TAX WHAT-IF)          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPOSWHIF STEP PW010, POS-EOD AFTER JPOSTDUP. READ ONLY.     *
      * FOR EVERY SELL RELIEVED TODAY (ACTIVE RELIEF ROWS, THIS BUSINESS*
      * DATE) THE LOTS ARE REBUILT AS THEY STOOD BEFORE THE SALE (OPEN  *
      * QUANTITY + WHAT THIS SALE RELIEVED) AND THE SALE IS RE-RUN UNDER*
      * FIFO, LIFO AND HIFO WITH THE SAME ROUNDING AS POSB1200. ONE     *
      * REPORT BLOCK PER SALE: BASIS, ST GAIN, LT GAIN, TOTAL PER METHOD*
      * AND THE METHOD ACTUALLY USED. NOTHING IS UPDATED.               *
      * RULES : POS-BR-011, POS-BR-012, POS-BR-013 (POS-EX-3, GS-18)    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. POSR2490.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT RELIEF-FILE  ASSIGN TO RELIEF
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS RLF-KEY FILE STATUS IS WS-FS-RL.
           SELECT LOT-FILE     ASSIGN TO LOTMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS LTF-KEY FILE STATUS IS WS-FS-LT.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT RPT-FILE     ASSIGN TO WHIFRPT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  RELIEF-FILE.
       01  RLF-REC.
           05  RLF-KEY                  PIC X(23).
           05  FILLER                   PIC X(177).
       FD  LOT-FILE.
       01  LTF-REC.
           05  LTF-KEY                  PIC X(46).
           05  FILLER                   PIC X(204).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-RL                     PIC X(2).
       01  WS-FS-LT                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-LOT-END                   PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-M                         PIC S9(4) COMP.
       01  WS-BETTER                    PIC X(1).
       01  WS-METHOD                    PIC X(4).
       01  WS-USED                      PIC X(4).
       01  WS-CUR-TRADE                 PIC X(20) VALUE SPACES.
       01  WS-REMAIN                    PIC S9(13)V9(4) COMP-3.
       01  WS-TAKE                      PIC S9(13)V9(4) COMP-3.
       01  WS-BASIS                     PIC S9(13)V99 COMP-3.
       01  WS-PROCEEDS                  PIC S9(13)V99 COMP-3.
       01  WS-PROC-LEFT                 PIC S9(13)V99 COMP-3.
       01  WS-TOT-BASIS                 PIC S9(13)V99 COMP-3.
       01  WS-TOT-ST                    PIC S9(13)V99 COMP-3.
       01  WS-TOT-LT                    PIC S9(13)V99 COMP-3.
       01  WS-TOTAL                     PIC S9(13)V99 COMP-3.
       01  WS-ANNIV                     PIC 9(8).
       01  WS-ANNIV-R REDEFINES WS-ANNIV.
           05  WS-AN-YYYY               PIC 9(4).
           05  WS-AN-MMDD               PIC 9(4).
      *    THIS SALE'S RELIEF ROWS (LOT KEY -> QTY / BASIS GIVEN BACK)
       01  WS-RV-CNT                    PIC S9(4) COMP VALUE 0.
       01  WS-RV-TAB.
           05  WS-RV OCCURS 100.
               10  WS-RV-KEY            PIC X(46).
               10  WS-RV-QTY            PIC S9(13)V9(4) COMP-3.
               10  WS-RV-BASIS          PIC S9(13)V99 COMP-3.
      *    LOTS BEFORE THE SALE, IN THE ORDER OF THE METHOD BEING RUN
       01  WS-LOT-CNT                   PIC S9(4) COMP VALUE 0.
       01  WS-LOTS.
           05  WS-LOT OCCURS 100.
               10  WS-L-DATE            PIC 9(8).
               10  WS-L-BPS             PIC S9(9)V9(6) COMP-3.
               10  WS-L-QTY             PIC S9(13)V9(4) COMP-3.
               10  WS-L-BASIS           PIC S9(13)V99 COMP-3.
       01  WS-BASE-LOTS                 PIC X(3600).
       01  WS-SWAP                      PIC X(36).
       01  WS-METHODS                   PIC X(12) VALUE 'FIFOLIFOHIFO'.
       01  D1.
           05  D1-CC                    PIC X(1).
           05  D1-TRADE                 PIC X(21).
           05  D1-METHOD                PIC X(6).
           05  D1-BASIS                 PIC Z,ZZZ,ZZZ,ZZ9.99-.
           05  D1-ST                    PIC Z,ZZZ,ZZZ,ZZ9.99-.
           05  D1-LT                    PIC Z,ZZZ,ZZZ,ZZ9.99-.
           05  D1-TOTAL                 PIC Z,ZZZ,ZZZ,ZZ9.99-.
           05  D1-USED                  PIC X(8).
           05  FILLER                   PIC X(29).
       01  WS-E-BASIS                   PIC -(10)9.99.
       01  WS-E-ST                      PIC -(10)9.99.
       01  WS-E-LT                      PIC -(10)9.99.
       01  WS-E-TOT                     PIC -(10)9.99.
       COPY POSCRELF.
       COPY POSCLOTM.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'POSR2490' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT RELIEF-FILE LOT-FILE TRDMAST-FILE
           OPEN OUTPUT RPT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-RL NOT = '00' OR WS-FS-LT NOT = '00'
              OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RELIEF/LOTMAST/TRDMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE SPACES TO D1
           MOVE '1' TO D1-CC
           MOVE 'POSR2490 LOT RELIEF' TO D1-TRADE
           MOVE 'WHAT-IF' TO D1-METHOD
           WRITE RPT-REC FROM D1
           MOVE LOW-VALUES TO RLF-KEY
           START RELIEF-FILE KEY IS NOT LESS THAN RLF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL END-OF-INPUT
               READ RELIEF-FILE NEXT RECORD INTO POS-RELIEF-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF NOT END-OF-INPUT
                   ADD 1 TO WS-READ-CNT
                   IF RL-SELL-TRADE-ID NOT = WS-CUR-TRADE
                       PERFORM 2000-COMPARE
                       MOVE RL-SELL-TRADE-ID TO WS-CUR-TRADE
                       MOVE 0 TO WS-RV-CNT
                   END-IF
                   IF RL-ACTIVE AND RL-BUS-DATE = RX-BUS-DATE
                      AND WS-RV-CNT < 100
                       ADD 1 TO WS-RV-CNT
                       MOVE RL-LOT-KEY  TO WS-RV-KEY(WS-RV-CNT)
                       MOVE RL-QTY      TO WS-RV-QTY(WS-RV-CNT)
                       MOVE RL-BASIS    TO WS-RV-BASIS(WS-RV-CNT)
                       MOVE RL-METHOD   TO WS-USED
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 2000-COMPARE
           CLOSE RELIEF-FILE LOT-FILE TRDMAST-FILE RPT-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-COMPARE.
           IF WS-CUR-TRADE = SPACES OR WS-RV-CNT = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WS-CUR-TRADE TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY EXIT PARAGRAPH
           END-READ
           PERFORM 2100-REBUILD-LOTS
           MOVE WS-LOTS TO WS-BASE-LOTS
           PERFORM VARYING WS-M FROM 1 BY 1 UNTIL WS-M > 3
               MOVE WS-METHODS((WS-M - 1) * 4 + 1:4) TO WS-METHOD
               MOVE WS-BASE-LOTS TO WS-LOTS
               PERFORM 2200-ORDER-LOTS
               PERFORM 2300-RUN-METHOD
               PERFORM 2400-PRINT
           END-PERFORM
           ADD 1 TO WS-WRITE-CNT.
      *    LOTS BEFORE THE SALE = OPEN QTY/BASIS + THIS SALE'S RELIEF
       2100-REBUILD-LOTS.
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
                       PERFORM 2110-ADD-LOT
                   END-IF
               END-IF
           END-PERFORM.
       2110-ADD-LOT.
           IF NOT LM-OPEN
               MOVE 0 TO LM-QTY-OPEN LM-BASIS-TOTAL
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-RV-CNT
               IF WS-RV-KEY(WS-J) = LM-KEY
                   ADD WS-RV-QTY(WS-J)   TO LM-QTY-OPEN
                   ADD WS-RV-BASIS(WS-J) TO LM-BASIS-TOTAL
               END-IF
           END-PERFORM
           IF LM-QTY-OPEN > 0 AND WS-LOT-CNT < 100
               ADD 1 TO WS-LOT-CNT
               MOVE LM-ACQUIRED-DATE TO WS-L-DATE(WS-LOT-CNT)
               MOVE LM-BASIS-PS      TO WS-L-BPS(WS-LOT-CNT)
               MOVE LM-QTY-OPEN      TO WS-L-QTY(WS-LOT-CNT)
               MOVE LM-BASIS-TOTAL   TO WS-L-BASIS(WS-LOT-CNT)
           END-IF.
      *> RULE POS-BR-011 FIFO OLDEST, LIFO NEWEST, HIFO HIGHEST BASIS
      *> PER SHARE (TIES KEEP THE OLDER LOT FIRST)
       2200-ORDER-LOTS.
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
      *> RULE POS-BR-012 PROCEEDS BY QUANTITY, LAST LOT TAKES REMAINDER
      *> RULE POS-BR-013 LONG TERM WHEN SOLD AFTER THE 1-YEAR ANNIVERSARY
       2300-RUN-METHOD.
           MOVE TR-FILLED-QTY TO WS-REMAIN
           MOVE TR-NET-AMOUNT TO WS-PROC-LEFT
           MOVE 0 TO WS-TOT-BASIS WS-TOT-ST WS-TOT-LT
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-LOT-CNT OR WS-REMAIN = 0
               IF WS-L-QTY(WS-I) > WS-REMAIN
                   MOVE WS-REMAIN TO WS-TAKE
                   COMPUTE WS-BASIS ROUNDED =
                       WS-L-BASIS(WS-I) * WS-TAKE / WS-L-QTY(WS-I)
               ELSE
                   MOVE WS-L-QTY(WS-I) TO WS-TAKE
                   MOVE WS-L-BASIS(WS-I) TO WS-BASIS
               END-IF
               SUBTRACT WS-TAKE FROM WS-REMAIN
               IF WS-REMAIN = 0
                   MOVE WS-PROC-LEFT TO WS-PROCEEDS
               ELSE
                   COMPUTE WS-PROCEEDS ROUNDED =
                       TR-NET-AMOUNT * WS-TAKE / TR-FILLED-QTY
               END-IF
               SUBTRACT WS-PROCEEDS FROM WS-PROC-LEFT
               ADD WS-BASIS TO WS-TOT-BASIS
               MOVE WS-L-DATE(WS-I) TO WS-ANNIV
               ADD 1 TO WS-AN-YYYY
               IF TR-TRADE-DATE > WS-ANNIV
                   COMPUTE WS-TOT-LT = WS-TOT-LT + WS-PROCEEDS
                                     - WS-BASIS
               ELSE
                   COMPUTE WS-TOT-ST = WS-TOT-ST + WS-PROCEEDS
                                     - WS-BASIS
               END-IF
           END-PERFORM
           COMPUTE WS-TOTAL = WS-TOT-ST + WS-TOT-LT.
       2400-PRINT.
           MOVE SPACES TO D1
           MOVE ' ' TO D1-CC
           MOVE WS-CUR-TRADE TO D1-TRADE
           MOVE WS-METHOD TO D1-METHOD
           MOVE WS-TOT-BASIS TO D1-BASIS
           MOVE WS-TOT-ST TO D1-ST
           MOVE WS-TOT-LT TO D1-LT
           MOVE WS-TOTAL TO D1-TOTAL
           IF WS-METHOD = WS-USED
               MOVE ' <USED' TO D1-USED
           END-IF
           WRITE RPT-REC FROM D1
           MOVE WS-TOT-BASIS TO WS-E-BASIS
           MOVE WS-TOT-ST TO WS-E-ST
           MOVE WS-TOT-LT TO WS-E-LT
           MOVE WS-TOTAL TO WS-E-TOT
           DISPLAY 'POSR2490 ' WS-CUR-TRADE ' ' WS-METHOD
                   ' BASIS ' WS-E-BASIS ' ST ' WS-E-ST
                   ' LT ' WS-E-LT ' TOTAL ' WS-E-TOT.
       COPY WCPSTD.
