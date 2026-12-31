      *================================================================*
      * ADVU3300 - DISCOUNT AND SMALL-TICKET HAIRCUT                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVHAIR STEP HR010, DAILY AFTER THE GRID LOOKUP.          *
      * ADV-BR-016: DISCOUNT > 30% OF THE SCHEDULE COMMISSION          *
      * (CHARGED + DISCOUNT) REDUCES THE PAYOUT RATE BY 5 POINTS.      *
      * ADV-BR-017: COMMISSION < 50 PAYS THE 20% FLAT RATE RATHER      *
      * THAN THE GRID RATE. A SMALL-TICKET LEG IS NOT ALSO HAIRCUT.    *
      * READS PRODUCTION LEGS OF THE PRIOR COMPENSATION MONTH.         *
      * BASE RATE IS THE GRID RATE FOR THE ADVISOR T12 (ADV-BR-021).   *
      *   SMLL  COMMISSION LEG, 0 < ABS(COMMISSION) < LIMIT;           *
      *   HAIR  DISCOUNT ABOVE THE GRID HAIRCUT PERCENT;               *
      *   GRID  OTHERWISE;                                             *
      *   NOGD  ADVISOR OR GRID NOT FOUND.                             *
      * ONE HR RECORD PER LEG TO HRRAW AND WCL.ADV.HAIRCUR, FRAMED.    *
      * PRODUCTION IS NOT UPDATED.                                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVU3300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT GRID-FILE    ASSIGN TO ADVGRID
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS GRF-KEY FILE STATUS IS WS-FS-GR.
           SELECT RAW-FILE     ASSIGN TO HRRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO HAIRCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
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
       COPY ADVCPROD.
       COPY ADVCADVM.
       COPY ADVCGRID.
       COPY ADVCHAIR.
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-GR                     PIC X(2).
       01  WS-PR-EOF                    PIC X(1) VALUE 'N'.
       01  WS-I                         PIC 9(4).
       01  WS-YYYY                      PIC 9(4).
       01  WS-MM                        PIC 9(2).
       01  WS-ASOF                      PIC 9(6).
       01  WS-GRID                      PIC S9(1)V9(4) COMP-3.
       01  WS-ABS-COMM                  PIC S9(9)V99 COMP-3.
       01  WS-ABS-DISC                  PIC S9(9)V99 COMP-3.
       01  WS-SCHED                     PIC S9(9)V99 COMP-3.
       01  WS-DISC-PCT                  PIC S9(3)V9(4) COMP-3.
       01  WS-OK                        PIC X(1).
       01  WS-C-OUT                     PIC 9(7) VALUE 0.
       01  WS-C-GRID                    PIC 9(7) VALUE 0.
       01  WS-C-SMLL                    PIC 9(7) VALUE 0.
       01  WS-C-HAIR                    PIC 9(7) VALUE 0.
       01  WS-C-NOGD                    PIC 9(7) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVU3300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PROD-FILE ADVM-FILE GRID-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-AM NOT = '00'
              OR WS-FS-GR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD/ADVMAST/ADVGRID'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE(1:4) TO WS-YYYY
           MOVE RX-BUS-DATE(5:2) TO WS-MM
           IF WS-MM = 1
               SUBTRACT 1 FROM WS-YYYY
               MOVE 12 TO WS-MM
           ELSE
               SUBTRACT 1 FROM WS-MM
           END-IF
           COMPUTE WS-ASOF = WS-YYYY * 100 + WS-MM
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-PR-EOF = 'Y'
               READ PROD-FILE INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-PR-EOF
               END-READ
               IF WS-PR-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF PD-PERIOD = WS-ASOF
                       PERFORM 2000-ONE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'ADVU3300 HAIRCUT ' RX-BUS-DATE
                   ' AS-OF ' WS-ASOF
                   ' LEGS ' WS-C-OUT
                   ' GRID ' WS-C-GRID
                   ' SMALL ' WS-C-SMLL
                   ' HAIRCUT ' WS-C-HAIR
                   ' NO GRID ' WS-C-NOGD
           CLOSE PROD-FILE ADVM-FILE GRID-FILE RAW-FILE CUR-FILE
                 REJECT-FILE AUDHIST-FILE
           MOVE WS-C-OUT TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE.
           INITIALIZE ADV-HAIRCUT-REC
           MOVE 'HR' TO HC-REC-TYPE
           MOVE PD-ADVISOR-ID TO HC-ADVISOR-ID
           MOVE PD-PERIOD TO HC-PERIOD
           MOVE PD-TRADE-ID TO HC-TRADE-ID
           MOVE PD-LEG-NO TO HC-LEG-NO
           MOVE PD-SOURCE TO HC-SOURCE
           MOVE PD-TRADE-COMMISSION TO HC-COMMISSION
           MOVE PD-DISCOUNT-AMT TO HC-DISCOUNT
           MOVE RX-BUS-DATE TO HC-BUS-DATE
           MOVE RX-RUN-ID TO HC-RUN-ID
           MOVE 0 TO HC-DISC-PCT HC-GRID-RATE HC-RATE
           MOVE 'N' TO WS-OK
           MOVE PD-ADVISOR-ID TO AMF-KEY
           READ ADVM-FILE INTO ADV-ADVISOR-REC
               INVALID KEY
                   CONTINUE
               NOT INVALID KEY
                   MOVE AM-GRID-ID TO GRF-KEY
                   READ GRID-FILE INTO ADV-GRID-REC
                       INVALID KEY
                           CONTINUE
                       NOT INVALID KEY
                           MOVE 'Y' TO WS-OK
                   END-READ
           END-READ
           IF WS-OK = 'N'
               MOVE 'NOGD' TO HC-RESULT
               MOVE '4' TO HC-SORT-SEQ
               ADD 1 TO WS-C-NOGD
           ELSE
               PERFORM 2100-RATE
           END-IF
           WRITE RAW-OUT FROM ADV-HAIRCUT-REC
           WRITE CUR-OUT FROM ADV-HAIRCUT-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-OUT.
       2100-RATE.
           MOVE GR-TIER-RATE(1) TO WS-GRID
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > GR-TIER-CNT
               IF AM-T12-PROD >= GR-TIER-FLOOR(WS-I)
                   MOVE GR-TIER-RATE(WS-I) TO WS-GRID
               END-IF
           END-PERFORM
           MOVE WS-GRID TO HC-GRID-RATE
           MOVE WS-GRID TO HC-RATE
           MOVE PD-TRADE-COMMISSION TO WS-ABS-COMM
           IF WS-ABS-COMM < 0
               COMPUTE WS-ABS-COMM = 0 - WS-ABS-COMM
           END-IF
           MOVE PD-DISCOUNT-AMT TO WS-ABS-DISC
           IF WS-ABS-DISC < 0
               COMPUTE WS-ABS-DISC = 0 - WS-ABS-DISC
           END-IF
           COMPUTE WS-SCHED = WS-ABS-COMM + WS-ABS-DISC
           IF WS-SCHED > 0 AND WS-ABS-DISC > 0
               COMPUTE WS-DISC-PCT ROUNDED =
                   WS-ABS-DISC * 100 / WS-SCHED
               MOVE WS-DISC-PCT TO HC-DISC-PCT
           END-IF
           IF PD-SOURCE = 'COMM'
              AND GR-SMALL-TICKET-LIMIT > 0
              AND WS-ABS-COMM > 0
              AND WS-ABS-COMM < GR-SMALL-TICKET-LIMIT
               MOVE GR-SMALL-TICKET-RATE TO HC-RATE
               MOVE 'SMLL' TO HC-RESULT
               MOVE '2' TO HC-SORT-SEQ
               ADD 1 TO WS-C-SMLL
           ELSE
               IF WS-ABS-DISC > 0
                  AND HC-DISC-PCT > GR-HAIRCUT-DISC-PCT
                   SUBTRACT GR-HAIRCUT-RATE FROM HC-RATE
                   IF HC-RATE < 0
                       MOVE 0 TO HC-RATE
                   END-IF
                   MOVE 'HAIR' TO HC-RESULT
                   MOVE '3' TO HC-SORT-SEQ
                   ADD 1 TO WS-C-HAIR
               ELSE
                   MOVE 'GRID' TO HC-RESULT
                   MOVE '1' TO HC-SORT-SEQ
                   ADD 1 TO WS-C-GRID
               END-IF
           END-IF.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'HAIRCUT '    TO FH-CTL-FILE-ID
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
           MOVE 'HAIRCUT '    TO FH-CTL-FILE-ID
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
           MOVE '5' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
