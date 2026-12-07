      *================================================================*
      * RPTR8100 - DAILY DOCUMENT PUBLICATION REPORT                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRPTRTRN STEP RT010 (DAILY 22:59 ET).                      *
      *   1 EVERY OFFICIAL DOCUMENT INDEXED TODAY (RPT-BR-061) WITH    *
      *     DELIVERY, STATUS, AMOUNT, RETENTION CLASS AND DATES;       *
      *   2 TOTALS BY DOCUMENT TYPE AND DELIVERY CHANNEL.              *
      * IN   : RPTDIDX (KSDS)                                          *
      * OUT  : RPTOUT -> WCL.RPT.JRPTRTRN.TRNRPT(+1) (133, ASA)        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RPTR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DIDX-FILE    ASSIGN TO RPTDIDX
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS DXF-KEY FILE STATUS IS WS-FS-DX.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  DIDX-FILE.
       01  DXF-REC.
           05  DXF-KEY                  PIC X(25).
           05  FILLER                   PIC X(175).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY RPTCDIDX.
       01  WS-FS-DX                     PIC X(2).
       01  WS-DX-EOF                    PIC X(1) VALUE 'N'.
       01  WS-E-AMT                     PIC ZZ,ZZZ,ZZ9.99.
       01  WS-E-LINES                   PIC ZZZ9.
       01  WS-TOT.
           05  WS-DOCS                  PIC 9(7) VALUE 0.
           05  WS-MCALL                 PIC 9(7) VALUE 0.
           05  WS-MLIQN                 PIC 9(7) VALUE 0.
           05  WS-MAIL                  PIC 9(7) VALUE 0.
           05  WS-EDEL                  PIC 9(7) VALUE 0.
           05  WS-HOLD                  PIC 9(7) VALUE 0.
           05  WS-MCALL-AMT             PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-MLIQN-AMT             PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-AMT                 PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RPTR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT DIDX-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-DX NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RPTDIDX' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'RPT' TO RP-APP
           MOVE 'DAILY DOCUMENT PUBLICATION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-DOCS
           PERFORM 2000-TOTALS
           PERFORM 8090-RPT-CLOSE
           CLOSE DIDX-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE RPT-BR-061 EVERY OFFICIAL DOCUMENT IS INDEXED
       1000-DOCS.
           MOVE 'DOCUMENTS PUBLISHED TODAY (RPT-BR-061)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           STRING 'DOCUMENT ID               CLIENT     DLVY STAT'
                  '        AMOUNT LINES  RET-CLS   HOT-TIER  RETAIN  '
                  '  SOURCE   OBJECT KEY'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           PERFORM 8030-RPT-SECTION
           PERFORM UNTIL WS-DX-EOF = 'Y'
               READ DIDX-FILE INTO RPT-DOCINDX-REC
                   AT END MOVE 'Y' TO WS-DX-EOF
               END-READ
               IF WS-DX-EOF NOT = 'Y'
                  AND DX-CREATE-DATE = RX-BUS-DATE
                   PERFORM 1100-ONE-DOC
               END-IF
           END-PERFORM
           IF WS-DOCS = 0
               MOVE '   NONE - NO DOCUMENT PUBLISHED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ONE-DOC.
           ADD 1 TO WS-DOCS
           ADD DX-AMOUNT TO WS-T-AMT
           EVALUATE TRUE
               WHEN DX-MARGIN-CALL
                   ADD 1 TO WS-MCALL
                   ADD DX-AMOUNT TO WS-MCALL-AMT
               WHEN DX-LIQ-NOTICE
                   ADD 1 TO WS-MLIQN
                   ADD DX-AMOUNT TO WS-MLIQN-AMT
           END-EVALUATE
           EVALUATE TRUE
               WHEN DX-MAIL      ADD 1 TO WS-MAIL
               WHEN DX-EDELIVERY ADD 1 TO WS-EDEL
               WHEN OTHER        ADD 1 TO WS-HOLD
           END-EVALUATE
           MOVE DX-AMOUNT TO WS-E-AMT
           MOVE DX-LINES  TO WS-E-LINES
           STRING DX-DOC-ID ' ' DX-CLIENT-ID ' ' DX-DELIVERY ' '
                  DX-STATUS ' ' WS-E-AMT ' ' WS-E-LINES '  '
                  DX-RET-CLASS '  ' DX-HOT-UNTIL '  ' DX-RETAIN-UNTIL
                  '  ' DX-SOURCE-JOB ' ' DX-OBJECT-KEY(1:26)
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       2000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-MCALL TO RP-E-CNT
           MOVE WS-MCALL-AMT TO RP-E-AMT
           STRING 'MARGIN CALL NOTICES          ' RP-E-CNT
                  ' AMOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-MLIQN TO RP-E-CNT
           MOVE WS-MLIQN-AMT TO RP-E-AMT
           STRING 'LIQUIDATION NOTICES          ' RP-E-CNT
                  ' AMOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-MAIL TO RP-E-CNT
           STRING '  MAILED                     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-EDEL TO RP-E-CNT
           STRING '  E-DELIVERED                ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-HOLD TO RP-E-CNT
           STRING '  HELD - NOT DELIVERED       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-DOCS TO RP-E-CNT
           MOVE WS-T-AMT TO RP-E-AMT
           STRING 'DOCUMENTS PUBLISHED TODAY    ' RP-E-CNT
                  ' AMOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-DOCS TO WS-CTL-COUNT
           MOVE WS-T-AMT TO WS-CTL-AMOUNT.
       COPY WCRPTP.
       COPY WCPSTD.
