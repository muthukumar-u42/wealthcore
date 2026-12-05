      *================================================================*
      * CLIB2100 - CIP VERIFICATION (SIMULATED VENDOR SCORE)           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIKYCS STEP CK010. FOR EVERY CLIENT WHOSE CIP IS PENDING *
      * SCORE = NAME MATCH 40 + DOB MATCH 30 + ADDRESS MATCH 20 +      *
      * TIN VALID 10 (FLAGS CAPTURED AT INTAKE):                        *
      *   >= 80  VER  RST-CIP LIFTED, PENDING ACCOUNTS OPEN            *
      *   60-79  DOC  DOCUMENTARY VERIFICATION (CLIMAINT CV) REQUIRED  *
      *   <  60  REJ  ACCOUNTS TO CLOSING                              *
      * CLIENTS STILL PEND/DOC MORE THAN 30 CALENDAR DAYS AFTER CIP    *
      * START HAVE THEIR ACCOUNTS CLOSED (CLOSING). ALERTS -> ALERTS.  *
      * RESTART: RE-RUNNABLE (ONLY PEND/DOC CLIENTS ARE TOUCHED).      *
      * RULES : CLI-BR-020 (CLI-EX-3)                                   *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB2100.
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
       01  WS-DEADLINE                  PIC 9(8).
       01  WS-CNT-VER                   PIC 9(5) VALUE 0.
       01  WS-CNT-DOC                   PIC 9(5) VALUE 0.
       01  WS-CNT-REJ                   PIC 9(5) VALUE 0.
       01  WS-CNT-EXP                   PIC 9(5) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB2100' TO WS-PGM-ID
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
                   IF CC-CIP-PENDING OR CC-CIP-DOCUMENTARY
                       PERFORM 2000-ONE-CLIENT
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'CLIB2100 CIP VERIFIED  ' WS-CNT-VER
                   '  DOCUMENTARY ' WS-CNT-DOC
                   '  REJECTED ' WS-CNT-REJ '  EXPIRED ' WS-CNT-EXP
           CLOSE CLT-FILE ACT-FILE ALERT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CLI-BR-020 CIP SCORE 40/30/20/10, 80 VERIFIED, 60-79
      *> DOCUMENTARY, < 60 REJECTED, 30 CALENDAR DAYS TO VERIFY
       2000-ONE-CLIENT.
           IF CC-CIP-PENDING
               MOVE 0 TO WS-SCORE
               IF CC-CIP-NAME-MATCH = 'Y' ADD 40 TO WS-SCORE END-IF
               IF CC-CIP-DOB-MATCH  = 'Y' ADD 30 TO WS-SCORE END-IF
               IF CC-CIP-ADDR-MATCH = 'Y' ADD 20 TO WS-SCORE END-IF
               IF CC-CIP-TIN-VALID  = 'Y' ADD 10 TO WS-SCORE END-IF
               MOVE WS-SCORE TO CC-CIP-SCORE
               EVALUATE TRUE
                   WHEN WS-SCORE >= 80
                       MOVE 'VER ' TO CC-CIP-STATUS
                       MOVE RX-BUS-DATE TO CC-CIP-DATE
                   WHEN WS-SCORE >= 60
                       MOVE 'DOC ' TO CC-CIP-STATUS
                   WHEN OTHER
                       MOVE 'REJ ' TO CC-CIP-STATUS
                       MOVE RX-BUS-DATE TO CC-CIP-DATE
               END-EVALUATE
               DISPLAY 'CLIB2100 CIP ' CC-CLIENT-ID ' SCORE '
                       CC-CIP-SCORE ' STATUS ' CC-CIP-STATUS
               PERFORM 3000-APPLY
           END-IF
           MOVE CC-CIP-START-DATE TO WS-DT-IN
           MOVE 30 TO WS-DT-DAYS
           PERFORM 8150-ADD-DAYS
           MOVE WS-DT-OUT TO WS-DEADLINE
           IF CC-CIP-DOCUMENTARY AND RX-BUS-DATE > WS-DEADLINE
               MOVE 'STAT' TO WS-ACT-OP
               MOVE 'CLOSING' TO WS-NEW-STATUS
               PERFORM 8500-CLIENT-ACCOUNTS
               IF WS-ACT-HITS > 0
                   ADD 1 TO WS-CNT-EXP
                   MOVE 'CIP-EXPR' TO AL-ALERT-TYPE
                   MOVE 'CLI-BR-020' TO AL-RULE-ID
                   MOVE CC-CIP-SCORE TO AL-SCORE
                   MOVE WS-DEADLINE TO AL-DUE-DATE
                   MOVE 'CIP NOT VERIFIED IN 30 DAYS - CLOSING'
                     TO AL-DETAIL
                   PERFORM 8600-WRITE-ALERT
               END-IF
           END-IF.
       3000-APPLY.
           MOVE RX-BUS-DATE TO CC-LAST-MAINT-DATE
           MOVE CLI-CLIENT-REC TO CLTF-REC
           REWRITE CLTF-REC
           ADD 1 TO WS-CTL-COUNT
           EVALUATE TRUE
               WHEN CC-CIP-VERIFIED
                   ADD 1 TO WS-CNT-VER
                   MOVE 'RSTD' TO WS-ACT-OP
                   MOVE 'RST-CIP' TO WS-RST-CODE
                   PERFORM 8500-CLIENT-ACCOUNTS
                   MOVE 'STAT' TO WS-ACT-OP
                   MOVE 'OPEN' TO WS-NEW-STATUS
                   PERFORM 8500-CLIENT-ACCOUNTS
                   DISPLAY 'WC.EVT.CLI.CIP.VERIFIED ' CC-CLIENT-ID
               WHEN CC-CIP-DOCUMENTARY
                   ADD 1 TO WS-CNT-DOC
                   MOVE 'CIP-DOC' TO AL-ALERT-TYPE
                   MOVE 'CLI-BR-020' TO AL-RULE-ID
                   MOVE CC-CIP-SCORE TO AL-SCORE
                   MOVE CC-CIP-START-DATE TO WS-DT-IN
                   MOVE 30 TO WS-DT-DAYS
                   PERFORM 8150-ADD-DAYS
                   MOVE WS-DT-OUT TO AL-DUE-DATE
                   MOVE 'CIP SCORE 60-79 - DOCUMENTARY CHECK DUE'
                     TO AL-DETAIL
                   PERFORM 8600-WRITE-ALERT
               WHEN OTHER
                   ADD 1 TO WS-CNT-REJ
                   MOVE 'STAT' TO WS-ACT-OP
                   MOVE 'CLOSING' TO WS-NEW-STATUS
                   PERFORM 8500-CLIENT-ACCOUNTS
                   MOVE 'CIP-REJ' TO AL-ALERT-TYPE
                   MOVE 'CLI-BR-020' TO AL-RULE-ID
                   MOVE CC-CIP-SCORE TO AL-SCORE
                   MOVE RX-BUS-DATE TO AL-DUE-DATE
                   MOVE 'CIP SCORE < 60 - REJECTED, ACCOUNTS CLOSING'
                     TO AL-DETAIL
                   PERFORM 8600-WRITE-ALERT
           END-EVALUATE.
       COPY CLIPCOMN.
       COPY CLIPALRT.
       COPY WCPSTD.
