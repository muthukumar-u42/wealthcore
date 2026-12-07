      *================================================================*
      * FEER8100 - DAILY FEE AND COMMISSION TRANSACTION REPORT         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEERTRN STEP FT010 (DAILY 22:38 ET).                      *
      *   1 COMMISSIONS CHARGED: EVERY TRADE FEE-STAMPED TODAY (STAGE  *
      *     FEE STATUS FA, FEEB1300) WITH ITS SCHEDULE, COMMISSION     *
      *     CHARGED, DISCOUNT AND WAIVER CODE;                         *
      *   2 ADVISORY INVOICES ISSUED TODAY (INVOICE KSDS, FEEB2300):   *
      *     ACCOUNT, PERIOD, TYPE, INVOICE, HOUSEHOLD, BILLED DAYS,    *
      *     AMOUNT;                                                    *
      *   3 TOTALS: COMMISSION, DISCOUNTS, INVOICES AND AMOUNT BILLED. *
      * READ : TRDMAST, FEEINVC (KSDS, SEQUENTIAL)                     *
      * OUT  : RPTOUT -> WCL.FEE.JFEERTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: TRD-BR-031, FEE-BR-002, FEE-BR-012 (REPORTED), WC-NFR-004
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEER8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT INV-FILE     ASSIGN TO FEEINVC
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS FIF-KEY FILE STATUS IS WS-FS-FI.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  INV-FILE.
       01  FIF-REC.
           05  FIF-KEY                  PIC X(17).
           05  FILLER                   PIC X(133).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY FEECINVC.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-FI                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-HIT                       PIC X(1).
       01  WS-E-COMM                    PIC ---,--9.99.
       01  WS-E-DISC                    PIC ---,--9.99.
       01  WS-E-AMT                     PIC ---,---,--9.99.
       01  WS-TOT.
           05  WS-TRD-CNT               PIC 9(7) VALUE 0.
           05  WS-DISC-CNT              PIC 9(7) VALUE 0.
           05  WS-T-COMM                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-DISC                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INV-CNT               PIC 9(7) VALUE 0.
           05  WS-T-INV                 PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEER8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE INV-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-FI NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST / FEEINVC'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'FEE' TO RP-APP
           MOVE 'DAILY FEE AND COMMISSION TRANSACTION REPORT'
             TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-COMMISSIONS
           PERFORM 2000-INVOICES
           PERFORM 3000-TOTALS
           PERFORM 8090-RPT-CLOSE
           COMPUTE WS-CTL-COUNT = WS-TRD-CNT + WS-INV-CNT
           MOVE WS-T-COMM TO WS-CTL-AMOUNT
           CLOSE TRDMAST-FILE INV-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-COMMISSIONS.
           MOVE 'COMMISSIONS CHARGED - TRADES FEE-STAMPED TODAY'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TRADE ID             ACCOUNT    SD SYMBOL   '
                  'SCHEDULE  COMMISSION   DISCOUNT CD STATUS'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   MOVE 'N' TO WS-HIT
                   PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
                       IF TR-AUD-STAGE(WS-I) = 'FEE'
                          AND TR-AUD-STATUS(WS-I) = 'FA'
                          AND TR-AUD-BUS-DATE(WS-I) = RX-BUS-DATE
                           MOVE 'Y' TO WS-HIT
                       END-IF
                   END-PERFORM
                   IF WS-HIT = 'Y'
                       PERFORM 1100-COMM-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-TRD-CNT = 0
               MOVE '   NONE - NO TRADES FEE-STAMPED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-COMM-LINE.
           ADD 1 TO WS-TRD-CNT
           ADD TR-COMMISSION TO WS-T-COMM
           IF TR-FEE-DISCOUNT-AMT NOT = 0
               ADD 1 TO WS-DISC-CNT
               ADD TR-FEE-DISCOUNT-AMT TO WS-T-DISC
           END-IF
           MOVE TR-COMMISSION TO WS-E-COMM
           MOVE TR-FEE-DISCOUNT-AMT TO WS-E-DISC
           STRING TR-TRADE-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE ' '
                  TR-SYMBOL(1:8) ' ' TR-FEE-SCHED-ID '  ' WS-E-COMM
                  ' ' WS-E-DISC ' ' TR-FEE-WAIVER-CD ' '
                  TR-CURR-STAGE '/' TR-CURR-STATUS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       2000-INVOICES.
           MOVE 'ADVISORY INVOICES ISSUED TODAY (FEEINVC)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    PERIOD T INVOICE ID       HOUSEHOLD  '
                  'FROM     TO       ST         AMOUNT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ INV-FILE INTO FEE-INVOICE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND FI-ISSUE-DATE = RX-BUS-DATE
                   ADD 1 TO WS-INV-CNT
                   ADD FI-AMOUNT TO WS-T-INV
                   MOVE FI-AMOUNT TO WS-E-AMT
                   STRING FI-ACCOUNT-NO ' ' FI-PERIOD ' '
                          FI-BILL-TYPE ' ' FI-INVOICE-ID ' '
                          FI-HOUSEHOLD-ID ' ' FI-PERIOD-START ' '
                          FI-PERIOD-END ' ' FI-STATUS ' ' WS-E-AMT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-INV-CNT = 0
               MOVE '   NONE - NO INVOICES ISSUED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-TRD-CNT TO RP-E-CNT
           MOVE WS-T-COMM TO RP-E-AMT
           STRING 'TRADES FEE-STAMPED       ' RP-E-CNT
                  ' COMMISSION ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-DISC-CNT TO RP-E-CNT
           MOVE WS-T-DISC TO RP-E-AMT
           STRING '  DISCOUNTED / WAIVED    ' RP-E-CNT
                  ' DISCOUNT   ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-INV-CNT TO RP-E-CNT
           MOVE WS-T-INV TO RP-E-AMT
           STRING 'INVOICES ISSUED          ' RP-E-CNT
                  ' BILLED     ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
