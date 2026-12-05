      *================================================================*
      * REFB2400 - PRICE HIERARCHY AND CARRY FORWARD                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFPRCL STEP RP040. MERGES THE SORTED VALIDATED QUOTES    *
      * (SECURITY, RANK) WITH THE SECURITY MASTER IN KEY ORDER AND     *
      * WRITES ONE WCx.REF.PRICEDLY.KSDS RECORD PER PRICEABLE SECURITY *
      * FOR THE BUSINESS DATE:                                         *
      *  - QUOTED: THE LOWEST RANK WINS (REF-BR-020); THE RUNNER-UP    *
      *    FROM ANOTHER SOURCE IS KEPT AS PR-ALT FOR REF-BR-022        *
      *  - NOT QUOTED: THE PRIOR CLOSE IS CARRIED FORWARD (TYPE CF,    *
      *    LEVEL 4 FOR EQUITIES). BONDS WITHOUT A QUOTE NEED A MATRIX  *
      *    PRICE (REF-BR-026) AND FUNDS WITHOUT A NAV ARE EXCEPTIONS.  *
      * PR-PREV-PRICE IS THE LAST APPROVED PRICE ON THE MASTER.        *
      * RESTART: RE-RUNNABLE, AN EXISTING DAY RECORD IS REPLACED.      *
      * READ: PRICESRT, REFSEC   I-O: PRICEDLY   EXTEND: PRCEXCP        *
      * RULES : REF-BR-020, REF-BR-026                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB2400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SRT-FILE     ASSIGN TO PRICESRT
               ORGANIZATION IS SEQUENTIAL.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT PRC-FILE     ASSIGN TO PRICEDLY
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT OPTIONAL EXC-FILE ASSIGN TO PRCEXCP
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  SRT-FILE RECORDING MODE F.
       01  SRT-REC                      PIC X(200).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  PRC-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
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
       01  WS-SRT-EOF                   PIC X(1) VALUE 'N'.
       01  WS-CF-CNT                    PIC 9(7) VALUE 0.
       01  WS-Q-CNT                     PIC 9(7) VALUE 0.
       01  WS-ED-PRICE                  PIC -(8)9.9(6).
      *    PR-PREV-PRICE SITS AT OFFSET 42 (KEY 20, SOURCE 4, RANK 1,
      *    TYPE 6, PRICE 8, STATUS 2) - SEE REFCPRIC
       01  WS-OLD-PRICE-REC.
           05  FILLER                   PIC X(41).
           05  WS-OLD-PREV              PIC S9(9)V9(6) COMP-3.
           05  FILLER                   PIC X(151).
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCPRIN.
       COPY REFCPRIC.
       COPY REFCPEXC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFB2400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT SRT-FILE SEC-FILE
           OPEN I-O PRC-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE EXC-FILE
           IF WS-FS-SM NOT = '00' OR WS-FS-PR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON REFSEC OR PRICEDLY'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1100-READ-QUOTE
           PERFORM UNTIL WS-EOF = 'Y'
               READ SEC-FILE INTO REF-SECMAST-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-ONE-SECURITY
               END-IF
           END-PERFORM
           DISPLAY 'REFB2400 QUOTED ' WS-Q-CNT ' CARRIED FORWARD '
                   WS-CF-CNT
           CLOSE SRT-FILE SEC-FILE PRC-FILE EXC-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1100-READ-QUOTE.
           READ SRT-FILE INTO REF-PRICEIN-REC
               AT END
                   MOVE 'Y' TO WS-SRT-EOF
                   MOVE HIGH-VALUES TO PI-SECURITY-ID
           END-READ.
       2000-ONE-SECURITY.
      *    QUOTES FOR SECURITIES THAT LEFT THE MASTER CANNOT OCCUR
      *    (REFB2100 CHECKED THEM) - SKIP DEFENSIVELY
           PERFORM UNTIL PI-SECURITY-ID NOT < SM-SECURITY-ID
               PERFORM 1100-READ-QUOTE
           END-PERFORM
           INITIALIZE REF-PRICE-REC
           MOVE SM-SECURITY-ID TO PR-SECURITY-ID
           MOVE RX-BUS-DATE    TO PR-PRICE-DATE
           MOVE SM-LAST-PRICE  TO PR-PREV-PRICE PR-PREV-ADJ
           MOVE RX-RUN-ID      TO PR-RUN-ID
           MOVE 'N'            TO PR-XSRC-FLAG
           IF PI-SECURITY-ID = SM-SECURITY-ID
               PERFORM 3000-WINNER
           ELSE
               IF SM-STATUS NOT = 'ACTIVE' AND NOT = 'HALTED'
                  OR SM-LAST-PRICE NOT > 0
                   EXIT PARAGRAPH
               END-IF
               PERFORM 4000-CARRY-FORWARD
           END-IF
      *    RERUN: KEEP THE PRE-UPDATE MASTER PRICE CAPTURED FIRST TIME
           MOVE PR-KEY TO PRF-KEY
           READ PRC-FILE
               INVALID KEY MOVE '23' TO WS-FS-PR
               NOT INVALID KEY MOVE '00' TO WS-FS-PR
           END-READ
           IF WS-FS-PR = '00'
               MOVE PRF-REC TO WS-OLD-PRICE-REC
               MOVE WS-OLD-PREV TO PR-PREV-PRICE PR-PREV-ADJ
               MOVE REF-PRICE-REC TO PRF-REC
               REWRITE PRF-REC
           ELSE
               MOVE REF-PRICE-REC TO PRF-REC
               WRITE PRF-REC
           END-IF
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT
           ADD PR-PRICE TO WS-CTL-AMOUNT.
      *> RULE REF-BR-020 FIRST QUOTE IN RANK ORDER IS THE WINNER
       3000-WINNER.
           ADD 1 TO WS-Q-CNT
           MOVE PI-SOURCE      TO PR-SOURCE
           MOVE PI-SOURCE-RANK TO PR-SOURCE-RANK
           MOVE PI-PRICE       TO PR-PRICE
           MOVE PI-VOLUME      TO PR-VOLUME
           MOVE 'LD'           TO PR-STATUS
           EVALUATE PI-SOURCE
               WHEN 'XCLS' MOVE 'CLOSE'  TO PR-PRICE-TYPE
               WHEN 'CONS' MOVE 'LAST'   TO PR-PRICE-TYPE
               WHEN 'MIDQ' MOVE 'MID'    TO PR-PRICE-TYPE
               WHEN 'EVLA' MOVE 'EVAL'   TO PR-PRICE-TYPE
               WHEN 'EVLB' MOVE 'EVAL'   TO PR-PRICE-TYPE
               WHEN 'LTRD' MOVE 'TRADE'  TO PR-PRICE-TYPE
               WHEN 'NAVP' MOVE 'NAV'    TO PR-PRICE-TYPE
               WHEN OTHER  MOVE 'MANUAL' TO PR-PRICE-TYPE
           END-EVALUATE
           PERFORM 1100-READ-QUOTE
      *    THE RUNNER-UP FROM A DIFFERENT SOURCE FEEDS REF-BR-022
           IF PI-SECURITY-ID = SM-SECURITY-ID AND
              PI-SOURCE NOT = PR-SOURCE AND PR-SOURCE NOT = 'MANL'
               MOVE PI-SOURCE TO PR-ALT-SOURCE
               MOVE PI-PRICE  TO PR-ALT-PRICE
           END-IF
           PERFORM UNTIL PI-SECURITY-ID NOT = SM-SECURITY-ID
               PERFORM 1100-READ-QUOTE
           END-PERFORM
           MOVE PR-PRICE TO WS-ED-PRICE
           DISPLAY 'REFB2400 ' PR-SECURITY-ID ' ' PR-SOURCE ' '
                   WS-ED-PRICE.
      *> RULE REF-BR-020 LEVEL 4 - PRIOR CLOSE CARRIED FORWARD
       4000-CARRY-FORWARD.
           ADD 1 TO WS-CF-CNT
           MOVE 'PRIR'          TO PR-SOURCE
           MOVE 4               TO PR-SOURCE-RANK
           MOVE 'CF'            TO PR-PRICE-TYPE PR-STATUS
           MOVE SM-LAST-PRICE   TO PR-PRICE
           IF SM-IS-DEBT OR SM-MUTUAL-FUND
               INITIALIZE REF-PRICE-EXCP
               MOVE SM-SECURITY-ID TO PX-SECURITY-ID
               MOVE RX-BUS-DATE    TO PX-PRICE-DATE
               MOVE 4              TO PX-SEVERITY
               MOVE SM-LAST-PRICE  TO PX-PRICE PX-PREV-PRICE
               MOVE RX-RUN-ID      TO PX-RUN-ID
               IF SM-IS-DEBT
      *> RULE REF-BR-026 BOND WITHOUT A QUOTE NEEDS A MATRIX PRICE
                   MOVE 'REF-BR-026' TO PX-RULE-ID
                   MOVE 'NO BOND QUOTE - MATRIX PRICE DUE, PRIOR USED'
                     TO PX-MESSAGE
               ELSE
                   MOVE 'REF-BR-020' TO PX-RULE-ID
                   MOVE 'NO NAV RECEIVED - PRIOR NAV CARRIED FORWARD'
                     TO PX-MESSAGE
               END-IF
               WRITE EXC-REC FROM REF-PRICE-EXCP
           END-IF.
       COPY WCPSTD.
