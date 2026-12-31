      *================================================================*
      * CUSB1400 - MEMO SEGREGATION                                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSSEGM STEP SG010. OPTIONAL REQUEST FILE SEGMIN,         *
      * CUSCSEGM LRECL 100. MEMO SEGREGATION DESIGNATES QUANTITY AS    *
      * SEGREGATED ON THE STOCK RECORD WITHOUT A DEPOSITORY MOVEMENT.  *
      * ACTION S: MS-LOCATION -Q, SEGR +Q.                             *
      * ACTION R: SEGR -Q, MS-LOCATION +Q.                             *
      * CUS-BR-002: ONE JOURNAL ROW ON WCL.CUS.LOCMOVE.KSDS, SOURCE    *
      * MSEG, KEY REQUEST REF + LEG 1. ALREADY JOURNALLED IS SKIPPED.  *
      * REJECTS: QUANTITY NOT POSITIVE, ACTION NOT S OR R, LOCATION    *
      * BLANK OR SEGR, FROM LOCATION MISSING OR SHORT, RESTRICTED      *
      * FROM LOCATION (CUS-BR-003).                                    *
      * NO REQUEST FILE: RC 0, NOTHING POSTED.                         *
      * NOT ADDED TO THE DAILY STREAM.                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB1400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL SEGM-FILE ASSIGN TO SEGMIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-SG.
           SELECT LOC-FILE ASSIGN TO CUSLOCN
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS LCF-KEY FILE STATUS IS WS-FS-LC.
           SELECT MOVE-FILE ASSIGN TO CUSMOVE
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS MVF-KEY FILE STATUS IS WS-FS-MV.
           SELECT REJECT-FILE ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  SEGM-FILE RECORDING MODE F.
       01  SEGM-IN                      PIC X(100).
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
       COPY CUSCSEGM.
       COPY CUSCLOCN.
       COPY CUSCMOVE.
       COPY WCTRDREC.
       01  WS-FS-SG                     PIC XX.
       01  WS-FS-LC                     PIC XX.
       01  WS-FS-MV                     PIC XX.
       01  WS-POSTED                    PIC 9(7) VALUE 0.
       01  WS-ALREADY                   PIC 9(7) VALUE 0.
       01  WS-FROM                      PIC X(4).
       01  WS-TO                        PIC X(4).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB1400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O LOC-FILE MOVE-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-LC NOT = '00' OR WS-FS-MV NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON LOCATION/LOCMOVE'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           OPEN INPUT SEGM-FILE
           IF WS-FS-SG = '35' OR WS-FS-SG = '05'
               DISPLAY 'CUSB1400 NO MEMO SEGREGATION FILE'
               MOVE 'Y' TO WS-EOF
           ELSE
               IF WS-FS-SG NOT = '00'
                   MOVE 'U0101' TO RX-ABEND-CODE
                   MOVE 'OPEN FAILED ON SEGMIN' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
           END-IF
           PERFORM UNTIL WS-EOF = 'Y'
               READ SEGM-FILE INTO CUS-SEGM-REQ
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE
               END-IF
           END-PERFORM
           IF WS-FS-SG = '00'
               CLOSE SEGM-FILE
           END-IF
           DISPLAY 'CUSB1400 READ ' WS-READ-CNT
                   ' POSTED ' WS-POSTED
                   ' ALREADY POSTED ' WS-ALREADY
           CLOSE LOC-FILE MOVE-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ONE.
           IF MS-QTY <= 0
               MOVE 'QUANTITY MUST BE POSITIVE' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           IF MS-ACTION NOT = 'S' AND MS-ACTION NOT = 'R'
               MOVE 'ACTION MUST BE S OR R' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           IF MS-LOCATION = SPACES OR MS-LOCATION = 'SEGR'
               MOVE 'LOCATION MUST BE A NON-SEG LOCATION'
                 TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           IF MS-ACTION = 'S'
               MOVE MS-LOCATION TO WS-FROM
               MOVE 'SEGR' TO WS-TO
           ELSE
               MOVE 'SEGR' TO WS-FROM
               MOVE MS-LOCATION TO WS-TO
           END-IF
           MOVE MS-REF TO MV-SOURCE-REF
           MOVE 1 TO MV-LEG
           MOVE MV-KEY TO MVF-KEY
           READ MOVE-FILE
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-MV = '00'
               ADD 1 TO WS-ALREADY
               EXIT PARAGRAPH
           END-IF
           INITIALIZE CUS-LOCATION-REC
           MOVE MS-ACCOUNT-NO TO CL-ACCOUNT-NO
           MOVE MS-SECURITY-ID TO CL-SECURITY-ID
           MOVE WS-FROM TO CL-LOCATION
           MOVE CL-KEY TO LCF-KEY
           READ LOC-FILE INTO CUS-LOCATION-REC
               INVALID KEY
                   MOVE 'FROM LOCATION NOT FOUND' TO ER-MESSAGE
                   PERFORM 8000-REJECT
                   EXIT PARAGRAPH
           END-READ
           IF CL-RESTRICTED = 'Y'
               MOVE 'RESTRICTED LOCATION IS NOT DELIVERABLE'
                 TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           IF CL-QTY < MS-QTY
               MOVE 'FROM LOCATION QUANTITY IS SHORT' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           SUBTRACT MS-QTY FROM CL-QTY
           MOVE CUS-LOCATION-REC TO LCF-REC
           REWRITE LCF-REC
           PERFORM 2000-ADD-TO
           INITIALIZE CUS-MOVE-REC
           MOVE MS-REF TO MV-SOURCE-REF
           MOVE 1 TO MV-LEG
           MOVE 'MSEG' TO MV-SOURCE
           MOVE MS-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE MS-SECURITY-ID TO MV-SECURITY-ID
           MOVE WS-FROM TO MV-FROM-LOC
           MOVE WS-TO TO MV-TO-LOC
           MOVE MS-QTY TO MV-QTY
           MOVE RX-BUS-DATE TO MV-BUS-DATE
           MOVE 'MEMO' TO MV-SETTLE-METHOD
           MOVE RX-RUN-ID TO MV-RUN-ID
           MOVE CUS-MOVE-REC TO MVF-REC
           WRITE MVF-REC
           IF WS-FS-MV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CUSMOVE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-POSTED
           ADD 1 TO WS-WRITE-CNT
           ADD MS-QTY TO WS-CTL-AMOUNT.
       2000-ADD-TO.
           INITIALIZE CUS-LOCATION-REC
           MOVE MS-ACCOUNT-NO TO CL-ACCOUNT-NO
           MOVE MS-SECURITY-ID TO CL-SECURITY-ID
           MOVE WS-TO TO CL-LOCATION
           MOVE CL-KEY TO LCF-KEY
           READ LOC-FILE INTO CUS-LOCATION-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-LC = '00'
               ADD MS-QTY TO CL-QTY
               MOVE CUS-LOCATION-REC TO LCF-REC
               REWRITE LCF-REC
           ELSE
               INITIALIZE CUS-LOCATION-REC
               MOVE MS-ACCOUNT-NO TO CL-ACCOUNT-NO
               MOVE MS-SECURITY-ID TO CL-SECURITY-ID
               MOVE WS-TO TO CL-LOCATION
               MOVE MS-QTY TO CL-QTY
               MOVE 'N' TO CL-RESTRICTED
               MOVE CUS-LOCATION-REC TO LCF-REC
               WRITE LCF-REC
           END-IF
           IF WS-FS-LC NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CUSLOCN' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       8000-REJECT.
           MOVE 'CUS-BR-002' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE MS-REF TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
