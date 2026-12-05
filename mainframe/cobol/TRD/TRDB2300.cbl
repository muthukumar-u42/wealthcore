      *================================================================*
      * TRDB2300 - COMMISSION, REGULATORY FEES AND NET AMOUNT          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDAVGP STEP TR030. FOR EVERY FILLED (FL) TRADE THAT HAS   *
      * NO CHARGES YET: COMMISSION FROM THE FEE SCHEDULE (FEEU1300),    *
      * SEC SECTION 31 FEE (TRDU2310), FINRA TAF (TRDU2320), HANDLING   *
      * FEE, MARKUP REVIEW FOR PRINCIPAL TRADES, AND THE NET AMOUNT.    *
      * RESTARTABLE: SELECTION IS IDEMPOTENT (NET AMOUNT = 0 MEANS NOT  *
      * YET CHARGED) AND A COMMIT IS TAKEN EVERY RX-COMMIT-FREQ TRADES; *
      * ON RESTART THE SCAN IS REPOSITIONED AFTER THE RESTART KEY.      *
      * I-O: TRDMAST  READ: ACCTMAST, REFSEC, FEESCHD (VIA FEEU1300)   *
      * RULES : TRD-BR-030..037, WC-NUM-001                            *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDB2300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SECF-KEY FILE STATUS IS WS-FS-SEC.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  SEC-FILE.
       01  SECF-REC.
           05  SECF-KEY                 PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-SEC                    PIC X(2).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-SINCE-COMMIT              PIC 9(5) VALUE 0.
       01  WS-HANDLING                  PIC S9(7)V99 COMP-3.
       01  WS-WAIVE-AUM                 PIC S9(13)V99 COMP-3.
       01  WS-MARKUP-PCT                PIC S9(5)V9(4) COMP-3.
       01  WS-DISP-PCT                  PIC -ZZZ9.9999.
       01  SEC-FEE-PARMS.
           05  SF-SIDE                  PIC X(2).
           05  SF-COVERED               PIC X(1).
           05  SF-TRADE-DATE            PIC 9(8).
           05  SF-PRINCIPAL             PIC S9(13)V99   COMP-3.
           05  SF-FEE                   PIC S9(7)V99    COMP-3.
           05  SF-RESULT                PIC X(2).
       01  TAF-PARMS.
           05  TF-SIDE                  PIC X(2).
           05  TF-COVERED               PIC X(1).
           05  TF-ASSET-CLASS           PIC X(2).
           05  TF-TRADE-DATE            PIC 9(8).
           05  TF-QTY                   PIC S9(13)V9(4) COMP-3.
           05  TF-FEE                   PIC S9(7)V99    COMP-3.
           05  TF-RESULT                PIC X(2).
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY REFCSECM.
       COPY FEECCLNK.
       COPY REFCPLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDB2300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACCT-FILE SEC-FILE
           OPEN I-O TRDMAST-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-AC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST OR ACCTMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-PARAMS
           PERFORM 2000-POSITION
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   ADD 1 TO WS-READ-CNT
                   IF TR-CURR-STATUS = 'FL' AND TR-NET-AMOUNT = 0
                      AND TR-PRINCIPAL > 0
                       PERFORM 3000-CHARGE
                   END-IF
               END-IF
           END-PERFORM
           CLOSE TRDMAST-FILE ACCT-FILE SEC-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-PARAMS.
           MOVE 'HANDLING_FEE'  TO PP-PARAM-ID
           MOVE RX-BUS-DATE     TO PP-AS-OF-DATE
           CALL 'REFU0400' USING REF-PARM-PARMS
           MOVE PP-VALUE TO WS-HANDLING
           MOVE 'HANDLING_WAIVE' TO PP-PARAM-ID
           CALL 'REFU0400' USING REF-PARM-PARMS
           MOVE PP-VALUE TO WS-WAIVE-AUM.
      *> RULE BO-CR-02 RESTART REPOSITIONS AFTER THE LAST COMMITTED KEY
       2000-POSITION.
           MOVE 'N' TO WS-SCAN-END
           IF RX-RESTART-MODE = 'R' AND RX-RESTART-KEY NOT = SPACES
               MOVE RX-RESTART-KEY(1:20) TO TMF-KEY
               DISPLAY 'TRDB2300 RESTART AFTER ' TMF-KEY
               START TRDMAST-FILE KEY IS GREATER THAN TMF-KEY
                   INVALID KEY MOVE 'Y' TO WS-SCAN-END
               END-START
           ELSE
               MOVE LOW-VALUES TO TMF-KEY
               START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
                   INVALID KEY MOVE 'Y' TO WS-SCAN-END
               END-START
           END-IF.
      *----------------------------------------------------------------*
       3000-CHARGE.
           MOVE TR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'TRD-BR-030' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'ACCOUNT NOT ON FILE - TRADE NOT CHARGED'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           MOVE TR-SECURITY-ID TO SECF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY INITIALIZE REF-SECMAST-REC
           END-READ
           PERFORM 3100-COMMISSION
           PERFORM 3200-REG-FEES
           PERFORM 3300-HANDLING
           PERFORM 3400-MARKUP
           PERFORM 3500-NET
           MOVE 'TRD' TO SP-STAGE
           MOVE 'FL'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT
           DISPLAY 'TRDB2300 ' TR-TRADE-ID ' COMM ' TR-COMMISSION
                   ' SEC ' TR-SEC-FEE ' TAF ' TR-TAF-FEE
                   ' HDL ' TR-OTHER-FEE ' NET ' TR-NET-AMOUNT
           ADD 1 TO WS-SINCE-COMMIT
           IF WS-SINCE-COMMIT >= RX-COMMIT-FREQ
               MOVE TR-TRADE-ID TO RX-RESTART-KEY
               MOVE WS-WRITE-CNT TO WS-CTL-COUNT
               PERFORM 9300-CHECKPOINT
               MOVE 0 TO WS-SINCE-COMMIT
           END-IF.
      *> RULE TRD-BR-030/031/032 COMMISSION FROM THE ACCOUNT SCHEDULE;
      *> ADVISORY (WRAP) ACCOUNTS PAY NO COMMISSION (WAIVER 'WR')
       3100-COMMISSION.
           INITIALIZE FEE-COMM-PARMS
           IF TR-ASSET-CLASS = 'CB' OR TR-ASSET-CLASS = 'TS'
               MOVE AC-COMM-SCHED-FI TO FC-SCHED-ID
           ELSE
               MOVE AC-COMM-SCHED-EQ TO FC-SCHED-ID
           END-IF
           MOVE AC-ACCT-TYPE     TO FC-ACCT-TYPE
           MOVE TR-ASSET-CLASS   TO FC-ASSET-CLASS
           MOVE TR-PRINCIPAL     TO FC-PRINCIPAL
           MOVE TR-FILLED-QTY    TO FC-FACE-QTY
           CALL 'FEEU1300' USING FEE-COMM-PARMS
           IF NOT FC-OK
               MOVE 'TRD-BR-030' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'FC-SCHED-ID' TO ER-FIELD-NAME
               MOVE FC-SCHED-ID TO ER-FIELD-VALUE
               MOVE 'COMMISSION SCHEDULE NOT FOUND - ZERO CHARGED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           MOVE FC-COMMISSION TO TR-COMMISSION
           MOVE FC-WAIVER-CD  TO TR-FEE-WAIVER-CD
           IF AC-ADVISORY
               MOVE 0    TO TR-COMMISSION
               MOVE 'WR' TO TR-FEE-WAIVER-CD
           END-IF.
      *> RULE TRD-BR-033/034 SEC SECTION 31 AND FINRA TAF ON SELLS
       3200-REG-FEES.
           MOVE TR-SIDE         TO SF-SIDE TF-SIDE
           MOVE SM-SEC31-COVERED TO SF-COVERED
           IF TR-ASSET-CLASS = 'CB' OR TR-ASSET-CLASS = 'TS'
               MOVE 'N' TO SF-COVERED
           END-IF
           MOVE TR-TRADE-DATE   TO SF-TRADE-DATE TF-TRADE-DATE
           MOVE TR-PRINCIPAL    TO SF-PRINCIPAL
           CALL 'TRDU2310' USING SEC-FEE-PARMS
           MOVE SF-FEE TO TR-SEC-FEE
           MOVE SM-TAF-COVERED  TO TF-COVERED
           MOVE TR-ASSET-CLASS  TO TF-ASSET-CLASS
           MOVE TR-FILLED-QTY   TO TF-QTY
           IF TR-ASSET-CLASS = 'TS'
               MOVE 'N' TO TF-COVERED
           END-IF
           CALL 'TRDU2320' USING TAF-PARMS
           MOVE TF-FEE TO TR-TAF-FEE.
      *> RULE TRD-BR-036 HANDLING FEE PER CONFIRM WITHOUT E-DELIVERY,
      *> WAIVED FOR HOUSEHOLDS WITH AUM >= HANDLING_WAIVE
       3300-HANDLING.
           MOVE 0 TO TR-OTHER-FEE
           IF AC-EDELIVERY NOT = 'Y' AND AC-HH-AUM < WS-WAIVE-AUM
              AND NOT AC-ADVISORY AND NOT AC-HOUSE
               MOVE WS-HANDLING TO TR-OTHER-FEE
           END-IF.
      *> RULE TRD-BR-035 PRINCIPAL CAPACITY: MARKUP VS PREVAILING MARKET
      *> PRICE (LAST PRICE); > 5% NEEDS SUPERVISOR REVIEW (FINRA 2121)
       3400-MARKUP.
           IF TR-CAPACITY NOT = 'P' OR SM-LAST-PRICE = 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-MARKUP-PCT ROUNDED =
               (TR-AVG-PRICE - SM-LAST-PRICE) / SM-LAST-PRICE * 100
           IF TR-SIDE = 'S ' OR TR-SIDE = 'SS'
               COMPUTE WS-MARKUP-PCT = 0 - WS-MARKUP-PCT
           END-IF
           IF WS-MARKUP-PCT > 5
               MOVE 'TRD-BR-035' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'MARKUP-PCT' TO ER-FIELD-NAME
               MOVE WS-MARKUP-PCT TO WS-DISP-PCT
               MOVE WS-DISP-PCT TO ER-FIELD-VALUE
               MOVE 'MARKUP OVER 5% OF PMP - SUPERVISOR REVIEW'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
      *> RULE TRD-BR-037 NET AMOUNT
       3500-NET.
           IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
               COMPUTE TR-NET-AMOUNT = TR-PRINCIPAL + TR-ACCRUED-INT
                   + TR-COMMISSION + TR-OTHER-FEE
           ELSE
               COMPUTE TR-NET-AMOUNT = TR-PRINCIPAL + TR-ACCRUED-INT
                   - TR-COMMISSION - TR-SEC-FEE - TR-TAF-FEE
                   - TR-OTHER-FEE
           END-IF.
       COPY WCPSTD.
