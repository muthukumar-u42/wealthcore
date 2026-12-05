      *================================================================*
      * REFB2200 - PRICE TOLERANCE AND CROSS-SOURCE VALIDATION         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFPRCL STEP RP050. FOR EVERY SECURITY WITH A LOADED      *
      * PRICE TODAY (PR-STATUS LD) COMPARES THE PRICE WITH THE LAST    *
      * APPROVED PRICE, ADJUSTED FOR A SPLIT GOING EX TODAY (CACAL):   *
      *   CHANGE% = (P - PREV-ADJ) / PREV-ADJ X 100                    *
      *   LIMITS  : RISK CLASS 1-2 10% EQUITY / 3% BOND, CLASS 3       *
      *             15% / 5%, CLASS 4-5 25% / 8%                       *
      * A BREACH LEAVES THE PRICE PENDING REVIEW (PR): THE MASTER KEEPS*
      * THE PRIOR PRICE FOR VALUATION UNTIL THE ANALYST AND SUPERVISOR *
      * APPROVE (A MANL QUOTE). ACCEPTED PRICES BECOME SM-LAST-PRICE.  *
      * A RUNNER-UP SOURCE TOO FAR FROM THE WINNER IS AN EXCEPTION BUT *
      * THE WINNER STANDS (REF-BR-022).                                *
      * RESTART: RE-RUNNABLE - THE COMPARISON USES PR-PREV-PRICE, THE  *
      * MASTER PRICE CAPTURED BY REFB2400 BEFORE TODAY'S UPDATE.       *
      * I-O: REFSEC, PRICEDLY  READ: CACAL  EXTEND: PRCEXCP             *
      * ALSO KEEPS SM-ADV-20D (ROLLING 20-DAY VOLUME) FOR REF-BR-023.   *
      * RULES : REF-BR-021, REF-BR-022, REF-BR-023, REF-BR-024          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB2200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT PRC-FILE     ASSIGN TO PRICEDLY
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT CAC-FILE     ASSIGN TO CACAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CCF-KEY FILE STATUS IS WS-FS-CC.
           SELECT OPTIONAL EXC-FILE ASSIGN TO PRCEXCP
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  PRC-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  CAC-FILE.
       01  CCF-REC.
           05  CCF-KEY                  PIC X(24).
           05  FILLER                   PIC X(126).
       FD  EXC-FILE RECORDING MODE F.
       01  EXC-REC                      PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-SM                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-CC                     PIC X(2).
       01  WS-LIMIT                     PIC S9(3)V99 COMP-3.
       01  WS-ABS-CHG                   PIC S9(5)V9(4) COMP-3.
       01  WS-XDIFF                     PIC S9(9)V9(6) COMP-3.
       01  WS-XPCT                      PIC S9(5)V9(4) COMP-3.
       01  WS-OK-CNT                    PIC 9(7) VALUE 0.
       01  WS-PR-CNT                    PIC 9(7) VALUE 0.
       01  WS-ED-LIM                    PIC Z9.
       01  WS-ED-PCT                    PIC -(4)9.9(4).
       01  WS-ED-PRICE                  PIC -(8)9.9(6).
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCPRIC.
       COPY REFCCACL.
       COPY REFCPEXC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFB2200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O SEC-FILE PRC-FILE
           OPEN INPUT CAC-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE EXC-FILE
           IF WS-FS-SM NOT = '00' OR WS-FS-PR NOT = '00'
              OR WS-FS-CC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON REFSEC, PRICEDLY OR CACAL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL WS-EOF = 'Y'
               READ SEC-FILE INTO REF-SECMAST-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   PERFORM 2000-ONE-SECURITY
               END-IF
           END-PERFORM
           DISPLAY 'REFB2200 ACCEPTED ' WS-OK-CNT ' PENDING REVIEW '
                   WS-PR-CNT
           CLOSE SEC-FILE PRC-FILE CAC-FILE EXC-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-SECURITY.
           MOVE SM-SECURITY-ID TO PRF-KEY(1:12)
           MOVE RX-BUS-DATE    TO PRF-KEY(13:8)
           READ PRC-FILE INTO REF-PRICE-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF PR-STATUS = 'CF' OR PR-STATUS = 'RJ'
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-READ-CNT
      *    20-DAY AVERAGE VOLUME (REF-BR-023 "ACTIVELY TRADED") AS A
      *    ROLLING 19/20 + 1/20 AVERAGE OF THE QUOTED VOLUME
           IF PR-VOLUME > 0
               COMPUTE SM-ADV-20D = (SM-ADV-20D * 19 + PR-VOLUME) / 20
           END-IF
           MOVE PR-PREV-PRICE TO PR-PREV-ADJ
           MOVE 0 TO PR-SPLIT-NEW PR-SPLIT-OLD PR-CHANGE-PCT
           MOVE 'N' TO PR-XSRC-FLAG
           PERFORM 3000-SPLIT-ADJUST
           PERFORM 4000-TOLERANCE
           PERFORM 5000-CROSS-SOURCE
           MOVE REF-PRICE-REC TO PRF-REC
           REWRITE PRF-REC
           IF PR-STATUS = 'OK'
               MOVE PR-PREV-ADJ   TO SM-PREV-PRICE
               MOVE PR-PRICE      TO SM-LAST-PRICE
               MOVE RX-BUS-DATE   TO SM-PRICE-DATE
               MOVE 'OK'          TO SM-PRICE-STATUS
               ADD 1 TO WS-OK-CNT WS-CTL-COUNT
               ADD PR-PRICE TO WS-CTL-AMOUNT
           ELSE
               MOVE 'PR'          TO SM-PRICE-STATUS
               ADD 1 TO WS-PR-CNT
           END-IF
           MOVE REF-SECMAST-REC TO SMF-REC
           REWRITE SMF-REC
           ADD 1 TO WS-WRITE-CNT
           MOVE PR-CHANGE-PCT TO WS-ED-PCT
           MOVE PR-PRICE TO WS-ED-PRICE
           DISPLAY 'REFB2200 ' PR-SECURITY-ID ' ' WS-ED-PRICE
                   ' CHG% ' WS-ED-PCT ' ' PR-STATUS.
      *> RULE REF-BR-024 SPLIT EX-DATE: PREV-ADJ = PREV X OLD / NEW
       3000-SPLIT-ADJUST.
           MOVE SM-SECURITY-ID TO CC-SECURITY-ID
           MOVE RX-BUS-DATE    TO CC-EX-DATE
           MOVE 'SPLT'         TO CC-EVENT-TYPE
           PERFORM 3100-READ-EVENT
           IF WS-FS-CC NOT = '00'
               MOVE 'RSPL' TO CC-EVENT-TYPE
               PERFORM 3100-READ-EVENT
           END-IF
           IF WS-FS-CC = '00' AND NOT CC-CANCELLED
              AND CC-RATIO-NEW > 0 AND CC-RATIO-OLD > 0
               MOVE CC-RATIO-NEW TO PR-SPLIT-NEW
               MOVE CC-RATIO-OLD TO PR-SPLIT-OLD
               COMPUTE PR-PREV-ADJ ROUNDED =
                   PR-PREV-PRICE * CC-RATIO-OLD / CC-RATIO-NEW
           END-IF.
       3100-READ-EVENT.
           MOVE CC-KEY TO CCF-KEY
           READ CAC-FILE INTO REF-CACAL-REC
               INVALID KEY MOVE '23' TO WS-FS-CC
           END-READ.
      *> RULE REF-BR-021 DAY-OVER-DAY TOLERANCE BY RISK CLASS
       4000-TOLERANCE.
           MOVE 'OK' TO PR-STATUS
      *    A FIRST PRICE OR A CHECKER-APPROVED MANUAL PRICE IS ACCEPTED
           IF PR-PREV-ADJ NOT > 0 OR PR-SOURCE = 'MANL'
               EXIT PARAGRAPH
           END-IF
           COMPUTE PR-CHANGE-PCT ROUNDED =
               (PR-PRICE - PR-PREV-ADJ) / PR-PREV-ADJ * 100
           EVALUATE TRUE ALSO SM-RISK-CLASS
               WHEN SM-IS-DEBT ALSO 1 THRU 2  MOVE 3  TO WS-LIMIT
               WHEN SM-IS-DEBT ALSO 3         MOVE 5  TO WS-LIMIT
               WHEN SM-IS-DEBT ALSO ANY       MOVE 8  TO WS-LIMIT
               WHEN ANY        ALSO 1 THRU 2  MOVE 10 TO WS-LIMIT
               WHEN ANY        ALSO 3         MOVE 15 TO WS-LIMIT
               WHEN OTHER                     MOVE 25 TO WS-LIMIT
           END-EVALUATE
           MOVE WS-LIMIT TO PR-TOLERANCE-PCT
           MOVE FUNCTION ABS(PR-CHANGE-PCT) TO WS-ABS-CHG
           IF WS-ABS-CHG > WS-LIMIT
               MOVE 'PR' TO PR-STATUS
               INITIALIZE REF-PRICE-EXCP
               MOVE 'REF-BR-021'  TO PX-RULE-ID
               MOVE SPACES        TO PX-MESSAGE
               MOVE WS-LIMIT      TO WS-ED-LIM
               STRING 'DAY-OVER-DAY CHANGE BEYOND +/-' WS-ED-LIM
                      '% - PENDING REVIEW, PRIOR PRICE IN USE'
                      DELIMITED BY SIZE INTO PX-MESSAGE
               PERFORM 8000-EXCEPTION
           END-IF.
      *> RULE REF-BR-022 CROSS-SOURCE: > 1.0% EQUITY, > 0.5 PT BONDS
       5000-CROSS-SOURCE.
           IF PR-ALT-SOURCE = SPACES OR PR-ALT-PRICE NOT > 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-XDIFF = FUNCTION ABS(PR-PRICE - PR-ALT-PRICE)
           IF SM-IS-DEBT
               IF WS-XDIFF > 0.5
                   MOVE 'Y' TO PR-XSRC-FLAG
               END-IF
           ELSE
               COMPUTE WS-XPCT ROUNDED = WS-XDIFF / PR-PRICE * 100
               IF WS-XPCT > 1.0
                   MOVE 'Y' TO PR-XSRC-FLAG
               END-IF
           END-IF
           IF PR-XSRC-FLAG = 'Y'
               INITIALIZE REF-PRICE-EXCP
               MOVE 'REF-BR-022'  TO PX-RULE-ID
               MOVE SPACES        TO PX-MESSAGE
               STRING 'SOURCES ' PR-SOURCE '/' PR-ALT-SOURCE
                      ' DISAGREE BEYOND TOLERANCE - WINNER USED'
                      DELIMITED BY SIZE INTO PX-MESSAGE
               PERFORM 8000-EXCEPTION
           END-IF.
       8000-EXCEPTION.
           MOVE PR-SECURITY-ID TO PX-SECURITY-ID
           MOVE RX-BUS-DATE    TO PX-PRICE-DATE
           MOVE 4              TO PX-SEVERITY
           MOVE PR-PRICE       TO PX-PRICE
           MOVE PR-PREV-ADJ    TO PX-PREV-PRICE
           MOVE PR-CHANGE-PCT  TO PX-CHANGE-PCT
           MOVE PR-ALT-PRICE   TO PX-ALT-PRICE
           MOVE RX-RUN-ID      TO PX-RUN-ID
           WRITE EXC-REC FROM REF-PRICE-EXCP
           DISPLAY 'REFB2200 EXCEPTION ' PX-RULE-ID ' '
                   PR-SECURITY-ID ' ' PX-MESSAGE.
       COPY WCPSTD.
