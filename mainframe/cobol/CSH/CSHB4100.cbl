      *================================================================*
      * CSHB4100 - EOD MARGIN DEBIT ROLL                               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHMRGN STEP CM010 (EOD 20:22 ET: AFTER THE SWEEP, BEFORE *
      * THE ACCRUALS SO CSHB4200 ACCRUES ON THE ROLLED DEBIT).         *
      * CSHB2200 ALREADY BOOKS SETTLED BUYS TO THE MARGIN BUCKET; THIS *
      * STEP NORMALISES WHAT NON-TRADE MOVEMENTS (FEES, WIRES, ACH,    *
      * JOURNALS, INTEREST) LEFT IN THE CASH BUCKET:                   *
      *  MARGIN ACCOUNT, CASH < 0           -> DEBIT ROLLED INTO THE   *
      *                                         MARGIN BUCKET (MDRL)   *
      *  MARGIN DEBIT > 0, FREE CASH > 0    -> CASH PAYS THE DEBIT     *
      *                                         DOWN (MPAY)            *
      *  MARGIN DEBIT > 0, SWEEP > 0        -> SWEEP REDEEMED TO PAY   *
      *                                         IT DOWN (MPYS, BR-010) *
      *  NON-MARGIN ACCOUNT (OR NO MARGIN   -> NOT ROLLED: REJECT RC 4 *
      *  AGREEMENT), CASH < 0                  FOR THE MARGIN DESK     *
      * NO GL: BOTH BUCKETS ARE CLIENT BALANCES IN THIS MODEL; THE     *
      * 15C3-3 RECLASS IS THE CSHB7300 FREE-CREDIT FILE TO GLX.        *
      * RESTART: FROM THE TOP (A ROLLED ACCOUNT HAS NOTHING LEFT).     *
      * READ: CLIACCT  I-O: CSHBAL  OUT: MOVES(+1)                     *
      * RULES : CSH-BR-002, CSH-BR-003, CSH-BR-010, CSH-BR-021         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB4100.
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
       01  WS-CHANGED                   PIC X(1).
       01  WS-MV-CNT                    PIC 9(9) VALUE 0.
       01  WS-MV-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-ROLL-TOT                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-PAY-TOT                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-DEBIT-TOT                 PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-UNROLL-TOT                PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-ED-AMT                    PIC -(13)9.99.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY WCSEQLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB4100' TO WS-PGM-ID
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
                   ADD CB-MARGIN-DEBIT TO WS-DEBIT-TOT
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           MOVE WS-ROLL-TOT TO WS-ED-AMT
           DISPLAY 'CSHB4100 ROLLED   ' WS-ED-AMT
           MOVE WS-PAY-TOT TO WS-ED-AMT
           DISPLAY 'CSHB4100 PAID     ' WS-ED-AMT
           MOVE WS-UNROLL-TOT TO WS-ED-AMT
           DISPLAY 'CSHB4100 UNROLLED ' WS-ED-AMT
           MOVE WS-DEBIT-TOT TO WS-ED-AMT
           DISPLAY 'CSHB4100 MARGIN DEBIT TOTAL ' WS-ED-AMT
           CLOSE BAL-FILE ACCT-FILE MOVE-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-ACCOUNT.
           IF CB-CASH-BAL NOT < 0 AND CB-MARGIN-DEBIT NOT > 0
               EXIT PARAGRAPH
           END-IF
           MOVE CB-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'CSH-BR-003'  TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'CASH BALANCE WITH NO CLI ACCOUNT - NOT ROLLED'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           MOVE 'N' TO WS-CHANGED
      *> RULE CSH-BR-002 ONLY A MARGIN ACCOUNT MAY CARRY A MARGIN DEBIT
           IF CB-CASH-BAL < 0
               IF AC-MARGIN AND AC-MARGIN-AGREEMENT = 'Y'
                   COMPUTE WS-AMT = 0 - CB-CASH-BAL
                   ADD WS-AMT TO CB-MARGIN-DEBIT
                   MOVE 0 TO CB-CASH-BAL
                   MOVE 'MDRL' TO MV-TYPE
                   ADD WS-AMT TO WS-ROLL-TOT
                   PERFORM 3000-RECORD-MOVE
               ELSE
                   COMPUTE WS-AMT = 0 - CB-CASH-BAL
                   ADD WS-AMT TO WS-UNROLL-TOT
                   MOVE WS-AMT TO WS-ED-AMT
                   MOVE 'CSH-BR-002'  TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'AC-ACCT-TYPE' TO ER-FIELD-NAME
                   MOVE AC-ACCT-TYPE  TO ER-FIELD-VALUE
                   MOVE SPACES TO ER-MESSAGE
                   STRING 'CASH DEBIT ' WS-ED-AMT
                          ' NOT ROLLED: NO MARGIN ACCOUNT/AGREEMENT'
                       DELIMITED BY SIZE INTO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-IF
      *> RULE CSH-BR-021 FREE CASH PAYS THE SETTLED MARGIN DEBIT DOWN
           IF CB-MARGIN-DEBIT > 0 AND CB-CASH-BAL > 0
               MOVE CB-CASH-BAL TO WS-AMT
               IF WS-AMT > CB-MARGIN-DEBIT
                   MOVE CB-MARGIN-DEBIT TO WS-AMT
               END-IF
               SUBTRACT WS-AMT FROM CB-CASH-BAL CB-MARGIN-DEBIT
               MOVE 'MPAY' TO MV-TYPE
               ADD WS-AMT TO WS-PAY-TOT
               PERFORM 3000-RECORD-MOVE
           END-IF
      *> RULE CSH-BR-010 SWEEP IS REDEEMED BEFORE A MARGIN DEBIT STANDS
           IF CB-MARGIN-DEBIT > 0 AND CB-SWEEP-BAL > 0
               MOVE CB-SWEEP-BAL TO WS-AMT
               IF WS-AMT > CB-MARGIN-DEBIT
                   MOVE CB-MARGIN-DEBIT TO WS-AMT
               END-IF
               SUBTRACT WS-AMT FROM CB-SWEEP-BAL CB-MARGIN-DEBIT
               MOVE 'MPYS' TO MV-TYPE
               ADD WS-AMT TO WS-PAY-TOT
               PERFORM 3000-RECORD-MOVE
           END-IF
           IF WS-CHANGED = 'Y'
               MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
               MOVE CSH-BALANCE-REC TO CBF-REC
               REWRITE CBF-REC
               IF WS-FS-CB NOT = '00'
                   MOVE 'U0102' TO RX-ABEND-CODE
                   MOVE 'REWRITE FAILED ON CSHBAL' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
           END-IF.
       3000-RECORD-MOVE.
           MOVE 'Y' TO WS-CHANGED
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SPACES TO MV-MOVE-ID
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE CB-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE 'M'           TO MV-BUCKET
      *> MDRL: +AMOUNT MOVES INTO THE MARGIN BUCKET (DEBIT GROWS);
      *> MPAY/MPYS: -AMOUNT (DEBIT REDUCED); SWEEP REDEEMED FOR MPYS
           IF MV-TYPE = 'MDRL'
               MOVE WS-AMT TO MV-AMOUNT
           ELSE
               COMPUTE MV-AMOUNT = 0 - WS-AMT
           END-IF
           IF MV-TYPE = 'MPYS'
               MOVE WS-AMT TO MV-SWEEP-REDEEM
           ELSE
               MOVE 0 TO MV-SWEEP-REDEEM
           END-IF
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE
           MOVE 'CSH'         TO MV-SOURCE-APP
           MOVE SPACES        TO MV-SOURCE-REF
           STRING 'MRGROLL ' RX-BUS-DATE DELIMITED BY SIZE
               INTO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           ADD 1 TO WS-MV-CNT WS-WRITE-CNT WS-CTL-COUNT
           ADD MV-AMOUNT TO WS-MV-HASH
           ADD WS-AMT TO WS-CTL-AMOUNT
           MOVE MV-AMOUNT TO WS-ED-AMT
           DISPLAY 'CSHB4100 ' CB-ACCOUNT-NO ' ' MV-TYPE ' '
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
