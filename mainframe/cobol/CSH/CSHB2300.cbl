      *================================================================*
      * CSHB2300 - CASH BALANCE ROLL                                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHROLL STEP BR020 (END OF THE CSH EOD CHAIN, AFTER THE   *
      * CASH EXTRACT). FOR EVERY ACCOUNT ON WCL.CSH.BALANCE.KSDS:      *
      *   CLOSING CASH NET = CASH + SWEEP - MARGIN DEBIT;              *
      *   OPENING CASH NET = CLOSING CASH NET OF THE PREVIOUS ROLL     *
      *   (WCL.CSH.ROLLCTL.KSDS); A RERUN ON THE SAME DATE KEEPS THE   *
      *   OPENING STORED BY THE FIRST RUN AND COUNTS THE RERUN;        *
      *   DAY NET = THE DAY'S MOVEMENTS VALUED TODAY THAT CHANGE THE   *
      *   CASH NET (TBUY TSEL TCXL, ACHD ACHW ACHR, CHKD JNLD JNLC     *
      *   WIRE, SINT MINT, CDIV); SWEEP AND MARGIN BUCKET TRANSFERS    *
      *   (SWPI SWPR SWPX MDRL MPAY MPYS) ONLY MOVE AMOUNTS BETWEEN    *
      *   BUCKETS; ANY OTHER TYPE IS ADDED TO DAY OTHER AND COUNTED.   *
      *   ROLL RESULT: NEW (FIRST ROLL OF THE ACCOUNT), OK WHEN        *
      *   OPENING + DAY NET = CLOSING, ELSE BREAK (REJECT SEV 4,       *
      *   REC-BR-010) - THE ROLL IS STILL WRITTEN WITH THE BREAK.      *
      *   HISTORY: ONE CSHCHIST RECORD APPENDED TO                     *
      *   WCL.CSH.CASHHIST.ESDS PER ACCOUNT AND BUSINESS DATE (NOT     *
      *   AGAIN ON A RERUN).                                           *
      *   ROLL LIST: ONE CSHCHIST RECORD PER ACCOUNT -> SORT CSHSROLL  *
      *   BY RESULT (BREAK, NEW, OK), CLIENT, ACCOUNT ->               *
      *   WCL.CSH.JCSHROLL.ROLLIST(+1).                                *
      * REJECTS: BALANCE WITHOUT A CLI ACCOUNT (SEV 4, HOUSE ACCOUNTS *
      *   EXEMPT), MOVEMENT OF THE DAY ON AN ACCOUNT WITHOUT A CASH    *
      *   BALANCE (SEV 4), ROLL CONTROL DATED AFTER THE BUSINESS DATE  *
      *   (SEV 8: THE ROLL IS OUT OF SEQUENCE, ACCOUNT NOT ROLLED).    *
      * RESTART: RE-RUNNABLE (HISTORY AND CONTROL ARE PROTECTED        *
      *   AGAINST A SECOND APPEND ON THE SAME DATE).                   *
      * RULES : CSH-BR-001, CSH-BR-003, REC-BR-010                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB2300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BLF-KEY FILE STATUS IS WS-FS-BL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT MOVE-FILE    ASSIGN TO MOVESRT
               ORGANIZATION IS SEQUENTIAL.
           SELECT CTL-FILE     ASSIGN TO ROLLCTL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS RLF-KEY FILE STATUS IS WS-FS-RL.
           SELECT HIST-FILE    ASSIGN TO CASHHIST
               ORGANIZATION IS SEQUENTIAL.
           SELECT OUT-FILE     ASSIGN TO ROLRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BAL-FILE.
       01  BLF-REC.
           05  BLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  MOVE-FILE RECORDING MODE F.
       01  MVF-REC                      PIC X(150).
       FD  CTL-FILE.
       01  RLF-REC.
           05  RLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(90).
       FD  HIST-FILE RECORDING MODE F.
       01  HSF-REC                      PIC X(200).
       FD  OUT-FILE RECORDING MODE F.
       01  OUT-REC                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY CSHCHIST.
       COPY CSHCROLL.
       01  WS-FS-BL                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-RL                     PIC X(2).
       01  WS-CTL-FOUND                 PIC X(1).
       01  WS-RERUN                     PIC X(1).
       01  WS-SKIP                      PIC X(1).
       01  WS-OPEN-NET                  PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-BAL-EOF                   PIC X(1) VALUE 'N'.
       01  WS-MV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-ACCT-OK                   PIC X(1).
       01  WS-EXPECT                    PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-D.
           05  WS-D-NET                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-OTHER               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-CNT                 PIC 9(5) VALUE 0.
       01  WS-CNT.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-NEW                 PIC 9(7) VALUE 0.
           05  WS-C-OK                  PIC 9(7) VALUE 0.
           05  WS-C-BREAK               PIC 9(7) VALUE 0.
           05  WS-C-RERUN               PIC 9(7) VALUE 0.
           05  WS-C-SEQ                 PIC 9(7) VALUE 0.
           05  WS-C-NOCLI               PIC 9(7) VALUE 0.
           05  WS-C-ORPHAN              PIC 9(7) VALUE 0.
           05  WS-C-HIST                PIC 9(7) VALUE 0.
           05  WS-T-NET                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-DAY                 PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB2300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT BAL-FILE ACCT-FILE MOVE-FILE
           OPEN I-O CTL-FILE
           OPEN EXTEND HIST-FILE
           OPEN OUTPUT OUT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-BL NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-RL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL, CLIACCT OR ROLLCTL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1100-NEXT-MOVE
           PERFORM UNTIL WS-BAL-EOF = 'Y'
               READ BAL-FILE NEXT INTO CSH-BALANCE-REC
                   AT END MOVE 'Y' TO WS-BAL-EOF
               END-READ
               IF WS-BAL-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1500-ORPHAN-MOVES
                   PERFORM 2000-DAY-MOVES
                   PERFORM 4000-ONE-ACCOUNT
               END-IF
           END-PERFORM
           PERFORM 1500-ORPHAN-MOVES
           MOVE WS-T-NET TO WS-ED-AMT
           DISPLAY 'CSHB2300 BALANCE ROLL ' RX-BUS-DATE
                   ' ACCOUNTS ' WS-C-ACCT ' OK ' WS-C-OK
                   ' NEW ' WS-C-NEW ' BREAKS ' WS-C-BREAK
           DISPLAY 'CSHB2300 HISTORY APPENDED ' WS-C-HIST
                   ' RERUNS ' WS-C-RERUN
                   ' OUT OF SEQUENCE ' WS-C-SEQ
                   ' NO CLI ACCOUNT ' WS-C-NOCLI
                   ' ORPHAN MOVEMENTS ' WS-C-ORPHAN
                   ' CASH NET ' WS-ED-AMT
           CLOSE BAL-FILE ACCT-FILE MOVE-FILE CTL-FILE HIST-FILE
                 OUT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> NEXT MOVEMENT OF THE BUSINESS DATE (SORTED BY ACCOUNT)
       1100-NEXT-MOVE.
           PERFORM UNTIL WS-MV-EOF = 'Y'
               READ MOVE-FILE INTO CSH-MOVE-REC
                   AT END MOVE 'Y' TO WS-MV-EOF
               END-READ
               IF WS-MV-EOF = 'Y'
                   EXIT PERFORM
               END-IF
               IF MV-VALUE-DATE = RX-BUS-DATE
                  AND MV-ACCOUNT-NO NOT = SPACES
                   EXIT PERFORM
               END-IF
           END-PERFORM.
      *> MOVEMENTS OF THE DAY ON ACCOUNTS BEFORE THIS BALANCE: NO CASH
      *> BALANCE RECORD
       1500-ORPHAN-MOVES.
           PERFORM UNTIL WS-MV-EOF = 'Y'
               IF WS-BAL-EOF NOT = 'Y'
                  AND MV-ACCOUNT-NO >= CB-ACCOUNT-NO
                   EXIT PERFORM
               END-IF
               ADD 1 TO WS-C-ORPHAN
               MOVE 'CSH-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE MV-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'MV-ACCOUNT-NO' TO ER-FIELD-NAME
               MOVE MV-TYPE TO ER-FIELD-VALUE
               MOVE 'MOVEMENT OF THE DAY ON ACCOUNT WITHOUT A CASH'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 1100-NEXT-MOVE
           END-PERFORM.
       2000-DAY-MOVES.
           INITIALIZE WS-D
           PERFORM UNTIL WS-MV-EOF = 'Y'
                   OR MV-ACCOUNT-NO NOT = CB-ACCOUNT-NO
               ADD 1 TO WS-D-CNT
               EVALUATE MV-TYPE
                   WHEN 'TBUY' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'TSEL' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'TCXL' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'ACHD' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'ACHW' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'ACHR' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'CHKD' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'JNLD' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'JNLC' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'WIRE' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'SINT' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'MINT' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'CDIV' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'AFEE' ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'SWPI' CONTINUE
                   WHEN 'SWPR' CONTINUE
                   WHEN 'SWPX' CONTINUE
                   WHEN 'MDRL' CONTINUE
                   WHEN 'MPAY' CONTINUE
                   WHEN 'MPYS' CONTINUE
                   WHEN OTHER  ADD MV-AMOUNT TO WS-D-OTHER
               END-EVALUATE
               PERFORM 1100-NEXT-MOVE
           END-PERFORM.
       4000-ONE-ACCOUNT.
           MOVE 'N' TO WS-SKIP
           PERFORM 3000-PREVIOUS
           IF WS-SKIP = 'Y'
               EXIT PARAGRAPH
           END-IF
           INITIALIZE CSH-CASH-HIST-REC
           MOVE CB-ACCOUNT-NO   TO CH-ACCOUNT-NO
           MOVE RX-BUS-DATE     TO CH-BUS-DATE
           MOVE CB-CASH-BAL     TO CH-CASH-BAL
           MOVE CB-SWEEP-BAL    TO CH-SWEEP-BAL
           MOVE CB-MARGIN-DEBIT TO CH-MARGIN-DEBIT
           MOVE CB-SHORT-BAL    TO CH-SHORT-BAL
           MOVE CB-PENDING-CREDIT TO CH-PENDING-CREDIT
           MOVE CB-PENDING-DEBIT  TO CH-PENDING-DEBIT
           COMPUTE CH-CASH-NET = CB-CASH-BAL + CB-SWEEP-BAL
                               - CB-MARGIN-DEBIT
           MOVE WS-D-NET TO CH-DAY-NET
           MOVE WS-D-CNT TO CH-DAY-CNT
           PERFORM 4100-ACCOUNT-INFO
           PERFORM 4200-ROLL-RESULT
           MOVE RX-RUN-ID TO CH-RUN-ID
           IF WS-RERUN = 'N'
               WRITE HSF-REC FROM CSH-CASH-HIST-REC
               ADD 1 TO WS-C-HIST
           END-IF
           WRITE OUT-REC FROM CSH-CASH-HIST-REC
           ADD 1 TO WS-WRITE-CNT WS-C-ACCT
           ADD CH-CASH-NET TO WS-T-NET
           ADD CH-DAY-NET  TO WS-T-DAY
           PERFORM 4300-SAVE-CONTROL.
       3000-PREVIOUS.
           MOVE 'N' TO WS-CTL-FOUND WS-RERUN
           MOVE CB-ACCOUNT-NO TO RLF-KEY
           READ CTL-FILE INTO CSH-ROLLCTL-REC
               INVALID KEY CONTINUE
               NOT INVALID KEY MOVE 'Y' TO WS-CTL-FOUND
           END-READ
           MOVE 0 TO WS-OPEN-NET
           IF WS-CTL-FOUND = 'Y'
               EVALUATE TRUE
                   WHEN RL-BUS-DATE < RX-BUS-DATE
                       MOVE RL-CLOSE-NET TO WS-OPEN-NET
                   WHEN RL-BUS-DATE = RX-BUS-DATE
                       MOVE RL-OPEN-NET TO WS-OPEN-NET
                       MOVE 'Y' TO WS-RERUN
                       ADD 1 TO WS-C-RERUN
                   WHEN OTHER
                       MOVE 'Y' TO WS-SKIP
                       ADD 1 TO WS-C-SEQ
                       MOVE 'REC-BR-010' TO ER-RULE-ID
                       MOVE 8 TO ER-SEVERITY
                       MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                       MOVE 'RL-BUS-DATE' TO ER-FIELD-NAME
                       MOVE RL-BUS-DATE TO ER-FIELD-VALUE
                       MOVE 'ROLL CONTROL DATED AFTER BUSINESS DATE'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
               END-EVALUATE
           END-IF.
       4100-ACCOUNT-INFO.
           MOVE 'Y' TO WS-ACCT-OK
           MOVE CB-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY MOVE 'N' TO WS-ACCT-OK
           END-READ
           IF WS-ACCT-OK NOT = 'Y'
               IF CB-ACCOUNT-NO(1:2) NOT = 'ER'
                   ADD 1 TO WS-C-NOCLI
                   MOVE 'CSH-BR-003' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'CB-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'CASH BALANCE WITHOUT A CLI ACCOUNT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
               EXIT PARAGRAPH
           END-IF
           MOVE AC-CLIENT-ID TO CH-CLIENT-ID
           MOVE AC-ACCT-TYPE TO CH-ACCT-TYPE
           MOVE AC-STATUS    TO CH-ACCT-STATUS.
      *> RULE REC-BR-010 CASH PER ACCOUNT: OPENING + DAY NET = CLOSING
       4200-ROLL-RESULT.
           IF WS-CTL-FOUND NOT = 'Y'
               MOVE 'NEW' TO CH-RECON
               MOVE CH-CASH-NET TO WS-OPEN-NET
               ADD 1 TO WS-C-NEW
               EXIT PARAGRAPH
           END-IF
           MOVE WS-OPEN-NET TO CH-OPEN-NET
           COMPUTE WS-EXPECT = CH-OPEN-NET + CH-DAY-NET
           IF WS-EXPECT = CH-CASH-NET
               MOVE 'OK' TO CH-RECON
               ADD 1 TO WS-C-OK
           ELSE
               MOVE 'BREAK' TO CH-RECON
               ADD 1 TO WS-C-BREAK
               MOVE WS-EXPECT  TO WS-ED-AMT
               MOVE CH-CASH-NET TO WS-ED-AMT2
               MOVE 'REC-BR-010' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'CH-CASH-NET' TO ER-FIELD-NAME
               MOVE SPACES TO ER-MESSAGE
               STRING 'BALANCE ROLL BREAK: OPENING + DAY NET '
                      WS-ED-AMT ' CLOSING ' WS-ED-AMT2
                      DELIMITED BY SIZE INTO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       4300-SAVE-CONTROL.
           IF WS-CTL-FOUND = 'Y'
               IF WS-RERUN = 'Y'
                   ADD 1 TO RL-RERUNS
               ELSE
                   MOVE 0 TO RL-RERUNS
               END-IF
           ELSE
               INITIALIZE CSH-ROLLCTL-REC
               MOVE 0 TO RL-RERUNS
           END-IF
           MOVE WS-OPEN-NET   TO RL-OPEN-NET
           MOVE CH-CASH-NET   TO RL-CLOSE-NET
           MOVE CB-ACCOUNT-NO TO RL-ACCOUNT-NO
           MOVE RX-BUS-DATE   TO RL-BUS-DATE
           MOVE RX-RUN-ID     TO RL-RUN-ID
           IF WS-CTL-FOUND = 'Y'
               REWRITE RLF-REC FROM CSH-ROLLCTL-REC
           ELSE
               WRITE RLF-REC FROM CSH-ROLLCTL-REC
           END-IF
           IF WS-FS-RL NOT = '00'
               MOVE 'U0107' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON ROLLCTL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       COPY WCPSTD.
