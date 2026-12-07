      *================================================================*
      * CSHR8200 - DAILY CASH DECISION REPORT                          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHRDEC STEP CD020 (AFTER SORT WCSRDECN). THE DAY'S CASH  *
      * DECISIONS:                                                     *
      *   1 JOURNALS DECIDED TODAY (JRNLOG): POSTED AUTO / MAKER-CHECKER*
      *     OR REJECTED WITH THE RULE (CSH-BR-030..034);               *
      *   2 ACH DECISIONS (ACHLEDG): SUBMITTED TODAY (POSTED, SCHEDULED*
      *     WITH HOLD, REJECTED) AND RETURNS RECEIVED TODAY (R-CODES); *
      *   3 EVERY CSH REJECT / EXCEPTION OF THE DAY (ALL CSH JOBS);    *
      *   4 DECISION SUMMARY.                                          *
      * WIRES ARE DECIDED ONLINE (CSHSP003/005 IN DB2) - NOT IN BATCH. *
      * IN : JRNLOG, ACHLEDG (KSDS), DECIN (SORTED CSH REJECTS)        *
      * OUT: RPTOUT -> WCL.CSH.JCSHRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : CSH-BR-030..036, CSH-BR-040..046, BO-006, WC-NFR-004   *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT JLOG-FILE    ASSIGN TO JRNLOG
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS JLF-KEY FILE STATUS IS WS-FS-JL.
           SELECT ACH-FILE     ASSIGN TO ACHLEDG
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ALF-KEY FILE STATUS IS WS-FS-AL.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  JLOG-FILE.
       01  JLF-REC.
           05  JLF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  ACH-FILE.
       01  ALF-REC.
           05  ALF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  DECIN-FILE RECORDING MODE F.
       01  DECIN-REC                    PIC X(400).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCRPTRJW.
       01  WS-FS-JL                     PIC X(2).
       01  WS-FS-AL                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-DECISION                  PIC X(24).
       01  WS-CNT.
           05  WS-J-AUTO                PIC 9(7) VALUE 0.
           05  WS-J-MKCK                PIC 9(7) VALUE 0.
           05  WS-J-RJ                  PIC 9(7) VALUE 0.
           05  WS-A-PO                  PIC 9(7) VALUE 0.
           05  WS-A-SC                  PIC 9(7) VALUE 0.
           05  WS-A-RJ                  PIC 9(7) VALUE 0.
           05  WS-A-RT                  PIC 9(7) VALUE 0.
           05  WS-J-AMT                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-A-RT-AMT              PIC S9(15)V99 COMP-3 VALUE 0.
       COPY CSHCJLOG.
       COPY CSHCACHL.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT JLOG-FILE ACH-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-JL NOT = '00' OR WS-FS-AL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON JRNLOG/ACHLEDG' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CSH' TO RP-APP
           MOVE 'DAILY CASH DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-JOURNALS
           PERFORM 2000-ACH
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE JLOG-FILE ACH-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CSH-BR-030..034 JOURNAL APPROVAL: SAME CLIENT AUTO,
      *> THIRD PARTY LOA + MAKER-CHECKER, IRA LIMITS
       1000-JOURNALS.
           MOVE 'JOURNAL DECISIONS (CSHB5400)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'REQUEST ID       FROM       TO                '
                  ' AMOUNT'
                  ' IRA YEAR DECISION                 RULE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ JLOG-FILE INTO CSH-JOURNAL-LOG
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND JL-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   EVALUATE TRUE
                       WHEN JL-REJECTED
                           ADD 1 TO WS-J-RJ
                           MOVE 'REJECTED' TO WS-DECISION
                       WHEN JL-APPROVAL = 'MKCK'
                           ADD 1 TO WS-J-MKCK
                           ADD JL-AMOUNT TO WS-J-AMT
                           MOVE 'APPROVED MAKER-CHECKER' TO WS-DECISION
                       WHEN OTHER
                           ADD 1 TO WS-J-AUTO
                           ADD JL-AMOUNT TO WS-J-AMT
                           MOVE 'APPROVED AUTO' TO WS-DECISION
                   END-EVALUATE
                   MOVE JL-AMOUNT TO RP-E-AMT
                   STRING JL-REQUEST-ID ' ' JL-FROM-ACCT ' '
                          JL-TO-ACCT ' ' RP-E-AMT ' ' JL-IRA-CODE '  '
                          JL-TAX-YEAR ' ' WS-DECISION ' ' JL-RULE-ID
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-J-AUTO + WS-J-MKCK + WS-J-RJ = 0
               MOVE '   NONE - NO JOURNALS DECIDED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE CSH-BR-040..046 ACH: ROUTING, CUT-OFF, AVAILABLE FUNDS,
      *> 10-DAY HOLD, RETURN CODES
       2000-ACH.
           MOVE 'ACH DECISIONS AND RETURNS (CSHB5200)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'REQUEST ID       ACCOUNT    D             AMOUNT'
                  ' EFF DATE ST DECISION                 RULE/RC'
                  '      HOLD UNTIL'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ACH-FILE INTO CSH-ACH-LEDGER
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   IF AL-SUBMIT-DATE = RX-BUS-DATE OR
                      (AL-RETURNED AND AL-RETURN-DATE = RX-BUS-DATE)
                       ADD 1 TO WS-READ-CNT
                       PERFORM 2100-ACH-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-A-PO + WS-A-SC + WS-A-RJ + WS-A-RT = 0
               MOVE '   NONE - NO ACH DECISIONS TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-ACH-LINE.
           EVALUATE TRUE
               WHEN AL-RETURNED
                   ADD 1 TO WS-A-RT
                   ADD AL-AMOUNT TO WS-A-RT-AMT
                   MOVE 'RETURNED BY RDFI' TO WS-DECISION
               WHEN AL-REJECTED
                   ADD 1 TO WS-A-RJ
                   MOVE 'REJECTED' TO WS-DECISION
               WHEN AL-SCHEDULED
                   ADD 1 TO WS-A-SC
                   MOVE 'ACCEPTED - FUNDS ON HOLD' TO WS-DECISION
               WHEN OTHER
                   ADD 1 TO WS-A-PO
                   MOVE 'ACCEPTED - POSTED' TO WS-DECISION
           END-EVALUATE
           MOVE AL-AMOUNT TO RP-E-AMT
           IF AL-RETURNED
               STRING AL-REQUEST-ID ' ' AL-ACCOUNT-NO ' ' AL-DIRECTION
                      ' ' RP-E-AMT ' ' AL-EFF-DATE ' ' AL-STATUS ' '
                      WS-DECISION ' ' AL-RETURN-CODE '          '
                      AL-HOLD-UNTIL
                      DELIMITED BY SIZE INTO RP-TEXT
           ELSE
               STRING AL-REQUEST-ID ' ' AL-ACCOUNT-NO ' ' AL-DIRECTION
                      ' ' RP-E-AMT ' ' AL-EFF-DATE ' ' AL-STATUS ' '
                      WS-DECISION ' ' AL-RULE-ID ' ' AL-HOLD-UNTIL
                      DELIMITED BY SIZE INTO RP-TEXT
           END-IF
           PERFORM 8020-RPT-DETAIL.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-J-AUTO TO RP-E-CNT
           STRING 'JOURNALS APPROVED AUTO           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-J-MKCK TO RP-E-CNT
           STRING 'JOURNALS APPROVED MAKER-CHECKER  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-J-RJ TO RP-E-CNT
           STRING 'JOURNALS REJECTED                ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-J-AMT TO RP-E-AMT
           STRING 'JOURNAL AMOUNT APPROVED       ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-PO TO RP-E-CNT
           STRING 'ACH ACCEPTED AND POSTED          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-SC TO RP-E-CNT
           STRING 'ACH ACCEPTED ON HOLD             ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-RJ TO RP-E-CNT
           STRING 'ACH REJECTED                     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-RT TO RP-E-CNT
           MOVE WS-A-RT-AMT TO RP-E-AMT
           STRING 'ACH RETURNS RECEIVED             ' RP-E-CNT
                  '  AMOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'CSH REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-J-AUTO + WS-J-MKCK + WS-J-RJ
                 + WS-A-PO + WS-A-SC + WS-A-RJ + WS-A-RT
                 + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
