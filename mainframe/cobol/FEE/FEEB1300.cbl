      *================================================================*
      * FEEB1300 - COMMISSION DISCOUNT / WAIVER APPLICATION            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEDISC STEP FE020, TRD-EOD AFTER JTRDAVGP / JTRDCXLP AND  *
      * BEFORE THE CONFIRM (JTRDCONF), SO THE CONFIRM, THE SETTLEMENT   *
      * AMOUNT AND THE ADVISOR CREDIT ALL SEE THE DISCOUNTED FIGURE.    *
      * 1. LOADS TODAY'S APPROVED REQUESTS (FE04 / FEESP005-006, LANDED *
      *    AS FEE.IN.WAIVER) INTO THE WAIVER KSDS, STATUS P.            *
      * 2. EVERY BOOKED TRADE NOT YET FEE-STAMPED GETS ITS SCHEDULE ID  *
      *    (TR-FEE-SCHED-ID) AND THE FA STAMP. IF A PENDING REQUEST     *
      *    EXISTS FOR ITS ORDER AND THE APPROVAL MATCHES THE DISCOUNT   *
      *    BAND, THE DISCOUNT IS APPLIED: COMMISSION, NET AMOUNT AND    *
      *    SPLIT CREDITS ARE RECALCULATED AND A FEEDISCB/S GL REQUEST   *
      *    (DR 4000-00 / CR 1200-00 OR 2200-00) GOES TO GLX.IN.FEE.     *
      * A REQUEST THAT FAILS ITS APPROVAL IS MARKED R WITH THE RULE ID; *
      * THE TRADE KEEPS THE SCHEDULE COMMISSION (SEVERITY 4).           *
      * RULES : FEE-BR-002, CTR-BR-020, TRD-BR-037, TRD-BR-041          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB1300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT WREQ-FILE    ASSIGN TO WAIVREQ
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-WQ.
           SELECT WAIV-FILE    ASSIGN TO FEEWAIV
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS WVF-KEY FILE STATUS IS WS-FS-WV.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  WREQ-FILE RECORDING MODE F.
       01  WREQ-REC                     PIC X(150).
       FD  WAIV-FILE.
       01  WVF-REC.
           05  FILLER                   PIC X(2).
           05  WVF-KEY                  PIC X(16).
           05  FILLER                   PIC X(132).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-WQ                     PIC X(2).
       01  WS-FS-WV                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-REQ-EOF                   PIC X(1) VALUE 'N'.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-PRIMARY                   PIC S9(4) COMP.
       01  WS-OTHERS                    PIC S9(9)V99 COMP-3.
       01  WS-PCT                       PIC S9(3)V99 COMP-3.
       01  WS-DISC                      PIC S9(9)V99 COMP-3.
       01  WS-BRANCH                    PIC X(6).
       01  WS-OK                        PIC X(1).
       01  WS-RULE                      PIC X(10).
       01  WS-MSG                       PIC X(60).
       01  WS-LOADED                    PIC S9(9) COMP VALUE 0.
       01  WS-APPLIED                   PIC S9(9) COMP VALUE 0.
       01  WS-E-AMT                     PIC -ZZZ,ZZ9.99.
       01  WS-E-PCT                     PIC ZZ9.99.
       COPY FEECWAIV.
       COPY CLICACCT.
       COPY GLXCPOST.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB1300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT WREQ-FILE ACCT-FILE
           OPEN I-O WAIV-FILE TRDMAST-FILE
           OPEN OUTPUT GLPOST-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-WV NOT = '00' OR WS-FS-TM NOT = '00'
              OR WS-FS-AC NOT = '00' OR WS-FS-WQ NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON WAIVREQ/FEEWAIV/TRDMAST/CLIACCT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 9520-POST-HEADER
           PERFORM 1000-LOAD-REQUESTS
           PERFORM 2000-SCAN-TRADES
           PERFORM 9530-POST-TRAILER
           CLOSE WREQ-FILE ACCT-FILE WAIV-FILE TRDMAST-FILE
                 GLPOST-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-LOADED TO WS-DISP-CNT
           DISPLAY 'FEEB1300 REQUESTS LOADED ' WS-DISP-CNT
           MOVE WS-APPLIED TO WS-DISP-CNT
           DISPLAY 'FEEB1300 DISCOUNTS APPLIED ' WS-DISP-CNT
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
      * 1. TODAY'S LANDED REQUESTS -> WAIVER KSDS (HEADER/TRAILER AND  *
      *    AN EMPTY FEED - NO REQUESTS TODAY - ARE SKIPPED)             *
      *----------------------------------------------------------------*
       1000-LOAD-REQUESTS.
           PERFORM UNTIL WS-REQ-EOF = 'Y'
               READ WREQ-FILE INTO FEE-WAIVER-REC
                   AT END MOVE 'Y' TO WS-REQ-EOF
               END-READ
               IF WS-REQ-EOF NOT = 'Y' AND FW-REC-TYPE = 'FW'
                   ADD 1 TO WS-READ-CNT
                   MOVE 'P' TO FW-STATUS
                   MOVE SPACES TO FW-TRADE-ID FW-REJECT-RULE
                   MOVE 0 TO FW-SCHED-COMM FW-DISCOUNT-AMT
                             FW-APPLIED-DATE
                   MOVE FEE-WAIVER-REC TO WVF-REC
                   WRITE WVF-REC
                       INVALID KEY
                           MOVE 'FEE-BR-002' TO ER-RULE-ID
                           MOVE 4 TO ER-SEVERITY
                           MOVE FW-ORDER-ID TO ER-RECORD-KEY
                           MOVE 'FW-REQUEST-ID' TO ER-FIELD-NAME
                           MOVE FW-REQUEST-ID TO ER-FIELD-VALUE
                           MOVE 'DUPLICATE DISCOUNT REQUEST FOR ORDER'
                             TO ER-MESSAGE
                           PERFORM 9200-WRITE-REJECT
                       NOT INVALID KEY
                           ADD 1 TO WS-LOADED
                   END-WRITE
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * 2. BOOKED TRADES WITHOUT A FEE STAMP                           *
      *----------------------------------------------------------------*
       2000-SCAN-TRADES.
           MOVE LOW-VALUES TO TMF-KEY
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL END-OF-INPUT
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF NOT END-OF-INPUT
                   IF TR-NET-AMOUNT NOT = 0
                      AND TR-CURR-STATUS NOT = 'FL'
                      AND TR-CURR-STATUS NOT = 'CX'
                      AND TR-FEE-SCHED-ID = SPACES
                      AND TR-TRADE-DATE <= RX-BUS-DATE
                       PERFORM 2100-FEE-TRADE
                   END-IF
               END-IF
           END-PERFORM.
       2100-FEE-TRADE.
           MOVE '000000' TO WS-BRANCH
           MOVE TR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'NOSCHED' TO TR-FEE-SCHED-ID
               NOT INVALID KEY
                   MOVE AC-BRANCH TO WS-BRANCH
                   IF TR-ASSET-CLASS = 'CB' OR TR-ASSET-CLASS = 'TS'
                       MOVE AC-COMM-SCHED-FI TO TR-FEE-SCHED-ID
                   ELSE
                       MOVE AC-COMM-SCHED-EQ TO TR-FEE-SCHED-ID
                   END-IF
           END-READ
           IF TR-FEE-SCHED-ID = SPACES
               MOVE 'NOSCHED' TO TR-FEE-SCHED-ID
           END-IF
           IF TR-REVERSAL-IND NOT = 'C' AND TR-COMMISSION > 0
               MOVE TR-ORDER-ID TO WVF-KEY
               READ WAIV-FILE INTO FEE-WAIVER-REC
                   INVALID KEY CONTINUE
                   NOT INVALID KEY
                       IF FW-PENDING
                           PERFORM 2200-APPLY-REQUEST
                       END-IF
               END-READ
           END-IF
           MOVE 'FEE' TO SP-STAGE
           MOVE 'FA'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-FEE-DISCOUNT-AMT TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT.
      *> RULE FEE-BR-002 DISCOUNT <= 30% ADVISOR ALONE; 30-60% BRANCH
      *> MANAGER (BR-MGR); > 60% REGIONAL (RG-MGR). FULL WAIVER = 06 #29
      *> (BR-MGR). RULE CTR-BR-020 THE CHECKER IS NEVER THE MAKER.
       2200-APPLY-REQUEST.
           MOVE 'Y' TO WS-OK
           MOVE SPACES TO WS-RULE WS-MSG
           IF FW-FULL-WAIVER
               MOVE 100 TO WS-PCT
           ELSE
               MOVE FW-DISC-PCT TO WS-PCT
           END-IF
           EVALUATE TRUE
               WHEN WS-PCT <= 0 OR WS-PCT > 100
                   MOVE 'FEE-BR-002' TO WS-RULE
                   MOVE 'DISCOUNT PERCENT OUTSIDE 0-100' TO WS-MSG
               WHEN WS-PCT > 30 AND FW-CHECKER = SPACES
                   MOVE 'FEE-BR-002' TO WS-RULE
                   MOVE 'DISCOUNT OVER 30% NEEDS A CHECKER' TO WS-MSG
               WHEN FW-CHECKER NOT = SPACES AND FW-CHECKER = FW-MAKER
                   MOVE 'CTR-BR-020' TO WS-RULE
                   MOVE 'MAKER MAY NOT APPROVE OWN DISCOUNT' TO WS-MSG
               WHEN FW-FULL-WAIVER
                    AND FW-CHECKER-ROLE NOT = 'BR-MGR'
                    AND FW-CHECKER-ROLE NOT = 'RG-MGR'
                   MOVE 'FEE-BR-002' TO WS-RULE
                   MOVE 'WAIVER NEEDS BR-MGR APPROVAL' TO WS-MSG
               WHEN FW-DISCOUNT AND WS-PCT > 60
                    AND FW-CHECKER-ROLE NOT = 'RG-MGR'
                   MOVE 'FEE-BR-002' TO WS-RULE
                   MOVE 'DISCOUNT OVER 60% NEEDS REGIONAL APPROVAL'
                     TO WS-MSG
               WHEN FW-DISCOUNT AND WS-PCT > 30
                    AND FW-CHECKER-ROLE NOT = 'BR-MGR'
                    AND FW-CHECKER-ROLE NOT = 'RG-MGR'
                   MOVE 'FEE-BR-002' TO WS-RULE
                   MOVE 'DISCOUNT 30-60% NEEDS BRANCH MANAGER APPROVAL'
                     TO WS-MSG
           END-EVALUATE
           IF WS-RULE NOT = SPACES
               MOVE 'R' TO FW-STATUS
               MOVE WS-RULE TO FW-REJECT-RULE
               MOVE TR-TRADE-ID TO FW-TRADE-ID
               MOVE RX-BUS-DATE TO FW-APPLIED-DATE
               MOVE FEE-WAIVER-REC TO WVF-REC
               REWRITE WVF-REC
               MOVE WS-RULE TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'FW-CHECKER-ROLE' TO ER-FIELD-NAME
               MOVE FW-CHECKER-ROLE TO ER-FIELD-VALUE
               MOVE WS-MSG TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               DISPLAY 'FEEB1300 ' TR-TRADE-ID ' REQUEST ' FW-REQUEST-ID
                       ' REJECTED ' WS-RULE ' ' WS-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE TR-COMMISSION TO FW-SCHED-COMM
           COMPUTE WS-DISC ROUNDED = TR-COMMISSION * WS-PCT / 100
           SUBTRACT WS-DISC FROM TR-COMMISSION
           MOVE WS-DISC TO TR-FEE-DISCOUNT-AMT
           IF FW-REASON-CD NOT = SPACES
               MOVE FW-REASON-CD TO TR-FEE-WAIVER-CD
           ELSE
               IF FW-FULL-WAIVER
                   MOVE 'WV' TO TR-FEE-WAIVER-CD
               ELSE
                   MOVE 'DS' TO TR-FEE-WAIVER-CD
               END-IF
           END-IF
           PERFORM 2300-NET
           PERFORM 2400-CREDITS
           PERFORM 9500-INIT-POST
           IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
               MOVE 'FEEDISCB' TO GP-EVENT
           ELSE
               MOVE 'FEEDISCS' TO GP-EVENT
           END-IF
           MOVE WS-BRANCH TO GP-COST-CTR
           INITIALIZE GP-AMOUNTS
           MOVE WS-DISC TO GP-AMT-COMM GP-AMT-NET
           PERFORM 9510-WRITE-POST
           MOVE 'A' TO FW-STATUS
           MOVE TR-TRADE-ID TO FW-TRADE-ID
           MOVE WS-DISC TO FW-DISCOUNT-AMT
           MOVE RX-BUS-DATE TO FW-APPLIED-DATE
           MOVE FEE-WAIVER-REC TO WVF-REC
           REWRITE WVF-REC
           ADD 1 TO WS-APPLIED
           MOVE WS-DISC TO WS-E-AMT
           MOVE WS-PCT TO WS-E-PCT
           DISPLAY 'FEEB1300 ' TR-TRADE-ID ' DISCOUNT ' WS-E-PCT
                   '% AMOUNT ' WS-E-AMT ' SCHED ' TR-FEE-SCHED-ID.
      *> RULE TRD-BR-037 NET AMOUNT AFTER THE DISCOUNT
       2300-NET.
           IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
               COMPUTE TR-NET-AMOUNT = TR-PRINCIPAL + TR-ACCRUED-INT
                   + TR-COMMISSION + TR-OTHER-FEE
           ELSE
               COMPUTE TR-NET-AMOUNT = TR-PRINCIPAL + TR-ACCRUED-INT
                   - TR-COMMISSION - TR-SEC-FEE - TR-TAF-FEE
                   - TR-OTHER-FEE
           END-IF.
      *> RULE TRD-BR-041 SPLIT CREDITS ON THE DISCOUNTED COMMISSION:
      *> OTHERS ROUNDED HALF-UP, THE PRIMARY ABSORBS THE RESIDUAL
       2400-CREDITS.
           IF TR-ADV-SPLIT-CNT = 0
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-OTHERS
           MOVE 1 TO WS-PRIMARY
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > TR-ADV-SPLIT-CNT OR WS-I > 4
               IF TR-ADV-ROLE(WS-I) = 'P'
                   MOVE WS-I TO WS-PRIMARY
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > TR-ADV-SPLIT-CNT OR WS-I > 4
               IF WS-I NOT = WS-PRIMARY
                   COMPUTE TR-ADV-CREDIT-AMT(WS-I) ROUNDED =
                       TR-COMMISSION * TR-ADV-SPLIT-PCT(WS-I) / 100
                   ADD TR-ADV-CREDIT-AMT(WS-I) TO WS-OTHERS
               END-IF
           END-PERFORM
           COMPUTE TR-ADV-CREDIT-AMT(WS-PRIMARY) =
               TR-COMMISSION - WS-OTHERS.
       COPY WCPOSTP.
       COPY WCPSTD.
