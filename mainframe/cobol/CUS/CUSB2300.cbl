      *================================================================*
      * CUSB2300 - TRANSFER AGENT / DRS CONFIRMATIONS                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSTACF STEP TA010. OPTIONAL CONFIRMATION FILE TACFIN,    *
      * CUSCTACF LRECL 100. CUS-BR-003: RESTRICTED SHARES SIT AT TRAN  *
      * UNTIL THE TRANSFER AGENT CONFIRMS REMOVAL.                     *
      * TYPE LGRM OR DRS MOVES TC-QTY FROM TRAN TO DTC AND MARKS THE   *
      * DTC ROW UNRESTRICTED. CUS-BR-002 DOUBLE ENTRY. ONE JOURNAL     *
      * ROW ON WCL.CUS.LOCMOVE.KSDS, SOURCE TACF, KEY REF + LEG 1.     *
      * ALREADY JOURNALLED IS SKIPPED.                                 *
      * REJECTS: QUANTITY NOT POSITIVE, TYPE NOT LGRM OR DRS, TRAN     *
      * MISSING OR SHORT, TRAN NOT RESTRICTED.                         *
      * NO CONFIRMATION FILE: RC 0, NOTHING POSTED.                    *
      * NOT ADDED TO THE DAILY STREAM.                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB2300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL TACF-FILE ASSIGN TO TACFIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-TA.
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
       FD  TACF-FILE RECORDING MODE F.
       01  TACF-IN                      PIC X(100).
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
       COPY CUSCTACF.
       COPY CUSCLOCN.
       COPY CUSCMOVE.
       COPY WCTRDREC.
       01  WS-FS-TA                     PIC XX.
       01  WS-FS-LC                     PIC XX.
       01  WS-FS-MV                     PIC XX.
       01  WS-POSTED                    PIC 9(7) VALUE 0.
       01  WS-ALREADY                   PIC 9(7) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB2300' TO WS-PGM-ID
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
           OPEN INPUT TACF-FILE
           IF WS-FS-TA = '35' OR WS-FS-TA = '05'
               DISPLAY 'CUSB2300 NO TRANSFER AGENT CONFIRMATION FILE'
               MOVE 'Y' TO WS-EOF
           ELSE
               IF WS-FS-TA NOT = '00'
                   MOVE 'U0101' TO RX-ABEND-CODE
                   MOVE 'OPEN FAILED ON TACFIN' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
           END-IF
           PERFORM UNTIL WS-EOF = 'Y'
               READ TACF-FILE INTO CUS-TACF-REQ
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE
               END-IF
           END-PERFORM
           IF WS-FS-TA = '00'
               CLOSE TACF-FILE
           END-IF
           DISPLAY 'CUSB2300 READ ' WS-READ-CNT
                   ' POSTED ' WS-POSTED
                   ' ALREADY POSTED ' WS-ALREADY
           CLOSE LOC-FILE MOVE-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ONE.
           IF TC-QTY <= 0
               MOVE 'QUANTITY MUST BE POSITIVE' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           IF TC-TYPE NOT = 'LGRM' AND TC-TYPE NOT = 'DRS '
               MOVE 'TYPE MUST BE LGRM OR DRS' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE TC-REF TO MV-SOURCE-REF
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
           MOVE TC-ACCOUNT-NO TO CL-ACCOUNT-NO
           MOVE TC-SECURITY-ID TO CL-SECURITY-ID
           MOVE 'TRAN' TO CL-LOCATION
           MOVE CL-KEY TO LCF-KEY
           READ LOC-FILE INTO CUS-LOCATION-REC
               INVALID KEY
                   MOVE 'TRAN LOCATION NOT FOUND' TO ER-MESSAGE
                   PERFORM 8000-REJECT
                   EXIT PARAGRAPH
           END-READ
           IF CL-RESTRICTED NOT = 'Y'
               MOVE 'TRAN LOCATION IS NOT RESTRICTED'
                 TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           IF CL-QTY < TC-QTY
               MOVE 'TRAN LOCATION QUANTITY IS SHORT' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           SUBTRACT TC-QTY FROM CL-QTY
           MOVE CUS-LOCATION-REC TO LCF-REC
           REWRITE LCF-REC
           PERFORM 2000-ADD-DTC
           INITIALIZE CUS-MOVE-REC
           MOVE TC-REF TO MV-SOURCE-REF
           MOVE 1 TO MV-LEG
           MOVE 'TACF' TO MV-SOURCE
           MOVE TC-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE TC-SECURITY-ID TO MV-SECURITY-ID
           MOVE 'TRAN' TO MV-FROM-LOC
           MOVE 'DTC' TO MV-TO-LOC
           MOVE TC-QTY TO MV-QTY
           MOVE RX-BUS-DATE TO MV-BUS-DATE
           MOVE TC-TYPE TO MV-SETTLE-METHOD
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
           ADD TC-QTY TO WS-CTL-AMOUNT.
       2000-ADD-DTC.
           INITIALIZE CUS-LOCATION-REC
           MOVE TC-ACCOUNT-NO TO CL-ACCOUNT-NO
           MOVE TC-SECURITY-ID TO CL-SECURITY-ID
           MOVE 'DTC' TO CL-LOCATION
           MOVE CL-KEY TO LCF-KEY
           READ LOC-FILE INTO CUS-LOCATION-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-LC = '00'
               ADD TC-QTY TO CL-QTY
               MOVE 'N' TO CL-RESTRICTED
               MOVE CUS-LOCATION-REC TO LCF-REC
               REWRITE LCF-REC
           ELSE
               INITIALIZE CUS-LOCATION-REC
               MOVE TC-ACCOUNT-NO TO CL-ACCOUNT-NO
               MOVE TC-SECURITY-ID TO CL-SECURITY-ID
               MOVE 'DTC' TO CL-LOCATION
               MOVE TC-QTY TO CL-QTY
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
           MOVE 'CUS-BR-003' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TC-REF TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
