      *================================================================*
      * CUSB3300 - DEFICIT RESOLUTION                                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSDEFR STEP DF010. CUS-BR-013.                           *
      * FOR EACH SEGREGATION DEFICIT ON WCL.CUS.SEGREQ.KSDS:           *
      *   1 MOVE FROM FTR WHEN RECEIVED                                *
      *   2 RELEASE FROM BANK LOAN                                     *
      *   3 RECALL FROM STOCK LOAN                                     *
      *   4 BUY-IN FOR AN OPEN FTD AGED MORE THAN 30 BUSINESS DAYS    *
      * RESTRICTED SHARES AT TRAN ARE NOT GOOD CONTROL. IF NO EARLIER  *
      * SOURCE COVERS THE DEFICIT AND THOSE SHARES ARE AT TRAN, THE   *
      * INSTRUCTION IS TRAN: WAIT FOR LEGEND REMOVAL (CUS-BR-003).    *
      * OTHERWISE NONE.                                                *
      * ESCALATE Y WHEN AN OPEN FAIL FOR THE ACCOUNT AND SECURITY IS  *
      * OLDER THAN 30 BUSINESS DAYS.                                   *
      * OUTPUT JCUSDEFR.DEFINST(+1), FRAMED HD/TL.                     *
      * NOT ADDED TO THE DAILY STREAM.                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB3300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SEG-FILE ASSIGN TO SEGREQ
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SQF-KEY FILE STATUS IS WS-FS-SQ.
           SELECT LOC-FILE ASSIGN TO CUSLOCN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LCF-KEY FILE STATUS IS WS-FS-LC.
           SELECT FAIL-FILE ASSIGN TO STLFAIL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SFF-KEY FILE STATUS IS WS-FS-SF.
           SELECT OUT-FILE ASSIGN TO DEFINST
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  SEG-FILE.
       01  SQF-REC.
           05  SQF-KEY                  PIC X(22).
           05  FILLER                   PIC X(98).
       FD  LOC-FILE.
       01  LCF-REC.
           05  LCF-KEY                  PIC X(26).
           05  FILLER                   PIC X(94).
       FD  FAIL-FILE.
       01  SFF-REC.
           05  SFF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  OUT-FILE RECORDING MODE F.
       01  OUT-REC                      PIC X(140).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CUSCSEGR.
       COPY CUSCLOCN.
       COPY STLCFAIL.
       COPY CUSCDEFR.
       COPY WCTRDREC.
       01  WS-FS-SQ                     PIC XX.
       01  WS-FS-LC                     PIC XX.
       01  WS-FS-SF                     PIC XX.
       01  WS-SQ-EOF                    PIC X VALUE 'N'.
       01  WS-LC-EOF                    PIC X VALUE 'N'.
       01  WS-SF-EOF                    PIC X VALUE 'N'.
       01  WS-DEFICITS                  PIC 9(7) VALUE 0.
       01  WS-INSTR                     PIC 9(7) VALUE 0.
       01  WS-REMAIN                    PIC S9(13)V9(4) COMP-3.
       01  WS-AVAIL                     PIC S9(13)V9(4) COMP-3.
       01  WS-TAKE                      PIC S9(13)V9(4) COMP-3.
       01  WS-TRAN                      PIC S9(13)V9(4) COMP-3.
       01  WS-FTD                       PIC S9(13)V9(4) COMP-3.
       01  WS-OLD                       PIC X VALUE 'N'.
       01  WS-HASH                      PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-WANT                      PIC X(4).
       01  WS-ACTION                    PIC X(4).
       01  WS-REASON                    PIC X(30).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB3300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT SEG-FILE LOC-FILE FAIL-FILE
           OPEN OUTPUT OUT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           PERFORM 3000-HEADER
           PERFORM UNTIL WS-SQ-EOF = 'Y'
               READ SEG-FILE NEXT INTO CUS-SEGREQ-REC
                   AT END MOVE 'Y' TO WS-SQ-EOF
               END-READ
               IF WS-SQ-EOF NOT = 'Y'
                   IF SQ-DEFICIT > 0
                       ADD 1 TO WS-READ-CNT
                       ADD 1 TO WS-DEFICITS
                       PERFORM 1000-RESOLVE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 3100-TRAILER
           DISPLAY 'CUSB3300 DEFICITS ' WS-DEFICITS
                   ' INSTRUCTIONS ' WS-INSTR
           CLOSE SEG-FILE LOC-FILE FAIL-FILE
           CLOSE OUT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-RESOLVE.
           MOVE SQ-DEFICIT TO WS-REMAIN
           PERFORM 2000-FAILS
           MOVE 'FTR ' TO WS-WANT
           PERFORM 1100-SOURCE
           MOVE 'BNKL' TO WS-WANT
           PERFORM 1100-SOURCE
           MOVE 'STKL' TO WS-WANT
           PERFORM 1100-SOURCE
           IF WS-REMAIN > 0 AND WS-FTD > 0
               MOVE WS-FTD TO WS-AVAIL
               PERFORM 1200-TAKE
               MOVE 'BUYI' TO WS-ACTION
               MOVE 'BUY-IN OPEN FTD OVER 30 DAYS' TO WS-REASON
               PERFORM 1300-WRITE
           END-IF
           IF WS-REMAIN > 0
               PERFORM 2100-TRAN
               INITIALIZE CUS-DEFR-REC
               MOVE 'DI' TO DR-REC-TYPE
               MOVE SQ-ACCOUNT-NO TO DR-ACCOUNT-NO
               MOVE SQ-SECURITY-ID TO DR-SECURITY-ID
               MOVE RX-BUS-DATE TO DR-BUS-DATE
               MOVE SQ-DEFICIT TO DR-DEFICIT
               MOVE WS-REMAIN TO DR-QTY
               IF WS-TRAN > 0
                   MOVE 'TRAN' TO DR-ACTION
                   MOVE 'LEGEND NOT REMOVED AT TRAN'
                     TO DR-REASON
               ELSE
                   MOVE 'NONE' TO DR-ACTION
                   MOVE 'NO RESOLUTION SOURCE' TO DR-REASON
               END-IF
               IF WS-OLD = 'Y'
                   MOVE 'Y' TO DR-ESCALATE
               ELSE
                   MOVE 'N' TO DR-ESCALATE
               END-IF
               MOVE CUS-DEFR-REC TO OUT-REC
               WRITE OUT-REC
               ADD 1 TO WS-INSTR
               ADD 1 TO WS-WRITE-CNT
               ADD DR-QTY TO WS-HASH
               MOVE 0 TO WS-REMAIN
           END-IF.
       1100-SOURCE.
           IF WS-REMAIN <= 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 2200-SUM-LOC
           IF WS-AVAIL <= 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 1200-TAKE
           MOVE WS-WANT TO WS-ACTION
           EVALUATE WS-WANT
               WHEN 'FTR '
                   MOVE 'MOVE FROM FTR WHEN RECEIVED'
                     TO WS-REASON
               WHEN 'BNKL'
                   MOVE 'RELEASE FROM BANK LOAN' TO WS-REASON
               WHEN 'STKL'
                   MOVE 'RECALL FROM STOCK LOAN' TO WS-REASON
           END-EVALUATE
           PERFORM 1300-WRITE.
       1200-TAKE.
           IF WS-AVAIL < WS-REMAIN
               MOVE WS-AVAIL TO WS-TAKE
           ELSE
               MOVE WS-REMAIN TO WS-TAKE
           END-IF
           SUBTRACT WS-TAKE FROM WS-REMAIN.
       1300-WRITE.
           INITIALIZE CUS-DEFR-REC
           MOVE 'DI' TO DR-REC-TYPE
           MOVE SQ-ACCOUNT-NO TO DR-ACCOUNT-NO
           MOVE SQ-SECURITY-ID TO DR-SECURITY-ID
           MOVE RX-BUS-DATE TO DR-BUS-DATE
           MOVE SQ-DEFICIT TO DR-DEFICIT
           MOVE WS-TAKE TO DR-QTY
           MOVE WS-ACTION TO DR-ACTION
           MOVE WS-REASON TO DR-REASON
           IF WS-OLD = 'Y'
               MOVE 'Y' TO DR-ESCALATE
           ELSE
               MOVE 'N' TO DR-ESCALATE
           END-IF
           MOVE CUS-DEFR-REC TO OUT-REC
           WRITE OUT-REC
           ADD 1 TO WS-INSTR
           ADD 1 TO WS-WRITE-CNT
           ADD DR-QTY TO WS-HASH.
       2000-FAILS.
           MOVE 0 TO WS-FTD
           MOVE 'N' TO WS-OLD
           MOVE 'N' TO WS-SF-EOF
           PERFORM UNTIL WS-SF-EOF = 'Y'
               READ FAIL-FILE NEXT INTO STL-FAIL-REC
                   AT END MOVE 'Y' TO WS-SF-EOF
               END-READ
               IF WS-SF-EOF NOT = 'Y'
                   IF SF-ACCOUNT-NO = SQ-ACCOUNT-NO
                      AND SF-SECURITY-ID = SQ-SECURITY-ID
                      AND SF-STATUS = 'O'
                       IF SF-AGE-BD > 30
                           MOVE 'Y' TO WS-OLD
                           IF SF-SIDE = 'S '
                              OR SF-SIDE = 'SS'
                               ADD SF-QTY TO WS-FTD
                           END-IF
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       2100-TRAN.
           MOVE 0 TO WS-TRAN
           MOVE 'N' TO WS-LC-EOF
           PERFORM UNTIL WS-LC-EOF = 'Y'
               READ LOC-FILE NEXT INTO CUS-LOCATION-REC
                   AT END MOVE 'Y' TO WS-LC-EOF
               END-READ
               IF WS-LC-EOF NOT = 'Y'
                   IF CL-ACCOUNT-NO = SQ-ACCOUNT-NO
                      AND CL-SECURITY-ID = SQ-SECURITY-ID
                      AND CL-LOCATION = 'TRAN'
                       ADD CL-QTY TO WS-TRAN
                   END-IF
               END-IF
           END-PERFORM
           CLOSE LOC-FILE
           OPEN INPUT LOC-FILE.
       2200-SUM-LOC.
           MOVE 0 TO WS-AVAIL
           MOVE 'N' TO WS-LC-EOF
           PERFORM UNTIL WS-LC-EOF = 'Y'
               READ LOC-FILE NEXT INTO CUS-LOCATION-REC
                   AT END MOVE 'Y' TO WS-LC-EOF
               END-READ
               IF WS-LC-EOF NOT = 'Y'
                   IF CL-ACCOUNT-NO = SQ-ACCOUNT-NO
                      AND CL-SECURITY-ID = SQ-SECURITY-ID
                      AND CL-LOCATION = WS-WANT
                       ADD CL-QTY TO WS-AVAIL
                   END-IF
               END-IF
           END-PERFORM
           CLOSE LOC-FILE
           OPEN INPUT LOC-FILE.
       3000-HEADER.
           MOVE 'HDR ' TO FH-CTL-FUNCTION
           INITIALIZE WC-FILHDR-REC
           MOVE 'HD' TO FH-REC-TYPE
           MOVE 'DEFINST' TO FH-FILE-ID
           MOVE RX-BUS-DATE TO FH-BUS-DATE
           MOVE 'JCUSDEFR' TO FH-PRODUCER-JOB
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO OUT-REC
           WRITE OUT-REC.
       3100-TRAILER.
           MOVE 'TRL ' TO FH-CTL-FUNCTION
           INITIALIZE WC-FILHDR-REC
           MOVE 'TL' TO FH-REC-TYPE
           MOVE 'DEFINST' TO FH-FILE-ID
           MOVE RX-BUS-DATE TO FH-BUS-DATE
           MOVE 'JCUSDEFR' TO FH-PRODUCER-JOB
           MOVE WS-INSTR TO FH-REC-COUNT
           MOVE WS-HASH TO FH-HASH-TOTAL OF WC-FILHDR-REC
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO OUT-REC
           WRITE OUT-REC.
       COPY WCPSTD.
