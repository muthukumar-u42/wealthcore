      *================================================================*
      * ADVB1400 - PRODUCTION ADJUSTMENTS                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVADJS STEP AJ010, DAILY AFTER THE TRAIL CREDIT LOAD     *
      * (ADVB1300). THE ADJUSTMENT FEED adjreq.yaml IS LANDED BY       *
      * WCLAND (OPTIONAL) INTO WCL.ADV.IN.ADJREQ(+1).                  *
      * MANUAL PRODUCTION ADJUSTMENTS ENTERED BY A MAKER (AD07) AND    *
      * APPROVED BY A CHECKER (AD08). ONLY STATUS A WITH A CHECKER     *
      * DIFFERENT FROM THE MAKER IS LOADED.                            *
      * ONE PRODUCTION ROW PER APPROVED ADJUSTMENT IN                  *
      * WCL.ADV.PROD.KSDS, KEYED ADVISOR + COMP PERIOD (YYYYMM OF THE  *
      * BUSINESS DATE) + ADJUSTMENT ID + LEG 1, SOURCE 'ADJS',         *
      * STATUS L. THE AMOUNT IS SIGNED. A KEY ALREADY PRESENT IS NOT   *
      * WRITTEN AGAIN (RERUN SAFE, DUP).                               *
      * A REQUEST DATED ANOTHER DAY IS STALE (SEV 2), NOT LOADED.      *
      * ONE AR RECORD (ADVCAJRS) PER REQUEST TO AJRAW AND              *
      * WCL.ADV.ADJSCUR (ADV DECISION REPORT), FRAMED HD/TL.           *
      * REJECTS: STALE (SEV 2); UNKNOWN ADVISOR, ZERO AMOUNT, MAKER    *
      *   MISSING, APPROVED WITHOUT A CHECKER, CHECKER = MAKER         *
      *   (SEV 4). PENDING AND CHECKER-REJECTED REQUESTS ARE PEND.     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB1400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL ADJ-FILE ASSIGN TO ADJIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-AJ.
           SELECT ADVMAST-FILE ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT RAW-FILE     ASSIGN TO AJRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO ADJSCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ADJ-FILE RECORDING MODE F.
       01  ADJ-IN                       PIC X(150).
       FD  ADVMAST-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(160).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(160).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY ADVCAJIN.
       COPY ADVCADVM.
       COPY ADVCPROD.
       COPY ADVCAJRS.
       01  WS-FS-AJ                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PERIOD                    PIC 9(6).
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-REQ                 PIC 9(7) VALUE 0.
           05  WS-C-LOAD                PIC 9(7) VALUE 0.
           05  WS-C-DUP                 PIC 9(7) VALUE 0.
           05  WS-C-PEND                PIC 9(7) VALUE 0.
           05  WS-C-STALE               PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-LOAD                PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB1400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ADJ-FILE ADVMAST-FILE
           OPEN I-O PROD-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-AM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD/ADVMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           PERFORM 8100-HEADER
           IF WS-FS-AJ = '00' OR WS-FS-AJ = '97'
               PERFORM UNTIL WS-IN-EOF = 'Y'
                   READ ADJ-FILE INTO ADJ-IN
                       AT END MOVE 'Y' TO WS-IN-EOF
                   END-READ
                   IF WS-IN-EOF NOT = 'Y'
                      AND ADJ-IN(1:2) NOT = 'HD'
                      AND ADJ-IN(1:2) NOT = 'TL'
                       ADD 1 TO WS-READ-CNT
                       MOVE ADJ-IN TO ADV-ADJUST-REQ
                       ADD 1 TO WS-C-REQ
                       PERFORM 2000-ONE-REQUEST
                   END-IF
               END-PERFORM
           END-IF
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB1400 ADJUSTMENTS ' RX-BUS-DATE
                   ' REQUESTS ' WS-C-REQ
                   ' LOADED ' WS-C-LOAD
                   ' ALREADY LOADED ' WS-C-DUP
           DISPLAY 'ADVB1400 PENDING ' WS-C-PEND
                   ' STALE ' WS-C-STALE
                   ' REJECTED ' WS-C-REJ
           MOVE WS-T-LOAD TO WS-ED-AMT
           DISPLAY 'ADVB1400 ADJUSTMENT CREDIT LOADED ' WS-ED-AMT
           CLOSE ADJ-FILE ADVMAST-FILE PROD-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-LOAD TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-REQUEST.
           PERFORM 6000-INIT-RESULT
           IF AJ-BUS-DATE NOT NUMERIC
               MOVE 0 TO AJ-BUS-DATE
           END-IF
           MOVE AJ-BUS-DATE TO AR-REQ-BUS-DATE
           IF AJ-BUS-DATE NOT = 0
              AND AJ-BUS-DATE NOT = RX-BUS-DATE
               ADD 1 TO WS-C-STALE
               MOVE 'ADV-ADJ' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE AJ-ADJUST-ID TO ER-RECORD-KEY
               MOVE 'AJ-BUS-DATE' TO ER-FIELD-NAME
               MOVE 'ADJUSTMENT OF ANOTHER BUSINESS DATE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               MOVE 'STALE' TO AR-RESULT
               MOVE '3' TO AR-SORT-SEQ
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           IF AJ-STATUS NOT = 'A'
               ADD 1 TO WS-C-PEND
               MOVE 'PEND' TO AR-RESULT
               MOVE '3' TO AR-SORT-SEQ
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           IF AJ-AMOUNT = 0
               PERFORM 2100-REJECT
               MOVE 'ADJUSTMENT AMOUNT IS ZERO' TO ER-MESSAGE
               MOVE 'AJ-AMOUNT' TO ER-FIELD-NAME
               PERFORM 9200-WRITE-REJECT
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           IF AJ-MAKER = SPACES
               PERFORM 2100-REJECT
               MOVE 'ADJUSTMENT HAS NO MAKER' TO ER-MESSAGE
               MOVE 'AJ-MAKER' TO ER-FIELD-NAME
               PERFORM 9200-WRITE-REJECT
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           IF AJ-CHECKER = SPACES
               PERFORM 2100-REJECT
               MOVE 'APPROVED ADJUSTMENT HAS NO CHECKER'
                 TO ER-MESSAGE
               MOVE 'AJ-CHECKER' TO ER-FIELD-NAME
               PERFORM 9200-WRITE-REJECT
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           IF AJ-CHECKER = AJ-MAKER
               PERFORM 2100-REJECT
               MOVE 'CHECKER IS THE MAKER' TO ER-MESSAGE
               MOVE 'AJ-CHECKER' TO ER-FIELD-NAME
               PERFORM 9200-WRITE-REJECT
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           MOVE AJ-ADVISOR-ID TO AMF-KEY
           READ ADVMAST-FILE INTO ADV-ADVISOR-REC
               INVALID KEY
                   PERFORM 2100-REJECT
                   MOVE 'ADJUSTMENT FOR AN UNKNOWN ADVISOR'
                     TO ER-MESSAGE
                   MOVE 'AJ-ADVISOR-ID' TO ER-FIELD-NAME
                   PERFORM 9200-WRITE-REJECT
                   PERFORM 7000-WRITE-RESULT
                   EXIT PARAGRAPH
           END-READ
           PERFORM 3000-LOAD
           PERFORM 7000-WRITE-RESULT.
       2100-REJECT.
           ADD 1 TO WS-C-REJ
           MOVE 'ADV-ADJ' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE AJ-ADJUST-ID TO ER-RECORD-KEY
           MOVE 'REJ' TO AR-RESULT
           MOVE '3' TO AR-SORT-SEQ.
       3000-LOAD.
           INITIALIZE ADV-PROD-REC
           MOVE AJ-ADVISOR-ID TO PD-ADVISOR-ID
           MOVE WS-PERIOD TO PD-PERIOD
           MOVE AJ-ADJUST-ID TO PD-TRADE-ID
           MOVE 1 TO PD-LEG-NO
           MOVE PD-KEY TO PRF-KEY
           READ PROD-FILE
               INVALID KEY PERFORM 3100-WRITE-PROD
               NOT INVALID KEY
                   MOVE 'DUP' TO AR-RESULT
                   MOVE '2' TO AR-SORT-SEQ
                   ADD 1 TO WS-C-DUP
           END-READ.
       3100-WRITE-PROD.
           MOVE RX-BUS-DATE TO PD-BUS-DATE
           MOVE 'ADJS' TO PD-SOURCE
           MOVE 'P' TO PD-ROLE
           MOVE 100 TO PD-SPLIT-PCT
           MOVE AJ-AMOUNT TO PD-CREDIT
           MOVE AJ-AMOUNT TO PD-TRADE-COMMISSION
           MOVE 0 TO PD-DISCOUNT-AMT
           MOVE 'L' TO PD-STATUS
           MOVE RX-RUN-ID TO PD-RUN-ID
           MOVE ADV-PROD-REC TO PRF-REC
           WRITE PRF-REC
           ADD 1 TO WS-WRITE-CNT
           MOVE 'LOAD' TO AR-RESULT
           MOVE '1' TO AR-SORT-SEQ
           ADD 1 TO WS-C-LOAD
           ADD AJ-AMOUNT TO WS-T-LOAD.
       6000-INIT-RESULT.
           INITIALIZE ADV-ADJUST-RES
           MOVE 'AR' TO AR-REC-TYPE
           MOVE AJ-ADVISOR-ID TO AR-ADVISOR-ID
           MOVE WS-PERIOD TO AR-PERIOD
           MOVE AJ-ADJUST-ID TO AR-ADJUST-ID
           MOVE AJ-AMOUNT TO AR-AMOUNT
           MOVE AJ-REASON TO AR-REASON
           MOVE AJ-MAKER TO AR-MAKER
           MOVE AJ-CHECKER TO AR-CHECKER
           MOVE AJ-STATUS TO AR-STATUS
           MOVE RX-BUS-DATE TO AR-BUS-DATE
           MOVE RX-RUN-ID TO AR-RUN-ID.
       7000-WRITE-RESULT.
           WRITE RAW-OUT FROM ADV-ADJUST-RES
           WRITE CUR-OUT FROM ADV-ADJUST-RES
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'ADJRES'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:159)
           MOVE '0' TO RAW-OUT(160:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'ADJRES'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-LOAD     TO FH-CTL-COUNT
           MOVE WS-T-LOAD     TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:159)
           MOVE '4' TO RAW-OUT(160:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
