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
      *   3 CHECKS DECIDED TODAY (CHKLOG): ISSUED TO THE OWNER /      *
      *     THIRD PARTY (MAKER-CHECKER) OR REJECTED WITH THE RULE     *
      *     (CSHB5300, CSH-BR-030..034);                               *
      *   4 WITHDRAWAL LIMIT REVIEW (WDLREV, CSHB5500): PER ACCOUNT    *
      *     WITH A WITHDRAWAL TODAY - OK, EXCP (OVER LIMIT / BLOCKED)  *
      *     OR REVW (MARGIN CAP NOT VERIFIED, RAPID MOVEMENT SV-05);   *
      *   5 BENEFICIARY OFAC RE-SCREEN (OFACRES, CSHB5600): NEW HITS,  *
      *     HITS STILL OPEN FOR COMPLIANCE, CLEARED BENEFICIARIES;     *
      *   6 BALANCE ROLL (CASHHIST, CSHB2300): ACCOUNTS ROLLED, NEW,    *
      *     OK AND BREAK (REC-BR-010), BREAKS AND NEW ACCOUNTS LISTED; *
      *   7 TD CASH PROJECTION (PROJCUR, CSHB2100): SHORT ACCOUNTS AND*
      *     ACCOUNTS WITH PENDING TRADE CASH OR SCHEDULED ACH, TOTALS; *
      *   8 LARGE CASH MOVEMENTS (LRGCUR, CSHR7200): LARGE MOVEMENTS  *
      *     AND ACCOUNTS FLAGGED FOR AGGREGATE REVIEW;                *
      *   9 15c3-3 FREE-CREDIT FILE (FREECUR, CSHB7300): CUSTOMER      *
      *     ACCOUNTS WITH A CREDIT TOTAL, FREE CREDITS, SHORT         *
      *     PROCEEDS, IN-TRANSIT CREDITS, HOUSE ACCOUNTS EXCLUDED;     *
      *  10 EVERY CSH REJECT / EXCEPTION OF THE DAY (ALL CSH JOBS);    *
      *  11 DECISION SUMMARY.                                          *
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
           SELECT CKLOG-FILE   ASSIGN TO CHKLOG
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CKF-KEY FILE STATUS IS WS-FS-CK.
           SELECT OFC-FILE     ASSIGN TO OFACRES
               ORGANIZATION IS SEQUENTIAL.
           SELECT WDL-FILE     ASSIGN TO WDLREV
               ORGANIZATION IS SEQUENTIAL.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT ROL-FILE     ASSIGN TO CASHHIST
               ORGANIZATION IS SEQUENTIAL.
           SELECT PRJ-FILE     ASSIGN TO PROJIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT LRG-FILE     ASSIGN TO LRGIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT FRE-FILE     ASSIGN TO FREEIN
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
       FD  CKLOG-FILE.
       01  CKF-REC.
           05  CKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  OFC-FILE RECORDING MODE F.
       01  OFC-IN                       PIC X(200).
       FD  WDL-FILE RECORDING MODE F.
       01  WDL-IN                       PIC X(250).
       FD  DECIN-FILE RECORDING MODE F.
       01  DECIN-REC                    PIC X(400).
       FD  ROL-FILE RECORDING MODE F.
       01  ROL-IN                       PIC X(200).
       FD  PRJ-FILE RECORDING MODE F.
       01  PRJ-IN                       PIC X(200).
       FD  LRG-FILE RECORDING MODE F.
       01  LRG-IN                       PIC X(150).
       FD  FRE-FILE RECORDING MODE F.
       01  FRE-IN                       PIC X(200).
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
       01  WS-FS-CK                     PIC X(2).
       01  WS-C-CNT                     PIC 9(7) VALUE 0.
       01  WS-C-OWN                     PIC 9(7) VALUE 0.
       01  WS-C-MKCK                    PIC 9(7) VALUE 0.
       01  WS-C-RJ                      PIC 9(7) VALUE 0.
       01  WS-C-AMT                     PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-C-NO                      PIC 9(10).
       01  WS-W-CNT                     PIC 9(7) VALUE 0.
       01  WS-W-OK                      PIC 9(7) VALUE 0.
       01  WS-W-EXCP                    PIC 9(7) VALUE 0.
       01  WS-W-REVW                    PIC 9(7) VALUE 0.
       01  WS-W-CAP                     PIC ----,---,---,--9.99.
       01  WS-O-CNT                     PIC 9(7) VALUE 0.
       01  WS-O-CLR                     PIC 9(7) VALUE 0.
       01  WS-O-HIT                     PIC 9(7) VALUE 0.
       01  WS-O-RVW                     PIC 9(7) VALUE 0.
       01  WS-O-SCORE                   PIC 9.9999.
       01  WS-IN-EOF                    PIC X(1).
       01  WS-R-CNT                     PIC 9(7) VALUE 0.
       01  WS-R-NEW                     PIC 9(7) VALUE 0.
       01  WS-R-OK                      PIC 9(7) VALUE 0.
       01  WS-R-BRK                     PIC 9(7) VALUE 0.
       01  WS-R-DIFF                    PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-R-OPEN                    PIC ---,---,---,--9.99.
       01  WS-R-DAY                     PIC ---,---,---,--9.99.
       01  WS-R-DIF                     PIC ---,---,---,--9.99.
       01  WS-R-CLOSE                   PIC ---,---,---,--9.99.
       01  WS-R-LINE                    PIC X(132).
       01  WS-P-CNT                     PIC 9(7) VALUE 0.
       01  WS-P-SHORT                   PIC 9(7) VALUE 0.
       01  WS-P-PEND                    PIC 9(7) VALUE 0.
       01  WS-P-OK                      PIC 9(7) VALUE 0.
       01  WS-P-SETT                    PIC ---,---,---,--9.99.
       01  WS-P-BUY                     PIC ---,---,---,--9.99.
       01  WS-P-SELL                    PIC ---,---,---,--9.99.
       01  WS-P-PROJ                    PIC ---,---,---,--9.99.
       01  WS-P-TPROJ                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-L-CNT                     PIC 9(7) VALUE 0.
       01  WS-L-MOVE                    PIC 9(7) VALUE 0.
       01  WS-L-AGG                     PIC 9(7) VALUE 0.
       01  WS-L-AMT                     PIC ---,---,---,--9.99.
       01  WS-L-CR                      PIC ---,---,---,--9.99.
       01  WS-L-DR                      PIC ---,---,---,--9.99.
       01  WS-F-CNT                     PIC 9(7) VALUE 0.
       01  WS-F-CUST                    PIC 9(7) VALUE 0.
       01  WS-F-HOUSE                   PIC 9(7) VALUE 0.
       01  WS-F-WITH                    PIC 9(7) VALUE 0.
       01  WS-F-DATE                    PIC 9(8) VALUE 0.
       01  WS-F-FREE                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-F-SHORT                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-F-TRANS                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-F-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-F-SWEEP                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-F-E1                      PIC ---,---,---,--9.99.
       01  WS-F-E2                      PIC ---,---,---,--9.99.
       01  WS-F-E3                      PIC ---,---,---,--9.99.
       01  WS-F-E4                      PIC ---,---,---,--9.99.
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
       COPY CSHCCHKLOG.
       COPY CSHCWDLM.
       COPY CSHCOFAC.
       COPY CSHCHIST.
       COPY CSHCPROJ.
       COPY CSHCLRGM.
       COPY CSHCFREE.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT JLOG-FILE ACH-FILE CKLOG-FILE WDL-FILE OFC-FILE
                      ROL-FILE PRJ-FILE LRG-FILE FRE-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-JL NOT = '00' OR WS-FS-AL NOT = '00'
              OR WS-FS-CK NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON JRNLOG/ACHLEDG/CHKLOG'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CSH' TO RP-APP
           MOVE 'DAILY CASH DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-JOURNALS
           PERFORM 2000-ACH
           PERFORM 2500-CHECKS
           PERFORM 2700-WITHDRAWALS
           PERFORM 2900-OFAC
           PERFORM 2950-ROLL
           PERFORM 2970-PROJECTION
           PERFORM 2980-LARGE
           PERFORM 2990-FREE-CREDIT
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE JLOG-FILE ACH-FILE CKLOG-FILE WDL-FILE OFC-FILE
                 ROL-FILE PRJ-FILE LRG-FILE FRE-FILE
                 REJECT-FILE AUDHIST-FILE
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
           MOVE WS-C-AMT TO RP-E-AMT
           MOVE WS-C-OWN TO RP-E-CNT
           MOVE WS-C-MKCK TO RP-E-PAGE
           STRING 'CHECKS ISSUED TO OWNER       ' RP-E-CNT
                  ' THIRD PARTY (MAKER-CHECKER) ' RP-E-PAGE
                  '  AMOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-RJ TO RP-E-CNT
           STRING 'CHECKS REJECTED              ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-W-OK TO RP-E-CNT
           STRING 'WITHDRAWAL REVIEW OK         ' RP-E-CNT
                  '  EXCEPTIONS ' WS-W-EXCP '  REVIEW ' WS-W-REVW
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-O-CLR TO RP-E-CNT
           STRING 'BENEFICIARIES CLEAR          ' RP-E-CNT
                  '  NEW HITS ' WS-O-HIT '  OPEN HITS ' WS-O-RVW
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-SHORT TO RP-E-CNT
           STRING 'TD PROJECTION SHORT ACCOUNTS ' RP-E-CNT
                  '  WITH PENDING ' WS-P-PEND
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-L-MOVE TO RP-E-CNT
           STRING 'LARGE CASH MOVEMENTS         ' RP-E-CNT
                  '  AGG REVIEW ' WS-L-AGG
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-F-TOTAL TO RP-E-AMT
           STRING '15C3-3 CUSTOMER CREDIT TOTAL ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-R-CNT TO RP-E-CNT
           STRING 'BALANCE ROLL ACCOUNTS        ' RP-E-CNT
                  '  NEW ' WS-R-NEW '  BREAK ' WS-R-BRK
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-J-AUTO + WS-J-MKCK + WS-J-RJ
                 + WS-O-CNT
                 + WS-W-CNT
                 + WS-C-CNT
                 + WS-A-PO + WS-A-SC + WS-A-RJ + WS-A-RT
                 + RJ-TODAY-CNT.
      *> RULE CSH-BR-030..034 CHECK ISSUE: OWNER PAYEE, THIRD PARTY
      *> LOA + MAKER-CHECKER + AML REVIEW, IRA DISTRIBUTION CODES
       2500-CHECKS.
           MOVE 'CHECK DECISIONS (CSHB5300)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'REQUEST ID       ACCOUNT     CHECK NO  P       '
                  ' AMOUNT'
                  ' IRA DECISION                 RULE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ CKLOG-FILE INTO CSH-CHECK-LOG
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND CK-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-C-CNT
                   MOVE CK-CHECK-NO TO WS-C-NO
                   EVALUATE TRUE
                       WHEN CK-REJECTED
                           ADD 1 TO WS-C-RJ
                           MOVE 'REJECTED' TO WS-DECISION
                       WHEN CK-APPROVAL = 'MKCK'
                           ADD 1 TO WS-C-MKCK
                           ADD CK-AMOUNT TO WS-C-AMT
                           MOVE 'ISSUED THIRD PARTY MKCK' TO WS-DECISION
                       WHEN OTHER
                           ADD 1 TO WS-C-OWN
                           ADD CK-AMOUNT TO WS-C-AMT
                           MOVE 'ISSUED TO OWNER' TO WS-DECISION
                   END-EVALUATE
                   MOVE CK-AMOUNT TO RP-E-AMT
                   STRING CK-REQUEST-ID ' ' CK-ACCOUNT-NO ' '
                          WS-C-NO ' ' CK-PAYEE-TYPE ' ' RP-E-AMT ' '
                          CK-IRA-CODE '  ' WS-DECISION ' ' CK-RULE-ID
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-C-CNT = 0
               MOVE '   NONE - NO CHECKS DECIDED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE CSH-BR-030 WITHDRAWAL LIMIT REVIEW BY CSHB5500 (SECOND
      *> LINE ON ACH WITHDRAWALS, CHECKS AND JOURNAL DEBITS)
       2700-WITHDRAWALS.
           MOVE 'WITHDRAWAL LIMIT REVIEW (CSHB5500)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    TY WITHDRAWALS            LIMIT'
                  '  MARGIN CAP RESULT REASON   RULE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ WDL-FILE INTO CSH-WDL-REVIEW
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND WL-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-W-CNT
                   EVALUATE WL-RESULT
                       WHEN 'EXCP' ADD 1 TO WS-W-EXCP
                       WHEN 'REVW' ADD 1 TO WS-W-REVW
                       WHEN OTHER  ADD 1 TO WS-W-OK
                   END-EVALUATE
                   MOVE WL-TOTAL-WD   TO RP-E-AMT
                   MOVE WL-LIMIT      TO RP-E-AMT2
                   MOVE WL-MARGIN-CAP TO WS-W-CAP
                   STRING WL-ACCOUNT-NO ' ' WL-ACCT-TYPE ' ' RP-E-AMT
                          ' ' RP-E-AMT2 ' ' WS-W-CAP ' '
                          WL-RESULT '   ' WL-REASON ' ' WL-RULE-ID
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-W-CNT = 0
               MOVE '   NONE - NO WITHDRAWALS REVIEWED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE CLI-BR-021 BENEFICIARY WATCH-LIST RE-SCREEN BY CSHB5600
       2900-OFAC.
           MOVE 'BENEFICIARY OFAC RE-SCREEN (CSHB5600)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'BENEFICIARY          ACCOUNT    T BENEFICIARY NAME'
                  '                        RESULT ENTRY      SCORE'
                  ' MATCH ACTION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ OFC-FILE INTO CSH-OFAC-RES
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND OF-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-O-CNT
                   EVALUATE OF-RESULT
                       WHEN 'HIT'  ADD 1 TO WS-O-HIT
                       WHEN 'RVW'  ADD 1 TO WS-O-RVW
                       WHEN OTHER  ADD 1 TO WS-O-CLR
                   END-EVALUATE
                   MOVE OF-SCORE TO WS-O-SCORE
                   STRING OF-BENEF-ID ' ' OF-ACCOUNT-NO ' '
                          OF-TIER ' ' OF-NAME ' ' OF-RESULT '   '
                          OF-WATCH-ENTRY ' ' WS-O-SCORE ' '
                          OF-MATCH-TYPE '  ' OF-ACCT-ACTION
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-O-CNT = 0
               MOVE '   NONE - NO BENEFICIARIES SCREENED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE REC-BR-010 BALANCE ROLL BY CSHB2300: OPENING CASH NET
      *> (PREVIOUS ROLL CLOSING) + DAY NET = CLOSING CASH NET
       2950-ROLL.
           MOVE 'BALANCE ROLL (CSHB2300)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    CLIENT     TY        OPENING'
                  '         DAY NET        CLOSING'
                  '  MOVES RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ROL-FILE INTO CSH-CASH-HIST-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND CH-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-R-CNT
                   EVALUATE CH-RECON
                       WHEN 'BREAK' ADD 1 TO WS-R-BRK
                       WHEN 'NEW  ' ADD 1 TO WS-R-NEW
                       WHEN OTHER   ADD 1 TO WS-R-OK
                   END-EVALUATE
                   IF CH-RECON NOT = 'OK   '
                       COMPUTE WS-R-DIFF =
                           CH-CASH-NET - CH-OPEN-NET - CH-DAY-NET
                       MOVE CH-OPEN-NET TO WS-R-OPEN
                       MOVE CH-DAY-NET  TO WS-R-DAY
                       MOVE WS-R-DIFF   TO WS-R-DIF
                       MOVE CH-CASH-NET TO WS-R-CLOSE
                       STRING CH-ACCOUNT-NO ' ' CH-CLIENT-ID ' '
                              CH-ACCT-TYPE ' ' WS-R-OPEN ' '
                              WS-R-DAY ' ' WS-R-CLOSE ' '
                              CH-DAY-CNT(3:3) ' ' CH-RECON
                              DELIMITED BY SIZE INTO RP-TEXT
                       IF CH-RECON = 'BREAK'
                           MOVE WS-R-DIFF TO WS-R-DIF
                           MOVE RP-TEXT TO WS-R-LINE
                           MOVE SPACES TO RP-TEXT
                           STRING FUNCTION TRIM(WS-R-LINE)
                                  ' DIFFERENCE ' WS-R-DIF ' REC-BR-010'
                                  DELIMITED BY SIZE INTO RP-TEXT
                       END-IF
                       PERFORM 8020-RPT-DETAIL
                   END-IF
               END-IF
           END-PERFORM
           IF WS-R-CNT = 0
               MOVE '   NONE - NO ACCOUNTS ROLLED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-R-OK TO RP-E-CNT
           STRING 'ACCOUNTS ROLLED ' WS-R-CNT '  OK ' RP-E-CNT
                  '  NEW ' WS-R-NEW '  BREAK ' WS-R-BRK
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE CSH-BR-001 TD CASH PROJECTION BY CSHB2100: SETTLED NET +
      *> PENDING SELLS - PENDING BUYS; AVAILABLE EXCLUDES SALE PROCEEDS
       2970-PROJECTION.
           MOVE 'TD CASH PROJECTION (CSHB2100)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    CLIENT     TY    SETTLED NET'
                  '    PEND BUYS   PEND SELLS'
                  '   PROJECTED TD STATUS NEXT STL'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PRJ-FILE INTO CSH-PROJ-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND PJ-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-P-CNT
                   ADD PJ-PROJ-TD TO WS-P-TPROJ
                   EVALUATE PJ-STATUS
                       WHEN 'SHORT' ADD 1 TO WS-P-SHORT
                       WHEN 'PEND ' ADD 1 TO WS-P-PEND
                       WHEN OTHER   ADD 1 TO WS-P-OK
                   END-EVALUATE
                   IF PJ-STATUS NOT = 'OK   '
                       MOVE PJ-SETTLED-NET TO WS-P-SETT
                       MOVE PJ-PEND-BUY    TO WS-P-BUY
                       MOVE PJ-PEND-SELL   TO WS-P-SELL
                       MOVE PJ-PROJ-TD     TO WS-P-PROJ
                       STRING PJ-ACCOUNT-NO ' ' PJ-CLIENT-ID ' '
                              PJ-ACCT-TYPE ' ' WS-P-SETT ' '
                              WS-P-BUY ' ' WS-P-SELL ' '
                              WS-P-PROJ ' ' PJ-STATUS ' '
                              PJ-NEXT-SETTLE
                              DELIMITED BY SIZE INTO RP-TEXT
                       PERFORM 8020-RPT-DETAIL
                   END-IF
               END-IF
           END-PERFORM
           IF WS-P-CNT = 0
               MOVE '   NONE - NO PROJECTION FOR TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-P-TPROJ TO RP-E-AMT
           STRING 'ACCOUNTS PROJECTED ' WS-P-CNT
                  '  SHORT ' WS-P-SHORT
                  '  WITH PENDING ' WS-P-PEND
                  '  OK ' WS-P-OK
                  '  PROJECTED TD TOTAL ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> LARGE CASH MOVEMENTS REPORTED BY CSHR7200 (THRESHOLD IN THE
      *> ITEM); AGG = CREDITS OR DEBITS OF THE DAY REACH THE THRESHOLD
      *> WITHOUT ONE LARGE MOVEMENT (REVIEW)
       2980-LARGE.
           MOVE 'LARGE CASH MOVEMENTS (CSHR7200)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    KIND MOVE ID          TYPE D'
                  '           AMOUNT  DAY CREDITS    DAY DEBITS'
                  ' APP SOURCE REFERENCE      ST'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ LRG-FILE INTO CSH-LARGE-MOVE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND LM-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-L-CNT
                   IF LM-KIND = 'AGG'
                       ADD 1 TO WS-L-AGG
                   ELSE
                       ADD 1 TO WS-L-MOVE
                   END-IF
                   MOVE LM-AMOUNT      TO WS-L-AMT
                   MOVE LM-DAY-CREDITS TO WS-L-CR
                   MOVE LM-DAY-DEBITS  TO WS-L-DR
                   STRING LM-ACCOUNT-NO ' ' LM-KIND ' '
                          LM-MOVE-ID ' ' LM-TYPE ' ' LM-DIRECTION ' '
                          WS-L-AMT ' ' WS-L-CR ' ' WS-L-DR ' '
                          LM-SOURCE-APP ' '
                          LM-SOURCE-REF ' ' LM-STATUS
                          DELIMITED BY SIZE INTO RP-TEXT
                   IF LM-KIND = 'AGG'
                       MOVE RP-TEXT TO WS-R-LINE
                       MOVE SPACES TO RP-TEXT
                       STRING FUNCTION TRIM(WS-R-LINE) ' REVIEW'
                              DELIMITED BY SIZE INTO RP-TEXT
                   END-IF
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-L-CNT = 0
               MOVE '   NONE - NO LARGE CASH MOVEMENTS TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-L-MOVE TO RP-E-CNT
           STRING 'LARGE MOVEMENTS ' RP-E-CNT
                  '  ACCOUNTS FLAGGED AGG ' WS-L-AGG
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE CUS-BR-020 / CUS-BR-022 15c3-3 FREE-CREDIT FILE BY
      *> CSHB7300: FREE CREDITS + SHORT PROCEEDS + IN-TRANSIT CREDITS
       2990-FREE-CREDIT.
           MOVE '15C3-3 FREE-CREDIT FILE (CSHB7300)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    CLIENT     TY CLS       FREE CREDIT'
                  '   SHORT CREDIT      IN-TRANSIT'
                  '   CREDIT TOTAL'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ FRE-FILE INTO CSH-FREE-CREDIT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND FC-REC-TYPE = 'HD'
                   MOVE FC-BUS-DATE TO WS-F-DATE
               END-IF
               IF WS-IN-EOF NOT = 'Y' AND FC-REC-TYPE = 'FC'
                  AND FC-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-F-CNT
                   IF FC-CLASS = 'HOUS'
                       ADD 1 TO WS-F-HOUSE
                   ELSE
                       ADD 1 TO WS-F-CUST
                       ADD FC-FREE-CREDIT  TO WS-F-FREE
                       ADD FC-SHORT-CREDIT TO WS-F-SHORT
                       ADD FC-INTRANSIT    TO WS-F-TRANS
                       ADD FC-CREDIT-TOTAL TO WS-F-TOTAL
                       ADD FC-SWEEP-EXCL   TO WS-F-SWEEP
                   END-IF
                   IF FC-CREDIT-TOTAL > 0
                       ADD 1 TO WS-F-WITH
                       MOVE FC-FREE-CREDIT  TO WS-F-E1
                       MOVE FC-SHORT-CREDIT TO WS-F-E2
                       MOVE FC-INTRANSIT    TO WS-F-E3
                       MOVE FC-CREDIT-TOTAL TO WS-F-E4
                       STRING FC-ACCOUNT-NO ' ' FC-CLIENT-ID ' '
                              FC-ACCT-TYPE ' ' FC-CLASS ' '
                              WS-F-E1 ' ' WS-F-E2 ' ' WS-F-E3 ' '
                              WS-F-E4
                              DELIMITED BY SIZE INTO RP-TEXT
                       PERFORM 8020-RPT-DETAIL
                   END-IF
               END-IF
           END-PERFORM
           IF WS-F-CNT = 0
               MOVE '   NONE - NO FREE-CREDIT FILE FOR TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-F-FREE  TO WS-F-E1
           MOVE WS-F-SHORT TO WS-F-E2
           MOVE WS-F-TRANS TO WS-F-E3
           MOVE WS-F-TOTAL TO WS-F-E4
           STRING 'CUSTOMER ACCOUNTS ' WS-F-CUST
                  '  WITH CREDITS ' WS-F-WITH
                  '  HOUSE EXCLUDED ' WS-F-HOUSE
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           STRING 'FREE CREDITS ' WS-F-E1
                  '  SHORT ' WS-F-E2
                  '  IN-TRANSIT ' WS-F-E3
                  '  CREDIT TOTAL ' WS-F-E4
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-F-SWEEP TO WS-F-E1
           STRING 'SWEEP AT PROGRAM BANKS EXCLUDED (CUS-BR-022) '
                  WS-F-E1
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
