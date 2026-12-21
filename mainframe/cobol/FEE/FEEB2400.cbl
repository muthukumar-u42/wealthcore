      *================================================================*
      * FEEB2400 - PRORATION: TERMINATION REFUNDS                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEPROR STEP FP010, DAILY AFTER THE CLI CLOSURE RUN.      *
      * NEW-ACCOUNT PRORATION (FEE-BR-030) IS DONE BY THE BILLING RUN  *
      * FEEB2300; THIS PROGRAM REFUNDS TERMINATED ACCOUNTS.            *
      * EVERY CLI ACCOUNT WITH AN ADVISORY FEE SCHEDULE, STATUS CLOSED *
      * AND AC-STATUS-DATE (CLOSURE DATE) IN THE BILLING QUARTER OF    *
      * THE BUSINESS DATE AND NOT AFTER IT:                            *
      *   INVOICE OF THE QUARTER (INVOICE KSDS, BILL TYPE Q OR N):     *
      *   DAYS LEFT = QUARTER END - CLOSURE DATE (DAYS AFTER THE       *
      *     CLOSURE THROUGH THE QUARTER END)                           *
      *   REFUND = ROUND HALF UP (FEE_Q X DAYS LEFT / DAYS IN QUARTER) *
      *     (FEE-BR-031)                                               *
      *   REFUND INVOICE: KEY ACCOUNT + PERIOD + BILL TYPE T, AMOUNT   *
      *     NEGATIVE, STATUS IS, PERIOD CLOSURE + 1 .. QUARTER END.    *
      *     AN EXISTING REFUND IS NOT WRITTEN AGAIN (RERUN SAFE).      *
      * ONE PN RECORD (FEECPRON) PER CLOSED ADVISORY ACCOUNT TO PNRAW  *
      * AND WCL.FEE.PRONCUR (FEE DECISION REPORT), FRAMED BY A HEADER  *
      * AND A TRAILER (WCSU0030, COUNT AND REFUND HASH).               *
      * REJECTS: CLOSED ADVISORY ACCOUNT WITHOUT A QUARTERLY INVOICE   *
      *   (SEV 4), CLOSURE DATE AFTER THE BUSINESS DATE (SEV 4),       *
      *   REFUND OF AN INVOICE ALREADY PAID (SEV 2).                   *
      * RULES : FEE-BR-031                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB2400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT INV-FILE     ASSIGN TO INVOICE
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS IVF-KEY FILE STATUS IS WS-FS-IV.
           SELECT RAW-FILE     ASSIGN TO PNRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO PRONCUR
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
       FD  INV-FILE.
       01  IVF-REC.
           05  IVF-KEY                  PIC X(17).
           05  FILLER                   PIC X(133).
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
       COPY FEECINVC.
       COPY FEECPRON.
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-IV                     PIC X(2).
       01  WS-AC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-YY                        PIC 9(4).
       01  WS-MM                        PIC 9(2).
       01  WS-Q                         PIC 9(1).
       01  WS-Q-START                   PIC 9(8).
       01  WS-Q-END                     PIC 9(8).
       01  WS-Q-DAYS                    PIC 9(3).
       01  WS-DAYS-LEFT                 PIC 9(3).
       01  WS-PERIOD                    PIC X(6).
       01  WS-INV-FOUND                 PIC X(1).
       01  WS-REFUND                    PIC S9(13)V99 COMP-3.
       01  WS-FEE-Q                     PIC S9(13)V99 COMP-3.
       01  WS-INV-ID                    PIC X(16).
       01  WS-INV-STATUS                PIC X(2).
       01  WS-HH                        PIC X(10).
       01  WS-SEQ                       PIC 9(6) VALUE 0.
       01  WS-SAVE-INV                  PIC X(150).
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-CLOSED              PIC 9(7) VALUE 0.
           05  WS-C-REF                 PIC 9(7) VALUE 0.
           05  WS-C-DUP                 PIC 9(7) VALUE 0.
           05  WS-C-NOIV                PIC 9(7) VALUE 0.
           05  WS-C-ZERO                PIC 9(7) VALUE 0.
           05  WS-T-REFUND              PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB2400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 0500-QUARTER
           OPEN INPUT ACCT-FILE
           OPEN I-O INV-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00' OR
              (WS-FS-IV NOT = '00' AND WS-FS-IV NOT = '97')
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT/INVOICE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-AC-EOF = 'Y'
               READ ACCT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-AC-EOF
               END-READ
               IF WS-AC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AC-ADV-FEE-SCHED NOT = SPACES
                      AND AC-STATUS = 'CLOSED'
                      AND AC-STATUS-DATE >= WS-Q-START
                       ADD 1 TO WS-C-CLOSED
                       PERFORM 2000-ONE-CLOSURE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           MOVE WS-T-REFUND TO WS-ED-AMT
           DISPLAY 'FEEB2400 TERMINATION REFUNDS ' RX-BUS-DATE
                   ' PERIOD ' WS-PERIOD
                   ' CLOSED ADVISORY ' WS-C-CLOSED
           DISPLAY 'FEEB2400 REFUNDS ' WS-C-REF
                   ' ALREADY ISSUED ' WS-C-DUP
                   ' NO INVOICE ' WS-C-NOIV
                   ' NO DAYS LEFT ' WS-C-ZERO
           DISPLAY 'FEEB2400 REFUND TOTAL ' WS-ED-AMT
           CLOSE ACCT-FILE INV-FILE RAW-FILE CUR-FILE REJECT-FILE
                 AUDHIST-FILE
           MOVE WS-T-REFUND TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       0500-QUARTER.
           MOVE RX-BUS-DATE(1:4) TO WS-YY
           MOVE RX-BUS-DATE(5:2) TO WS-MM
           COMPUTE WS-Q = (WS-MM - 1) / 3 + 1
           COMPUTE WS-Q-START = WS-YY * 10000 + ((WS-Q - 1) * 3 + 1)
                   * 100 + 1
           IF WS-Q = 4
               COMPUTE WS-Q-END = WS-YY * 10000 + 1231
           ELSE
               COMPUTE WS-Q-END = FUNCTION DATE-OF-INTEGER(
                   FUNCTION INTEGER-OF-DATE(WS-YY * 10000
                   + (WS-Q * 3 + 1) * 100 + 1) - 1)
           END-IF
           COMPUTE WS-Q-DAYS = FUNCTION INTEGER-OF-DATE(WS-Q-END)
                             - FUNCTION INTEGER-OF-DATE(WS-Q-START) + 1
           MOVE SPACES TO WS-PERIOD
           STRING WS-YY 'Q' WS-Q DELIMITED BY SIZE INTO WS-PERIOD.
       2000-ONE-CLOSURE.
           INITIALIZE FEE-PRORATE-REC
           MOVE AC-ACCOUNT-NO TO PN-ACCOUNT-NO
           MOVE AC-HOUSEHOLD-ID TO PN-HOUSEHOLD-ID
           MOVE AC-STATUS-DATE TO PN-CLOSE-DATE
           MOVE WS-PERIOD TO PN-PERIOD
           MOVE WS-Q-START TO PN-PERIOD-START
           MOVE WS-Q-END TO PN-PERIOD-END
           MOVE WS-Q-DAYS TO PN-Q-DAYS
           IF AC-STATUS-DATE > RX-BUS-DATE
               MOVE 'FEE-BR-031' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AC-STATUS-DATE' TO ER-FIELD-NAME
               MOVE 'CLOSURE DATE AFTER THE BUSINESS DATE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               MOVE 'NOIV' TO PN-RESULT
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           PERFORM 3000-FIND-INVOICE
           IF WS-INV-FOUND = 'N'
               ADD 1 TO WS-C-NOIV
               MOVE 'FEE-BR-031' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'FI-ACCOUNT-NO' TO ER-FIELD-NAME
               MOVE 'CLOSED ADVISORY ACCOUNT WITHOUT A QUARTER INVOICE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               MOVE 'NOIV' TO PN-RESULT
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           MOVE WS-FEE-Q TO PN-FEE-Q
           MOVE WS-INV-ID TO PN-INVOICE-ID
           MOVE WS-INV-STATUS TO PN-INV-STATUS
           MOVE WS-HH TO PN-HOUSEHOLD-ID
           COMPUTE WS-DAYS-LEFT = FUNCTION INTEGER-OF-DATE(WS-Q-END)
                   - FUNCTION INTEGER-OF-DATE(AC-STATUS-DATE)
           MOVE WS-DAYS-LEFT TO PN-DAYS-LEFT
           IF WS-DAYS-LEFT <= 0
               ADD 1 TO WS-C-ZERO
               MOVE 'ZERO' TO PN-RESULT
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
      *> RULE FEE-BR-031 REFUND = FEE_Q X DAYS LEFT / DAYS IN QUARTER
           COMPUTE WS-REFUND ROUNDED =
                   WS-FEE-Q * WS-DAYS-LEFT / WS-Q-DAYS
           MOVE WS-REFUND TO PN-REFUND
           PERFORM 3500-WRITE-REFUND
           PERFORM 4000-WRITE.
       3000-FIND-INVOICE.
           MOVE 'N' TO WS-INV-FOUND
           MOVE AC-ACCOUNT-NO TO FI-ACCOUNT-NO
           MOVE WS-PERIOD TO FI-PERIOD
           MOVE 'Q' TO FI-BILL-TYPE
           MOVE FI-KEY TO IVF-KEY
           READ INV-FILE
               INVALID KEY CONTINUE
               NOT INVALID KEY MOVE 'Y' TO WS-INV-FOUND
           END-READ
           IF WS-INV-FOUND = 'N'
               MOVE 'N' TO FI-BILL-TYPE
               MOVE FI-KEY TO IVF-KEY
               READ INV-FILE
                   INVALID KEY CONTINUE
                   NOT INVALID KEY MOVE 'Y' TO WS-INV-FOUND
               END-READ
           END-IF
           IF WS-INV-FOUND = 'Y'
               MOVE IVF-REC TO FEE-INVOICE-REC
               MOVE FI-AMOUNT TO WS-FEE-Q
               MOVE FI-INVOICE-ID TO WS-INV-ID
               MOVE FI-STATUS TO WS-INV-STATUS
               MOVE FI-HOUSEHOLD-ID TO WS-HH
           END-IF.
       3500-WRITE-REFUND.
           MOVE AC-ACCOUNT-NO TO FI-ACCOUNT-NO
           MOVE WS-PERIOD TO FI-PERIOD
           MOVE 'T' TO FI-BILL-TYPE
           MOVE FI-KEY TO IVF-KEY
           READ INV-FILE
               NOT INVALID KEY
                   MOVE IVF-REC TO FEE-INVOICE-REC
                   ADD 1 TO WS-C-DUP
                   MOVE 'DUP' TO PN-RESULT
                   MOVE FI-INVOICE-ID TO PN-REFUND-ID
                   COMPUTE PN-REFUND = 0 - FI-AMOUNT
                   EXIT PARAGRAPH
           END-READ
           ADD 1 TO WS-SEQ
           INITIALIZE FEE-INVOICE-REC
           MOVE AC-ACCOUNT-NO TO FI-ACCOUNT-NO
           MOVE WS-PERIOD TO FI-PERIOD
           MOVE 'T' TO FI-BILL-TYPE
           STRING 'RF' WS-PERIOD 'T' WS-SEQ
               DELIMITED BY SIZE INTO FI-INVOICE-ID
           MOVE WS-HH TO FI-HOUSEHOLD-ID
           COMPUTE FI-AMOUNT = 0 - WS-REFUND
           MOVE 'IS' TO FI-STATUS
           MOVE RX-BUS-DATE TO FI-ISSUE-DATE
           COMPUTE FI-PERIOD-START = FUNCTION DATE-OF-INTEGER(
                   FUNCTION INTEGER-OF-DATE(AC-STATUS-DATE) + 1)
           MOVE WS-Q-END TO FI-PERIOD-END
           MOVE RX-RUN-ID TO FI-RUN-ID
           MOVE FEE-INVOICE-REC TO IVF-REC
           WRITE IVF-REC
           IF WS-FS-IV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON INVOICE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-C-REF
           ADD WS-REFUND TO WS-T-REFUND
           MOVE FI-INVOICE-ID TO PN-REFUND-ID
           MOVE 'REF' TO PN-RESULT
           IF WS-INV-STATUS = 'PD'
               MOVE 'PAID' TO PN-RESULT
               MOVE 'FEE-BR-031' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'FI-STATUS' TO ER-FIELD-NAME
               MOVE 'INVOICE ALREADY PAID - REFUND TO BE RETURNED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           DISPLAY 'FEEB2400 REFUND ' FI-INVOICE-ID ' '
                   AC-ACCOUNT-NO ' CLOSED ' AC-STATUS-DATE
                   ' DAYS LEFT ' WS-DAYS-LEFT ' OF ' WS-Q-DAYS
                   ' REFUND ' WS-REFUND.
       4000-WRITE.
           MOVE RX-BUS-DATE TO PN-BUS-DATE
           MOVE RX-RUN-ID TO PN-RUN-ID
           EVALUATE PN-RESULT
               WHEN 'REF'
               WHEN 'PAID'
                   MOVE '1' TO PN-SORT-SEQ
               WHEN 'DUP'
                   MOVE '2' TO PN-SORT-SEQ
               WHEN OTHER
                   MOVE '3' TO PN-SORT-SEQ
           END-EVALUATE
           WRITE RAW-OUT FROM FEE-PRORATE-REC
           WRITE CUR-OUT FROM FEE-PRORATE-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'PRORATE'     TO FH-CTL-FILE-ID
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
           MOVE 'PRORATE'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-CLOSED   TO FH-CTL-COUNT
           MOVE WS-T-REFUND   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
