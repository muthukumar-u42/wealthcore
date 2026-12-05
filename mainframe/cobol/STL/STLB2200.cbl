      *================================================================*
      * STLB2200 - CNS NETTING / NET POSITION PROJECTION               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JSTLCNSP STEP ST030. INPUT IS THE CNS EXTRACT SORTED BY    *
      * SETTLE DATE + SECURITY (STLSCNSP). FOR EACH CONTROL BREAK:     *
      *   NET QTY   = SUM BUY QTY - SUM SELL QTY       (STL-BR-020)    *
      *   NET MONEY = SUM SELL MONEY - SUM BUY MONEY   (CONTRACT VALUE)*
      *   DIRECTION = R (RECEIVE FROM NSCC) / D (DELIVER) / F (FLAT)   *
      * THE PROJECTION IS REBUILT EACH RUN: OPEN PROJECTED (PJ) ROWS   *
      * FOR SETTLE DATES AFTER TODAY ARE DELETED FIRST, SO A RERUN OR  *
      * A LATE CANCEL NEVER LEAVES A STALE NET (RESTART FROM THE TOP). *
      * I-O: CNSPROJ  READ: CNSSRT  WRITE: CNSRPT(+1)                  *
      * RULES : STL-BR-020                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. STLB2200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CNSX-FILE    ASSIGN TO CNSSRT
               ORGANIZATION IS SEQUENTIAL.
           SELECT CNSP-FILE    ASSIGN TO CNSPROJ
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CPF-KEY FILE STATUS IS WS-FS-CP.
           SELECT PRINT-FILE   ASSIGN TO CNSRPT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CNSX-FILE RECORDING MODE F.
       01  CNSX-IN                      PIC X(120).
       FD  CNSP-FILE.
       01  CPF-REC.
           05  CPF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  PRINT-FILE RECORDING MODE F.
       01  PRINT-REC                    PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-CP                     PIC X(2).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-HAVE-GROUP                PIC X(1) VALUE 'N'.
       01  WS-PURGE-CNT                 PIC 9(7) VALUE 0.
       01  WS-GROUP-CNT                 PIC 9(7) VALUE 0.
       01  WS-PREV-KEY.
           05  WS-PREV-DATE             PIC 9(8).
           05  WS-PREV-SEC              PIC X(12).
       01  WS-CUR-KEY.
           05  WS-CUR-DATE              PIC 9(8).
           05  WS-CUR-SEC               PIC X(12).
       01  WS-DISP-QTY                  PIC +(12)9.
       01  WS-DISP-MNY                  PIC -(12)9.99.
       01  WS-DISP-B                    PIC Z(12)9.
       01  WS-DISP-S                    PIC Z(12)9.
       01  WS-DIR-TEXT                  PIC X(8).
       01  WS-LINE                      PIC X(133).
       COPY STLCCNSX.
       COPY STLCCNSP.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'STLB2200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CNSX-FILE
           OPEN I-O CNSP-FILE
           OPEN OUTPUT PRINT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CP NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CNSPROJ' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-PURGE-PROJECTED
           PERFORM 8000-PRINT-HEADINGS
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ CNSX-FILE INTO STL-CNSX-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF = 'N' AND CX-IS-DETAIL
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-ACCUMULATE
               END-IF
           END-PERFORM
           IF WS-HAVE-GROUP = 'Y'
               PERFORM 3000-WRITE-GROUP
           END-IF
           MOVE WS-GROUP-CNT TO WS-DISP-B
           MOVE SPACES TO WS-LINE
           STRING ' NET POSITIONS PROJECTED: ' WS-DISP-B
               DELIMITED BY SIZE INTO WS-LINE
           WRITE PRINT-REC FROM WS-LINE
           DISPLAY 'STLB2200 PURGED ' WS-PURGE-CNT ' PROJECTED '
                   WS-GROUP-CNT
           MOVE WS-GROUP-CNT TO WS-CTL-COUNT
           CLOSE CNSX-FILE CNSP-FILE PRINT-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-PURGE-PROJECTED.
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO CPF-KEY
           START CNSP-FILE KEY IS NOT LESS THAN CPF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ CNSP-FILE NEXT RECORD INTO STL-CNSP-REC
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   IF CP-SETTLE-DATE > RX-BUS-DATE AND CP-PROJECTED
                       DELETE CNSP-FILE RECORD
                           INVALID KEY CONTINUE
                       END-DELETE
                       ADD 1 TO WS-PURGE-CNT
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE STL-BR-020 NET PER SECURITY AND SETTLE DATE
       2000-ACCUMULATE.
           MOVE CX-SETTLE-DATE TO WS-CUR-DATE
           MOVE CX-SECURITY-ID TO WS-CUR-SEC
           IF WS-HAVE-GROUP = 'Y' AND WS-CUR-KEY NOT = WS-PREV-KEY
               PERFORM 3000-WRITE-GROUP
           END-IF
           IF WS-HAVE-GROUP = 'N'
               INITIALIZE STL-CNSP-REC
               MOVE WS-CUR-DATE TO CP-SETTLE-DATE
               MOVE WS-CUR-SEC  TO CP-SECURITY-ID
               MOVE WS-CUR-KEY  TO WS-PREV-KEY
               MOVE 'Y' TO WS-HAVE-GROUP
           END-IF
           IF CX-QTY > 0
               ADD CX-QTY   TO CP-BUY-QTY
               ADD CX-MONEY TO CP-BUY-MONEY
               ADD 1        TO CP-BUY-CNT
           ELSE
               SUBTRACT CX-QTY FROM CP-SELL-QTY
               ADD CX-MONEY TO CP-SELL-MONEY
               ADD 1        TO CP-SELL-CNT
           END-IF
           IF NOT CX-CLIENT
               ADD 1 TO CP-HOUSE-CNT
           END-IF.
       3000-WRITE-GROUP.
           COMPUTE CP-NET-QTY   = CP-BUY-QTY - CP-SELL-QTY
           COMPUTE CP-NET-MONEY = CP-SELL-MONEY - CP-BUY-MONEY
           EVALUATE TRUE
               WHEN CP-NET-QTY > 0
                   MOVE 'R' TO CP-DIRECTION
                   MOVE 'RECEIVE ' TO WS-DIR-TEXT
               WHEN CP-NET-QTY < 0
                   MOVE 'D' TO CP-DIRECTION
                   MOVE 'DELIVER ' TO WS-DIR-TEXT
               WHEN OTHER
                   MOVE 'F' TO CP-DIRECTION
                   MOVE 'FLAT    ' TO WS-DIR-TEXT
           END-EVALUATE
           MOVE 'PJ'         TO CP-STATUS
           MOVE RX-BUS-DATE  TO CP-PROJ-DATE
           MOVE RX-RUN-ID    TO CP-RUN-ID
           MOVE RX-TIMESTAMP TO CP-LAST-UPD-TS
           WRITE CPF-REC FROM STL-CNSP-REC
               INVALID KEY
                   REWRITE CPF-REC FROM STL-CNSP-REC
                       INVALID KEY
                           MOVE 'STL-BR-020' TO ER-RULE-ID
                           MOVE 8 TO ER-SEVERITY
                           MOVE CP-KEY TO ER-RECORD-KEY
                           MOVE 'CNSPROJ WRITE FAILED' TO ER-MESSAGE
                           PERFORM 9200-WRITE-REJECT
                   END-REWRITE
           END-WRITE
           ADD 1 TO WS-GROUP-CNT WS-WRITE-CNT
           ADD CP-NET-MONEY TO WS-CTL-AMOUNT
           MOVE CP-NET-QTY   TO WS-DISP-QTY
           MOVE CP-NET-MONEY TO WS-DISP-MNY
           MOVE CP-BUY-QTY   TO WS-DISP-B
           MOVE CP-SELL-QTY  TO WS-DISP-S
           DISPLAY 'STLB2200 CNS ' CP-SETTLE-DATE ' ' CP-SECURITY-ID
                   ' NET ' FUNCTION TRIM(WS-DISP-QTY) ' ' WS-DIR-TEXT
                   ' MONEY ' FUNCTION TRIM(WS-DISP-MNY)
           MOVE SPACES TO WS-LINE
           STRING ' ' CP-SETTLE-DATE '  ' CP-SECURITY-ID ' '
               WS-DISP-B ' ' WS-DISP-S ' ' WS-DISP-QTY ' '
               WS-DIR-TEXT ' ' WS-DISP-MNY
               DELIMITED BY SIZE INTO WS-LINE
           WRITE PRINT-REC FROM WS-LINE
           MOVE 'N' TO WS-HAVE-GROUP.
       8000-PRINT-HEADINGS.
           MOVE SPACES TO WS-LINE
           STRING '1STLB2200  CNS NET POSITION PROJECTION  BUS DATE '
               RX-BUS-DATE '  RUN ' RX-RUN-ID
               DELIMITED BY SIZE INTO WS-LINE
           WRITE PRINT-REC FROM WS-LINE
           MOVE SPACES TO WS-LINE
           STRING ' SETTLE    SECURITY          BUY QTY       SELL QTY'
               '        NET QTY DIRECTN       NET MONEY'
               DELIMITED BY SIZE INTO WS-LINE
           WRITE PRINT-REC FROM WS-LINE.
       COPY WCPSTD.
