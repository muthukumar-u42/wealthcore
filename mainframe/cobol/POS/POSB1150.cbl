      *================================================================*
      * POSB1150 - SETTLEMENT-DATE POSITION ROLL                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPOSSDRL STEP PS010 (PREOPEN, AFTER JSTLSETL). EVERY TRADE *
      * ON TODAY'S SETTLED GENERATION (STL ST, WCFILHDR FRAMED) MOVES  *
      * THE SETTLED QUANTITY OF ITS POSITION: BUY +QTY, SELL / SS      *
      * -QTY ON PM-SD-QTY (THE TRADE-DATE QUANTITY WAS ALREADY MOVED   *
      * BY JPOSTDUP). ONE ROW PER TRADE ON WCL.POS.SDROLL.KSDS, SO A   *
      * RERUN ROLLS NOTHING TWICE. A SETTLED TRADE WITH NO POSITION    *
      * IS REJECTED (POS-BR-001, RC 8 - THE TD UPDATE NEVER RAN FOR    *
      * IT). A SETTLED QUANTITY BELOW ZERO FROM A LONG SALE IS AN      *
      * UNINTENDED SHORT (POS-BR-002, RC 4) - REPORTED AND STILL       *
      * ROLLED, SINCE STL HAS ALREADY DELIVERED.                       *
      * A BUY-IN CLOSE (METHOD BYIN, ON THE FAIL ACCOUNT) IS RECEIPT + *
      * DELIVERY OF THE SAME QUANTITY: JOURNALLED WITH A ZERO DELTA,   *
      * NO POSITION NEEDED (THE CANCELLED CUSTOMER TRADE WAS ALREADY   *
      * REVERSED AT TRADE DATE; THE BUY-IN COST IS GL, NOT A POSITION).*
      * I-O  : POSMAST, POSSDRL (KSDS)  IN: SETTLED(0)                 *
      * RULES: POS-BR-001, POS-BR-002                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. POSB1150.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT STL-FILE     ASSIGN TO SETTLED
               ORGANIZATION IS SEQUENTIAL.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT SDR-FILE     ASSIGN TO POSSDRL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SRF-KEY FILE STATUS IS WS-FS-SR.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  STL-FILE RECORDING MODE F.
       01  STL-REC                      PIC X(3000).
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  SDR-FILE.
       01  SRF-REC.
           05  SRF-KEY                  PIC X(20).
           05  FILLER                   PIC X(80).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY POSCPOSM.
       COPY POSCSDRL.
       01  WS-FS-PM                     PIC X(2).
       01  WS-FS-SR                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-DELTA                     PIC S9(13)V9(4) COMP-3.
       01  WS-E-QTY                     PIC -(9)9.9999.
       01  WS-E-SD                      PIC -(9)9.9999.
       01  WS-CNT.
           05  WS-ROLLED                PIC 9(7) VALUE 0.
           05  WS-ALREADY               PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'POSB1150' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT STL-FILE
           OPEN I-O POS-FILE SDR-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PM NOT = '00' OR WS-FS-SR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON POSMAST / POSSDRL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ STL-FILE
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND STL-REC(1:2) NOT = 'HD'
                  AND STL-REC(1:2) NOT = 'TL'
                   ADD 1 TO WS-READ-CNT
                   MOVE STL-REC TO WC-TRADE-RECORD
                   PERFORM 1000-ONE-TRADE
               END-IF
           END-PERFORM
           DISPLAY 'POSB1150 SETTLED READ ' WS-READ-CNT
                   ' ROLLED ' WS-ROLLED ' ALREADY ROLLED ' WS-ALREADY
           MOVE WS-ROLLED TO WS-CTL-COUNT
           CLOSE STL-FILE POS-FILE SDR-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ONE-TRADE.
           IF TR-STL-STATUS NOT = 'ST'
               EXIT PARAGRAPH
           END-IF
           MOVE TR-TRADE-ID TO SRF-KEY
           READ SDR-FILE
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-SR = '00'
               ADD 1 TO WS-ALREADY
               EXIT PARAGRAPH
           END-IF
           IF TR-SETTLE-METHOD = 'BYIN'
               PERFORM 1100-BUYIN-CLOSE
               EXIT PARAGRAPH
           END-IF
           MOVE TR-ACCOUNT-NO  TO PM-ACCOUNT-NO
           MOVE TR-SECURITY-ID TO PM-SECURITY-ID
           MOVE PM-KEY TO PMF-KEY
           READ POS-FILE INTO POS-POSITION-REC
               INVALID KEY CONTINUE
           END-READ
      *> RULE POS-BR-001 SD MOVES ON SETTLEMENT OF A BOOKED POSITION
           IF WS-FS-PM NOT = '00'
               MOVE 'POS-BR-001' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'PM-KEY' TO ER-FIELD-NAME
               MOVE PMF-KEY TO ER-FIELD-VALUE
               MOVE 'SETTLED TRADE HAS NO POSITION - SD NOT ROLLED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           IF TR-SIDE = 'B '
               MOVE TR-FILLED-QTY TO WS-DELTA
           ELSE
               COMPUTE WS-DELTA = 0 - TR-FILLED-QTY
           END-IF
           ADD WS-DELTA TO PM-SD-QTY
      *> RULE POS-BR-002 A NEGATIVE QUANTITY IS A SHORT - ONLY BY SS
           IF PM-SD-QTY < 0 AND TR-SIDE NOT = 'SS'
               MOVE 'POS-BR-002' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'PM-SD-QTY' TO ER-FIELD-NAME
               MOVE PM-SD-QTY TO WS-E-SD
               MOVE WS-E-SD TO ER-FIELD-VALUE
               MOVE 'SETTLED QUANTITY BELOW ZERO AFTER SD ROLL'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           MOVE POS-POSITION-REC TO PMF-REC
           REWRITE PMF-REC
           IF WS-FS-PM NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON POSMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           INITIALIZE POS-SDROLL-REC
           MOVE WS-DELTA  TO SR-QTY-DELTA
           MOVE PM-SD-QTY TO SR-SD-AFTER
           PERFORM 1200-WRITE-JOURNAL
           MOVE WS-DELTA  TO WS-E-QTY
           MOVE PM-SD-QTY TO WS-E-SD
           DISPLAY 'POSB1150 ROLL ' TR-TRADE-ID ' ' TR-ACCOUNT-NO ' '
                   TR-SECURITY-ID ' ' WS-E-QTY ' SD ' WS-E-SD.
       1100-BUYIN-CLOSE.
           INITIALIZE POS-SDROLL-REC
           MOVE 0 TO SR-QTY-DELTA SR-SD-AFTER
           PERFORM 1200-WRITE-JOURNAL
           DISPLAY 'POSB1150 BUY-IN CLOSE ' TR-TRADE-ID ' '
                   TR-ACCOUNT-NO ' ' TR-SECURITY-ID
                   ' RECEIPT = DELIVERY, NO SD CHANGE'.
       1200-WRITE-JOURNAL.
           MOVE TR-TRADE-ID    TO SR-TRADE-ID
           MOVE TR-ACCOUNT-NO  TO SR-ACCOUNT-NO
           MOVE TR-SECURITY-ID TO SR-SECURITY-ID
           MOVE TR-SIDE        TO SR-SIDE
           MOVE RX-BUS-DATE    TO SR-BUS-DATE
           MOVE RX-RUN-ID      TO SR-RUN-ID
           MOVE POS-SDROLL-REC TO SRF-REC
           WRITE SRF-REC
           IF WS-FS-SR NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON POSSDRL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-ROLLED WS-WRITE-CNT
           ADD TR-FILLED-QTY TO WS-CTL-AMOUNT.
       COPY WCPSTD.
