      *================================================================*
      * CUSB1100 - CUSTODY LOCATION POSTING FROM SETTLEMENTS           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSLOCP STEP CL010 (PREOPEN, AFTER JSTLSETL). FOR EVERY   *
      * TRADE ON TODAY'S SETTLED GENERATION (STL ST, WCFILHDR FRAMED): *
      *   BUY       : STREET 'STRT' -> CUSTOMER LOCATION  (+QTY)       *
      *   SELL / SS : CUSTOMER LOCATION -> STREET 'STRT'  (-QTY)       *
      *   LOCATION  : FED FOR TREASURIES (TS), ELSE DTC (CNS AND DVP   *
      *               BOTH SETTLE BOOK-ENTRY AT THE DEPOSITORY).       *
      *   BYIN      : BUY-IN CLOSE OF A FAIL, ON THE FAIL ACCOUNT -    *
      *               LEG 1 RECEIPT STRT -> LOC, LEG 2 DELIVERY LOC -> *
      *               STRT (NET ZERO; THE CUSTOMER IS NOT TOUCHED).    *
      * ONE DOUBLE-ENTRY MOVEMENT PER TRADE ON WCL.CUS.LOCMOVE.KSDS    *
      * (CUS-BR-002, RUN ID + SOURCE REFERENCE); AN EXISTING MOVEMENT  *
      * IS NOT POSTED AGAIN (RERUN-SAFE). A DELIVERY LARGER THAN THE   *
      * LOCATED QUANTITY IS STILL POSTED (STL HAS ALREADY DELIVERED)   *
      * AND RAISES CUS-BR-001 (RC 4) SO THE STOCK-RECORD PROOF BREAK   *
      * IS EXPLAINED.                                                  *
      * I-O  : CUSLOCN, CUSMOVE (KSDS)  IN: SETTLED(0)                 *
      * RULES: CUS-BR-001, CUS-BR-002, CUS-BR-003                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB1100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT STL-FILE     ASSIGN TO SETTLED
               ORGANIZATION IS SEQUENTIAL.
           SELECT LOC-FILE     ASSIGN TO CUSLOCN
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS LCF-KEY FILE STATUS IS WS-FS-LC.
           SELECT MOVE-FILE    ASSIGN TO CUSMOVE
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS MVF-KEY FILE STATUS IS WS-FS-MV.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  STL-FILE RECORDING MODE F.
       01  STL-REC                      PIC X(3000).
       FD  LOC-FILE.
       01  LCF-REC.
           05  LCF-KEY                  PIC X(26).
           05  FILLER                   PIC X(94).
       FD  MOVE-FILE.
       01  MVF-REC.
           05  MVF-KEY                  PIC X(21).
           05  FILLER                   PIC X(99).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CUSCLOCN.
       COPY CUSCMOVE.
       01  WS-FS-LC                     PIC X(2).
       01  WS-FS-MV                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-LOC                       PIC X(4).
       01  WS-DELTA                     PIC S9(13)V9(4) COMP-3.
       01  WS-E-QTY                     PIC -(9)9.9999.
       01  WS-CNT.
           05  WS-POSTED                PIC 9(7) VALUE 0.
           05  WS-ALREADY               PIC 9(7) VALUE 0.
           05  WS-NEWLOC                PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB1100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT STL-FILE
           OPEN I-O LOC-FILE MOVE-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-LC NOT = '00' OR WS-FS-MV NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CUSLOCN / CUSMOVE'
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
           DISPLAY 'CUSB1100 SETTLED READ ' WS-READ-CNT
                   ' POSTED ' WS-POSTED ' ALREADY POSTED ' WS-ALREADY
                   ' NEW LOCATIONS ' WS-NEWLOC
           MOVE WS-POSTED TO WS-CTL-COUNT
           CLOSE STL-FILE LOC-FILE MOVE-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CUS-BR-002 ONE DOUBLE-ENTRY MOVEMENT PER SETTLED TRADE
       1000-ONE-TRADE.
           IF TR-STL-STATUS NOT = 'ST'
               MOVE 'CUS-BR-002' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-STL-STATUS' TO ER-FIELD-NAME
               MOVE TR-STL-STATUS TO ER-FIELD-VALUE
               MOVE 'SETTLED FEED RECORD NOT IN STATUS ST - NOT POSTED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE TR-TRADE-ID TO MV-SOURCE-REF
           MOVE 1 TO MV-LEG
           MOVE MV-KEY TO MVF-KEY
           READ MOVE-FILE
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-MV = '00'
               ADD 1 TO WS-ALREADY
               EXIT PARAGRAPH
           END-IF
           IF TR-ASSET-CLASS = 'TS'
               MOVE 'FED ' TO WS-LOC
           ELSE
               MOVE 'DTC ' TO WS-LOC
           END-IF
           INITIALIZE CUS-MOVE-REC
           MOVE TR-TRADE-ID    TO MV-SOURCE-REF
           MOVE 1              TO MV-LEG
           MOVE 'STL '         TO MV-SOURCE
           MOVE TR-ACCOUNT-NO  TO MV-ACCOUNT-NO
           MOVE TR-SECURITY-ID TO MV-SECURITY-ID
           MOVE TR-FILLED-QTY  TO MV-QTY
           MOVE RX-BUS-DATE    TO MV-BUS-DATE
           MOVE TR-SETTLE-METHOD TO MV-SETTLE-METHOD
           MOVE RX-RUN-ID      TO MV-RUN-ID
           IF TR-SETTLE-METHOD = 'BYIN'
               PERFORM 1050-BUYIN-LEGS
               EXIT PARAGRAPH
           END-IF
           IF TR-SIDE = 'B '
               MOVE 'STRT' TO MV-FROM-LOC
               MOVE WS-LOC TO MV-TO-LOC
               MOVE TR-FILLED-QTY TO WS-DELTA
           ELSE
               MOVE WS-LOC TO MV-FROM-LOC
               MOVE 'STRT' TO MV-TO-LOC
               COMPUTE WS-DELTA = 0 - TR-FILLED-QTY
           END-IF
           PERFORM 1100-APPLY-LOCATION
           PERFORM 1300-WRITE-MOVE
           ADD 1 TO WS-POSTED
           ADD TR-FILLED-QTY TO WS-CTL-AMOUNT.
      *> RULE CUS-BR-002 BUY-IN CLOSE: RECEIPT THEN DELIVERY, NET ZERO
       1050-BUYIN-LEGS.
           MOVE 'BYIN' TO MV-SOURCE
           MOVE 'STRT' TO MV-FROM-LOC
           MOVE WS-LOC TO MV-TO-LOC
           MOVE TR-FILLED-QTY TO WS-DELTA
           PERFORM 1100-APPLY-LOCATION
           PERFORM 1300-WRITE-MOVE
           MOVE 2 TO MV-LEG
           MOVE WS-LOC TO MV-FROM-LOC
           MOVE 'STRT' TO MV-TO-LOC
           COMPUTE WS-DELTA = 0 - TR-FILLED-QTY
           PERFORM 1100-APPLY-LOCATION
           PERFORM 1300-WRITE-MOVE
           ADD 1 TO WS-POSTED
           ADD TR-FILLED-QTY TO WS-CTL-AMOUNT.
       1300-WRITE-MOVE.
           MOVE CUS-MOVE-REC TO MVF-REC
           WRITE MVF-REC
           IF WS-FS-MV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CUSMOVE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT
           MOVE WS-DELTA TO WS-E-QTY
           DISPLAY 'CUSB1100 MOVE ' TR-TRADE-ID ' ' MV-LEG ' '
                   TR-ACCOUNT-NO ' ' TR-SECURITY-ID ' ' MV-FROM-LOC
                   ' -> ' MV-TO-LOC ' ' WS-E-QTY ' ' MV-SOURCE.
      *> RULE CUS-BR-001 A DELIVERY MAY NOT EXCEED THE LOCATED QUANTITY
       1100-APPLY-LOCATION.
           INITIALIZE CUS-LOCATION-REC
           MOVE TR-ACCOUNT-NO  TO CL-ACCOUNT-NO
           MOVE TR-SECURITY-ID TO CL-SECURITY-ID
           MOVE WS-LOC         TO CL-LOCATION
           MOVE CL-KEY TO LCF-KEY
           READ LOC-FILE INTO CUS-LOCATION-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-LC = '00'
               ADD WS-DELTA TO CL-QTY
               PERFORM 1200-CHECK-NEGATIVE
               MOVE CUS-LOCATION-REC TO LCF-REC
               REWRITE LCF-REC
           ELSE
               INITIALIZE CUS-LOCATION-REC
               MOVE TR-ACCOUNT-NO  TO CL-ACCOUNT-NO
               MOVE TR-SECURITY-ID TO CL-SECURITY-ID
               MOVE WS-LOC         TO CL-LOCATION
               MOVE WS-DELTA       TO CL-QTY
               MOVE 'N'            TO CL-RESTRICTED
               MOVE SPACES         TO CL-REASON
               PERFORM 1200-CHECK-NEGATIVE
               MOVE CUS-LOCATION-REC TO LCF-REC
               WRITE LCF-REC
               ADD 1 TO WS-NEWLOC
           END-IF
           IF WS-FS-LC NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CUSLOCN' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-CHECK-NEGATIVE.
           IF CL-QTY < 0
               MOVE 'CUS-BR-001' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'CL-QTY' TO ER-FIELD-NAME
               MOVE CL-QTY TO WS-E-QTY
               MOVE WS-E-QTY TO ER-FIELD-VALUE
               MOVE 'DELIVERY EXCEEDS LOCATED QTY - STOCK RECORD BREAK'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       COPY WCPSTD.
