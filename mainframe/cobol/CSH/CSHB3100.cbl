      *================================================================*
      * CSHB3100 - EOD SWEEP INVESTMENT AND REDEMPTION                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHSWEP STEP CW010 (EOD 20:20 ET, BEFORE THE ACCRUALS).   *
      * FOR EVERY ACCOUNT IN THE SWEEP PROGRAM (CLI AC-SWEEP-FLAG Y):  *
      *  FREE CREDIT ABOVE THE $0 BUFFER  -> INVESTED IN THE SWEEP     *
      *                                      (MOVE SWPI, BUCKET S)     *
      *  CASH DEBIT WITH A SWEEP BALANCE  -> SWEEP REDEEMED FIRST, UP  *
      *                                      TO THE DEBIT (MOVE SWPR)  *
      *                                      BEFORE ANY MARGIN DEBIT   *
      * ACCOUNTS OUT OF THE PROGRAM WITH A SWEEP BALANCE ARE REDEEMED  *
      * IN FULL TO CASH (MOVE SWPX). NO GL: CLIENT CASH AND THE BANK   *
      * DEPOSIT SWEEP ARE BOTH CLIENT FREE CREDITS IN THIS MODEL; BANK *
      * ALLOCATION (CSH-BR-013) IS CSHB3400.                           *
      * RESTART: FROM THE TOP (A SWEPT ACCOUNT HAS CASH 0, NO REPEAT). *
      * READ: CLIACCT  I-O: CSHBAL  OUT: MOVES(+1)                      *
      * RULES : CSH-BR-001, CSH-BR-003, CSH-BR-010                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB3100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT MOVE-FILE    ASSIGN TO MOVES
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-OUT                     PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-AMT                       PIC S9(13)V99 COMP-3.
       01  WS-MV-CNT                    PIC 9(9) VALUE 0.
       01  WS-MV-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-INV-TOT                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-RED-TOT                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-ED-AMT                    PIC -(13)9.99.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY WCSEQLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB3100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O BAL-FILE
           OPEN INPUT ACCT-FILE
           OPEN OUTPUT MOVE-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CB NOT = '00' OR WS-FS-AC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL OR CLIACCT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL END-OF-INPUT
               READ BAL-FILE INTO CSH-BALANCE-REC
                   AT END SET END-OF-INPUT TO TRUE
               END-READ
               IF NOT END-OF-INPUT
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-ONE-ACCOUNT
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           MOVE WS-INV-TOT TO WS-ED-AMT
           DISPLAY 'CSHB3100 INVESTED ' WS-ED-AMT
           MOVE WS-RED-TOT TO WS-ED-AMT
           DISPLAY 'CSHB3100 REDEEMED ' WS-ED-AMT
           CLOSE BAL-FILE ACCT-FILE MOVE-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-ACCOUNT.
           MOVE CB-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'CSH-BR-003'  TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'CASH BALANCE WITHOUT A CLI ACCOUNT - NOT SWEPT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           EVALUATE TRUE
      *> RULE CSH-BR-010 FREE CREDIT ABOVE THE $0 BUFFER IS INVESTED
               WHEN AC-SWEEP-FLAG = 'Y' AND CB-CASH-BAL > 0
                   MOVE CB-CASH-BAL TO WS-AMT
                   ADD WS-AMT TO CB-SWEEP-BAL
                   MOVE 0 TO CB-CASH-BAL
                   MOVE 'SWPI' TO MV-TYPE
                   ADD WS-AMT TO WS-INV-TOT
                   PERFORM 3000-RECORD-MOVE
      *> RULE CSH-BR-010 DEBITS ARE FUNDED BY REDEEMING SWEEP FIRST
               WHEN AC-SWEEP-FLAG = 'Y' AND CB-CASH-BAL < 0
                    AND CB-SWEEP-BAL > 0
                   COMPUTE WS-AMT = 0 - CB-CASH-BAL
                   IF WS-AMT > CB-SWEEP-BAL
                       MOVE CB-SWEEP-BAL TO WS-AMT
                   END-IF
                   SUBTRACT WS-AMT FROM CB-SWEEP-BAL
                   ADD WS-AMT TO CB-CASH-BAL
                   MOVE 'SWPR' TO MV-TYPE
                   ADD WS-AMT TO WS-RED-TOT
                   PERFORM 3000-RECORD-MOVE
               WHEN AC-SWEEP-FLAG NOT = 'Y' AND CB-SWEEP-BAL > 0
                   MOVE CB-SWEEP-BAL TO WS-AMT
                   ADD WS-AMT TO CB-CASH-BAL
                   MOVE 0 TO CB-SWEEP-BAL
                   MOVE 'SWPX' TO MV-TYPE
                   ADD WS-AMT TO WS-RED-TOT
                   PERFORM 3000-RECORD-MOVE
           END-EVALUATE.
       3000-RECORD-MOVE.
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SPACES TO MV-MOVE-ID
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE CB-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE 'S'           TO MV-BUCKET
           IF MV-TYPE = 'SWPI'
               MOVE WS-AMT TO MV-AMOUNT
               MOVE 0      TO MV-SWEEP-REDEEM
           ELSE
               COMPUTE MV-AMOUNT = 0 - WS-AMT
               MOVE WS-AMT TO MV-SWEEP-REDEEM
           END-IF
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE CB-LAST-MOVE-DATE
           MOVE 'CSH'         TO MV-SOURCE-APP
           MOVE SPACES        TO MV-SOURCE-REF
           STRING 'SWEEP ' RX-BUS-DATE DELIMITED BY SIZE
               INTO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           ADD 1 TO WS-MV-CNT WS-WRITE-CNT WS-CTL-COUNT
           ADD MV-AMOUNT TO WS-MV-HASH
           ADD WS-AMT TO WS-CTL-AMOUNT
           MOVE MV-AMOUNT TO WS-ED-AMT
           DISPLAY 'CSHB3100 ' CB-ACCOUNT-NO ' ' MV-TYPE ' '
                   MV-MOVE-ID ' AMT ' WS-ED-AMT.
       8100-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT.
       8200-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE WS-MV-CNT     TO FH-CTL-COUNT
           MOVE WS-MV-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT.
       COPY WCPSTD.
