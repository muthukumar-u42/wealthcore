      *================================================================*
      * CSHB2100 - TRADE-DATE CASH PROJECTION                          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHPROJ STEP PJ010 (CSH EOD, AFTER THE INTEREST ACCRUALS  *
      * AND THE ACH BATCH). READ-ONLY SCAN OF TRDMAST: EVERY BOOKED    *
      * CLIENT TRADE WHOSE CASH HAS NOT MOVED YET (TR-CASH-MOVE-ID     *
      * BLANK, NOT A CANCEL RECORD, NOT CANCELLED CX, NOT STREET SR)   *
      * IS PENDING CASH; A FAILED (FL) TRADE STAYS PENDING AND IS      *
      * REPORTED AS DUE ONCE ITS SETTLEMENT DATE HAS PASSED. A BUY IS  *
      * A PENDING DEBIT, A SELL A PENDING CREDIT (CSH-BR-001). PENDING *
      * TRADES ARE WRITTEN TO PENDRAW (CSHCPTRD) FOR THE LADDER.       *
      * PENDRAW (CSHCPTRD) FOR THE SETTLEMENT LADDER.                  *
      * SCHEDULED ACH DEPOSITS (ACH LEDGER STATUS SC) ARE PENDING      *
      * CREDITS TOO.                                                   *
      * FOR EVERY ACCOUNT ON WCL.CSH.BALANCE.KSDS THE PENDING BUCKETS  *
      * ARE RECOMPUTED (NOT ADDED, SO A RERUN GIVES THE SAME RESULT):  *
      *   PENDING DEBIT  = PENDING BUYS                                *
      *   PENDING CREDIT = PENDING SELLS + SCHEDULED ACH DEPOSITS      *
      * AND ONE PROJECTION RECORD (CSHCPROJ) IS WRITTEN TO PROJRAW     *
      * AND TO THE CURRENT PROJECTION WCL.CSH.PROJCUR (READ BY THE     *
      * DAILY DECISION REPORT, ALSO WHEN JCSHPROJ DID NOT RUN):        *
      *   SETTLED NET = CASH + SWEEP - MARGIN DEBIT                    *
      *   PROJECTED TD CASH = SETTLED NET + PENDING SELLS - BUYS       *
      *   AVAILABLE = CASH (CREDIT) + SWEEP - PENDING DEBIT            *
      *   STATUS SHORT (PROJECTED TD < 0) / PEND / OK.                 *
      * REJECTS: PENDING TRADE OR SCHEDULED DEPOSIT ON AN ACCOUNT      *
      *   WITHOUT A CASH BALANCE (SEV 4), BALANCE WITHOUT A CLI        *
      *   ACCOUNT (SEV 4, ER HOUSE ACCOUNTS EXEMPT), PENDING TRADE     *
      *   WHOSE SETTLEMENT DATE IS ON OR BEFORE THE BUSINESS DATE      *
      *   (SEV 4, CASH NOT MOVED: FAILED OR LATE SETTLEMENT), PROJECTED*
      *   TD CASH NEGATIVE (SEV 4, CSH-BR-001).                        *
      * RESTART: RE-RUNNABLE (PENDING BUCKETS ARE RECOMPUTED).*
      * RULES : CSH-BR-001, CSH-BR-003, CSH-BR-033, CTR-BR-021         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BLF-KEY FILE STATUS IS WS-FS-BL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT ACH-FILE     ASSIGN TO ACHLEDG
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ALF-KEY FILE STATUS IS WS-FS-AL.
           SELECT PROJ-FILE    ASSIGN TO PROJRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT PEND-FILE    ASSIGN TO PENDRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO PROJCUR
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
       FD  BAL-FILE.
       01  BLF-REC.
           05  BLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ACH-FILE.
       01  ALF-REC.
           05  ALF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  PROJ-FILE RECORDING MODE F.
       01  PROJ-OUT                     PIC X(200).
       FD  PEND-FILE RECORDING MODE F.
       01  PEND-OUT                     PIC X(120).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCACHL.
       COPY CSHCPROJ.
       COPY CSHCPTRD.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-BL                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-AL                     PIC X(2).
       01  WS-TM-EOF                    PIC X(1) VALUE 'N'.
       01  WS-AL-EOF                    PIC X(1) VALUE 'N'.
       01  WS-BAL-EOF                   PIC X(1) VALUE 'N'.
       01  WS-ACCT-OK                   PIC X(1).
       01  WS-FOUND                     PIC X(1).
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-CNT.
           05  WS-C-TRD                 PIC 9(7) VALUE 0.
           05  WS-C-PEND                PIC 9(7) VALUE 0.
           05  WS-C-BUY                 PIC 9(7) VALUE 0.
           05  WS-C-SELL                PIC 9(7) VALUE 0.
           05  WS-C-DUE                 PIC 9(7) VALUE 0.
           05  WS-C-ACH                 PIC 9(7) VALUE 0.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-SHORT               PIC 9(7) VALUE 0.
           05  WS-C-WITHPEND            PIC 9(7) VALUE 0.
           05  WS-C-OK                  PIC 9(7) VALUE 0.
           05  WS-C-NOCLI               PIC 9(7) VALUE 0.
           05  WS-C-ORPHAN              PIC 9(7) VALUE 0.
           05  WS-TT-BUY                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-TT-SELL               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-TT-PROJ                PIC S9(15)V99 COMP-3 VALUE 0.
      *> PENDING TOTALS PER ACCOUNT, KEPT IN ACCOUNT ORDER
       01  WS-TAB.
           05  WS-TAB-CNT               PIC 9(4) VALUE 0.
           05  WS-TAB-ROW OCCURS 2000 TIMES
                          ASCENDING KEY IS WS-T-ACCT
                          INDEXED BY TX.
               10  WS-T-ACCT            PIC X(10).
               10  WS-T-BUY             PIC S9(13)V99 COMP-3.
               10  WS-T-SELL            PIC S9(13)V99 COMP-3.
               10  WS-T-ACH             PIC S9(13)V99 COMP-3.
               10  WS-T-BUY-CNT         PIC 9(5).
               10  WS-T-SELL-CNT        PIC 9(5).
               10  WS-T-NEXT            PIC 9(8).
               10  WS-T-SEEN            PIC X(1).
       01  WS-SRCH-ACCT                 PIC X(10).
       01  WS-INS                       PIC 9(4).
       01  WS-J                         PIC 9(4).
       01  WS-CUR.
           05  WS-CUR-BUY               PIC S9(13)V99 COMP-3.
           05  WS-CUR-SELL              PIC S9(13)V99 COMP-3.
           05  WS-CUR-ACH               PIC S9(13)V99 COMP-3.
           05  WS-CUR-BUY-CNT           PIC 9(5).
           05  WS-CUR-SELL-CNT          PIC 9(5).
           05  WS-CUR-NEXT              PIC 9(8).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE ACCT-FILE ACH-FILE
           OPEN I-O BAL-FILE
           OPEN OUTPUT PROJ-FILE PEND-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-BL NOT = '00'
              OR WS-FS-AC NOT = '00' OR WS-FS-AL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST/CSHBAL/CLIACCT/ACHLEDG'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           INITIALIZE WS-TAB
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 2000
               MOVE HIGH-VALUES TO WS-T-ACCT(WS-J)
           END-PERFORM
           PERFORM 1000-PENDING-TRADES
           PERFORM 2000-SCHEDULED-ACH
           PERFORM 3000-ACCOUNTS
           PERFORM 5000-ORPHANS
           MOVE WS-TT-BUY  TO WS-ED-AMT
           MOVE WS-TT-SELL TO WS-ED-AMT2
           DISPLAY 'CSHB2100 TD CASH PROJECTION ' RX-BUS-DATE
                   ' TRADES READ ' WS-C-TRD
                   ' PENDING ' WS-C-PEND
           DISPLAY 'CSHB2100 PENDING BUYS ' WS-C-BUY ' ' WS-ED-AMT
                   ' SELLS ' WS-C-SELL ' ' WS-ED-AMT2
                   ' DUE NOT MOVED ' WS-C-DUE
                   ' SCHEDULED ACH ' WS-C-ACH
           MOVE WS-TT-PROJ TO WS-ED-AMT
           DISPLAY 'CSHB2100 ACCOUNTS ' WS-C-ACCT
                   ' SHORT ' WS-C-SHORT
                   ' WITH PENDING ' WS-C-WITHPEND
                   ' OK ' WS-C-OK
                   ' NO CLI ACCOUNT ' WS-C-NOCLI
                   ' ORPHAN PENDING ' WS-C-ORPHAN
                   ' PROJECTED TD ' WS-ED-AMT
           CLOSE TRDMAST-FILE BAL-FILE ACCT-FILE ACH-FILE
                 PROJ-FILE PEND-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CSH-BR-001 TRADE CASH IS PENDING UNTIL SETTLEMENT MOVES IT
       1000-PENDING-TRADES.
           PERFORM UNTIL WS-TM-EOF = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-TM-EOF
               END-READ
               IF WS-TM-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-C-TRD
                   IF TR-CASH-MOVE-ID = SPACES
                      AND TR-REVERSAL-IND = 'N'
                      AND TR-CURR-STATUS NOT = 'CX'
                      AND TR-CURR-STATUS NOT = 'FL'
                      AND TR-CURR-STATUS NOT = 'SR'
                      AND TR-NET-AMOUNT NOT = 0
                      AND TR-ACCOUNT-NO NOT = SPACES
                       PERFORM 1100-ONE-PENDING
                   END-IF
               END-IF
           END-PERFORM.
       1100-ONE-PENDING.
           ADD 1 TO WS-C-PEND
           INITIALIZE CSH-PEND-TRADE-REC
           MOVE TR-ACCOUNT-NO  TO PT-ACCOUNT-NO
           MOVE TR-SETTLE-DATE TO PT-SETTLE-DATE
           MOVE TR-TRADE-ID    TO PT-TRADE-ID
           MOVE TR-TRADE-DATE  TO PT-TRADE-DATE
           MOVE TR-CLIENT-ID   TO PT-CLIENT-ID
           MOVE TR-NET-AMOUNT  TO PT-NET-AMOUNT
           MOVE TR-STL-STATUS  TO PT-STL-STATUS
           MOVE TR-CURR-STATUS TO PT-CURR-STATUS
           MOVE RX-BUS-DATE    TO PT-BUS-DATE
           MOVE RX-RUN-ID      TO PT-RUN-ID
           MOVE TR-ACCOUNT-NO  TO WS-SRCH-ACCT
           PERFORM 4000-FIND-OR-ADD
           IF TR-SIDE(1:1) = 'B'
               MOVE 'B' TO PT-SIDE
               COMPUTE PT-CASH-EFFECT = 0 - TR-NET-AMOUNT
               ADD 1 TO WS-C-BUY
               ADD TR-NET-AMOUNT TO WS-TT-BUY
               ADD TR-NET-AMOUNT TO WS-T-BUY(TX)
               ADD 1 TO WS-T-BUY-CNT(TX)
           ELSE
               MOVE 'S' TO PT-SIDE
               MOVE TR-NET-AMOUNT TO PT-CASH-EFFECT
               ADD 1 TO WS-C-SELL
               ADD TR-NET-AMOUNT TO WS-TT-SELL
               ADD TR-NET-AMOUNT TO WS-T-SELL(TX)
               ADD 1 TO WS-T-SELL-CNT(TX)
           END-IF
           IF TR-SETTLE-DATE < WS-T-NEXT(TX)
               MOVE TR-SETTLE-DATE TO WS-T-NEXT(TX)
           END-IF
           MOVE 'OPEN' TO PT-DUE
           IF TR-SETTLE-DATE <= RX-BUS-DATE
               MOVE 'DUE' TO PT-DUE
               ADD 1 TO WS-C-DUE
               MOVE 'CSH-BR-001' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-SETTLE-DATE' TO ER-FIELD-NAME
               MOVE TR-SETTLE-DATE TO ER-FIELD-VALUE
               MOVE 'SETTLEMENT DUE BUT TRADE CASH NOT MOVED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           WRITE PEND-OUT FROM CSH-PEND-TRADE-REC
           ADD 1 TO WS-WRITE-CNT.
      *> RULE CSH-BR-033 SCHEDULED NEXT-DAY ACH DEPOSIT = PENDING CREDIT
       2000-SCHEDULED-ACH.
           PERFORM UNTIL WS-AL-EOF = 'Y'
               READ ACH-FILE NEXT RECORD INTO CSH-ACH-LEDGER
                   AT END MOVE 'Y' TO WS-AL-EOF
               END-READ
               IF WS-AL-EOF NOT = 'Y' AND AL-STATUS = 'SC'
                  AND AL-DIRECTION = 'D'
                   ADD 1 TO WS-C-ACH
                   MOVE AL-ACCOUNT-NO TO WS-SRCH-ACCT
                   PERFORM 4000-FIND-OR-ADD
                   ADD AL-AMOUNT TO WS-T-ACH(TX)
               END-IF
           END-PERFORM.
       3000-ACCOUNTS.
           PERFORM UNTIL WS-BAL-EOF = 'Y'
               READ BAL-FILE NEXT INTO CSH-BALANCE-REC
                   AT END MOVE 'Y' TO WS-BAL-EOF
               END-READ
               IF WS-BAL-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 3100-ONE-ACCOUNT
               END-IF
           END-PERFORM.
       3100-ONE-ACCOUNT.
           INITIALIZE WS-CUR
           MOVE 99999999 TO WS-CUR-NEXT
           SET TX TO 1
           SEARCH ALL WS-TAB-ROW
               AT END MOVE 'N' TO WS-FOUND
               WHEN WS-T-ACCT(TX) = CB-ACCOUNT-NO
                   MOVE 'Y' TO WS-FOUND
                   MOVE WS-T-BUY(TX)      TO WS-CUR-BUY
                   MOVE WS-T-SELL(TX)     TO WS-CUR-SELL
                   MOVE WS-T-ACH(TX)      TO WS-CUR-ACH
                   MOVE WS-T-BUY-CNT(TX)  TO WS-CUR-BUY-CNT
                   MOVE WS-T-SELL-CNT(TX) TO WS-CUR-SELL-CNT
                   MOVE WS-T-NEXT(TX)     TO WS-CUR-NEXT
                   MOVE 'Y' TO WS-T-SEEN(TX)
           END-SEARCH
           INITIALIZE CSH-PROJ-REC
           MOVE CB-ACCOUNT-NO   TO PJ-ACCOUNT-NO
           MOVE RX-BUS-DATE     TO PJ-BUS-DATE
           MOVE CB-CASH-BAL     TO PJ-CASH-BAL
           MOVE CB-SWEEP-BAL    TO PJ-SWEEP-BAL
           MOVE CB-MARGIN-DEBIT TO PJ-MARGIN-DEBIT
           COMPUTE PJ-SETTLED-NET = CB-CASH-BAL + CB-SWEEP-BAL
                                  - CB-MARGIN-DEBIT
           MOVE WS-CUR-BUY      TO PJ-PEND-BUY
           MOVE WS-CUR-SELL     TO PJ-PEND-SELL
           MOVE WS-CUR-ACH      TO PJ-ACH-SCHED
           COMPUTE PJ-PROJ-TD = PJ-SETTLED-NET + WS-CUR-SELL
                              - WS-CUR-BUY
           MOVE WS-CUR-BUY-CNT  TO PJ-BUY-CNT
           MOVE WS-CUR-SELL-CNT TO PJ-SELL-CNT
           IF WS-CUR-NEXT = 99999999
               MOVE 0 TO PJ-NEXT-SETTLE
           ELSE
               MOVE WS-CUR-NEXT TO PJ-NEXT-SETTLE
           END-IF
           MOVE RX-RUN-ID TO PJ-RUN-ID
           PERFORM 3200-ACCOUNT-INFO
      *> PENDING BUCKETS RECOMPUTED FROM THE OPEN ITEMS
           MOVE WS-CUR-BUY TO CB-PENDING-DEBIT
           COMPUTE CB-PENDING-CREDIT = WS-CUR-SELL + WS-CUR-ACH
           REWRITE BLF-REC FROM CSH-BALANCE-REC
           IF WS-FS-BL NOT = '00'
               MOVE 'U0107' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CSHBAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
      *> RULE CSH-BR-001 AVAILABLE = SETTLED CASH + SWEEP - PENDING
      *> DEBITS; UNSETTLED SALE PROCEEDS ARE NOT WITHDRAWABLE
           COMPUTE PJ-AVAILABLE = CB-SWEEP-BAL - CB-PENDING-DEBIT
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO PJ-AVAILABLE
           END-IF
           IF PJ-AVAILABLE < 0
               MOVE 0 TO PJ-AVAILABLE
           END-IF
           ADD 1 TO WS-C-ACCT
           ADD PJ-PROJ-TD TO WS-TT-PROJ
           EVALUATE TRUE
               WHEN PJ-PROJ-TD < 0
                   MOVE 'SHORT' TO PJ-STATUS
                   ADD 1 TO WS-C-SHORT
      *>           A MARGIN DEBIT IS NORMAL ON A MARGIN ACCOUNT
               IF PJ-ACCT-TYPE NOT = 'MG'
                   MOVE PJ-PROJ-TD    TO WS-ED-AMT
                   MOVE PJ-SETTLED-NET TO WS-ED-AMT2
                   MOVE 'CSH-BR-001' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'PJ-PROJ-TD' TO ER-FIELD-NAME
                   MOVE SPACES TO ER-MESSAGE
                   STRING 'PROJECTED TD CASH NEGATIVE ' WS-ED-AMT
                          ' SETTLED NET ' WS-ED-AMT2
                          DELIMITED BY SIZE INTO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
               WHEN WS-CUR-BUY-CNT > 0 OR WS-CUR-SELL-CNT > 0
                 OR WS-CUR-ACH > 0
                   MOVE 'PEND' TO PJ-STATUS
                   ADD 1 TO WS-C-WITHPEND
               WHEN OTHER
                   MOVE 'OK' TO PJ-STATUS
                   ADD 1 TO WS-C-OK
           END-EVALUATE
           WRITE PROJ-OUT FROM CSH-PROJ-REC
           WRITE CUR-OUT FROM CSH-PROJ-REC
           ADD 1 TO WS-WRITE-CNT.
       3200-ACCOUNT-INFO.
           MOVE 'Y' TO WS-ACCT-OK
           MOVE CB-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY MOVE 'N' TO WS-ACCT-OK
           END-READ
           IF WS-ACCT-OK NOT = 'Y'
               IF CB-ACCOUNT-NO(1:2) NOT = 'ER'
                   ADD 1 TO WS-C-NOCLI
                   MOVE 'CSH-BR-003' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'CB-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'CASH BALANCE WITHOUT A CLI ACCOUNT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
               EXIT PARAGRAPH
           END-IF
           MOVE AC-CLIENT-ID TO PJ-CLIENT-ID
           MOVE AC-ACCT-TYPE TO PJ-ACCT-TYPE
           MOVE AC-STATUS    TO PJ-ACCT-STATUS.
      *> FIND THE ACCOUNT ROW, INSERTING IT IN ACCOUNT ORDER
       4000-FIND-OR-ADD.
           SET TX TO 1
           SEARCH ALL WS-TAB-ROW
               AT END PERFORM 4100-INSERT
               WHEN WS-T-ACCT(TX) = WS-SRCH-ACCT
                   CONTINUE
           END-SEARCH.
       4100-INSERT.
           IF WS-TAB-CNT >= 2000
               MOVE 'U0108' TO RX-ABEND-CODE
               MOVE 'MORE THAN 2000 ACCOUNTS WITH PENDING CASH'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-TAB-CNT
           MOVE WS-TAB-CNT TO WS-INS
           PERFORM UNTIL WS-INS = 1
               IF WS-T-ACCT(WS-INS - 1) <= WS-SRCH-ACCT
                   EXIT PERFORM
               END-IF
               MOVE WS-TAB-ROW(WS-INS - 1) TO WS-TAB-ROW(WS-INS)
               SUBTRACT 1 FROM WS-INS
           END-PERFORM
           INITIALIZE WS-TAB-ROW(WS-INS)
           MOVE WS-SRCH-ACCT TO WS-T-ACCT(WS-INS)
           MOVE 99999999     TO WS-T-NEXT(WS-INS)
           MOVE 'N'          TO WS-T-SEEN(WS-INS)
           SET TX TO WS-INS.
      *> PENDING ITEMS WHOSE ACCOUNT HAS NO CASH BALANCE RECORD
       5000-ORPHANS.
           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > WS-TAB-CNT
               IF WS-T-SEEN(WS-J) NOT = 'Y'
                   ADD 1 TO WS-C-ORPHAN
                   MOVE 'CSH-BR-003' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE WS-T-ACCT(WS-J) TO ER-RECORD-KEY
                   MOVE 'TR-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE SPACES TO ER-MESSAGE
                   STRING 'PENDING CASH ON ACCOUNT WITHOUT A CASH '
                          'BALANCE'
                          DELIMITED BY SIZE INTO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-PERFORM.
       COPY WCPSTD.
