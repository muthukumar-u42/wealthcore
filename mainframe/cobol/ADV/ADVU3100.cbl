      *================================================================*
      * ADVU3100 - PAYOUT GRID LOOKUP                                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVGLKP STEP GL010, DAILY AFTER THE ADVISOR RECEIVABLE.   *
      * ADV-BR-020 GRID-2026 BY T12:                                   *
      *   < 250,000 -> 30%; 250,000-499,999 -> 35%;                    *
      *   500,000-999,999 -> 40%; >= 1,000,000 -> 45%.                 *
      * ADV-BR-021: THE RATE FOR THE MONTH IS THE GRID RATE FOR T12    *
      * AT THE START OF THE MONTH.                                     *
      * FOR EACH ADVISOR, READ AM-GRID-ID AND AM-T12-PROD AND SELECT   *
      * THE HIGHEST TIER WHOSE FLOOR IS <= T12, THE SAME RULE USED BY  *
      * ADVU3200 FOR THE START RATE.                                   *
      *   RATE  GRID FOUND AND A TIER SELECTED;                        *
      *   NOGD  GRID MISSING OR THE GRID HAS NO TIERS.                 *
      * ONE GL RECORD PER ADVISOR TO GLRAW AND WCL.ADV.GLKPCUR,        *
      * FRAMED HD/TL. NO MASTER IS UPDATED.                            *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVU3100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT GRID-FILE    ASSIGN TO ADVGRID
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS GRF-KEY FILE STATUS IS WS-FS-GR.
           SELECT RAW-FILE     ASSIGN TO GLRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO GLKPCUR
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
       COPY ADVCGLKP.
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-GR                     PIC X(2).
       01  WS-AM-EOF                    PIC X(1) VALUE 'N'.
       01  WS-I                         PIC 9(4).
       01  WS-TIER                      PIC 9(1) VALUE 0.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-C-OUT                     PIC 9(7) VALUE 0.
       01  WS-C-RATE                    PIC 9(7) VALUE 0.
       01  WS-C-NOGD                    PIC 9(7) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVU3100' TO WS-PGM-ID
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
           DISPLAY 'ADVU3100 GRID LOOKUP ' RX-BUS-DATE
                   ' ADVISORS ' WS-C-OUT
                   ' RATE ' WS-C-RATE
                   ' NO GRID ' WS-C-NOGD
           CLOSE ADVM-FILE GRID-FILE RAW-FILE CUR-FILE
                 REJECT-FILE AUDHIST-FILE
           MOVE WS-C-OUT TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE.
           INITIALIZE ADV-GRID-LOOKUP-REC
           MOVE 'GL' TO GL-REC-TYPE
           MOVE AM-ADVISOR-ID TO GL-ADVISOR-ID
           MOVE AM-GRID-ID TO GL-GRID-ID
           MOVE AM-T12-PROD TO GL-T12
           MOVE RX-BUS-DATE TO GL-BUS-DATE
           MOVE RX-RUN-ID TO GL-RUN-ID
           MOVE 0 TO GL-FLOOR GL-RATE GL-TIER
           MOVE AM-GRID-ID TO GRF-KEY
           READ GRID-FILE INTO ADV-GRID-REC
               INVALID KEY
                   MOVE 'NOGD' TO GL-RESULT
                   MOVE '2' TO GL-SORT-SEQ
                   ADD 1 TO WS-C-NOGD
               NOT INVALID KEY
                   PERFORM 2100-LOOKUP
           END-READ
           WRITE RAW-OUT FROM ADV-GRID-LOOKUP-REC
           WRITE CUR-OUT FROM ADV-GRID-LOOKUP-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-OUT.
       2100-LOOKUP.
           IF GR-TIER-CNT = 0
               MOVE 'NOGD' TO GL-RESULT
               MOVE '2' TO GL-SORT-SEQ
               ADD 1 TO WS-C-NOGD
           ELSE
               MOVE 1 TO WS-TIER
               MOVE GR-TIER-FLOOR(1) TO GL-FLOOR
               MOVE GR-TIER-RATE(1) TO GL-RATE
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > GR-TIER-CNT
                   IF AM-T12-PROD >= GR-TIER-FLOOR(WS-I)
                       MOVE WS-I TO WS-TIER
                       MOVE GR-TIER-FLOOR(WS-I) TO GL-FLOOR
                       MOVE GR-TIER-RATE(WS-I) TO GL-RATE
                   END-IF
               END-PERFORM
               MOVE WS-TIER TO GL-TIER
               MOVE 'RATE' TO GL-RESULT
               MOVE '1' TO GL-SORT-SEQ
               ADD 1 TO WS-C-RATE
           END-IF.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'GRIDLOOK'    TO FH-CTL-FILE-ID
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
           MOVE 'GRIDLOOK'    TO FH-CTL-FILE-ID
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
