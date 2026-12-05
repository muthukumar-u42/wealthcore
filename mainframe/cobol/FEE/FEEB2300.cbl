      *================================================================*
      * FEEB2300 - ADVISORY BILLING RUN (HOUSEHOLD TIERS, PRORATION,   *
      *            MINIMUM / CAP, ALLOCATION, INVOICES)                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEBILL STEP FB020 (BD+2 OF THE QUARTER WHEN billaum.yaml *
      * IS LANDED). BILLS THE QUARTER CONTAINING THE BUSINESS DATE IN  *
      * ADVANCE (FEE-BR-012, ACTUAL/ACTUAL).                           *
      *  1 LOAD BILLAUM (FEECBAUM, WCFILHDR FRAMED); HOUSEHOLD AND     *
      *    SCHEDULE FROM CLIACCT (AC-HOUSEHOLD-ID, AC-ADV-FEE-SCHED);  *
      *    ACCOUNTS WITHOUT AN ADVISORY SCHEDULE ARE NOT BILLED.       *
      *  2 FUNDED IN THE QUARTER (FEE-BR-030): BILLED ALONE FROM THE   *
      *    FUNDING DATE TO QUARTER END INCLUSIVE ON THE FUNDING AUM    *
      *    (JOINS ITS HOUSEHOLD NEXT QUARTER, FEE-BR-021).             *
      *  3 OTHERS: AUM MUST BE AT THE PRIOR QUARTER-END (FEE-BR-010);  *
      *    HOUSEHOLD AUM -> TIERS OF THE LEAD (LARGEST) ACCOUNT'S      *
      *    SCHEDULE (FEEU2200, FEE-BR-011/020); MAX 20 ACCOUNTS.       *
      *    MINIMUM $250 PER QUARTER PER HOUSEHOLD, THEN CAP 2.50% OF   *
      *    AUM PER YEAR - THE CAP WINS (FEE-BR-013).                   *
      *    NET FEE ALLOCATED PRO RATA BY AUM, ROUNDED HALF UP; THE     *
      *    LARGEST ACCOUNT (THEN LOWEST ACCOUNT NO) TAKES THE          *
      *    REMAINDER (FEE-BR-020). SOLO FEES AND THE HOUSEHOLD SAVING  *
      *    ARE REPORTED.                                               *
      *  4 INVOICE PER ACCOUNT (WCL.FEE.INVOICE.KSDS, KEY ACCOUNT +    *
      *    PERIOD + TYPE): AN EXISTING INVOICE IS NOT RE-ISSUED.       *
      * OUT: BILLDTL(+1). GL (DEFERRED REVENUE) IS FEEB7300; COLLECTION*
      * IS FEEB3100. RC 4 = REJECTED ACCOUNTS/HOUSEHOLDS.              *
      * RULES : FEE-BR-010..013, FEE-BR-020/021, FEE-BR-030, WC-TRC-002*
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB2300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT AUM-FILE     ASSIGN TO BILLAUM
               ORGANIZATION IS SEQUENTIAL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT INV-FILE     ASSIGN TO INVOICE
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS IVF-KEY FILE STATUS IS WS-FS-IV.
           SELECT DTL-FILE     ASSIGN TO BILLDTL
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  AUM-FILE RECORDING MODE F.
       01  AUM-REC                      PIC X(150).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  INV-FILE.
       01  IVF-REC.
           05  IVF-KEY                  PIC X(17).
           05  FILLER                   PIC X(133).
       FD  DTL-FILE RECORDING MODE F.
       01  DTL-OUT                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-IV                     PIC X(2).
       01  WS-AUM-EOF                   PIC X(1) VALUE 'N'.
      *    BILLING PERIOD
       01  WS-Q                         PIC 9(1).
       01  WS-YEAR                      PIC 9(4).
       01  WS-Q-START                   PIC 9(8).
       01  WS-Q-END                     PIC 9(8).
       01  WS-PRIOR-QE                  PIC 9(8).
       01  WS-Q-DAYS                    PIC 9(3).
       01  WS-YEAR-DAYS                 PIC 9(3).
       01  WS-PERIOD                    PIC X(6).
       01  WS-MONTH                     PIC 9(2).
       01  WS-INT                       PIC S9(9) COMP.
      *    ACCOUNT TABLE
       01  WS-N                         PIC 9(4) COMP VALUE 0.
       01  WS-TAB.
           05  WS-ROW OCCURS 5000 TIMES INDEXED BY AX, BX.
               10  T-ACCT               PIC X(10).
               10  T-HH                 PIC X(10).
               10  T-SCHED              PIC X(8).
               10  T-AUM                PIC S9(13)V99   COMP-3.
               10  T-EXCL               PIC S9(13)V99   COMP-3.
               10  T-FUND-DATE          PIC 9(8).
               10  T-DONE               PIC X(1).
               10  T-SOLO               PIC S9(13)V9(4) COMP-3.
               10  T-ALLOC-A            PIC S9(13)V99   COMP-3.
               10  T-ALLOC-Q            PIC S9(13)V99   COMP-3.
      *    HOUSEHOLD WORK
       01  WS-HH                        PIC X(10).
       01  WS-HH-CNT                    PIC 9(4) COMP.
       01  WS-HH-AUM                    PIC S9(13)V99   COMP-3.
       01  WS-HH-ANNUAL                 PIC S9(13)V9(4) COMP-3.
       01  WS-HH-SOLO                   PIC S9(13)V9(4) COMP-3.
       01  WS-HH-GROSS                  PIC S9(13)V99   COMP-3.
       01  WS-HH-MIN-ADJ                PIC S9(13)V99   COMP-3.
       01  WS-HH-CAP-ADJ                PIC S9(13)V99   COMP-3.
       01  WS-HH-NET                    PIC S9(13)V99   COMP-3.
       01  WS-HH-CAP                    PIC S9(13)V99   COMP-3.
       01  WS-HH-SCHED                  PIC X(8).
       01  WS-LEAD                      PIC 9(4) COMP.
       01  WS-SUM-A                     PIC S9(13)V99   COMP-3.
       01  WS-SUM-Q                     PIC S9(13)V99   COMP-3.
       01  WS-MIN-FEE                   PIC S9(5)V99    COMP-3
                                        VALUE 250.
       01  WS-CAP-PCT                   PIC S9V9(4)     COMP-3
                                        VALUE 0.0250.
       01  WS-SAVING                    PIC S9(13)V99   COMP-3.
       01  WS-TOT-NET                   PIC S9(15)V99   COMP-3 VALUE 0.
       01  WS-CNT-BILLED                PIC 9(7) VALUE 0.
       01  WS-CNT-SKIPPED               PIC 9(7) VALUE 0.
       01  WS-CNT-EXISTING              PIC 9(7) VALUE 0.
       01  WS-INV-SEQ                   PIC 9(7) VALUE 0.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-ED-AMT3                   PIC -(12)9.99.
       01  WS-ED-AMT4                   PIC -(12)9.99.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY FEECBAUM.
       COPY FEECBDTL.
       COPY FEECINVC.
       COPY FEECTLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB2300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT AUM-FILE ACCT-FILE
           OPEN I-O INV-FILE
           OPEN OUTPUT DTL-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00' OR WS-FS-IV NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT OR INVOICE'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-SET-PERIOD
           PERFORM 1100-READ-HEADER
           PERFORM UNTIL WS-AUM-EOF = 'Y'
               PERFORM 1200-READ-NEXT
               IF WS-AUM-EOF NOT = 'Y'
                   PERFORM 1300-LOAD-ONE
               END-IF
           END-PERFORM
           PERFORM VARYING AX FROM 1 BY 1 UNTIL AX > WS-N
               IF T-DONE(AX) = 'N'
                   IF T-FUND-DATE(AX) >= WS-Q-START
                       PERFORM 3000-NEW-ACCOUNT
                   ELSE
                       PERFORM 2000-HOUSEHOLD
                   END-IF
               END-IF
           END-PERFORM
           MOVE WS-TOT-NET TO WS-ED-AMT
           DISPLAY 'FEEB2300 TOTALS PERIOD ' WS-PERIOD
                   ' BILLED ' WS-CNT-BILLED
                   ' NOT-ADVISORY ' WS-CNT-SKIPPED
                   ' ALREADY-INVOICED ' WS-CNT-EXISTING
                   ' NET ' WS-ED-AMT
           CLOSE AUM-FILE ACCT-FILE INV-FILE DTL-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE FEE-BR-012 QUARTER OF THE BUSINESS DATE, ACTUAL/ACTUAL
       1000-SET-PERIOD.
           MOVE RX-BUS-DATE(1:4) TO WS-YEAR
           MOVE RX-BUS-DATE(5:2) TO WS-MONTH
           COMPUTE WS-Q = (WS-MONTH - 1) / 3 + 1
           COMPUTE WS-Q-START = WS-YEAR * 10000
                              + ((WS-Q - 1) * 3 + 1) * 100 + 1
           IF WS-Q = 4
               COMPUTE WS-Q-END = WS-YEAR * 10000 + 1231
           ELSE
               COMPUTE WS-INT = FUNCTION INTEGER-OF-DATE(
                   WS-YEAR * 10000 + (WS-Q * 3 + 1) * 100 + 1) - 1
               COMPUTE WS-Q-END = FUNCTION DATE-OF-INTEGER(WS-INT)
           END-IF
           COMPUTE WS-PRIOR-QE = FUNCTION DATE-OF-INTEGER(
               FUNCTION INTEGER-OF-DATE(WS-Q-START) - 1)
           COMPUTE WS-Q-DAYS = FUNCTION INTEGER-OF-DATE(WS-Q-END)
                             - FUNCTION INTEGER-OF-DATE(WS-Q-START) + 1
           COMPUTE WS-YEAR-DAYS =
                 FUNCTION INTEGER-OF-DATE(WS-YEAR * 10000 + 1231)
               - FUNCTION INTEGER-OF-DATE(WS-YEAR * 10000 + 101) + 1
           MOVE SPACES TO WS-PERIOD
           STRING WS-YEAR 'Q' WS-Q DELIMITED BY SIZE INTO WS-PERIOD
           DISPLAY 'FEEB2300 PERIOD ' WS-PERIOD ' ' WS-Q-START '-'
                   WS-Q-END ' DAYS ' WS-Q-DAYS '/' WS-YEAR-DAYS
                   ' AUM AS OF ' WS-PRIOR-QE.
      *> RULE WC-TRC-002 BILLAUM FILE HEADER/TRAILER
       1100-READ-HEADER.
           READ AUM-FILE
               AT END MOVE 'Y' TO WS-AUM-EOF
           END-READ
           MOVE AUM-REC(1:150) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'BILLAUM'   TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-NEXT.
           READ AUM-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'BILLAUM ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF AUM-REC(1:2) = 'TL'
               MOVE AUM-REC(1:150) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-AUM-EOF
           ELSE
               MOVE AUM-REC TO FEE-BILL-AUM
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '          TO FH-CTL-FUNCTION
               MOVE FA-BILLABLE-AUM TO FH-CTL-AMOUNT
               MOVE FA-ACCOUNT-NO   TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
       1300-LOAD-ONE.
           MOVE FA-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'FEE-BR-010'    TO ER-RULE-ID
                   MOVE FA-ACCOUNT-NO   TO ER-RECORD-KEY
                   MOVE 'FA-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'BILLING AUM FOR AN ACCOUNT NOT IN CLI'
                     TO ER-MESSAGE
                   PERFORM 9250-REJECT-4
                   EXIT PARAGRAPH
           END-READ
           IF AC-ADV-FEE-SCHED = SPACES
               ADD 1 TO WS-CNT-SKIPPED
               EXIT PARAGRAPH
           END-IF
           IF FA-FUNDING-DATE < WS-Q-START
              AND FA-VALUATION-DATE NOT = WS-PRIOR-QE
               MOVE 'FEE-BR-010'        TO ER-RULE-ID
               MOVE FA-ACCOUNT-NO       TO ER-RECORD-KEY
               MOVE 'FA-VALUATION-DATE' TO ER-FIELD-NAME
               MOVE FA-VALUATION-DATE   TO ER-FIELD-VALUE
               MOVE 'AUM NOT AT THE PRIOR QUARTER-END CLOSE'
                 TO ER-MESSAGE
               PERFORM 9250-REJECT-4
               EXIT PARAGRAPH
           END-IF
           IF FA-FUNDING-DATE > RX-BUS-DATE
               MOVE 'FEE-BR-030'      TO ER-RULE-ID
               MOVE FA-ACCOUNT-NO     TO ER-RECORD-KEY
               MOVE 'FA-FUNDING-DATE' TO ER-FIELD-NAME
               MOVE FA-FUNDING-DATE   TO ER-FIELD-VALUE
               MOVE 'FUNDING DATE AFTER THE BUSINESS DATE'
                 TO ER-MESSAGE
               PERFORM 9250-REJECT-4
               EXIT PARAGRAPH
           END-IF
           IF WS-N >= 5000
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'BILLING TABLE FULL (5000)' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-N
           SET BX TO WS-N
           MOVE FA-ACCOUNT-NO    TO T-ACCT(BX)
           MOVE AC-HOUSEHOLD-ID  TO T-HH(BX)
           IF T-HH(BX) = SPACES
               MOVE FA-ACCOUNT-NO TO T-HH(BX)
           END-IF
           MOVE AC-ADV-FEE-SCHED TO T-SCHED(BX)
           MOVE FA-FUNDING-DATE  TO T-FUND-DATE(BX)
           IF FA-FUNDING-DATE >= WS-Q-START
               MOVE FA-FUNDING-AUM TO T-AUM(BX)
           ELSE
               MOVE FA-BILLABLE-AUM TO T-AUM(BX)
           END-IF
           MOVE FA-EXCLUDED-AUM  TO T-EXCL(BX)
           MOVE 'N'              TO T-DONE(BX)
           MOVE 0 TO T-SOLO(BX) T-ALLOC-A(BX) T-ALLOC-Q(BX).
      *----------------------------------------------------------------*
       2000-HOUSEHOLD.
           MOVE T-HH(AX) TO WS-HH
           MOVE 0 TO WS-HH-CNT WS-HH-AUM WS-HH-SOLO WS-LEAD
           PERFORM VARYING BX FROM AX BY 1 UNTIL BX > WS-N
               IF T-HH(BX) = WS-HH AND T-DONE(BX) = 'N'
                  AND T-FUND-DATE(BX) < WS-Q-START
                   ADD 1 TO WS-HH-CNT
                   ADD T-AUM(BX) TO WS-HH-AUM
                   IF WS-LEAD = 0
                       SET WS-LEAD TO BX
                   ELSE
                       IF T-AUM(BX) > T-AUM(WS-LEAD)
                          OR (T-AUM(BX) = T-AUM(WS-LEAD)
                              AND T-ACCT(BX) < T-ACCT(WS-LEAD))
                           SET WS-LEAD TO BX
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
      *> RULE FEE-BR-021 AT MOST 20 ACCOUNTS PER HOUSEHOLD
           IF WS-HH-CNT > 20
               MOVE 'FEE-BR-021' TO ER-RULE-ID
               MOVE WS-HH        TO ER-RECORD-KEY
               MOVE 'AC-HOUSEHOLD-ID' TO ER-FIELD-NAME
               MOVE 'HOUSEHOLD OVER 20 ACCOUNTS - NOT BILLED'
                 TO ER-MESSAGE
               PERFORM 9250-REJECT-4
               PERFORM 2900-MARK-DONE
               EXIT PARAGRAPH
           END-IF
           IF WS-HH-AUM NOT > 0
               PERFORM 2900-MARK-DONE
               EXIT PARAGRAPH
           END-IF
           MOVE T-SCHED(WS-LEAD) TO WS-HH-SCHED
      *> RULE FEE-BR-020 TIERS ON THE HOUSEHOLD BILLABLE AUM
           MOVE WS-HH-SCHED  TO FT-SCHED-ID
           MOVE WS-HH-AUM    TO FT-AUM
           MOVE WS-Q-DAYS    TO FT-DAYS
           MOVE WS-YEAR-DAYS TO FT-YEAR-DAYS
           CALL 'FEEU2200' USING FEE-TIER-PARMS
           IF NOT FT-OK
               MOVE 'FEE-BR-011'  TO ER-RULE-ID
               MOVE WS-HH         TO ER-RECORD-KEY
               MOVE 'AC-ADV-FEE-SCHED' TO ER-FIELD-NAME
               MOVE WS-HH-SCHED   TO ER-FIELD-VALUE
               MOVE 'ADVISORY SCHEDULE NOT FOUND OR NOT TIERED'
                 TO ER-MESSAGE
               PERFORM 9250-REJECT-4
               PERFORM 2900-MARK-DONE
               EXIT PARAGRAPH
           END-IF
           MOVE FT-ANNUAL     TO WS-HH-ANNUAL
           MOVE FT-PERIOD-FEE TO WS-HH-GROSS
      *    SOLO (UNHOUSEHOLDED) ANNUAL FEES FOR THE SAVING REPORT
           PERFORM VARYING BX FROM AX BY 1 UNTIL BX > WS-N
               IF T-HH(BX) = WS-HH AND T-DONE(BX) = 'N'
                  AND T-FUND-DATE(BX) < WS-Q-START
                   MOVE T-SCHED(BX) TO FT-SCHED-ID
                   MOVE T-AUM(BX)   TO FT-AUM
                   CALL 'FEEU2200' USING FEE-TIER-PARMS
                   MOVE FT-ANNUAL TO T-SOLO(BX)
                   ADD FT-ANNUAL TO WS-HH-SOLO
               END-IF
           END-PERFORM
      *> RULE FEE-BR-013 MINIMUM $250 / QUARTER, CAP 2.50% / YEAR WINS
           MOVE 0 TO WS-HH-MIN-ADJ WS-HH-CAP-ADJ
           IF WS-HH-GROSS < WS-MIN-FEE
               COMPUTE WS-HH-MIN-ADJ = WS-MIN-FEE - WS-HH-GROSS
           END-IF
           COMPUTE WS-HH-CAP ROUNDED = WS-HH-AUM * WS-CAP-PCT
                                     * WS-Q-DAYS / WS-YEAR-DAYS
           IF WS-HH-GROSS + WS-HH-MIN-ADJ > WS-HH-CAP
               COMPUTE WS-HH-CAP-ADJ = WS-HH-CAP
                                     - WS-HH-GROSS - WS-HH-MIN-ADJ
           END-IF
           COMPUTE WS-HH-NET = WS-HH-GROSS + WS-HH-MIN-ADJ
                             + WS-HH-CAP-ADJ
      *> RULE FEE-BR-020 PRO-RATA ALLOCATION, LEAD TAKES THE REMAINDER
           MOVE 0 TO WS-SUM-A WS-SUM-Q
           PERFORM VARYING BX FROM AX BY 1 UNTIL BX > WS-N
               IF T-HH(BX) = WS-HH AND T-DONE(BX) = 'N'
                  AND T-FUND-DATE(BX) < WS-Q-START
                  AND BX NOT = WS-LEAD
                   COMPUTE T-ALLOC-A(BX) ROUNDED =
                       WS-HH-ANNUAL * T-AUM(BX) / WS-HH-AUM
                   COMPUTE T-ALLOC-Q(BX) ROUNDED =
                       WS-HH-NET * T-AUM(BX) / WS-HH-AUM
                   ADD T-ALLOC-A(BX) TO WS-SUM-A
                   ADD T-ALLOC-Q(BX) TO WS-SUM-Q
               END-IF
           END-PERFORM
           COMPUTE T-ALLOC-A(WS-LEAD) ROUNDED = WS-HH-ANNUAL - WS-SUM-A
           COMPUTE T-ALLOC-Q(WS-LEAD) = WS-HH-NET - WS-SUM-Q
           COMPUTE WS-SAVING ROUNDED = WS-HH-SOLO - WS-HH-ANNUAL
           MOVE WS-HH-AUM    TO WS-ED-AMT
           MOVE WS-HH-ANNUAL TO WS-ED-AMT2
           MOVE WS-SAVING    TO WS-ED-AMT3
           MOVE WS-HH-NET    TO WS-ED-AMT4
           DISPLAY 'FEEB2300 HH ' WS-HH ' ACCTS ' WS-HH-CNT
                   ' AUM ' WS-ED-AMT ' ANNUAL ' WS-ED-AMT2
                   ' SAVING ' WS-ED-AMT3 ' QTR-NET ' WS-ED-AMT4
           PERFORM VARYING BX FROM AX BY 1 UNTIL BX > WS-N
               IF T-HH(BX) = WS-HH AND T-DONE(BX) = 'N'
                  AND T-FUND-DATE(BX) < WS-Q-START
                   INITIALIZE FEE-BILL-DETAIL
                   MOVE 'Q'            TO FD-BILL-TYPE
                   MOVE WS-HH-AUM      TO FD-HH-AUM
                   MOVE WS-HH-ANNUAL   TO FD-HH-ANNUAL
                   MOVE WS-Q-DAYS      TO FD-DAYS
                   IF BX = WS-LEAD
                       MOVE WS-HH-GROSS   TO FD-GROSS-FEE
                       MOVE WS-HH-MIN-ADJ TO FD-MIN-ADJ
                       MOVE WS-HH-CAP-ADJ TO FD-CAP-ADJ
                   END-IF
                   MOVE T-ALLOC-Q(BX)  TO FD-NET-FEE
                   PERFORM 4000-WRITE-BILL
               END-IF
           END-PERFORM.
       2900-MARK-DONE.
           PERFORM VARYING BX FROM AX BY 1 UNTIL BX > WS-N
               IF T-HH(BX) = WS-HH AND T-FUND-DATE(BX) < WS-Q-START
                   MOVE 'Y' TO T-DONE(BX)
               END-IF
           END-PERFORM.
      *> RULE FEE-BR-030 NEW ACCOUNT: FUNDING DATE TO QUARTER END
       3000-NEW-ACCOUNT.
           SET BX TO AX
           MOVE T-SCHED(BX)  TO FT-SCHED-ID
           MOVE T-AUM(BX)    TO FT-AUM
           COMPUTE FT-DAYS = FUNCTION INTEGER-OF-DATE(WS-Q-END)
                     - FUNCTION INTEGER-OF-DATE(T-FUND-DATE(BX)) + 1
           MOVE WS-YEAR-DAYS TO FT-YEAR-DAYS
           CALL 'FEEU2200' USING FEE-TIER-PARMS
           IF NOT FT-OK
               MOVE 'FEE-BR-011'  TO ER-RULE-ID
               MOVE T-ACCT(BX)    TO ER-RECORD-KEY
               MOVE 'AC-ADV-FEE-SCHED' TO ER-FIELD-NAME
               MOVE T-SCHED(BX)   TO ER-FIELD-VALUE
               MOVE 'ADVISORY SCHEDULE NOT FOUND OR NOT TIERED'
                 TO ER-MESSAGE
               PERFORM 9250-REJECT-4
               MOVE 'Y' TO T-DONE(BX)
               EXIT PARAGRAPH
           END-IF
           MOVE FT-ANNUAL TO T-SOLO(BX) T-ALLOC-A(BX)
           INITIALIZE FEE-BILL-DETAIL
           MOVE 'N'           TO FD-BILL-TYPE
           MOVE T-AUM(BX)     TO FD-HH-AUM
           MOVE FT-ANNUAL     TO FD-HH-ANNUAL
           MOVE FT-DAYS       TO FD-DAYS
           MOVE FT-PERIOD-FEE TO FD-GROSS-FEE
      *    CAP ONLY (NO QUARTERLY MINIMUM ON A FIRST STUB PERIOD)
           COMPUTE WS-HH-CAP ROUNDED = T-AUM(BX) * WS-CAP-PCT
                                     * FT-DAYS / WS-YEAR-DAYS
           IF FT-PERIOD-FEE > WS-HH-CAP
               COMPUTE FD-CAP-ADJ = WS-HH-CAP - FT-PERIOD-FEE
           END-IF
           COMPUTE FD-NET-FEE = FD-GROSS-FEE + FD-CAP-ADJ
           MOVE FD-NET-FEE TO WS-ED-AMT
           DISPLAY 'FEEB2300 NEW ' T-ACCT(BX) ' FUNDED '
                   T-FUND-DATE(BX) ' DAYS ' FT-DAYS ' FEE ' WS-ED-AMT
           PERFORM 4000-WRITE-BILL.
      *----------------------------------------------------------------*
       4000-WRITE-BILL.
           MOVE 'Y'            TO T-DONE(BX)
           MOVE WS-PERIOD      TO FD-PERIOD
           MOVE T-ACCT(BX)     TO FD-ACCOUNT-NO
           MOVE T-HH(BX)       TO FD-HOUSEHOLD-ID
           MOVE T-SCHED(BX)    TO FD-SCHED-ID
           MOVE T-AUM(BX)      TO FD-BILLABLE-AUM
           MOVE T-EXCL(BX)     TO FD-EXCLUDED-AUM
           MOVE T-SOLO(BX)     TO FD-SOLO-ANNUAL
           MOVE T-ALLOC-A(BX)  TO FD-ANNUAL-ALLOC
           MOVE WS-YEAR-DAYS   TO FD-YEAR-DAYS
           MOVE RX-RUN-ID      TO FD-RUN-ID
           MOVE FD-ACCOUNT-NO  TO FI-ACCOUNT-NO
           MOVE WS-PERIOD      TO FI-PERIOD
           MOVE FD-BILL-TYPE   TO FI-BILL-TYPE
           MOVE FI-KEY         TO IVF-KEY
           READ INV-FILE INTO FEE-INVOICE-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-IV = '00'
               ADD 1 TO WS-CNT-EXISTING
               MOVE FI-INVOICE-ID TO FD-INVOICE-ID
               DISPLAY 'FEEB2300 INVOICE ' FI-INVOICE-ID
                       ' ALREADY ISSUED FOR ' FD-ACCOUNT-NO
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-INV-SEQ
           INITIALIZE FEE-INVOICE-REC
           MOVE FD-ACCOUNT-NO  TO FI-ACCOUNT-NO
           MOVE WS-PERIOD      TO FI-PERIOD
           MOVE FD-BILL-TYPE   TO FI-BILL-TYPE
           STRING 'IV' WS-PERIOD FD-BILL-TYPE WS-INV-SEQ
               DELIMITED BY SIZE INTO FI-INVOICE-ID
           MOVE FD-HOUSEHOLD-ID TO FI-HOUSEHOLD-ID
           MOVE FD-NET-FEE     TO FI-AMOUNT
           MOVE 'IS'           TO FI-STATUS
           MOVE RX-BUS-DATE    TO FI-ISSUE-DATE
           IF FD-BILL-TYPE = 'N'
               MOVE T-FUND-DATE(BX) TO FI-PERIOD-START
           ELSE
               MOVE WS-Q-START TO FI-PERIOD-START
           END-IF
           MOVE WS-Q-END       TO FI-PERIOD-END
           MOVE RX-RUN-ID      TO FI-RUN-ID
           MOVE FEE-INVOICE-REC TO IVF-REC
           WRITE IVF-REC
           IF WS-FS-IV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON INVOICE' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE FI-INVOICE-ID  TO FD-INVOICE-ID
           WRITE DTL-OUT FROM FEE-BILL-DETAIL
           ADD 1 TO WS-CNT-BILLED WS-WRITE-CNT WS-CTL-COUNT
           ADD FD-NET-FEE TO WS-TOT-NET WS-CTL-AMOUNT
           MOVE FD-NET-FEE      TO WS-ED-AMT
           MOVE FD-ANNUAL-ALLOC TO WS-ED-AMT2
           DISPLAY 'FEEB2300 BILL ' FD-ACCOUNT-NO ' ' FD-BILL-TYPE
                   ' ' FI-INVOICE-ID ' NET ' WS-ED-AMT
                   ' ANNUAL-ALLOC ' WS-ED-AMT2.
       9250-REJECT-4.
           MOVE 4 TO ER-SEVERITY
           PERFORM 9200-WRITE-REJECT
           MOVE SPACES TO ER-FIELD-NAME ER-FIELD-VALUE.
       COPY WCPSTD.
