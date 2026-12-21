      *================================================================*
      * CSHB2200 - SETTLEMENT CASH MOVEMENTS AND SWEEP REDEMPTION      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHSETL STEP CS010 (PREOPEN, AFTER JSTLSETL). FOR EVERY   *
      * CLIENT TRADE SETTLED TODAY WITHOUT A CASH MOVE:                *
      *  BUCKET ALLOCATION BY CSHU2400 (CSH-BR-002):                   *
      *  BUY  -> MARGIN ACCOUNT + MARGINABLE SECURITY WITH NO CASH     *
      *          CREDIT: MARGIN BUCKET; ELSE FREE CASH, SWEEP          *
      *          REDEMPTION, THEN MARGIN DEBIT (MARGIN ACCOUNTS);      *
      *          BUCKET C / S / M. NON-MARGINABLE: ALWAYS TYPE 1.      *
      *  SELL -> MARGIN DEBIT REPAID FIRST (MARGIN ACCOUNTS), ELSE TO  *
      *          THE SWEEP (SWEEP ACCOUNTS) OR CASH.                   *
      *  SHORT SALE (SS) -> SHORT BUCKET (CSH-BR-022), BUCKET H, TSEL. *
      *  MARGINABLE FLAG FROM WCL.REF.SECMAST.KSDS; UNKNOWN SECURITY   *
      *  TREATED AS MARGINABLE AND REJECTED (SEV 4).                   *
      * CANCEL RECORDS: IF THE ORIGINAL NEVER MOVED CASH (UNSETTLED)   *
      * THE PENDING AMOUNT IS SIMPLY DROPPED - A ZERO CANCEL MOVE IS   *
      * RECORDED; IF IT DID, THE MOVE IS REVERSED.                     *
      * MOVE ID M + YYMMDD + 8-DIGIT SEQUENCE (SEQCTL CSH/MOVEID).     *
      * I-O: TRDMAST, CSHBAL  OUT: MOVES(+1), GLPOSTIN(+1) (GLX.IN.STL)*
      * RULES : CSH-BR-001, CSH-BR-010, CSH-BR-011, CTR-BR-021         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB2200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT SEC-FILE     ASSIGN TO SECMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT MOVE-FILE    ASSIGN TO MOVES
               ORGANIZATION IS SEQUENTIAL.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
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
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-OUT                     PIC X(150).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-SM                     PIC X(2).
       01  WS-SEC-OK                    PIC X(1).
       01  WS-MARGINABLE                PIC X(1).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-NEED                      PIC S9(13)V99 COMP-3.
       01  WS-FROM-CASH                 PIC S9(13)V99 COMP-3.
       01  WS-FROM-SWEEP                PIC S9(13)V99 COMP-3.
       01  WS-ORIG-MOVED                PIC X(1).
       01  WS-ORIG-AMT                  PIC S9(13)V99 COMP-3.
       01  WS-ORIG-SWEEP                PIC S9(13)V99 COMP-3.
       01  WS-SAVE-TRADE                PIC X(3000).
       01  WS-MV-CNT                    PIC 9(9) VALUE 0.
       01  WS-MV-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY CSHPBALC.
       COPY REFCSECM.
       COPY WCSEQLNK.
       COPY GLXCPOST.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB2200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O TRDMAST-FILE BAL-FILE
           OPEN INPUT SEC-FILE
           OPEN OUTPUT MOVE-FILE GLPOST-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-CB NOT = '00'
              OR WS-FS-SM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST, CSHBAL OR SECMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADERS
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO TMF-KEY
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N' AND TR-CASH-MOVE-ID = SPACES
                   ADD 1 TO WS-READ-CNT
                   EVALUATE TRUE
                       WHEN TR-REVERSAL-IND = 'C'
                           PERFORM 4000-CANCEL
                       WHEN TR-STL-STATUS = 'ST' AND
                            TR-CURR-STATUS NOT = 'CX' AND
                            TR-ACT-SETTLE-DATE <= RX-BUS-DATE
                           PERFORM 2000-SETTLE-CASH
                   END-EVALUATE
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILERS
           CLOSE TRDMAST-FILE BAL-FILE SEC-FILE MOVE-FILE GLPOST-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       2000-SETTLE-CASH.
           PERFORM 2900-READ-BALANCE
           INITIALIZE CSH-MOVE-REC
           MOVE 0 TO WS-FROM-CASH WS-FROM-SWEEP
           PERFORM 2300-MARGINABLE
           PERFORM 2400-ALLOCATE
           PERFORM 3000-RECORD-MOVE
           PERFORM 9500-INIT-POST
           MOVE 'ZZ' TO GP-PRODUCT
           IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
               MOVE 'CSHBUY'  TO GP-EVENT
           ELSE
               MOVE 'CSHSELL' TO GP-EVENT
           END-IF
           MOVE MV-MOVE-ID TO GP-SOURCE-REF
           PERFORM 9510-WRITE-POST.
       2300-MARGINABLE.
           MOVE TR-SECURITY-ID TO SMF-KEY
           MOVE 'Y' TO WS-SEC-OK
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY MOVE 'N' TO WS-SEC-OK
           END-READ
           IF WS-SEC-OK = 'Y'
               MOVE SM-MARGINABLE TO WS-MARGINABLE
           ELSE
               MOVE 'U' TO WS-MARGINABLE
               MOVE 'CSH-BR-002' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-SECURITY-ID' TO ER-FIELD-NAME
               MOVE 'SECURITY NOT ON SECMAST - TREATED AS MARGINABLE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       2400-ALLOCATE.
           INITIALIZE CSH-BUCKET-PARMS
           MOVE TR-ACCT-TYPE   TO BA-ACCT-TYPE
           MOVE TR-SIDE        TO BA-SIDE
           MOVE WS-MARGINABLE  TO BA-MARGINABLE
           MOVE TR-NET-AMOUNT  TO BA-AMOUNT
           MOVE CB-CASH-BAL    TO BA-CASH-BAL
           MOVE CB-SWEEP-BAL   TO BA-SWEEP-BAL
           MOVE CB-MARGIN-DEBIT TO BA-MARGIN-DEBIT
           MOVE CB-SHORT-BAL   TO BA-SHORT-BAL
           CALL 'CSHU2400' USING CSH-BUCKET-PARMS
           IF BA-RESULT = '12'
               MOVE 'CSH-BR-002' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-SIDE' TO ER-FIELD-NAME
               MOVE 'INVALID SIDE OR AMOUNT - NO CASH ALLOCATED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           MOVE BA-CASH-BAL     TO CB-CASH-BAL
           MOVE BA-SWEEP-BAL    TO CB-SWEEP-BAL
           MOVE BA-MARGIN-DEBIT TO CB-MARGIN-DEBIT
           MOVE BA-SHORT-BAL    TO CB-SHORT-BAL
           MOVE BA-FROM-CASH    TO WS-FROM-CASH
           MOVE BA-SWEEP-REDEEM TO WS-FROM-SWEEP MV-SWEEP-REDEEM
           MOVE BA-BUCKET       TO MV-BUCKET
           MOVE BA-MOVE-AMT     TO MV-AMOUNT
      *> SHORT-SALE PROCEEDS ARE A SETTLEMENT CREDIT (TSEL) HELD IN
      *> THE SHORT BUCKET H
           IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
               MOVE 'TBUY' TO MV-TYPE
           ELSE
               MOVE 'TSEL' TO MV-TYPE
           END-IF
           IF BA-RESULT = '04'
      *> RULE CSH-BR-011 A CASH ACCOUNT MAY NOT GO NEGATIVE: THE SHORT-
      *> FALL IS A REG T CUSTOMER CASH FAIL (STL-BR-034)
               MOVE 'CSH-BR-011' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'CB-CASH-BAL' TO ER-FIELD-NAME
               MOVE 'CASH ACCOUNT OVERDRAWN - REG T PAYMENT DUE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       2900-READ-BALANCE.
           MOVE TR-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   INITIALIZE CSH-BALANCE-REC
                   MOVE TR-ACCOUNT-NO TO CB-ACCOUNT-NO
                   MOVE CSH-BALANCE-REC TO CBF-REC
                   WRITE CBF-REC
           END-READ.
       3000-RECORD-MOVE.
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE TR-ACCOUNT-NO TO MV-ACCOUNT-NO
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE CB-LAST-MOVE-DATE
           MOVE 'STL'         TO MV-SOURCE-APP
           MOVE TR-TRADE-ID   TO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           ADD 1 TO WS-MV-CNT
           ADD MV-AMOUNT TO WS-MV-HASH
           MOVE MV-MOVE-ID      TO TR-CASH-MOVE-ID
           MOVE MV-BUCKET       TO TR-CASH-BUCKET
           MOVE MV-AMOUNT       TO TR-CASH-MOVE-AMT
           MOVE MV-SWEEP-REDEEM TO TR-SWEEP-REDEEM
           MOVE MV-BAL-AFTER    TO TR-CASH-BAL-AFTER
           MOVE CB-MARGIN-DEBIT TO TR-MARGIN-DEBIT-AFTER
           MOVE MV-VALUE-DATE   TO TR-CASH-VALUE-DATE
           MOVE 'CSH' TO SP-STAGE
           MOVE 'CM'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE MV-AMOUNT TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           MOVE TR-TRADE-ID TO TMF-KEY
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT
           DISPLAY 'CSHB2200 ' TR-TRADE-ID ' ' MV-MOVE-ID ' '
                   MV-BUCKET ' AMT ' MV-AMOUNT ' SWEEP '
                   MV-SWEEP-REDEEM ' AFTER ' MV-BAL-AFTER.
      *----------------------------------------------------------------*
      *> RULE CTR-BR-021 CANCEL: UNSETTLED ORIGINAL -> PENDING DROPPED,
      *> ZERO MOVE; SETTLED ORIGINAL -> REVERSE ITS CASH MOVE
       4000-CANCEL.
           MOVE WC-TRADE-RECORD TO WS-SAVE-TRADE
           MOVE 'N' TO WS-ORIG-MOVED
           MOVE TR-ORIG-TRADE-ID TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               NOT INVALID KEY
                   IF TR-CASH-MOVE-ID NOT = SPACES
                       MOVE 'Y' TO WS-ORIG-MOVED
                       MOVE TR-CASH-MOVE-AMT TO WS-ORIG-AMT
                       MOVE TR-SWEEP-REDEEM  TO WS-ORIG-SWEEP
                   END-IF
           END-READ
           MOVE WS-SAVE-TRADE TO WC-TRADE-RECORD
           PERFORM 2900-READ-BALANCE
           INITIALIZE CSH-MOVE-REC
           MOVE 'TCXL' TO MV-TYPE
           IF WS-ORIG-MOVED = 'Y'
               COMPUTE MV-AMOUNT = 0 - WS-ORIG-AMT
               IF WS-ORIG-SWEEP > 0
                   ADD WS-ORIG-SWEEP TO CB-SWEEP-BAL
                   COMPUTE CB-CASH-BAL = CB-CASH-BAL + MV-AMOUNT
                                       - WS-ORIG-SWEEP
                   MOVE 'S' TO MV-BUCKET
               ELSE
                   ADD MV-AMOUNT TO CB-CASH-BAL
                   MOVE 'C' TO MV-BUCKET
               END-IF
           ELSE
               MOVE 0 TO MV-AMOUNT
               MOVE 'C' TO MV-BUCKET
           END-IF
           PERFORM 3000-RECORD-MOVE
           PERFORM 4900-REPOSITION.
       4900-REPOSITION.
           MOVE TR-TRADE-ID TO TMF-KEY
           START TRDMAST-FILE KEY IS GREATER THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START.
       8100-HEADERS.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT
           PERFORM 9520-POST-HEADER.
       8200-TRAILERS.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE WS-MV-CNT     TO FH-CTL-COUNT
           MOVE WS-MV-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT
           PERFORM 9530-POST-TRAILER
           MOVE WS-MV-CNT  TO WS-CTL-COUNT
           MOVE WS-MV-HASH TO WS-CTL-AMOUNT.
       COPY WCPOSTP.
       COPY WCPSTD.
