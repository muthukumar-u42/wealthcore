      *================================================================*
      * RSKR8200 - DAILY MARGIN DECISION REPORT                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRSKRDEC STEP RD020 (DAILY 22:58 ET).                      *
      *   1 HOUSE REQUIREMENT DECISIONS (RSK-BR-001/002/003/040):      *
      *     EVERY POSITION WHOSE REQUIREMENT IS ABOVE THE BASE LONG    *
      *     EQUITY RATE, WITH THE BINDING RULE AND ITS REASON;         *
      *   2 MARGIN DECISIONS (RSK-BR-004/021): EVERY MARGIN ACCOUNT    *
      *     NOT IN GOOD STANDING - HOUSE CALL (DEPOSIT OR SECURITIES   *
      *     TO SELL), LIQUIDATION ALLOWED, UNSECURED DEBIT, NOT VALUED;*
      *   2B UNMET MARGIN CALLS WITH AGE AND LIQUIDATION STATUS;       *
      *   3 EVERY RSK REJECT / EXCEPTION OF THE DAY (8500);            *
      *   4 SUMMARY.                                                   *
      * IN   : RSKAMGN, RSKPREQ, RSKCALL (KSDS), DECIN (SORTED REJECTS)*
      * OUT  : RPTOUT -> WCL.RSK.JRSKRDEC.DECRPT(+1) (133, ASA)        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RSKR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MG-FILE      ASSIGN TO RSKAMGN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS MGF-KEY FILE STATUS IS WS-FS-MG.
           SELECT PQ-FILE      ASSIGN TO RSKPREQ
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PQF-KEY FILE STATUS IS WS-FS-PQ.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT CALL-FILE    ASSIGN TO RSKCALL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS MCF-KEY FILE STATUS IS WS-FS-MC.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MG-FILE.
       01  MGF-REC.
           05  MGF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  PQ-FILE.
       01  PQF-REC.
           05  PQF-KEY                  PIC X(31).
           05  FILLER                   PIC X(169).
       FD  DECIN-FILE RECORDING MODE F.
       01  DECIN-REC                    PIC X(400).
       FD  CALL-FILE.
       01  MCF-REC.
           05  MCF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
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
       COPY RSKCAMGN.
       COPY RSKCPREQ.
       COPY RSKCCALL.
       01  WS-FS-MG                     PIC X(2).
       01  WS-FS-MC                     PIC X(2).
       01  WS-E-OA                      PIC --,---,--9.99.
       01  WS-E-OP                      PIC --,---,--9.99.
       01  WS-E-SA                      PIC --,---,--9.99.
       01  WS-CALL-CNT                  PIC 9(7) VALUE 0.
       01  WS-CALL-AMT                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-LIQ-CNT                   PIC 9(7) VALUE 0.
       01  WS-FS-PQ                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-WHY                       PIC X(42).
       01  WS-E-MV                      PIC --,---,--9.99.
       01  WS-E-EQ                      PIC --,---,--9.99.
       01  WS-E-HS                      PIC --,---,--9.99.
       01  WS-E-EX                      PIC --,---,--9.99.
       01  WS-E-DF                      PIC --,---,--9.99.
       01  WS-E-SL                      PIC --,---,--9.99.
       01  WS-E-EQP                     PIC ----9.99.
       01  WS-E-P1                      PIC ZZ9.99.
       01  WS-E-P2                      PIC ZZ9.99.
       01  WS-E-P3                      PIC ZZ9.99.
       01  WS-TOT.
           05  WS-HOUSE-CNT             PIC 9(7) VALUE 0.
           05  WS-NONMRG                PIC 9(7) VALUE 0.
           05  WS-CONC                  PIC 9(7) VALUE 0.
           05  WS-LEVETF                PIC 9(7) VALUE 0.
           05  WS-OVERRIDE              PIC 9(7) VALUE 0.
           05  WS-NOT-OK                PIC 9(7) VALUE 0.
           05  WS-CALLS                 PIC 9(7) VALUE 0.
           05  WS-LIQD                  PIC 9(7) VALUE 0.
           05  WS-UNSC                  PIC 9(7) VALUE 0.
           05  WS-NOVL                  PIC 9(7) VALUE 0.
           05  WS-T-DEFIC               PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RSKR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT MG-FILE PQ-FILE CALL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MG NOT = '00' OR WS-FS-PQ NOT = '00'
              OR WS-FS-MC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RSKAMGN / RSKPREQ / RSKCALL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'RSK' TO RP-APP
           MOVE 'DAILY MARGIN DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-HOUSE
           PERFORM 2000-MARGIN
           PERFORM 2500-CALLS
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE MG-FILE PQ-FILE CALL-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE RSK-BR-001/002/003/040 REQUIREMENTS ABOVE THE BASE RATE
       1000-HOUSE.
           MOVE 'HOUSE REQUIREMENT DECISIONS (RSK-BR-001/002/003/040)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    SECURITY     S  MARKET VALUE  CONC% FIN'
                  'RA%  APPL%          HOUSE REQ RULE     REASON'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PQ-FILE INTO RSK-POSREQ-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND PQ-DATE = RX-BUS-DATE
                  AND PQ-REASON NOT = 'BASE'
                   ADD 1 TO WS-READ-CNT WS-HOUSE-CNT
                   PERFORM 1100-WHY
                   MOVE PQ-MV TO WS-E-MV
                   MOVE PQ-CONC-PCT TO WS-E-P1
                   MOVE PQ-MAINT-PCT TO WS-E-P2
                   MOVE PQ-APPLIED-PCT TO WS-E-P3
                   MOVE PQ-HOUSE-REQ TO WS-E-HS
                   STRING PQ-ACCOUNT-NO ' ' PQ-SECURITY-ID ' '
                          PQ-SIDE ' ' WS-E-MV ' ' WS-E-P1 ' '
                          WS-E-P2 ' ' WS-E-P3 '      ' WS-E-HS ' '
                          PQ-REASON ' ' WS-WHY
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-HOUSE-CNT = 0
               MOVE '   NONE - EVERY POSITION AT THE BASE RATE'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-WHY.
           EVALUATE PQ-REASON
               WHEN 'NONMRG'
                   ADD 1 TO WS-NONMRG
                   MOVE 'NOT MARGINABLE (FLAG, UNDER 5.00, HALTED)'
                     TO WS-WHY
               WHEN 'LEVETF'
                   ADD 1 TO WS-LEVETF
                   MOVE 'LEVERAGED ETF - 25% X LEVERAGE FACTOR'
                     TO WS-WHY
               WHEN 'CONC30'
                   ADD 1 TO WS-CONC
                   MOVE 'OVER 30% OF ACCOUNT LONG MV - HOUSE 40%'
                     TO WS-WHY
               WHEN 'CONC50'
                   ADD 1 TO WS-CONC
                   MOVE 'OVER 50% OF ACCOUNT LONG MV - HOUSE 50%'
                     TO WS-WHY
               WHEN 'IGBOND'
                   MOVE 'INVESTMENT-GRADE BOND - 10% OF MV'
                     TO WS-WHY
               WHEN 'HYBOND'
                   MOVE 'HIGH-YIELD BOND - 20% OF MV' TO WS-WHY
               WHEN 'SHORT'
                   MOVE 'SHORT - MAX(5.00 PER SHARE, 30% OF MV)'
                     TO WS-WHY
               WHEN 'SHORTLO'
                   MOVE 'SHORT UNDER 5.00 - MAX(2.50 / SHARE, 100%)'
                     TO WS-WHY
               WHEN OTHER
                   ADD 1 TO WS-OVERRIDE
                   MOVE 'RISK MANAGER OVERRIDE (RSK SECREQ)' TO WS-WHY
           END-EVALUATE.
      *> RULE RSK-BR-004 / 021 ACCOUNTS NOT IN GOOD STANDING
       2000-MARGIN.
           MOVE 'MARGIN DECISIONS (RSK-BR-004/021)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    ST         EQUITY     HOUSE REQ        '
                  'EXCESS    DEFICIENCY  SELL TO MEET     EQ % DECISI'
                  'ON'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ MG-FILE INTO RSK-ACCTMGN-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND MG-DATE = RX-BUS-DATE
                  AND NOT MG-OK
                   ADD 1 TO WS-READ-CNT WS-NOT-OK
                   ADD MG-DEFICIENCY TO WS-T-DEFIC
                   EVALUATE TRUE
                       WHEN MG-CALL
                           ADD 1 TO WS-CALLS
                           MOVE 'HOUSE CALL - DEPOSIT OR SELL, DUE T+2'
                             TO WS-WHY
                       WHEN MG-LIQD
                           ADD 1 TO WS-LIQD
                           MOVE 'EQUITY < 25% OF MV - MAY LIQUIDATE'
                             TO WS-WHY
                       WHEN MG-UNSC
                           ADD 1 TO WS-UNSC
                           MOVE 'UNSECURED DEBIT - COLLECT CASH'
                             TO WS-WHY
                       WHEN OTHER
                           ADD 1 TO WS-NOVL
                           MOVE 'NOT VALUED TODAY - NOT CALCULATED'
                             TO WS-WHY
                   END-EVALUATE
                   MOVE MG-EQUITY TO WS-E-EQ
                   MOVE MG-HOUSE-REQ TO WS-E-HS
                   MOVE MG-EXCESS TO WS-E-EX
                   MOVE MG-DEFICIENCY TO WS-E-DF
                   MOVE MG-SELL-AMT TO WS-E-SL
                   MOVE MG-EQUITY-PCT TO WS-E-EQP
                   STRING MG-ACCOUNT-NO ' ' MG-STATUS ' ' WS-E-EQ ' '
                          WS-E-HS ' ' WS-E-EX ' ' WS-E-DF ' ' WS-E-SL
                          ' ' WS-E-EQP ' ' WS-WHY
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-NOT-OK = 0
               MOVE '   NONE - EVERY MARGIN ACCOUNT IN GOOD STANDING'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE RSK-BR-021 / 023 UNMET CALLS, AGE, LIQUIDATION
       2500-CALLS.
           MOVE 'UNMET MARGIN CALLS AND AGING (RSK-BR-021/023)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    ISSUED   SQ ST    OPEN AMOUNT  SELL TO '
                  'MEET DUE      AGE L DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ CALL-FILE INTO RSK-CALL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND MC-UNMET
                  AND MC-ISSUE-DATE NOT > RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT WS-CALL-CNT
                   ADD MC-OPEN-AMT TO WS-CALL-AMT
                   IF MC-LIQ
                       ADD 1 TO WS-LIQ-CNT
                       MOVE 'PAST DUE - LIQUIDATE (RSK-BR-023)'
                         TO WS-WHY
                   ELSE
                       MOVE 'OPEN - DEPOSIT OR SELL BY DUE DATE'
                         TO WS-WHY
                   END-IF
                   MOVE MC-OPEN-AMT TO WS-E-OP
                   MOVE MC-SELL-AMT TO WS-E-SA
                   STRING MC-ACCOUNT-NO ' ' MC-ISSUE-DATE ' ' MC-SEQ
                          ' ' MC-STATUS ' ' WS-E-OP ' ' WS-E-SA ' '
                          MC-DUE-DATE ' ' MC-AGE-DAYS ' '
                          MC-LIQ-ALLOWED ' ' WS-WHY
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-CALL-CNT = 0
               MOVE '   NONE - NO UNMET MARGIN CALL' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3000-SUMMARY.
           MOVE 'SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-HOUSE-CNT TO RP-E-CNT
           STRING 'POSITIONS ABOVE BASE RATE    ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-NONMRG TO RP-E-CNT
           STRING '  NOT MARGINABLE             ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CONC TO RP-E-CNT
           STRING '  CONCENTRATION ADD-ON       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-LEVETF TO RP-E-CNT
           STRING '  LEVERAGED ETF              ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-OVERRIDE TO RP-E-CNT
           STRING '  RISK MANAGER OVERRIDE      ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-NOT-OK TO RP-E-CNT
           STRING 'ACCOUNTS NOT IN GOOD STANDING' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CALLS TO RP-E-CNT
           STRING '  HOUSE CALL                 ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-LIQD TO RP-E-CNT
           STRING '  LIQUIDATION ALLOWED        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-UNSC TO RP-E-CNT
           STRING '  UNSECURED DEBIT            ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-NOVL TO RP-E-CNT
           STRING '  NOT VALUED                 ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-DEFIC TO RP-E-AMT
           STRING 'TOTAL DEFICIENCY    ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CALL-CNT TO RP-E-CNT
           MOVE WS-CALL-AMT TO RP-E-AMT
           STRING 'UNMET MARGIN CALLS           ' RP-E-CNT
                  ' OPEN AMOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-LIQ-CNT TO RP-E-CNT
           STRING '  PAST DUE - LIQUIDATE       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'RSK REJECTS / EXCEPTIONS     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-HOUSE-CNT + WS-NOT-OK
                                + RJ-TODAY-CNT
           MOVE WS-T-DEFIC TO WS-CTL-AMOUNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
