      *================================================================*
      * FEEB3200 - THIRD-PARTY PAYING ACCOUNT                          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEPAYR STEP FP010, DAILY RIGHT AFTER JFEECOLL.           *
      * READS THE FEE COLLECTION RESULT OF THE BUSINESS DATE           *
      * (WCL.FEE.COLLCUR, FEEB3100). EVERY INVOICE LEFT UNCOLLECTED    *
      * (LIQD / ALRT / WOFF) IS TRIED ON THE DESIGNATED PAYING         *
      * ACCOUNT (WCL.FEE.PAYACCT.KSDS, FEE-BR-040 (2)):                *
      *   DESIGNATION IN FORCE (PA-STATUS A, EFFECTIVE ON THE          *
      *   BUSINESS DATE), WRITTEN CONSENT (PA-CONSENT Y), PAYER IN     *
      *   THE SAME HOUSEHOLD AS THE BILLED ACCOUNT, PAYER NOT THE      *
      *   BILLED ACCOUNT;                                              *
      *   FEE-BR-041: AN IRA FEE IS PAID ONLY FROM THE IRA ITSELF -    *
      *   A BILLED IRA ACCOUNT IS NEVER PAID BY ANOTHER ACCOUNT;       *
      *   AVAILABLE ON THE PAYER = CASH IF POSITIVE + SWEEP            *
      *   - PENDING DEBITS (CSH-BR-001); IF ENOUGH, CASH FIRST THEN    *
      *   SWEEP REDEMPTION, MOVEMENT AFEE (NEGATIVE) ON THE PAYER TO   *
      *   WCL.CSH.JFEEPAYR.MOVES(+1), INVOICE -> PD.                   *
      *   OTHERWISE THE INVOICE STAYS OPEN (LIQUIDATION PROPOSAL).     *
      * ONE PR RECORD (FEECPAYR) PER UNCOLLECTED INVOICE TO PRRAW AND  *
      * WCL.FEE.PAYRCUR (FEE DECISION REPORT), FRAMED HD/TL.           *
      * REJECTS: NO WRITTEN CONSENT, OTHER HOUSEHOLD, SELF (SEV 4);    *
      *   IRA BLOCKED, PAYER UNKNOWN / NO BALANCE (SEV 2); PAYER NOT  *
      *   ENOUGH (SEV 2).                                              *
      * RULES : FEE-BR-040, FEE-BR-041, CSH-BR-001                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB3200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT COL-FILE     ASSIGN TO COLLIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT PAY-FILE     ASSIGN TO PAYACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PAF-KEY FILE STATUS IS WS-FS-PA.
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
           SELECT RAW-FILE     ASSIGN TO PRRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO PAYRCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  COL-FILE RECORDING MODE F.
       01  COL-IN                       PIC X(150).
       FD  PAY-FILE.
       01  PAF-REC.
           05  PAF-KEY                  PIC X(10).
           05  FILLER                   PIC X(90).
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
       COPY FEECPAYA.
       COPY FEECPAYR.
       COPY WCSEQLNK.
       01  WS-FS-PA                     PIC X(2).
       01  WS-FS-IV                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-AVAIL                     PIC S9(13)V99 COMP-3.
       01  WS-REDEEM                    PIC S9(13)V99 COMP-3.
       01  WS-FROM-CASH                 PIC S9(13)V99 COMP-3.
       01  WS-HH-BILLED                 PIC X(10).
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-OPEN                PIC 9(7) VALUE 0.
           05  WS-C-PPAY                PIC 9(7) VALUE 0.
           05  WS-C-NOPY                PIC 9(7) VALUE 0.
           05  WS-C-BLKI                PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-C-INSF                PIC 9(7) VALUE 0.
           05  WS-C-DONE                PIC 9(7) VALUE 0.
           05  WS-T-PPAY                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-MV-CNT                PIC 9(9) VALUE 0.
           05  WS-MV-HASH               PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB3200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT COL-FILE PAY-FILE ACCT-FILE
           OPEN I-O INV-FILE BAL-FILE
           OPEN OUTPUT MOVE-FILE RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF (WS-FS-PA NOT = '00' AND WS-FS-PA NOT = '97')
              OR (WS-FS-IV NOT = '00' AND WS-FS-IV NOT = '97')
              OR (WS-FS-CB NOT = '00' AND WS-FS-CB NOT = '97')
              OR WS-FS-AC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PAYACCT/INVOICE/CSHBAL/CLIACCT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8300-MOVE-HEADER
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ COL-FILE INTO COL-IN
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   MOVE COL-IN TO FEE-COLLECT-REC
                   IF COL-IN(1:2) NOT = 'HD'
                      AND COL-IN(1:2) NOT = 'TL'
                      AND CL-BUS-DATE = RX-BUS-DATE
                      AND (CL-RESULT = 'LIQD' OR CL-RESULT = 'ALRT'
                           OR CL-RESULT = 'WOFF')
                       ADD 1 TO WS-C-OPEN
                       PERFORM 2000-ONE-INVOICE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           PERFORM 8400-MOVE-TRAILER
           MOVE WS-T-PPAY TO WS-ED-AMT
           DISPLAY 'FEEB3200 PAYING ACCOUNT ' RX-BUS-DATE
                   ' UNCOLLECTED ' WS-C-OPEN
                   ' PAID BY PAYER ' WS-C-PPAY
           DISPLAY 'FEEB3200 NO DESIGNATION ' WS-C-NOPY
                   ' IRA BLOCKED ' WS-C-BLKI
                   ' DESIGNATION REJECTED ' WS-C-REJ
                   ' PAYER NOT ENOUGH ' WS-C-INSF
                   ' NO LONGER OPEN ' WS-C-DONE
           DISPLAY 'FEEB3200 PAID BY PAYER AMOUNT ' WS-ED-AMT
           CLOSE COL-FILE PAY-FILE ACCT-FILE INV-FILE BAL-FILE
                 MOVE-FILE RAW-FILE CUR-FILE REJECT-FILE
                 AUDHIST-FILE
           MOVE WS-T-PPAY TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-INVOICE.
           INITIALIZE FEE-PAYRES-REC
           MOVE CL-ACCOUNT-NO TO PR-ACCOUNT-NO
           MOVE CL-PERIOD TO PR-PERIOD
           MOVE CL-BILL-TYPE TO PR-BILL-TYPE
           MOVE CL-INVOICE-ID TO PR-INVOICE-ID
           MOVE RX-BUS-DATE TO PR-BUS-DATE
           MOVE CL-RESULT TO PR-COLL-RESULT
           MOVE CL-ACCT-TYPE TO PR-ACCT-TYPE
           MOVE CL-AGE-DAYS TO PR-AGE-DAYS
           MOVE CL-AMOUNT TO PR-AMOUNT
           MOVE RX-RUN-ID TO PR-RUN-ID
           STRING CL-ACCOUNT-NO CL-PERIOD CL-BILL-TYPE
               DELIMITED BY SIZE INTO IVF-KEY
           READ INV-FILE INTO FEE-INVOICE-REC
               INVALID KEY
                   MOVE 'DONE' TO PR-RESULT
                   ADD 1 TO WS-C-DONE
                   PERFORM 4000-WRITE
                   EXIT PARAGRAPH
           END-READ
           IF FI-STATUS NOT = 'IS'
               MOVE 'DONE' TO PR-RESULT
               ADD 1 TO WS-C-DONE
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           MOVE CL-ACCOUNT-NO TO PAF-KEY
           READ PAY-FILE INTO FEE-PAYACCT-REC
               INVALID KEY
                   PERFORM 2800-NO-DESIGNATION
                   EXIT PARAGRAPH
           END-READ
           IF PA-STATUS NOT = 'A'
              OR PA-EFF-DATE > RX-BUS-DATE
              OR (PA-END-DATE NOT = 0
                  AND PA-END-DATE < RX-BUS-DATE)
               PERFORM 2800-NO-DESIGNATION
               EXIT PARAGRAPH
           END-IF
           MOVE PA-PAYER-ACCT TO PR-PAYER-ACCT
      *> RULE FEE-BR-041 IRA FEES ONLY FROM THE IRA ITSELF
           IF CL-ACCT-TYPE = 'IR'
               MOVE 'BLKI' TO PR-RESULT
               ADD 1 TO WS-C-BLKI
               MOVE 'FEE-BR-041' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE 'IRA FEE NOT PAID BY ANOTHER ACCOUNT'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           IF PA-CONSENT NOT = 'Y'
               MOVE 'NOCN' TO PR-RESULT
               PERFORM 2850-BAD-DESIGNATION
               MOVE 'NO WRITTEN CONSENT FOR THE PAYING ACCOUNT'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           IF PA-PAYER-ACCT = CL-ACCOUNT-NO
               MOVE 'SELF' TO PR-RESULT
               PERFORM 2850-BAD-DESIGNATION
               MOVE 'PAYING ACCOUNT IS THE BILLED ACCOUNT'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           PERFORM 3000-HOUSEHOLD
           IF PR-RESULT = 'DIFFH' OR PR-RESULT = 'NOAC'
               EXIT PARAGRAPH
           END-IF
           PERFORM 3200-PAYER-BALANCE.
       2800-NO-DESIGNATION.
           MOVE 'NOPY' TO PR-RESULT
           ADD 1 TO WS-C-NOPY
           PERFORM 4000-WRITE.
       2850-BAD-DESIGNATION.
           ADD 1 TO WS-C-REJ
           MOVE 'FEE-BR-040' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY.
       2900-REJECT.
           MOVE CL-INVOICE-ID TO ER-RECORD-KEY
           MOVE 'PA-PAYER-ACCT' TO ER-FIELD-NAME
           PERFORM 9200-WRITE-REJECT
           PERFORM 4000-WRITE.
       3000-HOUSEHOLD.
           MOVE CL-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE SPACES TO AC-HOUSEHOLD-ID
           END-READ
           MOVE AC-HOUSEHOLD-ID TO WS-HH-BILLED
           MOVE PA-PAYER-ACCT TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'NOAC' TO PR-RESULT
                   ADD 1 TO WS-C-REJ
                   MOVE 'FEE-BR-040' TO ER-RULE-ID
                   MOVE 2 TO ER-SEVERITY
                   MOVE 'PAYING ACCOUNT UNKNOWN' TO ER-MESSAGE
                   PERFORM 2900-REJECT
                   EXIT PARAGRAPH
           END-READ
      *> RULE FEE-BR-040 (2) PAYING ACCOUNT IN THE SAME HOUSEHOLD
           IF AC-HOUSEHOLD-ID NOT = WS-HH-BILLED
              OR WS-HH-BILLED = SPACES
               MOVE 'DIFFH' TO PR-RESULT
               PERFORM 2850-BAD-DESIGNATION
               MOVE 'PAYING ACCOUNT NOT IN THE SAME HOUSEHOLD'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
           END-IF.
       3200-PAYER-BALANCE.
           MOVE PA-PAYER-ACCT TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   MOVE 'NOAC' TO PR-RESULT
                   ADD 1 TO WS-C-REJ
                   MOVE 'FEE-BR-040' TO ER-RULE-ID
                   MOVE 2 TO ER-SEVERITY
                   MOVE 'PAYING ACCOUNT WITHOUT CASH BALANCE'
                     TO ER-MESSAGE
                   PERFORM 2900-REJECT
                   EXIT PARAGRAPH
           END-READ
      *> RULE CSH-BR-001 AVAILABLE = CASH (IF POSITIVE) + SWEEP
      *>                             - PENDING DEBITS
           COMPUTE WS-AVAIL = CB-SWEEP-BAL - CB-PENDING-DEBIT
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO WS-AVAIL
           END-IF
           MOVE WS-AVAIL TO PR-PAYER-AVAIL
           IF WS-AVAIL >= PR-AMOUNT AND PR-AMOUNT > 0
               PERFORM 3300-DEBIT-PAYER
           ELSE
               MOVE 'INSF' TO PR-RESULT
               ADD 1 TO WS-C-INSF
               MOVE 'FEE-BR-040' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE 'PAYING ACCOUNT NOT ENOUGH CASH / SWEEP'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           PERFORM 4000-WRITE.
       3300-DEBIT-PAYER.
      *> RULE FEE-BR-040 (2) CASH FIRST, THEN SWEEP REDEMPTION
           MOVE 0 TO WS-REDEEM
           IF CB-CASH-BAL < PR-AMOUNT
               IF CB-CASH-BAL > 0
                   COMPUTE WS-REDEEM = PR-AMOUNT - CB-CASH-BAL
               ELSE
                   MOVE PR-AMOUNT TO WS-REDEEM
               END-IF
           END-IF
           COMPUTE WS-FROM-CASH = PR-AMOUNT - WS-REDEEM
           SUBTRACT WS-REDEEM FROM CB-SWEEP-BAL
           COMPUTE CB-CASH-BAL = CB-CASH-BAL - PR-AMOUNT + WS-REDEEM
           MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           IF WS-FS-CB NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CSHBAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 3400-RECORD-MOVE
           MOVE 'PD' TO FI-STATUS
           MOVE FEE-INVOICE-REC TO IVF-REC
           REWRITE IVF-REC
           IF WS-FS-IV NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON INVOICE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE WS-FROM-CASH TO PR-FROM-CASH
           MOVE WS-REDEEM TO PR-FROM-SWEEP
           MOVE 'PPAY' TO PR-RESULT
           ADD 1 TO WS-C-PPAY
           ADD PR-AMOUNT TO WS-T-PPAY.
       3400-RECORD-MOVE.
           INITIALIZE CSH-MOVE-REC
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE PA-PAYER-ACCT TO MV-ACCOUNT-NO
           MOVE 'AFEE'        TO MV-TYPE
           MOVE 'C'           TO MV-BUCKET
           COMPUTE MV-AMOUNT = 0 - PR-AMOUNT
           MOVE WS-REDEEM     TO MV-SWEEP-REDEEM
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE
           MOVE 'FEE'         TO MV-SOURCE-APP
           MOVE CL-INVOICE-ID TO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           MOVE MV-MOVE-ID TO PR-MOVE-ID
           ADD 1 TO WS-MV-CNT
           ADD MV-AMOUNT TO WS-MV-HASH.
       4000-WRITE.
           EVALUATE PR-RESULT
               WHEN 'PPAY' MOVE '1' TO PR-SORT-SEQ
               WHEN 'BLKI'
               WHEN 'NOCN'
               WHEN 'DIFFH'
               WHEN 'SELF'
               WHEN 'NOAC' MOVE '2' TO PR-SORT-SEQ
               WHEN OTHER  MOVE '3' TO PR-SORT-SEQ
           END-EVALUATE
           WRITE RAW-OUT FROM FEE-PAYRES-REC
           WRITE CUR-OUT FROM FEE-PAYRES-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'PAYRES'      TO FH-CTL-FILE-ID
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
           MOVE 'PAYRES'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-OPEN     TO FH-CTL-COUNT
           MOVE WS-T-PPAY     TO FH-CTL-HASH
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
