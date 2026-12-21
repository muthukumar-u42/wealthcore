      *================================================================*
      * FEEB2600 - MINIMUM / CAP CHECK                                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEMINC STEP FM020, AFTER THE ADVISORY BILLING RUN, ON    *
      * THE BILLING DETAIL OF ALL GENERATIONS SORTED BY PERIOD,        *
      * HOUSEHOLD, BILL TYPE AND ACCOUNT (FM010, FEESMINC).            *
      * ONE BILLING UNIT = ONE HOUSEHOLD OF A PERIOD (BILL TYPE Q) OR  *
      * ONE NEW ACCOUNT (BILL TYPE N). THE UNIT IS RECOMPUTED FROM     *
      * THE DETAIL (FEE-BR-013):                                       *
      *   Q: GROSS = HOUSEHOLD QUARTER FEE (ON THE LEAD ACCOUNT ROW)   *
      *      MINIMUM $250 PER QUARTER: MIN ADJ = 250 - GROSS IF LESS   *
      *      CAP = ROUND(HH AUM X 2.50% X DAYS / DAYS IN YEAR)         *
      *      IF GROSS + MIN ADJ > CAP: CAP ADJ = CAP - GROSS - MIN ADJ *
      *      (THE CAP WINS)                                            *
      *   N: NO QUARTERLY MINIMUM ON A FIRST STUB PERIOD; CAP ONLY,    *
      *      CAP = ROUND(AUM X 2.50% X DAYS / DAYS IN YEAR)            *
      *   EXPECTED NET = GROSS + MIN ADJ + CAP ADJ                     *
      * THE BILLED MIN / CAP ADJUSTMENTS AND THE SUM OF THE ACCOUNT    *
      * NET FEES ARE COMPARED WITH THE RECOMPUTED AMOUNTS.             *
      * RESULT: MINQ MINIMUM APPLIED, CAPQ CAP APPLIED, BOTH MINIMUM   *
      * AND THEN CAP, NONE NO OVERRIDE, DIFF DIFFERENCE FOUND.         *
      * ONE MC RECORD (FEECMINC) PER UNIT TO MCRAW AND WCL.FEE.MINCUR  *
      * (FEE DECISION REPORT), FRAMED HD/TL (COUNT AND NET HASH).      *
      * REJECTS: DIFFERENCE BETWEEN BILLED AND RECOMPUTED AMOUNTS      *
      *   (SEV 4), UNIT WITHOUT A GROSS FEE ROW (SEV 4), BILL TYPE     *
      *   OTHER THAN Q / N (SEV 4).                                    *
      * RULES : FEE-BR-013, FEE-BR-020, FEE-BR-030                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB2600.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DTL-FILE     ASSIGN TO DTLSRT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-DT.
           SELECT RAW-FILE     ASSIGN TO MCRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO MINCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  DTL-FILE RECORDING MODE F.
       01  DTL-IN                       PIC X(200).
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
       COPY FEECBDTL.
       COPY FEECMINC.
       01  WS-FS-DT                     PIC X(2).
       01  WS-DT-EOF                    PIC X(1) VALUE 'N'.
       01  WS-MIN-FEE                   PIC S9(5)V99 COMP-3 VALUE 250.
       01  WS-CAP-PCT                   PIC S9V9(4) COMP-3
                                        VALUE 0.0250.
       01  WS-UNIT-KEY                  PIC X(17).
       01  WS-ROW-KEY                   PIC X(17).
       01  WS-IN-UNIT                   PIC X(1) VALUE 'N'.
       01  WS-GROSS-ROWS                PIC 9(3).
       01  U-PERIOD                     PIC X(6).
       01  U-HH                         PIC X(10).
       01  U-ACCT                       PIC X(10).
       01  U-TYPE                       PIC X(1).
       01  U-CNT                        PIC 9(3).
       01  U-DAYS                       PIC 9(3).
       01  U-YEAR-DAYS                  PIC 9(3).
       01  U-AUM                        PIC S9(13)V99 COMP-3.
       01  U-GROSS                      PIC S9(13)V99 COMP-3.
       01  U-MIN                        PIC S9(13)V99 COMP-3.
       01  U-CAP                        PIC S9(13)V99 COMP-3.
       01  U-NET                        PIC S9(13)V99 COMP-3.
       01  WS-EXP-MIN                   PIC S9(13)V99 COMP-3.
       01  WS-EXP-CAP                   PIC S9(13)V99 COMP-3.
       01  WS-CAP-AMT                   PIC S9(13)V99 COMP-3.
       01  WS-EXP-NET                   PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-ROWS                PIC 9(7) VALUE 0.
           05  WS-C-UNIT                PIC 9(7) VALUE 0.
           05  WS-C-MIN                 PIC 9(7) VALUE 0.
           05  WS-C-CAP                 PIC 9(7) VALUE 0.
           05  WS-C-BOTH                PIC 9(7) VALUE 0.
           05  WS-C-NONE                PIC 9(7) VALUE 0.
           05  WS-C-DIFF                PIC 9(7) VALUE 0.
           05  WS-T-NET                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-MIN                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-CAP                 PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB2600' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT DTL-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-DT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON BILLING DETAIL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-DT-EOF = 'Y'
               READ DTL-FILE INTO FEE-BILL-DETAIL
                   AT END MOVE 'Y' TO WS-DT-EOF
               END-READ
               IF WS-DT-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-C-ROWS
                   PERFORM 1000-ONE-ROW
               END-IF
           END-PERFORM
           IF WS-IN-UNIT = 'Y'
               PERFORM 2000-CHECK-UNIT
           END-IF
           PERFORM 8200-TRAILER
           MOVE WS-T-NET TO WS-ED-AMT
           DISPLAY 'FEEB2600 MINIMUM / CAP CHECK ' RX-BUS-DATE
                   ' DETAIL ROWS ' WS-C-ROWS
                   ' BILLING UNITS ' WS-C-UNIT
           DISPLAY 'FEEB2600 MINIMUM ' WS-C-MIN
                   ' CAP ' WS-C-CAP
                   ' MINIMUM AND CAP ' WS-C-BOTH
                   ' NO OVERRIDE ' WS-C-NONE
                   ' DIFFERENCES ' WS-C-DIFF
           DISPLAY 'FEEB2600 NET FEES ' WS-ED-AMT
           CLOSE DTL-FILE RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-NET TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ONE-ROW.
           IF FD-BILL-TYPE NOT = 'Q' AND FD-BILL-TYPE NOT = 'N'
               MOVE 'FEE-BR-013' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE FD-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'FD-BILL-TYPE' TO ER-FIELD-NAME
               MOVE FD-BILL-TYPE TO ER-FIELD-VALUE
               MOVE 'BILLING DETAIL WITH AN UNKNOWN BILL TYPE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE FD-PERIOD TO WS-ROW-KEY(1:6)
           MOVE FD-HOUSEHOLD-ID TO WS-ROW-KEY(7:10)
           MOVE FD-BILL-TYPE TO WS-ROW-KEY(17:1)
           IF FD-BILL-TYPE = 'N'
               MOVE FD-ACCOUNT-NO TO WS-ROW-KEY(7:10)
           END-IF
           IF WS-IN-UNIT = 'Y' AND WS-ROW-KEY NOT = WS-UNIT-KEY
               PERFORM 2000-CHECK-UNIT
           END-IF
           IF WS-IN-UNIT NOT = 'Y'
               PERFORM 1100-START-UNIT
           END-IF
           ADD 1 TO U-CNT
           ADD FD-GROSS-FEE TO U-GROSS
           ADD FD-MIN-ADJ TO U-MIN
           ADD FD-CAP-ADJ TO U-CAP
           ADD FD-NET-FEE TO U-NET
           IF FD-GROSS-FEE NOT = 0 OR FD-MIN-ADJ NOT = 0
              OR FD-CAP-ADJ NOT = 0
               ADD 1 TO WS-GROSS-ROWS
               MOVE FD-ACCOUNT-NO TO U-ACCT
               MOVE FD-BILLABLE-AUM TO U-AUM
               IF FD-BILL-TYPE = 'Q'
                   MOVE FD-HH-AUM TO U-AUM
               END-IF
               MOVE FD-DAYS TO U-DAYS
               MOVE FD-YEAR-DAYS TO U-YEAR-DAYS
           END-IF.
       1100-START-UNIT.
           MOVE 'Y' TO WS-IN-UNIT
           MOVE WS-ROW-KEY TO WS-UNIT-KEY
           MOVE FD-PERIOD TO U-PERIOD
           MOVE FD-HOUSEHOLD-ID TO U-HH
           MOVE FD-ACCOUNT-NO TO U-ACCT
           MOVE FD-BILL-TYPE TO U-TYPE
           MOVE 0 TO U-CNT WS-GROSS-ROWS U-GROSS U-MIN U-CAP U-NET
           MOVE 0 TO U-AUM U-DAYS U-YEAR-DAYS.
       2000-CHECK-UNIT.
           MOVE 'N' TO WS-IN-UNIT
           ADD 1 TO WS-C-UNIT
           INITIALIZE FEE-MINCAP-REC
           MOVE U-PERIOD TO MC-PERIOD
           MOVE U-HH TO MC-HOUSEHOLD-ID
           MOVE U-ACCT TO MC-ACCOUNT-NO
           MOVE U-TYPE TO MC-BILL-TYPE
           MOVE RX-BUS-DATE TO MC-BUS-DATE
           MOVE U-CNT TO MC-ACCT-CNT
           MOVE U-DAYS TO MC-DAYS
           MOVE U-YEAR-DAYS TO MC-YEAR-DAYS
           MOVE U-AUM TO MC-HH-AUM
           MOVE U-GROSS TO MC-GROSS-FEE
           MOVE U-MIN TO MC-MIN-ADJ
           MOVE U-CAP TO MC-CAP-ADJ
           MOVE U-NET TO MC-NET-FEE
           MOVE RX-RUN-ID TO MC-RUN-ID
           MOVE 0 TO WS-EXP-MIN WS-EXP-CAP WS-CAP-AMT
      *> RULE FEE-BR-013 MINIMUM $250 / QUARTER PER HOUSEHOLD
           IF U-TYPE = 'Q' AND U-GROSS < WS-MIN-FEE
               COMPUTE WS-EXP-MIN = WS-MIN-FEE - U-GROSS
           END-IF
      *> RULE FEE-BR-013 CAP 2.50% OF AUM PER YEAR, PRORATED; CAP WINS
           IF U-YEAR-DAYS > 0
               COMPUTE WS-CAP-AMT ROUNDED =
                   U-AUM * WS-CAP-PCT * U-DAYS / U-YEAR-DAYS
           END-IF
           IF U-GROSS + WS-EXP-MIN > WS-CAP-AMT
               COMPUTE WS-EXP-CAP = WS-CAP-AMT - U-GROSS - WS-EXP-MIN
           END-IF
           COMPUTE WS-EXP-NET = U-GROSS + WS-EXP-MIN + WS-EXP-CAP
           MOVE WS-EXP-MIN TO MC-EXP-MIN-ADJ
           MOVE WS-EXP-CAP TO MC-EXP-CAP-ADJ
           MOVE WS-CAP-AMT TO MC-CAP-AMOUNT
           MOVE WS-EXP-NET TO MC-EXP-NET
           IF WS-GROSS-ROWS = 0
               MOVE 'DIFF' TO MC-RESULT
               MOVE 'BILLING UNIT WITHOUT A GROSS FEE ROW' TO ER-MESSAGE
               PERFORM 2100-DIFF
           ELSE
               IF U-MIN NOT = WS-EXP-MIN
                  OR U-CAP NOT = WS-EXP-CAP
                  OR U-NET NOT = WS-EXP-NET
                   MOVE 'DIFF' TO MC-RESULT
                   MOVE 'BILLED MINIMUM / CAP / NET DIFFERS FROM RULE'
                     TO ER-MESSAGE
                   PERFORM 2100-DIFF
               ELSE
                   PERFORM 2200-CLASSIFY
               END-IF
           END-IF
           ADD U-NET TO WS-T-NET
           ADD U-MIN TO WS-T-MIN
           ADD U-CAP TO WS-T-CAP
           PERFORM 4000-WRITE.
       2100-DIFF.
           ADD 1 TO WS-C-DIFF
           MOVE 'FEE-BR-013' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE U-ACCT TO ER-RECORD-KEY
           MOVE 'FD-NET-FEE' TO ER-FIELD-NAME
           MOVE U-PERIOD TO ER-FIELD-VALUE
           PERFORM 9200-WRITE-REJECT.
       2200-CLASSIFY.
           IF U-MIN > 0 AND U-CAP < 0
               MOVE 'BOTH' TO MC-RESULT
               ADD 1 TO WS-C-BOTH
           ELSE
               IF U-MIN > 0
                   MOVE 'MINQ' TO MC-RESULT
                   ADD 1 TO WS-C-MIN
               ELSE
                   IF U-CAP < 0
                       MOVE 'CAPQ' TO MC-RESULT
                       ADD 1 TO WS-C-CAP
                   ELSE
                       MOVE 'NONE' TO MC-RESULT
                       ADD 1 TO WS-C-NONE
                   END-IF
               END-IF
           END-IF.
       4000-WRITE.
           EVALUATE MC-RESULT
               WHEN 'DIFF' MOVE '1' TO MC-SORT-SEQ
               WHEN 'NONE' MOVE '3' TO MC-SORT-SEQ
               WHEN OTHER  MOVE '2' TO MC-SORT-SEQ
           END-EVALUATE
           WRITE RAW-OUT FROM FEE-MINCAP-REC
           WRITE CUR-OUT FROM FEE-MINCAP-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'MINCAP'      TO FH-CTL-FILE-ID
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
           MOVE 'MINCAP'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-UNIT     TO FH-CTL-COUNT
           MOVE WS-T-NET      TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
