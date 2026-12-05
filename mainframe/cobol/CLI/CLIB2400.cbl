      *================================================================*
      * CLIB2400 - PERIODIC KYC REVIEW SCHEDULER                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIREVW STEP CR010. BUILDS THE REVIEW WORKLIST FOR THE    *
      * JAVA ONBOARDING SERVICE (SORTED BY CLISREVW IN CR020):          *
      *   REVIEW   NEXT REVIEW DATE WITHIN 30 DAYS (OR PASSED)         *
      *   KYC-OVRD OVERDUE BY MORE THAN 30 DAYS -> RST-KYC ON EVERY    *
      *            ACCOUNT (BUYS BLOCKED, ORD-BR-015)                  *
      *   PROFILE  INVESTMENT PROFILE OLDER THAN 36 MONTHS (STALE ->   *
      *            ORD-BR-033 SUITABILITY WARNING)                     *
      * RESTART: RE-RUNNABLE (RESTRICTION ADD IS IDEMPOTENT).          *
      * RULES : CLI-BR-023, CLI-BR-024                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB2400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT ALERT-FILE   ASSIGN TO WORKRAW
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
       01  WS-HORIZON                   PIC 9(8).
       01  WS-OVERDUE                   PIC 9(8).
       01  WS-STALE                     PIC 9(8).
       01  WS-CNT-DUE                   PIC 9(5) VALUE 0.
       01  WS-CNT-OVR                   PIC 9(5) VALUE 0.
       01  WS-CNT-PRF                   PIC 9(5) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB2400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CLT-FILE
           OPEN I-O ACT-FILE
           OPEN OUTPUT ALERT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CLT NOT = '00' OR WS-FS-ACT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLICLNT/CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8000-LOAD-ACCOUNTS
           INITIALIZE CLI-ALERT-REC
           MOVE RX-BUS-DATE TO WS-DT-IN
           MOVE 30 TO WS-DT-DAYS
           PERFORM 8150-ADD-DAYS
           MOVE WS-DT-OUT TO WS-HORIZON
           MOVE -30 TO WS-DT-DAYS
           PERFORM 8150-ADD-DAYS
           MOVE WS-DT-OUT TO WS-OVERDUE
           MOVE -36 TO WS-DT-MONTHS
           PERFORM 8100-ADD-MONTHS
           MOVE WS-DT-OUT TO WS-STALE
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
                       PERFORM 2000-REVIEW
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'CLIB2400 REVIEWS DUE ' WS-CNT-DUE '  OVERDUE '
                   WS-CNT-OVR '  STALE PROFILES ' WS-CNT-PRF
           CLOSE CLT-FILE ACT-FILE ALERT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CLI-BR-023 OVERDUE > 30 DAYS -> RST-KYC
      *> RULE CLI-BR-024 PROFILE REFRESHED EVERY 36 MONTHS
       2000-REVIEW.
           EVALUATE TRUE
               WHEN CC-NEXT-REVIEW-DATE = 0
                   CONTINUE
               WHEN CC-NEXT-REVIEW-DATE < WS-OVERDUE
                   ADD 1 TO WS-CNT-OVR
                   MOVE 'RSTA' TO WS-ACT-OP
                   MOVE 'RST-KYC' TO WS-RST-CODE
                   MOVE 99991231 TO WS-RST-EXPIRY
                   PERFORM 8500-CLIENT-ACCOUNTS
                   MOVE 'KYC-OVRD' TO AL-ALERT-TYPE
                   MOVE 'CLI-BR-023' TO AL-RULE-ID
                   MOVE CC-AML-SCORE TO AL-SCORE
                   MOVE CC-NEXT-REVIEW-DATE TO AL-DUE-DATE
                   MOVE 'KYC REVIEW OVERDUE > 30 DAYS - RST-KYC SET'
                     TO AL-DETAIL
                   PERFORM 8600-WRITE-ALERT
               WHEN CC-NEXT-REVIEW-DATE <= WS-HORIZON
                   ADD 1 TO WS-CNT-DUE
                   MOVE 'REVIEW' TO AL-ALERT-TYPE
                   MOVE 'CLI-BR-023' TO AL-RULE-ID
                   MOVE CC-AML-SCORE TO AL-SCORE
                   MOVE CC-NEXT-REVIEW-DATE TO AL-DUE-DATE
                   STRING 'PERIODIC KYC REVIEW DUE - RATING '
                          CC-RISK-RATING
                       DELIMITED BY SIZE INTO AL-DETAIL
                   PERFORM 8600-WRITE-ALERT
           END-EVALUATE
           IF CC-PROFILE-DATE > 0 AND CC-PROFILE-DATE < WS-STALE
               ADD 1 TO WS-CNT-PRF
               MOVE 'PROFILE' TO AL-ALERT-TYPE
               MOVE 'CLI-BR-024' TO AL-RULE-ID
               MOVE 0 TO AL-SCORE
               MOVE CC-PROFILE-DATE TO WS-DT-IN
               MOVE 36 TO WS-DT-MONTHS
               PERFORM 8100-ADD-MONTHS
               MOVE WS-DT-OUT TO AL-DUE-DATE
               MOVE 'INVESTMENT PROFILE OLDER THAN 36 MONTHS'
                 TO AL-DETAIL
               PERFORM 8600-WRITE-ALERT
           END-IF.
       COPY CLIPCOMN.
       COPY CLIPALRT.
       COPY WCPSTD.
