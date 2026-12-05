      *================================================================*
      * CLIB2200 - WATCH-LIST (OFAC-LIKE) SCREENING                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIKYCS STEP CK020. RE-SCREENS EVERY CLIENT AGAINST THE   *
      * SYNTHETIC WATCH LIST (WCx.CLI.WATCHLST.KSDS, ACTIVE ENTRIES):   *
      *   HIT = JARO-WINKLER >= 0.9200 ON THE NORMALISED NAME, OR THE  *
      *         SAME NAME TOKEN SET AND THE SAME DATE OF BIRTH          *
      *         (CLIU2210)                                              *
      * A NEW HIT SETS THE CLIENT TO AML REVIEW (RV), MIRRORS IT ON    *
      * THE ACCOUNTS AND RAISES A WATCH ALERT FOR THE SURVEILLANCE     *
      * DASHBOARD. BLOCKED CLIENTS (BL) ARE SKIPPED; A FALSE POSITIVE  *
      * (FP) IS NOT RE-ALERTED FOR THE SAME ENTRY. THE COMPLIANCE      *
      * DECISION ARRIVES AS CLIMAINT 'AD' (CLIB1100).                   *
      * RESTART: RE-RUNNABLE (AN OPEN RV ON THE SAME ENTRY IS KEPT).   *
      * RULES : CLI-BR-021                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB2200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT WL-FILE      ASSIGN TO WATCHLST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS WLF-KEY FILE STATUS IS WS-FS-WL.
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
       FD  WL-FILE.
       01  WLF-REC.
           05  WLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(140).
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
       COPY CLICWTCH.
       COPY CLICVDLK.
       01  WS-FS-WL                     PIC X(2).
       01  WS-WL-TAB.
           05  WS-WL-N                  PIC S9(4) COMP VALUE 0.
           05  WS-WL-E OCCURS 1000 TIMES.
               10  WT-ENTRY-ID          PIC X(10).
               10  WT-NAME              PIC X(60).
               10  WT-DOB               PIC 9(8).
               10  WT-PROGRAM           PIC X(10).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-BEST                      PIC S9(4) COMP.
       01  WS-BEST-SCORE                PIC 9V9(4).
       01  WS-HIT                       PIC X(1).
       01  WS-THRESHOLD                 PIC 9V9(4) VALUE 0.9200.
       01  WS-CLIENT-NAME               PIC X(60).
       01  WS-ED-SCORE                  PIC 9.9999.
       01  WS-CNT-HITS                  PIC 9(5) VALUE 0.
       01  WS-CNT-SCREENED              PIC 9(5) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB2200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O CLT-FILE ACT-FILE
           OPEN INPUT WL-FILE
           OPEN OUTPUT ALERT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CLT NOT = '00' OR WS-FS-ACT NOT = '00'
              OR WS-FS-WL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLICLNT/CLIACCT/WATCHLST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-LOAD-WATCHLIST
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
                   IF NOT CC-WATCH-BLOCKED AND CC-STATUS NOT = 'CLOSED'
                       PERFORM 2000-SCREEN
                   END-IF
               END-IF
           END-PERFORM
           MOVE WS-WL-N TO WS-DISP-CNT
           DISPLAY 'CLIB2200 WATCH-LIST ENTRIES ' WS-DISP-CNT
           DISPLAY 'CLIB2200 CLIENTS SCREENED   ' WS-CNT-SCREENED
                   '  NEW HITS ' WS-CNT-HITS
           CLOSE CLT-FILE ACT-FILE WL-FILE ALERT-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LOAD-WATCHLIST.
           PERFORM UNTIL WS-FS-WL NOT = '00'
               READ WL-FILE INTO CLI-WATCH-REC
                   AT END MOVE '10' TO WS-FS-WL
               END-READ
               IF WS-FS-WL = '00' AND WL-STATUS = 'A'
                  AND WS-WL-N < 1000
                   ADD 1 TO WS-WL-N
                   MOVE WL-ENTRY-ID  TO WT-ENTRY-ID(WS-WL-N)
                   MOVE WL-FULL-NAME TO WT-NAME(WS-WL-N)
                   MOVE WL-DOB       TO WT-DOB(WS-WL-N)
                   MOVE WL-PROGRAM   TO WT-PROGRAM(WS-WL-N)
               END-IF
           END-PERFORM.
      *> RULE CLI-BR-021 JW >= 0.92 OR TOKEN SET + DOB -> AML REVIEW
       2000-SCREEN.
           ADD 1 TO WS-CNT-SCREENED
           MOVE SPACES TO WS-CLIENT-NAME
           STRING CC-FIRST-NAME DELIMITED BY '  '
                  ' '           DELIMITED BY SIZE
                  CC-LAST-NAME  DELIMITED BY '  '
               INTO WS-CLIENT-NAME
           MOVE 0 TO WS-BEST WS-BEST-SCORE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-WL-N
               MOVE WS-CLIENT-NAME TO JW-NAME-1
               MOVE WT-NAME(WS-I)  TO JW-NAME-2
               CALL 'CLIU2210' USING CLI-VD-PARMS CLI-JW-PARMS
               MOVE 'N' TO WS-HIT
               IF JW-SCORE >= WS-THRESHOLD
                   MOVE 'Y' TO WS-HIT
               END-IF
               IF JW-TOKENS-EQUAL = 'Y' AND CC-DOB = WT-DOB(WS-I)
                   MOVE 'Y' TO WS-HIT
               END-IF
               IF WS-HIT = 'Y' AND
                  (WS-BEST = 0 OR JW-SCORE > WS-BEST-SCORE)
                   MOVE WS-I TO WS-BEST
                   MOVE JW-SCORE TO WS-BEST-SCORE
               END-IF
           END-PERFORM
           IF WS-BEST = 0
               EXIT PARAGRAPH
           END-IF
           IF (CC-WATCH-FALSE-POS OR CC-WATCH-REVIEW) AND
              CC-WATCH-ENTRY-ID = WT-ENTRY-ID(WS-BEST)
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-CNT-HITS
           MOVE 'RV' TO CC-WATCH-STATUS
           MOVE WT-ENTRY-ID(WS-BEST) TO CC-WATCH-ENTRY-ID
           MOVE WS-BEST-SCORE TO CC-WATCH-SCORE
           MOVE RX-BUS-DATE TO CC-LAST-MAINT-DATE
           MOVE CLI-CLIENT-REC TO CLTF-REC
           REWRITE CLTF-REC
           ADD 1 TO WS-CTL-COUNT
           MOVE 'SYNC' TO WS-ACT-OP
           PERFORM 8500-CLIENT-ACCOUNTS
           MOVE WS-BEST-SCORE TO WS-ED-SCORE
           DISPLAY 'CLIB2200 HIT ' CC-CLIENT-ID ' ENTRY '
                   WT-ENTRY-ID(WS-BEST) ' JW ' WS-ED-SCORE ' '
                   WT-PROGRAM(WS-BEST) ' AML RV'
           MOVE 'WATCH' TO AL-ALERT-TYPE
           MOVE 'CLI-BR-021' TO AL-RULE-ID
           MOVE WS-BEST-SCORE TO AL-SCORE
           MOVE RX-BUS-DATE TO AL-DUE-DATE
           STRING 'WATCH-LIST HIT ' WT-ENTRY-ID(WS-BEST) ' '
                  WT-NAME(WS-BEST)
               DELIMITED BY '  ' INTO AL-DETAIL
           PERFORM 8600-WRITE-ALERT
           DISPLAY 'WC.EVT.CLI.WATCH.HIT ' CC-CLIENT-ID ' '
                   WT-ENTRY-ID(WS-BEST).
       COPY CLIPCOMN.
       COPY CLIPALRT.
       COPY WCPSTD.
