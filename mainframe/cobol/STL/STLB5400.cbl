      *================================================================*
      * STLB5400 - BUY-IN EXECUTION                                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JSTLFAIL STEP ST020. APPLIES CLOSE-OUT PURCHASES EXECUTED   *
      * BY THE DESK (FEED WC.STL.IN.BUYIN, LANDED BY WCLAND) TO OPEN    *
      * FAILS: BUY-IN PRINCIPAL = QTY X PRICE (NO COMMISSION ON HOUSE   *
      * TRADES), BUY-IN SETTLES T+1, FAIL STATUS B, ORIGINAL STREET LEG *
      * STL STATUS BI (STAMP STL BI), GL STLBUYIN: THE ERROR ACCOUNT    *
      * SHORT (ORIGINAL PRINCIPAL) IS COVERED AND THE DIFFERENCE IS A   *
      * TRADING ERROR LOSS (OR GAIN).                                   *
      * INPUT : BUYIN   I-O: STLFAILS, TRDMAST  OUT: GLPOSTIN, REJECTS *
      * RULES : STL-BR-040, STL-BR-041, CTR-BR-023                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. STLB5400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BUYIN-FILE   ASSIGN TO BUYIN
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-IN.
           SELECT FAIL-FILE    ASSIGN TO STLFAILS
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SFF-KEY FILE STATUS IS WS-FS-SF.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BUYIN-FILE RECORDING MODE F.
       01  BUYIN-IN                     PIC X(150).
       FD  FAIL-FILE.
       01  SFF-REC.
           05  SFF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-IN                     PIC X(2).
       01  WS-FS-SF                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-LOSS                      PIC S9(13)V99 COMP-3.
       01  WS-E-AMT                     PIC -ZZZ,ZZZ,ZZ9.99.
       COPY STLCBYIN.
       COPY STLCFAIL.
       COPY WCTRDREC.
       COPY WCCALLNK.
       COPY WCSEQLNK.
       COPY GLXCPOST.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'STLB5400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT BUYIN-FILE
           OPEN I-O FAIL-FILE TRDMAST-FILE
           OPEN OUTPUT GLPOST-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-IN NOT = '00' OR WS-FS-SF NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON BUYIN OR STLFAILS'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 9520-POST-HEADER
           PERFORM 1000-READ
           PERFORM 2000-BUYIN UNTIL END-OF-INPUT
           PERFORM 9530-POST-TRAILER
           MOVE WS-GP-CNT  TO WS-CTL-COUNT
           MOVE WS-GP-HASH TO WS-CTL-AMOUNT
           CLOSE BUYIN-FILE FAIL-FILE TRDMAST-FILE GLPOST-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-READ.
           READ BUYIN-FILE AT END MOVE 'Y' TO WS-EOF END-READ
           IF NOT END-OF-INPUT
               IF BUYIN-IN(1:2) = 'HD' OR BUYIN-IN(1:2) = 'TL'
                   GO TO 1000-READ
               END-IF
               ADD 1 TO WS-READ-CNT
               MOVE BUYIN-IN TO STL-BUYIN-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-BUYIN.
           MOVE BY-ORIG-TRADE-ID TO SFF-KEY
           READ FAIL-FILE INTO STL-FAIL-REC
               INVALID KEY
                   MOVE 'STL-BR-040' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE BY-ORIG-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'BUY-IN FOR A TRADE WITH NO FAIL' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   PERFORM 1000-READ
                   EXIT PARAGRAPH
           END-READ
           IF NOT SF-OPEN OR BY-QTY NOT = SF-QTY
               MOVE 'STL-BR-040' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE BY-ORIG-TRADE-ID TO ER-RECORD-KEY
               MOVE 'FAIL NOT OPEN OR BUY-IN QTY DIFFERS FROM FAIL'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 1000-READ
               EXIT PARAGRAPH
           END-IF
           IF BY-BUYIN-ID = SPACES
               MOVE 'STL'      TO SQP-APP
               MOVE 'BUYINID'  TO SQP-NAME
               MOVE RX-BUS-DATE TO SQP-BUS-DATE
               CALL 'WCSU0040' USING WC-SEQ-PARMS
               STRING 'B' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
                   DELIMITED BY SIZE INTO BY-BUYIN-ID
           END-IF
           MOVE BY-BUYIN-ID TO SF-BUYIN-ID
           MOVE BY-PRICE    TO SF-BUYIN-PRICE
           COMPUTE SF-BUYIN-PRINCIPAL ROUNDED = BY-QTY * BY-PRICE
           MOVE BY-EXEC-DATE TO SF-BUYIN-DATE
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD '       TO CL-FUNCTION
           MOVE 'NYSE'       TO CL-CALENDAR-ID
           MOVE BY-EXEC-DATE TO CL-DATE-IN
           MOVE 1            TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-DATE-OUT TO SF-BUYIN-SETTLE
           MOVE 'B' TO SF-STATUS
           MOVE STL-FAIL-REC TO SFF-REC
           REWRITE SFF-REC
      *> RULE STL-BR-041 LOSS = (BUY-IN PRICE - SALE PRICE) X QTY; THE
      *> REGULATORY FEES BORNE WERE BOOKED BY THE CANCEL (5910-00)
           COMPUTE WS-LOSS = SF-BUYIN-PRINCIPAL - SF-PRINCIPAL
           MOVE SF-TRADE-ID TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY
                   MOVE 'STL-BR-040' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE SF-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'FAIL WITHOUT A TRADE RECORD' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   PERFORM 1000-READ
                   EXIT PARAGRAPH
           END-READ
           MOVE 'BI' TO TR-STL-STATUS
           MOVE 'STL' TO SP-STAGE
           MOVE 'BI'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE SF-BUYIN-PRINCIPAL TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT
           PERFORM 9500-INIT-POST
           MOVE 'STLBUYIN'          TO GP-EVENT
           MOVE SF-BUYIN-PRINCIPAL  TO GP-AMT-PRINCIPAL
           MOVE SF-PRINCIPAL        TO GP-AMT-ALT
           MOVE SF-BUYIN-ID         TO GP-SOURCE-REF
           MOVE 'HO'                TO GP-ACCT-TYPE
           PERFORM 9510-WRITE-POST
           MOVE WS-LOSS TO WS-E-AMT
           DISPLAY 'STLB5400 ' SF-TRADE-ID ' BUY-IN ' SF-BUYIN-ID
                   ' PRINCIPAL ' SF-BUYIN-PRINCIPAL ' LOSS ' WS-E-AMT
           PERFORM 1000-READ.
       COPY WCPOSTP.
       COPY WCPSTD.
