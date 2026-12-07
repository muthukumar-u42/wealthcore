      *================================================================*
      * CLIR8200 - DAILY CLIENT ONBOARDING / KYC / AML DECISION REPORT *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIRDEC STEP CD030 (AFTER SORTS CLISADEC AND WCSRDECN).   *
      *   1 CIP DECISIONS TAKEN TODAY (CC-CIP-DATE = BUSINESS DATE):   *
      *     VERIFIED / DOCUMENTARY REQUIRED / REJECTED WITH THE SCORE  *
      *     (CLI-BR-020);                                              *
      *   2 COMPLIANCE DECISIONS APPLIED TODAY ON CLIENTS MAINTAINED   *
      *     TODAY: WATCH TRUE MATCH BLOCKED / FALSE POSITIVE CLEARED   *
      *     (CLIMAINT AD, CLI-BR-021), EDD APPROVED (ED, CLI-BR-022),  *
      *     PERIODIC KYC REVIEW COMPLETED (KR, CLI-BR-023);            *
      *   3 ALERTS AND WORKLIST ITEMS RAISED TODAY (CIP, WATCH HIT,    *
      *     EDD REQUIRED, KYC OVERDUE -> RST-KYC, REVIEW DUE, STALE    *
      *     PROFILE, BACKUP / NRA WITHHOLDING) WITH THE ACTION TAKEN;  *
      *   4 EVERY CLI REJECT OF THE DAY (MAINTENANCE EDITS, MAKER-     *
      *     CHECKER, DUPLICATES);  5 DECISION SUMMARY.                 *
      * IN : CLICLNT (KSDS), ALERTIN (SORTED ALERTS), DECIN (REJECTS)  *
      * OUT: RPTOUT -> WCL.CLI.JCLIRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : CLI-BR-020..025, CLI-BR-030, WC-NFR-004                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ALERT-FILE   ASSIGN TO ALERTIN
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
       FD  CLT-FILE.
       01  CLTF-REC.
           05  CLTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ALERT-FILE RECORDING MODE F.
       01  ALERT-IN                     PIC X(200).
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
       01  WS-FS-CLT                    PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-DECISION                  PIC X(30).
       01  WS-E-SCORE                   PIC ZZ9.9999.
       01  WS-CNT.
           05  WS-CIP-VER               PIC 9(7) VALUE 0.
           05  WS-CIP-DOC               PIC 9(7) VALUE 0.
           05  WS-CIP-REJ               PIC 9(7) VALUE 0.
           05  WS-CMP-CNT               PIC 9(7) VALUE 0.
           05  WS-AL-CNT                PIC 9(7) VALUE 0.
       01  WS-TALLY.
           05  WS-TY-N                  PIC S9(4) COMP VALUE 0.
           05  WS-TY OCCURS 16.
               10  WS-TY-CODE           PIC X(8).
               10  WS-TY-CNT            PIC 9(7).
       COPY CLICCLNT.
       COPY CLICALRT.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CLT-FILE ALERT-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CLT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLICLNT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CLI' TO RP-APP
           MOVE 'DAILY ONBOARDING / KYC / AML DECISION REPORT'
             TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-CLIENT-DECISIONS
           PERFORM 2000-ALERTS
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE CLT-FILE ALERT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CLI-BR-020 CIP / CLI-BR-021 WATCH / CLI-BR-022 EDD
      *> (DOC CARRIES NO CIP DATE: IT IS DECIDED ON THE CIP START DAY)
       1000-CLIENT-DECISIONS.
           MOVE 'CIP AND COMPLIANCE DECISIONS TAKEN TODAY (CLIMAST)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'CLIENT     TYPE NAME                           '
                  'DECISION                       CIP  SCR RISK '
                  'WATCH ENTRY'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ CLT-FILE INTO CLI-CLIENT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   IF CC-CIP-DATE = RX-BUS-DATE
                      OR (CC-CIP-DOCUMENTARY
                          AND CC-CIP-START-DATE = RX-BUS-DATE)
                       ADD 1 TO WS-READ-CNT
                       EVALUATE TRUE
                           WHEN CC-CIP-VERIFIED
                               ADD 1 TO WS-CIP-VER
                               MOVE 'CIP VERIFIED - RST-CIP LIFTED'
                                 TO WS-DECISION
                           WHEN CC-CIP-DOCUMENTARY
                               ADD 1 TO WS-CIP-DOC
                               MOVE 'CIP - DOCUMENTS REQUIRED'
                                 TO WS-DECISION
                           WHEN OTHER
                               ADD 1 TO WS-CIP-REJ
                               MOVE 'CIP REJECTED - ACCTS CLOSING'
                                 TO WS-DECISION
                       END-EVALUATE
                       PERFORM 1100-CLIENT-LINE
                   END-IF
                   IF CC-LAST-MAINT-DATE = RX-BUS-DATE
                       PERFORM 1200-COMPLIANCE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-CIP-VER + WS-CIP-DOC + WS-CIP-REJ + WS-CMP-CNT = 0
               MOVE '   NONE - NO CIP OR COMPLIANCE DECISIONS TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-CLIENT-LINE.
           STRING CC-CLIENT-ID ' ' CC-CLIENT-TYPE ' '
                  CC-LAST-NAME ' ' WS-DECISION ' ' CC-CIP-STATUS ' '
                  CC-CIP-SCORE ' ' CC-RISK-RATING ' '
                  CC-WATCH-STATUS '    ' CC-WATCH-ENTRY-ID
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> STATE LEFT BY TODAY'S CLIMAINT AD / ED DECISIONS (CLIB1100)
       1200-COMPLIANCE.
           IF CC-WATCH-BLOCKED
               ADD 1 TO WS-CMP-CNT
               MOVE 'WATCH TRUE MATCH - BLOCKED' TO WS-DECISION
               PERFORM 1100-CLIENT-LINE
           END-IF
           IF CC-WATCH-FALSE-POS
               ADD 1 TO WS-CMP-CNT
               MOVE 'WATCH FALSE POSITIVE - CLEARED' TO WS-DECISION
               PERFORM 1100-CLIENT-LINE
           END-IF
           IF CC-EDD-APPROVED
               ADD 1 TO WS-CMP-CNT
               MOVE 'EDD APPROVED' TO WS-DECISION
               PERFORM 1100-CLIENT-LINE
           END-IF
      *> CLIMAINT KR (CLI-BR-023); A NEW CLIENT STARTS ITS CYCLE TODAY
           IF CC-LAST-REVIEW-DATE = RX-BUS-DATE
              AND CC-CREATED-DATE NOT = RX-BUS-DATE
               ADD 1 TO WS-CMP-CNT
               MOVE 'PERIODIC KYC REVIEW COMPLETED' TO WS-DECISION
               PERFORM 1100-CLIENT-LINE
           END-IF.
      *> ALERTS / WORKLIST ITEMS OF THE DAY AND THE ACTION TAKEN
       2000-ALERTS.
           MOVE 'ALERTS AND WORKLIST ITEMS RAISED TODAY (BY TYPE)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TYPE     RULE       CLIENT     ACCOUNT    BRANCH '
                  'ADVISOR  DUE         SCORE ACTION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ALERT-FILE INTO CLI-ALERT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND AL-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT WS-AL-CNT
                   PERFORM 2100-ALERT-LINE
               END-IF
           END-PERFORM
           IF WS-AL-CNT = 0
               MOVE '   NONE - NO ALERTS TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-ALERT-LINE.
           EVALUATE AL-ALERT-TYPE
               WHEN 'CIP-DOC'
                   MOVE 'DOCUMENTARY CIP REQUESTED' TO WS-DECISION
               WHEN 'CIP-REJ'
                   MOVE 'ACCOUNTS TO CLOSING' TO WS-DECISION
               WHEN 'CIP-EXPR'
                   MOVE '30-DAY CIP EXPIRED - CLOSING' TO WS-DECISION
               WHEN 'WATCH'
                   MOVE 'AML REVIEW (RV) - TRADING HELD' TO WS-DECISION
               WHEN 'EDD'
                   MOVE 'EDD REQUIRED (CMP-AML)' TO WS-DECISION
               WHEN 'KYC-OVRD'
                   MOVE 'RST-KYC ADDED - BUYS BLOCKED' TO WS-DECISION
               WHEN 'REVIEW'
                   MOVE 'PERIODIC KYC REVIEW DUE' TO WS-DECISION
               WHEN 'PROFILE'
                   MOVE 'PROFILE STALE - SUIT WARNING' TO WS-DECISION
               WHEN 'WH-BKUP'
                   MOVE 'BACKUP WITHHOLDING 24%' TO WS-DECISION
               WHEN 'WH-NRA'
                   MOVE 'NRA WITHHOLDING 30%' TO WS-DECISION
               WHEN 'W8-EXPRG'
                   MOVE 'W-8BEN RENEWAL REQUESTED' TO WS-DECISION
               WHEN OTHER
                   MOVE 'NOTED' TO WS-DECISION
           END-EVALUATE
           MOVE AL-SCORE TO WS-E-SCORE
           STRING AL-ALERT-TYPE ' ' AL-RULE-ID ' ' AL-CLIENT-ID ' '
                  AL-ACCOUNT-NO ' ' AL-BRANCH ' ' AL-ADVISOR-ID ' '
                  AL-DUE-DATE ' ' WS-E-SCORE ' ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF AL-DETAIL NOT = SPACES
               STRING '         ' AL-DETAIL
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-TY-N
                      OR WS-TY-CODE(WS-I) = AL-ALERT-TYPE
               CONTINUE
           END-PERFORM
           IF WS-I > WS-TY-N AND WS-TY-N < 16
               ADD 1 TO WS-TY-N
               MOVE AL-ALERT-TYPE TO WS-TY-CODE(WS-I)
               MOVE 0 TO WS-TY-CNT(WS-I)
           END-IF
           IF WS-I <= WS-TY-N
               ADD 1 TO WS-TY-CNT(WS-I)
           END-IF.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-CIP-VER TO RP-E-CNT
           STRING 'CIP VERIFIED                     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CIP-DOC TO RP-E-CNT
           STRING 'CIP DOCUMENTARY REQUIRED         ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CIP-REJ TO RP-E-CNT
           STRING 'CIP REJECTED                     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CMP-CNT TO RP-E-CNT
           STRING 'COMPLIANCE DECISIONS APPLIED     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-AL-CNT TO RP-E-CNT
           STRING 'ALERTS / WORKLIST ITEMS RAISED   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TY-N
               MOVE WS-TY-CNT(WS-I) TO RP-E-CNT
               STRING '  ' WS-TY-CODE(WS-I) '                       '
                      RP-E-CNT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'CLI REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-CIP-VER + WS-CIP-DOC + WS-CIP-REJ
                 + WS-CMP-CNT + WS-AL-CNT + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
