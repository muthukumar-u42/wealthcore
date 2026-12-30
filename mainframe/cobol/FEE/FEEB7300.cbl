      *================================================================*
      * FEEB7300 - DEFERRED ADVISORY FEE REVENUE TO GLX                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEDEFR STEP FD010, DAILY.                                *
      * GLX-BR-021: ADVISORY FEES BILLED IN ADVANCE ARE CREDITED TO    *
      * DEFERRED REVENUE (2500-00) AND RECOGNISED DAILY BY ACTUAL DAYS *
      * OF THE BILLING PERIOD.                                         *
      * READS WCL.FEE.INVOICE.KSDS:                                    *
      *   Q / N  BILL IN ADVANCE: IN SCOPE FROM FI-PERIOD-START TO     *
      *          FI-PERIOD-END WHEN ISSUED ON OR BEFORE THE BUSINESS   *
      *          DATE.                                                 *
      *   T      TERMINATION REFUND (NEGATIVE): IN SCOPE FROM ITS      *
      *          ISSUE DATE WHILE FI-PERIOD-START <= BUSINESS DATE <=  *
      *          FI-PERIOD-END; RECOGNISED FROM THE DAY AFTER THE      *
      *          CLOSURE, SO AFTER A TERMINATION THE BILL AND THE      *
      *          REFUND TOGETHER RECOGNISE NOTHING MORE.               *
      * DAYS ELAPSED = BUSINESS DATE - PERIOD START + 1.               *
      * RECOGNISED TO DATE = ROUND HALF UP (FEE X ELAPSED / DAYS),     *
      *   ON THE LAST DAY OF THE PERIOD = FEE (REMAINDER).             *
      * RECOGNISED TODAY = TO DATE - RECOGNISED THROUGH YESTERDAY.     *
      * RECOGNISED MONTH TO DATE = TO DATE - RECOGNISED THROUGH THE    *
      *   LAST DAY OF THE PREVIOUS MONTH (NOT BEFORE PERIOD START).    *
      * DEFERRED (UNEARNED) = FEE - RECOGNISED TO DATE.                *
      * ONE DR RECORD (FEECDEFR) PER INVOICE TO DRRAW AND              *
      * WCL.FEE.DEFRCUR (FEE DECISION REPORT), FRAMED HD/TL (COUNT AND *
      * DEFERRED HASH).                                                *
      * REJECTS: PERIOD END BEFORE PERIOD START (SEV 4), BILL WITH A   *
      *   NEGATIVE AMOUNT OR REFUND WITH A POSITIVE AMOUNT (SEV 4).    *
      * RULES : GLX-BR-021, FEE-BR-012, FEE-BR-030, FEE-BR-031         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB7300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT INV-FILE     ASSIGN TO INVOICE
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS IVF-KEY FILE STATUS IS WS-FS-IV.
           SELECT RAW-FILE     ASSIGN TO DRRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO DEFRCUR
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
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(200).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY FEECINVC.
       COPY FEECDEFR.
       01  WS-FS-IV                     PIC X(2).
       01  WS-IV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-SCOPE                     PIC X(1) VALUE 'N'.
       01  WS-START-INT                 PIC S9(9) COMP.
       01  WS-END-INT                   PIC S9(9) COMP.
       01  WS-BUS-INT                   PIC S9(9) COMP.
       01  WS-PREV-INT                  PIC S9(9) COMP.
       01  WS-DAYS                      PIC S9(5) COMP.
       01  WS-ELAPSED                   PIC S9(5) COMP.
       01  WS-TODATE                    PIC S9(13)V99 COMP-3.
       01  WS-PREV                      PIC S9(13)V99 COMP-3.
       01  WS-PROD                      PIC S9(15)V9(4) COMP-3.
       01  WS-MONTH-START               PIC 9(8).
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-INV                 PIC 9(7) VALUE 0.
           05  WS-C-BILL                PIC 9(7) VALUE 0.
           05  WS-C-RFND                PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-FEE                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-TODAY               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-MTD                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-DEFR                PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB7300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT INV-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-IV NOT = '00' AND WS-FS-IV NOT = '97'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON INVOICE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           COMPUTE WS-BUS-INT = FUNCTION INTEGER-OF-DATE(RX-BUS-DATE)
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-IV-EOF = 'Y'
               READ INV-FILE NEXT INTO FEE-INVOICE-REC
                   AT END MOVE 'Y' TO WS-IV-EOF
               END-READ
               IF WS-IV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-C-INV
                   PERFORM 1000-CHECK-SCOPE
                   IF WS-SCOPE = 'Y'
                       PERFORM 2000-ONE-INVOICE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'FEEB7300 DEFERRED REVENUE ' RX-BUS-DATE
                   ' INVOICES ' WS-C-INV
                   ' BILLS ' WS-C-BILL
                   ' REFUNDS ' WS-C-RFND
                   ' REJECTED ' WS-C-REJ
           MOVE WS-T-FEE TO WS-ED-AMT
           DISPLAY 'FEEB7300 FEES IN DEFERRAL ' WS-ED-AMT
           MOVE WS-T-TODAY TO WS-ED-AMT
           DISPLAY 'FEEB7300 RECOGNISED TODAY ' WS-ED-AMT
           MOVE WS-T-MTD TO WS-ED-AMT
           DISPLAY 'FEEB7300 RECOGNISED MONTH TO DATE ' WS-ED-AMT
           MOVE WS-T-DEFR TO WS-ED-AMT
           DISPLAY 'FEEB7300 DEFERRED (UNEARNED) ' WS-ED-AMT
           CLOSE INV-FILE RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-DEFR TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-CHECK-SCOPE.
           MOVE 'N' TO WS-SCOPE
           EVALUATE FI-BILL-TYPE
               WHEN 'Q'
               WHEN 'N'
                   IF FI-ISSUE-DATE <= RX-BUS-DATE
                      AND FI-PERIOD-START <= RX-BUS-DATE
                      AND FI-PERIOD-END >= RX-BUS-DATE
                       MOVE 'Y' TO WS-SCOPE
                   END-IF
               WHEN 'T'
                   IF FI-ISSUE-DATE <= RX-BUS-DATE
                      AND FI-PERIOD-START <= RX-BUS-DATE
                      AND FI-PERIOD-END >= RX-BUS-DATE
                       MOVE 'Y' TO WS-SCOPE
                   END-IF
               WHEN OTHER
                   CONTINUE
           END-EVALUATE.
       2000-ONE-INVOICE.
           IF FI-PERIOD-END < FI-PERIOD-START
               ADD 1 TO WS-C-REJ
               MOVE 'GLX-BR-021' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE FI-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'FI-PERIOD-END' TO ER-FIELD-NAME
               MOVE 'INVOICE PERIOD END BEFORE PERIOD START'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           IF ((FI-BILL-TYPE = 'Q' OR FI-BILL-TYPE = 'N')
               AND FI-AMOUNT < 0)
              OR (FI-BILL-TYPE = 'T' AND FI-AMOUNT > 0)
               ADD 1 TO WS-C-REJ
               MOVE 'FEE-BR-031' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE FI-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'FI-AMOUNT' TO ER-FIELD-NAME
               MOVE 'INVOICE AMOUNT SIGN DOES NOT MATCH ITS BILL TYPE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           INITIALIZE FEE-DEFREV-REC
           MOVE 'DR' TO DR-REC-TYPE
           MOVE FI-ACCOUNT-NO TO DR-ACCOUNT-NO
           MOVE FI-PERIOD TO DR-PERIOD
           MOVE FI-BILL-TYPE TO DR-BILL-TYPE
           MOVE FI-INVOICE-ID TO DR-INVOICE-ID
           MOVE FI-HOUSEHOLD-ID TO DR-HOUSEHOLD-ID
           MOVE FI-STATUS TO DR-STATUS
           MOVE FI-AMOUNT TO DR-FEE
           MOVE FI-PERIOD-START TO DR-PERIOD-START
           MOVE FI-PERIOD-END TO DR-PERIOD-END
           MOVE FI-ISSUE-DATE TO DR-ISSUE-DATE
           MOVE RX-BUS-DATE TO DR-BUS-DATE
           MOVE RX-RUN-ID TO DR-RUN-ID
           COMPUTE WS-START-INT =
               FUNCTION INTEGER-OF-DATE(FI-PERIOD-START)
           COMPUTE WS-END-INT =
               FUNCTION INTEGER-OF-DATE(FI-PERIOD-END)
           COMPUTE WS-DAYS = WS-END-INT - WS-START-INT + 1
           COMPUTE WS-ELAPSED = WS-BUS-INT - WS-START-INT + 1
           MOVE WS-DAYS TO DR-PERIOD-DAYS
           MOVE WS-ELAPSED TO DR-DAYS-ELAPSED
           MOVE WS-ELAPSED TO WS-PREV-INT
           PERFORM 3000-RECOGNISED
           MOVE WS-TODATE TO DR-RECOG-TO-DATE
           COMPUTE WS-PREV-INT = WS-BUS-INT - WS-START-INT
           PERFORM 3000-RECOGNISED
           COMPUTE DR-RECOG-TODAY = DR-RECOG-TO-DATE - WS-TODATE
           MOVE RX-BUS-DATE TO WS-MONTH-START
           MOVE '01' TO WS-MONTH-START(7:2)
           COMPUTE WS-PREV-INT =
               FUNCTION INTEGER-OF-DATE(WS-MONTH-START)
               - 1 - WS-START-INT + 1
           PERFORM 3000-RECOGNISED
           COMPUTE DR-RECOG-MTD = DR-RECOG-TO-DATE - WS-TODATE
           COMPUTE DR-DEFERRED = DR-FEE - DR-RECOG-TO-DATE
           IF FI-BILL-TYPE = 'T'
               MOVE 'RFND' TO DR-KIND
               MOVE '2' TO DR-SORT-SEQ
               ADD 1 TO WS-C-RFND
           ELSE
               MOVE 'BILL' TO DR-KIND
               MOVE '1' TO DR-SORT-SEQ
               ADD 1 TO WS-C-BILL
           END-IF
           ADD DR-FEE TO WS-T-FEE
           ADD DR-RECOG-TODAY TO WS-T-TODAY
           ADD DR-RECOG-MTD TO WS-T-MTD
           ADD DR-DEFERRED TO WS-T-DEFR
           WRITE RAW-OUT FROM FEE-DEFREV-REC
           WRITE CUR-OUT FROM FEE-DEFREV-REC
           ADD 1 TO WS-WRITE-CNT.
      *> RECOGNISED AFTER WS-PREV-INT DAYS OF THE PERIOD -> WS-TODATE
       3000-RECOGNISED.
           IF WS-PREV-INT <= 0
               MOVE 0 TO WS-TODATE
           ELSE
               IF WS-PREV-INT >= WS-DAYS
                   MOVE FI-AMOUNT TO WS-TODATE
               ELSE
                   COMPUTE WS-PROD = FI-AMOUNT * WS-PREV-INT
                   COMPUTE WS-TODATE ROUNDED = WS-PROD / WS-DAYS
               END-IF
           END-IF.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'DEFREV'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:199)
           MOVE '0' TO RAW-OUT(200:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'DEFREV'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           COMPUTE FH-CTL-COUNT = WS-C-BILL + WS-C-RFND
           MOVE WS-T-DEFR     TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:199)
           MOVE '4' TO RAW-OUT(200:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
