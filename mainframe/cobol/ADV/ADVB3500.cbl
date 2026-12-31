      *================================================================*
      * ADVB3500 - BONUS CALCULATION                                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVBONS STEP BN010, DAILY AFTER THE FEE-REFUND CLAWBACK.  *
      * ADV-BR-031: >= 10 YEARS OF SERVICE ADDS 1 PERCENTAGE POINT     *
      * TO THE GRID RATE, CAPPED AT 46%.                               *
      * ADV-BR-030: NET NEW ASSETS IN THE CALENDAR YEAR >= 5,000,000   *
      * -> 1% OF T12 AT YEAR END; >= 10,000,000 -> 2%.                 *
      * NO NET-NEW-ASSETS SOURCE EXISTS, SO THE GROWTH BONUS IS 0,     *
      * THE SAME TREATMENT AS THE CONTROL ENGINE ADVB3800.             *
      * ONE BN RECORD PER ADVISOR TO BNRAW AND WCL.ADV.BONSCUR,        *
      * FRAMED HD/TL. NO MASTER IS UPDATED.                            *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB3500.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT GRID-FILE    ASSIGN TO ADVGRID
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS GRF-KEY FILE STATUS IS WS-FS-GR.
           SELECT RAW-FILE     ASSIGN TO BNRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO BONSCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ADVM-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  GRID-FILE.
       01  GRF-REC.
           05  GRF-KEY                  PIC X(10).
           05  FILLER                   PIC X(150).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(150).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY ADVCADVM.
       COPY ADVCGRID.
       COPY ADVCBONS.
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-GR                     PIC X(2).
       01  WS-AM-EOF                    PIC X(1) VALUE 'N'.
       01  WS-I                         PIC 9(4).
       01  WS-GRID                      PIC S9(1)V9(4) COMP-3.
       01  WS-C-OUT                     PIC 9(7) VALUE 0.
       01  WS-C-NONE                    PIC 9(7) VALUE 0.
       01  WS-C-SERV                    PIC 9(7) VALUE 0.
       01  WS-C-NOGD                    PIC 9(7) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB3500' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ADVM-FILE GRID-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AM NOT = '00' OR WS-FS-GR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVMAST/ADVGRID'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-AM-EOF = 'Y'
               READ ADVM-FILE INTO ADV-ADVISOR-REC
                   AT END MOVE 'Y' TO WS-AM-EOF
               END-READ
               IF WS-AM-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-ONE
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB3500 BONUS ' RX-BUS-DATE
                   ' ADVISORS ' WS-C-OUT
                   ' NONE ' WS-C-NONE
                   ' SERVICE ' WS-C-SERV
                   ' NO GRID ' WS-C-NOGD
           CLOSE ADVM-FILE GRID-FILE RAW-FILE CUR-FILE
                 REJECT-FILE AUDHIST-FILE
           MOVE WS-C-OUT TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE.
           INITIALIZE ADV-BONUS-REC
           MOVE 'BN' TO BN-REC-TYPE
           MOVE AM-ADVISOR-ID TO BN-ADVISOR-ID
           MOVE AM-SERVICE-YEARS TO BN-SERVICE-YEARS
           MOVE AM-T12-PROD TO BN-T12
           MOVE 0 TO BN-NNA BN-GROWTH-PCT BN-GROWTH-BONUS
           MOVE RX-BUS-DATE TO BN-BUS-DATE
           MOVE RX-RUN-ID TO BN-RUN-ID
           MOVE AM-GRID-ID TO GRF-KEY
           READ GRID-FILE INTO ADV-GRID-REC
               INVALID KEY
                   MOVE 'NOGD' TO BN-RESULT
                   MOVE '3' TO BN-SORT-SEQ
                   ADD 1 TO WS-C-NOGD
               NOT INVALID KEY
                   PERFORM 2100-BONUS
           END-READ
           WRITE RAW-OUT FROM ADV-BONUS-REC
           WRITE CUR-OUT FROM ADV-BONUS-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-OUT.
       2100-BONUS.
           IF GR-TIER-CNT = 0
               MOVE 'NOGD' TO BN-RESULT
               MOVE '3' TO BN-SORT-SEQ
               ADD 1 TO WS-C-NOGD
               EXIT PARAGRAPH
           END-IF
           MOVE GR-TIER-RATE(1) TO WS-GRID
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > GR-TIER-CNT
               IF AM-T12-PROD >= GR-TIER-FLOOR(WS-I)
                   MOVE GR-TIER-RATE(WS-I) TO WS-GRID
               END-IF
           END-PERFORM
           MOVE WS-GRID TO BN-GRID-RATE
           MOVE 0 TO BN-SERVICE-RATE
           IF AM-SERVICE-YEARS >= 10
               MOVE 0.01 TO BN-SERVICE-RATE
           END-IF
           COMPUTE BN-ADJ-RATE = WS-GRID + BN-SERVICE-RATE
           IF BN-ADJ-RATE > 0.46
               MOVE 0.46 TO BN-ADJ-RATE
               COMPUTE BN-SERVICE-RATE = 0.46 - WS-GRID
               IF BN-SERVICE-RATE < 0
                   MOVE 0 TO BN-SERVICE-RATE
               END-IF
           END-IF
           IF BN-SERVICE-RATE > 0
               MOVE 'SERV' TO BN-RESULT
               MOVE '2' TO BN-SORT-SEQ
               ADD 1 TO WS-C-SERV
           ELSE
               MOVE 'NONE' TO BN-RESULT
               MOVE '1' TO BN-SORT-SEQ
               ADD 1 TO WS-C-NONE
           END-IF.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'BONUS   '    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '0' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'BONUS   '    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-OUT      TO FH-CTL-COUNT
           MOVE 0             TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
