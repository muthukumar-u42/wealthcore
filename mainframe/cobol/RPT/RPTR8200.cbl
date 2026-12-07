      *================================================================*
      * RPTR8200 - DAILY DOCUMENT DECISION REPORT                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRPTRDEC STEP RD020 (DAILY 22:59 ET).                      *
      *   1 NOTICES HELD - NOT DELIVERED (RPT-BR-063 PROPOSAL): EVERY  *
      *     INDEXED DOCUMENT IN HELD STATUS, FOR THE BRANCH TO DELIVER;*
      *   2 RETENTION DECISIONS (RPT-BR-061): DOCUMENTS PAST THE 2-YEAR*
      *     HOT TIER -> MOVE TO COLD STORAGE; PAST THE RETENTION DATE  *
      *     -> ELIGIBLE FOR DELETION, UNLESS ON LEGAL HOLD -> RETAIN;  *
      *   3 EVERY RPT REJECT / EXCEPTION OF THE DAY (8500);            *
      *   4 SUMMARY.                                                   *
      * IN   : RPTDIDX (KSDS), DECIN (SORTED REJECTS)                  *
      * OUT  : RPTOUT -> WCL.RPT.JRPTRDEC.DECRPT(+1) (133, ASA)        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RPTR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DIDX-FILE    ASSIGN TO RPTDIDX
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS DXF-KEY FILE STATUS IS WS-FS-DX.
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
       FD  DIDX-FILE.
       01  DXF-REC.
           05  DXF-KEY                  PIC X(25).
           05  FILLER                   PIC X(175).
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
       COPY RPTCDIDX.
       01  WS-FS-DX                     PIC X(2).
       01  WS-DX-EOF                    PIC X(1).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-PASS                      PIC X(1).
       01  WS-WHY                       PIC X(36).
       01  WS-E-AMT                     PIC ZZ,ZZZ,ZZ9.99.
       01  WS-TOT.
           05  WS-HELD                  PIC 9(7) VALUE 0.
           05  WS-COLD                  PIC 9(7) VALUE 0.
           05  WS-DELETE                PIC 9(7) VALUE 0.
           05  WS-LHOLD                 PIC 9(7) VALUE 0.
           05  WS-INDEXED               PIC 9(7) VALUE 0.
           05  WS-HELD-AMT              PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RPTR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           MOVE 'RPT' TO RP-APP
           MOVE 'DAILY DOCUMENT DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           MOVE 'H' TO WS-PASS
           PERFORM 1000-HELD
           MOVE 'R' TO WS-PASS
           PERFORM 2000-RETENTION
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       0100-OPEN-DIDX.
           OPEN INPUT DIDX-FILE
           IF WS-FS-DX NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RPTDIDX' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'N' TO WS-DX-EOF.
      *> RULE RPT-BR-063 (PROPOSAL) UNDELIVERABLE NOTICES TO THE BRANCH
       1000-HELD.
           MOVE 'NOTICES HELD - NOT DELIVERED (RPT-BR-063)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           STRING 'DOCUMENT ID               CLIENT     CREATED  '
                  '        AMOUNT DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           PERFORM 8030-RPT-SECTION
           PERFORM 0100-OPEN-DIDX
           PERFORM UNTIL WS-DX-EOF = 'Y'
               READ DIDX-FILE INTO RPT-DOCINDX-REC
                   AT END MOVE 'Y' TO WS-DX-EOF
               END-READ
               IF WS-DX-EOF NOT = 'Y'
                   ADD 1 TO WS-INDEXED
                   IF DX-UNDELIVERED
                       ADD 1 TO WS-HELD
                       ADD DX-AMOUNT TO WS-HELD-AMT
                       MOVE DX-AMOUNT TO WS-E-AMT
                       STRING DX-DOC-ID ' ' DX-CLIENT-ID ' '
                              DX-CREATE-DATE ' ' WS-E-AMT
                              ' HELD - BRANCH TO DELIVER OR UPDATE '
                              'ADDRESS'
                              DELIMITED BY SIZE INTO RP-TEXT
                       PERFORM 8020-RPT-DETAIL
                   END-IF
               END-IF
           END-PERFORM
           CLOSE DIDX-FILE
           IF WS-HELD = 0
               MOVE '   NONE - EVERY NOTICE DELIVERED' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE RPT-BR-061 HOT TIER 2 YEARS, RETAIN 6, LEGAL HOLD WINS
       2000-RETENTION.
           MOVE 'RETENTION DECISIONS (RPT-BR-061)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           STRING 'DOCUMENT ID               RET-CLASS HOT-UNTIL '
                  'RETAIN-TO H DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           PERFORM 8030-RPT-SECTION
           PERFORM 0100-OPEN-DIDX
           PERFORM UNTIL WS-DX-EOF = 'Y'
               READ DIDX-FILE INTO RPT-DOCINDX-REC
                   AT END MOVE 'Y' TO WS-DX-EOF
               END-READ
               IF WS-DX-EOF NOT = 'Y'
                   PERFORM 2100-ONE-RETENTION
               END-IF
           END-PERFORM
           CLOSE DIDX-FILE
           IF WS-COLD + WS-DELETE + WS-LHOLD = 0
               MOVE '   NONE - EVERY DOCUMENT IN THE HOT TIER'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-ONE-RETENTION.
           MOVE SPACES TO WS-WHY
           EVALUATE TRUE
               WHEN DX-RETAIN-UNTIL <= RX-BUS-DATE AND DX-ON-HOLD
                   MOVE 'RETAIN - LEGAL HOLD OVERRIDES DELETE'
                     TO WS-WHY
                   ADD 1 TO WS-LHOLD
               WHEN DX-RETAIN-UNTIL <= RX-BUS-DATE
                   MOVE 'ELIGIBLE FOR DELETION' TO WS-WHY
                   ADD 1 TO WS-DELETE
               WHEN DX-HOT-UNTIL <= RX-BUS-DATE
                   MOVE 'MOVE TO COLD TIER' TO WS-WHY
                   ADD 1 TO WS-COLD
               WHEN OTHER
                   EXIT PARAGRAPH
           END-EVALUATE
           STRING DX-DOC-ID ' ' DX-RET-CLASS '  ' DX-HOT-UNTIL '  '
                  DX-RETAIN-UNTIL ' ' DX-LEGAL-HOLD ' ' WS-WHY
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       3000-SUMMARY.
           MOVE 'SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-INDEXED TO RP-E-CNT
           STRING 'DOCUMENTS INDEXED            ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-HELD TO RP-E-CNT
           MOVE WS-HELD-AMT TO RP-E-AMT
           STRING 'NOTICES HELD                 ' RP-E-CNT
                  ' AMOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-COLD TO RP-E-CNT
           STRING 'MOVE TO COLD TIER            ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-DELETE TO RP-E-CNT
           STRING 'ELIGIBLE FOR DELETION        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-LHOLD TO RP-E-CNT
           STRING 'RETAINED ON LEGAL HOLD       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'RPT REJECTS / EXCEPTIONS     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-HELD + WS-COLD + WS-DELETE
                                + WS-LHOLD + RJ-TODAY-CNT
           MOVE WS-HELD-AMT TO WS-CTL-AMOUNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
