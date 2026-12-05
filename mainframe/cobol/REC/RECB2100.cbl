      *================================================================*
      * RECB2100 - TRADE VS STREET RECON EXTRACT (RECON TRDSTRT)       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRECTRDS STEP RT010 (T 20:05 ET, AFTER JSTLCNSP). BUILDS   *
      * THE TWO SIDES OF THE TRADE VS STREET RECON FOR RECB1100:       *
      *  SIDE A  TODAY'S STREET-SIDE CLIENT/HOUSE/ERROR TRADES (CNS,   *
      *          DVP, FED) FROM TRDMAST, ONE ITEM PER TRADE.           *
      *  SIDE B  THE STREET: CNS NET OBLIGATIONS PROJECTED TODAY       *
      *          (CNSPROJ, STL_CNS_POSITION, REC-BR-021) AND, FOR      *
      *          TRADE-FOR-TRADE DVP/FED, THE AFFIRMED INSTRUCTION     *
      *          ISSUED TODAY (INSTR(0) FROM JSTLINST; THE SIMULATED   *
      *          DTC/FED AFFIRMATION - THERE IS NO DTC FEED LOCALLY).  *
      * QTY IS SIGNED (+ RECEIVE / - DELIVER); AMOUNT IS THE STREET    *
      * MONEY FLOW AT CONTRACT VALUE (- PAY / + RECEIVE) SO CNS NET    *
      * MONEY (SELL - BUY) AND THE SUM OF TRADE ITEMS AGREE.           *
      * KEYS: RECU1110 TYPE TS; SECONDARY KEY = SECURITY + SETTLE DATE.*
      * I-O: READ TRDMAST, CNSPROJ, INSTR  WRITE RECITEMS(+1)          *
      * RULES : REC-BR-011, REC-BR-021, STL-BR-020                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT CNSP-FILE    ASSIGN TO CNSPROJ
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CPF-KEY FILE STATUS IS WS-FS-CP.
           SELECT OPTIONAL INSTR-FILE ASSIGN TO INSTR
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-IN.
           SELECT ITEM-FILE    ASSIGN TO RECITEMS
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
       FD  CNSP-FILE.
       01  CPF-REC.
           05  CPF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  INSTR-FILE RECORDING MODE F.
       01  INSTR-REC                    PIC X(3000).
       FD  ITEM-FILE RECORDING MODE F.
       01  ITEM-OUT                     PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-CP                     PIC X(2).
       01  WS-FS-IN                     PIC X(2).
       01  WS-A-CNT                     PIC 9(7) VALUE 0.
       01  WS-B-CNT                     PIC 9(7) VALUE 0.
       01  WS-RECON                     PIC X(8) VALUE 'TRDSTRT'.
       COPY RECCITEM.
       COPY RECCKEYL.
       COPY STLCCNSP.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RECB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           IF RX-PARM NOT = SPACES
               MOVE RX-PARM(1:8) TO WS-RECON
           END-IF
           OPEN INPUT TRDMAST-FILE CNSP-FILE INSTR-FILE
           OPEN OUTPUT ITEM-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-CP NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST OR CNSPROJ'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-TRADE-SIDE
           PERFORM 2000-CNS-SIDE
           PERFORM 3000-DVP-SIDE
           DISPLAY 'RECB2100 ' WS-RECON ' SIDE A ITEMS ' WS-A-CNT
                   ' SIDE B ITEMS ' WS-B-CNT
           COMPUTE WS-CTL-COUNT = WS-A-CNT + WS-B-CNT
           CLOSE TRDMAST-FILE CNSP-FILE INSTR-FILE ITEM-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-TRADE-SIDE.
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF = 'N'
                   ADD 1 TO WS-READ-CNT
                   IF TR-TRADE-DATE = RX-BUS-DATE
                      AND TR-STL-INSTR-ID NOT = SPACES
                      AND TR-REVERSAL-IND NOT = 'C'
                      AND TR-CURR-STATUS NOT = 'CX'
                      AND TR-CURR-STATUS NOT = 'FL'
                      AND TR-FILLED-QTY NOT = 0
                       PERFORM 1100-TRADE-ITEM
                   END-IF
               END-IF
           END-PERFORM.
       1100-TRADE-ITEM.
           INITIALIZE REC-ITEM-REC
           MOVE WS-RECON TO RI-RECON-ID
           MOVE 'A' TO RI-SIDE
           MOVE TR-TRADE-ID TO RI-ITEM-ID
           PERFORM 8000-TRADE-KEY
           MOVE TR-STL-INSTR-ID TO RI-REF
           MOVE 'TRDMAST' TO RI-SOURCE
           WRITE ITEM-OUT FROM REC-ITEM-REC
           ADD 1 TO WS-A-CNT WS-WRITE-CNT.
      *> RULE REC-BR-021 CNS-NETTED TRADES RECONCILE TO THE NET POSITION
       2000-CNS-SIDE.
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ CNSP-FILE INTO STL-CNSP-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF = 'N' AND CP-PROJ-DATE = RX-BUS-DATE
                  AND CP-PROJECTED
                   INITIALIZE REC-ITEM-REC
                   MOVE WS-RECON TO RI-RECON-ID
                   MOVE 'B' TO RI-SIDE
                   STRING 'CNS' CP-SETTLE-DATE CP-SECURITY-ID
                       DELIMITED BY SIZE INTO RI-ITEM-ID
                   STRING 'CNS NET ' CP-SETTLE-DATE CP-SECURITY-ID
                       DELIMITED BY SIZE INTO RI-KEY
                   STRING CP-SECURITY-ID CP-SETTLE-DATE
                       DELIMITED BY SIZE INTO RI-SEC-KEY
                   MOVE CP-NET-QTY   TO RI-QTY
                   MOVE CP-NET-MONEY TO RI-AMOUNT
                   MOVE 'NSCC CNS' TO RI-REF
                   MOVE 'CNSPROJ' TO RI-SOURCE
                   WRITE ITEM-OUT FROM REC-ITEM-REC
                   ADD 1 TO WS-B-CNT WS-WRITE-CNT
               END-IF
           END-PERFORM.
       3000-DVP-SIDE.
           IF WS-FS-IN NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ INSTR-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF = 'N' AND INSTR-REC(1:2) NOT = 'HD'
                  AND INSTR-REC(1:2) NOT = 'TL'
                  AND TR-TRADE-DATE = RX-BUS-DATE
                  AND (TR-SETTLE-METHOD = 'DVP '
                       OR TR-SETTLE-METHOD = 'FED ')
                   INITIALIZE REC-ITEM-REC
                   MOVE WS-RECON TO RI-RECON-ID
                   MOVE 'B' TO RI-SIDE
                   STRING 'DTC' TR-STL-INSTR-ID
                       DELIMITED BY SIZE INTO RI-ITEM-ID
                   PERFORM 8000-TRADE-KEY
                   MOVE TR-TRADE-ID TO RI-REF
                   MOVE 'INSTR' TO RI-SOURCE
                   WRITE ITEM-OUT FROM REC-ITEM-REC
                   ADD 1 TO WS-B-CNT WS-WRITE-CNT
               END-IF
           END-PERFORM.
      *> RULE REC-BR-011 TRADE DATE, CUSIP, SIDE, QUANTITY, CONTRA
       8000-TRADE-KEY.
           INITIALIZE REC-KEY-PARMS
           MOVE 'TS'          TO KB-KEY-TYPE
           MOVE TR-TRADE-DATE TO KB-TRADE-DATE
           MOVE TR-CUSIP      TO KB-CUSIP
           MOVE TR-SIDE       TO KB-SIDE
           MOVE TR-FILLED-QTY TO KB-QTY
           MOVE TR-CONTRA-ID  TO KB-CONTRA
           CALL 'RECU1110' USING REC-KEY-PARMS
           MOVE KB-KEY-OUT TO RI-KEY
           STRING TR-SECURITY-ID TR-SETTLE-DATE
               DELIMITED BY SIZE INTO RI-SEC-KEY
           IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
               MOVE TR-FILLED-QTY TO RI-QTY
               COMPUTE RI-AMOUNT = 0 - TR-PRINCIPAL - TR-ACCRUED-INT
           ELSE
               COMPUTE RI-QTY = 0 - TR-FILLED-QTY
               COMPUTE RI-AMOUNT = TR-PRINCIPAL + TR-ACCRUED-INT
           END-IF
           MOVE TR-AVG-PRICE TO RI-PRICE.
       COPY WCPSTD.
