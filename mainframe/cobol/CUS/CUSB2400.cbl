      *================================================================*
      * CUSB2400 - VAULT INVENTORY                                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSVAUL STEP VL010. OPTIONAL INVENTORY FILE VAULTIN,      *
      * CUSCVAUL LRECL 80. EACH ROW IS THE COUNTED VAULT QUANTITY OF   *
      * ONE SECURITY. ROWS ARE STORED ON WCL.CUS.VAULT.KSDS, KEYED BY  *
      * BUSINESS DATE AND SECURITY.                                    *
      * VT-LOC-QTY IS THE SUM OF WCL.CUS.LOCATION.KSDS QUANTITIES AT   *
      * LOCATION VLT FOR THAT SECURITY. EQUAL IS BALANCED. OTHERWISE   *
      * BREAK, AND THE STEP ENDS RC 4.                                 *
      * A RELOAD FIRST DELETES ROWS ALREADY STORED FOR THE RUN         *
      * BUSINESS DATE, SO A RERUN REPLACES THAT DATE'S INVENTORY.      *
      * REJECTS: BLANK SECURITY.                                       *
      * NO INVENTORY FILE: RC 0, NOTHING LOADED.                       *
      * NOT ADDED TO THE DAILY STREAM.                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB2400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL VAULT-FILE ASSIGN TO VAULTIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-VT.
           SELECT INV-FILE ASSIGN TO VAULT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS IVF-KEY FILE STATUS IS WS-FS-IV.
           SELECT LOC-FILE ASSIGN TO CUSLOCN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LCF-KEY FILE STATUS IS WS-FS-LC.
           SELECT REJECT-FILE ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  VAULT-FILE RECORDING MODE F.
       01  VAULT-IN                     PIC X(80).
       FD  INV-FILE.
       01  IVF-REC.
           05  IVF-KEY                  PIC X(20).
           05  FILLER                   PIC X(60).
       FD  LOC-FILE.
       01  LCF-REC.
           05  LCF-KEY                  PIC X(26).
           05  FILLER                   PIC X(94).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CUSCVAUL.
       COPY CUSCLOCN.
       COPY WCTRDREC.
       01  WS-FS-VT                     PIC XX.
       01  WS-FS-IV                     PIC XX.
       01  WS-FS-LC                     PIC XX.
       01  WS-IV-EOF                    PIC X VALUE 'N'.
       01  WS-LC-EOF                    PIC X VALUE 'N'.
       01  WS-LOADED                    PIC 9(7) VALUE 0.
       01  WS-DELETED                   PIC 9(7) VALUE 0.
       01  WS-BREAKS                    PIC 9(7) VALUE 0.
       01  WS-DEL-N                     PIC S9(4) COMP VALUE 0.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-KEYSEC                    PIC X(12).
       01  WS-LOC-QTY                   PIC S9(13)V9(4) COMP-3.
       01  WS-DEL-TAB.
           05  WS-DEL-KEY OCCURS 500 TIMES PIC X(20).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB2400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O INV-FILE
           OPEN INPUT LOC-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-IV NOT = '00' AND WS-FS-IV NOT = '05'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON VAULT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           IF WS-FS-LC NOT = '00' AND WS-FS-LC NOT = '05'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CUSLOCN' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           OPEN INPUT VAULT-FILE
           IF WS-FS-VT = '35' OR WS-FS-VT = '05'
               DISPLAY 'CUSB2400 NO VAULT INVENTORY FILE'
               MOVE 'Y' TO WS-EOF
           ELSE
               IF WS-FS-VT NOT = '00'
                   MOVE 'U0101' TO RX-ABEND-CODE
                   MOVE 'OPEN FAILED ON VAULTIN' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               PERFORM 0500-CLEAR-DATE
           END-IF
           PERFORM UNTIL WS-EOF = 'Y'
               READ VAULT-FILE INTO CUS-VAULT-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE
               END-IF
           END-PERFORM
           IF WS-FS-VT = '00'
               CLOSE VAULT-FILE
           END-IF
           DISPLAY 'CUSB2400 READ ' WS-READ-CNT
                   ' LOADED ' WS-LOADED
                   ' REPLACED ' WS-DELETED
                   ' BREAKS ' WS-BREAKS
           CLOSE INV-FILE LOC-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       0500-CLEAR-DATE.
           MOVE 'N' TO WS-IV-EOF
           MOVE LOW-VALUES TO IVF-KEY
           START INV-FILE KEY NOT < IVF-KEY
               INVALID KEY MOVE 'Y' TO WS-IV-EOF
           END-START
           PERFORM UNTIL WS-IV-EOF = 'Y'
               READ INV-FILE NEXT INTO CUS-VAULT-REC
                   AT END MOVE 'Y' TO WS-IV-EOF
               END-READ
               IF WS-IV-EOF NOT = 'Y'
                   IF VT-BUS-DATE = RX-BUS-DATE
                       IF WS-DEL-N < 500
                           ADD 1 TO WS-DEL-N
                           MOVE VT-KEY TO WS-DEL-KEY(WS-DEL-N)
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-DEL-N
               MOVE WS-DEL-KEY(WS-I) TO IVF-KEY
               DELETE INV-FILE
               ADD 1 TO WS-DELETED
           END-PERFORM.
       1000-ONE.
           IF VT-SECURITY-ID = SPACES
               MOVE 'SECURITY IS BLANK' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE VT-SECURITY-ID TO WS-KEYSEC
           PERFORM 2000-SUM-VLT
           MOVE RX-BUS-DATE TO VT-BUS-DATE
           MOVE WS-KEYSEC TO VT-SECURITY-ID
           MOVE WS-LOC-QTY TO VT-LOC-QTY
           MOVE 'VLT' TO VT-LOCATION
           IF VT-QTY = VT-LOC-QTY
               MOVE 'BALANCED' TO VT-STATUS
           ELSE
               MOVE 'BREAK' TO VT-STATUS
               ADD 1 TO WS-BREAKS
               MOVE 4 TO WS-MAX-SEV
           END-IF
           MOVE VT-KEY TO IVF-KEY
           MOVE CUS-VAULT-REC TO IVF-REC
           WRITE IVF-REC
               INVALID KEY REWRITE IVF-REC
           END-WRITE
           IF WS-FS-IV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON VAULT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-LOADED
           ADD 1 TO WS-WRITE-CNT
           ADD VT-QTY TO WS-CTL-AMOUNT.
       2000-SUM-VLT.
           MOVE 0 TO WS-LOC-QTY
           MOVE 'N' TO WS-LC-EOF
           MOVE LOW-VALUES TO LCF-KEY
           START LOC-FILE KEY NOT < LCF-KEY
               INVALID KEY MOVE 'Y' TO WS-LC-EOF
           END-START
           PERFORM UNTIL WS-LC-EOF = 'Y'
               READ LOC-FILE NEXT INTO CUS-LOCATION-REC
                   AT END MOVE 'Y' TO WS-LC-EOF
               END-READ
               IF WS-LC-EOF NOT = 'Y'
                   IF CL-SECURITY-ID = WS-KEYSEC
                      AND CL-LOCATION = 'VLT '
                       ADD CL-QTY TO WS-LOC-QTY
                   END-IF
               END-IF
           END-PERFORM.
       8000-REJECT.
           MOVE 'CUS-BR-001' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE VT-SECURITY-ID TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
