      *================================================================*
      * GLXB5300 - TRIAL BALANCE                                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JGLXTBAL STEP TB010, AFTER THE LAST JGLXPOST OF THE NIGHT.  *
      * READS GLX.BALANCE (ACCOUNT + COST CENTRE + PERIOD) IN KEY ORDER *
      * AND PRINTS THE TRIAL BALANCE OF THE CURRENT GL PERIOD: ONE LINE *
      * PER ACCOUNT/COST CENTRE (DR OR CR BALANCE), ACCOUNT TOTALS AND  *
      * A COST-CENTRE SUMMARY. EVERY PERIOD ON FILE IS PROVEN.          *
      *   SUM DR <> SUM CR FOR ANY PERIOD       -> RC 8  (GLX-BR-032)   *
      *   SUSPENSE 2900-00 <> 0                 -> RC 4  (GLX-BR-004)   *
      *   SUSPENSE <> 0 ON THE MONTH-END DATE   -> RC 8  (GLX-BR-030)   *
      * THE COST-CENTRE SUMMARY IS INFORMATIONAL: INTER-CENTRE DUE-TO / *
      * DUE-FROM IS NOT POSTED, SO A CENTRE ALONE NEED NOT NET TO ZERO. *
      * RULES : GLX-BR-032, GLX-BR-030, GLX-BR-004                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. GLXB5300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BAL-FILE     ASSIGN TO GLXBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS GBF-KEY FILE STATUS IS WS-FS-GB.
           SELECT COA-FILE     ASSIGN TO GLXCOA
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS COF-KEY FILE STATUS IS WS-FS-CO.
           SELECT RPT-FILE     ASSIGN TO TBALRPT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BAL-FILE.
       01  GBF-REC.
           05  GBF-KEY                  PIC X(22).
           05  FILLER                   PIC X(128).
       FD  COA-FILE.
       01  COF-REC.
           05  COF-KEY                  PIC X(10).
           05  FILLER                   PIC X(140).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-GB                     PIC X(2).
       01  WS-FS-CO                     PIC X(2).
       01  WS-PERIOD                    PIC 9(6).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-FOUND                     PIC X(1).
       01  WS-BAL                       PIC S9(15)V99 COMP-3.
       01  WS-SUSPENSE                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-PRV-ACCT                  PIC X(10) VALUE SPACES.
       01  WS-ACCT-DR                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-ACCT-CR                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-TOT-DR                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-TOT-CR                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-LINES                     PIC S9(4) COMP VALUE 99.
       01  WS-PAGE                      PIC 9(4) VALUE 0.
      *    EVERY PERIOD ON FILE (PROOF) AND EVERY COST CENTRE (SUMMARY)
       01  WS-PER-CNT                   PIC S9(4) COMP VALUE 0.
       01  WS-PER-TAB.
           05  WS-PER OCCURS 60.
               10  WS-PER-ID            PIC 9(6).
               10  WS-PER-DR            PIC S9(15)V99 COMP-3.
               10  WS-PER-CR            PIC S9(15)V99 COMP-3.
       01  WS-CC-CNT                    PIC S9(4) COMP VALUE 0.
       01  WS-CC-TAB.
           05  WS-CC OCCURS 300.
               10  WS-CC-ID             PIC X(6).
               10  WS-CC-DR             PIC S9(15)V99 COMP-3.
               10  WS-CC-CR             PIC S9(15)V99 COMP-3.
       01  H1.
           05  FILLER  PIC X(1)  VALUE '1'.
           05  FILLER  PIC X(10) VALUE 'GLXB5300'.
           05  FILLER  PIC X(40) VALUE
               'WEALTHCORE GENERAL LEDGER TRIAL BALANCE'.
           05  FILLER  PIC X(8)  VALUE 'PERIOD '.
           05  H1-PERIOD PIC 9(6).
           05  FILLER  PIC X(13) VALUE '  BUS DATE '.
           05  H1-BDATE PIC 9(8).
           05  FILLER  PIC X(10) VALUE '   RUN '.
           05  H1-RUN  PIC X(16).
           05  FILLER  PIC X(7)  VALUE ' PAGE '.
           05  H1-PAGE PIC ZZZ9.
           05  FILLER  PIC X(10) VALUE SPACES.
       01  H2.
           05  FILLER  PIC X(1)  VALUE '0'.
           05  FILLER  PIC X(57) VALUE
               'ACCOUNT    COST-C ACCOUNT NAME'.
           05  FILLER  PIC X(6)  VALUE 'TYPE'.
           05  FILLER  PIC X(23) VALUE '        DEBIT BALANCE'.
           05  FILLER  PIC X(46) VALUE '         CREDIT BALANCE'.
       01  D1.
           05  D1-CC   PIC X(1).
           05  D1-ACCT PIC X(11).
           05  D1-COST PIC X(7).
           05  D1-NAME PIC X(38).
           05  D1-TYPE PIC X(6).
           05  D1-DR   PIC Z,ZZZ,ZZZ,ZZZ,ZZ9.99-.
           05  FILLER  PIC X(2) VALUE SPACES.
           05  D1-CR   PIC Z,ZZZ,ZZZ,ZZZ,ZZ9.99-.
           05  FILLER  PIC X(26) VALUE SPACES.
       COPY GLXCBAL.
       COPY GLXCCOA.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'GLXB5300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           OPEN INPUT BAL-FILE COA-FILE
           OPEN OUTPUT RPT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-GB NOT = '00' OR WS-FS-CO NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON GLXBAL/GLXCOA' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL END-OF-INPUT
               READ BAL-FILE NEXT RECORD INTO GLX-BALANCE-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF NOT END-OF-INPUT
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-BALANCE
               END-IF
           END-PERFORM
           PERFORM 2500-ACCOUNT-TOTAL
           PERFORM 3000-TOTALS
           PERFORM 3100-CC-SUMMARY
           PERFORM 3200-PERIOD-PROOF
           CLOSE BAL-FILE COA-FILE RPT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE GLX-BR-032 EVERY PERIOD: SUM DR = SUM CR
       2000-BALANCE.
           PERFORM 2100-PERIOD-ACCUM
           IF GB-PERIOD NOT = WS-PERIOD
               EXIT PARAGRAPH
           END-IF
           MOVE GB-CLOSING TO WS-BAL
           IF GB-GL-ACCT = '2900-00'
               ADD WS-BAL TO WS-SUSPENSE
           END-IF
           IF GB-GL-ACCT NOT = WS-PRV-ACCT
               PERFORM 2500-ACCOUNT-TOTAL
               MOVE GB-GL-ACCT TO WS-PRV-ACCT
           END-IF
           PERFORM 2200-CC-ACCUM
           MOVE SPACES TO D1
           MOVE ' ' TO D1-CC
           MOVE GB-GL-ACCT TO D1-ACCT
           MOVE GB-COST-CTR TO D1-COST
           MOVE GB-GL-ACCT TO COF-KEY
           READ COA-FILE INTO GLX-COA-REC
               INVALID KEY MOVE '** NOT IN CHART OF ACCOUNTS **'
                               TO CO-NAME
                           MOVE '?' TO CO-TYPE
           END-READ
           MOVE CO-NAME TO D1-NAME
           MOVE CO-TYPE TO D1-TYPE
           IF WS-BAL >= 0
               MOVE WS-BAL TO D1-DR
               ADD WS-BAL TO WS-ACCT-DR WS-TOT-DR
           ELSE
               COMPUTE D1-CR = 0 - WS-BAL
               SUBTRACT WS-BAL FROM WS-ACCT-CR WS-TOT-CR
           END-IF
           PERFORM 8000-PRINT-D1
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-CTL-COUNT.
       2100-PERIOD-ACCUM.
           MOVE 'N' TO WS-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PER-CNT
               IF WS-PER-ID(WS-I) = GB-PERIOD
                   MOVE 'Y' TO WS-FOUND
                   ADD GB-DR-TOTAL TO WS-PER-DR(WS-I)
                   ADD GB-CR-TOTAL TO WS-PER-CR(WS-I)
               END-IF
           END-PERFORM
           IF WS-FOUND = 'N' AND WS-PER-CNT < 60
               ADD 1 TO WS-PER-CNT
               MOVE GB-PERIOD   TO WS-PER-ID(WS-PER-CNT)
               MOVE GB-DR-TOTAL TO WS-PER-DR(WS-PER-CNT)
               MOVE GB-CR-TOTAL TO WS-PER-CR(WS-PER-CNT)
           END-IF.
       2200-CC-ACCUM.
           MOVE 'N' TO WS-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CC-CNT
               IF WS-CC-ID(WS-I) = GB-COST-CTR
                   MOVE 'Y' TO WS-FOUND
                   PERFORM 2210-CC-ADD
               END-IF
           END-PERFORM
           IF WS-FOUND = 'N' AND WS-CC-CNT < 300
               ADD 1 TO WS-CC-CNT
               MOVE WS-CC-CNT TO WS-I
               MOVE GB-COST-CTR TO WS-CC-ID(WS-I)
               MOVE 0 TO WS-CC-DR(WS-I) WS-CC-CR(WS-I)
               PERFORM 2210-CC-ADD
           END-IF.
       2210-CC-ADD.
           IF WS-BAL >= 0
               ADD WS-BAL TO WS-CC-DR(WS-I)
           ELSE
               SUBTRACT WS-BAL FROM WS-CC-CR(WS-I)
           END-IF.
       2500-ACCOUNT-TOTAL.
           IF WS-PRV-ACCT = SPACES
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO D1
           MOVE ' ' TO D1-CC
           MOVE WS-PRV-ACCT TO D1-ACCT
           MOVE '  ACCOUNT TOTAL' TO D1-NAME
           MOVE WS-ACCT-DR TO D1-DR
           MOVE WS-ACCT-CR TO D1-CR
           PERFORM 8000-PRINT-D1
           MOVE 0 TO WS-ACCT-DR WS-ACCT-CR
           MOVE SPACES TO WS-PRV-ACCT.
       3000-TOTALS.
           MOVE SPACES TO D1
           MOVE '0' TO D1-CC
           MOVE 'TOTAL' TO D1-ACCT
           MOVE 'TRIAL BALANCE TOTAL' TO D1-NAME
           MOVE WS-TOT-DR TO D1-DR
           MOVE WS-TOT-CR TO D1-CR
           PERFORM 8000-PRINT-D1
           MOVE WS-TOT-DR TO WS-CTL-AMOUNT
           MOVE SPACES TO D1
           MOVE ' ' TO D1-CC
           MOVE '2900-00' TO D1-ACCT
           MOVE 'SUSPENSE BALANCE' TO D1-NAME
           MOVE WS-SUSPENSE TO D1-DR
           PERFORM 8000-PRINT-D1
           IF WS-SUSPENSE NOT = 0
               MOVE WS-SUSPENSE TO WS-DISP-AMT
               IF RX-MONTH-END-FLAG = 'Y'
      *> RULE GLX-BR-030 SUSPENSE MUST BE ZERO AT MONTH-END CLOSE
                   DISPLAY 'GLXB5300 GLX-BR-030 SUSPENSE NOT ZERO AT '
                           'MONTH END ' WS-DISP-AMT
                   MOVE 8 TO WS-MAX-SEV
               ELSE
      *> RULE GLX-BR-004 SUSPENSE ESCALATION
                   DISPLAY 'GLXB5300 GLX-BR-004 SUSPENSE NOT ZERO '
                           WS-DISP-AMT
                   IF WS-MAX-SEV < 4
                       MOVE 4 TO WS-MAX-SEV
                   END-IF
               END-IF
           END-IF.
       3100-CC-SUMMARY.
           MOVE SPACES TO D1
           MOVE '0' TO D1-CC
           MOVE 'COST CENTRE SUMMARY (INFORMATIONAL)' TO D1-NAME
           PERFORM 8000-PRINT-D1
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CC-CNT
               MOVE SPACES TO D1
               MOVE ' ' TO D1-CC
               MOVE 'CC' TO D1-ACCT
               MOVE WS-CC-ID(WS-I) TO D1-COST
               MOVE WS-CC-DR(WS-I) TO D1-DR
               MOVE WS-CC-CR(WS-I) TO D1-CR
               PERFORM 8000-PRINT-D1
           END-PERFORM.
       3200-PERIOD-PROOF.
           MOVE SPACES TO D1
           MOVE '0' TO D1-CC
           MOVE 'PERIOD PROOF  POSTED DR / CR' TO D1-NAME
           PERFORM 8000-PRINT-D1
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PER-CNT
               MOVE SPACES TO D1
               MOVE ' ' TO D1-CC
               MOVE WS-PER-ID(WS-I) TO D1-ACCT
               MOVE WS-PER-DR(WS-I) TO D1-DR
               MOVE WS-PER-CR(WS-I) TO D1-CR
               IF WS-PER-DR(WS-I) = WS-PER-CR(WS-I)
                   MOVE 'IN BALANCE' TO D1-NAME
                   DISPLAY 'GLXB5300 PERIOD ' WS-PER-ID(WS-I)
                           ' IN BALANCE'
               ELSE
                   MOVE '*** OUT OF BALANCE GLX-BR-032 ***' TO D1-NAME
                   DISPLAY 'GLXB5300 GLX-BR-032 PERIOD '
                           WS-PER-ID(WS-I) ' OUT OF BALANCE'
                   MOVE 8 TO WS-MAX-SEV
               END-IF
               PERFORM 8000-PRINT-D1
           END-PERFORM
           IF WS-TOT-DR = WS-TOT-CR
               DISPLAY 'GLXB5300 TRIAL BALANCE ' WS-PERIOD ' DR = CR'
           ELSE
               DISPLAY 'GLXB5300 GLX-BR-032 TRIAL BALANCE ' WS-PERIOD
                       ' DR <> CR'
               MOVE 8 TO WS-MAX-SEV
           END-IF.
       8000-PRINT-D1.
           IF WS-LINES > 55
               ADD 1 TO WS-PAGE
               MOVE WS-PAGE TO H1-PAGE
               MOVE WS-PERIOD TO H1-PERIOD
               MOVE RX-BUS-DATE TO H1-BDATE
               MOVE RX-RUN-ID TO H1-RUN
               WRITE RPT-REC FROM H1
               WRITE RPT-REC FROM H2
               MOVE 3 TO WS-LINES
           END-IF
           WRITE RPT-REC FROM D1
           ADD 1 TO WS-LINES.
       COPY WCPSTD.
