      *================================================================*
      * TRDB2100 - FILL APPLICATION AND AVERAGE PRICE                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDAVGP STEP TR020 (AFTER SORT TR010). PHASE 1 APPLIES THE *
      * SORTED VALIDATED EXECUTIONS TO THEIR ORDERS (TRD PF/FL STAMPS - *
      * THE BATCH EQUIVALENT OF LISTENER TRDO1200; DUPLICATE EXEC IDS  *
      * ARE IGNORED SO A RESTART IS SAFE). PHASE 2 IS THE END-OF-DAY    *
      * SWEEP: DAY ORDERS PARTIALLY FILLED ARE BOOKED FOR THE FILLED    *
      * QUANTITY (REMAINDER CANCELLED), UNFILLED DAY ORDERS EXPIRE.     *
      * FOR EVERY FILLED ORDER IT COMPUTES AVERAGE PRICE, PRINCIPAL AND *
      * ACCRUED INTEREST (BONDS) READY FOR CHARGES (TRDB2300).          *
      * INPUT : EXECSRT  I-O: TRDMAST  READ: REFSEC, REFBOND, REFCAL   *
      * RULES : TRD-BR-010, TRD-BR-011, CTR-BR-008, REF-BR-030/031,    *
      *         STL-BR-001 (SETTLE DATE FOR AI), ORD-BR-003 (EXPIRY)   *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EXECSRT-FILE ASSIGN TO EXECSRT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-IN.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SECF-KEY FILE STATUS IS WS-FS-SEC.
           SELECT BOND-FILE    ASSIGN TO REFBOND
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS BTF-KEY FILE STATUS IS WS-FS-BT.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  EXECSRT-FILE RECORDING MODE F.
       01  EXECSRT-REC                  PIC X(150).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  SEC-FILE.
       01  SECF-REC.
           05  SECF-KEY                 PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  BOND-FILE.
       01  BTF-REC.
           05  BTF-KEY                  PIC X(12).
           05  FILLER                   PIC X(188).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-IN                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-SEC                    PIC X(2).
       01  WS-FS-BT                     PIC X(2).
       01  WS-CUR-TRADE                 PIC X(20) VALUE SPACES.
       01  WS-HAVE-TRADE                PIC X(1)  VALUE 'N'.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-SLOT                      PIC S9(4) COMP.
       01  WS-DUP                       PIC X(1).
       01  WS-SUM-QP                    PIC S9(15)V9(10) COMP-3.
       01  WS-SUM-Q                     PIC S9(13)V9(4)  COMP-3.
       01  WS-NEWQ                      PIC S9(13)V9(4)  COMP-3.
       01  WS-SCAN-END                  PIC X(1).
       01  WS-SINCE-COMMIT              PIC 9(5) VALUE 0.
       01  WS-SETTLE-DATE               PIC 9(8).
       COPY TRDCEXEC.
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCBOND.
       COPY WCCALLNK.
       COPY REFCCPLK.
       COPY REFCDCNT.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT EXECSRT-FILE SEC-FILE BOND-FILE
           OPEN I-O TRDMAST-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-IN NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON EXECSRT OR TRDMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-READ-EXEC
           PERFORM 2000-APPLY-EXEC UNTIL END-OF-INPUT
           PERFORM 2900-FLUSH-TRADE
           PERFORM 3000-EOD-SWEEP
           CLOSE EXECSRT-FILE SEC-FILE BOND-FILE TRDMAST-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-READ-EXEC.
           READ EXECSRT-FILE INTO TRD-EXEC-REC
               AT END MOVE 'Y' TO WS-EOF
               NOT AT END ADD 1 TO WS-READ-CNT
           END-READ.
      *----------------------------------------------------------------*
       2000-APPLY-EXEC.
           IF EX-TRADE-ID NOT = WS-CUR-TRADE
               PERFORM 2900-FLUSH-TRADE
               MOVE EX-TRADE-ID TO WS-CUR-TRADE TMF-KEY
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   INVALID KEY
                       MOVE 'TRD-BR-001' TO ER-RULE-ID
                       MOVE 8 TO ER-SEVERITY
                       MOVE EX-TRADE-ID TO ER-RECORD-KEY
                       MOVE 'VALIDATED EXECUTION LOST ITS ORDER'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
                       MOVE 'N' TO WS-HAVE-TRADE
                   NOT INVALID KEY
                       MOVE 'Y' TO WS-HAVE-TRADE
               END-READ
           END-IF
           IF WS-HAVE-TRADE = 'Y'
               PERFORM 2100-ADD-FILL
           END-IF
           PERFORM 1000-READ-EXEC.
      *> RULE CTR-BR-008 MAX 10 EXECUTION SLOTS: BEYOND 10 THE FILL IS
      *> ROLLED UP INTO THE SLOT OF THE SAME VENUE (QTY-WEIGHTED PRICE)
       2100-ADD-FILL.
           MOVE 'N' TO WS-DUP
           MOVE 0 TO WS-SLOT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > TR-EXEC-CNT
               IF TR-EXEC-ID(WS-I) = EX-EXEC-ID
                   MOVE 'Y' TO WS-DUP
               END-IF
               IF TR-EXEC-MIC(WS-I) = EX-EXEC-MIC
                   MOVE WS-I TO WS-SLOT
               END-IF
           END-PERFORM
           IF WS-DUP = 'Y'
               EXIT PARAGRAPH
           END-IF
           IF TR-EXEC-CNT < 10
               ADD 1 TO TR-EXEC-CNT
               MOVE TR-EXEC-CNT   TO WS-I
               MOVE EX-EXEC-ID    TO TR-EXEC-ID(WS-I)
               MOVE EX-EXEC-QTY   TO TR-EXEC-QTY(WS-I)
               MOVE EX-EXEC-PRICE TO TR-EXEC-PRICE(WS-I)
               MOVE EX-EXEC-TIME  TO TR-EXEC-TIME(WS-I)
               MOVE EX-EXEC-MIC   TO TR-EXEC-MIC(WS-I)
           ELSE
               IF WS-SLOT = 0
                   MOVE 10 TO WS-SLOT
               END-IF
               COMPUTE WS-NEWQ = TR-EXEC-QTY(WS-SLOT) + EX-EXEC-QTY
               COMPUTE TR-EXEC-PRICE(WS-SLOT) ROUNDED =
                   (TR-EXEC-QTY(WS-SLOT) * TR-EXEC-PRICE(WS-SLOT)
                    + EX-EXEC-QTY * EX-EXEC-PRICE) / WS-NEWQ
               MOVE WS-NEWQ TO TR-EXEC-QTY(WS-SLOT)
           END-IF
           ADD EX-EXEC-QTY TO TR-FILLED-QTY
           MOVE EX-TRADE-DATE TO TR-TRADE-DATE
           MOVE 1 TO WS-CTL-COUNT
           MOVE 0 TO WS-CTL-AMOUNT
           MOVE 'TRD' TO SP-STAGE
           IF TR-FILLED-QTY >= TR-ORDER-QTY
               MOVE 'FL' TO SP-NEW-STATUS
           ELSE
               MOVE 'PF' TO SP-NEW-STATUS
           END-IF
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'FILL REJECTED BY STATE TABLE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       2900-FLUSH-TRADE.
           IF WS-HAVE-TRADE = 'Y'
               IF TR-CURR-STATUS = 'FL'
                   PERFORM 5000-PRICE-TRADE
               END-IF
               REWRITE TMF-REC FROM WC-TRADE-RECORD
               ADD 1 TO WS-WRITE-CNT
           END-IF
           MOVE 'N' TO WS-HAVE-TRADE.
      *----------------------------------------------------------------*
      *> RULE ORD-BR-003 / TRD-BR-012 END OF DAY: DAY ORDERS WITH FILLS
      *> ARE BOOKED FOR THE FILLED QTY; UNFILLED DAY ORDERS EXPIRE (CX).
      *> GTC ORDERS STAY WORKING (MULTI-DAY BOOKING IS TRDB2150).
      *----------------------------------------------------------------*
       3000-EOD-SWEEP.
           MOVE LOW-VALUES TO TMF-KEY
           MOVE 'N' TO WS-SCAN-END
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   PERFORM 3100-EOD-ONE
               END-IF
           END-PERFORM.
       3100-EOD-ONE.
           IF TR-ORDER-DATE > RX-BUS-DATE OR TR-TIF NOT = 'DAY'
               EXIT PARAGRAPH
           END-IF
           EVALUATE TRUE
               WHEN TR-CURR-STATUS = 'PF'
                   MOVE 'TRD' TO SP-STAGE
                   MOVE 'FL'  TO SP-NEW-STATUS
                   PERFORM 9100-STAMP-RECORD
                   PERFORM 5000-PRICE-TRADE
                   REWRITE TMF-REC FROM WC-TRADE-RECORD
                   MOVE 'TRD-BR-012' TO ER-RULE-ID
                   MOVE 0 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'DAY ORDER PART FILLED - REMAINDER CANCELLED'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               WHEN TR-CURR-STATUS = 'RT' OR TR-CURR-STATUS = 'SA'
                   MOVE 'ORD' TO SP-STAGE
                   MOVE 'CX'  TO SP-NEW-STATUS
                   PERFORM 9100-STAMP-RECORD
                   REWRITE TMF-REC FROM WC-TRADE-RECORD
                   MOVE 'ORD-BR-003' TO ER-RULE-ID
                   MOVE 0 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'UNFILLED DAY ORDER EXPIRED AT END OF DAY'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               WHEN TR-CURR-STATUS = 'FL' AND TR-PRINCIPAL = 0
                   PERFORM 5000-PRICE-TRADE
                   REWRITE TMF-REC FROM WC-TRADE-RECORD
           END-EVALUATE.
      *----------------------------------------------------------------*
      *> RULE TRD-BR-010 AVG = SUM(QTY X PX) / SUM(QTY), 6 DP HALF-UP
      *> RULE TRD-BR-011 PRINCIPAL = ROUND(FILLED X AVG X MULT, 2)
      *----------------------------------------------------------------*
       5000-PRICE-TRADE.
           MOVE 0 TO WS-SUM-QP WS-SUM-Q
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > TR-EXEC-CNT
               COMPUTE WS-SUM-QP = WS-SUM-QP +
                   TR-EXEC-QTY(WS-I) * TR-EXEC-PRICE(WS-I)
               ADD TR-EXEC-QTY(WS-I) TO WS-SUM-Q
           END-PERFORM
           IF WS-SUM-Q = 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE TR-AVG-PRICE ROUNDED = WS-SUM-QP / WS-SUM-Q
           COMPUTE TR-PRINCIPAL ROUNDED =
               TR-FILLED-QTY * TR-AVG-PRICE * TR-PRICE-MULT
           MOVE 0 TO TR-ACCRUED-INT
           IF TR-ASSET-CLASS = 'CB' OR TR-ASSET-CLASS = 'TS'
               PERFORM 5100-ACCRUED-INTEREST
           END-IF
           ADD TR-PRINCIPAL TO WS-CTL-AMOUNT
           DISPLAY 'TRDB2100 ' TR-TRADE-ID ' FILLED ' TR-FILLED-QTY
                   ' AVG ' TR-AVG-PRICE ' PRINCIPAL ' TR-PRINCIPAL
                   ' AI ' TR-ACCRUED-INT.
      *----------------------------------------------------------------*
      *> RULE REF-BR-030/031 ACCRUED INTEREST FROM THE LAST COUPON TO
      *> SETTLEMENT (S = T+1 ON THE SECURITY'S SETTLEMENT CALENDAR,
      *> STL-BR-001) USING THE BOND'S DAY-COUNT CONVENTION.
      *----------------------------------------------------------------*
       5100-ACCRUED-INTEREST.
           MOVE TR-SECURITY-ID TO SECF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           MOVE TR-SECURITY-ID TO BTF-KEY
           READ BOND-FILE INTO REF-BONDTERM-REC
               INVALID KEY
                   MOVE 'REF-BR-030' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'BOND TERMS MISSING - NO ACCRUED INTEREST'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           IF BT-FLAT-FLAG = 'Y'
               EXIT PARAGRAPH
           END-IF
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD '         TO CL-FUNCTION
           MOVE SM-SETTLE-CAL  TO CL-CALENDAR-ID
           MOVE TR-TRADE-DATE  TO CL-DATE-IN
           MOVE 1              TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-DATE-OUT TO WS-SETTLE-DATE
           INITIALIZE REF-COUPON-PARMS
           MOVE BT-MATURITY-DATE TO CP-MATURITY-DATE
           MOVE BT-COUPON-FREQ   TO CP-COUPON-FREQ
           MOVE BT-EOM-FLAG      TO CP-EOM-FLAG
           MOVE WS-SETTLE-DATE   TO CP-AS-OF-DATE
           CALL 'REFU0310' USING REF-COUPON-PARMS
           INITIALIZE REF-DAYCOUNT-PARMS
           MOVE BT-DAY-COUNT     TO DC-CONVENTION
           MOVE BT-EOM-FLAG      TO DC-EOM-FLAG
           MOVE BT-FLAT-FLAG     TO DC-FLAT-FLAG
           MOVE CP-PREV-COUPON   TO DC-START-DATE
           MOVE WS-SETTLE-DATE   TO DC-END-DATE
           MOVE CP-NEXT-COUPON   TO DC-PERIOD-END-DATE
           MOVE TR-FILLED-QTY    TO DC-FACE
           MOVE BT-COUPON-RATE   TO DC-COUPON-RATE
           MOVE BT-COUPON-FREQ   TO DC-COUPON-FREQ
           CALL 'REFU0300' USING REF-DAYCOUNT-PARMS
           MOVE DC-ACCRUED TO TR-ACCRUED-INT
           DISPLAY 'TRDB2100 ' TR-TRADE-ID ' AI ' BT-DAY-COUNT
                   ' FROM ' CP-PREV-COUPON ' TO ' WS-SETTLE-DATE
                   ' DAYS ' DC-DAYS.
       COPY WCPSTD.
