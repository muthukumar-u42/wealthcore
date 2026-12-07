      *================================================================*
      * TRDR8200 - DAILY TRADE DECISION REPORT                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDRDEC STEP TD020 (AFTER SORT WCSRDECN):                 *
      *   1 TRADE CANCELS APPROVED TODAY (MAKER-CHECKER, CTR-BR-020):  *
      *     EVERY ORIGINAL STAMPED TRD CX ON THE BUSINESS DATE, WITH   *
      *     ITS TRADE DATE, NET AMOUNT, STAGE IT HAD REACHED AND THE   *
      *     JOB THAT APPLIED THE CANCEL;                               *
      *   2 COMMISSION WAIVERS AND DISCOUNTS ON TODAY'S TRADES         *
      *     (TRD-BR-031: SCHEDULE WAIVER, WR ADVISORY WRAP, FEE WV/DS);*
      *   3 EVERY TRD REJECT / EXCEPTION OF THE DAY, INCLUDING THE     *
      *     SEVERITY-0 DECISIONS (TRD-BR-012 DAY-ORDER REMAINDER       *
      *     CANCELLED, ORD-BR-003 EXPIRY, TRD-BR-035 MARKUP REVIEW);   *
      *   4 DECISION SUMMARY.                                          *
      * IN : TRDMAST (KSDS), DECIN (SORTED TRD REJECTS)                *
      * OUT: RPTOUT -> WCL.TRD.JTRDRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : CTR-BR-020, TRD-BR-012, TRD-BR-031, TRD-BR-035,        *
      *         WC-NFR-004                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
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
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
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
       01  WS-FS-TM                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-CX-X                      PIC S9(4) COMP.
       01  WS-WAIVER                    PIC X(24).
       01  WS-E-QTY                     PIC Z,ZZZ,ZZ9.99.
       01  WS-E-NET                     PIC ---,---,--9.99.
       01  WS-E-COMM                    PIC --,--9.99.
       01  WS-E-DISC                    PIC --,--9.99.
       01  WS-CNT.
           05  WS-TRD-CNT               PIC 9(7) VALUE 0.
           05  WS-CX-CNT                PIC 9(7) VALUE 0.
           05  WS-CX-NET                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-W-SCH                 PIC 9(7) VALUE 0.
           05  WS-W-WR                  PIC 9(7) VALUE 0.
           05  WS-W-FEE                 PIC 9(7) VALUE 0.
           05  WS-W-DISC                PIC S9(13)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDR8200' TO WS-PGM-ID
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
           MOVE 'DAILY TRADE DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-CANCELS
           CLOSE TRDMAST-FILE
           OPEN INPUT TRDMAST-FILE
           PERFORM 2000-WAIVERS
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE TRDMAST-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CTR-BR-020 ORIGINAL STAMPED TRD CX ON THE BUSINESS DATE
       1000-CANCELS.
           MOVE 'TRADE CANCELS APPROVED TODAY (CTR-BR-020)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TRADE ID             ACCOUNT    SD SYMBOL   '
                  '  QTY FILLED  TRADE DT            NET'
                  ' REACHED  APPLIED BY'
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
                   PERFORM 1050-FIND-CX
                   IF WS-CX-X > 0 AND TR-REVERSAL-IND NOT = 'C'
                       PERFORM 1100-CANCEL-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-CX-CNT = 0
               MOVE '   NONE - NO TRADES CANCELLED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1050-FIND-CX.
           MOVE 0 TO WS-CX-X
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > 12 OR WS-CX-X > 0
               IF TR-AUD-STAGE(WS-I) = 'TRD'
                  AND TR-AUD-STATUS(WS-I) = 'CX'
                  AND TR-AUD-BUS-DATE(WS-I) = RX-BUS-DATE
                   MOVE WS-I TO WS-CX-X
               END-IF
           END-PERFORM.
      *> THE STAGE BEFORE THE CX STAMP IS HOW FAR THE TRADE HAD GOT
       1100-CANCEL-LINE.
           ADD 1 TO WS-CX-CNT
           ADD TR-NET-AMOUNT TO WS-CX-NET
           MOVE TR-FILLED-QTY TO WS-E-QTY
           MOVE TR-NET-AMOUNT TO WS-E-NET
           IF WS-CX-X > 1
               COMPUTE WS-I = WS-CX-X - 1
           ELSE
               MOVE 1 TO WS-I
           END-IF
           STRING TR-TRADE-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE ' '
                  TR-SYMBOL(1:8) ' ' WS-E-QTY '  ' TR-TRADE-DATE
                  ' ' WS-E-NET ' ' TR-AUD-STAGE(WS-I) '/'
                  TR-AUD-STATUS(WS-I) '   ' TR-AUD-JOB(WS-CX-X)
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE TRD-BR-031 COMMISSION SCHEDULE WAIVER / DISCOUNT
       2000-WAIVERS.
           MOVE 'COMMISSION WAIVERS AND DISCOUNTS ON TODAY''S TRADES'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TRADE ID             ACCOUNT    SD SYMBOL   '
                  ' SCHEDULE CD DECISION                     COMM'
                  '  DISCOUNT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND TR-TRADE-DATE = RX-BUS-DATE
                  AND TR-FILLED-QTY NOT = 0
                  AND TR-REVERSAL-IND NOT = 'C'
                   ADD 1 TO WS-TRD-CNT
                   IF TR-FEE-WAIVER-CD NOT = SPACES
                      OR TR-FEE-DISCOUNT-AMT NOT = 0
                       PERFORM 2100-WAIVER-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-W-SCH + WS-W-WR + WS-W-FEE = 0
               MOVE '   NONE - NO WAIVERS OR DISCOUNTS TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-WAIVER-LINE.
           EVALUATE TR-FEE-WAIVER-CD
               WHEN 'WR'
                   MOVE 'WAIVED - ADVISORY WRAP' TO WS-WAIVER
                   ADD 1 TO WS-W-WR
               WHEN 'WV'
                   MOVE 'WAIVED - FEE WAIVER' TO WS-WAIVER
                   ADD 1 TO WS-W-FEE
               WHEN 'DS'
                   MOVE 'DISCOUNTED - FEE WAIVER' TO WS-WAIVER
                   ADD 1 TO WS-W-FEE
               WHEN SPACES
                   MOVE 'DISCOUNTED' TO WS-WAIVER
                   ADD 1 TO WS-W-FEE
               WHEN OTHER
                   MOVE 'SCHEDULE WAIVER CODE' TO WS-WAIVER
                   ADD 1 TO WS-W-SCH
           END-EVALUATE
           ADD TR-FEE-DISCOUNT-AMT TO WS-W-DISC
           MOVE TR-COMMISSION TO WS-E-COMM
           MOVE TR-FEE-DISCOUNT-AMT TO WS-E-DISC
           STRING TR-TRADE-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE ' '
                  TR-SYMBOL(1:8) ' ' TR-FEE-SCHED-ID ' '
                  TR-FEE-WAIVER-CD ' ' WS-WAIVER ' ' WS-E-COMM ' '
                  WS-E-DISC
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-TRD-CNT TO RP-E-CNT
           STRING 'TRADES BOOKED TODAY              ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CX-CNT TO RP-E-CNT
           MOVE WS-CX-NET TO RP-E-AMT
           STRING 'TRADES CANCELLED TODAY           ' RP-E-CNT
                  ' NET ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-W-WR TO RP-E-CNT
           STRING '  COMMISSION WAIVED - ADVISORY   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-W-SCH TO RP-E-CNT
           STRING '  SCHEDULE WAIVER CODE           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-W-FEE TO RP-E-CNT
           MOVE WS-W-DISC TO RP-E-AMT
           STRING '  FEE WAIVER / DISCOUNT          ' RP-E-CNT
                  ' AMT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'TRD REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-CX-CNT + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
