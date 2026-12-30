      *================================================================*
      * ADVB1500 - T12 ROLL                                            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVT12R, ON THE FIRST BUSINESS DAY OF THE MONTH (BD+1).   *
      * ON ANY OTHER DAY THE JOB ENDS RC 0 AND CHANGES NOTHING.        *
      * ADV-BR-013: T12 = PRODUCTION CREDIT OF THE 12 COMPLETED        *
      * MONTHS BEFORE THE PAYOUT MONTH (THE CURRENT MONTH EXCLUDED).   *
      * ON THE FIRST BUSINESS DAY OF MONTH M THE PAYOUT MONTH IS M,    *
      * SO THE WINDOW IS M-12 .. M-1.                                  *
      * THE ROLL IS INCREMENTAL FROM AM-T12-PROD / AM-T12-ASOF-PERIOD: *
      * FOR EACH MONTH AFTER THE AS-OF UP TO M-1, ADD THAT MONTH'S     *
      * PRODUCTION CREDIT AND SUBTRACT THE MONTH THAT LEAVES THE       *
      * 12-MONTH WINDOW.                                               *
      * THE MONTH THAT LEAVES IS SUBTRACTED ONLY WHEN IT IS AFTER THE  *
      * CONVERSION PERIOD 202602. EARLIER MONTHS ARE INSIDE THE        *
      * CONVERSION T12 AND ARE NOT IN WCL.ADV.PROD.KSDS, SO T12 IS     *
      * LEFT UNCHANGED AND ONLY THE AS-OF IS ADVANCED (KEEP).          *
      * PRODUCTION CREDIT IS EVERY LEG OF THE ADVISOR IN THAT PERIOD,  *
      * INCLUDING CLAWBACKS, FEES, TRAILS AND ADJUSTMENTS.             *
      * AN AS-OF ALREADY AT M-1 IS NOT ROLLED AGAIN (DONE).            *
      * ONE T2 RECORD (ADVCT12R) PER ADVISOR TO T2RAW AND              *
      * WCL.ADV.T12RCUR, FRAMED HD/TL.                                 *
      * RULES : ADV-BR-013                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB1500.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BUSDT-FILE   ASSIGN TO BUSDT
               ORGANIZATION IS SEQUENTIAL.
           SELECT ADVMAST-FILE ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT RAW-FILE     ASSIGN TO T2RAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO T12RCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BUSDT-FILE RECORDING MODE F.
       01  BUSDT-IN                     PIC X(80).
       FD  ADVMAST-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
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
       COPY WCBUSDT.
       COPY ADVCADVM.
       COPY ADVCPROD.
       COPY ADVCT12R.
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PR-EOF                    PIC X(1) VALUE 'N'.
       01  WS-FIRST                     PIC X(1) VALUE 'N'.
       01  WS-KEEP                      PIC X(1) VALUE 'N'.
       01  WS-CUR-YM                    PIC 9(6).
       01  WS-TARGET                    PIC 9(6).
       01  WS-NEXT                      PIC 9(6).
       01  WS-LEAVE                     PIC 9(6).
       01  WS-YM                        PIC 9(6).
       01  WS-YYYY                      PIC 9(4).
       01  WS-MM                        PIC 9(2).
       01  WS-ADD                       PIC S9(13)V99 COMP-3.
       01  WS-ADV                       PIC X(8).
       01  WS-PER                       PIC 9(6).
       01  WS-DROP                      PIC S9(13)V99 COMP-3.
       01  WS-SUM                       PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-N                         PIC S9(4) COMP VALUE 0.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-TAB.
           05  WS-TE OCCURS 2000 TIMES.
               10  WS-TE-ADV            PIC X(8).
               10  WS-TE-PER            PIC 9(6).
               10  WS-TE-AMT            PIC S9(13)V99 COMP-3.
       01  WS-CNT.
           05  WS-C-ADV                 PIC 9(7) VALUE 0.
           05  WS-C-ROLL                PIC 9(7) VALUE 0.
           05  WS-C-KEEP                PIC 9(7) VALUE 0.
           05  WS-C-DONE                PIC 9(7) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB1500' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT BUSDT-FILE PROD-FILE
           OPEN I-O ADVMAST-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           READ BUSDT-FILE INTO WC-BUSDT-REC
               AT END INITIALIZE WC-BUSDT-REC
           END-READ
           IF BD-FIRST-BD-MONTH-FLAG = 'Y'
              AND BD-CURR-DATE = RX-BUS-DATE
               MOVE 'Y' TO WS-FIRST
           END-IF
           PERFORM 8100-HEADER
           IF WS-FIRST = 'Y'
               PERFORM 1000-SUM-PRODUCTION
               PERFORM 2000-ROLL-ADVISORS
           END-IF
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB1500 T12 ROLL ' RX-BUS-DATE
                   ' FIRST BD ' WS-FIRST
                   ' ADVISORS ' WS-C-ADV
           DISPLAY 'ADVB1500 ROLLED ' WS-C-ROLL
                   ' KEPT ' WS-C-KEEP
                   ' ALREADY ROLLED ' WS-C-DONE
           CLOSE BUSDT-FILE PROD-FILE ADVMAST-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-SUM-PRODUCTION.
           MOVE 'N' TO WS-PR-EOF
           PERFORM UNTIL WS-PR-EOF = 'Y'
               READ PROD-FILE INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-PR-EOF
               END-READ
               IF WS-PR-EOF NOT = 'Y'
                   PERFORM 1100-ADD-SUM
               END-IF
           END-PERFORM.
       1100-ADD-SUM.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               IF WS-TE-ADV(WS-I) = PD-ADVISOR-ID
                  AND WS-TE-PER(WS-I) = PD-PERIOD
                   ADD PD-CREDIT TO WS-TE-AMT(WS-I)
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM
           IF WS-N < 2000
               ADD 1 TO WS-N
               MOVE PD-ADVISOR-ID TO WS-TE-ADV(WS-N)
               MOVE PD-PERIOD TO WS-TE-PER(WS-N)
               MOVE PD-CREDIT TO WS-TE-AMT(WS-N)
           END-IF.
       2000-ROLL-ADVISORS.
           MOVE RX-BUS-DATE(1:6) TO WS-CUR-YM
           MOVE WS-CUR-YM TO WS-YM
           PERFORM 5000-PREV-MONTH
           MOVE WS-YM TO WS-TARGET
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ADVMAST-FILE NEXT INTO ADV-ADVISOR-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-C-ADV
                   PERFORM 3000-ONE-ADVISOR
               END-IF
           END-PERFORM.
      *> RULE ADV-BR-013 T12 = 12 COMPLETED MONTHS BEFORE PAYOUT MONTH
       3000-ONE-ADVISOR.
           INITIALIZE ADV-T12-ROLL-REC
           MOVE 'T2' TO T2-REC-TYPE
           MOVE AM-ADVISOR-ID TO T2-ADVISOR-ID
           MOVE WS-CUR-YM TO T2-PAY-PERIOD
           MOVE AM-T12-ASOF-PERIOD TO T2-ASOF-BEFORE
           MOVE AM-T12-PROD TO T2-OLD-T12
           MOVE RX-BUS-DATE TO T2-BUS-DATE
           MOVE RX-RUN-ID TO T2-RUN-ID
           MOVE 'N' TO WS-KEEP
           MOVE 0 TO T2-ADDED
           MOVE 0 TO T2-DROPPED
           IF AM-T12-ASOF-PERIOD >= WS-TARGET
               MOVE 'DONE' TO T2-RESULT
               MOVE '3' TO T2-SORT-SEQ
               MOVE AM-T12-ASOF-PERIOD TO T2-ASOF-AFTER
               MOVE AM-T12-PROD TO T2-NEW-T12
               ADD 1 TO WS-C-DONE
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL AM-T12-ASOF-PERIOD >= WS-TARGET
               MOVE AM-T12-ASOF-PERIOD TO WS-YM
               PERFORM 5100-NEXT-MONTH
               MOVE WS-YM TO WS-NEXT
               MOVE WS-NEXT TO WS-YM
               PERFORM 5200-LESS-12
               MOVE WS-YM TO WS-LEAVE
               MOVE AM-ADVISOR-ID TO WS-ADV
               MOVE WS-NEXT TO WS-PER
               PERFORM 1200-FIND-SUM
               MOVE WS-SUM TO WS-ADD
               ADD WS-ADD TO T2-ADDED
               IF WS-LEAVE NOT > 202602
                   MOVE 'Y' TO WS-KEEP
               ELSE
                   MOVE WS-LEAVE TO WS-PER
                   PERFORM 1200-FIND-SUM
                   MOVE WS-SUM TO WS-DROP
                   ADD WS-DROP TO T2-DROPPED
                   COMPUTE AM-T12-PROD =
                       AM-T12-PROD + WS-ADD - WS-DROP
               END-IF
               MOVE WS-NEXT TO AM-T12-ASOF-PERIOD
           END-PERFORM
           IF WS-KEEP = 'Y' AND AM-T12-PROD = T2-OLD-T12
               MOVE 'KEEP' TO T2-RESULT
               MOVE '2' TO T2-SORT-SEQ
               ADD 1 TO WS-C-KEEP
           ELSE
               MOVE 'ROLL' TO T2-RESULT
               MOVE '1' TO T2-SORT-SEQ
               ADD 1 TO WS-C-ROLL
           END-IF
           MOVE AM-T12-ASOF-PERIOD TO T2-ASOF-AFTER
           MOVE AM-T12-PROD TO T2-NEW-T12
           REWRITE AMF-REC FROM ADV-ADVISOR-REC
           PERFORM 7000-WRITE-RESULT.
       1200-FIND-SUM.
           MOVE 0 TO WS-SUM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               IF WS-TE-ADV(WS-I) = WS-ADV
                  AND WS-TE-PER(WS-I) = WS-PER
                   MOVE WS-TE-AMT(WS-I) TO WS-SUM
               END-IF
           END-PERFORM.
       5000-PREV-MONTH.
           MOVE WS-YM(1:4) TO WS-YYYY
           MOVE WS-YM(5:2) TO WS-MM
           IF WS-MM = 1
               MOVE 12 TO WS-MM
               SUBTRACT 1 FROM WS-YYYY
           ELSE
               SUBTRACT 1 FROM WS-MM
           END-IF
           MOVE WS-YYYY TO WS-YM(1:4)
           MOVE WS-MM TO WS-YM(5:2).
       5100-NEXT-MONTH.
           MOVE WS-YM(1:4) TO WS-YYYY
           MOVE WS-YM(5:2) TO WS-MM
           IF WS-MM = 12
               MOVE 1 TO WS-MM
               ADD 1 TO WS-YYYY
           ELSE
               ADD 1 TO WS-MM
           END-IF
           MOVE WS-YYYY TO WS-YM(1:4)
           MOVE WS-MM TO WS-YM(5:2).
       5200-LESS-12.
           MOVE WS-YM(1:4) TO WS-YYYY
           MOVE WS-YM(5:2) TO WS-MM
           SUBTRACT 1 FROM WS-YYYY
           MOVE WS-YYYY TO WS-YM(1:4)
           MOVE WS-MM TO WS-YM(5:2).
       7000-WRITE-RESULT.
           WRITE RAW-OUT FROM ADV-T12-ROLL-REC
           WRITE CUR-OUT FROM ADV-T12-ROLL-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'T12ROLL'     TO FH-CTL-FILE-ID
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
           MOVE 'T12ROLL'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-ROLL     TO FH-CTL-COUNT
           MOVE 0             TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
