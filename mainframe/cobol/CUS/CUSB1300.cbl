      *================================================================*
      * CUSB1300 - LOCATION TRANSFER (FREE / DVP)                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSXFER STEP XF010. OPTIONAL REQUEST FILE XFERIN,         *
      * CUSCXFER LRECL 100. EACH REQUEST MOVES XR-QTY FROM ONE         *
      * LOCATION TO ANOTHER FOR THE ACCOUNT AND SECURITY.              *
      * CUS-BR-002: FROM LOCATION -Q, TO LOCATION +Q, ONE JOURNAL      *
      * ROW ON WCL.CUS.LOCMOVE.KSDS, SOURCE XFER, KEY REQUEST REF.     *
      * A REQUEST ALREADY JOURNALLED IS NOT POSTED AGAIN.              *
      * XR-METHOD FREE OR DVP IS STORED ON THE MOVEMENT.               *
      * REJECTS: QUANTITY NOT POSITIVE, SAME LOCATION, METHOD NOT      *
      * FREE OR DVP, FROM LOCATION MISSING OR SHORT, RESTRICTED        *
      * FROM LOCATION (CUS-BR-003).                                    *
      * NO REQUEST FILE: RC 0, NOTHING POSTED.                         *
      * NOT ADDED TO THE DAILY STREAM.                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB1300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL XFER-FILE ASSIGN TO XFERIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-XF.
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
       FD  XFER-FILE RECORDING MODE F.
       01  XFER-IN                      PIC X(100).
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
       COPY CUSCXFER.
       COPY CUSCLOCN.
       COPY CUSCMOVE.
       COPY WCTRDREC.
       01  WS-FS-XF                     PIC XX.
       01  WS-FS-LC                     PIC XX.
       01  WS-FS-MV                     PIC XX.
       01  WS-OK                        PIC X VALUE 'Y'.
       01  WS-POSTED                    PIC 9(7) VALUE 0.
       01  WS-ALREADY                   PIC 9(7) VALUE 0.
       01  WS-FROM-QTY                  PIC S9(13)V9(4) COMP-3.
       01  WS-E-QTY                     PIC -(13)9.9(4).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB1300' TO WS-PGM-ID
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
           OPEN INPUT XFER-FILE
           IF WS-FS-XF = '35' OR WS-FS-XF = '05'
               DISPLAY 'CUSB1300 NO TRANSFER REQUEST FILE'
               MOVE 'Y' TO WS-EOF
           ELSE
               IF WS-FS-XF NOT = '00'
                   MOVE 'U0101' TO RX-ABEND-CODE
                   MOVE 'OPEN FAILED ON XFERIN' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
           END-IF
           PERFORM UNTIL WS-EOF = 'Y'
               READ XFER-FILE INTO CUS-XFER-REQ
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE
               END-IF
           END-PERFORM
           IF WS-FS-XF = '00'
               CLOSE XFER-FILE
           END-IF
           DISPLAY 'CUSB1300 READ ' WS-READ-CNT
                   ' POSTED ' WS-POSTED
                   ' ALREADY POSTED ' WS-ALREADY
           CLOSE LOC-FILE MOVE-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ONE.
           MOVE 'Y' TO WS-OK
           IF XR-QTY <= 0
               MOVE 'QUANTITY MUST BE POSITIVE' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           IF XR-FROM-LOC = XR-TO-LOC
               MOVE 'FROM AND TO LOCATION ARE THE SAME' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           IF XR-METHOD NOT = 'FREE' AND XR-METHOD NOT = 'DVP '
               MOVE 'METHOD MUST BE FREE OR DVP' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE XR-REF TO MV-SOURCE-REF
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
           MOVE XR-ACCOUNT-NO TO CL-ACCOUNT-NO
           MOVE XR-SECURITY-ID TO CL-SECURITY-ID
           MOVE XR-FROM-LOC TO CL-LOCATION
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
           IF CL-QTY < XR-QTY
               MOVE 'FROM LOCATION QUANTITY IS SHORT' TO ER-MESSAGE
               PERFORM 8000-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE CL-QTY TO WS-FROM-QTY
           SUBTRACT XR-QTY FROM CL-QTY
           MOVE CUS-LOCATION-REC TO LCF-REC
           REWRITE LCF-REC
           PERFORM 2000-ADD-TO
           INITIALIZE CUS-MOVE-REC
           MOVE XR-REF TO MV-SOURCE-REF
           MOVE 1 TO MV-LEG
           MOVE 'XFER' TO MV-SOURCE
           MOVE XR-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE XR-SECURITY-ID TO MV-SECURITY-ID
           MOVE XR-FROM-LOC TO MV-FROM-LOC
           MOVE XR-TO-LOC TO MV-TO-LOC
           MOVE XR-QTY TO MV-QTY
           MOVE RX-BUS-DATE TO MV-BUS-DATE
           MOVE XR-METHOD TO MV-SETTLE-METHOD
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
           ADD XR-QTY TO WS-CTL-AMOUNT.
       2000-ADD-TO.
           INITIALIZE CUS-LOCATION-REC
           MOVE XR-ACCOUNT-NO TO CL-ACCOUNT-NO
           MOVE XR-SECURITY-ID TO CL-SECURITY-ID
           MOVE XR-TO-LOC TO CL-LOCATION
           MOVE CL-KEY TO LCF-KEY
           READ LOC-FILE INTO CUS-LOCATION-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-LC = '00'
               ADD XR-QTY TO CL-QTY
               MOVE CUS-LOCATION-REC TO LCF-REC
               REWRITE LCF-REC
           ELSE
               INITIALIZE CUS-LOCATION-REC
               MOVE XR-ACCOUNT-NO TO CL-ACCOUNT-NO
               MOVE XR-SECURITY-ID TO CL-SECURITY-ID
               MOVE XR-TO-LOC TO CL-LOCATION
               MOVE XR-QTY TO CL-QTY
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
           MOVE 'N' TO WS-OK
           MOVE 'CUS-BR-002' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE XR-REF TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
