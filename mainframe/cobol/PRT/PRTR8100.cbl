      *================================================================*
      * PRTR8100 - DAILY VALUATION AND PERFORMANCE REPORT              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPRTRTRN STEP RT010 (DAILY 22:54 ET).                      *
      *   1 ACCOUNT VALUES AND DAILY RETURNS (TD BASIS, PRT-BR-003/    *
      *     004/010/011): SECURITIES MV, CASH + SWEEP - MARGIN, PENDING*
      *     TRADE CASH, ACCOUNT VALUE, EXTERNAL FLOWS, DAY / MTD / YTD *
      *     TWR NET OF FEE;                                            *
      *   2 POSITION VALUATIONS (PRT-BR-001/002): QTY, PRICE, MV, BOND *
      *     ACCRUED INTEREST, UNREALISED GAIN / LOSS, PRICE FLAG;      *
      *   3 TOTALS: FIRM AUM ON THE TD AND SD BASIS, FLOWS.            *
      * READ : PRTAVAL, PRTVALD (KSDS, SEQUENTIAL)                     *
      * OUT  : RPTOUT -> WCL.PRT.JPRTRTRN.TRNRPT(+1) (133, ASA)        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. PRTR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT AVAL-FILE    ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT VAL-FILE     ASSIGN TO PRTVALD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS VDF-KEY FILE STATUS IS WS-FS-VD.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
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
       FD  VAL-FILE.
       01  VDF-REC.
           05  VDF-KEY                  PIC X(30).
           05  FILLER                   PIC X(170).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY PRTCAVAL.
       COPY PRTCVALD.
       01  WS-FS-AV                     PIC X(2).
       01  WS-FS-VD                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-CASH                      PIC S9(13)V99 COMP-3.
       01  WS-FLOW                      PIC S9(13)V99 COMP-3.
       01  WS-E-MV                      PIC ---,---,--9.99.
       01  WS-E-CSH                     PIC ---,---,--9.99.
       01  WS-E-PND                     PIC ---,---,--9.99.
       01  WS-E-VAL                     PIC ----,---,--9.99.
       01  WS-E-FLW                     PIC ---,---,--9.99.
       01  WS-E-D                       PIC ---9.9999.
       01  WS-E-M                       PIC ---9.9999.
       01  WS-E-Y                       PIC ---9.9999.
       01  WS-E-QTY                     PIC ---,---,--9.9999.
       01  WS-E-PRC                     PIC ---,--9.999999.
       01  WS-E-AI                      PIC --,---,--9.99.
       01  WS-E-UNR                     PIC ---,---,--9.99.
       01  WS-PCT                       PIC S9(5)V9(4) COMP-3.
       01  WS-TOT.
           05  WS-ACCTS                 PIC 9(7) VALUE 0.
           05  WS-POSNS                 PIC 9(7) VALUE 0.
           05  WS-AUM-TD                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-AUM-SD                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-TOT-MV                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-TOT-AI                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-TOT-UNR               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-TOT-IN                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-TOT-OUT               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-TOT-PND               PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'PRTR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT AVAL-FILE VAL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AV NOT = '00' OR WS-FS-VD NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PRTAVAL / PRTVALD'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'PRT' TO RP-APP
           MOVE 'DAILY VALUATION AND PERFORMANCE REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-ACCOUNTS
           PERFORM 2000-POSITIONS
           PERFORM 3000-TOTALS
           PERFORM 8090-RPT-CLOSE
           COMPUTE WS-CTL-COUNT = WS-ACCTS + WS-POSNS
           MOVE WS-AUM-TD TO WS-CTL-AMOUNT
           CLOSE AVAL-FILE VAL-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE PRT-BR-003 / 010 / 011 ACCOUNT VALUE AND TWR
       1000-ACCOUNTS.
           MOVE 'ACCOUNT VALUES AND DAILY RETURNS (TD, NET OF FEE)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    POS   SECURITIES MV   CASH-MARGIN  '
                  ' PENDING TRADE    ACCOUNT VALUE  EXTERNAL FLOW'
                  '   DAY %     MTD %     YTD %  ST'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ AVAL-FILE INTO PRT-ACCTVAL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AV-VAL-DATE = RX-BUS-DATE
                       PERFORM 1100-ACCOUNT-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-ACCTS = 0
               MOVE '   NONE - NO ACCOUNT VALUED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ACCOUNT-LINE.
           ADD 1 TO WS-ACCTS
           ADD AV-ACCT-VALUE TO WS-AUM-TD
           ADD AV-ACCT-VALUE-SD TO WS-AUM-SD
           ADD AV-FLOW-IN TO WS-TOT-IN
           ADD AV-FLOW-OUT TO WS-TOT-OUT
           ADD AV-PENDING-TRADE TO WS-TOT-PND
           COMPUTE WS-CASH = AV-CASH + AV-SWEEP - AV-MARGIN-DEBIT
           COMPUTE WS-FLOW = AV-FLOW-IN + AV-FLOW-OUT
           COMPUTE WS-E-MV = AV-MV-TD - AV-SHORT-MV
           MOVE WS-CASH TO WS-E-CSH
           MOVE AV-PENDING-TRADE TO WS-E-PND
           MOVE AV-ACCT-VALUE TO WS-E-VAL
           MOVE WS-FLOW TO WS-E-FLW
           COMPUTE WS-PCT ROUNDED = AV-RET-NET * 100
           MOVE WS-PCT TO WS-E-D
           COMPUTE WS-PCT ROUNDED = AV-MTD-NET * 100
           MOVE WS-PCT TO WS-E-M
           COMPUTE WS-PCT ROUNDED = AV-YTD-NET * 100
           MOVE WS-PCT TO WS-E-Y
           STRING AV-ACCOUNT-NO ' ' AV-POS-CNT ' ' WS-E-MV ' '
                  WS-E-CSH ' ' WS-E-PND ' ' WS-E-VAL ' ' WS-E-FLW
                  ' ' WS-E-D ' ' WS-E-M ' ' WS-E-Y ' ' AV-PERF-STATUS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE PRT-BR-001 / 002 POSITION VALUES AND PRICE FLAGS
       2000-POSITIONS.
           MOVE 'POSITION VALUATIONS (PRT-BR-001/002, CLEAN MV + AI)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    SECURITY     CL BK          TD QTY      '
                  '     PRICE  MARKET VALUE    ACCRUED INT     '
                  'UNREALISED P/L FLAG'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ VAL-FILE INTO PRT-VALDLY-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF VD-VAL-DATE = RX-BUS-DATE
                       PERFORM 2100-POSITION-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-POSNS = 0
               MOVE '   NONE - NO POSITION VALUED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-POSITION-LINE.
           ADD 1 TO WS-POSNS
           ADD VD-MV-TD TO WS-TOT-MV
           ADD VD-AI TO WS-TOT-AI
           ADD VD-UNREAL TO WS-TOT-UNR
           MOVE VD-TD-QTY TO WS-E-QTY
           MOVE VD-PRICE TO WS-E-PRC
           MOVE VD-MV-TD TO WS-E-MV
           MOVE VD-AI TO WS-E-AI
           MOVE VD-UNREAL TO WS-E-UNR
           STRING VD-ACCOUNT-NO ' ' VD-SECURITY-ID ' ' VD-ASSET-CLASS
                  ' ' VD-BUCKET ' ' WS-E-QTY ' ' WS-E-PRC ' ' WS-E-MV
                  ' ' WS-E-AI ' ' WS-E-UNR ' ' VD-PRICE-FLAG
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       3000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-ACCTS TO RP-E-CNT
           MOVE WS-AUM-TD TO RP-E-AMT
           STRING 'ACCOUNTS VALUED              ' RP-E-CNT
                  ' AUM TD BASIS ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-AUM-SD TO RP-E-AMT
           MOVE WS-TOT-PND TO RP-E-AMT2
           STRING 'AUM SD BASIS (CUSTODY)       ' RP-E-AMT
                  ' PENDING TRADE CASH ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-POSNS TO RP-E-CNT
           MOVE WS-TOT-MV TO RP-E-AMT
           MOVE WS-TOT-AI TO RP-E-AMT2
           STRING 'POSITIONS VALUED             ' RP-E-CNT
                  ' MARKET VALUE ' RP-E-AMT ' ACCRUED ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-TOT-UNR TO RP-E-AMT
           STRING 'UNREALISED GAIN / LOSS       ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-TOT-IN TO RP-E-AMT
           MOVE WS-TOT-OUT TO RP-E-AMT2
           STRING 'EXTERNAL FLOWS IN            ' RP-E-AMT
                  ' OUT ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
