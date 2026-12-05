      *================================================================*
      * RECB2400 - GL VS SUBLEDGER PROOFS                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRECGLSB STEP RG010, AFTER THE TRIAL BALANCE.              *
      * PROVES EACH CONTROL ACCOUNT AGAINST ITS SUBLEDGER (GLX-BR-025):*
      *   1200-00  CLIENT DEBITS  = BOOKED UNSETTLED BUYS (NET)        *
      *   2200-00  CLIENT CREDITS = BOOKED UNSETTLED SELLS (NET)       *
      *   1220-00  FAILS TO DELIVER = STL OPEN/BOUGHT-IN FAILS         *
      *   2400-00  ACCRUED COMP     = ADV PAYOUT LEGS (NOT YET PAID)   *
      *   2500-00  UNBILLED FEES    = 0 UNTIL FEE BILLING IS BUILT     *
      * A DIFFERENCE > 0.00 (REC-BR-010) OPENS OR UPDATES A GL-SUBL    *
      * BREAK KEYED 'GL-SUBL <ACCOUNT>'; A LATER MATCH RESOLVES IT     *
      * (REC-BR-005). CANCELLED ORIGINALS, REVERSALS AND HOUSE ERROR   *
      * ACCOUNTS (ERR*) ARE OUTSIDE THE CLIENT SUBLEDGER.              *
      * RC 4 WHEN ANY PROOF IS OUT.                                    *
      * RULES : GLX-BR-025, REC-BR-005, REC-BR-010, REC-BR-030         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECB2400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BAL-FILE     ASSIGN TO GLXBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS GBF-KEY FILE STATUS IS WS-FS-GB.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT OPTIONAL FAIL-FILE ASSIGN TO STLFAIL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SFF-KEY FILE STATUS IS WS-FS-SF.
           SELECT BRK-FILE     ASSIGN TO RECBRK
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS BKF-KEY FILE STATUS IS WS-FS-BK.
           SELECT RPT-FILE     ASSIGN TO GLSBRPT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BAL-FILE.
       01  GBF-REC.
           05  GBF-KEY                  PIC X(22).
           05  FILLER                   PIC X(128).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  FAIL-FILE.
       01  SFF-REC.
           05  SFF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  BRK-FILE.
       01  BKF-REC.
           05  BKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(234).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-GB                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-SF                     PIC X(2).
       01  WS-FS-BK                     PIC X(2).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-OUT-CNT                   PIC S9(4) COMP VALUE 0.
       01  WS-PERIOD                    PIC 9(6).
      *    ONE ROW PER PROOF: ACCOUNT, NAME, SIGN (+1 DEBIT NATURE)
       01  WS-PF-TAB.
           05  WS-PF OCCURS 5.
               10  WS-PF-ACCT           PIC X(10).
               10  WS-PF-NAME           PIC X(24).
               10  WS-PF-SIGN           PIC S9 COMP-3.
               10  WS-PF-GL             PIC S9(15)V99 COMP-3.
               10  WS-PF-SUB            PIC S9(15)V99 COMP-3.
               10  WS-PF-DIFF           PIC S9(15)V99 COMP-3.
               10  WS-PF-BRK            PIC X(16).
       01  RH1.
           05  FILLER PIC X(1)  VALUE '1'.
           05  FILLER PIC X(30) VALUE 'RECB2400  GL VS SUBLEDGER'.
           05  FILLER PIC X(12) VALUE 'BUS DATE '.
           05  RH1-DATE                 PIC 9(8).
           05  FILLER PIC X(6)  VALUE ' RUN '.
           05  RH1-RUN                  PIC X(16).
           05  FILLER PIC X(60) VALUE SPACES.
       01  RL.
           05  RL-CC                    PIC X(1) VALUE ' '.
           05  RL-ACCT                  PIC X(10).
           05  RL-NAME                  PIC X(25).
           05  RL-GL                    PIC -(13)9.99.
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  RL-SUB                   PIC -(13)9.99.
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  RL-DIFF                  PIC -(13)9.99.
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  RL-RESULT                PIC X(6).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  RL-BRK                   PIC X(16).
           05  FILLER                   PIC X(17) VALUE SPACES.
       01  WS-E-GL                      PIC -(13)9.99.
       01  WS-E-SUB                     PIC -(13)9.99.
       01  WS-E-DIFF                    PIC -(13)9.99.
       COPY GLXCBAL.
       COPY STLCFAIL.
       COPY RECCBRK.
       COPY WCSEQLNK.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RECB2400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 0100-SET-PROOFS
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           OPEN INPUT BAL-FILE TRDMAST-FILE FAIL-FILE
           OPEN I-O BRK-FILE
           OPEN OUTPUT RPT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-GB NOT = '00' OR WS-FS-TM NOT = '00'
              OR WS-FS-BK NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON GLXBAL/TRDMAST/RECBRK'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-GL-SIDE
           PERFORM 2000-TRADE-SIDE
           IF WS-FS-SF = '00'
               PERFORM 3000-FAIL-SIDE
           END-IF
           MOVE RX-BUS-DATE TO RH1-DATE
           MOVE RX-RUN-ID TO RH1-RUN
           WRITE RPT-REC FROM RH1
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               PERFORM 4000-PROVE
           END-PERFORM
           CLOSE BAL-FILE TRDMAST-FILE FAIL-FILE BRK-FILE RPT-FILE
                 REJECT-FILE AUDHIST-FILE
           IF WS-OUT-CNT > 0
               MOVE 4 TO WS-MAX-SEV
           END-IF
           MOVE WS-OUT-CNT TO WS-DISP-CNT
           DISPLAY 'RECB2400 PROOFS OUT OF BALANCE ' WS-DISP-CNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       0100-SET-PROOFS.
           INITIALIZE WS-PF-TAB
           MOVE '1200-00' TO WS-PF-ACCT(1)
           MOVE 'CLIENT DEBITS (CSH)' TO WS-PF-NAME(1)
           MOVE 1 TO WS-PF-SIGN(1)
           MOVE '2200-00' TO WS-PF-ACCT(2)
           MOVE 'CLIENT CREDITS (CSH)' TO WS-PF-NAME(2)
           MOVE -1 TO WS-PF-SIGN(2)
           MOVE '1220-00' TO WS-PF-ACCT(3)
           MOVE 'FAILS TO DELIVER (STL)' TO WS-PF-NAME(3)
           MOVE 1 TO WS-PF-SIGN(3)
           MOVE '2400-00' TO WS-PF-ACCT(4)
           MOVE 'ACCRUED COMP (ADV)' TO WS-PF-NAME(4)
           MOVE -1 TO WS-PF-SIGN(4)
           MOVE '2500-00' TO WS-PF-ACCT(5)
           MOVE 'UNBILLED FEES (FEE)' TO WS-PF-NAME(5)
           MOVE -1 TO WS-PF-SIGN(5).
      *> GL SIDE: CURRENT-PERIOD CLOSING OF EVERY COST CENTRE, NATURAL
      *> SIGN (DEBIT ACCOUNTS DR - CR, CREDIT ACCOUNTS CR - DR)
       1000-GL-SIDE.
           PERFORM UNTIL WS-FS-GB NOT = '00'
               READ BAL-FILE NEXT RECORD INTO GLX-BALANCE-REC
                   AT END MOVE '10' TO WS-FS-GB
               END-READ
               IF WS-FS-GB = '00' AND GB-PERIOD = WS-PERIOD
                   PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
                       IF GB-GL-ACCT = WS-PF-ACCT(WS-I)
                           COMPUTE WS-PF-GL(WS-I) = WS-PF-GL(WS-I)
                               + GB-CLOSING * WS-PF-SIGN(WS-I)
                       END-IF
                   END-PERFORM
               END-IF
           END-PERFORM.
      *> CSH PENDING = BOOKED CLIENT TRADES NOT YET SETTLED; ADV = LEGS
       2000-TRADE-SIDE.
           PERFORM UNTIL WS-FS-TM NOT = '00'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE '10' TO WS-FS-TM
               END-READ
               IF WS-FS-TM = '00'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2100-ONE-TRADE
               END-IF
           END-PERFORM.
       2100-ONE-TRADE.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > TR-PAYOUT-CNT OR WS-I > 4
               IF TR-PAY-PERIOD(WS-I) <= WS-PERIOD
                   ADD TR-PAY-AMT(WS-I) TO WS-PF-SUB(4)
               END-IF
           END-PERFORM
           IF TR-NET-AMOUNT = 0 OR TR-CURR-STATUS = 'CX'
              OR TR-CURR-STATUS = 'FL' OR TR-CURR-STATUS = 'SR'
              OR TR-REVERSAL-IND NOT = 'N'
              OR TR-ACCOUNT-NO(1:3) = 'ERR'
              OR TR-STL-STATUS = 'ST'
               EXIT PARAGRAPH
           END-IF
           IF TR-SIDE(1:1) = 'B'
               ADD TR-NET-AMOUNT TO WS-PF-SUB(1)
           ELSE
               ADD TR-NET-AMOUNT TO WS-PF-SUB(2)
           END-IF.
      *> STL SUBLEDGER: OPEN OR BOUGHT-IN (NOT YET DELIVERED) FAILS
       3000-FAIL-SIDE.
           PERFORM UNTIL WS-FS-SF NOT = '00'
               READ FAIL-FILE NEXT RECORD INTO STL-FAIL-REC
                   AT END MOVE '10' TO WS-FS-SF
               END-READ
               IF WS-FS-SF = '00'
                  AND (SF-OPEN OR SF-BOUGHT-IN)
                  AND SF-FAIL-DATE <= RX-BUS-DATE
                   ADD SF-PRINCIPAL TO WS-PF-SUB(3)
               END-IF
           END-PERFORM.
      *> RULE GLX-BR-025 / REC-BR-010 GL VS SUBLEDGER TOLERANCE 0.00
       4000-PROVE.
           COMPUTE WS-PF-DIFF(WS-I) = WS-PF-GL(WS-I) - WS-PF-SUB(WS-I)
           MOVE SPACES TO WS-PF-BRK(WS-I)
           PERFORM 4100-FIND-BREAK
           MOVE WS-PF-ACCT(WS-I) TO RL-ACCT
           MOVE WS-PF-NAME(WS-I) TO RL-NAME
           MOVE WS-PF-GL(WS-I)   TO RL-GL WS-E-GL
           MOVE WS-PF-SUB(WS-I)  TO RL-SUB WS-E-SUB
           MOVE WS-PF-DIFF(WS-I) TO RL-DIFF WS-E-DIFF
           IF WS-PF-DIFF(WS-I) = 0
               MOVE 'MATCH' TO RL-RESULT
               IF BKF-KEY NOT = SPACES AND WS-FS-BK = '00'
                   PERFORM 4300-RESOLVE
               END-IF
           ELSE
               MOVE 'BREAK' TO RL-RESULT
               ADD 1 TO WS-OUT-CNT
               PERFORM 4200-RAISE
           END-IF
           MOVE WS-PF-BRK(WS-I) TO RL-BRK
           WRITE RPT-REC FROM RL
           ADD 1 TO WS-WRITE-CNT
           DISPLAY 'RECB2400 PROOF ' WS-PF-ACCT(WS-I)(1:7)
                   ' GL ' WS-E-GL ' SUBL ' WS-E-SUB
                   ' DIFF ' WS-E-DIFF ' ' RL-RESULT.
      *> OPEN GL-SUBL BREAK FOR THIS ACCOUNT, IF ANY
       4100-FIND-BREAK.
           MOVE LOW-VALUES TO BKF-KEY
           START BRK-FILE KEY IS NOT LESS THAN BKF-KEY
               INVALID KEY MOVE SPACES TO BKF-KEY
                           EXIT PARAGRAPH
           END-START
           MOVE '00' TO WS-FS-BK
           PERFORM UNTIL WS-FS-BK NOT = '00'
               READ BRK-FILE NEXT RECORD INTO REC-BREAK-REC
                   AT END MOVE '10' TO WS-FS-BK
               END-READ
               IF WS-FS-BK = '00' AND BK-CATEGORY = 'GL-SUBL'
                  AND BK-ITEM-KEY(9:10) = WS-PF-ACCT(WS-I)
                  AND BK-STATUS NOT = 'RS' AND BK-STATUS NOT = 'CL'
                   MOVE BK-BREAK-ID TO WS-PF-BRK(WS-I)
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF WS-PF-BRK(WS-I) = SPACES
               MOVE SPACES TO BKF-KEY
           ELSE
               MOVE '00' TO WS-FS-BK
           END-IF.
      *> RULE REC-BR-030 CATEGORY GL-SUBL: NEW BREAK OR REFRESHED DIFF
       4200-RAISE.
           IF WS-PF-BRK(WS-I) NOT = SPACES
               MOVE WS-PF-GL(WS-I)   TO BK-SIDE-A-VAL
               MOVE WS-PF-SUB(WS-I)  TO BK-SIDE-B-VAL
               MOVE WS-PF-DIFF(WS-I) TO BK-DIFF
               MOVE RX-RUN-ID TO BK-RUN-ID
               REWRITE BKF-REC FROM REC-BREAK-REC
               EXIT PARAGRAPH
           END-IF
           INITIALIZE REC-BREAK-REC
           MOVE 'REC' TO SQP-APP
           MOVE 'BREAKID' TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SPACES TO BK-BREAK-ID
           STRING 'BK' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO BK-BREAK-ID
           MOVE 'GLSUBL' TO BK-RECON-ID
           MOVE 'GL-SUBL' TO BK-CATEGORY
           MOVE SPACES TO BK-ITEM-KEY
           STRING 'GL-SUBL ' WS-PF-ACCT(WS-I) DELIMITED BY SIZE
               INTO BK-ITEM-KEY
           MOVE WS-PF-GL(WS-I)   TO BK-SIDE-A-VAL
           MOVE WS-PF-SUB(WS-I)  TO BK-SIDE-B-VAL
           MOVE WS-PF-DIFF(WS-I) TO BK-DIFF
           MOVE RX-BUS-DATE TO BK-FIRST-SEEN
           MOVE 0 TO BK-AGE-BD
           MOVE '0-1  ' TO BK-BUCKET
           MOVE 'FIN-CTL' TO BK-OWNER-ROLE
           MOVE 'OP' TO BK-STATUS
           MOVE 'GLX-BR-025' TO BK-RULE-ID
           MOVE RX-RUN-ID TO BK-RUN-ID
           MOVE REC-BREAK-REC TO BKF-REC
           WRITE BKF-REC
               INVALID KEY
                   MOVE 'REC-BR-030' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE BK-BREAK-ID TO ER-RECORD-KEY
                   MOVE 'BK-BREAK-ID' TO ER-FIELD-NAME
                   MOVE BK-BREAK-ID TO ER-FIELD-VALUE
                   MOVE 'DUPLICATE BREAK ID' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-WRITE
           MOVE BK-BREAK-ID TO WS-PF-BRK(WS-I).
      *> RULE REC-BR-005 A LATER MATCH RESOLVES THE OPEN BREAK
       4300-RESOLVE.
           MOVE 'RS' TO BK-STATUS
           MOVE 0 TO BK-DIFF
           MOVE RX-RUN-ID TO BK-RUN-ID
           REWRITE BKF-REC FROM REC-BREAK-REC
           DISPLAY 'RECB2400 BREAK ' BK-BREAK-ID ' RESOLVED'.
       COPY WCPSTD.
