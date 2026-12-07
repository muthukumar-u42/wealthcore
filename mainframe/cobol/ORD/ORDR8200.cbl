      *================================================================*
      * ORDR8200 - DAILY ORDER DECISION REPORT                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JORDRDEC STEP OD020 (AFTER SORT WCSRDECN). FOR THE ORDERS  *
      * ENTERED ON THE BUSINESS DATE (TRDMAST):                        *
      *   1 SUITABILITY DECISIONS OTHER THAN A CLEAN PASS: WARNING     *
      *     ACKNOWLEDGED (WA), SUPERVISOR OVERRIDE (OV, ORD-BR-038,    *
      *     WITH THE APPROVER), REJECTED (FA -> ORD/SR), WARNING HELD  *
      *     (WH), WITH THE RULES HIT AND THE POST-TRADE CONCENTRATION; *
      *   2 AML SCREEN OUTCOMES OTHER THAN CLEAR (RV REVIEW / BL);     *
      *   3 EVERY ORD REJECT OF THE DAY (CAPTURE EDITS, BUYING POWER,  *
      *     RESTRICTIONS, SUITABILITY, DUPLICATES, ROUTING);           *
      *   4 DECISION SUMMARY BY SUITABILITY RESULT.                    *
      * IN : TRDMAST (KSDS), DECIN (SORTED ORD REJECTS)                *
      * OUT: RPTOUT -> WCL.ORD.JORDRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : ORD-BR-030..038, ORD-BR-015, WC-NFR-004                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDR8200.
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
       01  WS-DECISION                  PIC X(26).
       01  WS-RULES                     PIC X(45).
       01  WS-RULE-PTR                  PIC S9(4) COMP.
       01  WS-E-QTY                     PIC ZZZ,ZZZ,ZZ9.99.
       01  WS-E-PCT                     PIC ZZ9.99.
       01  WS-CNT.
           05  WS-ORD-CNT               PIC 9(7) VALUE 0.
           05  WS-S-PA                  PIC 9(7) VALUE 0.
           05  WS-S-WA                  PIC 9(7) VALUE 0.
           05  WS-S-OV                  PIC 9(7) VALUE 0.
           05  WS-S-FA                  PIC 9(7) VALUE 0.
           05  WS-S-WH                  PIC 9(7) VALUE 0.
           05  WS-S-OTH                 PIC 9(7) VALUE 0.
           05  WS-A-RV                  PIC 9(7) VALUE 0.
           05  WS-A-BL                  PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ORDR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'ORD' TO RP-APP
           MOVE 'DAILY ORDER DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-SUITABILITY
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE TRDMAST-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE ORD-BR-030..038 SUITABILITY RESULT AND OVERRIDE
       1000-SUITABILITY.
           MOVE 'SUITABILITY AND AML DECISIONS ON TODAY''S ORDERS'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ORDER ID         ACCOUNT    SD SYMBOL     '
                  '      QUANTITY SR DECISION                   '
                  'CONC% APPROVER RULES HIT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND TR-ORDER-DATE = RX-BUS-DATE
                  AND TR-REVERSAL-IND NOT = 'Y'
                   ADD 1 TO WS-READ-CNT WS-ORD-CNT
                   PERFORM 1100-ONE-ORDER
               END-IF
           END-PERFORM
           IF WS-S-WA + WS-S-OV + WS-S-FA + WS-S-WH + WS-S-OTH
              + WS-A-RV + WS-A-BL = 0
               MOVE '   NONE - EVERY ORDER PASSED SUITABILITY AND AML'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ONE-ORDER.
           EVALUATE TR-SUIT-RESULT
               WHEN 'PA'
                   ADD 1 TO WS-S-PA
                   MOVE SPACES TO WS-DECISION
               WHEN 'WA'
                   ADD 1 TO WS-S-WA
                   MOVE 'WARNING ACKNOWLEDGED' TO WS-DECISION
               WHEN 'OV'
                   ADD 1 TO WS-S-OV
                   MOVE 'SUPERVISOR OVERRIDE' TO WS-DECISION
               WHEN 'FA'
                   ADD 1 TO WS-S-FA
                   MOVE 'REJECTED - NOT ROUTED' TO WS-DECISION
               WHEN 'WH'
                   ADD 1 TO WS-S-WH
                   MOVE 'HELD - WARNING NOT ACKED' TO WS-DECISION
               WHEN OTHER
                   ADD 1 TO WS-S-OTH
                   MOVE 'NOT EVALUATED' TO WS-DECISION
           END-EVALUATE
           IF WS-DECISION NOT = SPACES
               PERFORM 1200-LINE
           END-IF
           EVALUATE TR-AML-RESULT
               WHEN 'RV'
                   ADD 1 TO WS-A-RV
                   MOVE 'AML REVIEW - CLIENT IN RV' TO WS-DECISION
                   PERFORM 1200-LINE
               WHEN 'BL'
                   ADD 1 TO WS-A-BL
                   MOVE 'AML BLOCKED CLIENT' TO WS-DECISION
                   PERFORM 1200-LINE
           END-EVALUATE.
       1200-LINE.
           MOVE SPACES TO WS-RULES
           MOVE 1 TO WS-RULE-PTR
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > TR-SUIT-HIT-CNT OR WS-I > 5
               STRING TR-SUIT-RULE(WS-I) DELIMITED BY SPACE
                      ' ' DELIMITED BY SIZE
                      INTO WS-RULES WITH POINTER WS-RULE-PTR
               END-STRING
           END-PERFORM
           MOVE TR-ORDER-QTY     TO WS-E-QTY
           MOVE TR-CONC-PCT-POST TO WS-E-PCT
           STRING TR-ORDER-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE ' '
                  TR-SYMBOL ' ' WS-E-QTY ' ' TR-SUIT-RESULT ' '
                  WS-DECISION ' ' WS-E-PCT ' ' TR-APPROVER-ID ' '
                  WS-RULES
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-ORD-CNT TO RP-E-CNT
           STRING 'ORDERS ENTERED TODAY             ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-S-PA TO RP-E-CNT
           STRING '  SUITABILITY PASSED (PA)        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-S-WA TO RP-E-CNT
           STRING '  WARNING ACKNOWLEDGED (WA)      ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-S-OV TO RP-E-CNT
           STRING '  SUPERVISOR OVERRIDE (OV)       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-S-FA TO RP-E-CNT
           STRING '  REJECTED (FA)                  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-S-WH TO RP-E-CNT
           STRING '  WARNING HELD (WH)              ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-RV TO RP-E-CNT
           STRING 'AML REVIEW (RV)                  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-BL TO RP-E-CNT
           STRING 'AML BLOCKED (BL)                 ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'ORD REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-ORD-CNT + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
