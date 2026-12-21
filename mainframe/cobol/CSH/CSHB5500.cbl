      *================================================================*
      * CSHB5500 - WITHDRAWAL LIMIT CHECKS (EOD REVIEW)                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHWDLM STEP WD020 (AFTER RSK-EOD MARGIN, JRSKMRGN).      *
      * SECOND LINE ON THE DAY'S WITHDRAWALS: ACH WITHDRAWALS (ACHW),  *
      * CHECKS (CHKD) AND JOURNAL DEBITS (JNLD) VALUED ON THE BUSINESS *
      * DATE, FROM ALL GENERATIONS OF THE MOVEMENT GDGS (SORTED BY     *
      * ACCOUNT, CSHSWDLM). PER ACCOUNT WITH A WITHDRAWAL:             *
      *  CSH-BR-030 BLOCKED: ACCOUNT NOT OPEN, OR AN ACTIVE RST-CIP / *
      *          RST-OFAC / RST-LEGL - A WITHDRAWAL WAS PAID ANYWAY    *
      *          (RESTRICTION PLACED AFTER THE PAYMENT) -> EXCP       *
      *  CSH-BR-001 CASH AVAILABLE NOW = CASH CREDIT + SWEEP -        *
      *          PENDING DEBITS; AVAILABLE BEFORE THE WITHDRAWALS =   *
      *          CASH AVAILABLE NOW + WITHDRAWALS TODAY (PAYMENTS      *
      *          DEBIT CASH/SWEEP, SO THE SUM RESTORES THE START)      *
      *  CSH-BR-030 LIMIT = AVAILABLE BEFORE, AND FOR A MARGIN        *
      *          ACCOUNT ALSO CAPPED BY THE MARGIN EXCESS-BASED       *
      *          WITHDRAWAL = MIN(SMA, MAINTENANCE EXCESS) (RSK-BR-011*
      *          RSKSP002) FROM THE LATEST RSK MARGIN RECORD BEFORE   *
      *          THE BUSINESS DATE (KNOWN WHEN THE PAYMENT WAS MADE); *
      *          NO SUCH RECORD -> LIMIT = CASH, RESULT REVW NOMGN    *
      *  CSH-BR-030 WITHDRAWALS TODAY > LIMIT -> EXCP OVERLM           *
      *  SV-05   RAPID MOVEMENT: A DEPOSIT (ACHD / JOURNAL CREDIT)    *
      *          WITHIN THE LAST 5 CALENDAR DAYS, AND THIRD-PARTY     *
      *          WITHDRAWALS TODAY (THIRD-PARTY CHECKS, JOURNALS TO   *
      *          ANOTHER OWNER = MAKER-CHECKER) >= 90% OF IT -> REVW  *
      * ONE REVIEW RECORD PER ACCOUNT -> &&WDLRAW (SORTED BY RESULT,  *
      * CSHSWDLR: EXCP, REVW, OK) -> WCL.CSH.JCSHWDLM.WDLREV(+1).     *
      * EXCP -> REJECT SEVERITY 4, REVW -> SEVERITY 2 (BOTH LISTED ON *
      * THE CSH DAILY DECISION REPORT).                               *
      * IN: MOVESRT (SORTED MOVEMENTS), CLIACCT, CSHBAL, ACCTMGN,     *
      *     CHKLOG, JRNLOG  OUT: WDLRAW. RC 4 = AT LEAST ONE EXCP.    *
      * RULES : CSH-BR-001, CSH-BR-030, RSK-BR-011, SV-05             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB5500.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MOVE-FILE    ASSIGN TO MOVESRT
               ORGANIZATION IS SEQUENTIAL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT MGN-FILE     ASSIGN TO ACCTMGN
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS MGF-KEY FILE STATUS IS WS-FS-MG.
           SELECT CKLOG-FILE   ASSIGN TO CHKLOG
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CKF-KEY FILE STATUS IS WS-FS-CK.
           SELECT JLOG-FILE    ASSIGN TO JRNLOG
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS JLF-KEY FILE STATUS IS WS-FS-JL.
           SELECT REV-FILE     ASSIGN TO WDLRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-IN                      PIC X(150).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  MGN-FILE.
       01  MGF-REC.
           05  MGF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  CKLOG-FILE.
       01  CKF-REC.
           05  CKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  JLOG-FILE.
       01  JLF-REC.
           05  JLF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  REV-FILE RECORDING MODE F.
       01  REV-OUT                      PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-MG                     PIC X(2).
       01  WS-FS-CK                     PIC X(2).
       01  WS-FS-JL                     PIC X(2).
       01  WS-MV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-MG-EOF                    PIC X(1).
       01  WS-ACCT-OK                   PIC X(1).
       01  WS-BAL-OK                    PIC X(1).
       01  WS-CUR-ACCT                  PIC X(10) VALUE SPACES.
       01  WS-REQ-ID                    PIC X(16).
       01  WS-RST-HIT                   PIC X(8).
       01  WS-R                         PIC 9(4) COMP.
       01  WS-BD-INT                    PIC 9(8).
       01  WS-DEP-INT                   PIC 9(8).
       01  WS-DAYS                      PIC S9(5) COMP.
       01  WS-AMT                       PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-MSG                       PIC X(120).
       01  WS-A.
           05  WS-A-ACH                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-CHK                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-JRN                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-TOTAL               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-CNT                 PIC 9(5) VALUE 0.
           05  WS-A-THIRD               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-DEP                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-DEP-DATE            PIC 9(8) VALUE 0.
           05  WS-A-CASH                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-BEFORE              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-CAP                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-A-CAP-DATE            PIC 9(8) VALUE 0.
           05  WS-A-CAP-FOUND           PIC X(1) VALUE 'N'.
           05  WS-A-LIMIT               PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-CNT.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-OK                  PIC 9(7) VALUE 0.
           05  WS-C-EXCP                PIC 9(7) VALUE 0.
           05  WS-C-REVW                PIC 9(7) VALUE 0.
           05  WS-C-WD                  PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY CSHCCHKLOG.
       COPY CSHCJLOG.
       COPY RSKCAMGN.
       COPY CSHCWDLM.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB5500' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT MOVE-FILE ACCT-FILE BAL-FILE MGN-FILE
                      CKLOG-FILE JLOG-FILE
           OPEN OUTPUT REV-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00' OR WS-FS-CB NOT = '00'
              OR WS-FS-MG NOT = '00' OR WS-FS-CK NOT = '00'
              OR WS-FS-JL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLI/CSH/RSK MASTER FILES'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE FUNCTION INTEGER-OF-DATE(RX-BUS-DATE) TO WS-BD-INT
           PERFORM UNTIL WS-MV-EOF = 'Y'
               READ MOVE-FILE INTO CSH-MOVE-REC
                   AT END MOVE 'Y' TO WS-MV-EOF
               END-READ
               IF WS-MV-EOF NOT = 'Y'
                   PERFORM 1000-ONE-MOVE
               END-IF
           END-PERFORM
           IF WS-CUR-ACCT NOT = SPACES
               PERFORM 3000-REVIEW-ACCOUNT
           END-IF
           DISPLAY 'CSHB5500 TOTALS WITHDRAWALS ' WS-C-WD
                   ' ACCOUNTS ' WS-C-ACCT ' OK ' WS-C-OK
                   ' EXCEPTIONS ' WS-C-EXCP ' REVIEW ' WS-C-REVW
           CLOSE MOVE-FILE ACCT-FILE BAL-FILE MGN-FILE CKLOG-FILE
                 JLOG-FILE REV-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> WITHDRAWALS OF TODAY BY ACCOUNT; DEPOSITS OF THE LAST 5 DAYS
       1000-ONE-MOVE.
           IF MV-ACCOUNT-NO NOT = WS-CUR-ACCT
               IF WS-CUR-ACCT NOT = SPACES
                   PERFORM 3000-REVIEW-ACCOUNT
               END-IF
               MOVE MV-ACCOUNT-NO TO WS-CUR-ACCT
               INITIALIZE WS-A
           END-IF
           MOVE FUNCTION INTEGER-OF-DATE(MV-VALUE-DATE) TO WS-DEP-INT
           COMPUTE WS-DAYS = WS-BD-INT - WS-DEP-INT
           EVALUATE TRUE
               WHEN MV-VALUE-DATE = RX-BUS-DATE
                AND (MV-TYPE = 'ACHW' OR 'CHKD' OR 'JNLD')
                   ADD 1 TO WS-READ-CNT WS-C-WD WS-A-CNT
                   COMPUTE WS-AMT = 0 - MV-AMOUNT
                   ADD WS-AMT TO WS-A-TOTAL
                   EVALUATE MV-TYPE
                       WHEN 'ACHW' ADD WS-AMT TO WS-A-ACH
                       WHEN 'CHKD' ADD WS-AMT TO WS-A-CHK
                       WHEN OTHER  ADD WS-AMT TO WS-A-JRN
                   END-EVALUATE
                   PERFORM 2000-THIRD-PARTY
               WHEN (MV-TYPE = 'ACHD' OR 'JNLC')
                AND WS-DAYS >= 0 AND WS-DAYS <= 5
                   ADD MV-AMOUNT TO WS-A-DEP
                   IF MV-VALUE-DATE > WS-A-DEP-DATE
                       MOVE MV-VALUE-DATE TO WS-A-DEP-DATE
                   END-IF
           END-EVALUATE.
      *> THIRD-PARTY WITHDRAWAL: CHECK TO A THIRD PARTY (CHECK LOG) OR
      *> JOURNAL TO ANOTHER OWNER (MAKER-CHECKER, JOURNAL LOG)
       2000-THIRD-PARTY.
           MOVE MV-SOURCE-REF(5:16) TO WS-REQ-ID
           EVALUATE MV-TYPE
               WHEN 'CHKD'
                   MOVE WS-REQ-ID TO CKF-KEY
                   READ CKLOG-FILE INTO CSH-CHECK-LOG
                       INVALID KEY CONTINUE
                   END-READ
                   IF WS-FS-CK = '00' AND CK-PAYEE-TYPE = 'T'
                       ADD WS-AMT TO WS-A-THIRD
                   END-IF
               WHEN 'JNLD'
                   MOVE WS-REQ-ID TO JLF-KEY
                   READ JLOG-FILE INTO CSH-JOURNAL-LOG
                       INVALID KEY CONTINUE
                   END-READ
                   IF WS-FS-JL = '00' AND JL-APPROVAL = 'MKCK'
                       ADD WS-AMT TO WS-A-THIRD
                   END-IF
           END-EVALUATE.
       3000-REVIEW-ACCOUNT.
           IF WS-A-CNT = 0
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-C-ACCT
           INITIALIZE CSH-WDL-REVIEW
           MOVE WS-CUR-ACCT TO WL-ACCOUNT-NO
           MOVE RX-BUS-DATE TO WL-BUS-DATE
           MOVE 'Y' TO WS-ACCT-OK WS-BAL-OK
           MOVE WS-CUR-ACCT TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY MOVE 'N' TO WS-ACCT-OK
           END-READ
           IF WS-ACCT-OK = 'Y'
               MOVE AC-CLIENT-ID TO WL-CLIENT-ID
               MOVE AC-ACCT-TYPE TO WL-ACCT-TYPE
               MOVE AC-STATUS    TO WL-ACCT-STATUS
           END-IF
           MOVE WS-CUR-ACCT TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY MOVE 'N' TO WS-BAL-OK
           END-READ
           PERFORM 3100-CASH-AVAILABLE
           PERFORM 3200-MARGIN-CAP
           PERFORM 4000-DECIDE
           MOVE WS-A-ACH      TO WL-ACH-AMT
           MOVE WS-A-CHK      TO WL-CHECK-AMT
           MOVE WS-A-JRN      TO WL-JRNL-AMT
           MOVE WS-A-TOTAL    TO WL-TOTAL-WD
           MOVE WS-A-CNT      TO WL-WD-CNT
           MOVE WS-A-CASH     TO WL-CASH-AVAIL
           MOVE WS-A-CAP      TO WL-MARGIN-CAP
           MOVE WS-A-CAP-DATE TO WL-MARGIN-DATE
           MOVE WS-A-LIMIT    TO WL-LIMIT
           MOVE WS-A-DEP      TO WL-DEPOSIT-AMT
           MOVE WS-A-DEP-DATE TO WL-DEPOSIT-DATE
           MOVE WS-A-THIRD    TO WL-THIRD-AMT
           MOVE RX-RUN-ID     TO WL-RUN-ID
           WRITE REV-OUT FROM CSH-WDL-REVIEW
           ADD 1 TO WS-WRITE-CNT
           MOVE WS-A-TOTAL TO WS-ED-AMT
           MOVE WS-A-LIMIT TO WS-ED-AMT2
           DISPLAY 'CSHB5500 RESULT ' WS-CUR-ACCT ' ' WL-RESULT ' '
                   WL-REASON ' WD ' WS-ED-AMT ' LIMIT ' WS-ED-AMT2
           EVALUATE WL-RESULT
               WHEN 'EXCP' ADD 1 TO WS-C-EXCP
               WHEN 'REVW' ADD 1 TO WS-C-REVW
               WHEN OTHER  ADD 1 TO WS-C-OK
           END-EVALUATE
           IF WL-RESULT NOT = 'OK  '
               PERFORM 5000-EXCEPTION
           END-IF.
      *> RULE CSH-BR-001 AVAILABLE = CASH CREDIT + SWEEP - PENDING DR
       3100-CASH-AVAILABLE.
           MOVE 0 TO WS-A-CASH
      *    SIGNED: A NEGATIVE FIGURE MEANS LATER DEBITS (SETTLEMENT,
      *    PENDING BUYS) TOOK MORE THAN THE WITHDRAWALS LEFT
           IF WS-BAL-OK = 'Y'
               COMPUTE WS-A-CASH = CB-CASH-BAL + CB-SWEEP-BAL
                                 - CB-PENDING-DEBIT
           END-IF
           COMPUTE WS-A-BEFORE = WS-A-CASH + WS-A-TOTAL
           MOVE WS-A-BEFORE TO WS-A-LIMIT.
      *> RULE RSK-BR-011 WITHDRAWABLE = MIN(SMA, MAINTENANCE EXCESS)
      *> LATEST MARGIN RECORD DATED BEFORE THE BUSINESS DATE
       3200-MARGIN-CAP.
           MOVE 'N' TO WS-A-CAP-FOUND
           MOVE 0 TO WS-A-CAP WS-A-CAP-DATE
           IF WS-ACCT-OK NOT = 'Y' OR NOT AC-MARGIN
               EXIT PARAGRAPH
           END-IF
           MOVE WS-CUR-ACCT TO MG-ACCOUNT-NO
           MOVE 0           TO MG-DATE
           MOVE MG-KEY      TO MGF-KEY
           START MGN-FILE KEY >= MGF-KEY
               INVALID KEY MOVE '23' TO WS-FS-MG
           END-START
           MOVE 'N' TO WS-MG-EOF
           PERFORM UNTIL WS-MG-EOF = 'Y'
               READ MGN-FILE NEXT INTO RSK-ACCTMGN-REC
                   AT END MOVE 'Y' TO WS-MG-EOF
               END-READ
               IF WS-MG-EOF NOT = 'Y'
                   IF MG-ACCOUNT-NO NOT = WS-CUR-ACCT
                       MOVE 'Y' TO WS-MG-EOF
                   ELSE
                       IF MG-DATE < RX-BUS-DATE
                           MOVE 'Y' TO WS-A-CAP-FOUND
                           MOVE MG-DATE TO WS-A-CAP-DATE
                           IF MG-SMA < MG-EXCESS
                               MOVE MG-SMA TO WS-A-CAP
                           ELSE
                               MOVE MG-EXCESS TO WS-A-CAP
                           END-IF
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-A-CAP-FOUND = 'Y'
               IF WS-A-CAP < 0
                   MOVE 0 TO WS-A-CAP
               END-IF
               IF WS-A-CAP < WS-A-LIMIT
                   MOVE WS-A-CAP TO WS-A-LIMIT
               END-IF
           END-IF.
      *> RULE CSH-BR-030 WITHDRAWAL LIMITS; SV-05 RAPID MOVEMENT
       4000-DECIDE.
           MOVE SPACES TO WS-RST-HIT
           IF WS-ACCT-OK = 'Y'
               PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > 5
                   IF (AC-RST-CODE(WS-R) = 'RST-CIP' OR 'RST-OFAC'
                       OR 'RST-LEGL')
                      AND (AC-RST-EXPIRY(WS-R) = 0
                       OR AC-RST-EXPIRY(WS-R) >= RX-BUS-DATE)
                       MOVE AC-RST-CODE(WS-R) TO WS-RST-HIT
                   END-IF
               END-PERFORM
           END-IF
           EVALUATE TRUE
               WHEN WS-ACCT-OK NOT = 'Y'
                   MOVE 'EXCP'       TO WL-RESULT
                   MOVE 'NOACCT'     TO WL-REASON
                   MOVE 'CSH-BR-030' TO WL-RULE-ID
               WHEN AC-STATUS NOT = 'OPEN'
                   MOVE 'EXCP'       TO WL-RESULT
                   MOVE 'STATUS'     TO WL-REASON
                   MOVE 'CSH-BR-030' TO WL-RULE-ID
               WHEN WS-RST-HIT NOT = SPACES
                   MOVE 'EXCP'       TO WL-RESULT
                   MOVE WS-RST-HIT   TO WL-REASON
                   MOVE 'CSH-BR-030' TO WL-RULE-ID
               WHEN WS-A-TOTAL > WS-A-LIMIT
                   MOVE 'EXCP'       TO WL-RESULT
                   MOVE 'OVERLM'     TO WL-REASON
                   MOVE 'CSH-BR-030' TO WL-RULE-ID
               WHEN AC-MARGIN AND WS-A-CAP-FOUND NOT = 'Y'
                   MOVE 'REVW'       TO WL-RESULT
                   MOVE 'NOMGN'      TO WL-REASON
                   MOVE 'CSH-BR-030' TO WL-RULE-ID
               WHEN WS-A-DEP > 0 AND WS-A-THIRD > 0
                AND WS-A-THIRD >= WS-A-DEP * 0.9
                   MOVE 'REVW'       TO WL-RESULT
                   MOVE 'RAPID'      TO WL-REASON
                   MOVE 'SV-05'      TO WL-RULE-ID
               WHEN OTHER
                   MOVE 'OK'         TO WL-RESULT
                   MOVE SPACES       TO WL-REASON WL-RULE-ID
           END-EVALUATE.
       5000-EXCEPTION.
           MOVE WL-RULE-ID   TO ER-RULE-ID
           IF WL-RESULT = 'EXCP'
               MOVE 4 TO ER-SEVERITY
           ELSE
               MOVE 2 TO ER-SEVERITY
           END-IF
           MOVE WS-CUR-ACCT  TO ER-RECORD-KEY
           MOVE 'WL-TOTAL-WD' TO ER-FIELD-NAME
           MOVE WL-REASON    TO ER-FIELD-VALUE
           MOVE WS-A-TOTAL   TO WS-ED-AMT
           MOVE WS-A-LIMIT   TO WS-ED-AMT2
           MOVE SPACES TO WS-MSG
           EVALUATE WL-REASON
               WHEN 'NOACCT'
                   MOVE 'WITHDRAWAL ON ACCOUNT NOT IN CLI' TO WS-MSG
               WHEN 'STATUS'
                   STRING 'WITHDRAWAL ' WS-ED-AMT
                          ' PAID - ACCOUNT STATUS ' WL-ACCT-STATUS
                          DELIMITED BY SIZE INTO WS-MSG
               WHEN 'OVERLM'
                   STRING 'WITHDRAWALS ' WS-ED-AMT
                          ' EXCEED LIMIT ' WS-ED-AMT2
                          DELIMITED BY SIZE INTO WS-MSG
               WHEN 'NOMGN'
                   STRING 'MARGIN ACCOUNT: NO RSK MARGIN BEFORE '
                          RX-BUS-DATE ' - CAP NOT VERIFIED'
                          DELIMITED BY SIZE INTO WS-MSG
               WHEN 'RAPID'
                   MOVE WS-A-THIRD TO WS-ED-AMT2
                   STRING 'RAPID MOVEMENT: THIRD-PARTY ' WS-ED-AMT2
                          ' AFTER DEPOSIT ' WL-DEPOSIT-DATE
                          DELIMITED BY SIZE INTO WS-MSG
               WHEN OTHER
                   STRING 'WITHDRAWAL ' WS-ED-AMT
                          ' PAID - ACCOUNT RESTRICTED (' WL-REASON ')'
                          DELIMITED BY SIZE INTO WS-MSG
           END-EVALUATE
           MOVE WS-MSG TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
