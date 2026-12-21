      *================================================================*
      * FEEB2100 - BILLING AUM CAPTURE                                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEAUMC STEP FA010 (BD+1 OF THE QUARTER). BUILDS THE      *
      * BILLING AUM FILE (FEECBAUM, WCFILHDR FRAMED) THAT THE BILLING  *
      * RUN FEEB2300 READS.                                            *
      * EVERY CLI ACCOUNT WITH AN ADVISORY FEE SCHEDULE                *
      * (AC-ADV-FEE-SCHED NOT BLANK) AND NOT A HOUSE ACCOUNT:          *
      *   OPENED BEFORE THE BILLING QUARTER: FA-VALUATION-DATE = PRIOR *
      *     QUARTER-END, FA-BILLABLE-AUM = PRT ACCOUNT VALUE          *
      *     (AV-ACCT-VALUE, TD BASIS) ON THE LAST VALUATION DATE ON OR*
      *     BEFORE THE QUARTER END (FEE-BR-010). THAT DATE OLDER THAN *
      *     THE QUARTER END IS REPORTED (SEV 2).                       *
      *   OPENED IN THE BILLING QUARTER (FEE-BR-030): FA-FUNDING-DATE *
      *     = AC-OPEN-DATE, FA-FUNDING-AUM = ACCOUNT VALUE ON THE     *
      *     FIRST VALUATION DATE ON OR AFTER THE OPEN DATE.            *
      *   OPENED AFTER THE BILLING QUARTER: SKIPPED.                   *
      * EXCLUSIONS (FEE-BR-010 NON-BILLABLE ASSETS, CASH EXCLUSION)    *
      * ARE NOT APPLIED: NO NON-BILLABLE FLAG OR CASH-EXCLUSION        *
      * ELECTION EXISTS IN THE DATA; FA-EXCLUDED-AUM = 0.              *
      * PARM VALDATE=YYYYMMDD OVERRIDES THE QUARTER END.               *
      * THE SAME FILE IS WRITTEN TO WCL.FEE.AUMCUR FOR THE FEE DAILY   *
      * DECISION REPORT.                                               *
      * REJECTS: NO VALUATION FOR THE ACCOUNT (SEV 4), NEGATIVE        *
      *   ACCOUNT VALUE (SEV 4), VALUATION OLDER THAN THE QUARTER END  *
      *   OR FUNDING VALUATION AFTER THE OPEN DATE (SEV 2), UNKNOWN    *
      *   ADVISORY SCHEDULE (SEV 4).                                   *
      * RULES : FEE-BR-010, FEE-BR-030                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT VAL-FILE     ASSIGN TO ACCTVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT SCHED-FILE   ASSIGN TO FEESCHD
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS FSF-KEY FILE STATUS IS WS-FS-FS.
           SELECT OUT-FILE     ASSIGN TO AUMRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO AUMCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  VAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  SCHED-FILE.
       01  FSF-REC.
           05  FSF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  OUT-FILE RECORDING MODE F.
       01  OUT-REC                      PIC X(150).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-REC                      PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY PRTCAVAL.
       COPY FEECSCHD.
       COPY FEECBAUM.
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-AV                     PIC X(2).
       01  WS-FS-FS                     PIC X(2).
       01  WS-AC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-VAL-END                   PIC X(1).
       01  WS-FOUND                     PIC X(1).
       01  WS-PARM                      PIC X(80).
       01  WS-QEND                      PIC 9(8).
       01  WS-QSTART                    PIC 9(8).
       01  WS-QNEXT                     PIC 9(8).
       01  WS-YY                        PIC 9(4).
       01  WS-MM                        PIC 9(2).
       01  WS-BEST-DATE                 PIC 9(8).
       01  WS-BEST-VAL                  PIC S9(13)V99 COMP-3.
       01  WS-HASH                      PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-ADV                 PIC 9(7) VALUE 0.
           05  WS-C-QE                  PIC 9(7) VALUE 0.
           05  WS-C-NEW                 PIC 9(7) VALUE 0.
           05  WS-C-SKIP                PIC 9(7) VALUE 0.
           05  WS-C-NOVAL               PIC 9(7) VALUE 0.
           05  WS-T-AUM                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-FUND                PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 0500-QUARTER
           OPEN INPUT ACCT-FILE VAL-FILE SCHED-FILE
           OPEN OUTPUT OUT-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00' OR WS-FS-AV NOT = '00'
              OR WS-FS-FS NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT/ACCTVAL/FEESCHD'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-AC-EOF = 'Y'
               READ ACCT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-AC-EOF
               END-READ
               IF WS-AC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AC-ADV-FEE-SCHED NOT = SPACES
                      AND NOT AC-HOUSE
                       ADD 1 TO WS-C-ADV
                       PERFORM 2000-ONE-ACCOUNT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           MOVE WS-T-AUM TO WS-ED-AMT
           DISPLAY 'FEEB2100 BILLING AUM CAPTURE ' RX-BUS-DATE
                   ' QUARTER END ' WS-QEND
                   ' ADVISORY ACCOUNTS ' WS-C-ADV
           DISPLAY 'FEEB2100 QUARTER-END ROWS ' WS-C-QE
                   ' NEW ACCOUNTS ' WS-C-NEW
                   ' SKIPPED ' WS-C-SKIP
                   ' NO VALUATION ' WS-C-NOVAL
           DISPLAY 'FEEB2100 BILLABLE AUM ' WS-ED-AMT
           MOVE WS-T-FUND TO WS-ED-AMT
           DISPLAY 'FEEB2100 FUNDING AUM ' WS-ED-AMT
           CLOSE ACCT-FILE VAL-FILE SCHED-FILE OUT-FILE CUR-FILE
                 REJECT-FILE AUDHIST-FILE
           MOVE WS-T-AUM TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> BILLING QUARTER = QUARTER OF THE BUSINESS DATE; QUARTER END =
      *> LAST DAY OF THE PRIOR QUARTER
       0500-QUARTER.
           MOVE RX-BUS-DATE(1:4) TO WS-YY
           MOVE RX-BUS-DATE(5:2) TO WS-MM
           EVALUATE TRUE
               WHEN WS-MM <= 3
                   COMPUTE WS-QEND = (WS-YY - 1) * 10000 + 1231
                   COMPUTE WS-QSTART = WS-YY * 10000 + 101
                   COMPUTE WS-QNEXT = WS-YY * 10000 + 401
               WHEN WS-MM <= 6
                   COMPUTE WS-QEND = WS-YY * 10000 + 331
                   COMPUTE WS-QSTART = WS-YY * 10000 + 401
                   COMPUTE WS-QNEXT = WS-YY * 10000 + 701
               WHEN WS-MM <= 9
                   COMPUTE WS-QEND = WS-YY * 10000 + 630
                   COMPUTE WS-QSTART = WS-YY * 10000 + 701
                   COMPUTE WS-QNEXT = WS-YY * 10000 + 1001
               WHEN OTHER
                   COMPUTE WS-QEND = WS-YY * 10000 + 930
                   COMPUTE WS-QSTART = WS-YY * 10000 + 1001
                   COMPUTE WS-QNEXT = (WS-YY + 1) * 10000 + 101
           END-EVALUATE
           ACCEPT WS-PARM FROM ENVIRONMENT 'WC_PARM'
           IF WS-PARM(1:8) = 'VALDATE='
              AND WS-PARM(9:8) NUMERIC
               MOVE WS-PARM(9:8) TO WS-QEND
           END-IF.
       2000-ONE-ACCOUNT.
           INITIALIZE FEE-BILL-AUM
           MOVE 'FA' TO FA-REC-TYPE
           MOVE AC-ACCOUNT-NO TO FA-ACCOUNT-NO
           MOVE AC-ADV-FEE-SCHED TO FSF-KEY
           READ SCHED-FILE INTO FEE-SCHEDULE-REC
               INVALID KEY
                   MOVE 'FEE-BR-011' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'AC-ADV-FEE-SCHED' TO ER-FIELD-NAME
                   MOVE 'ADVISORY FEE SCHEDULE NOT ON FILE'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
           END-READ
           IF AC-OPEN-DATE >= WS-QNEXT
               ADD 1 TO WS-C-SKIP
               EXIT PARAGRAPH
           END-IF
           IF AC-OPEN-DATE >= WS-QSTART
               PERFORM 3000-NEW-ACCOUNT
           ELSE
               PERFORM 2500-QUARTER-END
           END-IF.
      *> RULE FEE-BR-010 BILLABLE AUM AT THE PRIOR QUARTER-END CLOSE
       2500-QUARTER-END.
           MOVE 'N' TO WS-FOUND
           MOVE 0 TO WS-BEST-DATE WS-BEST-VAL
           MOVE 'N' TO WS-VAL-END
           MOVE AC-ACCOUNT-NO TO AVF-KEY(1:10)
           MOVE '00000000' TO AVF-KEY(11:8)
           START VAL-FILE KEY IS NOT LESS THAN AVF-KEY
               INVALID KEY MOVE 'Y' TO WS-VAL-END
           END-START
           PERFORM UNTIL WS-VAL-END = 'Y'
               READ VAL-FILE NEXT INTO PRT-ACCTVAL-REC
                   AT END MOVE 'Y' TO WS-VAL-END
               END-READ
               IF WS-VAL-END NOT = 'Y'
                   IF AV-ACCOUNT-NO NOT = AC-ACCOUNT-NO
                       MOVE 'Y' TO WS-VAL-END
                   ELSE
                       IF AV-VAL-DATE <= WS-QEND
                           MOVE 'Y' TO WS-FOUND
                           MOVE AV-VAL-DATE TO WS-BEST-DATE
                           MOVE AV-ACCT-VALUE TO WS-BEST-VAL
                       ELSE
                           MOVE 'Y' TO WS-VAL-END
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-FOUND = 'N'
               ADD 1 TO WS-C-NOVAL
               MOVE 'FEE-BR-010' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AV-VAL-DATE' TO ER-FIELD-NAME
               MOVE 'NO ACCOUNT VALUATION ON OR BEFORE QUARTER END'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE WS-BEST-DATE TO FA-VALUATION-DATE
           MOVE WS-BEST-VAL TO FA-BILLABLE-AUM
           MOVE 0 TO FA-EXCLUDED-AUM FA-FUNDING-DATE FA-FUNDING-AUM
           IF WS-BEST-DATE < WS-QEND
               MOVE 'FEE-BR-010' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AV-VAL-DATE' TO ER-FIELD-NAME
               MOVE 'VALUATION OLDER THAN THE QUARTER END' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WS-BEST-VAL < 0
               MOVE 'FEE-BR-010' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AV-ACCT-VALUE' TO ER-FIELD-NAME
               MOVE 'NEGATIVE ACCOUNT VALUE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           ADD 1 TO WS-C-QE
           ADD WS-BEST-VAL TO WS-T-AUM
           PERFORM 4000-WRITE.
      *> RULE FEE-BR-030 NEW ACCOUNT: AUM AT FUNDING
       3000-NEW-ACCOUNT.
           MOVE 'N' TO WS-FOUND
           MOVE 0 TO WS-BEST-DATE WS-BEST-VAL
           MOVE 'N' TO WS-VAL-END
           MOVE AC-ACCOUNT-NO TO AVF-KEY(1:10)
           MOVE AC-OPEN-DATE TO AVF-KEY(11:8)
           START VAL-FILE KEY IS NOT LESS THAN AVF-KEY
               INVALID KEY MOVE 'Y' TO WS-VAL-END
           END-START
           IF WS-VAL-END = 'N'
               READ VAL-FILE NEXT INTO PRT-ACCTVAL-REC
                   AT END MOVE 'Y' TO WS-VAL-END
               END-READ
               IF WS-VAL-END = 'N' AND AV-ACCOUNT-NO = AC-ACCOUNT-NO
                   MOVE 'Y' TO WS-FOUND
                   MOVE AV-VAL-DATE TO WS-BEST-DATE
                   MOVE AV-ACCT-VALUE TO WS-BEST-VAL
               END-IF
           END-IF
           IF WS-FOUND = 'N'
               ADD 1 TO WS-C-NOVAL
               MOVE 'FEE-BR-030' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AV-VAL-DATE' TO ER-FIELD-NAME
               MOVE 'NO ACCOUNT VALUATION ON OR AFTER FUNDING'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO FA-VALUATION-DATE FA-BILLABLE-AUM FA-EXCLUDED-AUM
           MOVE AC-OPEN-DATE TO FA-FUNDING-DATE
           MOVE WS-BEST-VAL TO FA-FUNDING-AUM
           IF WS-BEST-DATE > AC-OPEN-DATE
               MOVE 'FEE-BR-030' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AV-VAL-DATE' TO ER-FIELD-NAME
               MOVE 'FUNDING VALUATION AFTER THE OPEN DATE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           ADD 1 TO WS-C-NEW
           ADD WS-BEST-VAL TO WS-T-FUND
           PERFORM 4000-WRITE.
       4000-WRITE.
           MOVE '2' TO FA-FILLER-SEQ
           WRITE OUT-REC FROM FEE-BILL-AUM
           WRITE CUR-REC FROM FEE-BILL-AUM
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-ACCT
           ADD FA-BILLABLE-AUM TO WS-HASH.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'BILLAUM'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO OUT-REC
           MOVE WC-FILHDR-REC TO OUT-REC(1:149)
           MOVE '1' TO OUT-REC(150:1)
           WRITE OUT-REC
           WRITE CUR-REC FROM OUT-REC.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'BILLAUM'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-ACCT     TO FH-CTL-COUNT
           MOVE WS-HASH       TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO OUT-REC
           MOVE WC-FILHDR-REC TO OUT-REC(1:149)
           MOVE '3' TO OUT-REC(150:1)
           WRITE OUT-REC
           WRITE CUR-REC FROM OUT-REC.
       COPY WCPSTD.
