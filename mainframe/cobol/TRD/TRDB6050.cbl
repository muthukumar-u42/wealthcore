      *================================================================*
      * TRDB6050 - APPROVED TRADE CANCEL REQUEST EXTRACT (TR07->BATCH) *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDCXEX STEP CX010 (DAILY 16:55 ET, BEFORE JTRDCXLP).     *
      * CANCEL / CORRECT REQUESTS MADE ONLINE (TRDSP003, MAKER TRD-OPS)*
      * AND APPROVED (TRDSP004, CHECKER TRD-SUP, NOT THE MAKER) WAIT IN*
      * WCL_TRD.TRD_CANCEL_REQ WITH STATUS AP. EACH ONE IS             *
      *  - STAMPED EX WITH THIS RUN ID (GUARDED ON STATUS = AP, SO A   *
      *    RERUN NEVER EXTRACTS A REQUEST TWICE), AND                  *
      *  - WRITTEN AS A TRDCCXLR RECORD TO CXLOUT, WHICH STEP CX020    *
      *    (TRDB6100) APPLIES: MAKER-CHECKER RE-CHECK (CTR-BR-020),    *
      *    ORIGINAL STAMPED CX, REVERSAL TRADE, GL REVERSAL.           *
      * ONE COMMIT AFTER THE LAST RECORD; A SQL ERROR ROLLS BACK ALL   *
      * EX STAMPS (RC 8, REJECT TRD-CXEX), CXLOUT IS RE-OPENED EMPTY   *
      * AND CX020 IS BYPASSED, SO A RERUN EXTRACTS THE SAME REQUESTS.  *
      * NOTHING TO EXTRACT (OR NO DATASRC) -> RC 4 AND CX020 IS        *
      * BYPASSED (COND=(4,LE,CX010)), SO NO EMPTY GLX.IN.TRD GENERATION*
      * IS CATALOGUED.                                                 *
      * REPORT: ONE LINE PER EXTRACTED REQUEST, COUNTS BY TYPE AND THE *
      * EXTRACT OUTCOME (WC-NFR-004 CONTROL LINE).                     *
      * OUT  : CXLOUT -> WCL.TRD.JTRDCXEX.CXLREQ(+1) (200, TRDCCXLR),  *
      *        RPTOUT -> WCL.TRD.JTRDCXEX.CTLRPT(+1) (133, ASA)        *
      * RULES: CTR-BR-020, TRD-BR-052, WC-NFR-004                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDB6050.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CXL-FILE     ASSIGN TO CXLOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CXL-FILE RECORDING MODE F.
       01  CXL-REC                      PIC X(200).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCSPWS.
       COPY WCTRDREC.
       COPY TRDCCXLR.
       01  WS-SYNC                      PIC X(1) VALUE 'N'.
       01  WS-SQL-OK                    PIC X(1) VALUE 'Y'.
       01  WS-CUR-EOF                   PIC X(1) VALUE 'N'.
       01  WS-EXT-CNT                   PIC 9(7) VALUE 0.
       01  WS-CX-CNT                    PIC 9(7) VALUE 0.
       01  WS-RB-CNT                    PIC 9(7) VALUE 0.
       01  WS-RACE-CNT                  PIC 9(7) VALUE 0.
       01  WS-E-CNT2                    PIC Z,ZZZ,ZZ9.
      *    REPORT DETAIL LINES ARE HELD UNTIL THE OUTCOME IS KNOWN
       01  WS-LN-CNT                    PIC 9(3) VALUE 0.
       01  WS-LN-TABLE.
           05  WS-LN OCCURS 500 TIMES   PIC X(120).
       01  WS-I                         PIC 9(3).
      *    HOST VARIABLES
       01  WS-H-CXL-ID                  PIC X(20).
       01  WS-H-TRADE                   PIC X(20).
       01  WS-H-TYPE                    PIC X(1).
       01  WS-H-MAKER                   PIC X(40).
       01  WS-H-MROLE                   PIC X(8).
       01  WS-H-CHECKER                 PIC X(40).
       01  WS-H-CROLE                   PIC X(8).
       01  WS-H-RSN-CD                  PIC X(4).
       01  WS-H-RSN                     PIC X(120).
       01  WS-H-RQDATE                  PIC X(10).
       01  WS-H-DECIDED                 PIC X(19).
       01  WS-H-RUN                     PIC X(16).
       01  WS-END-OF-WS                 PIC X(1).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDB6050' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN OUTPUT CXL-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           MOVE RX-RUN-ID TO WS-H-RUN
           PERFORM 1000-CONNECT
           IF WS-SYNC = 'Y'
               PERFORM 2000-EXTRACT
           END-IF
           IF WS-SYNC = 'Y' AND WS-SQL-OK = 'Y'
               EXEC SQL COMMIT END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9100-SQL-FAIL
               END-IF
           END-IF
      *    ROLLED BACK: NO RECORD MAY REACH TRDB6100 (EMPTY THE FILE)
           IF WS-SQL-OK NOT = 'Y'
               CLOSE CXL-FILE
               OPEN OUTPUT CXL-FILE
               MOVE 0 TO WS-CX-CNT WS-RB-CNT
           END-IF
           PERFORM 5000-REPORT
           MOVE WS-EXT-CNT TO WS-CTL-COUNT WS-WRITE-CNT
           DISPLAY 'TRDB6050 EXTRACTED ' WS-EXT-CNT ' SYNC ' WS-SYNC
                   ' SQL-OK ' WS-SQL-OK
           CLOSE CXL-FILE REJECT-FILE AUDHIST-FILE
           IF WS-CONNECTED = 'Y'
               EXEC SQL CONNECT RESET END-EXEC
               MOVE 'N' TO WS-CONNECTED
           END-IF
      *    RULE BO-003: NOTHING EXTRACTED IS A WARNING (CX020 BYPASSED)
           IF WS-SQL-OK = 'Y' AND WS-EXT-CNT = 0 AND WS-MAX-SEV < 4
               MOVE 4 TO WS-MAX-SEV
           END-IF
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-CONNECT.
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           IF WS-DATASRC = SPACES
               DISPLAY 'TRDB6050 NO DATASRC - NOTHING EXTRACTED'
               EXIT PARAGRAPH
           END-IF
           DISPLAY 'DATASRC_USR' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBUSR FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_PWD' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBPWD FROM ENVIRONMENT-VALUE
           EXEC SQL
               CONNECT TO :WS-DATASRC USER :WS-DBUSR USING :WS-DBPWD
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-CONNECTED WS-SYNC.
       2000-EXTRACT.
           EXEC SQL
               DECLARE CXAPPR CURSOR FOR
               SELECT CANCEL_REQ_ID, TRADE_ID, REQ_TYPE,
                      COALESCE(MAKER, ' '), COALESCE(MAKER_ROLE, ' '),
                      COALESCE(CHECKER, ' '),
                      COALESCE(CHECKER_ROLE, ' '),
                      COALESCE(REASON_CD, ' '), COALESCE(REASON, ' '),
                      CAST(REQUEST_DATE AS CHAR(10)),
                      CAST(DECIDED_TS AS CHAR(19))
                 FROM WCL_TRD.TRD_CANCEL_REQ
                WHERE STATUS = 'AP'
                ORDER BY CANCEL_REQ_ID
           END-EXEC
           MOVE SPACE TO GIXSQL-CI-F-TRDB6050-CXAPPR
           EXEC SQL OPEN CXAPPR END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL WS-CUR-EOF = 'Y' OR WS-SQL-OK NOT = 'Y'
               EXEC SQL
                   FETCH CXAPPR INTO :WS-H-CXL-ID, :WS-H-TRADE,
                       :WS-H-TYPE, :WS-H-MAKER, :WS-H-MROLE,
                       :WS-H-CHECKER, :WS-H-CROLE, :WS-H-RSN-CD,
                       :WS-H-RSN, :WS-H-RQDATE, :WS-H-DECIDED
               END-EXEC
               EVALUATE TRUE
                   WHEN SQLCODE = 100
                       MOVE 'Y' TO WS-CUR-EOF
                   WHEN SQLCODE NOT = 0
                       PERFORM 9100-SQL-FAIL
                   WHEN OTHER
                       ADD 1 TO WS-READ-CNT
                       PERFORM 2100-ONE-REQUEST
               END-EVALUATE
           END-PERFORM.
       2100-ONE-REQUEST.
           EXEC SQL
               UPDATE WCL_TRD.TRD_CANCEL_REQ
                  SET STATUS = 'EX', EXTRACT_RUN_ID = :WS-H-RUN,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE CANCEL_REQ_ID = :WS-H-CXL-ID
                  AND STATUS = 'AP'
           END-EXEC
      *    A ROW NO LONGER AP WAS TAKEN BY A CONCURRENT RUN: SKIP IT
           IF SQLCODE = 100
               ADD 1 TO WS-RACE-CNT
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO TRD-CANCEL-REQ-REC
           MOVE 'CX'               TO CX-REC-TYPE
           MOVE WS-H-CXL-ID(1:16)  TO CX-REQUEST-ID
           MOVE WS-H-TRADE         TO CX-TRADE-ID
           MOVE WS-H-TYPE          TO CX-TYPE
           MOVE WS-H-MAKER(1:8)    TO CX-MAKER
           MOVE WS-H-MROLE         TO CX-MAKER-ROLE
           MOVE WS-H-CHECKER(1:8)  TO CX-CHECKER
           MOVE WS-H-CROLE         TO CX-CHECKER-ROLE
           MOVE WS-H-RSN-CD        TO CX-REASON-CD
           MOVE WS-H-RSN(1:60)     TO CX-REASON-TEXT
           MOVE ZERO               TO CX-REQUEST-DATE
           IF WS-H-RQDATE NOT = SPACES
               STRING WS-H-RQDATE(1:4) WS-H-RQDATE(6:2)
                      WS-H-RQDATE(9:2)
                   DELIMITED BY SIZE INTO CX-REQUEST-DATE
           END-IF
           WRITE CXL-REC FROM TRD-CANCEL-REQ-REC
           ADD 1 TO WS-EXT-CNT
           IF CX-IS-CANCEL
               ADD 1 TO WS-CX-CNT
           ELSE
               ADD 1 TO WS-RB-CNT
           END-IF
           IF WS-LN-CNT < 500
               ADD 1 TO WS-LN-CNT
               MOVE SPACES TO WS-LN(WS-LN-CNT)
               STRING CX-REQUEST-ID '  ' CX-TRADE-ID '  ' CX-TYPE
                      '    ' CX-MAKER '  ' CX-CHECKER '  '
                      CX-REASON-CD '  ' WS-H-DECIDED
                   DELIMITED BY SIZE INTO WS-LN(WS-LN-CNT)
           END-IF.
      *----------------------------------------------------------------*
       5000-REPORT.
           MOVE 'TRD' TO RP-APP
           MOVE 'APPROVED CANCEL REQUEST EXTRACT - CONTROL REPORT'
             TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           MOVE 'REQUESTS HANDED TO TRDB6100 (MAKER-CHECKER APPROVED)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'REQUEST ID        TRADE ID              TYPE '
                  'MAKER     CHECKER   RSN   APPROVED AT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           IF WS-SQL-OK = 'Y'
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-LN-CNT
                   MOVE WS-LN(WS-I) TO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-PERFORM
           END-IF
           IF WS-EXT-CNT = 0 OR WS-SQL-OK NOT = 'Y'
               MOVE '   NONE - NO APPROVED REQUESTS EXTRACTED'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE 'EXTRACT CONTROL' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE SPACES TO RP-TEXT
           MOVE WS-READ-CNT TO WS-E-CNT2
           STRING 'APPROVED REQUESTS READ      ' WS-E-CNT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE SPACES TO RP-TEXT
           MOVE WS-CX-CNT TO WS-E-CNT2
           STRING 'CANCELS EXTRACTED (C)       ' WS-E-CNT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE SPACES TO RP-TEXT
           MOVE WS-RB-CNT TO WS-E-CNT2
           STRING 'CANCEL + REBILL EXTRACTED   ' WS-E-CNT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE SPACES TO RP-TEXT
           MOVE WS-RACE-CNT TO WS-E-CNT2
           STRING 'SKIPPED (TAKEN CONCURRENTLY)' WS-E-CNT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE SPACES TO RP-TEXT
           EVALUATE TRUE
               WHEN WS-SYNC NOT = 'Y' AND WS-SQL-OK = 'Y'
                   STRING 'EXTRACT OUTCOME             '
                          'NOT RUN (NO DATASRC)'
                       DELIMITED BY SIZE INTO RP-TEXT
               WHEN WS-SQL-OK = 'Y' AND WS-EXT-CNT = 0
                   STRING 'EXTRACT OUTCOME             '
                          'NOTHING TO EXTRACT - CX020 BYPASSED'
                       DELIMITED BY SIZE INTO RP-TEXT
               WHEN WS-SQL-OK = 'Y'
                   MOVE 'EXTRACT OUTCOME             COMMITTED'
                     TO RP-TEXT
               WHEN OTHER
                   STRING 'EXTRACT OUTCOME             ROLLED BACK - '
                          'SQLCODE ' WS-E-SQLCODE ' (SEE REJECTS)'
                       DELIMITED BY SIZE INTO RP-TEXT
           END-EVALUATE
           PERFORM 8020-RPT-DETAIL
           PERFORM 8090-RPT-CLOSE.
       9100-SQL-FAIL.
           MOVE 'N' TO WS-SQL-OK
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE 8 TO ER-SEVERITY
           MOVE 'TRD-CXEX' TO ER-RULE-ID
           MOVE WS-H-CXL-ID TO ER-RECORD-KEY
           MOVE SPACES TO ER-MESSAGE
           STRING 'CANCEL EXTRACT SQL ERROR ' WS-E-SQLCODE ' ' SQLSTATE
                  ' - EX STAMPS ROLLED BACK, NOTHING APPLIED'
               DELIMITED BY SIZE INTO ER-MESSAGE
           DISPLAY 'TRDB6050 ' ER-MESSAGE
           IF WS-CONNECTED = 'Y'
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           PERFORM 9200-WRITE-REJECT.
       COPY WCRPTP.
       COPY WCPSTD.
       9999-END-OF-PROGRAM.
           GOBACK.
