      *================================================================*
      * GLXB2000 - SUBLEDGER POSTING ENGINE (TEMPLATE JOURNALS)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JGLXPOST (PARM = SUBLEDGER CODE, E.G. TRD / STL / ADV).     *
      * INPUT POSTIN IS A CONCATENATION OF POSTING-REQUEST GENERATIONS; *
      * EACH HD..TL SEGMENT IS ONE PRODUCER RUN. SEGMENTS ALREADY       *
      * POSTED (GLXPOSTD CONTROL) ARE SKIPPED, SO RE-READING A          *
      * GENERATION IS HARMLESS.                                         *
      * PASS 1 (VALIDATE): TRAILER COUNT CHECK, TEMPLATE RESOLUTION     *
      *   (EVENT,PRODUCT,CAPACITY) -> (EVENT,PRODUCT,' ') ->            *
      *   (EVENT,'ZZ',' '); NO TEMPLATE -> SUSPENSE 2900-00 'NO-TPL';   *
      *   AMOUNT ROLES; REVERSALS SWAP DR/CR; ACCOUNTS MUST BE OPEN;    *
      *   EVERY REQUEST AND THE BATCH MUST BALANCE.                     *
      * ANY FAILURE -> THE WHOLE BATCH IS REJECTED, NOTHING POSTED, RC 8*
      * PASS 2 (POST): JOURNAL ID J+YYMMDD+APP+SEQ, JOURNAL LINES TO    *
      *   JOURNAL(+1), GL BALANCES UPDATED, TRADE GLX SECTION + GLX JP  *
      *   STAMP, SEGMENTS RECORDED AS POSTED.                           *
      * RULES : GLX-BR-001..004, GLX-BR-010..013, CTR-BR-021           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. GLXB2000.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT POSTIN-FILE  ASSIGN TO POSTIN
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-IN.
           SELECT TPL-FILE     ASSIGN TO GLXTPL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TPF-KEY FILE STATUS IS WS-FS-TP.
           SELECT COA-FILE     ASSIGN TO GLXCOA
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS COF-KEY FILE STATUS IS WS-FS-CO.
           SELECT BAL-FILE     ASSIGN TO GLXBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS GBF-KEY FILE STATUS IS WS-FS-GB.
           SELECT POSTD-FILE   ASSIGN TO GLXPOSTD
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PDF-KEY FILE STATUS IS WS-FS-PD.
           SELECT OPTIONAL ACCT-FILE ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT JRNL-FILE    ASSIGN TO JOURNAL
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  POSTIN-FILE RECORDING MODE F.
       01  POSTIN-REC                   PIC X(250).
       FD  TPL-FILE.
       01  TPF-REC.
           05  TPF-KEY                  PIC X(11).
           05  FILLER                   PIC X(289).
       FD  COA-FILE.
       01  COF-REC.
           05  COF-KEY                  PIC X(10).
           05  FILLER                   PIC X(140).
       FD  BAL-FILE.
       01  GBF-REC.
           05  GBF-KEY                  PIC X(22).
           05  FILLER                   PIC X(128).
       FD  POSTD-FILE.
       01  PDF-REC.
           05  PDF-KEY                  PIC X(24).
           05  FILLER                   PIC X(56).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  JRNL-FILE RECORDING MODE F.
       01  JRNL-REC                     PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-AC                     PIC X(2).
       01  WS-BR-CC                     PIC X(6).
       01  WS-FS-IN                     PIC X(2).
       01  WS-FS-TP                     PIC X(2).
       01  WS-FS-CO                     PIC X(2).
       01  WS-FS-GB                     PIC X(2).
       01  WS-FS-PD                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-APP                       PIC X(3).
       01  WS-SKIP-SEG                  PIC X(1) VALUE 'N'.
       01  WS-IN-SEG                    PIC X(1) VALUE 'N'.
       01  WS-SEG-RUN                   PIC X(16).
       01  WS-SEG-FILE                  PIC X(8).
       01  WS-SEG-CNT                   PIC 9(9).
       01  WS-BAD                       PIC X(1) VALUE 'N'.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-R                         PIC S9(4) COMP.
       01  WS-AMT                       PIC S9(13)V99 COMP-3.
       01  WS-REQ-DR                    PIC S9(15)V99 COMP-3.
       01  WS-REQ-CR                    PIC S9(15)V99 COMP-3.
       01  WS-BAT-DR                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-BAT-CR                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-BATCH-ID                  PIC X(16).
       01  WS-PERIOD                    PIC 9(6).
       01  WS-DRCR                      PIC X(1).
       01  WS-E-AMT                     PIC -ZZZ,ZZZ,ZZZ,ZZ9.99.
      *    VALIDATED REQUESTS AND THEIR JOURNAL LINES (PASS 1 -> 2)
       01  WS-REQS.
           05  WS-REQ-CNT               PIC S9(4) COMP VALUE 0.
           05  WS-REQ OCCURS 2000 TIMES.
               10  WS-RQ-TRADE          PIC X(20).
               10  WS-RQ-REF            PIC X(20).
               10  WS-RQ-ORIG-DATE      PIC 9(8).
               10  WS-RQ-TPL            PIC X(16).
               10  WS-RQ-SRC            PIC X(3).
               10  WS-RQ-FIRST          PIC S9(4) COMP.
               10  WS-RQ-LAST           PIC S9(4) COMP.
       01  WS-LINES.
           05  WS-LN-CNT                PIC S9(4) COMP VALUE 0.
           05  WS-LN OCCURS 9000 TIMES.
               10  WS-LN-ACCT           PIC X(10).
               10  WS-LN-CC             PIC X(6).
               10  WS-LN-DRCR           PIC X(1).
               10  WS-LN-AMT            PIC S9(13)V99 COMP-3.
       01  WS-SEGS.
           05  WS-SG-CNT                PIC S9(4) COMP VALUE 0.
           05  WS-SG OCCURS 200 TIMES.
               10  WS-SG-RUN            PIC X(16).
               10  WS-SG-FILE           PIC X(8).
               10  WS-SG-REQS           PIC 9(9).
       COPY GLXCPOST.
       COPY GLXCTPL.
       COPY GLXCCOA.
       COPY GLXCBAL.
       COPY GLXCPSTD.
       COPY GLXCJRNL.
       COPY WCTRDREC.
       COPY WCSEQLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'GLXB2000' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           MOVE RX-PARM(1:3) TO WS-APP
           IF WS-APP = SPACES
               MOVE 'TRD' TO WS-APP
           END-IF
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           OPEN INPUT POSTIN-FILE TPL-FILE COA-FILE
           OPEN I-O BAL-FILE POSTD-FILE TRDMAST-FILE
           OPEN INPUT ACCT-FILE
           OPEN OUTPUT JRNL-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-IN NOT = '00' OR WS-FS-TP NOT = '00' OR
              WS-FS-GB NOT = '00' OR WS-FS-PD NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON POSTIN/GLXTPL/GLXBAL/GLXPOSTD'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-PASS1 UNTIL END-OF-INPUT
           IF WS-IN-SEG = 'Y'
               MOVE 'GLX-BR-001' TO ER-RULE-ID
               MOVE 'POSTING SEGMENT WITHOUT A TRAILER' TO ER-MESSAGE
               PERFORM 1900-BATCH-ERROR
           END-IF
           IF WS-BAT-DR NOT = WS-BAT-CR
               MOVE 'GLX-BR-001' TO ER-RULE-ID
               MOVE 'BATCH DEBITS NOT EQUAL TO CREDITS' TO ER-MESSAGE
               PERFORM 1900-BATCH-ERROR
           END-IF
           EVALUATE TRUE
               WHEN WS-BAD = 'Y'
                   DISPLAY 'GLXB2000 BATCH REJECTED WHOLE - NO POSTING'
               WHEN WS-REQ-CNT = 0
                   DISPLAY 'GLXB2000 NOTHING NEW TO POST FOR ' WS-APP
                   PERFORM 2900-MARK-SEGMENTS
               WHEN OTHER
                   PERFORM 2000-PASS2
           END-EVALUATE
           CLOSE POSTIN-FILE TPL-FILE COA-FILE BAL-FILE POSTD-FILE
                 TRDMAST-FILE JRNL-FILE REJECT-FILE AUDHIST-FILE
                 ACCT-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
      * PASS 1 - READ, RESOLVE, VALIDATE                               *
      *----------------------------------------------------------------*
       1000-PASS1.
           READ POSTIN-FILE
               AT END MOVE 'Y' TO WS-EOF
           END-READ
           IF END-OF-INPUT
               EXIT PARAGRAPH
           END-IF
           EVALUATE POSTIN-REC(1:2)
               WHEN 'HD'
                   PERFORM 1100-SEGMENT-START
               WHEN 'TL'
                   PERFORM 1200-SEGMENT-END
               WHEN OTHER
                   IF WS-SKIP-SEG = 'N'
                       ADD 1 TO WS-READ-CNT WS-SEG-CNT
                       MOVE POSTIN-REC TO GLX-POST-REQ
                       PERFORM 1300-RESOLVE
                   END-IF
           END-EVALUATE.
       1100-SEGMENT-START.
           MOVE POSTIN-REC TO WC-FILHDR-REC
           MOVE 'Y' TO WS-IN-SEG
           MOVE 0 TO WS-SEG-CNT
           MOVE FH-RUN-ID  TO WS-SEG-RUN PX-SOURCE-RUN-ID
           MOVE FH-FILE-ID TO WS-SEG-FILE PX-FILE-ID
           MOVE PX-KEY TO PDF-KEY
           READ POSTD-FILE
               INVALID KEY MOVE 'N' TO WS-SKIP-SEG
               NOT INVALID KEY
                   MOVE 'Y' TO WS-SKIP-SEG
                   DISPLAY 'GLXB2000 SKIP ALREADY POSTED ' WS-SEG-RUN
           END-READ.
      *> RULE GLX-BR-001 TRAILER COUNT MUST MATCH
       1200-SEGMENT-END.
           MOVE POSTIN-REC TO WC-FILHDR-REC
           MOVE 'N' TO WS-IN-SEG
           IF WS-SKIP-SEG = 'Y'
               MOVE 'N' TO WS-SKIP-SEG
               EXIT PARAGRAPH
           END-IF
           IF FH-REC-COUNT NOT = WS-SEG-CNT
               MOVE 'GLX-BR-001' TO ER-RULE-ID
               STRING 'TRAILER COUNT MISMATCH IN SEGMENT ' WS-SEG-RUN
                   DELIMITED BY SIZE INTO ER-MESSAGE
               PERFORM 1900-BATCH-ERROR
           END-IF
           IF WS-SG-CNT < 200
               ADD 1 TO WS-SG-CNT
               MOVE WS-SEG-RUN  TO WS-SG-RUN(WS-SG-CNT)
               MOVE WS-SEG-FILE TO WS-SG-FILE(WS-SG-CNT)
               MOVE WS-SEG-CNT  TO WS-SG-REQS(WS-SG-CNT)
           END-IF.
      *> RULE GLX-BR-004 TEMPLATE RESOLUTION WITH FALLBACK
       1300-RESOLVE.
           IF WS-REQ-CNT >= 2000
               MOVE 'GLX-BR-013' TO ER-RULE-ID
               MOVE 'BATCH LIMIT 2000 REQUESTS EXCEEDED' TO ER-MESSAGE
               PERFORM 1900-BATCH-ERROR
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-REQ-CNT
           MOVE WS-REQ-CNT TO WS-R
           MOVE GP-TRADE-ID   TO WS-RQ-TRADE(WS-R)
           MOVE GP-SOURCE-REF TO WS-RQ-REF(WS-R)
           MOVE GP-ORIG-DATE  TO WS-RQ-ORIG-DATE(WS-R)
           MOVE GP-SOURCE-APP TO WS-RQ-SRC(WS-R)
           COMPUTE WS-RQ-FIRST(WS-R) = WS-LN-CNT + 1
           MOVE GP-EVENT    TO TP-EVENT
           MOVE GP-PRODUCT  TO TP-PRODUCT
           MOVE GP-CAPACITY TO TP-CAPACITY
           PERFORM 1310-READ-TPL
           IF WS-FS-TP NOT = '00'
               MOVE ' ' TO TP-CAPACITY
               PERFORM 1310-READ-TPL
           END-IF
           IF WS-FS-TP NOT = '00'
               MOVE 'ZZ' TO TP-PRODUCT
               PERFORM 1310-READ-TPL
           END-IF
           IF WS-FS-TP NOT = '00'
               PERFORM 1350-SUSPENSE
           ELSE
               MOVE TP-TEMPLATE-ID TO WS-RQ-TPL(WS-R)
               PERFORM 1400-LINES
           END-IF
           MOVE WS-LN-CNT TO WS-RQ-LAST(WS-R)
           PERFORM 1500-CHECK-REQUEST.
       1310-READ-TPL.
           MOVE TP-KEY TO TPF-KEY
           READ TPL-FILE INTO GLX-TEMPLATE-REC
               INVALID KEY CONTINUE
           END-READ.
      *    NO TEMPLATE: NET TO SUSPENSE BOTH SIDES SO IT IS VISIBLE
       1350-SUSPENSE.
           MOVE 'NO-TPL' TO WS-RQ-TPL(WS-R)
           MOVE 'GLX-BR-004' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE GP-TRADE-ID TO ER-RECORD-KEY
           MOVE 'EVENT' TO ER-FIELD-NAME
           MOVE GP-EVENT TO ER-FIELD-VALUE
           MOVE 'NO TEMPLATE - POSTED TO SUSPENSE 2900-00 (NO-TPL)'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT
           MOVE GP-AMT-PRINCIPAL TO WS-AMT
           IF WS-AMT < 0
               COMPUTE WS-AMT = 0 - WS-AMT
           END-IF
           MOVE '2900-00' TO TP-GL-ACCT(1)
           MOVE 'D' TO WS-DRCR
           PERFORM 1450-ADD-LINE-S
           MOVE 'C' TO WS-DRCR
           PERFORM 1450-ADD-LINE-S.
       1400-LINES.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > TP-LINE-CNT
               EVALUATE TP-AMT-ROLE(WS-I)
                   WHEN 'PRIN' MOVE GP-AMT-PRINCIPAL TO WS-AMT
                   WHEN 'AI  ' MOVE GP-AMT-AI TO WS-AMT
                   WHEN 'PRAI' COMPUTE WS-AMT =
                                   GP-AMT-PRINCIPAL + GP-AMT-AI
                   WHEN 'COMM' MOVE GP-AMT-COMM TO WS-AMT
                   WHEN 'SEC ' MOVE GP-AMT-SEC TO WS-AMT
                   WHEN 'TAF ' MOVE GP-AMT-TAF TO WS-AMT
                   WHEN 'FEES' COMPUTE WS-AMT = GP-AMT-SEC
                                   + GP-AMT-TAF + GP-AMT-OTHER
                   WHEN 'NET ' MOVE GP-AMT-NET TO WS-AMT
                   WHEN 'OTHR' MOVE GP-AMT-OTHER TO WS-AMT
                   WHEN 'ALT ' MOVE GP-AMT-ALT TO WS-AMT
                   WHEN 'DIFF' COMPUTE WS-AMT =
                                   GP-AMT-PRINCIPAL - GP-AMT-ALT
                   WHEN OTHER
                       MOVE 0 TO WS-AMT
                       MOVE 'GLX-BR-004' TO ER-RULE-ID
                       MOVE 'UNKNOWN AMOUNT ROLE IN TEMPLATE'
                         TO ER-MESSAGE
                       PERFORM 1900-BATCH-ERROR
               END-EVALUATE
               MOVE TP-DRCR(WS-I) TO WS-DRCR
      *        NEGATIVE AMOUNT (E.G. A BUY-IN GAIN) POSTS ON THE OTHER SIDE
               IF WS-AMT < 0
                   COMPUTE WS-AMT = 0 - WS-AMT
                   PERFORM 1460-SWAP
               END-IF
      *> RULE CTR-BR-021 A REVERSAL IS THE SAME ACCOUNTS, OPPOSITE SIDES
               IF GP-REVERSAL-IND = 'Y'
                   PERFORM 1460-SWAP
               END-IF
               IF WS-AMT NOT = 0
                   PERFORM 1450-ADD-LINE
               END-IF
           END-PERFORM.
       1450-ADD-LINE.
           ADD 1 TO WS-LN-CNT
           MOVE TP-GL-ACCT(WS-I) TO WS-LN-ACCT(WS-LN-CNT)
           IF TP-CC-RULE(WS-I) = 'B'
               MOVE GP-COST-CTR TO WS-LN-CC(WS-LN-CNT)
               IF GP-COST-CTR = '000000' OR GP-COST-CTR = SPACES
                   PERFORM 1455-TRADE-BRANCH
                   MOVE WS-BR-CC TO WS-LN-CC(WS-LN-CNT)
               END-IF
           ELSE
               MOVE '000000' TO WS-LN-CC(WS-LN-CNT)
           END-IF
           MOVE WS-DRCR TO WS-LN-DRCR(WS-LN-CNT)
           MOVE WS-AMT  TO WS-LN-AMT(WS-LN-CNT)
           PERFORM 1470-CHECK-ACCOUNT.
      *> RULE GLX-BR-002 RULE B = THE BRANCH OF THE TRADE'S ACCOUNT WHEN
      *> THE PRODUCER SENT NO COST CENTRE (STL/CSH/CANCEL REQUESTS)
       1455-TRADE-BRANCH.
           MOVE '000000' TO WS-BR-CC
           IF GP-TRADE-ID = SPACES OR WS-FS-AC NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE GP-TRADE-ID TO TMF-KEY
           READ TRDMAST-FILE
               INVALID KEY EXIT PARAGRAPH
           END-READ
           MOVE TMF-REC(177:10) TO ACF-KEY
           READ ACCT-FILE
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF ACF-REC(169:6) NOT = SPACES
               MOVE ACF-REC(169:6) TO WS-BR-CC
           END-IF.
       1450-ADD-LINE-S.
           ADD 1 TO WS-LN-CNT
           MOVE '2900-00' TO WS-LN-ACCT(WS-LN-CNT)
           MOVE '000000'  TO WS-LN-CC(WS-LN-CNT)
           MOVE WS-DRCR   TO WS-LN-DRCR(WS-LN-CNT)
           MOVE WS-AMT    TO WS-LN-AMT(WS-LN-CNT).
       1460-SWAP.
           IF WS-DRCR = 'D'
               MOVE 'C' TO WS-DRCR
           ELSE
               MOVE 'D' TO WS-DRCR
           END-IF.
      *> RULE GLX-BR-002 ACCOUNT MUST EXIST AND BE OPEN
       1470-CHECK-ACCOUNT.
           MOVE WS-LN-ACCT(WS-LN-CNT) TO COF-KEY
           READ COA-FILE INTO GLX-COA-REC
               INVALID KEY
                   MOVE 'GLX-BR-002' TO ER-RULE-ID
                   STRING 'GL ACCOUNT NOT IN COA ' COF-KEY
                       DELIMITED BY SIZE INTO ER-MESSAGE
                   PERFORM 1900-BATCH-ERROR
                   EXIT PARAGRAPH
           END-READ
           IF CO-STATUS NOT = 'OPEN'
               MOVE 'GLX-BR-002' TO ER-RULE-ID
               STRING 'GL ACCOUNT NOT OPEN ' COF-KEY
                   DELIMITED BY SIZE INTO ER-MESSAGE
               PERFORM 1900-BATCH-ERROR
           END-IF.
      *> RULE GLX-BR-001 EACH REQUEST BALANCES TO THE CENT
       1500-CHECK-REQUEST.
           MOVE 0 TO WS-REQ-DR WS-REQ-CR
           PERFORM VARYING WS-J FROM WS-RQ-FIRST(WS-R) BY 1
                   UNTIL WS-J > WS-RQ-LAST(WS-R)
               IF WS-LN-DRCR(WS-J) = 'D'
                   ADD WS-LN-AMT(WS-J) TO WS-REQ-DR
               ELSE
                   ADD WS-LN-AMT(WS-J) TO WS-REQ-CR
               END-IF
           END-PERFORM
           ADD WS-REQ-DR TO WS-BAT-DR
           ADD WS-REQ-CR TO WS-BAT-CR
           IF WS-REQ-DR NOT = WS-REQ-CR
               MOVE 'GLX-BR-001' TO ER-RULE-ID
               MOVE GP-TRADE-ID TO ER-RECORD-KEY
               MOVE WS-REQ-DR TO WS-E-AMT
               STRING 'REQUEST ' GP-EVENT ' UNBALANCED DR ' WS-E-AMT
                   DELIMITED BY SIZE INTO ER-MESSAGE
               PERFORM 1900-BATCH-ERROR
           END-IF.
       1900-BATCH-ERROR.
           MOVE 'Y' TO WS-BAD
           MOVE 8 TO ER-SEVERITY
           PERFORM 9200-WRITE-REJECT.
      *----------------------------------------------------------------*
      * PASS 2 - POST THE VALIDATED BATCH                              *
      *----------------------------------------------------------------*
      *> RULE GLX-BR-012 JOURNAL ID J + YYMMDD + APP + 5-DIGIT SEQUENCE
       2000-PASS2.
           MOVE 'GLX'       TO SQP-APP
           MOVE SPACES TO SQP-NAME WS-BATCH-ID
           STRING 'JRNL' WS-APP DELIMITED BY SIZE INTO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           STRING 'J' RX-BUS-DATE(3:6) WS-APP SQP-VALUE(5:5)
               DELIMITED BY SIZE INTO WS-BATCH-ID
           PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > WS-REQ-CNT
               PERFORM 2100-POST-REQUEST
           END-PERFORM
           PERFORM 2900-MARK-SEGMENTS
           MOVE WS-BAT-DR TO WS-E-AMT
           DISPLAY 'GLXB2000 BATCH ' WS-BATCH-ID ' REQUESTS '
                   WS-REQ-CNT ' LINES ' WS-LN-CNT ' DR=CR ' WS-E-AMT
           MOVE WS-LN-CNT TO WS-CTL-COUNT
           MOVE WS-BAT-DR TO WS-CTL-AMOUNT.
       2100-POST-REQUEST.
           PERFORM VARYING WS-J FROM WS-RQ-FIRST(WS-R) BY 1
                   UNTIL WS-J > WS-RQ-LAST(WS-R)
               INITIALIZE GLX-JOURNAL-LINE
               MOVE WS-BATCH-ID          TO JL-JOURNAL-ID
               MOVE WS-J                 TO JL-LINE-NO
               MOVE RX-BUS-DATE          TO JL-POST-DATE
               MOVE WS-RQ-ORIG-DATE(WS-R) TO JL-ORIG-DATE
               MOVE WS-PERIOD            TO JL-PERIOD
               MOVE WS-RQ-SRC(WS-R)      TO JL-SOURCE-APP
               MOVE WS-RQ-TPL(WS-R)      TO JL-TEMPLATE-ID
               MOVE WS-RQ-TRADE(WS-R)    TO JL-TRADE-ID
               MOVE WS-RQ-REF(WS-R)      TO JL-SOURCE-REF
               MOVE WS-LN-ACCT(WS-J)     TO JL-GL-ACCT
               MOVE WS-LN-CC(WS-J)       TO JL-COST-CTR
               MOVE WS-LN-DRCR(WS-J)     TO JL-DRCR
               MOVE WS-LN-AMT(WS-J)      TO JL-AMOUNT
               MOVE RX-RUN-ID            TO JL-RUN-ID
               WRITE JRNL-REC FROM GLX-JOURNAL-LINE
               ADD 1 TO WS-WRITE-CNT
               PERFORM 2200-BALANCE
               MOVE WS-LN-AMT(WS-J) TO WS-E-AMT
               DISPLAY 'GLXB2000 ' WS-BATCH-ID ' ' JL-GL-ACCT ' '
                       JL-DRCR ' ' WS-E-AMT ' ' JL-TRADE-ID
           END-PERFORM
           PERFORM 2300-TRADE-UPDATE.
       2200-BALANCE.
           MOVE WS-LN-ACCT(WS-J) TO GB-GL-ACCT
           MOVE WS-LN-CC(WS-J)   TO GB-COST-CTR
           MOVE WS-PERIOD        TO GB-PERIOD
           MOVE GB-KEY TO GBF-KEY
           READ BAL-FILE INTO GLX-BALANCE-REC
               INVALID KEY
                   INITIALIZE GLX-BALANCE-REC
                   MOVE WS-LN-ACCT(WS-J) TO GB-GL-ACCT
                   MOVE WS-LN-CC(WS-J)   TO GB-COST-CTR
                   MOVE WS-PERIOD        TO GB-PERIOD
                   MOVE GLX-BALANCE-REC TO GBF-REC
                   WRITE GBF-REC
           END-READ
           IF WS-LN-DRCR(WS-J) = 'D'
               ADD WS-LN-AMT(WS-J) TO GB-DR-TOTAL
           ELSE
               ADD WS-LN-AMT(WS-J) TO GB-CR-TOTAL
           END-IF
           COMPUTE GB-CLOSING = GB-OPENING + GB-DR-TOTAL - GB-CR-TOTAL
           MOVE RX-BUS-DATE TO GB-LAST-POST-DATE
           MOVE GLX-BALANCE-REC TO GBF-REC
           REWRITE GBF-REC.
       2300-TRADE-UPDATE.
           MOVE WS-RQ-TRADE(WS-R) TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF TR-JE-BATCH-ID NOT = WS-BATCH-ID
               MOVE WS-BATCH-ID TO TR-JE-BATCH-ID
               MOVE RX-BUS-DATE TO TR-JE-POST-DATE
               MOVE 0 TO TR-JE-CNT TR-JE-DR-TOTAL TR-JE-CR-TOTAL
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 8
                   INITIALIZE TR-JE-LINE(WS-I)
               END-PERFORM
               MOVE 'GLX' TO SP-STAGE
               MOVE 'JP'  TO SP-NEW-STATUS
               MOVE 1 TO WS-CTL-COUNT
               MOVE 0 TO WS-CTL-AMOUNT
               PERFORM 9100-STAMP-RECORD
           END-IF
           PERFORM VARYING WS-J FROM WS-RQ-FIRST(WS-R) BY 1
                   UNTIL WS-J > WS-RQ-LAST(WS-R)
               IF TR-JE-CNT < 8
                   ADD 1 TO TR-JE-CNT
                   MOVE WS-LN-ACCT(WS-J) TO TR-JE-GL-ACCT(TR-JE-CNT)
                   MOVE WS-LN-DRCR(WS-J) TO TR-JE-DRCR(TR-JE-CNT)
                   MOVE WS-LN-AMT(WS-J)  TO TR-JE-AMOUNT(TR-JE-CNT)
                   MOVE WS-LN-CC(WS-J)   TO TR-JE-COST-CTR(TR-JE-CNT)
               END-IF
               IF WS-LN-DRCR(WS-J) = 'D'
                   ADD WS-LN-AMT(WS-J) TO TR-JE-DR-TOTAL
               ELSE
                   ADD WS-LN-AMT(WS-J) TO TR-JE-CR-TOTAL
               END-IF
           END-PERFORM
           REWRITE TMF-REC FROM WC-TRADE-RECORD.
       2900-MARK-SEGMENTS.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SG-CNT
               INITIALIZE GLX-POSTED-REC
               MOVE WS-SG-RUN(WS-I)  TO PX-SOURCE-RUN-ID
               MOVE WS-SG-FILE(WS-I) TO PX-FILE-ID
               MOVE WS-BATCH-ID      TO PX-BATCH-ID
               MOVE RX-BUS-DATE      TO PX-POST-DATE
               MOVE WS-SG-REQS(WS-I) TO PX-REQ-COUNT
               MOVE GLX-POSTED-REC TO PDF-REC
               WRITE PDF-REC
                   INVALID KEY CONTINUE
               END-WRITE
           END-PERFORM.
       COPY WCPSTD.
