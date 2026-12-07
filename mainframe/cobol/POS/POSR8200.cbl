      *================================================================*
      * POSR8200 - DAILY POSITION / TAX-LOT DECISION REPORT            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPOSRDEC STEP PD020 (AFTER SORT WCSRDECN):                 *
      *   1 LOT RELIEF DECISIONS MADE TODAY (RELIEF ROWS OF THE        *
      *     BUSINESS DATE): WHICH LOT EACH SALE RELIEVED UNDER THE     *
      *     ACCOUNT METHOD (POS-BR-011 FIFO / LIFO / HIFO), QUANTITY,  *
      *     BASIS, ALLOCATED PROCEEDS (POS-BR-012), GAIN AND TERM      *
      *     (POS-BR-013), ACTIVE OR REVERSED;                          *
      *   2 CANCELS UNDONE TODAY (TRDMAST STAMP POS LI, CTR-BR-021):   *
      *     SALE UNDONE - LOTS REINSTATED / BUY UNDONE - LOT CLOSED;   *
      *   3 POSITION BREAKS (POSMAST): SHORT QUANTITY, NEGATIVE TRADE- *
      *     DATE QUANTITY, QUANTITY WITHOUT OPEN LOTS OR LOTS WITHOUT  *
      *     QUANTITY (POS-BR-001 / POS-BR-020);                        *
      *   4 EVERY POS REJECT OF THE DAY;  5 DECISION SUMMARY.          *
      * IN : RELIEF, TRDMAST, POSMAST (KSDS), DECIN (SORTED REJECTS)   *
      * OUT: RPTOUT -> WCL.POS.JPOSRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : POS-BR-001, POS-BR-011..013, POS-BR-020, CTR-BR-021,   *
      *         WC-NFR-004                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. POSR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT RELIEF-FILE  ASSIGN TO RELIEF
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS RLF-KEY FILE STATUS IS WS-FS-RL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PSF-KEY FILE STATUS IS WS-FS-PS.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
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
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  POS-FILE.
       01  PSF-REC.
           05  PSF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  DECIN-FILE RECORDING MODE F.
       01  DECIN-REC                    PIC X(400).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCRPTRJW.
       COPY POSCRELF.
       COPY POSCPOSM.
       01  WS-FS-RL                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-PS                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-HIT                       PIC X(1).
       01  WS-BREAK                     PIC X(34).
       01  WS-DECISION                  PIC X(30).
       01  WS-GAIN                      PIC S9(13)V99 COMP-3.
       01  WS-E-QTY                     PIC Z,ZZZ,ZZ9.99.
       01  WS-E-TDQ                     PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-BASIS                   PIC --,---,--9.99.
       01  WS-E-PROC                    PIC --,---,--9.99.
       01  WS-E-GAIN                    PIC ---,--9.99.
       01  WS-E-LOTS                    PIC ZZZZ9.
       01  WS-CNT.
           05  WS-RL-CNT                PIC 9(7) VALUE 0.
           05  WS-RL-REV                PIC 9(7) VALUE 0.
           05  WS-RL-ST                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-RL-LT                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-RL-WASH               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-M-FIFO                PIC 9(7) VALUE 0.
           05  WS-M-LIFO                PIC 9(7) VALUE 0.
           05  WS-M-HIFO                PIC 9(7) VALUE 0.
           05  WS-CX-CNT                PIC 9(7) VALUE 0.
           05  WS-BRK-CNT               PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'POSR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT RELIEF-FILE TRDMAST-FILE POS-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-RL NOT = '00' OR WS-FS-TM NOT = '00'
              OR WS-FS-PS NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RELIEF / TRDMAST / POSMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'POS' TO RP-APP
           MOVE 'DAILY POSITION / TAX-LOT DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-RELIEF
           PERFORM 2000-CANCELS
           PERFORM 2500-BREAKS
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE RELIEF-FILE TRDMAST-FILE POS-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE POS-BR-011..013 THE LOT CHOSEN, PROCEEDS, GAIN AND TERM
       1000-RELIEF.
           MOVE 'LOT RELIEF DECISIONS MADE TODAY (RELIEF)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SELL TRADE ID        SQ SECURITY     LOT ID       '
                  '    ACQUIRED          QTY         BASIS      PROCE'
                  'EDS       GAIN T MTHD S'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ RELIEF-FILE INTO POS-RELIEF-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND RL-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1100-RELIEF-LINE
               END-IF
           END-PERFORM
           IF WS-RL-CNT = 0
               MOVE '   NONE - NO LOTS RELIEVED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-RELIEF-LINE.
           ADD 1 TO WS-RL-CNT
           IF RL-REVERSED
               ADD 1 TO WS-RL-REV
           ELSE
               ADD RL-GAIN-ST TO WS-RL-ST
               ADD RL-GAIN-LT TO WS-RL-LT
               ADD RL-WASH-DISALLOWED TO WS-RL-WASH
           END-IF
           EVALUATE RL-METHOD
               WHEN 'FIFO' ADD 1 TO WS-M-FIFO
               WHEN 'LIFO' ADD 1 TO WS-M-LIFO
               WHEN 'HIFO' ADD 1 TO WS-M-HIFO
           END-EVALUATE
           COMPUTE WS-GAIN = RL-GAIN-ST + RL-GAIN-LT
           MOVE RL-QTY TO WS-E-QTY
           MOVE RL-BASIS TO WS-E-BASIS
           MOVE RL-PROCEEDS TO WS-E-PROC
           MOVE WS-GAIN TO WS-E-GAIN
      *>   RL-LOT-KEY = ACCOUNT(10) SECURITY(12) ACQUIRED(8) LOT(16)
           STRING RL-SELL-TRADE-ID ' ' RL-SEQ(2:2) ' '
                  RL-LOT-KEY(11:12) ' ' RL-LOT-KEY(31:16) ' '
                  RL-LOT-KEY(23:8) ' ' WS-E-QTY ' ' WS-E-BASIS ' '
                  WS-E-PROC ' ' WS-E-GAIN ' ' RL-TERM ' ' RL-METHOD
                  ' ' RL-STATUS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF RL-WASH-DISALLOWED NOT = 0
               MOVE RL-WASH-DISALLOWED TO RP-E-AMT
               STRING '   WASH SALE - LOSS DISALLOWED ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE CTR-BR-021 A CANCEL RECORD UNDOES THE ORIGINAL'S LOTS
       2000-CANCELS.
           MOVE 'CANCELS UNDONE TODAY (TRDMAST STAMP POS LI)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'CANCEL TRADE ID      ORIGINAL TRADE ID    ACCOUNT '
                  '   SD SYMBOL            QTY  GAIN REVERSED DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND TR-REVERSAL-IND = 'C'
                   MOVE 'N' TO WS-HIT
                   PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
                       IF TR-AUD-STAGE(WS-I) = 'POS'
                          AND TR-AUD-STATUS(WS-I) = 'LI'
                          AND TR-AUD-BUS-DATE(WS-I) = RX-BUS-DATE
                           MOVE 'Y' TO WS-HIT
                       END-IF
                   END-PERFORM
                   IF WS-HIT = 'Y'
                       PERFORM 2100-CANCEL-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-CX-CNT = 0
               MOVE '   NONE - NO CANCELS UNDONE TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-CANCEL-LINE.
           ADD 1 TO WS-CX-CNT
           IF TR-SIDE(1:1) = 'B'
               MOVE 'BUY UNDONE - LOT CLOSED' TO WS-DECISION
           ELSE
               MOVE 'SALE UNDONE - LOTS REINSTATED' TO WS-DECISION
           END-IF
           COMPUTE WS-GAIN = TR-RGL-ST + TR-RGL-LT
           MOVE TR-FILLED-QTY TO WS-E-QTY
           MOVE WS-GAIN TO WS-E-GAIN
           STRING TR-TRADE-ID ' ' TR-ORIG-TRADE-ID ' ' TR-ACCOUNT-NO
                  ' ' TR-SIDE ' ' TR-SYMBOL(1:8) ' ' WS-E-QTY ' '
                  WS-E-GAIN '    ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE POS-BR-001 / POS-BR-020 QUANTITY AND LOTS AGREE, NO SHORT
       2500-BREAKS.
           MOVE 'POSITION BREAKS (POSMAST)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    SECURITY        TRADE-DATE QTY  SHORT QTY'
                  '  LOTS BREAK'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ POS-FILE INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   MOVE SPACES TO WS-BREAK
                   EVALUATE TRUE
                       WHEN PM-SHORT-QTY NOT = 0
                           MOVE 'SHORT POSITION' TO WS-BREAK
                       WHEN PM-TD-QTY < 0
                           MOVE 'NEGATIVE QUANTITY' TO WS-BREAK
                       WHEN PM-TD-QTY > 0 AND PM-OPEN-LOT-CNT = 0
                           MOVE 'QUANTITY WITHOUT OPEN LOTS'
                             TO WS-BREAK
                       WHEN PM-TD-QTY = 0 AND PM-OPEN-LOT-CNT > 0
                           MOVE 'OPEN LOTS ON A FLAT POSITION'
                             TO WS-BREAK
                   END-EVALUATE
                   IF WS-BREAK NOT = SPACES
                       ADD 1 TO WS-BRK-CNT
                       MOVE PM-TD-QTY TO WS-E-TDQ
                       MOVE PM-SHORT-QTY TO WS-E-QTY
                       MOVE PM-OPEN-LOT-CNT TO WS-E-LOTS
                       STRING PM-ACCOUNT-NO ' ' PM-SECURITY-ID ' '
                              WS-E-TDQ ' ' WS-E-QTY ' ' WS-E-LOTS ' '
                              WS-BREAK
                              DELIMITED BY SIZE INTO RP-TEXT
                       PERFORM 8020-RPT-DETAIL
                   END-IF
               END-IF
           END-PERFORM
           IF WS-BRK-CNT = 0
               MOVE '   NONE - EVERY POSITION AGREES WITH ITS LOTS'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-RL-CNT TO RP-E-CNT
           STRING 'LOT RELIEFS TODAY                ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-M-FIFO TO RP-E-CNT
           STRING '  FIFO                           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-M-LIFO TO RP-E-CNT
           STRING '  LIFO                           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-M-HIFO TO RP-E-CNT
           STRING '  HIFO                           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-RL-REV TO RP-E-CNT
           STRING '  REVERSED SINCE                 ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-RL-ST TO RP-E-AMT
           STRING 'GAIN SHORT TERM (ACTIVE)         ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-RL-LT TO RP-E-AMT
           STRING 'GAIN LONG TERM (ACTIVE)          ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-RL-WASH TO RP-E-AMT
           STRING 'WASH SALE DISALLOWED             ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CX-CNT TO RP-E-CNT
           STRING 'CANCELS UNDONE                   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-BRK-CNT TO RP-E-CNT
           STRING 'POSITION BREAKS                  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'POS REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-RL-CNT + WS-CX-CNT + WS-BRK-CNT
                                + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
