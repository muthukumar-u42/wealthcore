      *================================================================*
      * REFR8200 - DAILY REFERENCE DATA DECISION REPORT                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFRDEC STEP RD020 (AFTER SORT WCSRDECN). THE DAY'S       *
      * REFERENCE DATA DECISIONS:                                      *
      *   1 PRICE EXCEPTIONS RAISED FOR THE BUSINESS DATE (PRCEXCP)    *
      *     WITH THE DECISION TAKEN: HELD FOR REVIEW (REF-BR-021),     *
      *     WINNER STANDS (022), STALE / FAIR VALUE (023), PRIOR CLOSE *
      *     CARRIED (020), MATRIX PRICE DUE (026), REJECTED (025);     *
      *   2 PRICE DECISIONS BY STATUS (PRICEDLY): ACCEPTED, MANUAL     *
      *     OVERRIDE (MANL SOURCE, CHECKER APPROVED), PENDING REVIEW,  *
      *     CARRIED FORWARD;                                           *
      *   3 EVERY REF REJECT OF THE DAY (FEED EDITS, MASTER, CA);      *
      *   4 DECISION SUMMARY.                                          *
      * IN : PRCEXCP (PS), PRICEDLY (KSDS), DECIN (SORTED REF REJECTS) *
      * OUT: RPTOUT -> WCL.REF.JREFRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : REF-BR-020..026, WC-NFR-004                            *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL EXC-FILE ASSIGN TO PRCEXCP
               ORGANIZATION IS SEQUENTIAL.
           SELECT PRC-FILE     ASSIGN TO PRICEDLY
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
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
       FD  EXC-FILE RECORDING MODE F.
       01  EXC-IN                       PIC X(150).
       FD  PRC-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(20).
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
       01  WS-FS-PR                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-DECISION                  PIC X(25).
       01  WS-TALLY-CHK                 PIC S9(4) COMP.
       01  WS-E-PRICE                   PIC ZZZ,ZZ9.999999.
       01  WS-E-PREV                    PIC ZZZ,ZZ9.999999.
       01  WS-E-ALT                     PIC ZZZ,ZZ9.999999.
       01  WS-E-PCT                     PIC ----9.99.
       01  WS-CNT.
           05  WS-X-CNT                 PIC 9(7) VALUE 0.
           05  WS-X-HELD                PIC 9(7) VALUE 0.
           05  WS-P-OK                  PIC 9(7) VALUE 0.
           05  WS-P-MANL                PIC 9(7) VALUE 0.
           05  WS-P-PR                  PIC 9(7) VALUE 0.
           05  WS-P-CF                  PIC 9(7) VALUE 0.
           05  WS-P-OTHER               PIC 9(7) VALUE 0.
           05  WS-P-STALE               PIC 9(7) VALUE 0.
           05  WS-P-FV                  PIC 9(7) VALUE 0.
           05  WS-OV-CNT                PIC 9(7) VALUE 0.
       COPY REFCPEXC.
       COPY REFCPRIC.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT EXC-FILE PRC-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PRICEDLY' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'REF' TO RP-APP
           MOVE 'DAILY REFERENCE DATA DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-EXCEPTIONS
           PERFORM 2000-PRICE-DECISIONS
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE EXC-FILE PRC-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE REF-BR-020..026 - EXCEPTIONS AND THE DECISION TAKEN
       1000-EXCEPTIONS.
           MOVE 'PRICE EXCEPTIONS AND DECISIONS (PRCEXCP)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SECURITY     RULE       SV          PRICE'
                  '    PRIOR (ADJ)  CHANGE%      ALT SOURCE'
                  ' DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ EXC-FILE INTO REF-PRICE-EXCP
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PX-PRICE-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT WS-X-CNT
                   PERFORM 1100-EXC-LINE
               END-IF
           END-PERFORM
           IF WS-X-CNT = 0
               MOVE '   NONE - NO PRICE EXCEPTIONS TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-EXC-LINE.
           EVALUATE PX-RULE-ID
               WHEN 'REF-BR-021'
                   MOVE 0 TO WS-TALLY-CHK
                   INSPECT PX-MESSAGE TALLYING WS-TALLY-CHK
                       FOR ALL 'CHECKER'
                   IF WS-TALLY-CHK > 0
                       MOVE 'MANUAL REJECTED - NO CHKR' TO WS-DECISION
                   ELSE
                       MOVE 'HELD - PENDING REVIEW' TO WS-DECISION
                       ADD 1 TO WS-X-HELD
                   END-IF
               WHEN 'REF-BR-022'
                   MOVE 'WINNER STANDS - XSRC'  TO WS-DECISION
               WHEN 'REF-BR-023'
                   MOVE 'FLAGGED STALE / FV'    TO WS-DECISION
               WHEN 'REF-BR-020'
                   MOVE 'PRIOR CLOSE CARRIED'   TO WS-DECISION
               WHEN 'REF-BR-026'
                   MOVE 'MATRIX PRICE DUE'      TO WS-DECISION
               WHEN 'REF-BR-024'
                   MOVE 'SPLIT-ADJUSTED CHECK'  TO WS-DECISION
               WHEN OTHER
                   MOVE 'QUOTE REJECTED'        TO WS-DECISION
           END-EVALUATE
           MOVE PX-PRICE      TO WS-E-PRICE
           MOVE PX-PREV-PRICE TO WS-E-PREV
           MOVE PX-CHANGE-PCT TO WS-E-PCT
           MOVE PX-ALT-PRICE  TO WS-E-ALT
           STRING PX-SECURITY-ID ' ' PX-RULE-ID ' ' PX-SEVERITY ' '
                  WS-E-PRICE ' ' WS-E-PREV ' ' WS-E-PCT ' '
                  WS-E-ALT ' ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF PX-MESSAGE NOT = SPACES
               STRING '             ' PX-MESSAGE
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> PRICE ACCEPTANCE DECISIONS; MANL = CHECKER-APPROVED OVERRIDE
       2000-PRICE-DECISIONS.
           MOVE 'MANUAL OVERRIDES AND PRICES HELD FOR REVIEW'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SECURITY     SRC           PRICE    PRIOR (ADJ)'
                  '  CHANGE% ST DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PRC-FILE INTO REF-PRICE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PR-PRICE-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   EVALUATE TRUE
                       WHEN PR-STATUS = 'OK' AND PR-SOURCE = 'MANL'
                           ADD 1 TO WS-P-MANL
                       WHEN PR-STATUS = 'OK'
                           ADD 1 TO WS-P-OK
                       WHEN PR-STATUS = 'PR'
                           ADD 1 TO WS-P-PR
                       WHEN PR-STATUS = 'CF'
                           ADD 1 TO WS-P-CF
                       WHEN OTHER
                           ADD 1 TO WS-P-OTHER
                   END-EVALUATE
                   IF PR-STALE-FLAG = 'ST'
                       ADD 1 TO WS-P-STALE
                   END-IF
                   IF PR-STALE-FLAG = 'FV'
                       ADD 1 TO WS-P-FV
                   END-IF
                   IF PR-SOURCE = 'MANL' OR PR-STATUS = 'PR'
                       PERFORM 2100-OVERRIDE-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-OV-CNT = 0
               MOVE '   NONE - NO OVERRIDES OR HELD PRICES TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-OVERRIDE-LINE.
           ADD 1 TO WS-OV-CNT
           IF PR-STATUS = 'PR'
               MOVE 'HELD - PRIOR PRICE USED' TO WS-DECISION
           ELSE
               MOVE 'OVERRIDE APPROVED'       TO WS-DECISION
           END-IF
           MOVE PR-PRICE      TO WS-E-PRICE
           MOVE PR-PREV-ADJ   TO WS-E-PREV
           MOVE PR-CHANGE-PCT TO WS-E-PCT
           STRING PR-SECURITY-ID ' ' PR-SOURCE ' ' WS-E-PRICE ' '
                  WS-E-PREV ' ' WS-E-PCT ' ' PR-STATUS ' '
                  WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-P-OK TO RP-E-CNT
           STRING 'PRICES ACCEPTED                  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-MANL TO RP-E-CNT
           STRING 'MANUAL OVERRIDES APPROVED        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-PR TO RP-E-CNT
           STRING 'PRICES HELD PENDING REVIEW       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-CF TO RP-E-CNT
           STRING 'PRIOR CLOSE CARRIED FORWARD      ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-OTHER TO RP-E-CNT
           STRING 'OTHER / NOT VALIDATED            ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-STALE TO RP-E-CNT
           STRING 'FLAGGED STALE                    ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-FV TO RP-E-CNT
           STRING 'FLAGGED FOR FAIR-VALUE REVIEW    ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-X-CNT TO RP-E-CNT
           STRING 'PRICE EXCEPTIONS RAISED          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'REF REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-X-CNT + WS-P-OK + WS-P-MANL
                 + WS-P-PR + WS-P-CF + WS-P-OTHER + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
