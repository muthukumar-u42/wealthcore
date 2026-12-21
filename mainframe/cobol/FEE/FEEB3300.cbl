      *================================================================*
      * FEEB3300 - FEE REFUNDS                                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEFREF STEP FR010, DAILY AFTER JFEEPAYR.                 *
      * EVERY OPEN REFUND / CREDIT INVOICE (FI-STATUS IS, NEGATIVE     *
      * AMOUNT, E.G. TERMINATION REFUND BILL TYPE T FROM FEEB2400,     *
      * FEE-BR-031) ISSUED BEFORE THE BUSINESS DATE:                   *
      *   BILL TYPE T: THE QUARTER BILL OF THE SAME ACCOUNT AND        *
      *   PERIOD (BILL TYPE Q, ELSE N) MUST BE PAID (PD). WHEN THE     *
      *   BILL WAS NEVER COLLECTED THE REFUND IS HELD (HOLD, SEV 2)    *
      *   AND TRIED AGAIN ON LATER DAYS;                               *
      *   THE REFUND IS CREDITED TO THE SWEEP BALANCE OF THE ACCOUNT   *
      *   (ALSO WHEN THE ACCOUNT IS CLOSED: THE CLOSING PAYOUT OF CSH  *
      *   RETURNS IT), MOVEMENT AFEE (POSITIVE) TO                     *
      *   WCL.CSH.JFEEFREF.MOVES(+1); REFUND INVOICE -> PD.            *
      * ONE RF RECORD (FEECRFND) PER REFUND INVOICE TO RFRAW AND       *
      * WCL.FEE.RFNDCUR (FEE DECISION REPORT), FRAMED HD/TL.           *
      * REJECTS: ACCOUNT UNKNOWN OR WITHOUT A CASH BALANCE (SEV 4),    *
      *   QUARTER BILL NOT PAID (SEV 2).                               *
      * RULES : FEE-BR-031, FEE-BR-040                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB3300.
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
           SELECT RAW-FILE     ASSIGN TO RFRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO RFNDCUR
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
       COPY FEECRFND.
       COPY WCSEQLNK.
       01  WS-FS-IV                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-IV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-ORIG-FOUND                PIC X(1).
       01  WS-ORIG-STATUS               PIC X(2).
       01  WS-SAVE-KEY                  PIC X(17).
       01  WS-SAVE-INV                  PIC X(150).
       01  WS-REFUND                    PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-OPEN                PIC 9(7) VALUE 0.
           05  WS-C-RFND                PIC 9(7) VALUE 0.
           05  WS-C-HOLD                PIC 9(7) VALUE 0.
           05  WS-T-RFND                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-MV-CNT                PIC 9(9) VALUE 0.
           05  WS-MV-HASH               PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB3300' TO WS-PGM-ID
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
                      AND FI-AMOUNT < 0
                      AND FI-ISSUE-DATE < RX-BUS-DATE
                       ADD 1 TO WS-C-OPEN
                       PERFORM 2000-ONE-REFUND
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           PERFORM 8400-MOVE-TRAILER
           MOVE WS-T-RFND TO WS-ED-AMT
           DISPLAY 'FEEB3300 FEE REFUNDS ' RX-BUS-DATE
                   ' OPEN REFUNDS DUE ' WS-C-OPEN
                   ' CREDITED ' WS-C-RFND
                   ' HELD ' WS-C-HOLD
           DISPLAY 'FEEB3300 REFUNDED AMOUNT ' WS-ED-AMT
           CLOSE INV-FILE BAL-FILE ACCT-FILE MOVE-FILE RAW-FILE
                 CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-RFND TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-REFUND.
           INITIALIZE FEE-REFUND-REC
           MOVE FI-ACCOUNT-NO TO RF-ACCOUNT-NO
           MOVE FI-PERIOD TO RF-PERIOD
           MOVE FI-BILL-TYPE TO RF-BILL-TYPE
           MOVE FI-INVOICE-ID TO RF-INVOICE-ID
           MOVE FI-HOUSEHOLD-ID TO RF-HOUSEHOLD-ID
           MOVE RX-BUS-DATE TO RF-BUS-DATE
           MOVE FI-ISSUE-DATE TO RF-ISSUE-DATE
           MOVE FI-AMOUNT TO RF-AMOUNT
           MOVE RX-RUN-ID TO RF-RUN-ID
           COMPUTE WS-REFUND = 0 - FI-AMOUNT
           MOVE FI-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   PERFORM 2900-HOLD-NO-ACCOUNT
                   EXIT PARAGRAPH
           END-READ
           MOVE AC-ACCT-TYPE TO RF-ACCT-TYPE
           MOVE AC-STATUS TO RF-ACCT-STATUS
           MOVE FI-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   PERFORM 2900-HOLD-NO-ACCOUNT
                   EXIT PARAGRAPH
           END-READ
           IF FI-BILL-TYPE = 'T'
               PERFORM 2500-ORIGINAL-BILL
               MOVE WS-ORIG-STATUS TO RF-ORIG-STATUS
      *> RULE FEE-BR-031 A TERMINATION REFUND RETURNS A FEE THAT WAS
      *>                             COLLECTED
               IF WS-ORIG-FOUND = 'Y' AND WS-ORIG-STATUS NOT = 'PD'
                   MOVE 'HOLD' TO RF-RESULT
                   ADD 1 TO WS-C-HOLD
                   MOVE 'FEE-BR-031' TO ER-RULE-ID
                   MOVE 2 TO ER-SEVERITY
                   MOVE FI-INVOICE-ID TO ER-RECORD-KEY
                   MOVE 'FI-STATUS' TO ER-FIELD-NAME
                   MOVE 'QUARTER BILL NOT PAID - REFUND HELD'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   PERFORM 4000-WRITE
                   EXIT PARAGRAPH
               END-IF
           END-IF
           PERFORM 3000-CREDIT
           PERFORM 4000-WRITE.
       2500-ORIGINAL-BILL.
           MOVE FEE-INVOICE-REC TO WS-SAVE-INV
           MOVE IVF-KEY TO WS-SAVE-KEY
           MOVE 'N' TO WS-ORIG-FOUND
           MOVE SPACES TO WS-ORIG-STATUS
           STRING FI-ACCOUNT-NO FI-PERIOD 'Q'
               DELIMITED BY SIZE INTO IVF-KEY
           READ INV-FILE
               NOT INVALID KEY
                   MOVE 'Y' TO WS-ORIG-FOUND
           END-READ
           IF WS-ORIG-FOUND = 'N'
               STRING FI-ACCOUNT-NO FI-PERIOD 'N'
                   DELIMITED BY SIZE INTO IVF-KEY
               READ INV-FILE
                   NOT INVALID KEY
                       MOVE 'Y' TO WS-ORIG-FOUND
               END-READ
           END-IF
           IF WS-ORIG-FOUND = 'Y'
               MOVE IVF-REC TO FEE-INVOICE-REC
               MOVE FI-STATUS TO WS-ORIG-STATUS
           END-IF
           MOVE WS-SAVE-INV TO FEE-INVOICE-REC
           MOVE WS-SAVE-KEY TO IVF-KEY.
      *> RANDOM READS ABOVE MOVE THE SEQUENTIAL POSITION: REPOSITION
      *> SO THE NEXT SEQUENTIAL READ RETURNS THE FOLLOWING INVOICE
           START INV-FILE KEY > IVF-KEY
               INVALID KEY MOVE 'Y' TO WS-IV-EOF
           END-START
       2900-HOLD-NO-ACCOUNT.
           MOVE 'HOLD' TO RF-RESULT
           ADD 1 TO WS-C-HOLD
           MOVE 'FEE-BR-040' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE FI-ACCOUNT-NO TO ER-RECORD-KEY
           MOVE 'FI-ACCOUNT-NO' TO ER-FIELD-NAME
           MOVE 'REFUND ACCOUNT UNKNOWN OR WITHOUT CASH BALANCE'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT
           PERFORM 4000-WRITE.
       3000-CREDIT.
           ADD WS-REFUND TO CB-SWEEP-BAL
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
           MOVE WS-REFUND TO RF-REFUND
           MOVE CB-SWEEP-BAL TO RF-SWEEP-AFTER
           MOVE 'RFND' TO RF-RESULT
           ADD 1 TO WS-C-RFND
           ADD WS-REFUND TO WS-T-RFND.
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
           MOVE WS-REFUND     TO MV-AMOUNT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE
           MOVE 'FEE'         TO MV-SOURCE-APP
           MOVE FI-INVOICE-ID TO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           MOVE MV-MOVE-ID TO RF-MOVE-ID
           ADD 1 TO WS-MV-CNT
           ADD MV-AMOUNT TO WS-MV-HASH.
       4000-WRITE.
           IF RF-RESULT = 'RFND'
               MOVE '1' TO RF-SORT-SEQ
           ELSE
               MOVE '2' TO RF-SORT-SEQ
           END-IF
           WRITE RAW-OUT FROM FEE-REFUND-REC
           WRITE CUR-OUT FROM FEE-REFUND-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'REFUND'      TO FH-CTL-FILE-ID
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
           MOVE 'REFUND'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-OPEN     TO FH-CTL-COUNT
           MOVE WS-T-RFND     TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '3' TO RAW-OUT(150:1)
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
