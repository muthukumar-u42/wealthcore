      *================================================================*
      * FEEB4300 - PAPER STATEMENT FEE                                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEPAPR STEP FP010, DAILY.                                *
      * FEE-BR-050: PAPER-STATEMENT FEE 2.00 PER MONTH WITHOUT         *
      * E-DELIVERY (AC-EDELIVERY NOT Y).                               *
      * ASSESSED ON THE LAST BUSINESS DAY OF THE MONTH (WCBUSDT        *
      * BD-MONTH-END-FLAG Y) FOR EVERY OPEN ACCOUNT EXCEPT HOUSE       *
      * ACCOUNTS (AC-ACCT-TYPE HO) OPENED ON OR BEFORE THAT DAY:       *
      * E-DELIVERY -> EDEL (NO FEE), OTHERWISE 2.00.                   *
      * ON OTHER DAYS THE FEES OF EARLIER MONTHS THAT COULD NOT BE     *
      * COLLECTED (LEDGER STATUS INSF, PERIOD BEFORE THE CURRENT      *
      * MONTH) ARE TRIED AGAIN; EACH UNCOLLECTED MONTH IS A SEPARATE   *
      * LEDGER ENTRY.                                                  *
      * LEDGER WCL.FEE.ACCTFEE.KSDS (FEECACEF, KEY ACCOUNT + PAPR +    *
      * YYYYMM): CHRG / EDEL ARE FINAL (RERUN ON MONTH END -> DUP),    *
      * INSF IS RETRIED.                                               *
      * AN ACCOUNT CLOSED BEFORE THE FEE WAS COLLECTED IS NOT CHARGED  *
      * (LEDGER CLOS).                                                 *
      * CHARGE: AVAILABLE = CASH IF POSITIVE + SWEEP - PENDING DEBITS  *
      * (CSH-BR-001); CASH FIRST, THEN SWEEP REDEMPTION; MOVEMENT      *
      * AFEE (NEGATIVE) TO WCL.CSH.JFEEPAPR.MOVES(+1).                 *
      * ONE AR RECORD (FEECACFR) PER DECISION TO PRRAW AND             *
      * WCL.FEE.PAPRCUR (FEE DECISION REPORT), FRAMED HD/TL.           *
      * REJECTS: ACCOUNT WITHOUT A CASH BALANCE (SEV 4), NOT ENOUGH    *
      *   CASH / SWEEP (SEV 2).                                        *
      * RULES : FEE-BR-050, CSH-BR-001                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB4300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT LEDG-FILE    ASSIGN TO ACCTFEE
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS AEF-KEY FILE STATUS IS WS-FS-AE.
           SELECT BUSDT-FILE   ASSIGN TO BUSDT
               ORGANIZATION IS SEQUENTIAL.
           SELECT MOVE-FILE    ASSIGN TO MOVES
               ORGANIZATION IS SEQUENTIAL.
           SELECT RAW-FILE     ASSIGN TO PRRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO PAPRCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  LEDG-FILE.
       01  AEF-REC.
           05  AEF-KEY                  PIC X(20).
           05  FILLER                   PIC X(100).
       FD  BUSDT-FILE RECORDING MODE F.
       01  BUSDT-IN                     PIC X(80).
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
       COPY WCBUSDT.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY FEECACEF.
       COPY FEECACFR.
       COPY WCSEQLNK.
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-AE                     PIC X(2).
       01  WS-AC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-AE-EOF                    PIC X(1).
       01  WS-MONTH-END                 PIC X(1) VALUE 'N'.
       01  WS-RETRY                     PIC X(1).
       01  WS-LEDG-FOUND                PIC X(1).
       01  WS-PERIOD                    PIC X(6).
       01  WS-FEE-PERIOD                PIC X(6).
       01  WS-FEE                       PIC S9(7)V99 COMP-3 VALUE 2.00.
       01  WS-SAVE-KEY                  PIC X(10).
       01  WS-AVAIL                     PIC S9(13)V99 COMP-3.
       01  WS-REDEEM                    PIC S9(13)V99 COMP-3.
       01  WS-FROM-CASH                 PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-CHRG                PIC 9(7) VALUE 0.
           05  WS-C-EDEL                PIC 9(7) VALUE 0.
           05  WS-C-CLOS                PIC 9(7) VALUE 0.
           05  WS-C-INSF                PIC 9(7) VALUE 0.
           05  WS-C-DUP                 PIC 9(7) VALUE 0.
           05  WS-C-NOAC                PIC 9(7) VALUE 0.
           05  WS-T-CHRG                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-MV-CNT                PIC 9(9) VALUE 0.
           05  WS-MV-HASH               PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB4300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACCT-FILE BUSDT-FILE
           OPEN I-O BAL-FILE LEDG-FILE
           OPEN OUTPUT MOVE-FILE RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00'
              OR (WS-FS-CB NOT = '00' AND WS-FS-CB NOT = '97')
              OR (WS-FS-AE NOT = '00' AND WS-FS-AE NOT = '97')
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT/CSHBAL/ACCTFEE'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           READ BUSDT-FILE INTO WC-BUSDT-REC
               AT END INITIALIZE WC-BUSDT-REC
           END-READ
           IF BD-MONTH-END-FLAG = 'Y'
              AND BD-CURR-DATE = RX-BUS-DATE
               MOVE 'Y' TO WS-MONTH-END
           END-IF
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           PERFORM 8300-MOVE-HEADER
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-AC-EOF = 'Y'
               READ ACCT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-AC-EOF
               END-READ
               IF WS-AC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AC-ACCT-TYPE NOT = 'HO'
                       PERFORM 2000-ONE-ACCOUNT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           PERFORM 8400-MOVE-TRAILER
           MOVE WS-T-CHRG TO WS-ED-AMT
           DISPLAY 'FEEB4300 PAPER STATEMENT FEE ' RX-BUS-DATE
                   ' MONTH ' WS-PERIOD ' MONTH-END ' WS-MONTH-END
                   ' DECISIONS ' WS-C-ACCT
           DISPLAY 'FEEB4300 CHARGED ' WS-C-CHRG
                   ' E-DELIVERY ' WS-C-EDEL
                   ' NOT ENOUGH ' WS-C-INSF
                   ' ALREADY DECIDED ' WS-C-DUP
                   ' CLOSED UNCOLLECTED ' WS-C-CLOS
                   ' NO BALANCE ' WS-C-NOAC
           DISPLAY 'FEEB4300 CHARGED AMOUNT ' WS-ED-AMT
           CLOSE ACCT-FILE BUSDT-FILE BAL-FILE LEDG-FILE MOVE-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-CHRG TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-ACCOUNT.
           IF WS-MONTH-END = 'Y'
              AND AC-STATUS = 'OPEN'
              AND AC-OPEN-DATE <= RX-BUS-DATE
               MOVE WS-PERIOD TO WS-FEE-PERIOD
               MOVE 'N' TO WS-RETRY
               PERFORM 2200-ASSESS
           END-IF
      *> UNCOLLECTED FEES OF EARLIER MONTHS (LEDGER INSF)
           MOVE AC-ACCOUNT-NO TO WS-SAVE-KEY
           MOVE 'N' TO WS-AE-EOF
           MOVE SPACES TO AEF-KEY
           MOVE AC-ACCOUNT-NO TO AEF-KEY(1:10)
           MOVE 'PAPR' TO AEF-KEY(11:4)
           START LEDG-FILE KEY IS NOT LESS THAN AEF-KEY
               INVALID KEY MOVE 'Y' TO WS-AE-EOF
           END-START
           PERFORM UNTIL WS-AE-EOF = 'Y'
               READ LEDG-FILE NEXT INTO FEE-ACCTFEE-REC
                   AT END MOVE 'Y' TO WS-AE-EOF
               END-READ
               IF WS-AE-EOF NOT = 'Y'
                   IF AE-ACCOUNT-NO NOT = WS-SAVE-KEY
                      OR AE-FEE-TYPE NOT = 'PAPR'
                       MOVE 'Y' TO WS-AE-EOF
                   ELSE
                       IF AE-STATUS = 'INSF'
                          AND AE-PERIOD < WS-PERIOD
                           MOVE AE-PERIOD TO WS-FEE-PERIOD
                           MOVE 'Y' TO WS-RETRY
                           MOVE 'Y' TO WS-LEDG-FOUND
                           PERFORM 2300-RETRY
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
      *> REPOSITION THE ACCOUNT BROWSE AFTER THE LEDGER BROWSE
           MOVE WS-SAVE-KEY TO ACF-KEY
           START ACCT-FILE KEY IS GREATER THAN ACF-KEY
               INVALID KEY MOVE 'Y' TO WS-AC-EOF
           END-START.
       2200-ASSESS.
           INITIALIZE FEE-ACCTFEE-REC
           MOVE AC-ACCOUNT-NO TO AE-ACCOUNT-NO
           MOVE 'PAPR' TO AE-FEE-TYPE
           MOVE WS-FEE-PERIOD TO AE-PERIOD
           MOVE AE-KEY TO AEF-KEY
           MOVE 'N' TO WS-LEDG-FOUND
           READ LEDG-FILE INTO FEE-ACCTFEE-REC
               INVALID KEY CONTINUE
               NOT INVALID KEY MOVE 'Y' TO WS-LEDG-FOUND
           END-READ
           IF WS-LEDG-FOUND = 'Y'
              AND AE-STATUS NOT = 'INSF'
               ADD 1 TO WS-C-ACCT
               PERFORM 2100-RESULT-INIT
               MOVE 'DUP' TO AR-RESULT
               MOVE AE-FEE TO AR-FEE
               ADD 1 TO WS-C-DUP
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-C-ACCT
           PERFORM 2100-RESULT-INIT
           IF WS-LEDG-FOUND = 'N'
               MOVE AC-HOUSEHOLD-ID TO AE-HOUSEHOLD-ID
               MOVE RX-BUS-DATE TO AE-FIRST-DATE
           END-IF
           PERFORM 3000-DECIDE.
       2300-RETRY.
           ADD 1 TO WS-C-ACCT
           PERFORM 2100-RESULT-INIT
           IF AC-STATUS = 'CLOSED'
               MOVE 'CLOS' TO AE-STATUS
               MOVE 'CLOS' TO AR-RESULT
               MOVE 0 TO AE-CHARGED
               ADD 1 TO WS-C-CLOS
               MOVE RX-BUS-DATE TO AE-BUS-DATE
               MOVE RX-RUN-ID TO AE-RUN-ID
               PERFORM 5000-LEDGER
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           PERFORM 3000-DECIDE.
       3000-DECIDE.
           MOVE AC-HH-AUM TO AE-HH-AUM
           MOVE RX-BUS-DATE TO AE-BUS-DATE
           MOVE RX-RUN-ID TO AE-RUN-ID
      *> RULE FEE-BR-050 2.00 PER MONTH WITHOUT E-DELIVERY
           IF WS-RETRY = 'N' AND AC-EDELIVERY = 'Y'
               MOVE 'EDEL' TO AE-STATUS
               MOVE 'EDEL' TO AR-RESULT
               MOVE 0 TO AE-FEE
               MOVE 0 TO AE-CHARGED
               MOVE 0 TO AR-FEE
               ADD 1 TO WS-C-EDEL
               PERFORM 5000-LEDGER
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           MOVE WS-FEE TO AE-FEE
           MOVE WS-FEE TO AR-FEE
           MOVE AC-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   MOVE 'NOAC' TO AR-RESULT
                   ADD 1 TO WS-C-NOAC
                   MOVE 'INSF' TO AE-STATUS
                   MOVE 'FEE-BR-050' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'CB-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'ACCOUNT WITHOUT A CASH BALANCE'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   PERFORM 5000-LEDGER
                   PERFORM 4000-WRITE
                   EXIT PARAGRAPH
           END-READ
      *> RULE CSH-BR-001 AVAILABLE = CASH (IF POSITIVE) + SWEEP
      *>                             - PENDING DEBITS
           COMPUTE WS-AVAIL = CB-SWEEP-BAL - CB-PENDING-DEBIT
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO WS-AVAIL
           END-IF
           MOVE WS-AVAIL TO AR-AVAILABLE
           IF WS-AVAIL >= WS-FEE
               PERFORM 3100-DEBIT
           ELSE
               MOVE 'INSF' TO AE-STATUS
               MOVE 'INSF' TO AR-RESULT
               ADD 1 TO WS-C-INSF
               MOVE 'FEE-BR-050' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'CB-SWEEP-BAL' TO ER-FIELD-NAME
               MOVE 'PAPER STATEMENT FEE NOT ENOUGH CASH/SWEEP'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           PERFORM 5000-LEDGER
           PERFORM 4000-WRITE.
       2100-RESULT-INIT.
           INITIALIZE FEE-ACCTRES-REC
           MOVE AC-ACCOUNT-NO TO AR-ACCOUNT-NO
           MOVE 'PAPR' TO AR-FEE-TYPE
           MOVE WS-FEE-PERIOD TO AR-PERIOD
           MOVE AC-HOUSEHOLD-ID TO AR-HOUSEHOLD-ID
           MOVE RX-BUS-DATE TO AR-BUS-DATE
           MOVE AC-ACCT-TYPE TO AR-ACCT-TYPE
           MOVE AC-HH-AUM TO AR-HH-AUM
           MOVE WS-FEE TO AR-FEE
           MOVE RX-RUN-ID TO AR-RUN-ID.
       3100-DEBIT.
           MOVE 0 TO WS-REDEEM
           IF CB-CASH-BAL < WS-FEE
               IF CB-CASH-BAL > 0
                   COMPUTE WS-REDEEM = WS-FEE - CB-CASH-BAL
               ELSE
                   MOVE WS-FEE TO WS-REDEEM
               END-IF
           END-IF
           COMPUTE WS-FROM-CASH = WS-FEE - WS-REDEEM
           SUBTRACT WS-REDEEM FROM CB-SWEEP-BAL
           COMPUTE CB-CASH-BAL = CB-CASH-BAL - WS-FEE + WS-REDEEM
           MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           IF WS-FS-CB NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CSHBAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 3200-RECORD-MOVE
           MOVE 'CHRG' TO AE-STATUS
           MOVE WS-FEE TO AE-CHARGED
           MOVE AR-MOVE-ID TO AE-MOVE-ID
           MOVE WS-FROM-CASH TO AR-FROM-CASH
           MOVE WS-REDEEM TO AR-FROM-SWEEP
           MOVE 'CHRG' TO AR-RESULT
           ADD 1 TO WS-C-CHRG
           ADD WS-FEE TO WS-T-CHRG.
       3200-RECORD-MOVE.
           INITIALIZE CSH-MOVE-REC
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE AC-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE 'AFEE'        TO MV-TYPE
           MOVE 'C'           TO MV-BUCKET
           COMPUTE MV-AMOUNT = 0 - WS-FEE
           MOVE WS-REDEEM     TO MV-SWEEP-REDEEM
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE
           MOVE 'FEE'         TO MV-SOURCE-APP
           STRING 'PAPR' WS-FEE-PERIOD
               DELIMITED BY SIZE INTO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           MOVE MV-MOVE-ID TO AR-MOVE-ID
           ADD 1 TO WS-MV-CNT
           ADD MV-AMOUNT TO WS-MV-HASH.
       4000-WRITE.
           EVALUATE AR-RESULT
               WHEN 'CHRG' MOVE '1' TO AR-SORT-SEQ
               WHEN 'INSF'
               WHEN 'NOAC' MOVE '2' TO AR-SORT-SEQ
               WHEN OTHER  MOVE '3' TO AR-SORT-SEQ
           END-EVALUATE
           WRITE RAW-OUT FROM FEE-ACCTRES-REC
           WRITE CUR-OUT FROM FEE-ACCTRES-REC
           ADD 1 TO WS-WRITE-CNT.
       5000-LEDGER.
           MOVE FEE-ACCTFEE-REC TO AEF-REC
           IF WS-LEDG-FOUND = 'Y'
               REWRITE AEF-REC
           ELSE
               WRITE AEF-REC
           END-IF
           IF WS-FS-AE NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON ACCTFEE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'PAPRFEE'     TO FH-CTL-FILE-ID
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
           MOVE 'PAPRFEE'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-ACCT     TO FH-CTL-COUNT
           MOVE WS-T-CHRG     TO FH-CTL-HASH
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
