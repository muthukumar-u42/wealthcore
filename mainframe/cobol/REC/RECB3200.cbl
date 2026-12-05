      *================================================================*
      * RECB3200 - BREAK AGING AND ESCALATION                          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRECAGE STEP RA010, 06:00 ET BEFORE THE PRE-OPEN STREAM.   *
      * EVERY OPEN BREAK (STATUS NOT RS/CL) IS AGED IN BUSINESS DAYS   *
      * FROM BK-FIRST-SEEN (NYSE CALENDAR, REFU0010), PUT IN ITS BUCKET*
      * AND ESCALATED BY AGE:                                          *
      *   2-5 BD OPS-SUP (TEAM LEAD); > 5 BD OPS-MGR (ERRATA E-09)     *
      *   > 30 FIN-CTL (CONTROLLER) + REGULATORY CAPITAL FLAG FOR      *
      *        STOCK-RECORD AND MONEY BREAKS (STKREC/AMOUNT/GL-SUBL).  *
      * TIMING BREAKS OLDER THAN 2 BD LOSE THE TIMING CATEGORY AND ARE *
      * WORKED AS AMOUNT BREAKS (REC-BR-031).                          *
      * RULES : REC-BR-031, REC-BR-032                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECB3200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BRK-FILE     ASSIGN TO RECBRK
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS BKF-KEY FILE STATUS IS WS-FS-BK.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BRK-FILE.
       01  BKF-REC.
           05  BKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(234).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-BK                     PIC X(2).
       01  WS-E-AGE                     PIC ZZZZ9.
       01  WS-CAPITAL                   PIC X(1).
       COPY RECCBRK.
       COPY WCCALLNK.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RECB3200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O BRK-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-BK NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RECBRK' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE LOW-VALUES TO BKF-KEY
           START BRK-FILE KEY IS NOT LESS THAN BKF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL END-OF-INPUT
               READ BRK-FILE NEXT RECORD INTO REC-BREAK-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF NOT END-OF-INPUT
                   ADD 1 TO WS-READ-CNT
                   IF BK-STATUS NOT = 'RS' AND BK-STATUS NOT = 'CL'
                       PERFORM 2000-AGE-ONE
                   END-IF
               END-IF
           END-PERFORM
           CLOSE BRK-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE REC-BR-031 AGE IN BUSINESS DAYS AFTER THE FIRST-SEEN DATE
       2000-AGE-ONE.
           INITIALIZE WC-CAL-PARMS
           MOVE 'CNT '        TO CL-FUNCTION
           MOVE 'NYSE'        TO CL-CALENDAR-ID
           MOVE BK-FIRST-SEEN TO CL-DATE-IN
           MOVE RX-BUS-DATE   TO CL-DATE-IN-2
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF NOT CL-OK OR CL-COUNT-OUT < 0
               MOVE 0 TO BK-AGE-BD
           ELSE
               MOVE CL-COUNT-OUT TO BK-AGE-BD
           END-IF
           EVALUATE TRUE
               WHEN BK-AGE-BD <= 1   MOVE '0-1  ' TO BK-BUCKET
               WHEN BK-AGE-BD <= 5   MOVE '2-5  ' TO BK-BUCKET
               WHEN BK-AGE-BD <= 15  MOVE '6-15 ' TO BK-BUCKET
               WHEN BK-AGE-BD <= 30  MOVE '16-30' TO BK-BUCKET
               WHEN OTHER            MOVE '>30  ' TO BK-BUCKET
           END-EVALUATE
           IF BK-CATEGORY = 'TIMING' AND BK-AGE-BD > 2
               MOVE 'AMOUNT' TO BK-CATEGORY
           END-IF
      *> RULE REC-BR-032 ESCALATION BY AGE
           MOVE 'N' TO WS-CAPITAL
           EVALUATE TRUE
               WHEN BK-AGE-BD > 30
                   MOVE 'FIN-CTL' TO BK-OWNER-ROLE
                   IF BK-CATEGORY = 'STKREC' OR BK-CATEGORY = 'AMOUNT'
                      OR BK-CATEGORY = 'GL-SUBL'
                       MOVE 'Y' TO WS-CAPITAL
                   END-IF
               WHEN BK-AGE-BD > 5
                   MOVE 'OPS-MGR' TO BK-OWNER-ROLE
               WHEN BK-AGE-BD > 1
                   MOVE 'OPS-SUP' TO BK-OWNER-ROLE
           END-EVALUATE
           IF BK-AGE-BD > 5
               MOVE 'ES' TO BK-STATUS
           END-IF
           MOVE RX-RUN-ID TO BK-RUN-ID
           MOVE REC-BREAK-REC TO BKF-REC
           REWRITE BKF-REC
           ADD 1 TO WS-WRITE-CNT
           ADD BK-DIFF TO WS-CTL-AMOUNT
           MOVE BK-AGE-BD TO WS-E-AGE
           DISPLAY 'RECB3200 ' BK-BREAK-ID ' ' BK-CATEGORY ' AGE '
                   WS-E-AGE ' BUCKET ' BK-BUCKET ' OWNER ' BK-OWNER-ROLE
           IF WS-CAPITAL = 'Y'
               DISPLAY 'RECB3200 ' BK-BREAK-ID
                       ' REC-BR-032 REGULATORY CAPITAL FLAG RSK/GLX'
               IF WS-MAX-SEV < 4
                   MOVE 4 TO WS-MAX-SEV
               END-IF
           END-IF.
       COPY WCPSTD.
