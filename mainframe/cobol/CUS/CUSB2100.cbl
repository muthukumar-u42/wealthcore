      *================================================================*
      * CUSB2100 - DTC POSITION STATEMENT LOAD                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSDTCL STEP DL010. OPTIONAL STATEMENT FILE DTCIN,        *
      * CUSCDTCS LRECL 80. EACH ROW IS THE DTC POSITION OF ONE         *
      * SECURITY. ROWS ARE STORED ON WCL.CUS.DTCSTMT.KSDS, KEYED BY    *
      * BUSINESS DATE AND SECURITY.                                    *
      * A RELOAD FIRST DELETES ROWS ALREADY STORED FOR THE RUN         *
      * BUSINESS DATE, SO A RERUN REPLACES THAT DATE'S STATEMENT.      *
      * REJECTS: BLANK SECURITY.                                       *
      * NO STATEMENT FILE: RC 0, NOTHING LOADED.                       *
      * NOT ADDED TO THE DAILY STREAM.                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL DTC-FILE ASSIGN TO DTCIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-DT.
           SELECT STMT-FILE ASSIGN TO DTCSTMT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS STF-KEY FILE STATUS IS WS-FS-ST.
           SELECT REJECT-FILE ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  DTC-FILE RECORDING MODE F.
       01  DTC-IN                       PIC X(80).
       FD  STMT-FILE.
       01  STF-REC.
           05  STF-KEY                  PIC X(20).
           05  FILLER                   PIC X(60).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CUSCDTCS.
       COPY WCTRDREC.
       01  WS-FS-DT                     PIC XX.
       01  WS-FS-ST                     PIC XX.
       01  WS-ST-EOF                    PIC X VALUE 'N'.
       01  WS-LOADED                    PIC 9(7) VALUE 0.
       01  WS-DELETED                   PIC 9(7) VALUE 0.
       01  WS-DEL-N                     PIC S9(4) COMP VALUE 0.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-DEL-TAB.
           05  WS-DEL-KEY OCCURS 500 TIMES PIC X(20).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O STMT-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-ST NOT = '00' AND WS-FS-ST NOT = '05'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON DTCSTMT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           OPEN INPUT DTC-FILE
           IF WS-FS-DT = '35' OR WS-FS-DT = '05'
               DISPLAY 'CUSB2100 NO DTC STATEMENT FILE'
               MOVE 'Y' TO WS-EOF
           ELSE
               IF WS-FS-DT NOT = '00'
                   MOVE 'U0101' TO RX-ABEND-CODE
                   MOVE 'OPEN FAILED ON DTCIN' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               PERFORM 0500-CLEAR-DATE
           END-IF
           PERFORM UNTIL WS-EOF = 'Y'
               READ DTC-FILE INTO CUS-DTCSTMT-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE
               END-IF
           END-PERFORM
           IF WS-FS-DT = '00'
               CLOSE DTC-FILE
           END-IF
           DISPLAY 'CUSB2100 READ ' WS-READ-CNT
                   ' LOADED ' WS-LOADED
                   ' REPLACED ' WS-DELETED
           CLOSE STMT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       0500-CLEAR-DATE.
           MOVE LOW-VALUES TO STF-KEY
           START STMT-FILE KEY NOT < STF-KEY
               INVALID KEY MOVE 'Y' TO WS-ST-EOF
           END-START
           PERFORM UNTIL WS-ST-EOF = 'Y'
               READ STMT-FILE NEXT INTO CUS-DTCSTMT-REC
                   AT END MOVE 'Y' TO WS-ST-EOF
               END-READ
               IF WS-ST-EOF NOT = 'Y'
                   IF DS-BUS-DATE = RX-BUS-DATE
                       IF WS-DEL-N < 500
                           ADD 1 TO WS-DEL-N
                           MOVE DS-KEY TO WS-DEL-KEY(WS-DEL-N)
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-DEL-N
               MOVE WS-DEL-KEY(WS-I) TO STF-KEY
               DELETE STMT-FILE
               ADD 1 TO WS-DELETED
           END-PERFORM.
       1000-ONE.
           IF DS-SECURITY-ID = SPACES
               MOVE 'SECURITY IS BLANK' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE RX-BUS-DATE TO DS-BUS-DATE
           MOVE 'DTC' TO DS-LOCATION
           MOVE DS-KEY TO STF-KEY
           MOVE CUS-DTCSTMT-REC TO STF-REC
           WRITE STF-REC
               INVALID KEY REWRITE STF-REC
           END-WRITE
           IF WS-FS-ST NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON DTCSTMT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-LOADED
           ADD 1 TO WS-WRITE-CNT
           ADD DS-QTY TO WS-CTL-AMOUNT.
       8000-REJECT.
           MOVE 'CUS-BR-001' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE DS-SECURITY-ID TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
