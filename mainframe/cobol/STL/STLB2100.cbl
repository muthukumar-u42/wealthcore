      *================================================================*
      * STLB2100 - CNS PROJECTION EXTRACT                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JSTLCNSP STEP ST010 (STL-EOD, T 20:00 ET). SELECTS EVERY   *
      * INSTRUCTED TRADE ROUTED CNS WHOSE SETTLE DATE IS AFTER TODAY   *
      * INSTRUCTED TRADE ROUTED CNS WHOSE SETTLE DATE IS AFTER TODAY  *
      * WRITES ONE EXTRACT RECORD PER TRADE: SIGNED QTY (+BUY/-SELL)   *
      * AND CONTRACT MONEY (PRINCIPAL). CANCELLED, FAILED-BOOKING AND  *
      * REVERSAL ENTRIES ARE NOT STREET OBLIGATIONS AND ARE SKIPPED.   *
      * I-O: READ TRDMAST  WRITE CNSEXT(+1) WITH HDR/TRL (WC-TRC-002)  *
      * RULES : STL-BR-010, STL-BR-020                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. STLB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT CNSX-FILE    ASSIGN TO CNSEXT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  CNSX-FILE RECORDING MODE F.
       01  CNSX-OUT                     PIC X(120).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-OUT-CNT                   PIC 9(9) VALUE 0.
       01  WS-OUT-HASH                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-SKIP-CNT                  PIC 9(9) VALUE 0.
       COPY STLCCNSX.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'STLB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE
           OPEN OUTPUT CNSX-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CNSEXT' TO FH-CTL-FILE-ID
           PERFORM 8100-HEADER
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO TMF-KEY
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-SELECT
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'STLB2100 CNS TRADES EXTRACTED ' WS-OUT-CNT
                   ' SKIPPED ' WS-SKIP-CNT
           CLOSE TRDMAST-FILE CNSX-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
      *> RULE STL-BR-010 ONLY TRADES ROUTED CNS NET AT NSCC
      *> RULE STL-BR-020 ALL CLIENT, HOUSE AND ERROR-ACCOUNT TRADES
       2000-SELECT.
           IF TR-SETTLE-METHOD NOT = 'CNS '
               EXIT PARAGRAPH
           END-IF
           IF TR-SETTLE-DATE <= RX-BUS-DATE
              OR TR-STL-STATUS NOT = 'PE'
               EXIT PARAGRAPH
           END-IF
           IF TR-REVERSAL-IND = 'C'
              OR TR-CURR-STATUS = 'CX' OR TR-CURR-STATUS = 'FL'
              OR TR-FILLED-QTY = 0
               ADD 1 TO WS-SKIP-CNT
               EXIT PARAGRAPH
           END-IF
           INITIALIZE STL-CNSX-REC
           MOVE 'CX'            TO CX-REC-TYPE
           MOVE TR-SETTLE-DATE  TO CX-SETTLE-DATE
           MOVE TR-SECURITY-ID  TO CX-SECURITY-ID
           MOVE TR-SIDE         TO CX-SIDE
           MOVE TR-TRADE-ID     TO CX-TRADE-ID
           MOVE TR-ACCOUNT-NO   TO CX-ACCOUNT-NO
           MOVE TR-TRADE-DATE   TO CX-TRADE-DATE
           EVALUATE TRUE
               WHEN TR-ACCOUNT-NO(1:3) = 'ERR'
                   MOVE 'E' TO CX-ACCT-CLASS
               WHEN TR-ACCT-TYPE = 'HO'
                   MOVE 'H' TO CX-ACCT-CLASS
               WHEN OTHER
                   MOVE 'C' TO CX-ACCT-CLASS
           END-EVALUATE
           EVALUATE TR-SIDE
               WHEN 'B '
               WHEN 'BC'
                   MOVE TR-FILLED-QTY TO CX-QTY
               WHEN 'S '
               WHEN 'SS'
               WHEN 'SL'
                   COMPUTE CX-QTY = 0 - TR-FILLED-QTY
               WHEN OTHER
                   MOVE 'STL-BR-020' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'UNKNOWN SIDE - NOT PROJECTED FOR CNS'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-EVALUATE
           MOVE TR-PRINCIPAL TO CX-MONEY
           WRITE CNSX-OUT FROM STL-CNSX-REC
           ADD 1 TO WS-WRITE-CNT WS-OUT-CNT
           ADD CX-QTY TO WS-OUT-HASH.
       8100-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO CNSX-OUT
           WRITE CNSX-OUT.
       8200-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE WS-OUT-CNT    TO FH-CTL-COUNT
           MOVE WS-OUT-HASH   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO CNSX-OUT
           WRITE CNSX-OUT
           MOVE WS-OUT-CNT  TO WS-CTL-COUNT
           MOVE WS-OUT-HASH TO WS-CTL-AMOUNT.
       COPY WCPSTD.
