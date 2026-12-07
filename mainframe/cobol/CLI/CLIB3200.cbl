      *================================================================*
      * CLIB3200 - ACCOUNT CLOSURE PROCESSING (CLI-BR-031)             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLICLOS STEP CC010 (CLI-DAILY, AFTER THE POS / CSH / STL  *
      * / CPA END-OF-DAY UPDATES). EVERY ACCOUNT IN STATUS CLOSING     *
      * (SET ONLINE BY CL08 / CLISP007) IS RE-CHECKED AGAINST THE      *
      * END-OF-DAY MASTERS:                                            *
      *   POSITIONS  POSMAST: ANY NON-ZERO TD / SD / SHORT / PENDING   *
      *              BUY / PENDING SELL QUANTITY                       *
      *   CASH       CSHBAL: CASH + SWEEP OR PENDING CREDIT / DEBIT    *
      *   DEBIT      CSHBAL: MARGIN DEBIT OR SHORT BALANCE NOT ZERO    *
      *              (THE FINAL CHECK IS A DISBURSEMENT: ONCE IT IS    *
      *              PAID THE CASH IS ZERO)                            *
      *   FAILS      STLFAIL: AN OPEN (O) OR BOUGHT-IN (B) FAIL        *
      *   CPA        CPAENTL: AN UNPAID ENTITLEMENT (CALC / HELD)      *
      * WORKING ORDERS ARE NOT IN A BATCH MASTER; CLISP007 REFUSES     *
      * CLOSING WHILE ANY ARE OPEN AND ORD EXPIRES DAY ORDERS NIGHTLY. *
      * CLEAN    -> ACCOUNT MASTER STATUS CLOSED, STATUS DATE = BDATE, *
      *             CLICCLOS RECORD TO CLSOUT (CLOSURE LETTER FEED).   *
      * BLOCKED  -> STAYS CLOSING, BLOCKERS LISTED ON THE REPORT.      *
      * BLOCKED AND CLOSING FOR MORE THAN 30 CALENDAR DAYS (SYNTHETIC  *
      * SERVICE LEVEL) -> AGED: REJECT CLI-BR-031 SEVERITY 4 SO THE    *
      * STEP ENDS RC 4 AND SERVICING SEES IT ON THE REJECT REPORT.     *
      * RESTART: RE-RUNNABLE (A CLOSED ACCOUNT IS NOT PICKED UP AGAIN).*
      * OUT : CLSOUT -> &&CLSREC (200, CLICCLOS) SORTED BY CC020 INTO  *
      *       WCL.CLI.JCLICLOS.CLOSLTR(+1) (CLOSURE LETTER FEED),      *
      *       RPTOUT -> WCL.CLI.JCLICLOS.CLOSRPT(+1) (133, ASA)        *
      * RULES: CLI-BR-031, BO-003, BO-006, WC-NFR-004                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB3200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT OPTIONAL FAIL-FILE ASSIGN TO STLFAIL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SFF-KEY FILE STATUS IS WS-FS-SF.
           SELECT OPTIONAL ENT-FILE ASSIGN TO CPAENTL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ENF-KEY FILE STATUS IS WS-FS-EN.
           SELECT CLS-FILE     ASSIGN TO CLSOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ACT-FILE.
       01  ACTF-REC.
           05  ACTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  FAIL-FILE.
       01  SFF-REC.
           05  SFF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  ENT-FILE.
       01  ENF-REC.
           05  ENF-KEY                  PIC X(26).
           05  FILLER                   PIC X(174).
       FD  CLS-FILE RECORDING MODE F.
       01  CLS-REC                      PIC X(200).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY POSCPOSM.
       COPY CSHCBALM.
       COPY STLCFAIL.
       COPY CPACENTL.
       COPY CLICCLOS.
       01  WS-FS-ACT                    PIC X(2).
       01  WS-FS-PM                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-SF                     PIC X(2).
       01  WS-FS-EN                     PIC X(2).
       01  WS-PM-EOF                    PIC X(1).
       01  WS-AGE-LIMIT                 PIC 9(3) VALUE 30.
      *    CLOSING ACCOUNTS AND THEIR BLOCKER COUNTS
       01  WS-CL-TAB.
           05  WS-CL-N                  PIC S9(4) COMP VALUE 0.
           05  WS-CL-E OCCURS 500 TIMES.
               10  CT-ACCOUNT           PIC X(10).
               10  CT-SINCE             PIC 9(8).
               10  CT-POS               PIC 9(5).
               10  CT-FAILS             PIC 9(5).
               10  CT-CPA               PIC 9(5).
               10  CT-CASH              PIC S9(13)V99 COMP-3.
               10  CT-CASH-FLAG         PIC X(1).
               10  CT-DEBIT             PIC S9(13)V99 COMP-3.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-DAYS                      PIC S9(7) COMP.
       01  WS-LAST-ACT                  PIC 9(8).
       01  WS-OUTCOME                   PIC X(9).
       01  WS-BLOCKERS                  PIC X(60).
       01  WS-PTR                       PIC 9(3).
       01  WS-CNT-CLOSED                PIC 9(5) VALUE 0.
       01  WS-CNT-HELD                  PIC 9(5) VALUE 0.
       01  WS-CNT-AGED                  PIC 9(5) VALUE 0.
       01  WS-CNT-OVER                  PIC 9(5) VALUE 0.
       01  WS-E-N                       PIC ZZZZ9.
       01  WS-E-DAYS                    PIC ZZZ9.
       01  WS-E-CASH                    PIC -(11)9.99.
       01  WS-E-DATE                    PIC 9999/99/99.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB3200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O ACT-FILE
           OPEN INPUT POS-FILE BAL-FILE FAIL-FILE ENT-FILE
           OPEN OUTPUT CLS-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-ACT NOT = '00' OR WS-FS-PM NOT = '00'
              OR WS-FS-CB NOT = '00'
               DISPLAY 'CLIB3200 OPEN FAILED ACCT ' WS-FS-ACT
                       ' POS ' WS-FS-PM ' BAL ' WS-FS-CB
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT/POSMAST/CSHBAL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-LOAD-CLOSING
           IF WS-CL-N > 0
               PERFORM 2000-SCAN-FAILS
               PERFORM 2100-SCAN-ENTITLEMENTS
           END-IF
           MOVE 'CLI' TO RP-APP
           MOVE 'ACCOUNT CLOSURE PROCESSING (CLI-BR-031)' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           MOVE 'ACCOUNTS IN CLOSING - END-OF-DAY RE-CHECK'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    CLIENT     BRANCH ADVISOR  CLOSING SINCE'
                  ' DAYS OUTCOME   BLOCKERS'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CL-N
               PERFORM 3000-DECIDE
           END-PERFORM
           IF WS-CL-N = 0
               MOVE '   NONE - NO ACCOUNT IS IN CLOSING' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           PERFORM 5000-CONTROL
           PERFORM 8090-RPT-CLOSE
           DISPLAY 'CLIB3200 CLOSING ' WS-CL-N '  CLOSED ' WS-CNT-CLOSED
                   '  HELD ' WS-CNT-HELD '  AGED ' WS-CNT-AGED
           CLOSE ACT-FILE POS-FILE BAL-FILE FAIL-FILE ENT-FILE
                 CLS-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-LOAD-CLOSING.
           MOVE LOW-VALUES TO ACTF-KEY
           START ACT-FILE KEY IS NOT LESS THAN ACTF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL WS-EOF = 'Y'
               READ ACT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AC-STATUS = 'CLOSING'
                       PERFORM 1100-ADD-CLOSING
                   END-IF
               END-IF
           END-PERFORM.
       1100-ADD-CLOSING.
           IF WS-CL-N >= 500
               ADD 1 TO WS-CNT-OVER
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-CL-N
           MOVE AC-ACCOUNT-NO  TO CT-ACCOUNT(WS-CL-N)
           MOVE AC-STATUS-DATE TO CT-SINCE(WS-CL-N)
           MOVE 0 TO CT-POS(WS-CL-N) CT-FAILS(WS-CL-N)
                     CT-CPA(WS-CL-N) CT-CASH(WS-CL-N)
                     CT-DEBIT(WS-CL-N)
           MOVE 'N' TO CT-CASH-FLAG(WS-CL-N).
      *> RULE CLI-BR-031 NO OPEN FAILS
       2000-SCAN-FAILS.
           IF WS-FS-SF NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-PM-EOF
           PERFORM UNTIL WS-PM-EOF = 'Y'
               READ FAIL-FILE NEXT INTO STL-FAIL-REC
                   AT END MOVE 'Y' TO WS-PM-EOF
               END-READ
               IF WS-PM-EOF NOT = 'Y'
                  AND (SF-OPEN OR SF-BOUGHT-IN)
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > WS-CL-N
                       IF CT-ACCOUNT(WS-J) = SF-ACCOUNT-NO
                           ADD 1 TO CT-FAILS(WS-J)
                       END-IF
                   END-PERFORM
               END-IF
           END-PERFORM.
      *> RULE CLI-BR-031 NO PENDING CORPORATE-ACTION ENTITLEMENTS
       2100-SCAN-ENTITLEMENTS.
           IF WS-FS-EN NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-PM-EOF
           PERFORM UNTIL WS-PM-EOF = 'Y'
               READ ENT-FILE NEXT INTO CPA-ENTL-REC
                   AT END MOVE 'Y' TO WS-PM-EOF
               END-READ
               IF WS-PM-EOF NOT = 'Y'
                  AND (EN-CALC OR EN-HELD-SHORT)
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > WS-CL-N
                       IF CT-ACCOUNT(WS-J) = EN-ACCOUNT-NO
                           ADD 1 TO CT-CPA(WS-J)
                       END-IF
                   END-PERFORM
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
       3000-DECIDE.
           MOVE CT-ACCOUNT(WS-I) TO ACTF-KEY
           READ ACT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   DISPLAY 'CLIB3200 ACCOUNT VANISHED ' ACTF-KEY
                   EXIT PARAGRAPH
           END-READ
           MOVE 0 TO WS-LAST-ACT
           PERFORM 3100-POSITIONS
           PERFORM 3200-CASH
           IF CT-SINCE(WS-I) > 0 AND CT-SINCE(WS-I) <= RX-BUS-DATE
               COMPUTE WS-DAYS =
                   FUNCTION INTEGER-OF-DATE(RX-BUS-DATE)
                 - FUNCTION INTEGER-OF-DATE(CT-SINCE(WS-I))
           ELSE
               MOVE 0 TO WS-DAYS
           END-IF
           PERFORM 3300-BLOCKER-TEXT
           EVALUATE TRUE
               WHEN WS-BLOCKERS = SPACES
                   PERFORM 4000-CLOSE-ACCOUNT
                   MOVE 'CLOSED' TO WS-OUTCOME
                   MOVE 'NONE' TO WS-BLOCKERS
               WHEN WS-DAYS > WS-AGE-LIMIT
                   ADD 1 TO WS-CNT-AGED
                   MOVE 'HELD-AGED' TO WS-OUTCOME
                   PERFORM 4500-AGED-REJECT
               WHEN OTHER
                   ADD 1 TO WS-CNT-HELD
                   MOVE 'HELD' TO WS-OUTCOME
           END-EVALUATE
           MOVE SPACES TO RP-TEXT
           MOVE CT-SINCE(WS-I) TO WS-E-DATE
           MOVE WS-DAYS TO WS-E-DAYS
           STRING AC-ACCOUNT-NO ' ' AC-CLIENT-ID ' ' AC-BRANCH ' '
                  AC-PRIMARY-ADV ' ' WS-E-DATE '    ' WS-E-DAYS ' '
                  WS-OUTCOME ' ' WS-BLOCKERS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE CLI-BR-031 ZERO POSITIONS (PENDING TRADES COUNT TOO)
       3100-POSITIONS.
           MOVE 'N' TO WS-PM-EOF
           MOVE SPACES TO PMF-KEY
           MOVE AC-ACCOUNT-NO TO PMF-KEY(1:10)
           START POS-FILE KEY IS NOT LESS THAN PMF-KEY
               INVALID KEY MOVE 'Y' TO WS-PM-EOF
           END-START
           PERFORM UNTIL WS-PM-EOF = 'Y'
               READ POS-FILE NEXT INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-PM-EOF
               END-READ
               IF WS-PM-EOF NOT = 'Y'
                   IF PM-ACCOUNT-NO NOT = AC-ACCOUNT-NO
                       MOVE 'Y' TO WS-PM-EOF
                   ELSE
                       IF PM-LAST-ACTIVITY > WS-LAST-ACT
                           MOVE PM-LAST-ACTIVITY TO WS-LAST-ACT
                       END-IF
                       IF PM-TD-QTY NOT = 0 OR PM-SD-QTY NOT = 0
                          OR PM-SHORT-QTY NOT = 0
                          OR PM-PENDING-BUY NOT = 0
                          OR PM-PENDING-SELL NOT = 0
                           ADD 1 TO CT-POS(WS-I)
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE CLI-BR-031 ZERO CASH (THE FINAL CHECK PAYS IT OUT)
       3200-CASH.
           MOVE AC-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF CB-LAST-MOVE-DATE > WS-LAST-ACT
               MOVE CB-LAST-MOVE-DATE TO WS-LAST-ACT
           END-IF
           COMPUTE CT-CASH(WS-I) = CB-CASH-BAL + CB-SWEEP-BAL
                                 + CB-PENDING-CREDIT - CB-PENDING-DEBIT
           COMPUTE CT-DEBIT(WS-I) = CB-MARGIN-DEBIT + CB-SHORT-BAL
           IF CT-CASH(WS-I) NOT = 0 OR CB-PENDING-CREDIT NOT = 0
              OR CB-PENDING-DEBIT NOT = 0
               MOVE 'Y' TO CT-CASH-FLAG(WS-I)
           END-IF.
       3300-BLOCKER-TEXT.
           MOVE SPACES TO WS-BLOCKERS
           MOVE 1 TO WS-PTR
           IF CT-POS(WS-I) > 0
               MOVE CT-POS(WS-I) TO WS-E-N
               STRING 'POSITIONS(' FUNCTION TRIM(WS-E-N) ') '
                   DELIMITED BY SIZE
                   INTO WS-BLOCKERS WITH POINTER WS-PTR
           END-IF
           IF CT-CASH-FLAG(WS-I) = 'Y'
               MOVE CT-CASH(WS-I) TO WS-E-CASH
               STRING 'CASH(' FUNCTION TRIM(WS-E-CASH) ') '
                   DELIMITED BY SIZE
                   INTO WS-BLOCKERS WITH POINTER WS-PTR
           END-IF
           IF CT-DEBIT(WS-I) NOT = 0
               MOVE CT-DEBIT(WS-I) TO WS-E-CASH
               STRING 'DEBIT(' FUNCTION TRIM(WS-E-CASH) ') '
                   DELIMITED BY SIZE
                   INTO WS-BLOCKERS WITH POINTER WS-PTR
           END-IF
           IF CT-FAILS(WS-I) > 0
               MOVE CT-FAILS(WS-I) TO WS-E-N
               STRING 'FAILS(' FUNCTION TRIM(WS-E-N) ') '
                   DELIMITED BY SIZE
                   INTO WS-BLOCKERS WITH POINTER WS-PTR
           END-IF
           IF CT-CPA(WS-I) > 0
               MOVE CT-CPA(WS-I) TO WS-E-N
               STRING 'CPA(' FUNCTION TRIM(WS-E-N) ') '
                   DELIMITED BY SIZE
                   INTO WS-BLOCKERS WITH POINTER WS-PTR
           END-IF.
      *----------------------------------------------------------------*
       4000-CLOSE-ACCOUNT.
           INITIALIZE CLI-CLOSURE-REC
           MOVE AC-ACCOUNT-NO   TO CL-ACCOUNT-NO
           MOVE AC-CLIENT-ID    TO CL-CLIENT-ID
           MOVE AC-BRANCH       TO CL-BRANCH
           MOVE AC-PRIMARY-ADV  TO CL-PRIMARY-ADV
           MOVE AC-ACCT-TYPE    TO CL-ACCT-TYPE
           MOVE AC-REGISTRATION TO CL-REGISTRATION
           MOVE AC-RES-STATE    TO CL-RES-STATE
           MOVE AC-EDELIVERY    TO CL-EDELIVERY
           MOVE AC-OPEN-DATE    TO CL-OPEN-DATE
           MOVE CT-SINCE(WS-I)  TO CL-CLOSING-DATE
           MOVE RX-BUS-DATE     TO CL-CLOSED-DATE
           MOVE WS-DAYS         TO CL-DAYS-CLOSING
           MOVE WS-LAST-ACT     TO CL-LAST-ACTIVITY
           SET CL-LETTER-CLOSED TO TRUE
           MOVE RX-RUN-ID       TO CL-RUN-ID
           MOVE 'CLOSED'        TO AC-STATUS
           MOVE RX-BUS-DATE     TO AC-STATUS-DATE
           MOVE CLI-ACCOUNT-REC TO ACTF-REC
           REWRITE ACTF-REC
               INVALID KEY
                   DISPLAY 'CLIB3200 REWRITE FAILED ' AC-ACCOUNT-NO
                           ' FS ' WS-FS-ACT
                   EXIT PARAGRAPH
           END-REWRITE
           WRITE CLS-REC FROM CLI-CLOSURE-REC
           ADD 1 TO WS-CNT-CLOSED WS-WRITE-CNT WS-CTL-COUNT
           DISPLAY 'CLIB3200 CLOSED ' AC-ACCOUNT-NO ' AFTER '
                   WS-DAYS ' DAYS IN CLOSING'.
      *> RULE BO-006 AGED CLOSURE -> SEVERITY-4 REJECT WITH ITS RULE
       4500-AGED-REJECT.
           MOVE 'CLI-BR-031'  TO ER-RULE-ID
           MOVE 4             TO ER-SEVERITY
           MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
           MOVE WS-DAYS TO WS-E-DAYS
           STRING 'CLOSING ' FUNCTION TRIM(WS-E-DAYS)
                  ' DAYS (LIMIT 30), BLOCKED BY '
                  FUNCTION TRIM(WS-BLOCKERS)
               DELIMITED BY SIZE INTO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
      *----------------------------------------------------------------*
       5000-CONTROL.
           MOVE 'CLOSURE CONTROL' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-READ-CNT TO WS-E-N
           MOVE SPACES TO RP-TEXT
           STRING 'ACCOUNTS READ               ' WS-E-N
               DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CL-N TO WS-E-N
           MOVE SPACES TO RP-TEXT
           STRING 'IN CLOSING                  ' WS-E-N
               DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CNT-CLOSED TO WS-E-N
           MOVE SPACES TO RP-TEXT
           STRING 'CLOSED THIS RUN             ' WS-E-N
                  '   (CLOSURE LETTERS)'
               DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CNT-HELD TO WS-E-N
           MOVE SPACES TO RP-TEXT
           STRING 'HELD - BLOCKERS OUTSTANDING ' WS-E-N
               DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CNT-AGED TO WS-E-N
           MOVE SPACES TO RP-TEXT
           STRING 'HELD OVER 30 DAYS (REJECTS) ' WS-E-N
               DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF WS-CNT-OVER > 0
               MOVE WS-CNT-OVER TO WS-E-N
               MOVE SPACES TO RP-TEXT
               STRING 'NOT REVIEWED (TABLE FULL)   ' WS-E-N
                      '   - RERUN AFTER THIS ONE'
                   DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
               IF WS-MAX-SEV < 4
                   MOVE 4 TO WS-MAX-SEV
               END-IF
           END-IF.
       COPY WCRPTP.
       COPY WCPSTD.
