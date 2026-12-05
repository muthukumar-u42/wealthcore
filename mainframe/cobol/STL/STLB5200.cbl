      *================================================================*
      * STLB5200 - FAIL AGING, CLOSE-OUT MONITOR, ERROR-ACCOUNT MOVE   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JSTLFAIL STEP ST010 (STL-EOD 17:00). FOR EVERY OPEN FAIL:   *
      *  - AGE IN BUSINESS DAYS SINCE S (S ITSELF = AGE 1), BUCKET      *
      *    1-5 / 6-10 / 11-30 / >30 (>30 FTD -> 15C3-1 CHARGE FLAG);    *
      *  - IF THE CLIENT TRADE WAS CANCELLED, THE STREET LEG MOVES TO   *
      *    ERROR ACCOUNT ERR00001 (THE CNS FAIL STAYS OPEN);            *
      *  - CLOSE-OUT DEADLINE REACHED WITHOUT A BUY-IN -> PENALTY BOX.  *
      * PRINTS THE FAILS AGING REPORT FAILRPT(+1).                     *
      * I-O: STLFAILS, TRDMAST  READ: REFCAL                           *
      * RULES : STL-BR-030, STL-BR-032, STL-BR-033, STL-BR-040,        *
      *         CTR-BR-023                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. STLB5200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT FAIL-FILE    ASSIGN TO STLFAILS
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS SFF-KEY FILE STATUS IS WS-FS-SF.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT PRINT-FILE   ASSIGN TO FAILRPT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  FAIL-FILE.
       01  SFF-REC.
           05  SFF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  PRINT-FILE RECORDING MODE F.
       01  PRINT-REC                    PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-SF                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-BUCKET                    PIC X(5).
       01  WS-OPEN-CNT                  PIC 9(5) VALUE 0.
       01  WS-OPEN-AMT                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-LINE.
           05  WS-CC                    PIC X(1).
           05  WS-TXT                   PIC X(132).
       01  WS-DTL.
           05  D-TRADE                  PIC X(20).
           05  FILLER                   PIC X(1).
           05  D-ACCT                   PIC X(10).
           05  FILLER                   PIC X(1).
           05  D-SEC                    PIC X(12).
           05  FILLER                   PIC X(1).
           05  D-SIDE                   PIC X(2).
           05  FILLER                   PIC X(1).
           05  D-QTY                    PIC ZZZ,ZZZ,ZZ9.
           05  FILLER                   PIC X(1).
           05  D-AMT                    PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER                   PIC X(1).
           05  D-RSN                    PIC X(4).
           05  FILLER                   PIC X(1).
           05  D-FAILDT                 PIC 9(8).
           05  FILLER                   PIC X(1).
           05  D-AGE                    PIC ZZ9.
           05  FILLER                   PIC X(1).
           05  D-BUCKET                 PIC X(5).
           05  FILLER                   PIC X(1).
           05  D-DEADLN                 PIC 9(8).
           05  FILLER                   PIC X(1).
           05  D-STAT                   PIC X(1).
           05  FILLER                   PIC X(14).
       01  WS-E-AMT                     PIC ZZZ,ZZZ,ZZZ,ZZ9.99.
       COPY WCTRDREC.
       COPY STLCFAIL.
       COPY WCCALLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'STLB5200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O FAIL-FILE TRDMAST-FILE
           OPEN OUTPUT PRINT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-SF NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON STLFAILS OR TRDMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 7000-TITLES
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO SFF-KEY
           START FAIL-FILE KEY IS NOT LESS THAN SFF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ FAIL-FILE NEXT RECORD INTO STL-FAIL-REC
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   ADD 1 TO WS-READ-CNT
                   IF NOT SF-CLOSED
                       PERFORM 2000-AGE-ONE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 7900-TOTALS
           CLOSE FAIL-FILE TRDMAST-FILE PRINT-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       2000-AGE-ONE.
           INITIALIZE WC-CAL-PARMS
           MOVE 'CNT '        TO CL-FUNCTION
           MOVE 'NYSE'        TO CL-CALENDAR-ID
           MOVE SF-FAIL-DATE  TO CL-DATE-IN
           MOVE RX-BUS-DATE   TO CL-DATE-IN-2
           CALL 'REFU0010' USING WC-CAL-PARMS
           COMPUTE SF-AGE-BD = CL-COUNT-OUT + 1
      *> RULE STL-BR-033 AGING BUCKETS
           EVALUATE TRUE
               WHEN SF-AGE-BD <= 5   MOVE '1-5  ' TO WS-BUCKET
               WHEN SF-AGE-BD <= 10  MOVE '6-10 ' TO WS-BUCKET
               WHEN SF-AGE-BD <= 30  MOVE '11-30' TO WS-BUCKET
               WHEN OTHER            MOVE '>30  ' TO WS-BUCKET
           END-EVALUATE
           IF SF-AGE-BD > 30 AND (SF-SIDE = 'S ' OR SF-SIDE = 'SS')
               MOVE 'STL-BR-033' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE SF-TRADE-ID TO ER-RECORD-KEY
               MOVE 'FTD AGED > 30 BUSINESS DAYS - 15C3-1 CHARGE FLAG'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           MOVE SF-TRADE-ID TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY
                   MOVE 'STL-BR-030' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE SF-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'FAIL WITHOUT A TRADE RECORD' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           MOVE SF-AGE-BD TO TR-FAIL-AGE
      *> RULE STL-BR-040 / CTR-BR-023 CANCELLED CLIENT TRADE: THE STREET
      *> LEG BELONGS TO THE ERROR ACCOUNT FROM NOW ON
           IF TR-CURR-STATUS = 'CX' AND SF-ERR-MOVED-DATE = 0
               MOVE 'ERR00001'  TO SF-ACCOUNT-NO
               MOVE RX-BUS-DATE TO SF-ERR-MOVED-DATE
               MOVE 'STL-BR-040' TO ER-RULE-ID
               MOVE 0 TO ER-SEVERITY
               MOVE SF-TRADE-ID TO ER-RECORD-KEY
               MOVE 'CLIENT CANCEL - STREET FAIL MOVED TO ERR00001'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
      *> RULE STL-BR-032 DEADLINE REACHED WITHOUT CLOSE-OUT -> PENALTY
           IF SF-OPEN AND RX-BUS-DATE >= SF-CLOSEOUT-DEADLINE
               MOVE 'STL-BR-032' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE SF-TRADE-ID TO ER-RECORD-KEY
               MOVE 'CLOSE-OUT MISSED - SECURITY IN PENALTY BOX'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           MOVE STL-FAIL-REC TO SFF-REC
           REWRITE SFF-REC
           ADD 1 TO WS-WRITE-CNT WS-OPEN-CNT
           ADD SF-PRINCIPAL TO WS-OPEN-AMT WS-CTL-AMOUNT
           PERFORM 7100-DETAIL.
       7000-TITLES.
           MOVE '1' TO WS-CC
           MOVE SPACES TO WS-TXT
           STRING 'STLR7100  FAILS AGING REPORT (SYNTHETIC)   BUSINESS '
                  'DATE ' RX-BUS-DATE '   RUN ' RX-RUN-ID
               DELIMITED BY SIZE INTO WS-TXT
           WRITE PRINT-REC FROM WS-LINE
           MOVE '0' TO WS-CC
           MOVE 'TRADE ID             ACCOUNT    SECURITY     SD'
             TO WS-TXT
           MOVE '         QTY      PRINCIPAL RSN  FAILDATE AGE BUCKT'
             TO WS-TXT(51:)
           MOVE ' DEADLINE S' TO WS-TXT(103:)
           WRITE PRINT-REC FROM WS-LINE.
       7100-DETAIL.
           MOVE SPACES TO WS-DTL
           MOVE SF-TRADE-ID     TO D-TRADE
           MOVE SF-ACCOUNT-NO   TO D-ACCT
           MOVE SF-SECURITY-ID  TO D-SEC
           MOVE SF-SIDE         TO D-SIDE
           MOVE SF-QTY          TO D-QTY
           MOVE SF-PRINCIPAL    TO D-AMT
           MOVE SF-REASON       TO D-RSN
           MOVE SF-FAIL-DATE    TO D-FAILDT
           MOVE SF-AGE-BD       TO D-AGE
           MOVE WS-BUCKET       TO D-BUCKET
           MOVE SF-CLOSEOUT-DEADLINE TO D-DEADLN
           MOVE SF-STATUS       TO D-STAT
           MOVE ' ' TO WS-CC
           MOVE WS-DTL TO WS-TXT
           WRITE PRINT-REC FROM WS-LINE.
       7900-TOTALS.
           MOVE '0' TO WS-CC
           MOVE WS-OPEN-AMT TO WS-E-AMT
           MOVE SPACES TO WS-TXT
           STRING 'OPEN FAILS ' WS-OPEN-CNT '   PRINCIPAL ' WS-E-AMT
               DELIMITED BY SIZE INTO WS-TXT
           WRITE PRINT-REC FROM WS-LINE
           MOVE WS-OPEN-CNT TO WS-CTL-COUNT.
       COPY WCPSTD.
