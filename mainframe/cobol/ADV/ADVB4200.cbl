      *================================================================*
      * ADVB4200 - ADVISOR RECEIVABLE                                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVRECV STEP RV010, DAILY AFTER DEFERRAL AND VESTING.     *
      * ADV-BR-041: IF NET PAYOUT WOULD GO NEGATIVE, THE PAYOUT IS     *
      * ZERO AND THE SHORTFALL IS AN ADVISOR RECEIVABLE, RECOVERED     *
      * OVER AT MOST 3 MONTHS.                                         *
      * READS STORED PAYOUTS WITH PO-RECEIVABLE > 0. THE AS-OF         *
      * COMPENSATION MONTH IS THE PRIOR CALENDAR MONTH OF THE          *
      * BUSINESS DATE (THE MONTH JADVPAYC PAYS ON BD+3).               *
      * MONTHS = AS-OF PERIOD - ORIGIN PERIOD.                         *
      *   0      NEW, NOTHING RECOVERED YET;                           *
      *   1 OR 2 RECV, RECOVERED = MONTHS X ROUND(RECEIVABLE / 3);     *
      *   3+     DONE, RECOVERED = RECEIVABLE.                         *
      * THE THIRD INSTALMENT IS THE REMAINDER.                         *
      * ONE RV RECORD PER RECEIVABLE TO RVRAW AND WCL.ADV.RECVCUR,     *
      * FRAMED HD/TL. THE STORED PAYOUT IS NOT UPDATED.                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB4200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PAYO-FILE    ASSIGN TO PAYOUT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS POF-KEY FILE STATUS IS WS-FS-PO.
           SELECT RAW-FILE     ASSIGN TO RVRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO RECVCUR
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
       COPY ADVCRECV.
       01  WS-FS-PO                     PIC X(2).
       01  WS-PO-EOF                    PIC X(1) VALUE 'N'.
       01  WS-YYYY                      PIC 9(4).
       01  WS-MM                        PIC 9(2).
       01  WS-ASOF                      PIC 9(6).
       01  WS-MONTHS                    PIC S9(5) COMP.
       01  WS-AY                        PIC 9(4).
       01  WS-AM                        PIC 9(2).
       01  WS-OY                        PIC 9(4).
       01  WS-OM                        PIC 9(2).
       01  WS-INST                      PIC S9(9)V99 COMP-3.
       01  WS-TWO                       PIC S9(9)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-C-OUT                     PIC 9(7) VALUE 0.
       01  WS-C-NEW                     PIC 9(7) VALUE 0.
       01  WS-C-RECV                    PIC 9(7) VALUE 0.
       01  WS-C-DONE                    PIC 9(7) VALUE 0.
       01  WS-T-REM                     PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB4200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PAYO-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PO NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PAYOUT' TO RX-ABEND-REASON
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
           PERFORM UNTIL WS-PO-EOF = 'Y'
               READ PAYO-FILE INTO ADV-PAYOUT-REC
                   AT END MOVE 'Y' TO WS-PO-EOF
               END-READ
               IF WS-PO-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF PO-RECEIVABLE > 0
                       PERFORM 2000-ONE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB4200 RECEIVABLE ' RX-BUS-DATE
                   ' AS-OF ' WS-ASOF
                   ' RECEIVABLES ' WS-C-OUT
           DISPLAY 'ADVB4200 NEW ' WS-C-NEW
                   ' RECOVERING ' WS-C-RECV
                   ' RECOVERED ' WS-C-DONE
           MOVE WS-T-REM TO WS-ED-AMT
           DISPLAY 'ADVB4200 REMAINING ' WS-ED-AMT
           CLOSE PAYO-FILE RAW-FILE CUR-FILE REJECT-FILE
                 AUDHIST-FILE
           MOVE WS-T-REM TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE.
           INITIALIZE ADV-RECEIVABLE-REC
           MOVE 'RV' TO RV-REC-TYPE
           MOVE PO-ADVISOR-ID TO RV-ADVISOR-ID
           MOVE PO-PERIOD TO RV-ORIG-PERIOD
           MOVE WS-ASOF TO RV-ASOF-PERIOD
           MOVE PO-RECEIVABLE TO RV-RECEIVABLE
           MOVE RX-BUS-DATE TO RV-BUS-DATE
           MOVE RX-RUN-ID TO RV-RUN-ID
      *    Integer year and month: a plain / keeps decimals, so a
      *    December origin would not count a full three months.
           DIVIDE WS-ASOF BY 100 GIVING WS-AY REMAINDER WS-AM
           DIVIDE PO-PERIOD BY 100 GIVING WS-OY REMAINDER WS-OM
           COMPUTE WS-MONTHS =
               (WS-AY * 12 + WS-AM) - (WS-OY * 12 + WS-OM)
           IF WS-MONTHS < 0
               MOVE 0 TO WS-MONTHS
           END-IF
           MOVE WS-MONTHS TO RV-MONTHS
           COMPUTE WS-INST ROUNDED = PO-RECEIVABLE / 3
           EVALUATE TRUE
               WHEN WS-MONTHS <= 0
                   MOVE 0 TO RV-INSTALMENT RV-RECOVERED
                   MOVE PO-RECEIVABLE TO RV-REMAINING
                   MOVE 'NEW' TO RV-RESULT
                   MOVE '1' TO RV-SORT-SEQ
                   ADD 1 TO WS-C-NEW
               WHEN WS-MONTHS = 1 OR WS-MONTHS = 2
                   MOVE WS-INST TO RV-INSTALMENT
                   COMPUTE RV-RECOVERED = WS-MONTHS * WS-INST
                   COMPUTE RV-REMAINING =
                       PO-RECEIVABLE - RV-RECOVERED
                   MOVE 'RECV' TO RV-RESULT
                   MOVE '2' TO RV-SORT-SEQ
                   ADD 1 TO WS-C-RECV
               WHEN OTHER
                   IF WS-MONTHS = 3
      *                Parentheses around 2 * WS-INST lose the cents
      *                under -std=ibm, so subtract the two instalments.
                       COMPUTE WS-TWO = WS-INST + WS-INST
                       COMPUTE RV-INSTALMENT = PO-RECEIVABLE - WS-TWO
                   ELSE
                       MOVE 0 TO RV-INSTALMENT
                   END-IF
                   MOVE PO-RECEIVABLE TO RV-RECOVERED
                   MOVE 0 TO RV-REMAINING
                   MOVE 'DONE' TO RV-RESULT
                   MOVE '3' TO RV-SORT-SEQ
                   ADD 1 TO WS-C-DONE
           END-EVALUATE
           WRITE RAW-OUT FROM ADV-RECEIVABLE-REC
           WRITE CUR-OUT FROM ADV-RECEIVABLE-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-OUT
           ADD RV-REMAINING TO WS-T-REM.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'RECEIV'      TO FH-CTL-FILE-ID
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
           MOVE 'RECEIV'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-OUT      TO FH-CTL-COUNT
           MOVE WS-T-REM      TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
