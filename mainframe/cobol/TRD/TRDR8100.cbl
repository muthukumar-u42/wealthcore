      *================================================================*
      * TRDR8100 - DAILY TRADE TRANSACTION REPORT (TRADE BLOTTER)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDRTRN STEP TT010 (DAILY 22:18 ET).                      *
      * EVERY TRADE WITH TRADE DATE = BUSINESS DATE ON TRDMAST, PLUS   *
      * THE CANCEL RECORDS (REVERSAL IND C) BOOKED TODAY, SHOWN        *
      * NEGATED: FILLED QUANTITY, AVERAGE PRICE, PRINCIPAL,            *
      * ACCRUED INTEREST, COMMISSION, SEC + TAF + HANDLING FEES, NET   *
      * AMOUNT AND END-OF-DAY STAGE / STATUS; CONFIRMS ISSUED.         *
      * TOTALS BY SIDE AND ASSET CLASS (COUNTS = TRADES, AMOUNTS NET   *
      * OF CANCELS), AND THE DAY'S                                     *
      * PRINCIPAL, COMMISSION, FEES AND NET (CANCELS NETTED).          *
      * READ : TRDMAST (KSDS, SEQUENTIAL)                              *
      * OUT  : RPTOUT -> WCL.TRD.JTRDRTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: TRD-BR-010..037 (REPORTED), CTR-BR-020, WC-NFR-004      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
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
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-SEL                       PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-SGN                       PIC S9 VALUE 1.
       01  WS-FEES                      PIC S9(9)V99 COMP-3.
       01  WS-E-QTY                     PIC Z,ZZZ,ZZ9.99.
       01  WS-E-AVG                     PIC ZZ,ZZ9.9999.
       01  WS-E-PRIN                    PIC ---,---,--9.99.
       01  WS-E-COMM                    PIC --,--9.99.
       01  WS-E-FEES                    PIC -,--9.99.
       01  WS-E-NET                     PIC ---,---,--9.99.
       01  WS-SIDE-X                    PIC 9.
      *> 1 BUY  2 SELL  (COUNT, PRINCIPAL, NET)
       01  WS-SIDE-TOT.
           05  WS-SD OCCURS 2.
               10  WS-SD-CNT            PIC 9(7) VALUE 0.
               10  WS-SD-PRIN           PIC S9(15)V99 COMP-3 VALUE 0.
               10  WS-SD-NET            PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-DAY.
           05  WS-TRD-CNT               PIC 9(7) VALUE 0.
           05  WS-CXL-CNT               PIC 9(7) VALUE 0.
           05  WS-CONF-CNT              PIC 9(7) VALUE 0.
           05  WS-T-PRIN                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-AI                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-COMM                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-FEES                PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-CL.
           05  WS-CL-N                  PIC S9(4) COMP VALUE 0.
           05  WS-CL-E OCCURS 10.
               10  WS-CL-CODE           PIC X(2).
               10  WS-CL-CNT            PIC 9(7).
               10  WS-CL-PRIN           PIC S9(15)V99 COMP-3.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'TRD' TO RP-APP
           MOVE 'DAILY TRADE TRANSACTION REPORT (BLOTTER)' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-TRADES
           PERFORM 2000-TOTALS
           PERFORM 8090-RPT-CLOSE
           COMPUTE WS-CTL-COUNT = WS-TRD-CNT + WS-CXL-CNT
           MOVE WS-T-PRIN TO WS-CTL-AMOUNT
           CLOSE TRDMAST-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-TRADES.
           MOVE 'TRADES DATED TODAY + CANCELS BOOKED TODAY (TRDMAST)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TRADE ID             ACCOUNT    SD SYMBOL   '
                  '  QTY FILLED   AVG PRICE      PRINCIPAL'
                  '      COMM     FEES            NET STAGE/ST'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND TR-FILLED-QTY NOT = 0
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1050-SELECT
                   IF WS-SEL = 'Y'
                       PERFORM 1100-TRADE-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-TRD-CNT + WS-CXL-CNT = 0
               MOVE '   NONE - NO TRADES TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> AN ORIGINAL IS ON THE BLOTTER OF ITS TRADE DATE; A CANCEL
      *> RECORD (IT KEEPS THE ORIGINAL'S TRADE DATE) ON THE DAY IT WAS
      *> BOOKED - TRDB6100 SETS ITS TR-BUS-DATE TO THAT DATE
       1050-SELECT.
           MOVE 'N' TO WS-SEL
           IF TR-REVERSAL-IND = 'C'
               IF TR-BUS-DATE = RX-BUS-DATE
                   MOVE 'Y' TO WS-SEL
               END-IF
           ELSE
               IF TR-TRADE-DATE = RX-BUS-DATE
                   MOVE 'Y' TO WS-SEL
               END-IF
           END-IF.
      *> A CANCEL RECORD (CTR-BR-020) MIRRORS THE ORIGINAL: NEGATE IT
       1100-TRADE-LINE.
           IF TR-REVERSAL-IND = 'C'
               MOVE -1 TO WS-SGN
               ADD 1 TO WS-CXL-CNT
           ELSE
               MOVE 1 TO WS-SGN
               ADD 1 TO WS-TRD-CNT
           END-IF
           COMPUTE WS-FEES = TR-SEC-FEE + TR-TAF-FEE + TR-OTHER-FEE
           MOVE TR-FILLED-QTY TO WS-E-QTY
           MOVE TR-AVG-PRICE  TO WS-E-AVG
           COMPUTE WS-E-PRIN = TR-PRINCIPAL * WS-SGN
           COMPUTE WS-E-COMM = TR-COMMISSION * WS-SGN
           COMPUTE WS-E-FEES = WS-FEES * WS-SGN
           COMPUTE WS-E-NET  = TR-NET-AMOUNT * WS-SGN
           STRING TR-TRADE-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE ' '
                  TR-SYMBOL(1:8) ' ' WS-E-QTY ' ' WS-E-AVG ' '
                  WS-E-PRIN ' ' WS-E-COMM ' ' WS-E-FEES ' ' WS-E-NET
                  ' ' TR-CURR-STAGE '/' TR-CURR-STATUS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF TR-CONFIRM-NO NOT = SPACES
               ADD 1 TO WS-CONF-CNT
           END-IF
           IF TR-REVERSAL-IND = 'C'
               STRING '   CANCEL OF ' TR-ORIG-TRADE-ID
                      ' TRADE DATE ' TR-TRADE-DATE
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           IF TR-SIDE(1:1) = 'B'
               MOVE 1 TO WS-SIDE-X
           ELSE
               MOVE 2 TO WS-SIDE-X
           END-IF
           IF TR-REVERSAL-IND NOT = 'C'
               ADD 1 TO WS-SD-CNT(WS-SIDE-X)
           END-IF
           COMPUTE WS-SD-PRIN(WS-SIDE-X) = WS-SD-PRIN(WS-SIDE-X)
                 + TR-PRINCIPAL * WS-SGN
           COMPUTE WS-SD-NET(WS-SIDE-X) = WS-SD-NET(WS-SIDE-X)
                 + TR-NET-AMOUNT * WS-SGN
           COMPUTE WS-T-PRIN = WS-T-PRIN + TR-PRINCIPAL * WS-SGN
           COMPUTE WS-T-AI   = WS-T-AI + TR-ACCRUED-INT * WS-SGN
           COMPUTE WS-T-COMM = WS-T-COMM + TR-COMMISSION * WS-SGN
           COMPUTE WS-T-FEES = WS-T-FEES + WS-FEES * WS-SGN
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-CL-N
                      OR WS-CL-CODE(WS-I) = TR-ASSET-CLASS
               CONTINUE
           END-PERFORM
           IF WS-I > WS-CL-N AND WS-CL-N < 10
               ADD 1 TO WS-CL-N
               MOVE TR-ASSET-CLASS TO WS-CL-CODE(WS-I)
               MOVE 0 TO WS-CL-CNT(WS-I) WS-CL-PRIN(WS-I)
           END-IF
           IF WS-I <= WS-CL-N
               IF TR-REVERSAL-IND NOT = 'C'
                   ADD 1 TO WS-CL-CNT(WS-I)
               END-IF
               COMPUTE WS-CL-PRIN(WS-I) = WS-CL-PRIN(WS-I)
                     + TR-PRINCIPAL * WS-SGN
           END-IF.
       2000-TOTALS.
           MOVE 'TOTALS (CANCELS NETTED)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-TRD-CNT TO RP-E-CNT
           STRING 'TRADES BOOKED           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CXL-CNT TO RP-E-CNT
           STRING 'CANCEL RECORDS          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CONF-CNT TO RP-E-CNT
           STRING 'CONFIRMS ISSUED         ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM VARYING WS-SIDE-X FROM 1 BY 1 UNTIL WS-SIDE-X > 2
               MOVE WS-SD-CNT(WS-SIDE-X)  TO RP-E-CNT
               MOVE WS-SD-PRIN(WS-SIDE-X) TO RP-E-AMT
               MOVE WS-SD-NET(WS-SIDE-X)  TO RP-E-AMT2
               IF WS-SIDE-X = 1
                   STRING '  BUYS                  ' RP-E-CNT
                          ' PRINCIPAL ' RP-E-AMT ' NET ' RP-E-AMT2
                          DELIMITED BY SIZE INTO RP-TEXT
               ELSE
                   STRING '  SELLS                 ' RP-E-CNT
                          ' PRINCIPAL ' RP-E-AMT ' NET ' RP-E-AMT2
                          DELIMITED BY SIZE INTO RP-TEXT
               END-IF
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CL-N
               MOVE WS-CL-CNT(WS-I)  TO RP-E-CNT
               MOVE WS-CL-PRIN(WS-I) TO RP-E-AMT
               STRING '  ASSET CLASS ' WS-CL-CODE(WS-I) '        '
                      RP-E-CNT ' PRINCIPAL ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE WS-T-PRIN TO RP-E-AMT
           STRING 'PRINCIPAL               ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-AI TO RP-E-AMT
           STRING 'ACCRUED INTEREST        ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-COMM TO RP-E-AMT
           STRING 'COMMISSION              ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-FEES TO RP-E-AMT
           STRING 'SEC + TAF + HANDLING    ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
