      *================================================================*
      * REFB2300 - STALE PRICE DETECTION                               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFPRCL STEP RP060. FOR EACH SECURITY PRICED TODAY        *
      * (QUOTED OR CARRIED FORWARD) COUNTS THE CONSECUTIVE BUSINESS    *
      * DAYS THE PRICE HAS NOT MOVED, FROM THE PRIOR BUSINESS DAY'S    *
      * PRICEDLY RECORD: SAME PRICE -> PRIOR COUNT + 1, ELSE 0.        *
      * ON AN ACTIVELY TRADED SECURITY (SM-ADV-20D > 0):               *
      *   >= 5 BD  ST STALE                                            *
      *   >= 10 BD FV PRT MARKS THE HOLDING FOR FAIR-VALUE REVIEW      *
      * THE FLAG IS KEPT ON THE DAY RECORD AND ON THE MASTER (UNLESS   *
      * THE PRICE IS PENDING REVIEW, WHICH TAKES PRECEDENCE).          *
      * I-O: REFSEC, PRICEDLY   EXTEND: PRCEXCP                        *
      * RULES : REF-BR-023                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB2300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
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
       01  WS-PRIOR-PRICE               PIC S9(9)V9(6) COMP-3.
       01  WS-PRIOR-DAYS                PIC 9(3).
       01  WS-FOUND                     PIC X(1).
       01  WS-ST-CNT                    PIC 9(7) VALUE 0.
       01  WS-FV-CNT                    PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCPRIC.
       COPY REFCPEXC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFB2300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O SEC-FILE PRC-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE EXC-FILE
           IF WS-FS-SM NOT = '00' OR WS-FS-PR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON REFSEC OR PRICEDLY'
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
           DISPLAY 'REFB2300 STALE ' WS-ST-CNT ' FAIR-VALUE REVIEW '
                   WS-FV-CNT
           CLOSE SEC-FILE PRC-FILE EXC-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-SECURITY.
      *    PRIOR BUSINESS DAY FIRST, THEN TODAY
           MOVE 'N' TO WS-FOUND
           MOVE SM-SECURITY-ID TO PRF-KEY(1:12)
           MOVE RX-PRIOR-DATE  TO PRF-KEY(13:8)
           READ PRC-FILE INTO REF-PRICE-REC
               NOT INVALID KEY
                   MOVE 'Y' TO WS-FOUND
                   MOVE PR-PRICE TO WS-PRIOR-PRICE
                   MOVE PR-UNCHANGED-DAYS TO WS-PRIOR-DAYS
           END-READ
           MOVE RX-BUS-DATE TO PRF-KEY(13:8)
           READ PRC-FILE INTO REF-PRICE-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           ADD 1 TO WS-READ-CNT
      *> RULE REF-BR-023 CONSECUTIVE UNCHANGED BUSINESS DAYS
           IF WS-FOUND = 'Y' AND PR-PRICE = WS-PRIOR-PRICE
               COMPUTE PR-UNCHANGED-DAYS = WS-PRIOR-DAYS + 1
           ELSE
               MOVE 0 TO PR-UNCHANGED-DAYS
           END-IF
           MOVE SPACES TO PR-STALE-FLAG
           IF SM-ADV-20D > 0
               EVALUATE TRUE
                   WHEN PR-UNCHANGED-DAYS >= 10
                       MOVE 'FV' TO PR-STALE-FLAG
                       ADD 1 TO WS-FV-CNT
                   WHEN PR-UNCHANGED-DAYS >= 5
                       MOVE 'ST' TO PR-STALE-FLAG
                       ADD 1 TO WS-ST-CNT
               END-EVALUATE
           END-IF
           MOVE REF-PRICE-REC TO PRF-REC
           REWRITE PRF-REC
           MOVE PR-UNCHANGED-DAYS TO SM-STALE-DAYS
           IF SM-PRICE-STATUS NOT = 'PR'
               IF PR-STALE-FLAG NOT = SPACES
                   MOVE PR-STALE-FLAG TO SM-PRICE-STATUS
               ELSE
                   MOVE 'OK' TO SM-PRICE-STATUS
               END-IF
           END-IF
           MOVE REF-SECMAST-REC TO SMF-REC
           REWRITE SMF-REC
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT
           IF PR-STALE-FLAG NOT = SPACES
               INITIALIZE REF-PRICE-EXCP
               MOVE PR-SECURITY-ID TO PX-SECURITY-ID
               MOVE RX-BUS-DATE    TO PX-PRICE-DATE
               MOVE 'REF-BR-023'   TO PX-RULE-ID
               MOVE 4              TO PX-SEVERITY
               MOVE PR-PRICE       TO PX-PRICE PX-PREV-PRICE
               MOVE RX-RUN-ID      TO PX-RUN-ID
               MOVE SPACES         TO PX-MESSAGE
               IF PR-STALE-FLAG = 'FV'
                   STRING 'PRICE UNCHANGED ' PR-UNCHANGED-DAYS
                          ' BD - FAIR VALUE REVIEW'
                          DELIMITED BY SIZE INTO PX-MESSAGE
               ELSE
                   STRING 'PRICE UNCHANGED ' PR-UNCHANGED-DAYS
                          ' BD - STALE'
                          DELIMITED BY SIZE INTO PX-MESSAGE
               END-IF
               WRITE EXC-REC FROM REF-PRICE-EXCP
               DISPLAY 'REFB2300 ' PR-SECURITY-ID ' ' PX-MESSAGE
           END-IF.
       COPY WCPSTD.
