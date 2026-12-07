      *================================================================*
      * CUSR8100 - DAILY CUSTODY LOCATION AND RESERVE REPORT           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSRTRN STEP UT010 (DAILY 22:46 ET).                      *
      *   1 EVERY LOCATION HOLDING (CUS.LOCATION KSDS) WITH THE GOOD-  *
      *     CONTROL FLAG: DTC / FED / VLT / SEG / SEGR AND NOT         *
      *     RESTRICTED (CUS-BR-010); TRAN OR RESTRICTED IS NOT GOOD    *
      *     CONTROL (CUS-BR-003) AND SHOWS THE REASON;                 *
      *   2 TOTALS BY LOCATION AND GOOD-CONTROL / NOT GOOD-CONTROL;    *
      *   3 THE LATEST RESERVE COMPUTATION ON OR BEFORE THE BUSINESS   *
      *     DATE (CUS.RESERVE KSDS, CUSB4100, CUS-BR-020/021).         *
      * READ : CUSLOCN, CUSRSRV (KSDS, SEQUENTIAL)                     *
      * OUT  : RPTOUT -> WCL.CUS.JCUSRTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: CUS-BR-003, CUS-BR-010, CUS-BR-020/021 (REPORTED)       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT LOC-FILE     ASSIGN TO CUSLOCN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LCF-KEY FILE STATUS IS WS-FS-LC.
           SELECT RSV-FILE     ASSIGN TO CUSRSRV
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS RSF-KEY FILE STATUS IS WS-FS-RS.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  LOC-FILE.
       01  LCF-REC.
           05  LCF-KEY                  PIC X(26).
           05  FILLER                   PIC X(94).
       FD  RSV-FILE.
       01  RSF-REC.
           05  RSF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY CUSCLOCN.
       COPY CUSCRSRV.
       01  WS-FS-LC                     PIC X(2).
       01  WS-FS-RS                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-GOOD                      PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-HAVE-RSV                  PIC X(1) VALUE 'N'.
       01  WS-LAST-RSV                  PIC X(200).
       01  WS-E-QTY                     PIC ---,---,--9.9999.
       01  WS-LOC-TAB.
           05  WS-LOC-N                 PIC S9(4) COMP VALUE 0.
           05  WS-LOC-ENT OCCURS 20 TIMES.
               10  WS-LT-CODE           PIC X(4).
               10  WS-LT-CNT            PIC 9(7).
               10  WS-LT-QTY            PIC S9(15)V9(4) COMP-3.
       01  WS-TOT.
           05  WS-HOLD-CNT              PIC 9(7) VALUE 0.
           05  WS-GOOD-CNT              PIC 9(7) VALUE 0.
           05  WS-BAD-CNT               PIC 9(7) VALUE 0.
           05  WS-GOOD-QTY              PIC S9(15)V9(4) COMP-3 VALUE 0.
           05  WS-BAD-QTY               PIC S9(15)V9(4) COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT LOC-FILE RSV-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-LC NOT = '00' OR WS-FS-RS NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CUSLOCN / CUSRSRV'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CUS' TO RP-APP
           MOVE 'DAILY CUSTODY LOCATION AND RESERVE REPORT'
             TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-HOLDINGS
           PERFORM 2000-BY-LOCATION
           PERFORM 3000-RESERVE
           PERFORM 8090-RPT-CLOSE
           MOVE WS-HOLD-CNT TO WS-CTL-COUNT
           CLOSE LOC-FILE RSV-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CUS-BR-003 / CUS-BR-010 GOOD-CONTROL LOCATIONS
       1000-HOLDINGS.
           MOVE 'LOCATION HOLDINGS (STOCK RECORD - LOCATION SIDE)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    SECURITY     LOC          QUANTITY R '
                  'GC REASON'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ LOC-FILE INTO CUS-LOCATION-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT WS-HOLD-CNT
                   PERFORM 1100-ONE-HOLDING
               END-IF
           END-PERFORM
           IF WS-HOLD-CNT = 0
               MOVE '   NONE - NO LOCATION HOLDINGS' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ONE-HOLDING.
           MOVE 'N' TO WS-GOOD
           IF CL-RESTRICTED NOT = 'Y'
               EVALUATE CL-LOCATION
                   WHEN 'DTC ' WHEN 'FED ' WHEN 'VLT ' WHEN 'SEG '
                   WHEN 'SEGR'
                       MOVE 'Y' TO WS-GOOD
               END-EVALUATE
           END-IF
           IF WS-GOOD = 'Y'
               ADD 1 TO WS-GOOD-CNT
               ADD CL-QTY TO WS-GOOD-QTY
           ELSE
               ADD 1 TO WS-BAD-CNT
               ADD CL-QTY TO WS-BAD-QTY
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-LOC-N
                      OR WS-LT-CODE(WS-I) = CL-LOCATION
               CONTINUE
           END-PERFORM
           IF WS-I > WS-LOC-N AND WS-LOC-N < 20
               ADD 1 TO WS-LOC-N
               MOVE WS-LOC-N TO WS-I
               MOVE CL-LOCATION TO WS-LT-CODE(WS-I)
               MOVE 0 TO WS-LT-CNT(WS-I) WS-LT-QTY(WS-I)
           END-IF
           IF WS-I NOT > WS-LOC-N
               ADD 1 TO WS-LT-CNT(WS-I)
               ADD CL-QTY TO WS-LT-QTY(WS-I)
           END-IF
           MOVE CL-QTY TO WS-E-QTY
           STRING CL-ACCOUNT-NO ' ' CL-SECURITY-ID ' ' CL-LOCATION
                  ' ' WS-E-QTY ' ' CL-RESTRICTED ' ' WS-GOOD '  '
                  CL-REASON
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       2000-BY-LOCATION.
           MOVE 'TOTALS BY LOCATION' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'LOC  HOLDINGS          QUANTITY'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LOC-N
               MOVE WS-LT-CNT(WS-I) TO RP-E-CNT
               MOVE WS-LT-QTY(WS-I) TO RP-E-QTY
               STRING WS-LT-CODE(WS-I) ' ' RP-E-CNT ' ' RP-E-QTY
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE WS-GOOD-CNT TO RP-E-CNT
           MOVE WS-GOOD-QTY TO RP-E-QTY
           STRING 'GOOD CONTROL      ' RP-E-CNT ' ' RP-E-QTY
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-BAD-CNT TO RP-E-CNT
           MOVE WS-BAD-QTY TO RP-E-QTY
           STRING 'NOT GOOD CONTROL  ' RP-E-CNT ' ' RP-E-QTY
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE CUS-BR-020 / CUS-BR-021 LATEST WEEKLY COMPUTATION
       3000-RESERVE.
           MOVE 'LATEST CUSTOMER RESERVE COMPUTATION (15C3-3)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ RSV-FILE INTO CUS-RESERVE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   IF RS-CALC-DATE > RX-BUS-DATE
                       MOVE 'Y' TO WS-IN-EOF
                   ELSE
                       MOVE CUS-RESERVE-REC TO WS-LAST-RSV
                       MOVE 'Y' TO WS-HAVE-RSV
                   END-IF
               END-IF
           END-PERFORM
           IF WS-HAVE-RSV NOT = 'Y'
               MOVE '   NONE - NO RESERVE COMPUTATION ON FILE'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
               EXIT PARAGRAPH
           END-IF
           MOVE WS-LAST-RSV TO CUS-RESERVE-REC
           STRING 'CALC DATE ' RS-CALC-DATE '  RUN ' RS-RUN-ID
                  '  ACCOUNTS ' RS-ACCT-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RS-FREE-CREDITS TO RP-E-AMT
           STRING '  FREE CREDITS            ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RS-SHORT-CREDITS TO RP-E-AMT
           STRING '  SHORT-SALE PROCEEDS     ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RS-INTRANSIT-CREDITS TO RP-E-AMT
           STRING '  IN-TRANSIT CREDITS      ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RS-TOTAL-CREDITS TO RP-E-AMT
           STRING '  TOTAL CREDITS           ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RS-MARGIN-DEBITS TO RP-E-AMT
           MOVE RS-NET-DEBITS TO RP-E-AMT2
           STRING '  MARGIN DEBITS           ' RP-E-AMT
                  '  X 0.97 ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RS-REQUIREMENT TO RP-E-AMT
           STRING '  REQUIREMENT             ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RS-ON-DEPOSIT TO RP-E-AMT
           STRING '  ON DEPOSIT (SRBA)       ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RS-SWEEP-EXCLUDED TO RP-E-AMT
           MOVE RS-HOUSE-EXCLUDED TO RP-E-AMT2
           STRING '  EXCLUDED SWEEP / HOUSE  ' RP-E-AMT ' '
                  RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
