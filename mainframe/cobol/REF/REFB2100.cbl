      *================================================================*
      * REFB2100 - EOD PRICE LOAD AND FIELD VALIDATION                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFPRCL STEP RP020 (18:30 ET). READS THE PRICE FILE LANDED*
      * BY THE MARKET DATA GATEWAY (WCFILHDR FRAMED), CHECKS EACH QUOTE*
      * AND WRITES THE ACCEPTED ONES, STAMPED WITH THEIR HIERARCHY RANK*
      * FOR THE ASSET CLASS, TO PRICEVAL. RP030 SORTS PRICEVAL         *
      * (REFSPRCV) AND REFB2400 PICKS THE WINNER PER SECURITY.         *
      * REJECTED QUOTES ARE SEVERITY 4 AND ALSO GO TO THE PRICE        *
      * EXCEPTION WORKLIST (RF05).                                     *
      * HIERARCHY (REF-BR-020)                                         *
      *   EQ/ET : 1 XCLS OFFICIAL CLOSE  2 CONS CONSOLIDATED LAST      *
      *           3 MIDQ BID/ASK MID     (4 = CARRY FORWARD, REFB2400) *
      *   CB/TS : 1 EVLA  2 EVLB  3 LTRD LAST TRADE <= 5 BD OLD        *
      *   MF    : 1 NAVP NAV ONLY                                      *
      *   ANY   : 0 MANL CHECKER-APPROVED MANUAL OVERRIDE (REF-BR-021) *
      * READ: PRICEIN, REFSEC, REFCAL   OUT: PRICEVAL, PRCEXCP          *
      * RULES : REF-BR-020, REF-BR-021, REF-BR-025, WC-TRC-001          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PRCIN-FILE   ASSIGN TO PRICEIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT VAL-FILE     ASSIGN TO PRICEVAL
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL EXC-FILE ASSIGN TO PRCEXCP
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PRCIN-FILE RECORDING MODE F.
       01  PRCIN-REC                    PIC X(200).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  VAL-FILE RECORDING MODE F.
       01  VAL-REC                      PIC X(200).
       FD  EXC-FILE RECORDING MODE F.
       01  EXC-REC                      PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-SM                     PIC X(2).
       01  WS-OK                        PIC X(1).
           88  QUOTE-OK                     VALUE 'Y'.
       01  WS-RULE                      PIC X(12).
       01  WS-MSG                       PIC X(60).
       01  WS-LTRD-FLOOR                PIC 9(8).
       01  WS-MIN-PRICE                 PIC S9(9)V9(6) COMP-3.
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCPRIN.
       COPY REFCPEXC.
       COPY WCCALLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PRCIN-FILE SEC-FILE
           OPEN OUTPUT VAL-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE EXC-FILE
           IF WS-FS-SM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON REFSEC' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
      *    LAST-TRADE QUOTES OLDER THAN 5 BUSINESS DAYS ARE NOT USED
           MOVE 'ADD '      TO CL-FUNCTION
           MOVE 'SIFMA'     TO CL-CALENDAR-ID
           MOVE RX-BUS-DATE TO CL-DATE-IN
           MOVE -5          TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-DATE-OUT TO WS-LTRD-FLOOR
           PERFORM 1100-READ-HEADER
           PERFORM 1200-READ-NEXT
           PERFORM UNTIL WS-EOF = 'Y'
               PERFORM 2000-ONE-QUOTE
               PERFORM 1200-READ-NEXT
           END-PERFORM
           CLOSE PRCIN-FILE SEC-FILE VAL-FILE EXC-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE WC-TRC-001 PRICE FILE MUST CARRY A VALID HEADER/TRAILER
       1100-READ-HEADER.
           READ PRCIN-FILE
               AT END MOVE 'Y' TO WS-EOF
           END-READ
           MOVE PRCIN-REC(1:160) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'PRICEIN'   TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-NEXT.
           READ PRCIN-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'PRICEIN ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF PRCIN-REC(1:2) = 'TL'
               MOVE PRCIN-REC(1:160) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-EOF
           ELSE
               MOVE PRCIN-REC TO REF-PRICEIN-REC
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '         TO FH-CTL-FUNCTION
               MOVE PI-PRICE       TO FH-CTL-AMOUNT
               MOVE PI-SECURITY-ID TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-ONE-QUOTE.
           MOVE 'Y' TO WS-OK
           MOVE PI-SECURITY-ID TO SMF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY
                   MOVE 'REF-BR-020' TO WS-RULE
                   MOVE 'SECURITY NOT ON THE SECURITY MASTER' TO WS-MSG
                   MOVE 'N' TO WS-OK
           END-READ
           IF QUOTE-OK AND PI-PRICE-DATE NOT = RX-BUS-DATE
               MOVE 'REF-BR-020' TO WS-RULE
               MOVE 'PRICE DATE IS NOT THE BUSINESS DATE' TO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF
           IF QUOTE-OK AND (SM-STATUS = 'INACTIVE' OR 'PENDING')
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'NO PRICES FOR A PENDING OR INACTIVE SECURITY'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF
           IF QUOTE-OK PERFORM 2100-PRICE-FLOOR END-IF
           IF QUOTE-OK PERFORM 2200-RANK       END-IF
           IF QUOTE-OK
               WRITE VAL-REC FROM REF-PRICEIN-REC
               ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT
               ADD PI-PRICE TO WS-CTL-AMOUNT
           ELSE
               MOVE WS-RULE        TO ER-RULE-ID
               MOVE 4              TO ER-SEVERITY
               MOVE PI-SECURITY-ID TO ER-RECORD-KEY
               MOVE 'PI-SOURCE'    TO ER-FIELD-NAME
               MOVE PI-SOURCE      TO ER-FIELD-VALUE
               MOVE WS-MSG         TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               INITIALIZE REF-PRICE-EXCP
               MOVE PI-SECURITY-ID TO PX-SECURITY-ID
               MOVE RX-BUS-DATE    TO PX-PRICE-DATE
               MOVE WS-RULE        TO PX-RULE-ID
               MOVE 4              TO PX-SEVERITY
               MOVE PI-PRICE       TO PX-PRICE
               MOVE WS-MSG         TO PX-MESSAGE
               MOVE RX-RUN-ID      TO PX-RUN-ID
               WRITE EXC-REC FROM REF-PRICE-EXCP
           END-IF.
      *> RULE REF-BR-025 ZERO / NEGATIVE PRICES ARE REJECTED; WARRANTS
      *> AND RIGHTS MAY TRADE DOWN TO 0.000001, OTHERS FLOOR AT 0.0001
       2100-PRICE-FLOOR.
           IF SM-SUB-TYPE = 'WARRANT' OR SM-SUB-TYPE = 'RIGHT'
               MOVE 0.000001 TO WS-MIN-PRICE
           ELSE
               MOVE 0.0001   TO WS-MIN-PRICE
           END-IF
           IF PI-PRICE < WS-MIN-PRICE
               MOVE 'REF-BR-025' TO WS-RULE
               MOVE 'ZERO, NEGATIVE OR SUB-MINIMUM PRICE REJECTED'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF.
      *> RULE REF-BR-020 SOURCE RANK BY ASSET CLASS
       2200-RANK.
           MOVE 9 TO PI-SOURCE-RANK
           IF PI-SOURCE = 'MANL'
      *> RULE REF-BR-021 A MANUAL PRICE NEEDS THE CHECKER'S APPROVAL
               IF PI-APPROVED-BY = SPACES
                   MOVE 'REF-BR-021' TO WS-RULE
                   MOVE 'MANUAL PRICE WITHOUT CHECKER APPROVAL'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
               ELSE
                   MOVE 0 TO PI-SOURCE-RANK
               END-IF
               EXIT PARAGRAPH
           END-IF
           EVALUATE TRUE ALSO PI-SOURCE
               WHEN SM-EQUITY ALSO 'XCLS'
               WHEN SM-ETF    ALSO 'XCLS'
                   MOVE 1 TO PI-SOURCE-RANK
               WHEN SM-EQUITY ALSO 'CONS'
               WHEN SM-ETF    ALSO 'CONS'
                   MOVE 2 TO PI-SOURCE-RANK
               WHEN SM-EQUITY ALSO 'MIDQ'
               WHEN SM-ETF    ALSO 'MIDQ'
                   MOVE 3 TO PI-SOURCE-RANK
               WHEN SM-IS-DEBT ALSO 'EVLA'
                   MOVE 1 TO PI-SOURCE-RANK
               WHEN SM-IS-DEBT ALSO 'EVLB'
                   MOVE 2 TO PI-SOURCE-RANK
               WHEN SM-IS-DEBT ALSO 'LTRD'
                   IF PI-TRADE-DATE >= WS-LTRD-FLOOR
                       MOVE 3 TO PI-SOURCE-RANK
                   END-IF
               WHEN SM-MUTUAL-FUND ALSO 'NAVP'
                   MOVE 1 TO PI-SOURCE-RANK
               WHEN OTHER
                   CONTINUE
           END-EVALUATE
           IF PI-SOURCE-RANK = 9
               MOVE 'REF-BR-020' TO WS-RULE
               IF PI-SOURCE = 'LTRD'
                   MOVE 'BOND LAST TRADE OLDER THAN 5 BUSINESS DAYS'
                     TO WS-MSG
               ELSE
                   MOVE 'SOURCE NOT IN THE HIERARCHY FOR THE CLASS'
                     TO WS-MSG
               END-IF
               MOVE 'N' TO WS-OK
           END-IF.
       COPY WCPSTD.
