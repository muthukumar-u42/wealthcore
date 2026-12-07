      *================================================================*
      * PRTB2100 - DAILY TIME-WEIGHTED RETURN AND PERIOD LINKING       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPRTPERF STEP PP010 (21:32 ET, AFTER JPRTVALU). FOR EVERY  *
      * ACCOUNT VALUED TODAY (ACCTVAL ROW AT THE BUSINESS DATE):       *
      *  BMV = ACCOUNT VALUE OF THE PREVIOUS VALUATION ROW;            *
      *  PRT-BR-010 R = (EMV - BMV - CF) / (BMV + CF), EXTERNAL FLOWS  *
      *             AT THE START OF THE DAY; DIVIDENDS ARE NOT FLOWS.  *
      *  PRT-BR-016 NET OF FEE: ADVISORY FEES STAY IN THE RETURN; THE  *
      *             GROSS RETURN ADDS THEM BACK.                       *
      *  PRT-BR-013 A FLOW > 10% OF BMV IS FLAGGED (LARGE FLOW: THE    *
      *             ACCOUNT IS REVALUED ON THE FLOW DATE - ALWAYS TRUE *
      *             HERE, VALUATION IS DAILY).                         *
      *  PRT-BR-011 LINK INTO THE MONTH AND YEAR ROWS OF RETURNS:      *
      *             TWR = (1 + TWR) X (1 + R) - 1. THE PRIOR-DAY BASE  *
      *             IS KEPT ON THE ROW, SO A RERUN RE-LINKS ONCE.      *
      *  NO PREVIOUS ROW -> INCP (INCEPTION, PERIODS START HERE).      *
      *  BMV + CF <= 0  -> ZERO (NO MEANINGFUL RETURN, R = 0, RC 4     *
      *             WHEN THE ACCOUNT STILL HAS VALUE).                 *
      * I-O  : PRTAVAL, PRTRETN                                        *
      * RULES: PRT-BR-010, PRT-BR-011, PRT-BR-013, PRT-BR-015,         *
      *        PRT-BR-016                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. PRTB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT AVAL-FILE    ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT RET-FILE     ASSIGN TO PRTRETN
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PFF-KEY FILE STATUS IS WS-FS-PF.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  RET-FILE.
       01  PFF-REC.
           05  PFF-KEY                  PIC X(19).
           05  FILLER                   PIC X(181).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY PRTCAVAL.
       COPY PRTCRETN.
       01  WS-FS-AV                     PIC X(2).
       01  WS-FS-PF                     PIC X(2).
       01  WS-AV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PREV-ACCT                 PIC X(10) VALUE SPACES.
       01  WS-PREV-DATE                 PIC 9(8) VALUE 0.
       01  WS-PREV-AV                   PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-CF                        PIC S9(13)V99 COMP-3.
       01  WS-FEES-BACK                 PIC S9(13)V99 COMP-3.
       01  WS-BASE                      PIC S9(13)V99 COMP-3.
       01  WS-GAIN                      PIC S9(13)V99 COMP-3.
       01  WS-F1                        PIC S9(5)V9(12) COMP-3.
       01  WS-F2                        PIC S9(5)V9(12) COMP-3.
       01  WS-FP                        PIC S9(5)V9(12) COMP-3.
       01  WS-PERIOD-TYPE               PIC X(1).
       01  WS-PERIOD                    PIC 9(8).
       01  WS-PERIOD-X REDEFINES WS-PERIOD.
           05  WS-PER-YYYY              PIC 9(4).
           05  WS-PER-MM                PIC 9(2).
           05  WS-PER-DD                PIC 9(2).
       01  WS-BUS-X.
           05  WS-BUS-YYYY              PIC 9(4).
           05  WS-BUS-MM                PIC 9(2).
           05  WS-BUS-DD                PIC 9(2).
       01  WS-BUS-N REDEFINES WS-BUS-X  PIC 9(8).
       01  WS-E-PCT                     PIC -(3)9.999999.
       01  WS-E-PCT2                    PIC -(3)9.999999.
       01  WS-E-AMT                     PIC -(12)9.99.
       01  WS-CNT.
           05  WS-CALC                  PIC 9(7) VALUE 0.
           05  WS-INCP                  PIC 9(7) VALUE 0.
           05  WS-ZERO                  PIC 9(7) VALUE 0.
           05  WS-LARGE                 PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'PRTB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           MOVE RX-BUS-DATE TO WS-BUS-N
           OPEN I-O AVAL-FILE RET-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AV NOT = '00' OR WS-FS-PF NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PRTAVAL / PRTRETN'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE LOW-VALUES TO AVF-KEY
           START AVAL-FILE KEY IS NOT LESS THAN AVF-KEY
               INVALID KEY MOVE 'Y' TO WS-AV-EOF
           END-START
           PERFORM UNTIL WS-AV-EOF = 'Y'
               READ AVAL-FILE NEXT INTO PRT-ACCTVAL-REC
                   AT END MOVE 'Y' TO WS-AV-EOF
               END-READ
               IF WS-AV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AV-VAL-DATE = RX-BUS-DATE
                       PERFORM 1000-ONE-ACCOUNT
                   END-IF
                   IF AV-VAL-DATE < RX-BUS-DATE
                       MOVE AV-ACCOUNT-NO  TO WS-PREV-ACCT
                       MOVE AV-VAL-DATE    TO WS-PREV-DATE
                       MOVE AV-ACCT-VALUE  TO WS-PREV-AV
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'PRTB2100 RETURNS CALCULATED ' WS-CALC
                   ' INCEPTION ' WS-INCP ' NO BASE ' WS-ZERO
                   ' LARGE FLOWS ' WS-LARGE
           COMPUTE WS-CTL-COUNT = WS-CALC + WS-INCP + WS-ZERO
           CLOSE AVAL-FILE RET-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-ONE-ACCOUNT.
           COMPUTE WS-CF = AV-FLOW-IN + AV-FLOW-OUT
           COMPUTE WS-FEES-BACK = 0 - AV-FEES
           MOVE 'N' TO AV-LARGE-FLOW
           MOVE 0 TO AV-RET-NET AV-RET-GROSS
           IF WS-PREV-ACCT NOT = AV-ACCOUNT-NO
               MOVE 'INCP' TO AV-PERF-STATUS
               MOVE 0 TO AV-PRIOR-DATE AV-BMV
               ADD 1 TO WS-INCP
           ELSE
               MOVE WS-PREV-DATE TO AV-PRIOR-DATE
               MOVE WS-PREV-AV   TO AV-BMV
               PERFORM 2000-DAILY-RETURN
           END-IF
           MOVE 'M' TO WS-PERIOD-TYPE
           MOVE WS-BUS-YYYY TO WS-PER-YYYY
           MOVE WS-BUS-MM   TO WS-PER-MM
           MOVE 0           TO WS-PER-DD
           PERFORM 3000-LINK
           MOVE PF-TWR-NET TO AV-MTD-NET
           MOVE 'Y' TO WS-PERIOD-TYPE
           MOVE 0 TO WS-PER-MM
           PERFORM 3000-LINK
           MOVE PF-TWR-NET TO AV-YTD-NET
           MOVE RX-RUN-ID TO AV-PERF-RUN-ID
           MOVE PRT-ACCTVAL-REC TO AVF-REC
           REWRITE AVF-REC
           IF WS-FS-AV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON PRTAVAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT
           COMPUTE WS-E-PCT = AV-RET-NET * 100
           COMPUTE WS-E-PCT2 = AV-MTD-NET * 100
           MOVE AV-ACCT-VALUE TO WS-E-AMT
           DISPLAY 'PRTB2100 ' AV-ACCOUNT-NO ' ' AV-PERF-STATUS
                   ' EMV ' WS-E-AMT ' DAY% ' WS-E-PCT ' MTD% '
                   WS-E-PCT2.
      *> RULE PRT-BR-010 DAILY TWR, FLOWS AT THE START OF THE DAY
       2000-DAILY-RETURN.
           COMPUTE WS-BASE = AV-BMV + WS-CF
           IF WS-BASE NOT > 0
               MOVE 'ZERO' TO AV-PERF-STATUS
               ADD 1 TO WS-ZERO
               IF AV-ACCT-VALUE NOT = 0
                   MOVE 'PRT-BR-010' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE AV-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'AV-BMV' TO ER-FIELD-NAME
                   MOVE AV-BMV TO WS-E-AMT
                   MOVE WS-E-AMT TO ER-FIELD-VALUE
                   MOVE 'NO POSITIVE BASE (BMV + FLOWS) - RETURN NOT '
                     TO ER-MESSAGE
                   MOVE 'CALCULATED' TO ER-MESSAGE(45:10)
                   PERFORM 9200-WRITE-REJECT
               END-IF
               EXIT PARAGRAPH
           END-IF
           MOVE 'CALC' TO AV-PERF-STATUS
           ADD 1 TO WS-CALC
           COMPUTE WS-GAIN = AV-ACCT-VALUE - AV-BMV - WS-CF
           DIVIDE WS-GAIN BY WS-BASE GIVING AV-RET-NET ROUNDED
      *> RULE PRT-BR-016 GROSS OF FEE ADDS THE ADVISORY FEES BACK
           ADD WS-FEES-BACK TO WS-GAIN
           DIVIDE WS-GAIN BY WS-BASE GIVING AV-RET-GROSS ROUNDED
           SUBTRACT WS-FEES-BACK FROM WS-GAIN
      *> RULE PRT-BR-013 LARGE EXTERNAL FLOW (> 10% OF BMV)
           IF AV-BMV > 0
               IF WS-CF > AV-BMV * 0.10 OR
                  WS-CF < 0 - AV-BMV * 0.10
                   MOVE 'Y' TO AV-LARGE-FLOW
                   ADD 1 TO WS-LARGE
               END-IF
           END-IF.
      *> RULE PRT-BR-011 GEOMETRIC LINKING INTO THE PERIOD ROW
       3000-LINK.
           INITIALIZE PRT-RETURN-REC
           MOVE AV-ACCOUNT-NO  TO PF-ACCOUNT-NO
           MOVE WS-PERIOD-TYPE TO PF-PERIOD-TYPE
           MOVE WS-PERIOD      TO PF-PERIOD
           MOVE PF-KEY TO PFF-KEY
           READ RET-FILE INTO PRT-RETURN-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-PF NOT = '00'
               INITIALIZE PRT-RETURN-REC
               MOVE AV-ACCOUNT-NO  TO PF-ACCOUNT-NO
               MOVE WS-PERIOD-TYPE TO PF-PERIOD-TYPE
               MOVE WS-PERIOD      TO PF-PERIOD
               MOVE RX-BUS-DATE    TO PF-START-DATE
               IF AV-PERF-INCP
                   MOVE AV-ACCT-VALUE TO PF-BMV
               ELSE
                   MOVE AV-BMV TO PF-BMV
               END-IF
           END-IF
           IF PF-LAST-DATE NOT = RX-BUS-DATE
               MOVE PF-LAST-DATE  TO PF-PRIOR-DATE
               MOVE PF-TWR-NET    TO PF-TWR-NET-PRIOR
               MOVE PF-TWR-GROSS  TO PF-TWR-GROSS-PRIOR
               MOVE PF-FLOWS      TO PF-FLOWS-PRIOR
               MOVE PF-FEES       TO PF-FEES-PRIOR
               MOVE PF-DAYS       TO PF-DAYS-PRIOR
           END-IF
      *    STEPWISE: KEEPS 12 DECIMALS IN THE LINKING FACTORS
           ADD 1 PF-TWR-NET-PRIOR GIVING WS-F1
           ADD 1 AV-RET-NET GIVING WS-F2
           MULTIPLY WS-F1 BY WS-F2 GIVING WS-FP ROUNDED
           SUBTRACT 1 FROM WS-FP GIVING PF-TWR-NET ROUNDED
           ADD 1 PF-TWR-GROSS-PRIOR GIVING WS-F1
           ADD 1 AV-RET-GROSS GIVING WS-F2
           MULTIPLY WS-F1 BY WS-F2 GIVING WS-FP ROUNDED
           SUBTRACT 1 FROM WS-FP GIVING PF-TWR-GROSS ROUNDED
           COMPUTE PF-FLOWS = PF-FLOWS-PRIOR + WS-CF
           COMPUTE PF-FEES  = PF-FEES-PRIOR + AV-FEES
           COMPUTE PF-DAYS  = PF-DAYS-PRIOR + 1
           MOVE AV-ACCT-VALUE TO PF-EMV
           MOVE RX-BUS-DATE   TO PF-LAST-DATE
           MOVE RX-RUN-ID     TO PF-RUN-ID
           MOVE PRT-RETURN-REC TO PFF-REC
           IF WS-FS-PF = '00'
               REWRITE PFF-REC
           ELSE
               WRITE PFF-REC
           END-IF
           IF WS-FS-PF NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON PRTRETN' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       COPY WCPSTD.
