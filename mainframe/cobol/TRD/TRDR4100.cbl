      *================================================================*
      * TRDR4100 - TRADE CONFIRMATIONS (RULE 10B-10)                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDCONF STEP TR010. FOR EVERY BOOKED TRADE WITHOUT A       *
      * CONFIRM: ASSIGNS THE CONFIRM NUMBER, PRINTS THE CONFIRM TO THE  *
      * PRINT STREAM CONFPRT (133-BYTE ASA LINES, RENDERED TO PDF BY    *
      * THE DOCUMENT SERVICE), STAMPS TRD CF, CONFIRM STATUS G. DEBT    *
      * CONFIRMS CARRY YIELD (LOWER OF YTM AND YTC = YIELD-TO-WORST),   *
      * ACCRUED INTEREST AND THE CALLABLE WARNING. CANCEL RECORDS GET A *
      * CANCEL CONFIRM REFERENCING THE ORIGINAL CONFIRM NUMBER.         *
      * I-O: TRDMAST  READ: REFSEC, REFBOND, CLIACCT, REFCAL           *
      * RULES : TRD-BR-050, TRD-BR-051, TRD-BR-052, STL-BR-001         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDR4100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SECF-KEY FILE STATUS IS WS-FS-SEC.
           SELECT BOND-FILE    ASSIGN TO REFBOND
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS BTF-KEY FILE STATUS IS WS-FS-BT.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT PRINT-FILE   ASSIGN TO CONFPRT
               ORGANIZATION IS SEQUENTIAL.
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
       FD  SEC-FILE.
       01  SECF-REC.
           05  SECF-KEY                 PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  BOND-FILE.
       01  BTF-REC.
           05  BTF-KEY                  PIC X(12).
           05  FILLER                   PIC X(188).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  PRINT-FILE RECORDING MODE F.
       01  PRINT-REC                    PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-SEC                    PIC X(2).
       01  WS-FS-BT                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-IS-BOND                   PIC X(1).
       01  WS-SETTLE                    PIC 9(8).
       01  WS-YTM                       PIC S9(3)V9(4) COMP-3.
       01  WS-YTC                       PIC S9(3)V9(4) COMP-3.
       01  WS-YIELD                     PIC S9(3)V9(4) COMP-3.
       01  WS-YLD-BASIS                 PIC X(3).
       01  WS-ORIG-CONF                 PIC X(12).
       01  WS-SAVE-REC                  PIC X(3000).
       01  WS-LINE.
           05  WS-CC                    PIC X(1).
           05  WS-TXT                   PIC X(132).
       01  WS-E-QTY                     PIC Z,ZZZ,ZZZ,ZZ9.9999.
       01  WS-E-PX                      PIC ZZZ,ZZ9.9999.
       01  WS-E-AMT                     PIC Z,ZZZ,ZZZ,ZZ9.99-.
       01  WS-E-YLD                     PIC ZZ9.9999-.
       01  WS-E-DATE                    PIC 9999/99/99.
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCBOND.
       COPY CLICACCT.
       COPY WCCALLNK.
       COPY REFCYLD.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDR4100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT SEC-FILE BOND-FILE ACCT-FILE
           OPEN I-O TRDMAST-FILE
           OPEN OUTPUT PRINT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-SEC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST OR REFSEC'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO TMF-KEY
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   ADD 1 TO WS-READ-CNT
                   IF TR-CONFIRM-STATUS = SPACE
                      AND TR-TRADE-DATE <= RX-BUS-DATE
                      AND TR-TRADE-DATE > 0
                      AND ((TR-NET-AMOUNT NOT = 0 AND
                            TR-CURR-STATUS NOT = 'FL' AND
                            TR-CURR-STATUS NOT = 'CX') OR
                           TR-REVERSAL-IND = 'C')
                       PERFORM 2000-CONFIRM
                   END-IF
               END-IF
           END-PERFORM
           CLOSE TRDMAST-FILE SEC-FILE BOND-FILE ACCT-FILE PRINT-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       2000-CONFIRM.
           MOVE TR-SECURITY-ID TO SECF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY INITIALIZE REF-SECMAST-REC
           END-READ
           MOVE TR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY INITIALIZE CLI-ACCOUNT-REC
           END-READ
           MOVE 'N' TO WS-IS-BOND
           IF TR-ASSET-CLASS = 'CB' OR TR-ASSET-CLASS = 'TS'
               MOVE 'Y' TO WS-IS-BOND
           END-IF
           PERFORM 2100-SETTLE-DATE
      *> RULE TRD-BR-050 CONFIRM NUMBER C + YYMMDD + LAST 5 OF THE ID
           STRING 'C' TR-TRADE-DATE(3:6) TR-TRADE-ID(16:5)
               DELIMITED BY SIZE INTO TR-CONFIRM-NO
           MOVE 0 TO WS-YIELD
           IF WS-IS-BOND = 'Y'
               PERFORM 3000-YIELD
           END-IF
      *> RULE TRD-BR-051 WRAP + CONSENT -> STATEMENT IN LIEU, NO PRINT
           IF AC-ADVISORY AND AC-STMT-IN-LIEU = 'Y'
               DISPLAY 'TRDR4100 ' TR-TRADE-ID ' STATEMENT IN LIEU'
           ELSE
               IF TR-REVERSAL-IND = 'C'
                   PERFORM 4500-PRINT-CANCEL
               ELSE
                   PERFORM 4000-PRINT
               END-IF
           END-IF
           MOVE 'TRD' TO SP-STAGE
           MOVE 'CF'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
           IF TR-REVERSAL-IND = 'C'
               MOVE 'C' TO TR-CONFIRM-STATUS
           ELSE
               PERFORM 9100-STAMP-RECORD
               MOVE 'G' TO TR-CONFIRM-STATUS
           END-IF
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT
      *    THE RANDOM READ OF THE ORIGINAL MOVED THE FILE POSITION
           IF TR-REVERSAL-IND = 'C'
               MOVE TR-TRADE-ID TO TMF-KEY
               START TRDMAST-FILE KEY IS GREATER THAN TMF-KEY
                   INVALID KEY MOVE 'Y' TO WS-SCAN-END
               END-START
           END-IF
           DISPLAY 'TRDR4100 ' TR-TRADE-ID ' CONFIRM ' TR-CONFIRM-NO
                   ' YIELD ' WS-YIELD.
      *> RULE STL-BR-001 S = T + 1 BUSINESS DAY ON THE SETTLE CALENDAR
       2100-SETTLE-DATE.
           IF TR-SETTLE-DATE NOT = 0
               MOVE TR-SETTLE-DATE TO WS-SETTLE
               EXIT PARAGRAPH
           END-IF
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD '        TO CL-FUNCTION
           MOVE SM-SETTLE-CAL TO CL-CALENDAR-ID
           IF CL-CALENDAR-ID = SPACES
               MOVE 'NYSE' TO CL-CALENDAR-ID
           END-IF
           MOVE TR-TRADE-DATE TO CL-DATE-IN
           MOVE 1             TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-DATE-OUT TO WS-SETTLE.
      *> RULE TRD-BR-050 YIELD = LOWER OF YTM AND YIELD TO FIRST CALL
       3000-YIELD.
           MOVE TR-SECURITY-ID TO BTF-KEY
           READ BOND-FILE INTO REF-BONDTERM-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           INITIALIZE REF-YIELD-PARMS
           MOVE WS-SETTLE        TO YL-SETTLE-DATE
           MOVE BT-MATURITY-DATE TO YL-REDEMP-DATE
           MOVE 100              TO YL-REDEMP-VALUE
           MOVE BT-COUPON-RATE   TO YL-COUPON-RATE
           MOVE BT-COUPON-FREQ   TO YL-COUPON-FREQ
           MOVE BT-DAY-COUNT     TO YL-DAY-COUNT
           MOVE BT-EOM-FLAG      TO YL-EOM-FLAG
           MOVE TR-AVG-PRICE     TO YL-CLEAN-PRICE
           CALL 'REFU0320' USING REF-YIELD-PARMS
           MOVE YL-YIELD-PCT TO WS-YTM WS-YIELD
           MOVE 'YTM' TO WS-YLD-BASIS
           IF BT-CALL-FLAG = 'Y' AND BT-FIRST-CALL-DATE > WS-SETTLE
               MOVE BT-FIRST-CALL-DATE  TO YL-REDEMP-DATE
               MOVE BT-FIRST-CALL-PRICE TO YL-REDEMP-VALUE
               CALL 'REFU0320' USING REF-YIELD-PARMS
               MOVE YL-YIELD-PCT TO WS-YTC
               IF YL-OK AND WS-YTC < WS-YTM
                   MOVE WS-YTC TO WS-YIELD
                   MOVE 'YTC' TO WS-YLD-BASIS
               END-IF
           END-IF.
      *----------------------------------------------------------------*
       4000-PRINT.
           MOVE '1' TO WS-CC
           MOVE SPACES TO WS-TXT
           STRING 'WEALTHCORE SECURITIES (SYNTHETIC)      '
                  'TRADE CONFIRMATION   CONFIRM NO ' TR-CONFIRM-NO
               DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           MOVE '0' TO WS-CC
           STRING 'ACCOUNT ' TR-ACCOUNT-NO '   CAPACITY '
                  TR-CAPACITY ' (A=AGENT P=PRINCIPAL)   SOLICITED '
                  TR-SOLICITED-IND DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           MOVE TR-TRADE-DATE TO WS-E-DATE
           STRING 'TRADE DATE ' WS-E-DATE '  TIME ON REQUEST'
               DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           MOVE WS-SETTLE TO WS-E-DATE
           STRING 'SETTLEMENT DATE ' WS-E-DATE DELIMITED BY SIZE
               INTO WS-TXT
           PERFORM 4900-PUT
           IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
               MOVE 'YOU BOUGHT' TO WS-TXT
           ELSE
               MOVE 'YOU SOLD' TO WS-TXT
           END-IF
           MOVE '0' TO WS-CC
           PERFORM 4900-PUT
           STRING SM-DESCRIPTION '  CUSIP ' SM-CUSIP
               DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           MOVE TR-FILLED-QTY TO WS-E-QTY
           COMPUTE WS-E-PX ROUNDED = TR-AVG-PRICE
           STRING 'QUANTITY ' WS-E-QTY '   PRICE ' WS-E-PX
               DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           MOVE TR-PRINCIPAL TO WS-E-AMT
           STRING 'PRINCIPAL           ' WS-E-AMT DELIMITED BY SIZE
               INTO WS-TXT
           PERFORM 4900-PUT
           IF WS-IS-BOND = 'Y'
               MOVE TR-ACCRUED-INT TO WS-E-AMT
               STRING 'ACCRUED INTEREST    ' WS-E-AMT
                   DELIMITED BY SIZE INTO WS-TXT
               PERFORM 4900-PUT
           END-IF
           MOVE TR-COMMISSION TO WS-E-AMT
           STRING 'COMMISSION          ' WS-E-AMT DELIMITED BY SIZE
               INTO WS-TXT
           PERFORM 4900-PUT
           IF TR-SEC-FEE NOT = 0
               MOVE TR-SEC-FEE TO WS-E-AMT
               STRING 'SEC FEE             ' WS-E-AMT
                   DELIMITED BY SIZE INTO WS-TXT
               PERFORM 4900-PUT
           END-IF
           IF TR-TAF-FEE NOT = 0
               MOVE TR-TAF-FEE TO WS-E-AMT
               STRING 'FINRA TAF           ' WS-E-AMT
                   DELIMITED BY SIZE INTO WS-TXT
               PERFORM 4900-PUT
           END-IF
           IF TR-OTHER-FEE NOT = 0
               MOVE TR-OTHER-FEE TO WS-E-AMT
               STRING 'HANDLING FEE        ' WS-E-AMT
                   DELIMITED BY SIZE INTO WS-TXT
               PERFORM 4900-PUT
           END-IF
           MOVE TR-NET-AMOUNT TO WS-E-AMT
           STRING 'NET AMOUNT          ' WS-E-AMT DELIMITED BY SIZE
               INTO WS-TXT
           PERFORM 4900-PUT
           IF WS-IS-BOND = 'Y'
               MOVE WS-YIELD TO WS-E-YLD
               STRING 'YIELD (' WS-YLD-BASIS ')         ' WS-E-YLD '%'
                   DELIMITED BY SIZE INTO WS-TXT
               PERFORM 4900-PUT
               IF BT-CALL-FLAG = 'Y'
                   MOVE 'THIS SECURITY IS CALLABLE. YIELD SHOWN IS THE'
                     TO WS-TXT
                   PERFORM 4900-PUT
                   MOVE 'LOWER OF YIELD TO MATURITY AND YIELD TO CALL.'
                     TO WS-TXT
                   PERFORM 4900-PUT
               END-IF
           END-IF.
      *> RULE TRD-BR-052 CANCEL CONFIRM REFERENCES THE ORIGINAL CONFIRM
       4500-PRINT-CANCEL.
           MOVE WC-TRADE-RECORD TO WS-SAVE-REC
           MOVE SPACES TO WS-ORIG-CONF
           MOVE TR-ORIG-TRADE-ID TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               NOT INVALID KEY MOVE TR-CONFIRM-NO TO WS-ORIG-CONF
           END-READ
           MOVE WS-SAVE-REC TO WC-TRADE-RECORD
           MOVE '1' TO WS-CC
           STRING 'WEALTHCORE SECURITIES (SYNTHETIC)      '
                  'CANCELLATION NOTICE  CONFIRM NO ' TR-CONFIRM-NO
               DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           MOVE '0' TO WS-CC
           STRING 'ACCOUNT ' TR-ACCOUNT-NO '   THE TRADE ON CONFIRM '
                  WS-ORIG-CONF ' (' TR-ORIG-TRADE-ID ') IS CANCELLED'
               DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           STRING SM-DESCRIPTION '  CUSIP ' SM-CUSIP
               DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           MOVE TR-FILLED-QTY TO WS-E-QTY
           MOVE TR-NET-AMOUNT TO WS-E-AMT
           STRING 'QUANTITY ' WS-E-QTY '   NET AMOUNT ' WS-E-AMT
               DELIMITED BY SIZE INTO WS-TXT
           PERFORM 4900-PUT
           MOVE TR-TRADE-ID TO TMF-KEY.
       4900-PUT.
           WRITE PRINT-REC FROM WS-LINE
           MOVE ' ' TO WS-CC
           MOVE SPACES TO WS-TXT.
       COPY WCPSTD.
