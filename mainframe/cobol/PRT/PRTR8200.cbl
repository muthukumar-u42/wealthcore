      *================================================================*
      * PRTR8200 - DAILY PORTFOLIO DECISION REPORT                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPRTRDEC STEP RD020 (DAILY 22:56 ET).                      *
      *   1 PRICE DECISIONS (PRT-BR-002): POSITIONS VALUED AT A HELD   *
      *     PRIOR PRICE, UNDER FAIR-VALUE REVIEW OR NOT VALUED;        *
      *   2 PERFORMANCE DECISIONS (PRT-BR-010/013): INCEPTION, NO      *
      *     POSITIVE BASE, LARGE EXTERNAL FLOWS;                       *
      *   3 DRIFT DECISIONS (PRT-BR-020/021/030): PER MODELLED ACCOUNT *
      *     THE DECISION AND, PER BUCKET, ACTUAL VS TARGET WEIGHT,     *
      *     DRIFT, RELATIVE DRIFT, BAND AND THE TARGET TRADE;          *
      *   4 EVERY PRT REJECT / EXCEPTION OF THE DAY (8500);            *
      *   5 SUMMARY.                                                   *
      * IN   : PRTVALD, PRTAVAL, PRTDRFT (KSDS), DECIN (SORTED REJECTS)*
      * OUT  : RPTOUT -> WCL.PRT.JPRTRDEC.DECRPT(+1) (133, ASA)        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. PRTR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT VAL-FILE     ASSIGN TO PRTVALD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS VDF-KEY FILE STATUS IS WS-FS-VD.
           SELECT AVAL-FILE    ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT DRFT-FILE    ASSIGN TO PRTDRFT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS DRF-KEY FILE STATUS IS WS-FS-DR.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  VAL-FILE.
       01  VDF-REC.
           05  VDF-KEY                  PIC X(30).
           05  FILLER                   PIC X(170).
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  DRFT-FILE.
       01  DRF-REC.
           05  DRF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  DECIN-FILE RECORDING MODE F.
       01  DECIN-REC                    PIC X(400).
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
       COPY PRTCVALD.
       COPY PRTCAVAL.
       COPY PRTCDRFT.
       01  WS-FS-VD                     PIC X(2).
       01  WS-FS-AV                     PIC X(2).
       01  WS-FS-DR                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  BX                           PIC 9(1) COMP.
       01  WS-WHY                       PIC X(48).
       01  WS-FLOW                      PIC S9(13)V99 COMP-3.
       01  WS-PCT                       PIC S9(5)V9(4) COMP-3.
       01  WS-E-PRC                     PIC ---,--9.999999.
       01  WS-E-MV                      PIC ---,---,--9.99.
       01  WS-E-BMV                     PIC ----,---,--9.99.
       01  WS-E-FLW                     PIC ---,---,--9.99.
       01  WS-E-EMV                     PIC ----,---,--9.99.
       01  WS-E-ACT                     PIC ---9.9999.
       01  WS-E-TGT                     PIC ---9.99.
       01  WS-E-DRF                     PIC ---9.9999.
       01  WS-E-REL                     PIC ----9.99.
       01  WS-E-BND                     PIC ZZ9.99.
       01  WS-E-BRL                     PIC ZZ9.99.
       01  WS-E-TRD                     PIC ----,---,--9.99.
       01  WS-E-STALE                   PIC ZZ9.
       01  WS-TOT.
           05  WS-HELD                  PIC 9(7) VALUE 0.
           05  WS-FVREV                 PIC 9(7) VALUE 0.
           05  WS-NOPRC                 PIC 9(7) VALUE 0.
           05  WS-INCP                  PIC 9(7) VALUE 0.
           05  WS-ZERO                  PIC 9(7) VALUE 0.
           05  WS-LARGE                 PIC 9(7) VALUE 0.
           05  WS-MODELLED              PIC 9(7) VALUE 0.
           05  WS-INBAND                PIC 9(7) VALUE 0.
           05  WS-QUEUED                PIC 9(7) VALUE 0.
           05  WS-DEFER                 PIC 9(7) VALUE 0.
           05  WS-BELOW                 PIC 9(7) VALUE 0.
           05  WS-NOVAL                 PIC 9(7) VALUE 0.
           05  WS-PERF-CNT              PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'PRTR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT VAL-FILE AVAL-FILE DRFT-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-VD NOT = '00' OR WS-FS-AV NOT = '00'
              OR WS-FS-DR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PRTVALD / PRTAVAL / PRTDRFT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'PRT' TO RP-APP
           MOVE 'DAILY PORTFOLIO DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-PRICES
           PERFORM 2000-PERFORMANCE
           PERFORM 3000-DRIFT
           PERFORM 8500-REJ-SECTION
           PERFORM 4000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE VAL-FILE AVAL-FILE DRFT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE PRT-BR-002 HELD PRICE / FAIR-VALUE REVIEW / NO PRICE
       1000-PRICES.
           MOVE 'PRICE DECISIONS (PRT-BR-002)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    SECURITY     FLAG              PRICE '
                  'PRICE DT STALE   MARKET VALUE DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ VAL-FILE INTO PRT-VALDLY-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND VD-VAL-DATE = RX-BUS-DATE
                  AND NOT VD-PRICE-OK
                   ADD 1 TO WS-READ-CNT
                   EVALUATE TRUE
                       WHEN VD-PRICE-HELD
                           ADD 1 TO WS-HELD
                           MOVE 'PRIOR APPROVED PRICE HELD - REF REVIEW'
                             TO WS-WHY
                       WHEN VD-FV-REVIEW
                           ADD 1 TO WS-FVREV
                           MOVE 'STALE PRICE - FAIR VALUE COMMITTEE'
                             TO WS-WHY
                       WHEN OTHER
                           ADD 1 TO WS-NOPRC
                           MOVE 'NOT VALUED - NO USABLE PRICE'
                             TO WS-WHY
                   END-EVALUATE
                   MOVE VD-PRICE TO WS-E-PRC
                   MOVE VD-STALE-DAYS TO WS-E-STALE
                   MOVE VD-MV-TD TO WS-E-MV
                   STRING VD-ACCOUNT-NO ' ' VD-SECURITY-ID ' '
                          VD-PRICE-FLAG ' ' WS-E-PRC ' '
                          VD-PRICE-DATE ' ' WS-E-STALE ' ' WS-E-MV
                          ' ' WS-WHY
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-HELD + WS-FVREV + WS-NOPRC = 0
               MOVE '   NONE - EVERY POSITION AT A CURRENT PRICE'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE PRT-BR-010 / 013 RETURN NOT COMPUTABLE, LARGE FLOWS
       2000-PERFORMANCE.
           MOVE 'PERFORMANCE DECISIONS (PRT-BR-010/013)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    ST              BMV  EXTERNAL FLOW   '
                  '            EMV DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ AVAL-FILE INTO PRT-ACCTVAL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND AV-VAL-DATE = RX-BUS-DATE
                  AND (AV-PERF-INCP OR AV-PERF-ZERO
                       OR AV-LARGE-FLOW = 'Y')
                   ADD 1 TO WS-READ-CNT WS-PERF-CNT
                   COMPUTE WS-FLOW = AV-FLOW-IN + AV-FLOW-OUT
                   EVALUATE TRUE
                       WHEN AV-PERF-INCP
                           ADD 1 TO WS-INCP
                           MOVE 'INCEPTION - PERIODS START TODAY'
                             TO WS-WHY
                       WHEN AV-PERF-ZERO
                           ADD 1 TO WS-ZERO
                           MOVE 'NO POSITIVE BASE - NO RETURN'
                             TO WS-WHY
                       WHEN OTHER
                           ADD 1 TO WS-LARGE
                           MOVE SPACES TO WS-WHY
                           IF AV-BMV > 0
                               COMPUTE WS-PCT ROUNDED =
                                   WS-FLOW * 100 / AV-BMV
                           ELSE
                               MOVE 999.9999 TO WS-PCT
                           END-IF
                           MOVE WS-PCT TO WS-E-DRF
                           STRING 'LARGE FLOW ' WS-E-DRF
                                  '% OF BMV - REVALUED (TRUE TWR)'
                                  DELIMITED BY SIZE INTO WS-WHY
                   END-EVALUATE
                   MOVE AV-BMV TO WS-E-BMV
                   MOVE WS-FLOW TO WS-E-FLW
                   MOVE AV-ACCT-VALUE TO WS-E-EMV
                   STRING AV-ACCOUNT-NO ' ' AV-PERF-STATUS ' '
                          WS-E-BMV ' ' WS-E-FLW ' ' WS-E-EMV ' '
                          WS-WHY
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-PERF-CNT = 0
               MOVE '   NONE - EVERY RETURN CALCULATED, NO LARGE FLOW'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE PRT-BR-020 / 021 / 030 DRIFT, BANDS, QUEUE, TARGET TRADES
       3000-DRIFT.
           MOVE 'DRIFT DECISIONS (PRT-BR-020/021/030)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING '  BUCKET  ACTUAL %  TARGET %  DRIFT PTS  REL %   '
                  'BAND ABS/REL  OUT     TARGET TRADE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ DRFT-FILE INTO PRT-DRIFT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND DR-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   PERFORM 3100-ONE-ACCOUNT
               END-IF
           END-PERFORM
           IF WS-MODELLED = 0
               MOVE '   NONE - NO ACCOUNT ASSIGNED TO A MODEL'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3100-ONE-ACCOUNT.
           ADD 1 TO WS-MODELLED
           EVALUATE TRUE
               WHEN DR-IN-BAND
                   ADD 1 TO WS-INBAND
                   MOVE 'IN BAND - NO REBALANCE' TO WS-WHY
               WHEN DR-QUEUED
                   ADD 1 TO WS-QUEUED
                   MOVE 'OUT OF BAND - QUEUED FOR REBALANCE (ORD)'
                     TO WS-WHY
               WHEN DR-DEFERRED
                   ADD 1 TO WS-DEFER
                   MOVE 'OUT OF BAND - DEFERRED, CASH FLOW PENDING'
                     TO WS-WHY
               WHEN DR-BELOW-MIN
                   ADD 1 TO WS-BELOW
                   MOVE 'OUT OF BAND - BELOW MODEL MINIMUM VALUE'
                     TO WS-WHY
               WHEN OTHER
                   ADD 1 TO WS-NOVAL
                   MOVE 'NOT RUN - NO ACCOUNT VALUE TODAY' TO WS-WHY
           END-EVALUATE
           MOVE DR-ACCT-VALUE TO WS-E-EMV
           STRING DR-ACCOUNT-NO ' MODEL ' DR-MODEL-ID ' VALUE '
                  WS-E-EMV ' ' DR-DECISION ' ' WS-WHY
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF DR-NO-VALUE
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING BX FROM 1 BY 1 UNTIL BX > 3
               MOVE DR-ACT-PCT(BX) TO WS-E-ACT
               MOVE DR-TGT-PCT(BX) TO WS-E-TGT
               MOVE DR-DRIFT-PTS(BX) TO WS-E-DRF
               MOVE DR-REL-PCT(BX) TO WS-E-REL
               MOVE DR-BAND-ABS(BX) TO WS-E-BND
               MOVE DR-BAND-REL(BX) TO WS-E-BRL
               MOVE DR-TRADE-AMT(BX) TO WS-E-TRD
               STRING '  ' DR-BKT-ID(BX) '      ' WS-E-ACT ' '
                      WS-E-TGT '   ' WS-E-DRF ' ' WS-E-REL '   '
                      WS-E-BND ' /' WS-E-BRL '   ' DR-OUT-FLAG(BX)
                      '  ' WS-E-TRD
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM.
       4000-SUMMARY.
           MOVE 'SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           COMPUTE RP-E-CNT = WS-HELD + WS-FVREV + WS-NOPRC
           STRING 'PRICE DECISIONS              ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-HELD TO RP-E-CNT
           STRING '  PRIOR PRICE HELD           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-FVREV TO RP-E-CNT
           STRING '  FAIR VALUE REVIEW          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-NOPRC TO RP-E-CNT
           STRING '  NOT VALUED                 ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-INCP TO RP-E-CNT
           STRING 'PERFORMANCE INCEPTIONS       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-ZERO TO RP-E-CNT
           STRING 'RETURNS NOT CALCULATED       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-LARGE TO RP-E-CNT
           STRING 'LARGE EXTERNAL FLOWS         ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-MODELLED TO RP-E-CNT
           STRING 'MODELLED ACCOUNTS            ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-INBAND TO RP-E-CNT
           STRING '  IN BAND                    ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-QUEUED TO RP-E-CNT
           STRING '  QUEUED FOR REBALANCE       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-DEFER TO RP-E-CNT
           STRING '  DEFERRED (PENDING FLOW)    ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-BELOW TO RP-E-CNT
           STRING '  BELOW MODEL MINIMUM        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-NOVAL TO RP-E-CNT
           STRING '  NO ACCOUNT VALUE           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'PRT REJECTS / EXCEPTIONS     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-HELD + WS-FVREV + WS-NOPRC
                                + WS-PERF-CNT + WS-MODELLED
                                + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
