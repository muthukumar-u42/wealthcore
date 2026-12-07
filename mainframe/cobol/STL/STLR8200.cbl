      *================================================================*
      * STLR8200 - DAILY SETTLEMENT DECISION REPORT                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JSTLRDEC STEP SD020 (AFTER SORT WCSRDECN):                 *
      *   1 FAILS AND CLOSE-OUT DECISIONS (STLFAILS): EVERY FAIL STILL *
      *     OPEN OR TOUCHED TODAY, WITH ITS AGE / BUCKET (STL-BR-033), *
      *     REG SHO 204 DEADLINE AND THE DECISION OF THE DAY:          *
      *       NEW FAIL (STL-BR-030)       PENALTY BOX (STL-BR-040,     *
      *       BOUGHT IN (STL-BR-041,      DEADLINE PASSED, NO BUY-IN)  *
      *       WITH THE TRADING-ERROR      CLOSED (BUY-IN SETTLED)      *
      *       LOSS / GAIN)                ERROR ACCOUNT (CTR-BR-023)   *
      *       OPEN - AGING                                             *
      *   2 EVERY STL REJECT / EXCEPTION OF THE DAY;                   *
      *   3 DECISION SUMMARY.                                          *
      * IN : STLFAILS (KSDS), DECIN (SORTED STL REJECTS)               *
      * OUT: RPTOUT -> WCL.STL.JSTLRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : STL-BR-030..041, CTR-BR-023, WC-NFR-004                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. STLR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT FAIL-FILE    ASSIGN TO STLFAILS
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SFF-KEY FILE STATUS IS WS-FS-SF.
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
       FD  FAIL-FILE.
       01  SFF-REC.
           05  SFF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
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
       COPY STLCFAIL.
       COPY WCTRDREC.
       01  WS-FS-SF                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-SHOW                      PIC X(1).
       01  WS-DECISION                  PIC X(23).
       01  WS-SHOWN                     PIC 9(7) VALUE 0.
       01  WS-BUCKET                    PIC X(5).
       01  WS-PL                        PIC S9(13)V99 COMP-3.
       01  WS-E-QTY                     PIC ZZ,ZZZ,ZZ9.
       01  WS-E-PRIN                    PIC --,---,--9.99.
       01  WS-E-AGE                     PIC ZZ9.
       01  WS-CNT.
           05  WS-OPEN-CNT              PIC 9(7) VALUE 0.
           05  WS-OPEN-AMT              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-D-NEW                 PIC 9(7) VALUE 0.
           05  WS-D-PEN                 PIC 9(7) VALUE 0.
           05  WS-D-BI                  PIC 9(7) VALUE 0.
           05  WS-D-BI-PL               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-D-CLS                 PIC 9(7) VALUE 0.
           05  WS-D-ERR                 PIC 9(7) VALUE 0.
           05  WS-B-CNT OCCURS 4        PIC 9(7) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'STLR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT FAIL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-SF NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON STLFAILS' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'STL' TO RP-APP
           MOVE 'DAILY SETTLEMENT DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-FAILS
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE FAIL-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-FAILS.
           MOVE 'FAILS AND CLOSE-OUT DECISIONS (STLFAILS)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TRADE ID             ACCOUNT    SD SECURITY    '
                  '       QTY     PRINCIPAL RSN  FAIL DT  AGE '
                  'BUCKT DEADLINE DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ FAIL-FILE INTO STL-FAIL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1100-DECIDE
                   IF WS-SHOW = 'Y'
                       PERFORM 1200-FAIL-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-SHOWN = 0
               MOVE '   NONE - NO OPEN FAILS AND NO FAIL ACTIVITY TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> THE MOST SIGNIFICANT EVENT OF THE DAY DECIDES THE LINE
       1100-DECIDE.
           MOVE 'Y' TO WS-SHOW
           MOVE 0 TO WS-PL
           EVALUATE TRUE
               WHEN SF-CLOSED AND SF-CLOSE-DATE = RX-BUS-DATE
                   MOVE 'CLOSED - BUY-IN SETTLED' TO WS-DECISION
                   ADD 1 TO WS-D-CLS
               WHEN SF-CLOSED
                   MOVE 'N' TO WS-SHOW
               WHEN SF-BOUGHT-IN AND SF-BUYIN-DATE = RX-BUS-DATE
                   MOVE 'BOUGHT IN' TO WS-DECISION
                   ADD 1 TO WS-D-BI
      *>           RULE STL-BR-041 BUY-IN COST VS ORIGINAL PRINCIPAL
                   COMPUTE WS-PL = SF-PRINCIPAL - SF-BUYIN-PRINCIPAL
                   ADD WS-PL TO WS-D-BI-PL
               WHEN SF-ERR-MOVED-DATE = RX-BUS-DATE
                   MOVE 'MOVED TO ERROR ACCOUNT' TO WS-DECISION
                   ADD 1 TO WS-D-ERR
               WHEN SF-FAIL-DATE = RX-BUS-DATE
                   MOVE 'NEW FAIL' TO WS-DECISION
                   ADD 1 TO WS-D-NEW
               WHEN SF-OPEN AND SF-CLOSEOUT-DEADLINE NOT = 0
                    AND SF-CLOSEOUT-DEADLINE < RX-BUS-DATE
                   MOVE 'PENALTY BOX - NO BUY-IN' TO WS-DECISION
                   ADD 1 TO WS-D-PEN
               WHEN SF-BOUGHT-IN
                   MOVE 'BUY-IN PENDING SETTLE' TO WS-DECISION
               WHEN OTHER
                   MOVE 'OPEN - AGING' TO WS-DECISION
           END-EVALUATE
           IF SF-OPEN OR SF-BOUGHT-IN
               ADD 1 TO WS-OPEN-CNT
               ADD SF-PRINCIPAL TO WS-OPEN-AMT
           END-IF.
      *> RULE STL-BR-033 AGING BUCKETS (AS STLB5200)
       1200-FAIL-LINE.
           ADD 1 TO WS-SHOWN
           EVALUATE TRUE
               WHEN SF-AGE-BD <= 5
                   MOVE '1-5  ' TO WS-BUCKET
                   ADD 1 TO WS-B-CNT(1)
               WHEN SF-AGE-BD <= 10
                   MOVE '6-10 ' TO WS-BUCKET
                   ADD 1 TO WS-B-CNT(2)
               WHEN SF-AGE-BD <= 30
                   MOVE '11-30' TO WS-BUCKET
                   ADD 1 TO WS-B-CNT(3)
               WHEN OTHER
                   MOVE '>30  ' TO WS-BUCKET
                   ADD 1 TO WS-B-CNT(4)
           END-EVALUATE
           MOVE SF-QTY TO WS-E-QTY
           MOVE SF-PRINCIPAL TO WS-E-PRIN
           MOVE SF-AGE-BD TO WS-E-AGE
           STRING SF-TRADE-ID ' ' SF-ACCOUNT-NO ' ' SF-SIDE ' '
                  SF-SECURITY-ID ' ' WS-E-QTY ' ' WS-E-PRIN ' '
                  SF-REASON ' ' SF-FAIL-DATE ' ' WS-E-AGE ' '
                  WS-BUCKET ' ' SF-CLOSEOUT-DEADLINE ' ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF SF-BOUGHT-IN OR SF-CLOSED
               MOVE SF-BUYIN-PRINCIPAL TO WS-E-PRIN
               COMPUTE WS-PL = SF-PRINCIPAL - SF-BUYIN-PRINCIPAL
               MOVE WS-PL TO RP-E-AMT
               STRING '   BUY-IN ' SF-BUYIN-ID ' ON ' SF-BUYIN-DATE
                      ' SETTLES ' SF-BUYIN-SETTLE ' COST ' WS-E-PRIN
                      ' TRADING ERROR GAIN(+)/LOSS(-) ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-OPEN-CNT TO RP-E-CNT
           MOVE WS-OPEN-AMT TO RP-E-AMT
           STRING 'FAILS OPEN AT END OF DAY         ' RP-E-CNT
                  ' PRINCIPAL ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-D-NEW TO RP-E-CNT
           STRING '  NEW FAILS TODAY                ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-D-PEN TO RP-E-CNT
           STRING '  PENALTY BOX (DEADLINE PASSED)  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-D-BI TO RP-E-CNT
           MOVE WS-D-BI-PL TO RP-E-AMT
           STRING '  BOUGHT IN TODAY                ' RP-E-CNT
                  ' GAIN/LOSS ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-D-CLS TO RP-E-CNT
           STRING '  CLOSED TODAY                   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-D-ERR TO RP-E-CNT
           STRING '  MOVED TO ERROR ACCOUNT TODAY   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-B-CNT(1) TO RP-E-CNT
           STRING 'AGING 1-5 BUSINESS DAYS          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-B-CNT(2) TO RP-E-CNT
           STRING 'AGING 6-10                       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-B-CNT(3) TO RP-E-CNT
           STRING 'AGING 11-30                      ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-B-CNT(4) TO RP-E-CNT
           STRING 'AGING > 30 (15C3-1 IF FTD)       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'STL REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-OPEN-CNT + WS-D-CLS
                                + RJ-TODAY-CNT
           MOVE WS-OPEN-AMT TO WS-CTL-AMOUNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
