      *================================================================*
      * CLIB2300 - AML RISK SCORING AND REVIEW SCHEDULE                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIKYCS STEP CK030. RE-SCORES EVERY OPEN CLIENT:          *
      *   PEP 40, HIGH-RISK JURISDICTION 30, ENTITY WITH BEARER        *
      *   SHARES 30, CASH-INTENSIVE OCCUPATION 15, NON-RESIDENT ALIEN  *
      *   10, EXPECTED WIRES > 1M/YR 15, OLDEST ACCOUNT < 90 DAYS 5    *
      *   0-24 LOW, 25-49 MED, >= 50 HIGH (CLI-EX-2: 40+10+5 = 55)     *
      * HIGH WITHOUT AN APPROVED EDD -> EDD REQUIRED + ALERT (ROLE     *
      * CMP-AML). NEXT REVIEW = LAST REVIEW + 12/24/36 MONTHS BY       *
      * RATING (CLI-BR-023). RATING, WATCH RESULT AND REVIEW DATE ARE  *
      * MIRRORED ON THE ACCOUNTS FOR ORD (CLIU1010).                   *
      * RESTART: RE-RUNNABLE (IDEMPOTENT RECOMPUTATION).               *
      * RULES : CLI-BR-022, CLI-BR-023                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB2300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT ALERT-FILE   ASSIGN TO ALERTS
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
       FD  ACT-FILE.
       01  ACTF-REC.
           05  ACTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ALERT-FILE RECORDING MODE F.
       01  ALERT-REC                    PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLIWCOMN.
       COPY CLICCLNT.
       COPY CLICACCT.
       COPY CLICALRT.
       01  WS-SCORE                     PIC 9(3).
       01  WS-RATING                    PIC X(4).
       01  WS-BEFORE                    PIC X(600).
       01  WS-AGE-DAYS                  PIC S9(7) COMP.
       01  WS-CNT-LOW                   PIC 9(5) VALUE 0.
       01  WS-CNT-MED                   PIC 9(5) VALUE 0.
       01  WS-CNT-HIGH                  PIC 9(5) VALUE 0.
       01  WS-CNT-EDD                   PIC 9(5) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB2300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O CLT-FILE ACT-FILE
           OPEN OUTPUT ALERT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CLT NOT = '00' OR WS-FS-ACT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLICLNT/CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8000-LOAD-ACCOUNTS
           INITIALIZE CLI-ALERT-REC
           MOVE LOW-VALUES TO CLTF-KEY
           START CLT-FILE KEY IS NOT LESS THAN CLTF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL WS-EOF = 'Y'
               READ CLT-FILE NEXT INTO CLI-CLIENT-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF CC-STATUS NOT = 'CLOSED'
                       PERFORM 2000-SCORE
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'CLIB2300 RATED LOW ' WS-CNT-LOW '  MED ' WS-CNT-MED
                   '  HIGH ' WS-CNT-HIGH '  NEW EDD ' WS-CNT-EDD
           CLOSE CLT-FILE ACT-FILE ALERT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CLI-BR-022 AML FACTOR POINTS AND RATING BANDS
       2000-SCORE.
           MOVE CLI-CLIENT-REC TO WS-BEFORE
           PERFORM 8060-CLIENT-SUMMARY
           MOVE 0 TO WS-SCORE
           IF CC-PEP-FLAG = 'Y'
               ADD 40 TO WS-SCORE
           END-IF
           IF CC-HIGH-RISK-JURIS = 'Y'
               ADD 30 TO WS-SCORE
           END-IF
           IF CC-BEARER-SHARES = 'Y' AND
              (CC-ENTITY OR CC-TRUST)
               ADD 30 TO WS-SCORE
           END-IF
           IF CC-CASH-INTENSIVE
               ADD 15 TO WS-SCORE
           END-IF
           IF CC-CITIZENSHIP NOT = 'US' AND CC-RESIDENCE NOT = 'US'
               ADD 10 TO WS-SCORE
           END-IF
           IF CC-WIRES-OVER-1M = 'Y'
               ADD 15 TO WS-SCORE
           END-IF
           IF WS-ACT-HITS > 0
               COMPUTE WS-AGE-DAYS =
                   FUNCTION INTEGER-OF-DATE(RX-BUS-DATE)
                 - FUNCTION INTEGER-OF-DATE(WS-EARLIEST-OPEN)
               IF WS-AGE-DAYS < 90
                   ADD 5 TO WS-SCORE
               END-IF
           END-IF
           EVALUATE TRUE
               WHEN WS-SCORE >= 50
                   MOVE 'HIGH' TO WS-RATING
                   MOVE 12 TO WS-DT-MONTHS
                   ADD 1 TO WS-CNT-HIGH
               WHEN WS-SCORE >= 25
                   MOVE 'MED ' TO WS-RATING
                   MOVE 24 TO WS-DT-MONTHS
                   ADD 1 TO WS-CNT-MED
               WHEN OTHER
                   MOVE 'LOW ' TO WS-RATING
                   MOVE 36 TO WS-DT-MONTHS
                   ADD 1 TO WS-CNT-LOW
           END-EVALUATE
           MOVE WS-SCORE  TO CC-AML-SCORE
           MOVE WS-RATING TO CC-RISK-RATING
      *> RULE CLI-BR-023 REVIEW CYCLE HIGH 12 / MED 24 / LOW 36 MONTHS
           MOVE CC-LAST-REVIEW-DATE TO WS-DT-IN
           IF WS-DT-IN = 0
               MOVE CC-CREATED-DATE TO WS-DT-IN
           END-IF
           PERFORM 8100-ADD-MONTHS
           MOVE WS-DT-OUT TO CC-NEXT-REVIEW-DATE
           IF WS-RATING = 'HIGH' AND NOT CC-EDD-APPROVED
              AND NOT CC-EDD-REQUIRED
               MOVE 'REQ ' TO CC-EDD-STATUS
               ADD 1 TO WS-CNT-EDD
               MOVE 'EDD' TO AL-ALERT-TYPE
               MOVE 'CLI-BR-022' TO AL-RULE-ID
               MOVE WS-SCORE TO AL-SCORE
               MOVE RX-BUS-DATE TO AL-DUE-DATE
               MOVE 'HIGH AML RISK - ENHANCED DUE DILIGENCE REQUIRED'
                 TO AL-DETAIL
               PERFORM 8600-WRITE-ALERT
           END-IF
           IF CLI-CLIENT-REC NOT = WS-BEFORE
               DISPLAY 'CLIB2300 AML ' CC-CLIENT-ID ' SCORE '
                       CC-AML-SCORE ' ' CC-RISK-RATING ' EDD '
                       CC-EDD-STATUS ' NEXT REVIEW '
                       CC-NEXT-REVIEW-DATE
               MOVE RX-BUS-DATE TO CC-LAST-MAINT-DATE
               MOVE CLI-CLIENT-REC TO CLTF-REC
               REWRITE CLTF-REC
               ADD 1 TO WS-CTL-COUNT
           END-IF
           MOVE 'SYNC' TO WS-ACT-OP
           PERFORM 8500-CLIENT-ACCOUNTS.
       COPY CLIPCOMN.
       COPY CLIPALRT.
       COPY WCPSTD.
