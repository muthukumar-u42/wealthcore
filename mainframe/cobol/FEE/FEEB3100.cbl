      *================================================================*
      * FEEB3100 - FEE DEBIT (COLLECTION)                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEECOLL STEP FC010, DAILY AFTER THE INVOICE EXTRACT.      *
      * EVERY OPEN INVOICE (FI-STATUS IS) ISSUED BEFORE THE BUSINESS   *
      * DATE (FIRST BUSINESS DAY AFTER THE INVOICE, JFEECOLL):         *
      *   BILL (POSITIVE AMOUNT, BILL TYPE Q / N / OTHER):             *
      *     1 CASH / SWEEP OF THE BILLED ACCOUNT (FEE-BR-040):         *
      *       AVAILABLE = CASH IF POSITIVE + SWEEP - PENDING DEBITS;   *
      *       CASH FIRST, THEN SWEEP REDEMPTION; MOVEMENT AFEE         *
      *       (NEGATIVE) TO WCL.CSH.JFEECOLL.MOVES(+1); INVOICE -> PD. *
      *     2 THE DESIGNATED PAYING ACCOUNT IS FEEB3200.               *
      *     3 NOT ENOUGH: LIQUIDATION PROPOSAL (LIQD, SHORTFALL),      *
      *       INVOICE STAYS IS AND IS TRIED AGAIN ON LATER DAYS.       *
      *   REFUND / CREDIT (NEGATIVE AMOUNT): LEFT TO FEEB3300 (RFND).  *
      * UNCOLLECTED BILLS: 30 DAYS OR MORE AFTER ISSUE -> ADVISOR      *
      *   ALERT (ALRT, SEV 2); 60 DAYS OR MORE -> WRITE-OFF REVIEW     *
      *   (WOFF, SEV 4) (FEE-BR-040).                                  *
      * ONE CL RECORD (FEECCOLL) PER INVOICE TO CLRAW AND              *
      * WCL.FEE.COLLCUR (FEE DECISION REPORT), FRAMED HD/TL.           *
      * REJECTS: BILLED ACCOUNT UNKNOWN OR WITHOUT A CASH BALANCE      *
      *   (SEV 4), NOT ENOUGH CASH / SWEEP (SEV 2).                    *
      * RULES : FEE-BR-040, FEE-BR-041, CSH-BR-001                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB3100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT INV-FILE     ASSIGN TO INVOICE
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS IVF-KEY FILE STATUS IS WS-FS-IV.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT MOVE-FILE    ASSIGN TO MOVES
               ORGANIZATION IS SEQUENTIAL.
           SELECT RAW-FILE     ASSIGN TO CLRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO COLLCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  INV-FILE.
       01  IVF-REC.
           05  IVF-KEY                  PIC X(17).
           05  FILLER                   PIC X(133).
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
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(150).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(150).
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
       COPY FEECINVC.
       COPY FEECCOLL.
       COPY WCSEQLNK.
       01  WS-FS-IV                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-IV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-AVAIL                     PIC S9(13)V99 COMP-3.
       01  WS-REDEEM                    PIC S9(13)V99 COMP-3.
       01  WS-FROM-CASH                 PIC S9(13)V99 COMP-3.
       01  WS-AGE                       PIC S9(5) COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-OPEN                PIC 9(7) VALUE 0.
           05  WS-C-PAID                PIC 9(7) VALUE 0.
           05  WS-C-LIQD                PIC 9(7) VALUE 0.
           05  WS-C-ALRT                PIC 9(7) VALUE 0.
           05  WS-C-WOFF                PIC 9(7) VALUE 0.
           05  WS-C-RFND                PIC 9(7) VALUE 0.
           05  WS-T-PAID                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-OPEN                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-MV-CNT                PIC 9(9) VALUE 0.
           05  WS-MV-HASH               PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB3100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O INV-FILE BAL-FILE
           OPEN INPUT ACCT-FILE
           OPEN OUTPUT MOVE-FILE RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF (WS-FS-IV NOT = '00' AND WS-FS-IV NOT = '97')
              OR (WS-FS-CB NOT = '00' AND WS-FS-CB NOT = '97')
              OR WS-FS-AC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON INVOICE/CSHBAL/CLIACCT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8300-MOVE-HEADER
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-IV-EOF = 'Y'
               READ INV-FILE NEXT INTO FEE-INVOICE-REC
                   AT END MOVE 'Y' TO WS-IV-EOF
               END-READ
               IF WS-IV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF FI-STATUS = 'IS'
                      AND FI-ISSUE-DATE < RX-BUS-DATE
                       ADD 1 TO WS-C-OPEN
                       PERFORM 2000-ONE-INVOICE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           PERFORM 8400-MOVE-TRAILER
           MOVE WS-T-PAID TO WS-ED-AMT
           DISPLAY 'FEEB3100 FEE COLLECTION ' RX-BUS-DATE
                   ' OPEN INVOICES DUE ' WS-C-OPEN
                   ' COLLECTED ' WS-C-PAID
           DISPLAY 'FEEB3100 LIQUIDATION PROPOSALS ' WS-C-LIQD
                   ' ADVISOR ALERTS ' WS-C-ALRT
                   ' WRITE-OFF REVIEWS ' WS-C-WOFF
                   ' REFUNDS LEFT ' WS-C-RFND
           DISPLAY 'FEEB3100 COLLECTED AMOUNT ' WS-ED-AMT
           CLOSE INV-FILE BAL-FILE ACCT-FILE MOVE-FILE RAW-FILE
                 CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-PAID TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-INVOICE.
           INITIALIZE FEE-COLLECT-REC
           MOVE FI-ACCOUNT-NO TO CL-ACCOUNT-NO
           MOVE FI-PERIOD TO CL-PERIOD
           MOVE FI-BILL-TYPE TO CL-BILL-TYPE
           MOVE FI-INVOICE-ID TO CL-INVOICE-ID
           MOVE FI-HOUSEHOLD-ID TO CL-HOUSEHOLD-ID
           MOVE RX-BUS-DATE TO CL-BUS-DATE
           MOVE FI-ISSUE-DATE TO CL-ISSUE-DATE
           MOVE FI-AMOUNT TO CL-AMOUNT
           MOVE RX-RUN-ID TO CL-RUN-ID
           COMPUTE WS-AGE = FUNCTION INTEGER-OF-DATE(RX-BUS-DATE)
                   - FUNCTION INTEGER-OF-DATE(FI-ISSUE-DATE)
           MOVE WS-AGE TO CL-AGE-DAYS
           IF FI-AMOUNT < 0
               ADD 1 TO WS-C-RFND
               MOVE 'RFND' TO CL-RESULT
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           MOVE FI-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   PERFORM 2900-NO-ACCOUNT
                   EXIT PARAGRAPH
           END-READ
           MOVE AC-ACCT-TYPE TO CL-ACCT-TYPE
           MOVE FI-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   PERFORM 2900-NO-ACCOUNT
                   EXIT PARAGRAPH
           END-READ
      *> RULE CSH-BR-001 AVAILABLE = CASH (IF POSITIVE) + SWEEP
      *>                             - PENDING DEBITS
           COMPUTE WS-AVAIL = CB-SWEEP-BAL - CB-PENDING-DEBIT
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO WS-AVAIL
           END-IF
           MOVE WS-AVAIL TO CL-AVAILABLE
           IF WS-AVAIL >= FI-AMOUNT AND FI-AMOUNT > 0
               PERFORM 3000-DEBIT
           ELSE
               PERFORM 3500-UNCOLLECTED
           END-IF
           PERFORM 4000-WRITE.
       2900-NO-ACCOUNT.
           MOVE 'LIQD' TO CL-RESULT
           MOVE FI-AMOUNT TO CL-SHORTFALL
           ADD 1 TO WS-C-LIQD
           ADD FI-AMOUNT TO WS-T-OPEN
           MOVE 'FEE-BR-040' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE FI-ACCOUNT-NO TO ER-RECORD-KEY
           MOVE 'FI-ACCOUNT-NO' TO ER-FIELD-NAME
           MOVE 'BILLED ACCOUNT UNKNOWN OR WITHOUT CASH BALANCE'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT
           PERFORM 4000-WRITE.
       3000-DEBIT.
      *> RULE FEE-BR-040 (1) CASH FIRST, THEN SWEEP REDEMPTION
           MOVE 0 TO WS-REDEEM
           IF CB-CASH-BAL < FI-AMOUNT
               IF CB-CASH-BAL > 0
                   COMPUTE WS-REDEEM = FI-AMOUNT - CB-CASH-BAL
               ELSE
                   MOVE FI-AMOUNT TO WS-REDEEM
               END-IF
           END-IF
           COMPUTE WS-FROM-CASH = FI-AMOUNT - WS-REDEEM
           SUBTRACT WS-REDEEM FROM CB-SWEEP-BAL
           COMPUTE CB-CASH-BAL = CB-CASH-BAL - FI-AMOUNT + WS-REDEEM
           MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           IF WS-FS-CB NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CSHBAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 3100-RECORD-MOVE
           MOVE 'PD' TO FI-STATUS
           MOVE FEE-INVOICE-REC TO IVF-REC
           REWRITE IVF-REC
           IF WS-FS-IV NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON INVOICE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE WS-FROM-CASH TO CL-FROM-CASH
           MOVE WS-REDEEM TO CL-FROM-SWEEP
           MOVE 'PAID' TO CL-RESULT
           ADD 1 TO WS-C-PAID
           ADD FI-AMOUNT TO WS-T-PAID.
       3100-RECORD-MOVE.
           INITIALIZE CSH-MOVE-REC
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE FI-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE 'AFEE'        TO MV-TYPE
           MOVE 'C'           TO MV-BUCKET
           COMPUTE MV-AMOUNT = 0 - FI-AMOUNT
           MOVE WS-REDEEM     TO MV-SWEEP-REDEEM
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE
           MOVE 'FEE'         TO MV-SOURCE-APP
           MOVE FI-INVOICE-ID TO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           MOVE MV-MOVE-ID TO CL-MOVE-ID
           ADD 1 TO WS-MV-CNT
           ADD MV-AMOUNT TO WS-MV-HASH.
       3500-UNCOLLECTED.
           COMPUTE CL-SHORTFALL = FI-AMOUNT - WS-AVAIL
           IF CL-SHORTFALL < 0
               MOVE 0 TO CL-SHORTFALL
           END-IF
           ADD FI-AMOUNT TO WS-T-OPEN
           MOVE 'FEE-BR-040' TO ER-RULE-ID
           MOVE FI-INVOICE-ID TO ER-RECORD-KEY
           MOVE 'FI-AMOUNT' TO ER-FIELD-NAME
           IF WS-AGE >= 60
               MOVE 'WOFF' TO CL-RESULT
               ADD 1 TO WS-C-WOFF
               MOVE 4 TO ER-SEVERITY
               MOVE 'FEE UNCOLLECTED 60 DAYS - WRITE-OFF REVIEW'
                 TO ER-MESSAGE
           ELSE
               IF WS-AGE >= 30
                   MOVE 'ALRT' TO CL-RESULT
                   ADD 1 TO WS-C-ALRT
                   MOVE 2 TO ER-SEVERITY
                   MOVE 'FEE UNCOLLECTED 30 DAYS - ADVISOR ALERT'
                     TO ER-MESSAGE
               ELSE
                   MOVE 'LIQD' TO CL-RESULT
                   ADD 1 TO WS-C-LIQD
                   MOVE 2 TO ER-SEVERITY
                   MOVE 'NOT ENOUGH CASH / SWEEP - LIQUIDATION PROPOSAL'
                     TO ER-MESSAGE
               END-IF
           END-IF
           PERFORM 9200-WRITE-REJECT.
       4000-WRITE.
           EVALUATE CL-RESULT
               WHEN 'PAID' MOVE '1' TO CL-SORT-SEQ
               WHEN 'LIQD'
               WHEN 'ALRT'
               WHEN 'WOFF' MOVE '2' TO CL-SORT-SEQ
               WHEN OTHER  MOVE '3' TO CL-SORT-SEQ
           END-EVALUATE
           WRITE RAW-OUT FROM FEE-COLLECT-REC
           WRITE CUR-OUT FROM FEE-COLLECT-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'COLLECT'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '0' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'COLLECT'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-OPEN     TO FH-CTL-COUNT
           MOVE WS-T-PAID     TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8300-MOVE-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT.
       8400-MOVE-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-MV-CNT     TO FH-CTL-COUNT
           MOVE WS-MV-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT.
       COPY WCPSTD.
