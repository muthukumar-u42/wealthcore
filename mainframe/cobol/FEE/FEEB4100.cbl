      *================================================================*
      * FEEB4100 - IRA CUSTODIAL FEE                                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEIRAF STEP FA010, DAILY.                                *
      * FEE-BR-050: IRA CUSTODIAL FEE 50.00 PER YEAR, WAIVED WHEN THE  *
      * HOUSEHOLD AUM (AC-HH-AUM) >= 100,000.                          *
      * ASSESSED ON THE LAST BUSINESS DAY OF THE YEAR (WCBUSDT         *
      * BD-YEAR-END-FLAG Y) FOR EVERY OPEN IRA ACCOUNT (AC-ACCT-TYPE   *
      * IR, AC-STATUS OPEN) OPENED ON OR BEFORE THAT DAY.              *
      * ON OTHER DAYS ONLY IRAS WHOSE FEE FOR THE YEAR COULD NOT BE    *
      * COLLECTED (LEDGER STATUS INSF) ARE TRIED AGAIN.                *
      * LEDGER WCL.FEE.ACCTFEE.KSDS (FEECACFE, KEY ACCOUNT + IRAC +    *
      * YEAR): CHRG / WAIV ARE FINAL (RERUN -> DUP), INSF IS RETRIED.  *
      * CHARGE: AVAILABLE = CASH IF POSITIVE + SWEEP - PENDING DEBITS  *
      * (CSH-BR-001); CASH FIRST, THEN SWEEP REDEMPTION; MOVEMENT      *
      * AFEE (NEGATIVE) TO WCL.CSH.JFEEIRAF.MOVES(+1).                 *
      * ONE AR RECORD (FEECACFR) PER DECISION TO ARRAW AND             *
      * WCL.FEE.IRACCUR (FEE DECISION REPORT), FRAMED HD/TL.           *
      * REJECTS: IRA WITHOUT A CASH BALANCE (SEV 4), NOT ENOUGH CASH / *
      *   SWEEP (SEV 2).                                               *
      * RULES : FEE-BR-050, CSH-BR-001                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB4100.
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
           SELECT RAW-FILE     ASSIGN TO ARRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO IRACCUR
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
       01  WS-YEAR-END                  PIC X(1) VALUE 'N'.
       01  WS-LEDG-FOUND                PIC X(1).
       01  WS-YEAR                      PIC X(4).
       01  WS-FEE-YEAR                  PIC X(4).
       01  WS-PREV-YEAR                 PIC 9(4).
       01  WS-FEE                       PIC S9(7)V99 COMP-3 VALUE 50.00.
       01  WS-WAIVE-AUM                 PIC S9(13)V99 COMP-3
                                        VALUE 100000.00.
       01  WS-AVAIL                     PIC S9(13)V99 COMP-3.
       01  WS-REDEEM                    PIC S9(13)V99 COMP-3.
       01  WS-FROM-CASH                 PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-IRA                 PIC 9(7) VALUE 0.
           05  WS-C-CHRG                PIC 9(7) VALUE 0.
           05  WS-C-WAIV                PIC 9(7) VALUE 0.
           05  WS-C-INSF                PIC 9(7) VALUE 0.
           05  WS-C-DUP                 PIC 9(7) VALUE 0.
           05  WS-C-NOAC                PIC 9(7) VALUE 0.
           05  WS-T-CHRG                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-MV-CNT                PIC 9(9) VALUE 0.
           05  WS-MV-HASH               PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB4100' TO WS-PGM-ID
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
           IF BD-YEAR-END-FLAG = 'Y'
              AND BD-CURR-DATE = RX-BUS-DATE
               MOVE 'Y' TO WS-YEAR-END
           END-IF
           MOVE RX-BUS-DATE(1:4) TO WS-YEAR
           MOVE WS-YEAR TO WS-FEE-YEAR
           PERFORM 8300-MOVE-HEADER
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-AC-EOF = 'Y'
               READ ACCT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-AC-EOF
               END-READ
               IF WS-AC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AC-ACCT-TYPE = 'IR'
                      AND AC-STATUS = 'OPEN'
                      AND AC-OPEN-DATE <= RX-BUS-DATE
                       PERFORM 2000-ONE-IRA
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           PERFORM 8400-MOVE-TRAILER
           MOVE WS-T-CHRG TO WS-ED-AMT
           DISPLAY 'FEEB4100 IRA CUSTODIAL FEE ' RX-BUS-DATE
                   ' YEAR ' WS-YEAR ' YEAR-END ' WS-YEAR-END
                   ' IRA ACCOUNTS ' WS-C-IRA
           DISPLAY 'FEEB4100 CHARGED ' WS-C-CHRG
                   ' WAIVED ' WS-C-WAIV
                   ' NOT ENOUGH ' WS-C-INSF
                   ' ALREADY DECIDED ' WS-C-DUP
                   ' NO BALANCE ' WS-C-NOAC
           DISPLAY 'FEEB4100 CHARGED AMOUNT ' WS-ED-AMT
           CLOSE ACCT-FILE BUSDT-FILE BAL-FILE LEDG-FILE MOVE-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-CHRG TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-IRA.
           INITIALIZE FEE-ACCTFEE-REC
           MOVE AC-ACCOUNT-NO TO AE-ACCOUNT-NO
           MOVE 'IRAC' TO AE-FEE-TYPE
           MOVE WS-YEAR TO AE-PERIOD(1:4)
           MOVE '00' TO AE-PERIOD(5:2)
           MOVE AE-KEY TO AEF-KEY
           MOVE 'N' TO WS-LEDG-FOUND
           READ LEDG-FILE INTO FEE-ACCTFEE-REC
               INVALID KEY CONTINUE
               NOT INVALID KEY MOVE 'Y' TO WS-LEDG-FOUND
           END-READ
           IF WS-LEDG-FOUND = 'Y'
              AND AE-STATUS NOT = 'INSF'
               IF WS-YEAR-END = 'Y'
                   ADD 1 TO WS-C-IRA
                   PERFORM 2100-RESULT-INIT
                   MOVE 'DUP' TO AR-RESULT
                   MOVE AE-CHARGED TO AR-FEE
                   ADD 1 TO WS-C-DUP
                   PERFORM 4000-WRITE
               END-IF
               EXIT PARAGRAPH
           END-IF
           IF WS-LEDG-FOUND = 'N' AND WS-YEAR-END NOT = 'Y'
      *> AFTER THE YEAR END THE UNCOLLECTED FEE OF THE PRIOR YEAR
      *> (LEDGER INSF) IS TRIED AGAIN ON THE FOLLOWING BUSINESS DAYS
               COMPUTE WS-PREV-YEAR =
                   FUNCTION NUMVAL(RX-BUS-DATE(1:4)) - 1
               MOVE WS-PREV-YEAR TO AE-PERIOD(1:4)
               MOVE AE-KEY TO AEF-KEY
               READ LEDG-FILE INTO FEE-ACCTFEE-REC
                   INVALID KEY CONTINUE
                   NOT INVALID KEY MOVE 'Y' TO WS-LEDG-FOUND
               END-READ
               IF WS-LEDG-FOUND = 'N' OR AE-STATUS NOT = 'INSF'
                   EXIT PARAGRAPH
               END-IF
               MOVE AE-PERIOD(1:4) TO WS-FEE-YEAR
           END-IF
           ADD 1 TO WS-C-IRA
           PERFORM 2100-RESULT-INIT
           IF WS-LEDG-FOUND = 'N'
               MOVE AC-HOUSEHOLD-ID TO AE-HOUSEHOLD-ID
               MOVE RX-BUS-DATE TO AE-FIRST-DATE
           END-IF
           MOVE AC-HH-AUM TO AE-HH-AUM
           MOVE WS-FEE TO AE-FEE
           MOVE RX-BUS-DATE TO AE-BUS-DATE
           MOVE RX-RUN-ID TO AE-RUN-ID
      *> RULE FEE-BR-050 WAIVED WHEN HOUSEHOLD AUM >= 100,000
           IF AC-HH-AUM >= WS-WAIVE-AUM
               MOVE 'WAIV' TO AE-STATUS
               MOVE 'WAIV' TO AR-RESULT
               MOVE 0 TO AE-CHARGED
               ADD 1 TO WS-C-WAIV
               PERFORM 5000-LEDGER
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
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
                   MOVE 'IRA WITHOUT A CASH BALANCE' TO ER-MESSAGE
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
               PERFORM 3000-DEBIT
           ELSE
               MOVE 'INSF' TO AE-STATUS
               MOVE 'INSF' TO AR-RESULT
               ADD 1 TO WS-C-INSF
               MOVE 'FEE-BR-050' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'CB-SWEEP-BAL' TO ER-FIELD-NAME
               MOVE 'IRA CUSTODIAL FEE NOT ENOUGH CASH / SWEEP'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           PERFORM 5000-LEDGER
           PERFORM 4000-WRITE.
       2100-RESULT-INIT.
           INITIALIZE FEE-ACCTRES-REC
           MOVE AC-ACCOUNT-NO TO AR-ACCOUNT-NO
           MOVE 'IRAC' TO AR-FEE-TYPE
           MOVE WS-FEE-YEAR TO AR-PERIOD(1:4)
           MOVE '00' TO AR-PERIOD(5:2)
           MOVE AC-HOUSEHOLD-ID TO AR-HOUSEHOLD-ID
           MOVE RX-BUS-DATE TO AR-BUS-DATE
           MOVE AC-ACCT-TYPE TO AR-ACCT-TYPE
           MOVE AC-HH-AUM TO AR-HH-AUM
           MOVE WS-FEE TO AR-FEE
           MOVE RX-RUN-ID TO AR-RUN-ID.
       3000-DEBIT.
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
           PERFORM 3100-RECORD-MOVE
           MOVE 'CHRG' TO AE-STATUS
           MOVE WS-FEE TO AE-CHARGED
           MOVE AR-MOVE-ID TO AE-MOVE-ID
           MOVE WS-FROM-CASH TO AR-FROM-CASH
           MOVE WS-REDEEM TO AR-FROM-SWEEP
           MOVE 'CHRG' TO AR-RESULT
           ADD 1 TO WS-C-CHRG
           ADD WS-FEE TO WS-T-CHRG.
       3100-RECORD-MOVE.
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
           STRING 'IRAC' WS-FEE-YEAR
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
           MOVE 'IRACFEE'     TO FH-CTL-FILE-ID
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
           MOVE 'IRACFEE'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-IRA      TO FH-CTL-COUNT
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
