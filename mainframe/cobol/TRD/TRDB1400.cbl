      *================================================================*
      * TRDB1400 - EXECUTION VALIDATION                                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDEXLD STEP TR020. VALIDATES VENUE EXECUTIONS (LANDED     *
      * FROM WC.TRD.IN.EXEC / DROP COPY) AGAINST THE ORDER ON TRDMAST: *
      * ORDER EXISTS AND IS RT/PF, CUMULATIVE FILLS <= ORDER QTY, FILL *
      * PRICE INSIDE THE LIMIT, AS-OF FLAG AFTER THE EOD CUT-OFF.       *
      * INPUT : EXECIN  (WCFILHDR + TRDCEXEC)   READ: TRDMAST          *
      * OUTPUT: EXECVAL (VALIDATED EXECUTIONS WITH TRADE ID), REJECTS  *
      * RULES : TRD-BR-001, TRD-BR-002, TRD-BR-003                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDB1400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EXECIN-FILE  ASSIGN TO EXECIN
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-IN.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT EXECVAL-FILE ASSIGN TO EXECVAL
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  EXECIN-FILE RECORDING MODE F.
       01  EXECIN-REC                   PIC X(150).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  EXECVAL-FILE RECORDING MODE F.
       01  EXECVAL-REC                  PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-IN                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-OK                        PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-REMAIN                    PIC S9(13)V9(4) COMP-3.
       01  WS-EXCESS                    PIC S9(13)V9(4) COMP-3.
       01  WS-CUTOFF                    PIC 9(9) VALUE 161500000.
       01  WS-OUT-CNT                   PIC 9(9) VALUE 0.
       01  WS-OUT-HASH                  PIC S9(15)V99 COMP-3 VALUE 0.
      *    CUMULATIVE FILLS ACCEPTED IN THIS RUN PER TRADE (TRD-BR-001)
       01  WS-RUN-FILLS.
           05  WS-RF-CNT                PIC S9(4) COMP VALUE 0.
           05  WS-RF OCCURS 2000 TIMES.
               10  WS-RF-TRADE          PIC X(20).
               10  WS-RF-QTY            PIC S9(13)V9(4) COMP-3.
       01  WS-RF-IX                     PIC S9(4) COMP.
       COPY TRDCEXEC.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDB1400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT EXECIN-FILE TRDMAST-FILE
           OPEN OUTPUT EXECVAL-FILE REJECT-FILE
           IF WS-FS-IN NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON EXECIN OR TRDMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-HEADER
           PERFORM 1100-READ
           PERFORM 2000-VALIDATE UNTIL END-OF-INPUT
           PERFORM 8000-CLOSE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-HEADER.
           READ EXECIN-FILE AT END MOVE 'Y' TO WS-EOF END-READ
           MOVE EXECIN-REC(1:150) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'EXECIN'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1200-WRITE-HEADER.
       1100-READ.
           READ EXECIN-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'EXECIN ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF EXECIN-REC(1:2) = 'TL'
               MOVE SPACES TO WC-FILHDR-REC
               MOVE EXECIN-REC(1:150) TO WC-FILHDR-REC
               MOVE 'EXECIN' TO FH-CTL-FILE-ID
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
               MOVE EXECIN-REC TO TRD-EXEC-REC
               MOVE 'ACC '         TO FH-CTL-FUNCTION
               MOVE EX-EXEC-QTY    TO FH-CTL-AMOUNT
               MOVE EX-EXEC-ID     TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-VALIDATE.
           MOVE 'Y' TO WS-OK
           STRING 'WC20' EX-ORDER-ID(2:6) 'ORD' EX-ORDER-ID(10:7)
               DELIMITED BY SIZE INTO EX-TRADE-ID
           MOVE EX-TRADE-ID TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY
                   MOVE 'TRD-BR-001' TO ER-RULE-ID
                   MOVE 'EXECUTION FOR AN UNKNOWN ORDER' TO ER-MESSAGE
                   PERFORM 2900-REJECT
           END-READ
      *> RULE TRD-BR-001 ORDER MUST BE ROUTED OR PARTIALLY FILLED
           IF WS-OK = 'Y' AND
              NOT (TR-CURR-STATUS = 'RT' OR TR-CURR-STATUS = 'PF')
               MOVE 'TRD-BR-001' TO ER-RULE-ID
               STRING 'ORDER STATUS ' TR-CURR-STATUS
                      ' DOES NOT ACCEPT FILLS' DELIMITED BY SIZE
                      INTO ER-MESSAGE
               PERFORM 2900-REJECT
           END-IF
           IF WS-OK = 'Y'
               PERFORM 2100-OVERFILL
           END-IF
           IF WS-OK = 'Y'
               PERFORM 2200-LIMIT
               PERFORM 2300-ASOF
               MOVE 'OK' TO EX-STATUS
               WRITE EXECVAL-REC FROM TRD-EXEC-REC
               ADD 1 TO WS-WRITE-CNT WS-OUT-CNT
               ADD EX-EXEC-QTY TO WS-OUT-HASH WS-CTL-AMOUNT
           END-IF
           PERFORM 1100-READ.
      *> RULE TRD-BR-001 CUMULATIVE FILLS <= ORDER QTY; THE EXCESS IS AN
      *> OVER-FILL FOR ERROR ACCOUNT ERR00001 AND RAISES AN ALERT
       2100-OVERFILL.
           MOVE 0 TO WS-RF-IX
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RF-CNT
               IF WS-RF-TRADE(WS-I) = EX-TRADE-ID
                   MOVE WS-I TO WS-RF-IX
               END-IF
           END-PERFORM
           IF WS-RF-IX = 0
               ADD 1 TO WS-RF-CNT
               MOVE WS-RF-CNT    TO WS-RF-IX
               MOVE EX-TRADE-ID  TO WS-RF-TRADE(WS-RF-IX)
               MOVE TR-FILLED-QTY TO WS-RF-QTY(WS-RF-IX)
           END-IF
           COMPUTE WS-REMAIN = TR-ORDER-QTY - WS-RF-QTY(WS-RF-IX)
           IF WS-REMAIN <= 0
               MOVE 'TRD-BR-001' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE 'OVER-FILL: WHOLE EXECUTION TO ERR00001 (ALERT)'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           IF EX-EXEC-QTY > WS-REMAIN
               COMPUTE WS-EXCESS = EX-EXEC-QTY - WS-REMAIN
               MOVE WS-REMAIN TO EX-EXEC-QTY
               MOVE 'TRD-BR-001' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE EX-EXEC-ID TO ER-RECORD-KEY
               MOVE 'EXCESS-QTY' TO ER-FIELD-NAME
               MOVE WS-EXCESS TO WS-DISP-AMT
               MOVE WS-DISP-AMT TO ER-FIELD-VALUE
               MOVE 'OVER-FILL: EXCESS QTY TO ERR00001 (ALERT)'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           ADD EX-EXEC-QTY TO WS-RF-QTY(WS-RF-IX).
      *> RULE TRD-BR-002 BUY <= LIMIT, SELL >= LIMIT; A VIOLATION IS A
      *> VENUE ERROR: BOOK AT THE LIMIT, DIFFERENCE TO THE CLAIM FILE
       2200-LIMIT.
           IF TR-ORDER-TYPE NOT = 'LM'
               EXIT PARAGRAPH
           END-IF
           IF ((TR-SIDE = 'B ' OR TR-SIDE = 'BC') AND
               EX-EXEC-PRICE > TR-LIMIT-PRICE) OR
              ((TR-SIDE = 'S ' OR TR-SIDE = 'SS') AND
               EX-EXEC-PRICE < TR-LIMIT-PRICE)
               MOVE 'TRD-BR-002' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE EX-EXEC-ID TO ER-RECORD-KEY
               MOVE 'EXEC-PRICE' TO ER-FIELD-NAME
               MOVE EX-EXEC-PRICE TO WS-DISP-AMT
               MOVE WS-DISP-AMT TO ER-FIELD-VALUE
               MOVE 'VENUE ERROR: BOOKED AT LIMIT, CLAIM RAISED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               MOVE TR-LIMIT-PRICE TO EX-EXEC-PRICE
           END-IF.
      *> RULE TRD-BR-003 AFTER THE 16:15 CUT-OFF -> AS-OF (FINRA LATE)
       2300-ASOF.
           IF EX-TRADE-DATE = 0
               MOVE RX-BUS-DATE TO EX-TRADE-DATE
           END-IF
           IF EX-EXEC-TIME > WS-CUTOFF OR EX-TRADE-DATE < RX-BUS-DATE
               MOVE 'Y' TO EX-ASOF-FLAG
           ELSE
               MOVE 'N' TO EX-ASOF-FLAG
           END-IF.
       2900-REJECT.
           MOVE 'N' TO WS-OK
           IF ER-SEVERITY = 0
               MOVE 4 TO ER-SEVERITY
           END-IF
           MOVE EX-EXEC-ID TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       1200-WRITE-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'EXECVAL'     TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO EXECVAL-REC
           WRITE EXECVAL-REC
           MOVE 0 TO FH-CTL-COUNT FH-CTL-HASH FH-CTL-KEY-HASH.
       8000-CLOSE.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'EXECVAL'     TO FH-CTL-FILE-ID
           MOVE WS-OUT-CNT    TO FH-CTL-COUNT
           MOVE WS-OUT-HASH   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO EXECVAL-REC
           WRITE EXECVAL-REC
           MOVE WS-WRITE-CNT TO WS-CTL-COUNT
           CLOSE EXECIN-FILE TRDMAST-FILE EXECVAL-FILE REJECT-FILE.
       COPY WCPSTD.
