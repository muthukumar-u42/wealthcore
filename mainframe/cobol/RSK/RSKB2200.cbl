      *================================================================*
      * RSKB2200 - MARGIN CALL AGING                                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRSKCAGE STEP RA010 (PRE-OPEN 08:00 ET, BEFORE TRADING).   *
      * FOR EVERY UNMET CALL (OPEN OR LIQ):                            *
      *  AGE = BUSINESS DAYS AFTER THE ISSUE DATE UP TO TODAY (NYSE,   *
      *   REFU0010 COUNT).                                             *
      *  AN OPEN CALL WHOSE DUE DATE HAS PASSED (UNMET AT THE CLOSE OF *
      *   THE DUE DATE) BECOMES LIQ: LIQUIDATION REQUIRED (RSK-BR-021, *
      *   RSK-BR-023 PROPOSAL), RC 4 EXCEPTION FOR THE RISK DESK.      *
      * RESTART: RE-RUNNABLE (AGE IS RECOMPUTED, LIQ STAYS LIQ).       *
      * READ : REFCAL      I-O: RSKCALL                                *
      * RULES: RSK-BR-021, RSK-BR-023                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RSKB2200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CALL-FILE    ASSIGN TO RSKCALL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS MCF-KEY FILE STATUS IS WS-FS-MC.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CALL-FILE.
       01  MCF-REC.
           05  MCF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY RSKCCALL.
       COPY WCCALLNK.
       01  WS-FS-MC                     PIC X(2).
       01  WS-MC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-E-AMT                     PIC -(12)9.99.
       01  WS-CNT.
           05  WS-UNMET                 PIC 9(7) VALUE 0.
           05  WS-NEW-LIQ               PIC 9(7) VALUE 0.
           05  WS-LIQ                   PIC 9(7) VALUE 0.
       01  WS-UNMET-AMT                 PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RSKB2200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O CALL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RSKCALL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL WS-MC-EOF = 'Y'
               READ CALL-FILE INTO RSK-CALL-REC
                   AT END MOVE 'Y' TO WS-MC-EOF
               END-READ
               IF WS-MC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF MC-UNMET AND MC-ISSUE-DATE < RX-BUS-DATE
                       PERFORM 1000-AGE
                   END-IF
               END-IF
           END-PERFORM
           MOVE WS-UNMET-AMT TO WS-E-AMT
           DISPLAY 'RSKB2200 UNMET CALLS ' WS-UNMET ' AMOUNT '
                   WS-E-AMT ' NEWLY PAST DUE ' WS-NEW-LIQ
                   ' LIQUIDATION REQUIRED ' WS-LIQ
           MOVE WS-UNMET TO WS-CTL-COUNT
           MOVE WS-UNMET-AMT TO WS-CTL-AMOUNT
           CLOSE CALL-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE RSK-BR-021 DUE IN 2 BUSINESS DAYS; UNMET -> LIQUIDATION
       1000-AGE.
           ADD 1 TO WS-UNMET
           ADD MC-OPEN-AMT TO WS-UNMET-AMT
           INITIALIZE WC-CAL-PARMS
           MOVE 'CNT '        TO CL-FUNCTION
           MOVE 'NYSE'        TO CL-CALENDAR-ID
           MOVE MC-ISSUE-DATE TO CL-DATE-IN
           MOVE RX-BUS-DATE   TO CL-DATE-IN-2
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF CL-OK
               MOVE CL-COUNT-OUT TO MC-AGE-DAYS
           END-IF
           IF MC-OPEN AND RX-BUS-DATE > MC-DUE-DATE
               MOVE 'LIQ ' TO MC-STATUS
               ADD 1 TO WS-NEW-LIQ
               MOVE 'RSK-BR-021' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE SPACES TO ER-RECORD-KEY
               STRING MC-ACCOUNT-NO ' ' MC-ISSUE-DATE ' ' MC-SEQ
                      DELIMITED BY SIZE INTO ER-RECORD-KEY
               MOVE 'MC-DUE-DATE' TO ER-FIELD-NAME
               MOVE MC-DUE-DATE TO ER-FIELD-VALUE
               MOVE 'CALL UNMET PAST DUE - LIQUIDATION REQUIRED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF MC-LIQ
               ADD 1 TO WS-LIQ
           END-IF
           MOVE RX-RUN-ID TO MC-RUN-ID
           MOVE RSK-CALL-REC TO MCF-REC
           REWRITE MCF-REC
           IF WS-FS-MC NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON RSKCALL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT
           MOVE MC-OPEN-AMT TO WS-E-AMT
           DISPLAY 'RSKB2200 ' MC-KEY ' AGE ' MC-AGE-DAYS ' OPEN '
                   WS-E-AMT ' DUE ' MC-DUE-DATE ' ' MC-STATUS.
       COPY WCPSTD.
