      *================================================================*
      * TRDB6100 - TRADE CANCEL PROCESSING (MAKER-CHECKER)             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDCXLP STEP TR020. APPLIES APPROVED CANCEL REQUESTS       *
      * (TR06 MAKER / TR07 CHECKER, LANDED FROM WC.TRD.IN.CXLREQ):      *
      *  - MAKER ROLE TRD-OPS, CHECKER ROLE TRD-SUP, DIFFERENT USERS;   *
      *  - A NEW CANCEL RECORD WC<BDATE>TRD<SEQ> COPIES THE ORIGINAL'S  *
      *    ORD/TRD SECTIONS, REVERSAL IND 'C', BORN TRD BK, SO EVERY    *
      *    DOWNSTREAM STAGE PROCESSES IT AS THE MIRROR OF THE ORIGINAL; *
      *  - THE ORIGINAL IS STAMPED TRD CX;                              *
      *  - GL: IF THE STREET LEG ALREADY FAILED OR SETTLED THE CUSTOMER *
      *    SIDE IS REVERSED AGAINST THE ERROR ACCOUNT (TRDCXLER, STREET *
      *    LEG MOVES TO ERR00001); OTHERWISE THE TRADE-DATE JOURNAL IS  *
      *    MIRRORED (REVERSAL IND Y).                                   *
      * INPUT : CXLREQ  I-O: TRDMAST  OUT: CXLOUT, GLPOSTIN, REJECTS   *
      * RULES : CTR-BR-020, CTR-BR-021, CTR-BR-023, TRD-BR-052         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDB6100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CXLREQ-FILE  ASSIGN TO CXLREQ
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-IN.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT CXLOUT-FILE  ASSIGN TO CXLOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CXLREQ-FILE RECORDING MODE F.
       01  CXLREQ-IN                    PIC X(200).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  CXLOUT-FILE RECORDING MODE F.
       01  CXLOUT-REC                   PIC X(3000).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-IN                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-OK                        PIC X(1).
       01  WS-STREET-DONE               PIC X(1).
       01  WS-ORIG-REC                  PIC X(3000).
       01  WS-CX-ID                     PIC X(20).
       01  WS-CX-CNT                    PIC 9(9) VALUE 0.
       01  WS-CX-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-I                         PIC S9(4) COMP.
       COPY TRDCCXLR.
       COPY WCTRDREC.
       COPY WCSEQLNK.
       COPY GLXCPOST.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDB6100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CXLREQ-FILE
           OPEN I-O TRDMAST-FILE
           OPEN OUTPUT CXLOUT-FILE GLPOST-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-IN NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CXLREQ OR TRDMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADERS
           PERFORM 1000-READ
           PERFORM 2000-CANCEL UNTIL END-OF-INPUT
           PERFORM 8200-TRAILERS
           CLOSE CXLREQ-FILE TRDMAST-FILE CXLOUT-FILE GLPOST-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-READ.
           READ CXLREQ-FILE AT END MOVE 'Y' TO WS-EOF END-READ
           IF NOT END-OF-INPUT
               IF CXLREQ-IN(1:2) = 'HD' OR CXLREQ-IN(1:2) = 'TL'
                   GO TO 1000-READ
               END-IF
               ADD 1 TO WS-READ-CNT
               MOVE CXLREQ-IN TO TRD-CANCEL-REQ-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-CANCEL.
           MOVE 'Y' TO WS-OK
      *> RULE CTR-BR-020 MAKER TRD-OPS, CHECKER TRD-SUP, DIFFERENT USERS
           IF CX-MAKER-ROLE NOT = 'TRD-OPS' OR
              CX-CHECKER-ROLE NOT = 'TRD-SUP' OR
              CX-MAKER = CX-CHECKER OR CX-CHECKER = SPACES
               MOVE 'CTR-BR-020' TO ER-RULE-ID
               MOVE 'MAKER-CHECKER VIOLATION - CANCEL NOT APPLIED'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
           END-IF
           IF WS-OK = 'Y'
               MOVE CX-TRADE-ID TO TMF-KEY
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   INVALID KEY
                       MOVE 'CTR-BR-021' TO ER-RULE-ID
                       MOVE 'TRADE TO CANCEL NOT FOUND' TO ER-MESSAGE
                       PERFORM 2900-REJECT
               END-READ
           END-IF
           IF WS-OK = 'Y' AND (TR-CURR-STATUS = 'CX' OR
              TR-REVERSAL-IND = 'C' OR TR-NET-AMOUNT = 0)
               MOVE 'CTR-BR-021' TO ER-RULE-ID
               MOVE 'TRADE NOT BOOKED OR ALREADY CANCELLED'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
           END-IF
           IF WS-OK = 'Y'
               PERFORM 3000-APPLY
           END-IF
           PERFORM 1000-READ.
       2900-REJECT.
           MOVE 'N' TO WS-OK
           MOVE 4 TO ER-SEVERITY
           MOVE CX-REQUEST-ID TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
      *----------------------------------------------------------------*
       3000-APPLY.
           MOVE WC-TRADE-RECORD TO WS-ORIG-REC
           MOVE 'N' TO WS-STREET-DONE
           IF TR-STL-STATUS = 'FL' OR TR-STL-STATUS = 'ST'
               MOVE 'Y' TO WS-STREET-DONE
           END-IF
      *    1. THE ORIGINAL BECOMES CX
           MOVE 'TRD' TO SP-STAGE
           MOVE 'CX'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 'CANCEL REJECTED BY STATE TABLE' TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE TR-TRADE-ID TO TMF-KEY
           REWRITE TMF-REC FROM WC-TRADE-RECORD
      *    2. THE CANCEL RECORD (CTR-BR-021)
           MOVE 'TRD'       TO SQP-APP
           MOVE 'CXLSEQ'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           STRING 'WC' RX-BUS-DATE 'TRD' SQP-VALUE(3:7)
               DELIMITED BY SIZE INTO WS-CX-ID
           MOVE WS-ORIG-REC TO WC-TRADE-RECORD
           MOVE WS-CX-ID        TO TR-TRADE-ID
           MOVE CX-TRADE-ID     TO TR-ORIG-TRADE-ID
           MOVE 'C'             TO TR-REVERSAL-IND
           MOVE RX-BUS-DATE     TO TR-BUS-DATE
           MOVE RX-RUN-ID       TO TR-ORIGIN-RUN-ID
           MOVE SPACES          TO TR-CURR-STAGE TR-CURR-STATUS
           MOVE 0               TO TR-UPD-SEQ
           MOVE SPACES          TO TR-CONFIRM-NO TR-CONFIRM-STATUS
           INITIALIZE TR-STL-SECTION TR-POS-SECTION TR-CSH-SECTION
                      TR-GLX-SECTION TR-REC-SECTION
           MOVE 0 TO TR-PAYOUT-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
               INITIALIZE TR-PAYOUT(WS-I)
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
               INITIALIZE TR-AUDIT-TRAIL(WS-I)
           END-PERFORM
           MOVE 'TRD' TO SP-STAGE
           MOVE 'BK'  TO SP-NEW-STATUS
           PERFORM 9100-STAMP-RECORD
           MOVE TR-TRADE-ID TO TMF-KEY
           WRITE TMF-REC FROM WC-TRADE-RECORD
               INVALID KEY
                   MOVE 'CTR-BR-021' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE WS-CX-ID TO ER-RECORD-KEY
                   MOVE 'CANCEL TRADE ID ALREADY ON FILE' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-WRITE
           WRITE CXLOUT-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT WS-CX-CNT
           ADD TR-NET-AMOUNT TO WS-CX-HASH
      *    3. GL (CTR-BR-021 MIRROR / CTR-BR-023 ERROR ACCOUNT)
           PERFORM 9500-INIT-POST
           MOVE 'TD'          TO GP-REC-TYPE
           MOVE TR-CAPACITY   TO GP-CAPACITY
           MOVE TR-ORIG-TRADE-ID TO GP-SOURCE-REF
           IF WS-STREET-DONE = 'Y'
               MOVE 'TRDCXLER' TO GP-EVENT
           ELSE
               IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
                   MOVE 'TRDBUY'  TO GP-EVENT
               ELSE
                   MOVE 'TRDSELL' TO GP-EVENT
               END-IF
               MOVE 'Y' TO GP-REVERSAL-IND
           END-IF
           PERFORM 9510-WRITE-POST
           DISPLAY 'TRDB6100 ' CX-TRADE-ID ' CANCELLED BY ' WS-CX-ID
                   ' MAKER ' CX-MAKER ' CHECKER ' CX-CHECKER
                   ' EVENT ' GP-EVENT.
       8100-HEADERS.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'CXLOUT'      TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO CXLOUT-REC
           WRITE CXLOUT-REC
           PERFORM 9520-POST-HEADER.
       8200-TRAILERS.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'CXLOUT'      TO FH-CTL-FILE-ID
           MOVE WS-CX-CNT     TO FH-CTL-COUNT
           MOVE WS-CX-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO CXLOUT-REC
           WRITE CXLOUT-REC
           PERFORM 9530-POST-TRAILER
           MOVE WS-CX-CNT  TO WS-CTL-COUNT
           MOVE WS-CX-HASH TO WS-CTL-AMOUNT.
       COPY WCPOSTP.
       COPY WCPSTD.
