      *================================================================*
      * CLIB3400 - W-9 / W-8BEN EXPIRY AND WITHHOLDING FLAGS           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLITAXD STEP CT010. RE-DERIVES EVERY CLIENT'S WITHHOLDING *
      * FLAG AND WRITES THE FLAG FILE FOR CSH / CPA:                    *
      *   US PERSON WITHOUT A CERTIFIED W-9   -> BKUP (24% BACKUP)     *
      *   NON-US WITH NO OR EXPIRED W-8BEN    -> NRA  (30% DEFAULT)    *
      *   W-8BEN EXPIRES ON 31 DEC OF THE 3RD CALENDAR YEAR AFTER      *
      *   SIGNING (CLI-EX-4); WITHIN 90 DAYS OF EXPIRY -> W8-EXPRG     *
      *   RENEWAL NOTICE RECORD                                         *
      * EVERY FLAGGED CLIENT IS WRITTEN EACH RUN (FULL SNAPSHOT).      *
      * ACCOUNTS MIRROR THE RESULT (AC-TIN-STATUS B, AC-NRA-FLAG).     *
      * RESTART: RE-RUNNABLE.                                          *
      * RULES : CLI-BR-025                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB3400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT ALERT-FILE   ASSIGN TO TAXFLAG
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
       01  WS-NEW-FLAG                  PIC X(4).
       01  WS-RENEW-BY                  PIC 9(8).
       01  WS-CNT-BKUP                  PIC 9(5) VALUE 0.
       01  WS-CNT-NRA                   PIC 9(5) VALUE 0.
       01  WS-CNT-EXPRG                 PIC 9(5) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB3400' TO WS-PGM-ID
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
           MOVE RX-BUS-DATE TO WS-DT-IN
           MOVE 90 TO WS-DT-DAYS
           PERFORM 8150-ADD-DAYS
           MOVE WS-DT-OUT TO WS-RENEW-BY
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
                       PERFORM 2000-TAX-DOCS
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'CLIB3400 BACKUP WITHHOLDING ' WS-CNT-BKUP
                   '  NRA WITHHOLDING ' WS-CNT-NRA
                   '  W-8 RENEWALS DUE ' WS-CNT-EXPRG
           CLOSE CLT-FILE ACT-FILE ALERT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CLI-BR-025 W-9 / W-8BEN AND WITHHOLDING FLAGS
       2000-TAX-DOCS.
           IF CC-W8-SIGN-DATE > 0 AND CC-W8-EXPIRY = 0
               COMPUTE CC-W8-EXPIRY =
                   (FUNCTION INTEGER-PART(CC-W8-SIGN-DATE
                       / 10000) + 3) * 10000 + 1231
           END-IF
           EVALUATE TRUE
               WHEN CC-CITIZENSHIP = 'US' OR CC-RESIDENCE = 'US'
                   IF CC-W9-CERTIFIED
                       MOVE 'NONE' TO WS-NEW-FLAG
                   ELSE
                       MOVE 'BKUP' TO WS-NEW-FLAG
                   END-IF
               WHEN CC-W8-EXPIRY >= RX-BUS-DATE
                   MOVE 'NONE' TO WS-NEW-FLAG
               WHEN OTHER
                   MOVE 'NRA ' TO WS-NEW-FLAG
           END-EVALUATE
           IF WS-NEW-FLAG NOT = CC-WITHHOLD-FLAG
               DISPLAY 'CLIB3400 WITHHOLDING ' CC-CLIENT-ID ' '
                       CC-WITHHOLD-FLAG ' -> ' WS-NEW-FLAG
               MOVE WS-NEW-FLAG TO CC-WITHHOLD-FLAG
               MOVE RX-BUS-DATE TO CC-LAST-MAINT-DATE
               MOVE CLI-CLIENT-REC TO CLTF-REC
               REWRITE CLTF-REC
               ADD 1 TO WS-CTL-COUNT
               MOVE 'SYNC' TO WS-ACT-OP
               PERFORM 8500-CLIENT-ACCOUNTS
           END-IF
           EVALUATE TRUE
               WHEN CC-WH-BACKUP
                   ADD 1 TO WS-CNT-BKUP
                   MOVE 'WH-BKUP' TO AL-ALERT-TYPE
                   MOVE 'CLI-BR-025' TO AL-RULE-ID
                   MOVE 24 TO AL-SCORE
                   MOVE RX-BUS-DATE TO AL-DUE-DATE
                   MOVE 'US PERSON WITHOUT CERTIFIED W-9 - BACKUP 24%'
                     TO AL-DETAIL
                   PERFORM 8600-WRITE-ALERT
               WHEN CC-WH-NRA
                   ADD 1 TO WS-CNT-NRA
                   MOVE 'WH-NRA' TO AL-ALERT-TYPE
                   MOVE 'CLI-BR-025' TO AL-RULE-ID
                   MOVE 30 TO AL-SCORE
                   MOVE CC-W8-EXPIRY TO AL-DUE-DATE
                   MOVE 'NO VALID W-8BEN - NRA WITHHOLDING 30%'
                     TO AL-DETAIL
                   PERFORM 8600-WRITE-ALERT
               WHEN CC-W8-EXPIRY > 0 AND CC-W8-EXPIRY <= WS-RENEW-BY
                   ADD 1 TO WS-CNT-EXPRG
                   MOVE 'W8-EXPRG' TO AL-ALERT-TYPE
                   MOVE 'CLI-BR-025' TO AL-RULE-ID
                   MOVE 0 TO AL-SCORE
                   MOVE CC-W8-EXPIRY TO AL-DUE-DATE
                   MOVE 'W-8BEN EXPIRES WITHIN 90 DAYS - RENEW'
                     TO AL-DETAIL
                   PERFORM 8600-WRITE-ALERT
           END-EVALUATE.
       COPY CLIPCOMN.
       COPY CLIPALRT.
       COPY WCPSTD.
