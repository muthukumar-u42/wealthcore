      *================================================================*
      * CSHB5300 - CHECK ISSUE                                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHCHEK STEP CK020 (EOD WHEN checks.yaml IS LANDED).      *
      * PER REQUEST (CSHCCHEK, WCFILHDR FRAMED, FROM CS08):            *
      *  REPLAY  REQUEST ID ALREADY IN THE CHECK LOG -> SKIPPED        *
      *  CSH-BR-003 AMOUNT > 0, ACCOUNT KNOWN, PAYEE NAME PRESENT,    *
      *          PAYEE TYPE O (OWNER) OR T (THIRD PARTY), DELIVERY    *
      *          M (MAIL TO ADDRESS OF RECORD) / P (PICK-UP) /        *
      *          O (OVERNIGHT)                                         *
      *  CSH-BR-030 ACCOUNT OPEN, NO ACTIVE RST-CIP / RST-OFAC /      *
      *          RST-LEGL, AMOUNT <= AVAILABLE (CSH-BR-001: CASH      *
      *          CREDIT + SWEEP - PENDING DEBITS)                      *
      *  CSH-BR-032 THIRD-PARTY PAYEE: SIGNED LOA REFERENCE, MAKER    *
      *          AND A DIFFERENT CHECKER, AML REVIEW FLAG Y WHEN THE  *
      *          ACCOUNT AML RATING IS HIGH                            *
      *  CSH-BR-034 IRA ACCOUNT: DISTRIBUTION CODE DN (AGE 60+) OR DE *
      * POSTING: FREE CASH FIRST, THEN SWEEP REDEMPTION; MOVEMENT     *
      * CHKD (BUCKET C, NEGATIVE). CHECK NUMBER FROM WCSU0040 CSH     *
      * CHECKNO. EVERY REQUEST IS LOGGED (IS / RJ) IN                 *
      * WCL.CSH.CHECKS.KSDS; ISSUED CHECKS GO TO THE REGISTER &&CHKRAW*
      * (SORTED BY CHECK NUMBER, CSHSCHKR, INTO CHKREG).              *
      * RESTART: FROM THE TOP (LOGGED REQUESTS ARE SKIPPED).           *
      * IN: CHKIN  READ: CLIACCT  I-O: CSHBAL, CHKLOG                  *
      * OUT: MOVES(+1), CHKRAW. RC 4 = AT LEAST ONE REQUEST REJECTED.  *
      * RULES : CSH-BR-001, CSH-BR-003, CSH-BR-030, CSH-BR-032,       *
      *         CSH-BR-034, WC-TRC-002                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB5300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CHK-FILE     ASSIGN TO CHKIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT LOG-FILE     ASSIGN TO CHKLOG
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CKF-KEY FILE STATUS IS WS-FS-CK.
           SELECT MOVE-FILE    ASSIGN TO MOVES
               ORGANIZATION IS SEQUENTIAL.
           SELECT REG-FILE     ASSIGN TO CHKRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CHK-FILE RECORDING MODE F.
       01  CHK-REC                      PIC X(200).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  LOG-FILE.
       01  CKF-REC.
           05  CKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-OUT                     PIC X(150).
       FD  REG-FILE RECORDING MODE F.
       01  REG-OUT                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-CK                     PIC X(2).
       01  WS-CHK-EOF                   PIC X(1) VALUE 'N'.
       01  WS-OK                        PIC X(1).
           88  REQ-OK                       VALUE 'Y'.
       01  WS-RULE                      PIC X(12).
       01  WS-FIELD                     PIC X(30).
       01  WS-VALUE                     PIC X(40).
       01  WS-MSG                       PIC X(120).
       01  WS-APPROVAL                  PIC X(4).
       01  WS-AMT                       PIC S9(13)V99 COMP-3.
       01  WS-AVAIL                     PIC S9(13)V99 COMP-3.
       01  WS-REDEEM                    PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-R                         PIC 9(4) COMP.
       01  WS-RST-HIT                   PIC X(8).
       01  WS-CHECK-NO                  PIC 9(10).
       01  WS-MOVE-ID                   PIC X(16).
       01  WS-MV-CNT                    PIC 9(9) VALUE 0.
       01  WS-MV-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-CNT-ISSUED                PIC 9(7) VALUE 0.
       01  WS-CNT-REJECTED              PIC 9(7) VALUE 0.
       01  WS-CNT-REPLAY                PIC 9(7) VALUE 0.
       01  WS-CNT-THIRD                 PIC 9(7) VALUE 0.
       01  WS-ISSUED-AMT                PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-CLIENT                    PIC X(10).
       01  WS-ACCT-TYPE                 PIC X(2).
       01  WS-ACCT-STATUS               PIC X(8).
       01  WS-ACCT-AGE                  PIC 9(3).
       01  WS-AML                       PIC X(4).
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY CSHCCHEK.
       COPY CSHCCHKLOG.
       COPY CSHCCHKREG.
       COPY WCSEQLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB5300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CHK-FILE ACCT-FILE
           OPEN I-O BAL-FILE LOG-FILE
           OPEN OUTPUT MOVE-FILE REG-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CB NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-CK NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL, CLIACCT OR CHKLOG'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM 1100-READ-HEADER
           PERFORM UNTIL WS-CHK-EOF = 'Y'
               PERFORM 1200-READ-NEXT
               IF WS-CHK-EOF NOT = 'Y'
                   PERFORM 2000-ONE-REQUEST
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           MOVE WS-ISSUED-AMT TO WS-ED-AMT
           DISPLAY 'CSHB5300 TOTALS ISSUED ' WS-CNT-ISSUED
                   ' THIRD-PARTY ' WS-CNT-THIRD
                   ' REJECTED ' WS-CNT-REJECTED
                   ' REPLAYED ' WS-CNT-REPLAY
                   ' AMOUNT ' WS-ED-AMT
           CLOSE CHK-FILE ACCT-FILE BAL-FILE LOG-FILE MOVE-FILE
                 REG-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE WC-TRC-002 CHECK FILE HEADER/TRAILER
       1100-READ-HEADER.
           READ CHK-FILE
               AT END MOVE 'Y' TO WS-CHK-EOF
           END-READ
           MOVE CHK-REC(1:160) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'CHECKS'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-NEXT.
           READ CHK-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'CHKIN ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF CHK-REC(1:2) = 'TL'
               MOVE CHK-REC(1:160) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-CHK-EOF
           ELSE
               MOVE CHK-REC TO CSH-CHECK-REQ
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '        TO FH-CTL-FUNCTION
               MOVE CR-AMOUNT     TO FH-CTL-AMOUNT
               MOVE CR-REQUEST-ID TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
       2000-ONE-REQUEST.
           MOVE CR-REQUEST-ID TO CKF-KEY
           READ LOG-FILE INTO CSH-CHECK-LOG
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-CK = '00'
               ADD 1 TO WS-CNT-REPLAY
               DISPLAY 'CSHB5300 RESULT ' CR-REQUEST-ID ' REPLAY '
                       CK-STATUS ' ' CK-RULE-ID
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-OK
           MOVE 0 TO WS-CHECK-NO
           MOVE SPACES TO WS-RULE WS-FIELD WS-VALUE WS-MSG
                          WS-APPROVAL WS-MOVE-ID
           PERFORM 3000-BASIC-CHECKS
           IF REQ-OK
               PERFORM 3200-RESTRICTIONS
           END-IF
           IF REQ-OK
               PERFORM 3400-PAYEE-APPROVAL
           END-IF
           IF REQ-OK
               PERFORM 3600-IRA-RULES
           END-IF
           IF REQ-OK
               PERFORM 4000-ISSUE
           END-IF
           IF REQ-OK
               ADD 1 TO WS-CNT-ISSUED
               ADD CR-AMOUNT TO WS-ISSUED-AMT
               MOVE CR-AMOUNT TO WS-ED-AMT
               DISPLAY 'CSHB5300 RESULT ' CR-REQUEST-ID ' ISSUED '
                       WS-CHECK-NO ' ' WS-APPROVAL ' ' CR-ACCOUNT-NO
                       ' ' WS-ED-AMT
           ELSE
               ADD 1 TO WS-CNT-REJECTED
               MOVE WS-RULE       TO ER-RULE-ID
               MOVE 4             TO ER-SEVERITY
               MOVE CR-REQUEST-ID TO ER-RECORD-KEY
               MOVE WS-FIELD      TO ER-FIELD-NAME
               MOVE WS-VALUE      TO ER-FIELD-VALUE
               MOVE WS-MSG        TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               DISPLAY 'CSHB5300 RESULT ' CR-REQUEST-ID ' REJECTED '
                       WS-RULE ' ' WS-MSG(1:60)
           END-IF
           PERFORM 5000-LOG.
      *> RULE CSH-BR-003 A CHECK NEEDS AN AMOUNT, ACCOUNT AND PAYEE
       3000-BASIC-CHECKS.
           MOVE 'CSH-BR-003' TO WS-RULE
           IF CR-AMOUNT NOT > 0
               MOVE 'CR-AMOUNT'  TO WS-FIELD
               MOVE 'CHECK AMOUNT MUST BE POSITIVE' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE CR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'CR-ACCOUNT-NO' TO WS-FIELD
                   MOVE CR-ACCOUNT-NO   TO WS-VALUE
                   MOVE 'ACCOUNT NOT FOUND IN CLI' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
           MOVE AC-CLIENT-ID  TO WS-CLIENT
           MOVE AC-ACCT-TYPE  TO WS-ACCT-TYPE
           MOVE AC-STATUS     TO WS-ACCT-STATUS
           MOVE AC-CLIENT-AGE TO WS-ACCT-AGE
           MOVE AC-AML-RATING TO WS-AML
           IF CR-PAYEE-NAME = SPACES
               MOVE 'CR-PAYEE-NAME' TO WS-FIELD
               MOVE 'PAYEE NAME MISSING' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF NOT CR-PAYEE-OWNER AND NOT CR-PAYEE-THIRD
               MOVE 'CR-PAYEE-TYPE' TO WS-FIELD
               MOVE CR-PAYEE-TYPE   TO WS-VALUE
               MOVE 'PAYEE TYPE MUST BE O (OWNER) OR T (THIRD PARTY)'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF NOT CR-DELIVERY-OK
               MOVE 'CR-DELIVERY' TO WS-FIELD
               MOVE CR-DELIVERY   TO WS-VALUE
               MOVE 'DELIVERY MUST BE M (MAIL), P (PICK-UP) OR O'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF.
      *> RULE CSH-BR-030 STATUS AND RESTRICTIONS BLOCK WITHDRAWALS
      *> RULE CSH-BR-001 AVAILABLE = CASH CREDIT + SWEEP - PENDING DR
       3200-RESTRICTIONS.
           MOVE 'CSH-BR-030' TO WS-RULE
           IF WS-ACCT-STATUS NOT = 'OPEN'
               MOVE 'AC-STATUS'    TO WS-FIELD
               MOVE WS-ACCT-STATUS TO WS-VALUE
               MOVE 'ACCOUNT NOT OPEN - CHECK BLOCKED' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-RST-HIT
           PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > 5
               IF (AC-RST-CODE(WS-R) = 'RST-CIP' OR 'RST-OFAC'
                   OR 'RST-LEGL')
                  AND (AC-RST-EXPIRY(WS-R) = 0
                   OR AC-RST-EXPIRY(WS-R) >= RX-BUS-DATE)
                   MOVE AC-RST-CODE(WS-R) TO WS-RST-HIT
               END-IF
           END-PERFORM
           IF WS-RST-HIT NOT = SPACES
               MOVE 'AC-RST-CODE' TO WS-FIELD
               MOVE WS-RST-HIT    TO WS-VALUE
               STRING 'ACCOUNT RESTRICTED (' WS-RST-HIT
                      ') - CHECK BLOCKED' DELIMITED BY SIZE
                   INTO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE CR-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   MOVE 'CB-ACCOUNT-NO' TO WS-FIELD
                   MOVE CR-ACCOUNT-NO   TO WS-VALUE
                   MOVE 'ACCOUNT HAS NO CASH BALANCE' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
           COMPUTE WS-AVAIL = CB-SWEEP-BAL - CB-PENDING-DEBIT
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO WS-AVAIL
           END-IF
           IF WS-AVAIL < 0
               MOVE 0 TO WS-AVAIL
           END-IF
           IF CR-AMOUNT > WS-AVAIL
               MOVE CR-AMOUNT TO WS-ED-AMT
               MOVE WS-AVAIL  TO WS-ED-AMT2
               MOVE 'CR-AMOUNT' TO WS-FIELD
               STRING 'CHECK ' WS-ED-AMT ' EXCEEDS AVAILABLE '
                      WS-ED-AMT2 DELIMITED BY SIZE INTO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF.
      *> RULE CSH-BR-032 THIRD-PARTY PAYEE: LOA, MAKER-CHECKER, AML
      *> REVIEW WHEN THE AML RATING IS HIGH
       3400-PAYEE-APPROVAL.
           IF CR-PAYEE-OWNER
               MOVE 'OWNR' TO WS-APPROVAL
               EXIT PARAGRAPH
           END-IF
           MOVE 'CSH-BR-032' TO WS-RULE
           EVALUATE TRUE
               WHEN CR-LOA-REF = SPACES
                   MOVE 'CR-LOA-REF' TO WS-FIELD
                   MOVE 'THIRD-PARTY CHECK NEEDS A SIGNED LOA'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN CR-MAKER = SPACES OR CR-CHECKER = SPACES
                   MOVE 'CR-CHECKER' TO WS-FIELD
                   MOVE 'THIRD-PARTY CHECK NEEDS MAKER AND CHECKER'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN CR-MAKER = CR-CHECKER
                   MOVE 'CR-CHECKER' TO WS-FIELD
                   MOVE CR-CHECKER   TO WS-VALUE
                   MOVE 'MAKER CANNOT APPROVE OWN CHECK' TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN WS-AML = 'HIGH' AND CR-AML-REVIEW NOT = 'Y'
                   MOVE 'CR-AML-REVIEW' TO WS-FIELD
                   MOVE WS-AML          TO WS-VALUE
                   MOVE 'HIGH AML RATING: THIRD-PARTY CHECK NEEDS AML'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN OTHER
                   MOVE 'MKCK' TO WS-APPROVAL
                   ADD 1 TO WS-CNT-THIRD
           END-EVALUATE.
      *> RULE CSH-BR-034 IRA DISTRIBUTION CODES DN (AGE 60+) / DE
       3600-IRA-RULES.
           IF WS-ACCT-TYPE NOT = 'IR'
               EXIT PARAGRAPH
           END-IF
           MOVE 'CSH-BR-034' TO WS-RULE
           MOVE 'CR-IRA-CODE' TO WS-FIELD
           MOVE CR-IRA-CODE   TO WS-VALUE
           EVALUATE TRUE
               WHEN CR-IRA-CODE NOT = 'DN' AND CR-IRA-CODE NOT = 'DE'
                   MOVE 'IRA CHECK NEEDS DISTRIBUTION CODE DN OR DE'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN CR-IRA-CODE = 'DN' AND WS-ACCT-AGE < 60
                   MOVE 'DN NORMAL DISTRIBUTION BEFORE AGE 60 - USE DE'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
           END-EVALUATE.
       4000-ISSUE.
      *    DEBIT: CASH FIRST, THEN SWEEP REDEMPTION
           MOVE 0 TO WS-REDEEM
           IF CB-CASH-BAL < CR-AMOUNT
               IF CB-CASH-BAL > 0
                   COMPUTE WS-REDEEM = CR-AMOUNT - CB-CASH-BAL
               ELSE
                   MOVE CR-AMOUNT TO WS-REDEEM
               END-IF
           END-IF
           SUBTRACT WS-REDEEM FROM CB-SWEEP-BAL
           COMPUTE CB-CASH-BAL = CB-CASH-BAL - CR-AMOUNT + WS-REDEEM
           MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           IF WS-FS-CB NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CSHBAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CHKD' TO MV-TYPE
           COMPUTE WS-AMT = 0 - CR-AMOUNT
           MOVE CR-ACCOUNT-NO TO MV-ACCOUNT-NO
           PERFORM 4500-RECORD-MOVE
           MOVE MV-MOVE-ID TO WS-MOVE-ID
           MOVE 'CSH'       TO SQP-APP
           MOVE 'CHECKNO'   TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SQP-VALUE TO WS-CHECK-NO
           INITIALIZE CSH-CHECK-REG
           MOVE WS-CHECK-NO    TO CG-CHECK-NO
           MOVE CR-ACCOUNT-NO  TO CG-ACCOUNT-NO
           MOVE WS-CLIENT      TO CG-CLIENT-ID
           MOVE CR-AMOUNT      TO CG-AMOUNT
           MOVE CR-PAYEE-NAME  TO CG-PAYEE-NAME
           MOVE CR-PAYEE-TYPE  TO CG-PAYEE-TYPE
           MOVE CR-DELIVERY    TO CG-DELIVERY
           MOVE CR-IRA-CODE    TO CG-IRA-CODE
           MOVE WS-APPROVAL    TO CG-APPROVAL
           MOVE RX-BUS-DATE    TO CG-ISSUE-DATE
           MOVE CR-REQUEST-ID  TO CG-REQUEST-ID
           MOVE WS-MOVE-ID     TO CG-MOVE-ID
           MOVE WS-REDEEM      TO CG-SWEEP-REDEEM
           MOVE CR-MEMO        TO CG-MEMO
           MOVE RX-RUN-ID      TO CG-RUN-ID
           WRITE REG-OUT FROM CSH-CHECK-REG.
       4500-RECORD-MOVE.
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SPACES TO MV-MOVE-ID
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE 'C'           TO MV-BUCKET
           MOVE WS-AMT        TO MV-AMOUNT
           MOVE WS-REDEEM     TO MV-SWEEP-REDEEM
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE
           MOVE 'CSH'         TO MV-SOURCE-APP
           MOVE SPACES        TO MV-SOURCE-REF
           STRING 'CHK ' CR-REQUEST-ID DELIMITED BY SIZE
               INTO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           ADD 1 TO WS-MV-CNT WS-WRITE-CNT WS-CTL-COUNT
           ADD MV-AMOUNT TO WS-MV-HASH
           ADD CR-AMOUNT TO WS-CTL-AMOUNT.
       5000-LOG.
           INITIALIZE CSH-CHECK-LOG
           MOVE CR-REQUEST-ID  TO CK-REQUEST-ID
           MOVE CR-ACCOUNT-NO  TO CK-ACCOUNT-NO
           MOVE CR-AMOUNT      TO CK-AMOUNT
           MOVE WS-CHECK-NO    TO CK-CHECK-NO
           MOVE CR-PAYEE-TYPE  TO CK-PAYEE-TYPE
           MOVE CR-DELIVERY    TO CK-DELIVERY
           MOVE CR-IRA-CODE    TO CK-IRA-CODE
           IF REQ-OK
               MOVE 'IS' TO CK-STATUS
           ELSE
               MOVE 'RJ' TO CK-STATUS
               MOVE WS-RULE TO CK-RULE-ID
           END-IF
           MOVE WS-APPROVAL    TO CK-APPROVAL
           MOVE RX-BUS-DATE    TO CK-BUS-DATE
           MOVE WS-MOVE-ID     TO CK-MOVE-ID
           MOVE RX-RUN-ID      TO CK-RUN-ID
           MOVE CR-PAYEE-NAME  TO CK-PAYEE-NAME
           MOVE CSH-CHECK-LOG TO CKF-REC
           WRITE CKF-REC
           IF WS-FS-CK NOT = '00'
               MOVE 'U0107' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CHKLOG' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       8100-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT.
       8200-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE WS-MV-CNT     TO FH-CTL-COUNT
           MOVE WS-MV-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT.
       COPY WCPSTD.
