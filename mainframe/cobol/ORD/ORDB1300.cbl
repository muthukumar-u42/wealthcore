      *================================================================*
      * ORDB1300 - ORDER ROUTER (BATCH ROUTE OF CAPTURED ORDERS)       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JORDCAPT STEP OR020. FOR EVERY CAPTURED ORDER IN SA STATUS  *
      * PICKS THE VENUE (PRIMARY LISTING MIC FOR EQUITIES/ETFS, XOTC   *
      * DEALER NETWORK FOR BONDS), STAMPS ORD/RT ON WCL.TRD.TRDMAST AND *
      * WRITES THE ROUTED-ORDER FILE FOR THE VENUE SIMULATOR (THE      *
      * ONLINE ROUTE IS ORDO0300; THIS IS ITS BATCH EQUIVALENT).       *
      * INPUT : ORDOUT (WCFILHDR + WCTRDREC)                           *
      * I-O   : TRDMAST          OUTPUT: ROUTED, REJECTS, AUDHIST      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDB1300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ORDOUT-FILE  ASSIGN TO ORDOUT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-IN.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT ROUTED-FILE  ASSIGN TO ROUTED
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ORDOUT-FILE RECORDING MODE F.
       01  ORDOUT-REC                   PIC X(3000).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  ROUTED-FILE RECORDING MODE F.
       01  ROUTED-REC                   PIC X(3000).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-IN                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-OUT-CNT                   PIC 9(9) VALUE 0.
       01  WS-OUT-HASH                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-VENUE                     PIC X(4).
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ORDB1300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ORDOUT-FILE
           OPEN I-O TRDMAST-FILE
           OPEN OUTPUT ROUTED-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-IN NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ORDOUT OR TRDMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-HEADER
           PERFORM 1100-READ
           PERFORM 2000-ROUTE UNTIL END-OF-INPUT
           PERFORM 8000-CLOSE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-HEADER.
           READ ORDOUT-FILE AT END MOVE 'Y' TO WS-EOF END-READ
           MOVE ORDOUT-REC(1:160) TO WC-FILHDR-REC
           MOVE 'CHKH'        TO FH-CTL-FUNCTION
           MOVE 'ORDOUT'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'ROUTED'      TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO ROUTED-REC
           MOVE WC-FILHDR-REC TO ROUTED-REC(1:160)
           WRITE ROUTED-REC
           MOVE 'ORDOUT' TO FH-CTL-FILE-ID
           MOVE 0 TO FH-CTL-COUNT FH-CTL-HASH FH-CTL-KEY-HASH.
       1100-READ.
           READ ORDOUT-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'ORDOUT ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF ORDOUT-REC(1:2) = 'TL'
               MOVE ORDOUT-REC(1:160) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-EOF
           ELSE
               ADD 1 TO WS-READ-CNT
               MOVE ORDOUT-REC TO WC-TRADE-RECORD
               MOVE 'ACC '       TO FH-CTL-FUNCTION
               MOVE TR-ORDER-QTY TO FH-CTL-AMOUNT
               MOVE SPACES       TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *> RULE ORD-BR-012 HALTED SECURITIES ARE NEVER ROUTED (ORDB1000
      *> HOLDS THEM); SR RECORDS ARE TERMINAL AND SKIPPED.
       2000-ROUTE.
           IF TR-CURR-STATUS = 'SA'
               MOVE TR-TRADE-ID TO TMF-KEY
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   INVALID KEY
                       MOVE 'CTR-BR-001' TO ER-RULE-ID
                       MOVE 8 TO ER-SEVERITY
                       MOVE TR-TRADE-ID TO ER-RECORD-KEY
                       MOVE 'CAPTURED ORDER MISSING FROM TRDMAST'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
               END-READ
               IF WS-FS-TM = '00'
                   PERFORM 2100-STAMP-ROUTED
               END-IF
           END-IF
           PERFORM 1100-READ.
       2100-STAMP-ROUTED.
           EVALUATE TR-ASSET-CLASS
               WHEN 'CB'
               WHEN 'TS'
                   MOVE 'XOTC' TO WS-VENUE
               WHEN OTHER
                   MOVE 'SMRT' TO WS-VENUE
           END-EVALUATE
           MOVE 1            TO WS-CTL-COUNT
           MOVE 0            TO WS-CTL-AMOUNT
           MOVE 'ORD'        TO SP-STAGE
           MOVE 'RT'         TO SP-NEW-STATUS
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'INVALID STATUS TRANSITION TO RT' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           ELSE
               REWRITE TMF-REC FROM WC-TRADE-RECORD
               MOVE WC-TRADE-RECORD TO ROUTED-REC
               MOVE WS-VENUE TO ROUTED-REC(2997:4)
               WRITE ROUTED-REC
               ADD 1 TO WS-WRITE-CNT WS-OUT-CNT
               ADD TR-ORDER-QTY TO WS-OUT-HASH
               DISPLAY 'ORDB1300 ROUTED ' TR-TRADE-ID ' ' TR-SIDE ' '
                       TR-SECURITY-ID ' TO ' WS-VENUE
           END-IF.
       8000-CLOSE.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'ROUTED'      TO FH-CTL-FILE-ID
           MOVE WS-OUT-CNT    TO FH-CTL-COUNT
           MOVE WS-OUT-HASH   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO ROUTED-REC
           MOVE WC-FILHDR-REC TO ROUTED-REC(1:160)
           WRITE ROUTED-REC
           CLOSE ORDOUT-FILE TRDMAST-FILE ROUTED-FILE REJECT-FILE
                 AUDHIST-FILE
           MOVE WS-WRITE-CNT TO WS-CTL-COUNT
           MOVE WS-OUT-HASH  TO WS-CTL-AMOUNT.
       COPY WCPSTD.
