      *================================================================*
      * CLIB5200 - CIP EXTRACT TO RPT                                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLICIPE STEP CE010. ONE CLICCIPX RECORD (LRECL 300) PER    *
      * CLIENT ON WCL.CLI.CLIMAST.KSDS TO &&CIPRAW; STEP CE020 SORT    *
      * CLISCIPX ORDERS IT BY BRANCH, NOTICE PRIORITY AND CLIENT INTO  *
      * WCL.CLI.JCLICIPE.CIPEXT(+1) FOR RPT CIP NOTICES.               *
      *   SCORE RECOMPUTED FROM THE INTAKE MATCH FLAGS: NAME 40 +     *
      *   DOB 30 + ADDRESS 20 + TIN 10 (CLI-BR-020, CLI-EX-3)         *
      *   DEADLINE = CIP START + 30 CALENDAR DAYS                      *
      *   NOTICE (PRIORITY 1 FIRST):                                   *
      *     CLIENT CLOSED                    CLOSED  9                 *
      *     CIP REJ                          REJECT  1                 *
      *     CIP PEND/DOC PAST THE DEADLINE   OVERDUE 2                 *
      *     CIP DOC                          DOCREQ  3                 *
      *     CIP PEND                         PEND    4                 *
      *     CIP VER                          NONE    8                 *
      *   ACCOUNTS OF THE CLIENT: TOTAL, PENDING, OPEN (INCL.         *
      *   RESTRICTED), CLOSING, CLOSED, AND ACCOUNTS STILL CARRYING   *
      *   AN ACTIVE RST-CIP                                            *
      * REJECTS (SEV 4): CIP STATUS NOT PEND/DOC/VER/REJ (CLI-BR-020);*
      *   STORED SCORE <> RECOMPUTED SCORE FOR A SCORED CLIENT        *
      *   (CLI-BR-020); VERIFIED CLIENT WITH AN ACTIVE RST-CIP ON AN  *
      *   ACCOUNT (CLI-BR-020); PEND/DOC CLIENT WITHOUT A CIP START   *
      *   DATE (CLI-BR-020).                                           *
      * RESTART: RE-RUNNABLE (READ ONLY ON THE MASTERS).               *
      * RULES : CLI-BR-020                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB5200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT CIPX-FILE    ASSIGN TO CIPRAW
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
       FD  CIPX-FILE RECORDING MODE F.
       01  CIPX-REC                     PIC X(300).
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
       COPY CLICCIPX.
       01  WS-CIP-TAB.
           05  WS-CIP-E OCCURS 3000 TIMES.
               10  CT-RST-CIP           PIC X(1).
       01  WS-R                         PIC S9(4) COMP.
       01  WS-SCORE                     PIC 9(3).
       01  WS-DAYS                      PIC S9(7) COMP.
       01  WS-CIP-KNOWN                 PIC X(1).
       01  WS-CNT-VER                   PIC 9(7) VALUE 0.
       01  WS-CNT-PEND                  PIC 9(7) VALUE 0.
       01  WS-CNT-DOC                   PIC 9(7) VALUE 0.
       01  WS-CNT-OVER                  PIC 9(7) VALUE 0.
       01  WS-CNT-REJ                   PIC 9(7) VALUE 0.
       01  WS-DISP-2                    PIC Z(6)9.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB5200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CLT-FILE ACT-FILE
           OPEN OUTPUT CIPX-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CLT NOT = '00' OR WS-FS-ACT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLICLNT/CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 7000-LOAD-ACCOUNTS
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
                   PERFORM 1000-EXTRACT-CLIENT
               END-IF
           END-PERFORM
           MOVE WS-CNT-VER TO WS-DISP-2
           DISPLAY 'CLIB5200 CIP VERIFIED        ' WS-DISP-2
           MOVE WS-CNT-PEND TO WS-DISP-2
           DISPLAY 'CLIB5200 CIP PENDING         ' WS-DISP-2
           MOVE WS-CNT-DOC TO WS-DISP-2
           DISPLAY 'CLIB5200 DOCUMENTARY DUE     ' WS-DISP-2
           MOVE WS-CNT-OVER TO WS-DISP-2
           DISPLAY 'CLIB5200 CIP OVERDUE 30 DAYS ' WS-DISP-2
           MOVE WS-CNT-REJ TO WS-DISP-2
           DISPLAY 'CLIB5200 CIP REJECTED        ' WS-DISP-2
           CLOSE CLT-FILE ACT-FILE CIPX-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-EXTRACT-CLIENT.
           INITIALIZE CLI-CIP-EXTRACT-REC
           MOVE CC-CLIENT-ID       TO CX-CLIENT-ID
           MOVE CC-CLIENT-TYPE     TO CX-CLIENT-TYPE
           MOVE CC-STATUS          TO CX-CLIENT-STATUS
           MOVE CC-LAST-NAME       TO CX-LAST-NAME
           MOVE CC-FIRST-NAME      TO CX-FIRST-NAME
           MOVE CC-ADDR-STATE      TO CX-ADDR-STATE
           MOVE CC-RESIDENCE       TO CX-RESIDENCE
           MOVE CC-CIP-STATUS      TO CX-CIP-STATUS
           IF CC-CIP-SCORE IS NUMERIC
               MOVE CC-CIP-SCORE   TO CX-CIP-SCORE
           END-IF
           MOVE CC-CIP-NAME-MATCH  TO CX-NAME-MATCH
           MOVE CC-CIP-DOB-MATCH   TO CX-DOB-MATCH
           MOVE CC-CIP-ADDR-MATCH  TO CX-ADDR-MATCH
           MOVE CC-CIP-TIN-VALID   TO CX-TIN-VALID
           IF CC-CIP-START-DATE IS NUMERIC
               MOVE CC-CIP-START-DATE TO CX-CIP-START-DATE
           END-IF
           IF CC-CIP-DATE IS NUMERIC
               MOVE CC-CIP-DATE    TO CX-CIP-DATE
           END-IF
           MOVE CC-RISK-RATING     TO CX-RISK-RATING
           MOVE CC-WATCH-STATUS    TO CX-WATCH-STATUS
           MOVE RX-BUS-DATE        TO CX-BUS-DATE
           MOVE RX-RUN-ID          TO CX-RUN-ID
           PERFORM 2000-SCORE
           PERFORM 3000-DEADLINE
           PERFORM 4000-ACCOUNTS
           PERFORM 5000-NOTICE
           WRITE CIPX-REC FROM CLI-CIP-EXTRACT-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-CTL-COUNT.
      *> RULE CLI-BR-020 CIP SCORE = NAME 40 + DOB 30 + ADDRESS 20
      *> + TIN 10 (CLI-EX-3: 40 + 30 + 0 + 10 = 80 VERIFIED)
       2000-SCORE.
           MOVE 0 TO WS-SCORE
           IF CC-CIP-NAME-MATCH = 'Y'
               ADD 40 TO WS-SCORE
           END-IF
           IF CC-CIP-DOB-MATCH = 'Y'
               ADD 30 TO WS-SCORE
           END-IF
           IF CC-CIP-ADDR-MATCH = 'Y'
               ADD 20 TO WS-SCORE
           END-IF
           IF CC-CIP-TIN-VALID = 'Y'
               ADD 10 TO WS-SCORE
           END-IF
           MOVE WS-SCORE TO CX-SCORE-CALC
           IF CX-CIP-SCORE > 0 AND CX-CIP-SCORE NOT = WS-SCORE
               MOVE 'CLI-BR-020'  TO ER-RULE-ID
               MOVE 4             TO ER-SEVERITY
               MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
               MOVE 'CC-CIP-SCORE' TO ER-FIELD-NAME
               MOVE CX-CIP-SCORE  TO ER-FIELD-VALUE
               STRING 'STORED CIP SCORE DIFFERS FROM MATCH FLAGS ('
                      WS-SCORE ')' DELIMITED BY SIZE INTO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
      *> RULE CLI-BR-020 ACCOUNTS RESTRICTED UNTIL VERIFIED, UP TO
      *> 30 CALENDAR DAYS, THEN CLOSED
       3000-DEADLINE.
           MOVE 0 TO CX-DEADLINE CX-DAYS-ELAPSED CX-DAYS-LEFT
           IF CX-CIP-START-DATE > 0
              AND FUNCTION TEST-DATE-YYYYMMDD(CX-CIP-START-DATE) = 0
               MOVE CX-CIP-START-DATE TO WS-DT-IN
               MOVE 30 TO WS-DT-DAYS
               PERFORM 8150-ADD-DAYS
               MOVE WS-DT-OUT TO CX-DEADLINE
               COMPUTE WS-DAYS = FUNCTION INTEGER-OF-DATE(RX-BUS-DATE)
                   - FUNCTION INTEGER-OF-DATE(CX-CIP-START-DATE)
               IF WS-DAYS > 0
                   IF WS-DAYS > 9999
                       MOVE 9999 TO CX-DAYS-ELAPSED
                   ELSE
                       MOVE WS-DAYS TO CX-DAYS-ELAPSED
                   END-IF
               END-IF
               IF RX-BUS-DATE < CX-DEADLINE
                   COMPUTE WS-DAYS =
                       FUNCTION INTEGER-OF-DATE(CX-DEADLINE)
                     - FUNCTION INTEGER-OF-DATE(RX-BUS-DATE)
                   MOVE WS-DAYS TO CX-DAYS-LEFT
               END-IF
           ELSE
               IF CC-CIP-PENDING OR CC-CIP-DOCUMENTARY
                   MOVE 'CLI-BR-020'  TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
                   MOVE 'CC-CIP-START-DATE' TO ER-FIELD-NAME
                   MOVE CX-CIP-START-DATE TO ER-FIELD-VALUE
                   MOVE 'PENDING CIP WITHOUT A VALID START DATE'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-IF.
       4000-ACCOUNTS.
           MOVE SPACES TO CX-BRANCH CX-ADVISOR
           PERFORM VARYING WS-AX FROM 1 BY 1 UNTIL WS-AX > WS-ACT-N
               IF AT-CLIENT(WS-AX) = CC-CLIENT-ID
                   ADD 1 TO CX-ACCT-COUNT
                   IF CX-BRANCH = SPACES
                       MOVE AT-BRANCH(WS-AX)  TO CX-BRANCH
                       MOVE AT-ADVISOR(WS-AX) TO CX-ADVISOR
                   END-IF
                   EVALUATE AT-STATUS(WS-AX)
                       WHEN 'PENDING'
                           ADD 1 TO CX-ACCT-PENDING
                       WHEN 'OPEN'
                       WHEN 'RESTRICTED'
                           ADD 1 TO CX-ACCT-OPEN
                       WHEN 'CLOSING'
                           ADD 1 TO CX-ACCT-CLOSING
                       WHEN 'CLOSED'
                           ADD 1 TO CX-ACCT-CLOSED
                       WHEN OTHER
                           CONTINUE
                   END-EVALUATE
                   IF CT-RST-CIP(WS-AX) = 'Y'
                       ADD 1 TO CX-RST-CIP-COUNT
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE CLI-BR-020 CIP STATUS PEND / DOC / VER / REJ
       5000-NOTICE.
           MOVE 'Y' TO WS-CIP-KNOWN
           EVALUATE TRUE
               WHEN CC-STATUS = 'CLOSED'
                   MOVE 'CLOSED' TO CX-NOTICE
                   MOVE 9 TO CX-NOTICE-PRIO
               WHEN CC-CIP-REJECTED
                   MOVE 'REJECT' TO CX-NOTICE
                   MOVE 1 TO CX-NOTICE-PRIO
                   ADD 1 TO WS-CNT-REJ
               WHEN (CC-CIP-PENDING OR CC-CIP-DOCUMENTARY)
                AND CX-DEADLINE > 0 AND RX-BUS-DATE > CX-DEADLINE
                   MOVE 'OVERDUE' TO CX-NOTICE
                   MOVE 2 TO CX-NOTICE-PRIO
                   ADD 1 TO WS-CNT-OVER
               WHEN CC-CIP-DOCUMENTARY
                   MOVE 'DOCREQ' TO CX-NOTICE
                   MOVE 3 TO CX-NOTICE-PRIO
                   ADD 1 TO WS-CNT-DOC
               WHEN CC-CIP-PENDING
                   MOVE 'PEND' TO CX-NOTICE
                   MOVE 4 TO CX-NOTICE-PRIO
                   ADD 1 TO WS-CNT-PEND
               WHEN CC-CIP-VERIFIED
                   MOVE 'NONE' TO CX-NOTICE
                   MOVE 8 TO CX-NOTICE-PRIO
                   ADD 1 TO WS-CNT-VER
                   IF CX-RST-CIP-COUNT > 0
                       MOVE 'CLI-BR-020'  TO ER-RULE-ID
                       MOVE 4             TO ER-SEVERITY
                       MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
                       MOVE 'AC-RST-CODE' TO ER-FIELD-NAME
                       MOVE CX-RST-CIP-COUNT TO ER-FIELD-VALUE
                       MOVE 'CIP VERIFIED BUT RST-CIP STILL ACTIVE'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
                   END-IF
               WHEN OTHER
                   MOVE 'N' TO WS-CIP-KNOWN
                   MOVE 'UNKNOWN' TO CX-NOTICE
                   MOVE 5 TO CX-NOTICE-PRIO
                   MOVE 'CLI-BR-020'  TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE CC-CLIENT-ID  TO ER-RECORD-KEY
                   MOVE 'CC-CIP-STATUS' TO ER-FIELD-NAME
                   MOVE CC-CIP-STATUS TO ER-FIELD-VALUE
                   MOVE 'UNKNOWN CIP STATUS' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
           END-EVALUATE.
       7000-LOAD-ACCOUNTS.
           MOVE 0 TO WS-ACT-N
           MOVE LOW-VALUES TO ACTF-KEY
           START ACT-FILE KEY IS NOT LESS THAN ACTF-KEY
               INVALID KEY MOVE '10' TO WS-FS-ACT
           END-START
           PERFORM UNTIL WS-FS-ACT = '10'
               READ ACT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE '10' TO WS-FS-ACT
               END-READ
               IF WS-FS-ACT NOT = '10' AND WS-ACT-N < 3000
                   PERFORM 8050-ADD-ACCT-TAB
                   MOVE 'N' TO CT-RST-CIP(WS-ACT-N)
                   PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > 5
                       IF AC-RST-CODE(WS-R) = 'RST-CIP'
                          AND (AC-RST-EXPIRY(WS-R) = 0
                           OR AC-RST-EXPIRY(WS-R) >= RX-BUS-DATE)
                           MOVE 'Y' TO CT-RST-CIP(WS-ACT-N)
                       END-IF
                   END-PERFORM
               END-IF
           END-PERFORM
           MOVE '00' TO WS-FS-ACT.
       COPY CLIPCOMN.
       COPY WCPSTD.
