      *================================================================*
      * CLIB5100 - ACCOUNT EXTRACT FOR ORD / FEE / RPT / RSK / JAVA    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIACXT STEP AX010. READS EVERY ACCOUNT ON                *
      * WCL.CLI.ACCOUNT.KSDS AND ITS CLIENT ON WCL.CLI.CLIMAST.KSDS    *
      * AND WRITES ONE CLICACXT RECORD (LRECL 300) PER ACCOUNT TO     *
      * &&ACXRAW; STEP AX020 SORT CLISACXT ORDERS THE EXTRACT BY      *
      * CLIENT AND ACCOUNT INTO WCL.CLI.JCLIACXT.ACCTOUT(+1).         *
      *   - ACTIVE RESTRICTIONS (EXPIRY 0 OR >= BUSINESS DATE) ARE   *
      *     LISTED; EXPIRED ONES ARE LEFT OUT                        *
      *   - BUY / SELL BLOCKS AS CLISP006 (CLI-BR-030):              *
      *       RST-OFAC RST-LEGL RST-ESCH  BUY + SELL                 *
      *       RST-KYC  RST-DECD RST-CIP   BUY                        *
      *       STATUS NOT OPEN             BUY + SELL (CLI-BR-031)    *
      *   - WITHDRAWAL BLOCK (CSH-BR-030): RST-CIP RST-OFAC RST-LEGL *
      *     OR STATUS NOT OPEN                                       *
      *   - VERIFICATION DIGIT FROM THE ACCOUNT; COMPUTED BY         *
      *     CLIU1020 (CLI-BR-001) WHEN THE ACCOUNT CARRIES NONE      *
      * REJECTS: CUSTOMER ACCOUNT WITHOUT A CLIENT ON CLIMAST        *
      *   (CLI-BR-002, SEV 4; HOUSE ACCOUNTS TYPE HO ARE EXEMPT),    *
      *   SEV 4, STILL EXTRACTED WITH BLANK CLIENT FIELDS); STATUS   *
      *   OTHER THAN PENDING/OPEN/RESTRICTED/CLOSING/CLOSED          *
      *   (CLI-BR-031, SEV 4); STORED DIGIT <> COMPUTED DIGIT       *
      *   (CLI-BR-001, SEV 4, STORED DIGIT KEPT).                    *
      * RESTART: RE-RUNNABLE (READ ONLY ON THE MASTERS).              *
      * RULES : CLI-BR-001, CLI-BR-002, CLI-BR-030, CLI-BR-031,      *
      *         CSH-BR-030                                           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIB5100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT EXTR-FILE    ASSIGN TO ACXTRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CLT-FILE.
       01  CLTF-REC.
           05  CLTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ACT-FILE.
       01  ACTF-REC.
           05  ACTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  EXTR-FILE RECORDING MODE F.
       01  EXTR-REC                     PIC X(300).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLIWCOMN.
       COPY CLICCLNT.
       COPY CLICACCT.
       COPY CLICACXT.
       COPY CLICVDLK.
       01  WS-R                         PIC S9(4) COMP.
       01  WS-X                         PIC S9(4) COMP.
       01  WS-RST-ACTIVE                PIC X(1).
       01  WS-CLIENT-FOUND              PIC X(1).
       01  WS-STORED-DIGIT              PIC 9(1).
       01  WS-CNT-OPEN                  PIC 9(7) VALUE 0.
       01  WS-CNT-CLOSED                PIC 9(7) VALUE 0.
       01  WS-CNT-BLOCKED               PIC 9(7) VALUE 0.
       01  WS-CNT-RESTRICTED            PIC 9(7) VALUE 0.
       01  WS-CNT-NOCLIENT              PIC 9(7) VALUE 0.
       01  WS-DISP-2                    PIC Z(6)9.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIB5100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACT-FILE CLT-FILE
           OPEN OUTPUT EXTR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-ACT NOT = '00' OR WS-FS-CLT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT/CLICLNT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE LOW-VALUES TO ACTF-KEY
           START ACT-FILE KEY IS NOT LESS THAN ACTF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL WS-EOF = 'Y'
               READ ACT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-EXTRACT-ACCOUNT
               END-IF
           END-PERFORM
           MOVE WS-CNT-OPEN TO WS-DISP-2
           DISPLAY 'CLIB5100 OPEN ACCOUNTS       ' WS-DISP-2
           MOVE WS-CNT-CLOSED TO WS-DISP-2
           DISPLAY 'CLIB5100 CLOSED ACCOUNTS     ' WS-DISP-2
           MOVE WS-CNT-RESTRICTED TO WS-DISP-2
           DISPLAY 'CLIB5100 WITH RESTRICTIONS   ' WS-DISP-2
           MOVE WS-CNT-BLOCKED TO WS-DISP-2
           DISPLAY 'CLIB5100 BUYS BLOCKED        ' WS-DISP-2
           MOVE WS-CNT-NOCLIENT TO WS-DISP-2
           DISPLAY 'CLIB5100 WITHOUT CLIENT      ' WS-DISP-2
           CLOSE ACT-FILE CLT-FILE EXTR-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-EXTRACT-ACCOUNT.
           INITIALIZE CLI-ACCT-EXTRACT-REC
           MOVE AC-ACCOUNT-NO      TO AX-ACCOUNT-NO
           MOVE AC-CLIENT-ID       TO AX-CLIENT-ID
           MOVE AC-HOUSEHOLD-ID    TO AX-HOUSEHOLD-ID
           MOVE AC-ACCT-TYPE       TO AX-ACCT-TYPE
           MOVE AC-STATUS          TO AX-STATUS
           MOVE AC-OPEN-DATE       TO AX-OPEN-DATE
           MOVE AC-STATUS-DATE     TO AX-STATUS-DATE
           MOVE AC-REGISTRATION    TO AX-REGISTRATION
           MOVE AC-BRANCH          TO AX-BRANCH
           MOVE AC-PRIMARY-ADV     TO AX-PRIMARY-ADV
           MOVE AC-REP-CODE        TO AX-REP-CODE
           MOVE AC-ADV-FEE-SCHED   TO AX-ADV-FEE-SCHED
           MOVE AC-COMM-SCHED-EQ   TO AX-COMM-SCHED-EQ
           MOVE AC-COMM-SCHED-FI   TO AX-COMM-SCHED-FI
           MOVE AC-LOT-METHOD      TO AX-LOT-METHOD
           MOVE AC-SWEEP-FLAG      TO AX-SWEEP-FLAG
           MOVE AC-EDELIVERY       TO AX-EDELIVERY
           MOVE AC-EMPLOYEE-FLAG   TO AX-EMPLOYEE-FLAG
           MOVE AC-MARGIN-AGREEMENT TO AX-MARGIN-AGREEMENT
           MOVE AC-RES-STATE       TO AX-RES-STATE
           MOVE AC-SSI-ID          TO AX-SSI-ID
           MOVE AC-RISK-TOLERANCE  TO AX-RISK-TOLERANCE
           MOVE AC-OBJECTIVE       TO AX-OBJECTIVE
           MOVE AC-TIME-HORIZON    TO AX-TIME-HORIZON
           MOVE AC-LIQUIDITY-NEED  TO AX-LIQUIDITY-NEED
           MOVE AC-CLIENT-AGE      TO AX-CLIENT-AGE
           MOVE RX-BUS-DATE        TO AX-BUS-DATE
           MOVE RX-RUN-ID          TO AX-RUN-ID
           PERFORM 2000-CHECK-STATUS
           PERFORM 3000-CHECK-DIGIT
           PERFORM 4000-RESTRICTIONS
           PERFORM 5000-CLIENT
           PERFORM 6000-BLOCKS
           WRITE EXTR-REC FROM CLI-ACCT-EXTRACT-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-CTL-COUNT.
      *> RULE CLI-BR-031 ACCOUNT STATUS PENDING OPEN RESTRICTED CLOSING
       2000-CHECK-STATUS.
           EVALUATE AC-STATUS
               WHEN 'OPEN'
                   ADD 1 TO WS-CNT-OPEN
               WHEN 'CLOSED'
                   ADD 1 TO WS-CNT-CLOSED
               WHEN 'PENDING'
               WHEN 'RESTRICTED'
               WHEN 'CLOSING'
                   CONTINUE
               WHEN OTHER
                   MOVE 'CLI-BR-031'  TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'AC-STATUS'   TO ER-FIELD-NAME
                   MOVE AC-STATUS     TO ER-FIELD-VALUE
                   MOVE 'UNKNOWN ACCOUNT STATUS - EXTRACTED AS IS'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
           END-EVALUATE.
      *> RULE CLI-BR-001 VERIFICATION DIGIT ON THE ACCOUNT NUMBER
       3000-CHECK-DIGIT.
           MOVE AC-ACCOUNT-NO TO VD-ID
           CALL 'CLIU1020' USING CLI-VD-PARMS CLI-JW-PARMS
      *>    A STORED 0 MEANS NO DIGIT WAS ASSIGNED (GOLDEN SEED): USE
      *>    THE COMPUTED DIGIT WITHOUT A REJECT
           IF AC-ACCT-CHECK IS NUMERIC AND AC-ACCT-CHECK NOT = 0
               MOVE AC-ACCT-CHECK TO WS-STORED-DIGIT
               MOVE WS-STORED-DIGIT TO AX-ACCT-CHECK
               IF WS-STORED-DIGIT NOT = VD-CHECK-DIGIT
                   MOVE 'CLI-BR-001'  TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'AC-ACCT-CHECK' TO ER-FIELD-NAME
                   MOVE WS-STORED-DIGIT TO ER-FIELD-VALUE
                   MOVE 'STORED CHECK DIGIT DIFFERS FROM CLIU1020'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
           ELSE
               MOVE VD-CHECK-DIGIT TO AX-ACCT-CHECK
           END-IF.
      *> RULE CLI-BR-030 ACTIVE RESTRICTIONS (EXPIRY 0 OR NOT PASSED)
       4000-RESTRICTIONS.
           MOVE 0 TO WS-X
           PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > 5
               MOVE 'N' TO WS-RST-ACTIVE
               IF AC-RST-CODE(WS-R) NOT = SPACES
                  AND AC-RST-CODE(WS-R) NOT = LOW-VALUES
                   IF AC-RST-EXPIRY(WS-R) = 0
                      OR AC-RST-EXPIRY(WS-R) >= RX-BUS-DATE
                       MOVE 'Y' TO WS-RST-ACTIVE
                   END-IF
               END-IF
               IF WS-RST-ACTIVE = 'Y'
                   ADD 1 TO WS-X
                   MOVE AC-RST-CODE(WS-R) TO AX-RST-CODE(WS-X)
               END-IF
           END-PERFORM
           MOVE WS-X TO AX-RST-COUNT
           IF WS-X > 0
               ADD 1 TO WS-CNT-RESTRICTED
           END-IF.
      *> RULE CLI-BR-002 EVERY ACCOUNT BELONGS TO A CLIENT ON CLIMAST
       5000-CLIENT.
           MOVE 'N' TO WS-CLIENT-FOUND
           MOVE AC-CLIENT-ID TO CLTF-KEY
           READ CLT-FILE INTO CLI-CLIENT-REC
               INVALID KEY CONTINUE
               NOT INVALID KEY MOVE 'Y' TO WS-CLIENT-FOUND
           END-READ
           IF WS-CLIENT-FOUND = 'Y'
               MOVE CC-CLIENT-TYPE     TO AX-CLIENT-TYPE
               MOVE CC-STATUS          TO AX-CLIENT-STATUS
               MOVE CC-CIP-STATUS      TO AX-CIP-STATUS
               MOVE CC-RISK-RATING     TO AX-RISK-RATING
               MOVE CC-WATCH-STATUS    TO AX-WATCH-STATUS
               MOVE CC-PEP-FLAG        TO AX-PEP-FLAG
               MOVE CC-EDD-STATUS      TO AX-EDD-STATUS
               MOVE CC-WITHHOLD-FLAG   TO AX-WITHHOLD-FLAG
               MOVE CC-W9-STATUS       TO AX-W9-STATUS
               IF CC-W8-EXPIRY IS NUMERIC
                   MOVE CC-W8-EXPIRY   TO AX-W8-EXPIRY
               END-IF
               IF CC-NEXT-REVIEW-DATE IS NUMERIC
                   MOVE CC-NEXT-REVIEW-DATE TO AX-NEXT-REVIEW-DATE
               END-IF
           ELSE
      *>       FIRM / HOUSE ACCOUNTS (TYPE HO) HAVE NO CUSTOMER RECORD
             IF AC-ACCT-TYPE NOT = 'HO'
               ADD 1 TO WS-CNT-NOCLIENT
               MOVE 'CLI-BR-002'  TO ER-RULE-ID
               MOVE 4             TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AC-CLIENT-ID' TO ER-FIELD-NAME
               MOVE AC-CLIENT-ID  TO ER-FIELD-VALUE
               MOVE 'ACCOUNT CLIENT NOT ON CLIMAST'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
             END-IF
           END-IF.
      *> RULE CLI-BR-030 BLOCKED FUNCTIONS PER RESTRICTION CODE
      *> RULE CLI-BR-031 ONLY AN OPEN ACCOUNT TRADES
      *> RULE CSH-BR-030 RST-CIP RST-OFAC RST-LEGAL BLOCK WITHDRAWALS
       6000-BLOCKS.
           MOVE 'N' TO AX-BUY-BLOCKED AX-SELL-BLOCKED AX-WDRL-BLOCKED
           IF AC-STATUS NOT = 'OPEN'
               MOVE 'Y' TO AX-BUY-BLOCKED AX-SELL-BLOCKED
                           AX-WDRL-BLOCKED
           END-IF
           PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > 5
               EVALUATE AX-RST-CODE(WS-R)
                   WHEN 'RST-OFAC'
                   WHEN 'RST-LEGL'
                       MOVE 'Y' TO AX-BUY-BLOCKED AX-SELL-BLOCKED
                                   AX-WDRL-BLOCKED
                   WHEN 'RST-ESCH'
                       MOVE 'Y' TO AX-BUY-BLOCKED AX-SELL-BLOCKED
                   WHEN 'RST-CIP'
                       MOVE 'Y' TO AX-BUY-BLOCKED AX-WDRL-BLOCKED
                   WHEN 'RST-KYC'
                   WHEN 'RST-DECD'
                       MOVE 'Y' TO AX-BUY-BLOCKED
                   WHEN OTHER
                       CONTINUE
               END-EVALUATE
           END-PERFORM
           IF AX-BUY-BLOCKED = 'Y'
               ADD 1 TO WS-CNT-BLOCKED
           END-IF.
       COPY WCPSTD.
