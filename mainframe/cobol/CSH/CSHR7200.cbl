      *================================================================*
      * CSHR7200 - LARGE CASH MOVEMENT REPORT                          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHLRGM STEP LM020 (AFTER SORT CSHSLRGM BY ACCOUNT).      *
      * READS EVERY CASH MOVEMENT VALUED ON THE BUSINESS DATE AND      *
      * KEEPS THE EXTERNAL MOVEMENTS (SETTLEMENT TBUY TSEL TCXL, ACH   *
      * ACHD ACHW ACHR, CHECKS CHKD, JOURNALS JNLD JNLC, WIRES WIRE,   *
      * INTEREST SINT MINT, CA CASH CDIV); SWEEP AND MARGIN BUCKET     *
      * TRANSFERS (SWPI SWPR SWPX MDRL MPAY MPYS) MOVE MONEY BETWEEN   *
      * BUCKETS OF THE SAME ACCOUNT AND ARE NOT LARGE MOVEMENTS.       *
      * REVERSED MOVEMENTS (STATUS RV) ARE SKIPPED.                    *
      * THRESHOLD: PARM THRESH=NNNNN (DEFAULT 25000.00).               *
      * SECTIONS:                                                      *
      *   1 LARGE MOVEMENTS: EACH EXTERNAL MOVEMENT WHOSE ABSOLUTE     *
      *     AMOUNT IS AT LEAST THE THRESHOLD, WITH DIRECTION, SOURCE   *
      *     AND REFERENCE (CSH-BR-003);                                *
      *   2 ACCOUNT AGGREGATES: PER ACCOUNT CREDITS, DEBITS AND NET OF *
      *     THE DAY; AN ACCOUNT WHOSE CREDITS OR DEBITS REACH THE      *
      *     THRESHOLD WITHOUT ONE LARGE MOVEMENT IS FLAGGED AGG        *
      *     (POSSIBLE STRUCTURING, REVIEW);                            *
      *   3 TOTALS BY TYPE OF THE LARGE MOVEMENTS AND SUMMARY.         *
      * EVERY LARGE ITEM IS ALSO WRITTEN TO WCL.CSH.LRGCUR (CSHCLRGM)  *
      * FOR THE CSH DAILY DECISION REPORT.                             *
      * REJECTS: EXTERNAL MOVEMENT WITHOUT A SOURCE REFERENCE          *
      *   (SEV 4, CSH-BR-003), MOVEMENT OF AN UNKNOWN TYPE (SEV 4).    *
      * OUT: RPTOUT -> WCL.CSH.JCSHLRGM.LRGRPT(+1) (133, ASA)          *
      * RULES : CSH-BR-003, WC-NFR-004                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHR7200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MOVE-FILE    ASSIGN TO MOVESRT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-MV.
           SELECT LRG-FILE     ASSIGN TO LRGCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-IN                      PIC X(150).
       FD  LRG-FILE RECORDING MODE F.
       01  LRG-OUT                      PIC X(150).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY CSHCMOVE.
       COPY WCTRDREC.
       COPY CSHCLRGM.
       01  WS-FS-MV                     PIC X(2).
       01  WS-MV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PARM                      PIC X(80).
       01  WS-THR-TXT                   PIC X(15).
       01  WS-THRESHOLD                 PIC S9(13)V99 COMP-3
                                                    VALUE 25000.00.
       01  WS-ABS                       PIC S9(13)V99 COMP-3.
       01  WS-EXTERNAL                  PIC X(1).
       01  WS-DIR                       PIC X(1).
       01  WS-LINE                      PIC X(132).
       01  WS-E-AMT                     PIC ---,---,---,--9.99.
       01  WS-E-CR                      PIC ---,---,---,--9.99.
       01  WS-E-DR                      PIC ---,---,---,--9.99.
       01  WS-E-NET                     PIC ---,---,---,--9.99.
       01  WS-A-NET                     PIC S9(15)V99 COMP-3.
       01  WS-E-THR                     PIC ---,---,---,--9.99.
       01  WS-CNT.
           05  WS-C-DAY                 PIC 9(7) VALUE 0.
           05  WS-C-EXT                 PIC 9(7) VALUE 0.
           05  WS-C-INT                 PIC 9(7) VALUE 0.
           05  WS-C-RV                  PIC 9(7) VALUE 0.
           05  WS-C-LARGE               PIC 9(7) VALUE 0.
           05  WS-C-AGG                 PIC 9(7) VALUE 0.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-NOREF               PIC 9(7) VALUE 0.
           05  WS-L-CR                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-L-DR                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-ACCT.
           05  WS-A-ACCT                PIC X(10) VALUE SPACES.
           05  WS-A-CR                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-A-DR                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-A-N                   PIC 9(7) VALUE 0.
           05  WS-A-LARGE               PIC 9(7) VALUE 0.
       01  WS-TYPES.
           05  WS-TY-CNT                PIC S9(4) COMP VALUE 0.
           05  WS-TY OCCURS 30 TIMES.
               10  WS-TY-CODE           PIC X(4).
               10  WS-TY-N              PIC 9(7).
               10  WS-TY-AMT            PIC S9(15)V99 COMP-3.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
      *> MOVEMENTS OF THE DAY KEPT FOR THE SECOND PASS (SECTION 1)
       01  WS-KEEP.
           05  WS-K-CNT                 PIC 9(5) VALUE 0.
           05  WS-K-REC OCCURS 5000 TIMES PIC X(150).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHR7200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 0500-THRESHOLD
           OPEN INPUT MOVE-FILE
           OPEN OUTPUT LRG-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MV NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON MOVESRT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CSH' TO RP-APP
           MOVE 'LARGE CASH MOVEMENT REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-READ-MOVES
           PERFORM 2000-LARGE-MOVES
           PERFORM 3000-ACCOUNTS
           PERFORM 4000-TYPE-TOTALS
           PERFORM 8090-RPT-CLOSE
           CLOSE MOVE-FILE LRG-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-C-LARGE TO WS-CTL-COUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       0500-THRESHOLD.
           ACCEPT WS-PARM FROM ENVIRONMENT 'WC_PARM'
           IF WS-PARM(1:7) = 'THRESH='
               MOVE WS-PARM(8:15) TO WS-THR-TXT
               IF FUNCTION TEST-NUMVAL(FUNCTION TRIM(WS-THR-TXT)) = 0
                  AND FUNCTION TRIM(WS-THR-TXT) NOT = SPACES
                   COMPUTE WS-THRESHOLD =
                       FUNCTION NUMVAL(WS-THR-TXT)
               END-IF
           END-IF
           IF WS-THRESHOLD <= 0
               MOVE 25000.00 TO WS-THRESHOLD
           END-IF
           MOVE WS-THRESHOLD TO WS-E-THR
           DISPLAY 'CSHR7200 LARGE MOVEMENT THRESHOLD ' WS-E-THR.
      *> KEEP THE EXTERNAL MOVEMENTS OF THE BUSINESS DATE
       1000-READ-MOVES.
           PERFORM UNTIL WS-MV-EOF = 'Y'
               READ MOVE-FILE INTO CSH-MOVE-REC
                   AT END MOVE 'Y' TO WS-MV-EOF
               END-READ
               IF WS-MV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF MV-VALUE-DATE = RX-BUS-DATE
                       ADD 1 TO WS-C-DAY
                       PERFORM 1100-CLASSIFY
                   END-IF
               END-IF
           END-PERFORM.
       1100-CLASSIFY.
           MOVE 'N' TO WS-EXTERNAL
           EVALUATE MV-TYPE
               WHEN 'TBUY' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'TSEL' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'TCXL' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'ACHD' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'ACHW' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'ACHR' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'CHKD' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'JNLD' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'JNLC' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'WIRE' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'SINT' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'MINT' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'CDIV' MOVE 'Y' TO WS-EXTERNAL
               WHEN 'AFEE' CONTINUE
               WHEN 'SWPI' CONTINUE
               WHEN 'SWPR' CONTINUE
               WHEN 'SWPX' CONTINUE
               WHEN 'MDRL' CONTINUE
               WHEN 'MPAY' CONTINUE
               WHEN 'MPYS' CONTINUE
               WHEN OTHER
                   MOVE 'CSH-BR-003' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE MV-MOVE-ID TO ER-RECORD-KEY
                   MOVE 'MV-TYPE' TO ER-FIELD-NAME
                   MOVE MV-TYPE TO ER-FIELD-VALUE
                   MOVE 'CASH MOVEMENT OF AN UNKNOWN TYPE'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
           END-EVALUATE
           IF MV-STATUS = 'RV'
               ADD 1 TO WS-C-RV
               EXIT PARAGRAPH
           END-IF
           IF WS-EXTERNAL NOT = 'Y'
               ADD 1 TO WS-C-INT
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-C-EXT
           IF MV-SOURCE-APP = SPACES OR MV-SOURCE-REF = SPACES
               ADD 1 TO WS-C-NOREF
               MOVE 'CSH-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE MV-MOVE-ID TO ER-RECORD-KEY
               MOVE 'MV-SOURCE-REF' TO ER-FIELD-NAME
               MOVE MV-ACCOUNT-NO TO ER-FIELD-VALUE
               MOVE 'EXTERNAL MOVEMENT WITHOUT SOURCE REFERENCE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WS-K-CNT >= 5000
               MOVE 'U0108' TO RX-ABEND-CODE
               MOVE 'MORE THAN 5000 EXTERNAL MOVEMENTS IN A DAY'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-K-CNT
           MOVE CSH-MOVE-REC TO WS-K-REC(WS-K-CNT).
       2000-LARGE-MOVES.
           MOVE SPACES TO RP-SECTION
           MOVE WS-THRESHOLD TO WS-E-THR
           STRING 'LARGE MOVEMENTS (ABSOLUTE AMOUNT >= '
                  FUNCTION TRIM(WS-E-THR) ')'
                  DELIMITED BY SIZE INTO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    MOVE ID          TYPE D'
                  '           AMOUNT APP SOURCE REFERENCE     '
                  '   ST'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-K-CNT
               MOVE WS-K-REC(WS-I) TO CSH-MOVE-REC
               MOVE MV-AMOUNT TO WS-ABS
               IF WS-ABS < 0
                   COMPUTE WS-ABS = 0 - WS-ABS
               END-IF
               IF WS-ABS >= WS-THRESHOLD
                   PERFORM 2100-LARGE-LINE
               END-IF
           END-PERFORM
           IF WS-C-LARGE = 0
               MOVE '   NONE - NO MOVEMENT REACHES THE THRESHOLD'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-LARGE-LINE.
           ADD 1 TO WS-C-LARGE
           MOVE MV-AMOUNT TO WS-E-AMT
           IF MV-AMOUNT >= 0
               ADD MV-AMOUNT TO WS-L-CR
           ELSE
               ADD MV-AMOUNT TO WS-L-DR
           END-IF
           MOVE 'C' TO WS-DIR
           IF MV-AMOUNT < 0
               MOVE 'D' TO WS-DIR
           END-IF
           STRING MV-ACCOUNT-NO ' ' MV-MOVE-ID ' ' MV-TYPE ' '
                  WS-DIR ' ' WS-E-AMT ' ' MV-SOURCE-APP ' '
                  MV-SOURCE-REF ' ' MV-STATUS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           INITIALIZE CSH-LARGE-MOVE-REC
           MOVE 'MOVE' TO LM-KIND
           PERFORM 2500-WRITE-ITEM
       2500-WRITE-ITEM.
           MOVE MV-ACCOUNT-NO TO LM-ACCOUNT-NO
           MOVE RX-BUS-DATE   TO LM-BUS-DATE
           MOVE MV-MOVE-ID    TO LM-MOVE-ID
           MOVE MV-TYPE       TO LM-TYPE
           MOVE MV-AMOUNT     TO LM-AMOUNT
           IF MV-AMOUNT >= 0
               MOVE 'C' TO LM-DIRECTION
           ELSE
               MOVE 'D' TO LM-DIRECTION
           END-IF
           MOVE MV-SOURCE-APP TO LM-SOURCE-APP
           MOVE MV-SOURCE-REF TO LM-SOURCE-REF
           MOVE MV-STATUS     TO LM-STATUS
           MOVE WS-THRESHOLD  TO LM-THRESHOLD
           MOVE RX-RUN-ID     TO LM-RUN-ID
           WRITE LRG-OUT FROM CSH-LARGE-MOVE-REC
           ADD 1 TO WS-WRITE-CNT.
       3000-ACCOUNTS.
           MOVE 'ACCOUNT AGGREGATES OF EXTERNAL MOVEMENTS'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT        MOVES          CREDITS'
                  '           DEBITS              NET LARGE FLAG'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE SPACES TO WS-A-ACCT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-K-CNT
               MOVE WS-K-REC(WS-I) TO CSH-MOVE-REC
               IF MV-ACCOUNT-NO NOT = WS-A-ACCT
                   IF WS-A-ACCT NOT = SPACES
                       PERFORM 3100-ACCT-LINE
                   END-IF
                   MOVE MV-ACCOUNT-NO TO WS-A-ACCT
                   MOVE 0 TO WS-A-CR WS-A-DR WS-A-N WS-A-LARGE
                   ADD 1 TO WS-C-ACCT
               END-IF
               ADD 1 TO WS-A-N
               IF MV-AMOUNT >= 0
                   ADD MV-AMOUNT TO WS-A-CR
               ELSE
                   ADD MV-AMOUNT TO WS-A-DR
               END-IF
               MOVE MV-AMOUNT TO WS-ABS
               IF WS-ABS < 0
                   COMPUTE WS-ABS = 0 - WS-ABS
               END-IF
               IF WS-ABS >= WS-THRESHOLD
                   ADD 1 TO WS-A-LARGE
               END-IF
           END-PERFORM
           IF WS-A-ACCT NOT = SPACES
               PERFORM 3100-ACCT-LINE
           END-IF
           IF WS-C-ACCT = 0
               MOVE '   NONE - NO EXTERNAL MOVEMENTS TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3100-ACCT-LINE.
           MOVE WS-A-CR TO WS-E-CR
           MOVE WS-A-DR TO WS-E-DR
           COMPUTE WS-ABS = 0 - WS-A-DR
           MOVE WS-A-N TO RP-E-CNT
           COMPUTE WS-A-NET = WS-A-CR + WS-A-DR
           MOVE WS-A-NET TO WS-E-NET
           STRING WS-A-ACCT ' ' RP-E-CNT ' ' WS-E-CR ' ' WS-E-DR ' '
                  WS-E-NET ' ' WS-A-LARGE
                  DELIMITED BY SIZE INTO RP-TEXT
           IF WS-A-LARGE = 0
              AND (WS-A-CR >= WS-THRESHOLD OR WS-ABS >= WS-THRESHOLD)
               ADD 1 TO WS-C-AGG
               MOVE RP-TEXT TO WS-LINE
               MOVE SPACES TO RP-TEXT
               STRING FUNCTION TRIM(WS-LINE) ' AGG REVIEW'
                      DELIMITED BY SIZE INTO RP-TEXT
               INITIALIZE CSH-LARGE-MOVE-REC
               MOVE WS-A-ACCT   TO LM-ACCOUNT-NO
               MOVE RX-BUS-DATE TO LM-BUS-DATE
               MOVE 'AGG'       TO LM-KIND
               MOVE WS-A-CR     TO LM-DAY-CREDITS LM-AMOUNT
               MOVE WS-A-DR     TO LM-DAY-DEBITS
               IF WS-A-CR >= WS-THRESHOLD
                   MOVE 'C' TO LM-DIRECTION
               ELSE
                   MOVE 'D' TO LM-DIRECTION
                   MOVE WS-A-DR TO LM-AMOUNT
               END-IF
               MOVE WS-THRESHOLD TO LM-THRESHOLD
               MOVE RX-RUN-ID    TO LM-RUN-ID
               WRITE LRG-OUT FROM CSH-LARGE-MOVE-REC
               ADD 1 TO WS-WRITE-CNT
           END-IF
           PERFORM 8020-RPT-DETAIL.
       4000-TYPE-TOTALS.
           PERFORM 4100-COLLECT-TYPES
           MOVE 'LARGE MOVEMENTS BY TYPE' TO RP-SECTION
           MOVE 'TYPE      COUNT               AMOUNT' TO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TY-CNT
               MOVE WS-TY-N(WS-I) TO RP-E-CNT
               MOVE WS-TY-AMT(WS-I) TO WS-E-AMT
               STRING WS-TY-CODE(WS-I) ' ' RP-E-CNT ' ' WS-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE 'SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-THRESHOLD TO WS-E-THR
           STRING 'THRESHOLD                     ' WS-E-THR
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-DAY TO RP-E-CNT
           STRING 'MOVEMENTS VALUED TODAY        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-EXT TO RP-E-CNT
           STRING 'EXTERNAL MOVEMENTS            ' RP-E-CNT
                  '  BUCKET TRANSFERS ' WS-C-INT
                  '  REVERSED ' WS-C-RV
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-LARGE TO RP-E-CNT
           STRING 'LARGE MOVEMENTS               ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-L-CR TO WS-E-CR
           MOVE WS-L-DR TO WS-E-DR
           STRING 'LARGE CREDITS     ' WS-E-CR
                  '  LARGE DEBITS ' WS-E-DR
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-AGG TO RP-E-CNT
           STRING 'ACCOUNTS FLAGGED AGG (REVIEW) ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       4100-COLLECT-TYPES.
           MOVE 0 TO WS-TY-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-K-CNT
               MOVE WS-K-REC(WS-I) TO CSH-MOVE-REC
               MOVE MV-AMOUNT TO WS-ABS
               IF WS-ABS < 0
                   COMPUTE WS-ABS = 0 - WS-ABS
               END-IF
               IF WS-ABS >= WS-THRESHOLD
                   PERFORM 4200-ADD-TYPE
               END-IF
           END-PERFORM.
       4200-ADD-TYPE.
           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > WS-TY-CNT
                      OR WS-TY-CODE(WS-J) = MV-TYPE
               CONTINUE
           END-PERFORM
           IF WS-J > WS-TY-CNT AND WS-TY-CNT < 30
               ADD 1 TO WS-TY-CNT
               MOVE WS-TY-CNT TO WS-J
               MOVE MV-TYPE TO WS-TY-CODE(WS-J)
               MOVE 0 TO WS-TY-N(WS-J) WS-TY-AMT(WS-J)
           END-IF
           IF WS-J <= WS-TY-CNT
               ADD 1 TO WS-TY-N(WS-J)
               ADD MV-AMOUNT TO WS-TY-AMT(WS-J)
           END-IF.
       COPY WCRPTP.
       COPY WCPSTD.
