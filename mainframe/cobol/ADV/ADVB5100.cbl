      *================================================================*
      * ADVB5100 - DEFERRAL AND VESTING                                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVDEFC STEP DF010, DAILY AFTER THE PAYROLL FILE.         *
      * ADV-BR-050: 10% OF MONTHLY PAYOUT ABOVE 20,000 IS DEFERRED,    *
      * VESTING 3 YEARS CLIFF FROM THE END OF THE PLAN YEAR.           *
      * READS EVERY STORED PAYOUT AND SUMS PO-DEFERRED BY ADVISOR AND  *
      * PLAN YEAR (YEAR OF THE COMPENSATION PERIOD).                   *
      * VEST DATE = 31 DECEMBER OF PLAN YEAR + 3.                      *
      *   VEST WHEN THE BUSINESS DATE IS ON OR AFTER THE VEST DATE;    *
      *   TERM WHEN THE ADVISOR HAS A TERMINATION DATE ON OR BEFORE    *
      *        THE BUSINESS DATE AND THE BALANCE IS NOT YET VESTED;    *
      *   UNVS OTHERWISE.                                              *
      * THE MASTER HAS NO VOLUNTARY-TERMINATION FLAG, SO TERM IS       *
      * REPORTED AND THE BALANCE IS NOT FORFEITED.                     *
      * ONE DF RECORD PER ADVISOR AND PLAN YEAR TO DFRAW AND           *
      * WCL.ADV.DEFCCUR, FRAMED HD/TL. NO MASTER IS UPDATED.           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB5100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PAYO-FILE    ASSIGN TO PAYOUT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS POF-KEY FILE STATUS IS WS-FS-PO.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT RAW-FILE     ASSIGN TO DFRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO DEFCCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PAYO-FILE.
       01  POF-REC.
           05  POF-KEY                  PIC X(14).
           05  FILLER                   PIC X(186).
       FD  ADVM-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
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
       COPY ADVCPAYO.
       COPY ADVCADVM.
       COPY ADVCDEFR.
       01  WS-FS-PO                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-PO-EOF                    PIC X(1) VALUE 'N'.
       01  WS-FOUND                     PIC X(1).
       01  WS-I                         PIC 9(4).
       01  WS-N                         PIC 9(4) VALUE 0.
       01  WS-YEAR                      PIC 9(4).
       01  WS-VEST                      PIC 9(8).
       01  WS-TERM                      PIC 9(8).
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-TAB.
           05  WS-E OCCURS 500.
               10  WT-ADV               PIC X(8).
               10  WT-YEAR              PIC 9(4).
               10  WT-AMT               PIC S9(11)V99 COMP-3.
       01  WS-C-OUT                     PIC 9(7) VALUE 0.
       01  WS-C-UNVS                    PIC 9(7) VALUE 0.
       01  WS-C-VEST                    PIC 9(7) VALUE 0.
       01  WS-C-TERM                    PIC 9(7) VALUE 0.
       01  WS-T-AMT                     PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB5100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PAYO-FILE ADVM-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PO NOT = '00' OR WS-FS-AM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PAYOUT/ADVMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-PO-EOF = 'Y'
               READ PAYO-FILE INTO ADV-PAYOUT-REC
                   AT END MOVE 'Y' TO WS-PO-EOF
               END-READ
               IF WS-PO-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF PO-DEFERRED > 0
                       PERFORM 2000-ACCUMULATE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               PERFORM 3000-WRITE-ONE
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB5100 DEFERRAL ' RX-BUS-DATE
                   ' BALANCES ' WS-C-OUT
                   ' UNVESTED ' WS-C-UNVS
                   ' VESTED ' WS-C-VEST
                   ' TERMINATED ' WS-C-TERM
           MOVE WS-T-AMT TO WS-ED-AMT
           DISPLAY 'ADVB5100 DEFERRED BALANCE ' WS-ED-AMT
           CLOSE PAYO-FILE ADVM-FILE RAW-FILE CUR-FILE
                 REJECT-FILE AUDHIST-FILE
           MOVE WS-T-AMT TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ACCUMULATE.
           MOVE PO-PERIOD(1:4) TO WS-YEAR
           MOVE 'N' TO WS-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               IF WT-ADV(WS-I) = PO-ADVISOR-ID
                  AND WT-YEAR(WS-I) = WS-YEAR
                   ADD PO-DEFERRED TO WT-AMT(WS-I)
                   MOVE 'Y' TO WS-FOUND
               END-IF
           END-PERFORM
           IF WS-FOUND = 'N' AND WS-N < 500
               ADD 1 TO WS-N
               MOVE PO-ADVISOR-ID TO WT-ADV(WS-N)
               MOVE WS-YEAR TO WT-YEAR(WS-N)
               MOVE PO-DEFERRED TO WT-AMT(WS-N)
           END-IF.
       3000-WRITE-ONE.
           INITIALIZE ADV-DEFERRAL-REC
           MOVE 'DF' TO DF-REC-TYPE
           MOVE WT-ADV(WS-I) TO DF-ADVISOR-ID
           MOVE WT-YEAR(WS-I) TO DF-PLAN-YEAR
           MOVE WT-AMT(WS-I) TO DF-DEFERRED
           COMPUTE DF-VEST-DATE = (WT-YEAR(WS-I) + 3) * 10000 + 1231
           MOVE RX-BUS-DATE TO DF-BUS-DATE
           MOVE RX-RUN-ID TO DF-RUN-ID
           MOVE 0 TO WS-TERM
           MOVE WT-ADV(WS-I) TO AMF-KEY
           READ ADVM-FILE INTO ADV-ADVISOR-REC
               NOT INVALID KEY
                   IF AM-TERM-DATE NUMERIC
                       MOVE AM-TERM-DATE TO WS-TERM
                   END-IF
           END-READ
           MOVE WS-TERM TO DF-TERM-DATE
           MOVE DF-VEST-DATE TO WS-VEST
           IF RX-BUS-DATE >= WS-VEST
               MOVE 'VEST' TO DF-RESULT
               MOVE '2' TO DF-SORT-SEQ
               ADD 1 TO WS-C-VEST
           ELSE
               IF WS-TERM NOT = 0 AND WS-TERM <= RX-BUS-DATE
                   MOVE 'TERM' TO DF-RESULT
                   MOVE '3' TO DF-SORT-SEQ
                   ADD 1 TO WS-C-TERM
               ELSE
                   MOVE 'UNVS' TO DF-RESULT
                   MOVE '1' TO DF-SORT-SEQ
                   ADD 1 TO WS-C-UNVS
               END-IF
           END-IF
           WRITE RAW-OUT FROM ADV-DEFERRAL-REC
           WRITE CUR-OUT FROM ADV-DEFERRAL-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-OUT
           ADD WT-AMT(WS-I) TO WS-T-AMT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'DEFERRAL'    TO FH-CTL-FILE-ID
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
           MOVE 'DEFERRAL'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-OUT      TO FH-CTL-COUNT
           MOVE WS-T-AMT      TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
