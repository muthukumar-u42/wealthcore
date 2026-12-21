      *================================================================*
      * FEEB2500 - SIGNIFICANT FLOW ADJUSTMENT                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEFLOW STEP FF020, DAILY AFTER THE PRT VALUATION, ON THE *
      * CASH MOVEMENTS OF ALL GENERATIONS SORTED BY ACCOUNT, VALUE     *
      * DATE AND MOVE ID (FF010, FEESFLWM).                            *
      * CLIENT FLOWS OF ADVISORY ACCOUNTS (AC-ADV-FEE-SCHED NOT BLANK, *
      * NOT HOUSE): ACH ACHD ACHW ACHR, CHECKS CHKD, JOURNALS JNLD     *
      * JNLC, WIRES WIRE. SETTLEMENTS, INCOME, FEES AND BUCKET         *
      * TRANSFERS ARE NOT CLIENT FLOWS; REVERSED MOVEMENTS (RV) ARE    *
      * SKIPPED. MV-AMOUNT IS SIGNED (CREDIT +, DEBIT -).              *
      * A FLOW GROUP STARTS AT A FLOW AND TAKES THE FOLLOWING FLOWS OF *
      * THE ACCOUNT WITHIN 5 BUSINESS DAYS (NYSE CALENDAR,            *
      * CA-BUS-DAY-SEQ). A GROUP WHOSE NET FLOW IS AT LEAST 100,000 IN *
      * ABSOLUTE VALUE AND WHOSE LAST FLOW IS VALUED ON THE BUSINESS   *
      * DATE IS SIGNIFICANT (FEE-BR-032); SMALLER GROUPS ARE IGNORED.  *
      *   AUM AFTER  = PRT AV-ACCT-VALUE ON THE LAST VALUATION ON OR   *
      *                BEFORE THE BUSINESS DATE                        *
      *   AUM BEFORE = AUM AFTER - NET FLOW (NOT BELOW ZERO)           *
      *   ADJUST = ROUND HALF UP ((ANNUAL(AUM AFTER) -                 *
      *            ANNUAL(AUM BEFORE)) X DAYS LEFT / DAYS IN YEAR)     *
      *   DAYS LEFT = BUSINESS DATE THROUGH QUARTER END (INCLUSIVE)    *
      *   ANNUAL FROM FEEU2200 ON THE ACCOUNT SCHEDULE (FEE-BR-011)    *
      * POSITIVE = ADDITIONAL BILL, NEGATIVE = CREDIT, BOTH FOR THE    *
      * NEXT QUARTERLY BILLING. STORED IN WCL.FEE.FLOWADJ.KSDS; AN     *
      * EXISTING ADJUSTMENT IS NOT REWRITTEN (DUP, RERUN SAFE).        *
      * FLOWS ALREADY COVERED BY AN EARLIER ADJUSTMENT OF THE ACCOUNT  *
      * (VALUED ON OR BEFORE ITS FLOW END DATE) ARE NOT GROUPED AGAIN, *
      * SO A LATER SMALL FLOW DOES NOT REPEAT THE ADJUSTMENT.          *
      * ONE FL RECORD (FEECFLOW) PER SIGNIFICANT GROUP TO FLRAW AND    *
      * WCL.FEE.FLOWCUR (FEE DECISION REPORT), FRAMED HD/TL (COUNT AND *
      * ADJUSTMENT HASH).                                              *
      * REJECTS: NO VALUATION (SEV 4), ADVISORY SCHEDULE UNKNOWN TO    *
      *   THE TIER ENGINE (SEV 4), CASH MOVEMENT OF AN UNKNOWN TYPE    *
      *   (SEV 4), AUM BEFORE FLOORED AT ZERO (SEV 2).                 *
      * RULES : FEE-BR-011, FEE-BR-032, FEE-BR-033                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB2500.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MOVE-FILE    ASSIGN TO MOVESRT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-MV.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT VAL-FILE     ASSIGN TO ACCTVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT CAL-FILE     ASSIGN TO CALENDAR
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CAF-KEY FILE STATUS IS WS-FS-CA.
           SELECT FLOW-FILE    ASSIGN TO FLOWADJ
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS FAF-KEY FILE STATUS IS WS-FS-FA.
           SELECT RAW-FILE     ASSIGN TO FLRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO FLOWCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-IN                      PIC X(150).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  VAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  CAL-FILE.
       01  CAF-REC.
           05  CAF-KEY                  PIC X(13).
           05  FILLER                   PIC X(67).
       FD  FLOW-FILE.
       01  FAF-REC.
           05  FAF-KEY                  PIC X(26).
           05  FILLER                   PIC X(124).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(150).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY PRTCAVAL.
       COPY REFCCAL.
       COPY CSHCMOVE.
       COPY FEECFLOW.
       COPY FEECTLNK.
       01  WS-FS-MV                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-AV                     PIC X(2).
       01  WS-FS-CA                     PIC X(2).
       01  WS-FS-FA                     PIC X(2).
       01  WS-MV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-CA-EOF                    PIC X(1) VALUE 'N'.
       01  WS-VAL-EOF                   PIC X(1) VALUE 'N'.
       01  WS-CLIENT                    PIC X(1).
       01  WS-ADV                       PIC X(1).
       01  WS-ACCT                      PIC X(10).
       01  WS-HH                        PIC X(10).
       01  WS-SCHED                     PIC X(8).
       01  WS-YEAR                      PIC 9(4).
       01  WS-MM                        PIC 9(2).
       01  WS-Q                         PIC 9(1).
       01  WS-Q-START                   PIC 9(8).
       01  WS-Q-END                     PIC 9(8).
       01  WS-YEAR-DAYS                 PIC 9(3).
       01  WS-DAYS-LEFT                 PIC 9(3).
       01  WS-PERIOD                    PIC X(6).
       01  WS-WIN-START                 PIC 9(8).
       01  WS-LAST-END                  PIC 9(8).
       01  WS-FA-EOF                    PIC X(1).
       01  WS-THRESHOLD                 PIC S9(13)V99 COMP-3
                                        VALUE 100000.00.
       01  WS-ABS-NET                   PIC S9(13)V99 COMP-3.
       01  WS-NET                       PIC S9(13)V99 COMP-3.
       01  WS-AUM-AFTER                 PIC S9(13)V99 COMP-3.
       01  WS-AUM-BEFORE                PIC S9(13)V99 COMP-3.
       01  WS-ANN-AFTER                 PIC S9(13)V9(4) COMP-3.
       01  WS-ANN-BEFORE                PIC S9(13)V9(4) COMP-3.
       01  WS-ADJUST                    PIC S9(13)V99 COMP-3.
       01  WS-VAL-DATE                  PIC 9(8).
       01  WS-SPAN                      PIC S9(7) COMP-3.
       01  WS-SEQ-A                     PIC S9(7) COMP-3.
       01  WS-SEQ-B                     PIC S9(7) COMP-3.
       01  WS-I                         PIC 9(5) COMP.
       01  WS-J                         PIC 9(5) COMP.
       01  WS-K                         PIC 9(5) COMP.
       01  WS-N                         PIC 9(5) COMP VALUE 0.
       01  WS-CNT-GRP                   PIC 9(3).
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CAL.
           05  WS-CAL-N                 PIC 9(5) COMP VALUE 0.
           05  WS-CAL-E OCCURS 2000.
               10  WS-CAL-DATE          PIC 9(8).
               10  WS-CAL-SEQ           PIC 9(7).
       01  WS-FLOWS.
           05  WS-F OCCURS 2000.
               10  WS-F-DATE            PIC 9(8).
               10  WS-F-AMT             PIC S9(13)V99 COMP-3.
       01  WS-CNT.
           05  WS-C-MOVES               PIC 9(7) VALUE 0.
           05  WS-C-FLOWS               PIC 9(7) VALUE 0.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-SIG                 PIC 9(7) VALUE 0.
           05  WS-C-ADJ                 PIC 9(7) VALUE 0.
           05  WS-C-DUP                 PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-ADJUST              PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB2500' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 0500-QUARTER
           OPEN INPUT MOVE-FILE ACCT-FILE VAL-FILE CAL-FILE
           OPEN I-O FLOW-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MV NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-AV NOT = '00' OR WS-FS-CA NOT = '00'
              OR (WS-FS-FA NOT = '00' AND WS-FS-FA NOT = '97')
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON FLOW SCAN INPUT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 0600-LOAD-CALENDAR
           PERFORM 8100-HEADER
           MOVE SPACES TO WS-ACCT
           PERFORM UNTIL WS-MV-EOF = 'Y'
               READ MOVE-FILE INTO CSH-MOVE-REC
                   AT END MOVE 'Y' TO WS-MV-EOF
               END-READ
               IF WS-MV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-C-MOVES
                   PERFORM 1000-ONE-MOVE
               END-IF
           END-PERFORM
           IF WS-ACCT NOT = SPACES
               PERFORM 2000-SCAN-ACCOUNT
           END-IF
           PERFORM 8200-TRAILER
           MOVE WS-T-ADJUST TO WS-ED-AMT
           DISPLAY 'FEEB2500 SIGNIFICANT FLOWS ' RX-BUS-DATE
                   ' PERIOD ' WS-PERIOD
                   ' MOVEMENTS ' WS-C-MOVES
                   ' CLIENT FLOWS ' WS-C-FLOWS
           DISPLAY 'FEEB2500 ADVISORY ACCOUNTS ' WS-C-ACCT
                   ' SIGNIFICANT GROUPS ' WS-C-SIG
                   ' ADJUSTMENTS ' WS-C-ADJ
                   ' ALREADY STORED ' WS-C-DUP
                   ' REJECTED ' WS-C-REJ
           DISPLAY 'FEEB2500 ADJUSTMENT TOTAL ' WS-ED-AMT
           CLOSE MOVE-FILE ACCT-FILE VAL-FILE CAL-FILE FLOW-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-ADJUST TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       0500-QUARTER.
           MOVE RX-BUS-DATE(1:4) TO WS-YEAR
           MOVE RX-BUS-DATE(5:2) TO WS-MM
           COMPUTE WS-Q = (WS-MM - 1) / 3 + 1
           COMPUTE WS-Q-START = WS-YEAR * 10000
                   + ((WS-Q - 1) * 3 + 1) * 100 + 1
           IF WS-Q = 4
               COMPUTE WS-Q-END = WS-YEAR * 10000 + 1231
           ELSE
               COMPUTE WS-Q-END = FUNCTION DATE-OF-INTEGER(
                   FUNCTION INTEGER-OF-DATE(WS-YEAR * 10000
                   + (WS-Q * 3 + 1) * 100 + 1) - 1)
           END-IF
           COMPUTE WS-YEAR-DAYS =
                 FUNCTION INTEGER-OF-DATE(WS-YEAR * 10000 + 1231)
               - FUNCTION INTEGER-OF-DATE(WS-YEAR * 10000 + 101) + 1
           COMPUTE WS-DAYS-LEFT = FUNCTION INTEGER-OF-DATE(WS-Q-END)
                   - FUNCTION INTEGER-OF-DATE(RX-BUS-DATE) + 1
           COMPUTE WS-WIN-START = FUNCTION DATE-OF-INTEGER(
                   FUNCTION INTEGER-OF-DATE(WS-Q-START) - 10)
           MOVE SPACES TO WS-PERIOD
           STRING WS-YEAR 'Q' WS-Q DELIMITED BY SIZE INTO WS-PERIOD.
       0600-LOAD-CALENDAR.
           PERFORM UNTIL WS-CA-EOF = 'Y'
               READ CAL-FILE NEXT INTO REF-CALENDAR-REC
                   AT END MOVE 'Y' TO WS-CA-EOF
               END-READ
               IF WS-CA-EOF NOT = 'Y' AND CA-CAL-ID = 'NYSE'
                   IF WS-CAL-N >= 2000
                       MOVE 'U0108' TO RX-ABEND-CODE
                       MOVE 'CALENDAR TABLE FULL' TO RX-ABEND-REASON
                       PERFORM 9900-ABEND
                   END-IF
                   ADD 1 TO WS-CAL-N
                   MOVE CA-DATE TO WS-CAL-DATE(WS-CAL-N)
                   MOVE CA-BUS-DAY-SEQ TO WS-CAL-SEQ(WS-CAL-N)
               END-IF
           END-PERFORM.
       0700-CAL-SEQ.
      *> WS-SEQ-A <- BUSINESS DAY SEQUENCE OF THE DATE IN WS-VAL-DATE
           MOVE -1 TO WS-SEQ-A
           PERFORM VARYING WS-K FROM 1 BY 1
               UNTIL WS-K > WS-CAL-N OR WS-SEQ-A >= 0
               IF WS-CAL-DATE(WS-K) = WS-VAL-DATE
                   MOVE WS-CAL-SEQ(WS-K) TO WS-SEQ-A
               END-IF
           END-PERFORM
           IF WS-SEQ-A < 0
               MOVE 0 TO WS-SEQ-A
           END-IF.
       1000-ONE-MOVE.
           IF MV-ACCOUNT-NO NOT = WS-ACCT
               IF WS-ACCT NOT = SPACES
                   PERFORM 2000-SCAN-ACCOUNT
               END-IF
               MOVE MV-ACCOUNT-NO TO WS-ACCT
               MOVE 0 TO WS-N
               PERFORM 1100-ACCOUNT
           END-IF
           IF WS-ADV NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           IF MV-VALUE-DATE < WS-WIN-START
              OR MV-VALUE-DATE > RX-BUS-DATE
              OR MV-STATUS = 'RV'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-CLIENT
           EVALUATE MV-TYPE
               WHEN 'ACHD' MOVE 'Y' TO WS-CLIENT
               WHEN 'ACHW' MOVE 'Y' TO WS-CLIENT
               WHEN 'ACHR' MOVE 'Y' TO WS-CLIENT
               WHEN 'CHKD' MOVE 'Y' TO WS-CLIENT
               WHEN 'JNLD' MOVE 'Y' TO WS-CLIENT
               WHEN 'JNLC' MOVE 'Y' TO WS-CLIENT
               WHEN 'WIRE' MOVE 'Y' TO WS-CLIENT
               WHEN 'TBUY' CONTINUE
               WHEN 'TSEL' CONTINUE
               WHEN 'TCXL' CONTINUE
               WHEN 'SWPI' CONTINUE
               WHEN 'SWPR' CONTINUE
               WHEN 'SWPX' CONTINUE
               WHEN 'MDRL' CONTINUE
               WHEN 'MPAY' CONTINUE
               WHEN 'MPYS' CONTINUE
               WHEN 'SINT' CONTINUE
               WHEN 'MINT' CONTINUE
               WHEN 'CDIV' CONTINUE
               WHEN 'AFEE' CONTINUE
               WHEN OTHER
                   MOVE 'FEE-BR-032' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE MV-MOVE-ID TO ER-RECORD-KEY
                   MOVE 'MV-TYPE' TO ER-FIELD-NAME
                   MOVE MV-TYPE TO ER-FIELD-VALUE
                   MOVE 'CASH MOVEMENT OF AN UNKNOWN TYPE'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
           END-EVALUATE
           IF WS-CLIENT = 'Y' AND MV-AMOUNT NOT = 0
              AND MV-VALUE-DATE > WS-LAST-END
               IF WS-N >= 2000
                   MOVE 'U0108' TO RX-ABEND-CODE
                   MOVE 'MORE THAN 2000 FLOWS FOR ONE ACCOUNT'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               ADD 1 TO WS-N
               ADD 1 TO WS-C-FLOWS
               MOVE MV-VALUE-DATE TO WS-F-DATE(WS-N)
               MOVE MV-AMOUNT TO WS-F-AMT(WS-N)
           END-IF.
       1100-ACCOUNT.
           MOVE 'N' TO WS-ADV
           MOVE MV-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF AC-ADV-FEE-SCHED NOT = SPACES
              AND AC-ACCT-TYPE NOT = 'HO'
               MOVE 'Y' TO WS-ADV
               MOVE AC-HOUSEHOLD-ID TO WS-HH
               MOVE AC-ADV-FEE-SCHED TO WS-SCHED
               ADD 1 TO WS-C-ACCT
               PERFORM 1200-LAST-ADJUST
           END-IF.
       1200-LAST-ADJUST.
      *> LATEST FLOW END DATE OF AN EARLIER ADJUSTMENT OF THE ACCOUNT
           MOVE 0 TO WS-LAST-END
           MOVE 'N' TO WS-FA-EOF
           MOVE MV-ACCOUNT-NO TO FAF-KEY(1:10)
           MOVE '00000000' TO FAF-KEY(11:8)
           MOVE '00000000' TO FAF-KEY(19:8)
           START FLOW-FILE KEY IS NOT LESS THAN FAF-KEY
               INVALID KEY EXIT PARAGRAPH
           END-START
           PERFORM UNTIL WS-FA-EOF = 'Y'
               READ FLOW-FILE NEXT INTO FEE-FLOW-REC
                   AT END MOVE 'Y' TO WS-FA-EOF
               END-READ
               IF WS-FA-EOF NOT = 'Y'
                   IF FL-ACCOUNT-NO NOT = MV-ACCOUNT-NO
                       MOVE 'Y' TO WS-FA-EOF
                   ELSE
                       IF FL-FLOW-END < RX-BUS-DATE
                          AND FL-FLOW-END > WS-LAST-END
                           MOVE FL-FLOW-END TO WS-LAST-END
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       2000-SCAN-ACCOUNT.
           IF WS-ADV NOT = 'Y' OR WS-N = 0
               EXIT PARAGRAPH
           END-IF
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > WS-N
               MOVE WS-F-DATE(WS-I) TO WS-VAL-DATE
               PERFORM 0700-CAL-SEQ
               MOVE WS-SEQ-A TO WS-SEQ-B
               MOVE WS-I TO WS-J
               PERFORM UNTIL WS-J >= WS-N
                   MOVE WS-F-DATE(WS-J + 1) TO WS-VAL-DATE
                   PERFORM 0700-CAL-SEQ
                   COMPUTE WS-SPAN = WS-SEQ-A - WS-SEQ-B
                   IF WS-SPAN > 5
                       EXIT PERFORM
                   END-IF
                   ADD 1 TO WS-J
               END-PERFORM
               MOVE 0 TO WS-NET
               PERFORM VARYING WS-K FROM WS-I BY 1 UNTIL WS-K > WS-J
                   ADD WS-F-AMT(WS-K) TO WS-NET
               END-PERFORM
               MOVE WS-NET TO WS-ABS-NET
               IF WS-ABS-NET < 0
                   COMPUTE WS-ABS-NET = 0 - WS-ABS-NET
               END-IF
               IF WS-ABS-NET >= WS-THRESHOLD
                  AND WS-F-DATE(WS-J) = RX-BUS-DATE
                   ADD 1 TO WS-C-SIG
                   PERFORM 3000-ADJUST
                   COMPUTE WS-I = WS-J + 1
               ELSE
                   ADD 1 TO WS-I
               END-IF
           END-PERFORM.
       3000-ADJUST.
           INITIALIZE FEE-FLOW-REC
           MOVE WS-ACCT TO FL-ACCOUNT-NO
           MOVE WS-F-DATE(WS-J) TO FL-FLOW-END
           MOVE WS-F-DATE(WS-I) TO FL-FLOW-START
           MOVE RX-BUS-DATE TO FL-BUS-DATE
           MOVE WS-HH TO FL-HOUSEHOLD-ID
           MOVE WS-PERIOD TO FL-PERIOD
           MOVE WS-SCHED TO FL-SCHED-ID
           COMPUTE FL-FLOW-CNT = WS-J - WS-I + 1
           MOVE WS-SPAN TO FL-BD-SPAN
           IF WS-I = WS-J
               MOVE 0 TO FL-BD-SPAN
           END-IF
           MOVE WS-NET TO FL-NET-FLOW
           MOVE WS-DAYS-LEFT TO FL-DAYS-LEFT
           MOVE WS-YEAR-DAYS TO FL-YEAR-DAYS
           MOVE RX-RUN-ID TO FL-RUN-ID
           PERFORM 3100-VALUATION
           IF WS-VAL-EOF = 'Y'
               ADD 1 TO WS-C-REJ
               MOVE 'NOVL' TO FL-RESULT
               MOVE 'FEE-BR-032' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE WS-ACCT TO ER-RECORD-KEY
               MOVE 'AV-VAL-DATE' TO ER-FIELD-NAME
               MOVE 'NO ACCOUNT VALUATION FOR THE FLOW ADJUSTMENT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           MOVE WS-AUM-AFTER TO FL-AUM-AFTER
           COMPUTE WS-AUM-BEFORE = WS-AUM-AFTER - WS-NET
           IF WS-AUM-BEFORE < 0
               MOVE 'FEE-BR-032' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE WS-ACCT TO ER-RECORD-KEY
               MOVE 'FL-AUM-BEFORE' TO ER-FIELD-NAME
               MOVE 'AUM BEFORE THE FLOW BELOW ZERO - TAKEN AS ZERO'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               MOVE 0 TO WS-AUM-BEFORE
           END-IF
           MOVE WS-AUM-BEFORE TO FL-AUM-BEFORE
           MOVE WS-SCHED TO FT-SCHED-ID
           MOVE WS-AUM-AFTER TO FT-AUM
           MOVE WS-DAYS-LEFT TO FT-DAYS
           MOVE WS-YEAR-DAYS TO FT-YEAR-DAYS
           CALL 'FEEU2200' USING FEE-TIER-PARMS
           IF NOT FT-OK
               ADD 1 TO WS-C-REJ
               MOVE 'NOSC' TO FL-RESULT
               MOVE 'FEE-BR-011' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE WS-ACCT TO ER-RECORD-KEY
               MOVE 'AC-ADV-FEE-SCHED' TO ER-FIELD-NAME
               MOVE WS-SCHED TO ER-FIELD-VALUE
               MOVE 'ADVISORY SCHEDULE NOT FOUND OR NOT TIERED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 4000-WRITE
               EXIT PARAGRAPH
           END-IF
           MOVE FT-ANNUAL TO WS-ANN-AFTER
           MOVE WS-SCHED TO FT-SCHED-ID
           MOVE WS-AUM-BEFORE TO FT-AUM
           CALL 'FEEU2200' USING FEE-TIER-PARMS
           MOVE FT-ANNUAL TO WS-ANN-BEFORE
           MOVE WS-ANN-BEFORE TO FL-ANN-BEFORE
           MOVE WS-ANN-AFTER TO FL-ANN-AFTER
      *> RULE FEE-BR-032 ADJUST = (ANNUAL AFTER - ANNUAL BEFORE)
      *>                          X DAYS LEFT / DAYS IN YEAR
           COMPUTE WS-ADJUST ROUNDED =
               (WS-ANN-AFTER - WS-ANN-BEFORE)
               * WS-DAYS-LEFT / WS-YEAR-DAYS
           MOVE WS-ADJUST TO FL-ADJUST
           PERFORM 3500-STORE
           PERFORM 4000-WRITE.
       3100-VALUATION.
           MOVE 'Y' TO WS-VAL-EOF
           MOVE WS-ACCT TO AVF-KEY(1:10)
           MOVE '00000000' TO AVF-KEY(11:8)
           START VAL-FILE KEY IS NOT LESS THAN AVF-KEY
               INVALID KEY EXIT PARAGRAPH
           END-START
           PERFORM UNTIL WS-FS-AV = '10'
               READ VAL-FILE NEXT INTO PRT-ACCTVAL-REC
                   AT END MOVE '10' TO WS-FS-AV
               END-READ
               IF WS-FS-AV = '00'
                   IF AV-ACCOUNT-NO NOT = WS-ACCT
                       MOVE '10' TO WS-FS-AV
                   ELSE
                       IF AV-VAL-DATE <= RX-BUS-DATE
                           MOVE 'N' TO WS-VAL-EOF
                           MOVE AV-ACCT-VALUE TO WS-AUM-AFTER
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           MOVE '00' TO WS-FS-AV.
       3500-STORE.
           MOVE FL-KEY TO FAF-KEY
           READ FLOW-FILE
               NOT INVALID KEY
                   ADD 1 TO WS-C-DUP
                   MOVE 'DUP' TO FL-RESULT
                   EXIT PARAGRAPH
           END-READ
           MOVE 'ADJ' TO FL-RESULT
           MOVE FEE-FLOW-REC TO FAF-REC
           WRITE FAF-REC
           IF WS-FS-FA NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON FLOWADJ' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-C-ADJ
           ADD WS-ADJUST TO WS-T-ADJUST
           MOVE WS-ADJUST TO WS-ED-AMT
           DISPLAY 'FEEB2500 FLOW ADJUST ' WS-ACCT ' '
                   FL-FLOW-START '-' FL-FLOW-END
                   ' NET ' FL-NET-FLOW ' ADJUST ' WS-ED-AMT.
       4000-WRITE.
           EVALUATE FL-RESULT
               WHEN 'ADJ'
               WHEN 'DUP'
                   MOVE '1' TO FL-SORT-SEQ
               WHEN OTHER
                   MOVE '2' TO FL-SORT-SEQ
           END-EVALUATE
           WRITE RAW-OUT FROM FEE-FLOW-REC
           WRITE CUR-OUT FROM FEE-FLOW-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'FLOWADJ'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '0' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'FLOWADJ'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-SIG      TO FH-CTL-COUNT
           MOVE WS-T-ADJUST   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '3' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
