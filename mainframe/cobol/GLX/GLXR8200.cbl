      *================================================================*
      * GLXR8200 - DAILY GENERAL LEDGER DECISION REPORT                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JGLXRDEC STEP GD030 (AFTER SORTS GLXSJRNL AND WCSRDECN):   *
      *   1 POSTING BATCHES ACCEPTED TODAY (GLXPOSTD CONTROL): SOURCE  *
      *     RUN, FEED, GL BATCH, REQUEST COUNT (A REJECTED BATCH POSTS *
      *     NOTHING AND APPEARS IN SECTION 4, GLX-BR-001..004);        *
      *   2 SUSPENSE DECISIONS: EVERY LINE POSTED TODAY TO SUSPENSE    *
      *     2900-00 BECAUSE NO TEMPLATE RESOLVED (GLX-BR-011);         *
      *   3 SUSPENSE BREAKS: SUSPENSE BALANCES OPEN FOR THE CURRENT    *
      *     PERIOD (GLX-BR-030 - MUST BE CLEARED BY MONTH END);        *
      *   4 EVERY GLX REJECT OF THE DAY;  5 DECISION SUMMARY.          *
      * IN : GLXPOSTD, GLXBAL (KSDS), JRNLIN (SORTED JOURNAL LINES),   *
      *      DECIN (SORTED GLX REJECTS)                                *
      * OUT: RPTOUT -> WCL.GLX.JGLXRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : GLX-BR-001..004, GLX-BR-011, GLX-BR-030, WC-NFR-004    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. GLXR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PSTD-FILE    ASSIGN TO GLXPOSTD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PXF-KEY FILE STATUS IS WS-FS-PX.
           SELECT BAL-FILE     ASSIGN TO GLXBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS GBF-KEY FILE STATUS IS WS-FS-GB.
           SELECT JRNL-FILE    ASSIGN TO JRNLIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PSTD-FILE.
       01  PXF-REC.
           05  PXF-KEY                  PIC X(24).
           05  FILLER                   PIC X(56).
       FD  BAL-FILE.
       01  GBF-REC.
           05  GBF-KEY                  PIC X(22).
           05  FILLER                   PIC X(128).
       FD  JRNL-FILE RECORDING MODE F.
       01  JRNL-REC                     PIC X(200).
       FD  DECIN-FILE RECORDING MODE F.
       01  DECIN-REC                    PIC X(400).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCRPTRJW.
       COPY GLXCPSTD.
       COPY GLXCBAL.
       COPY GLXCJRNL.
       01  WS-FS-PX                     PIC X(2).
       01  WS-FS-GB                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-REF                       PIC X(20).
       01  WS-E-REQ                     PIC ZZZ,ZZ9.
       01  WS-E-DR                      PIC --,---,---,--9.99.
       01  WS-E-CR                      PIC --,---,---,--9.99.
       01  WS-SUSP-ACCT                 PIC X(10) VALUE '2900-00'.
       01  WS-CNT.
           05  WS-BAT-CNT               PIC 9(7) VALUE 0.
           05  WS-BAT-REQ               PIC 9(9) VALUE 0.
           05  WS-SUS-CNT               PIC 9(7) VALUE 0.
           05  WS-SUS-DR                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-SUS-CR                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-BRK-CNT               PIC 9(7) VALUE 0.
           05  WS-BRK-AMT               PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'GLXR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PSTD-FILE BAL-FILE JRNL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PX NOT = '00' OR WS-FS-GB NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON GLXPOSTD / GLXBAL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'GLX' TO RP-APP
           MOVE 'DAILY GENERAL LEDGER DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-BATCHES
           PERFORM 2000-SUSPENSE
           PERFORM 2500-BREAKS
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE PSTD-FILE BAL-FILE JRNL-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE GLX-BR-001..004 ONLY A WHOLE, BALANCED BATCH IS POSTED
       1000-BATCHES.
           MOVE 'POSTING BATCHES ACCEPTED TODAY (GLXPOSTD)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SOURCE RUN ID    FEED     GL BATCH ID      '
                  'REQUESTS DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PSTD-FILE INTO GLX-POSTED-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND PX-POST-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT WS-BAT-CNT
                   ADD PX-REQ-COUNT TO WS-BAT-REQ
                   MOVE PX-REQ-COUNT TO WS-E-REQ
                   IF PX-BATCH-ID = LOW-VALUES OR SPACES
                       MOVE '(NO JOURNAL)' TO PX-BATCH-ID
                   END-IF
                   IF PX-REQ-COUNT = 0
                       MOVE 'ACCEPTED - EMPTY RUN' TO WS-REF
                   ELSE
                       MOVE 'ACCEPTED - POSTED' TO WS-REF
                   END-IF
                   STRING PX-SOURCE-RUN-ID ' ' PX-FILE-ID ' '
                          PX-BATCH-ID ' ' WS-E-REQ '  ' WS-REF
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-BAT-CNT = 0
               MOVE '   NONE - NO BATCHES POSTED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE GLX-BR-011 NO TEMPLATE -> SUSPENSE 2900-00 'NO-TPL'
       2000-SUSPENSE.
           MOVE 'POSTED TO SUSPENSE TODAY (GLX-BR-011 NO TEMPLATE)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'JOURNAL ID       LN  APP TEMPLATE         TRADE / '
                  'SOURCE REF                     DEBIT             '
                  'CREDIT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ JRNL-FILE INTO GLX-JOURNAL-LINE
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND JL-POST-DATE = RX-BUS-DATE
                  AND JL-GL-ACCT = WS-SUSP-ACCT
                   PERFORM 2100-SUSP-LINE
               END-IF
           END-PERFORM
           IF WS-SUS-CNT = 0
               MOVE '   NONE - NOTHING POSTED TO SUSPENSE TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-SUSP-LINE.
           ADD 1 TO WS-SUS-CNT
           MOVE 0 TO WS-E-DR WS-E-CR
           IF JL-DRCR = 'D'
               MOVE JL-AMOUNT TO WS-E-DR
               ADD JL-AMOUNT TO WS-SUS-DR
           ELSE
               MOVE JL-AMOUNT TO WS-E-CR
               ADD JL-AMOUNT TO WS-SUS-CR
           END-IF
           IF JL-TRADE-ID NOT = SPACES
               MOVE JL-TRADE-ID TO WS-REF
           ELSE
               MOVE JL-SOURCE-REF TO WS-REF
           END-IF
           STRING JL-JOURNAL-ID ' ' JL-LINE-NO ' ' JL-SOURCE-APP ' '
                  JL-TEMPLATE-ID ' ' WS-REF '      ' WS-E-DR ' '
                  WS-E-CR
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE GLX-BR-030 SUSPENSE MUST BE CLEARED BY PERIOD END
       2500-BREAKS.
           MOVE 'OPEN SUSPENSE BALANCES - CURRENT PERIOD (GLX-BR-030)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'GL ACCT    CC     PERIOD          OPENING        '
                  '    DEBITS            CREDITS            CLOSING'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ BAL-FILE INTO GLX-BALANCE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND GB-GL-ACCT(1:2) = '29'
                  AND GB-PERIOD = RX-BUS-DATE(1:6)
                  AND GB-CLOSING NOT = 0
                   ADD 1 TO WS-BRK-CNT
                   ADD GB-CLOSING TO WS-BRK-AMT
                   MOVE GB-DR-TOTAL TO WS-E-DR
                   MOVE GB-CR-TOTAL TO WS-E-CR
                   MOVE GB-OPENING TO RP-E-AMT
                   MOVE GB-CLOSING TO RP-E-AMT2
                   STRING GB-GL-ACCT ' ' GB-COST-CTR ' ' GB-PERIOD
                          ' ' RP-E-AMT(4:16) ' ' WS-E-DR ' ' WS-E-CR
                          ' ' RP-E-AMT2(4:16)
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-BRK-CNT = 0
               MOVE '   NONE - SUSPENSE IS CLEAR' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-BAT-CNT TO RP-E-CNT
           STRING 'BATCHES ACCEPTED AND POSTED      ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-BAT-REQ TO RP-E-CNT
           STRING '  POSTING REQUESTS               ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-SUS-CNT TO RP-E-CNT
           COMPUTE RP-E-AMT = WS-SUS-DR - WS-SUS-CR
           STRING 'LINES POSTED TO SUSPENSE         ' RP-E-CNT
                  ' NET ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-BRK-CNT TO RP-E-CNT
           MOVE WS-BRK-AMT TO RP-E-AMT
           STRING 'OPEN SUSPENSE BALANCES           ' RP-E-CNT
                  ' NET ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'GLX REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-BAT-CNT + WS-SUS-CNT + WS-BRK-CNT
                                + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
