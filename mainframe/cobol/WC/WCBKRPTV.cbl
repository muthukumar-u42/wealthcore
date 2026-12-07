      *================================================================*
      * WCBKRPTV - REPORT BACKUP VERIFIER (COUNT + PAGE CONTROL)       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * STEP PS020 OF EVERY GENERATED REPORT BACKUP PROC P<APP>Z<ABC>  *
      * (GEN_BACKUP.PY, BACKUP.YAML REPORTS:). PARM = THE REPORT GDG   *
      * BASE. READS THE REPORT GENERATION (DD SRCRPT) AND THE DAILY    *
      * BACKUP JUST WRITTEN (DD BKPGEN), COUNTS LINES AND PAGES (ASA   *
      * '1'), RECORDS THE RESULT ON WCL.WC.BKCTL.KSDS.                 *
      * RC 0 VERIFIED (PROMOTION MAY FOLLOW) / RC 8 MISMATCH.          *
      * RULES : BO-BK-01, BO-BK-02                                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. WCBKRPTV.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SRC-FILE ASSIGN TO SRCRPT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-S.
           SELECT BKP-FILE ASSIGN TO BKPGEN
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-B.
           SELECT CTL-FILE ASSIGN TO BKCTL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS BCF-KEY FILE STATUS IS WS-FS-C.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  SRC-FILE RECORDING MODE F.
       01  SRC-REC                      PIC X(133).
       FD  BKP-FILE RECORDING MODE F.
       01  BKP-REC                      PIC X(133).
       FD  CTL-FILE.
       01  BCF-REC.
           05  BCF-KEY                  PIC X(52).
           05  FILLER                   PIC X(98).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-S                      PIC X(2).
       01  WS-FS-B                      PIC X(2).
       01  WS-FS-C                      PIC X(2).
       01  WS-RPT-EOF                   PIC X(1).
       01  WS-S-CNT                     PIC 9(9) VALUE 0.
       01  WS-B-CNT                     PIC 9(9) VALUE 0.
       01  WS-S-PAGES                   PIC S9(15)V9(4) COMP-3 VALUE 0.
       01  WS-B-PAGES                   PIC S9(15)V9(4) COMP-3 VALUE 0.
       01  WS-RESULT                    PIC X(8).
       COPY WCBKCTL.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'WCBKRPTV' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           OPEN INPUT SRC-FILE BKP-FILE
           IF WS-FS-S NOT = '00' OR WS-FS-B NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON SRCRPT/BKPGEN' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'N' TO WS-RPT-EOF
           PERFORM UNTIL WS-RPT-EOF = 'Y'
               READ SRC-FILE AT END MOVE 'Y' TO WS-RPT-EOF END-READ
               IF WS-RPT-EOF = 'N'
                   ADD 1 TO WS-S-CNT
                   IF SRC-REC(1:1) = '1'
                       ADD 1 TO WS-S-PAGES
                   END-IF
               END-IF
           END-PERFORM
           MOVE 'N' TO WS-RPT-EOF
           PERFORM UNTIL WS-RPT-EOF = 'Y'
               READ BKP-FILE AT END MOVE 'Y' TO WS-RPT-EOF END-READ
               IF WS-RPT-EOF = 'N'
                   ADD 1 TO WS-B-CNT
                   IF BKP-REC(1:1) = '1'
                       ADD 1 TO WS-B-PAGES
                   END-IF
               END-IF
           END-PERFORM
           CLOSE SRC-FILE BKP-FILE
           PERFORM 8000-RESULT
           CLOSE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE BO-BK-02 PROMOTION ONLY AFTER COUNT VERIFICATION
       8000-RESULT.
           INITIALIZE WC-BKCTL-REC
           MOVE RX-PARM(1:44) TO BC-CLUSTER
           MOVE RX-BUS-DATE   TO BC-BUS-DATE
           MOVE RX-JOB-NAME   TO BC-JOB
           MOVE RX-RUN-ID     TO BC-RUN-ID
           MOVE 'REPORT PAGES (ASA 1)' TO BC-HASH-FIELD
           MOVE WS-S-CNT      TO BC-SRC-COUNT
           MOVE WS-B-CNT      TO BC-BKP-COUNT
           MOVE WS-S-PAGES    TO BC-SRC-HASH
           MOVE WS-B-PAGES    TO BC-BKP-HASH
           IF WS-S-CNT = WS-B-CNT AND WS-S-PAGES = WS-B-PAGES
              AND WS-S-CNT > 0
               MOVE 'V' TO BC-STATUS
               MOVE 'VERIFIED' TO WS-RESULT
           ELSE
               MOVE 'F' TO BC-STATUS
               MOVE 'MISMATCH' TO WS-RESULT
               MOVE 'BO-BK-02' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE RX-PARM(1:40) TO ER-RECORD-KEY
               MOVE 'REPORT BACKUP COUNT DIFFERS OR REPORT EMPTY'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           OPEN I-O CTL-FILE
           IF WS-FS-C = '35'
               OPEN OUTPUT CTL-FILE
               CLOSE CTL-FILE
               OPEN I-O CTL-FILE
           END-IF
           MOVE BC-KEY TO BCF-KEY
           WRITE BCF-REC FROM WC-BKCTL-REC
               INVALID KEY REWRITE BCF-REC FROM WC-BKCTL-REC
           END-WRITE
           CLOSE CTL-FILE
           DISPLAY 'WCBKRPTV ' RX-PARM(1:40) ' LINES ' WS-S-CNT '/'
                   WS-B-CNT ' ' WS-RESULT
           MOVE WS-S-CNT TO WS-CTL-COUNT.
       COPY WCPSTD.
