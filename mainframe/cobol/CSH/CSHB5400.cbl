      *================================================================*
      * CSHB5400 - CASH JOURNALS BETWEEN ACCOUNTS                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHJRNL STEP CJ020 (EOD 20:10 ET WHEN journal.yaml IS     *
      * LANDED; BEFORE THE SWEEP SO CREDITS ARE SWEPT THE SAME NIGHT). *
      * PER REQUEST (CSHCJRNL, WCFILHDR FRAMED):                       *
      *  REPLAY  REQUEST ID ALREADY IN THE JOURNAL LOG -> SKIPPED      *
      *  CSH-BR-003 AMOUNT > 0, BOTH ACCOUNTS KNOWN, FROM <> TO        *
      *  CSH-BR-030 FROM ACCOUNT OPEN, NO ACTIVE RST-CIP/RST-OFAC/     *
      *          RST-LEGL, AMOUNT <= AVAILABLE (CSH-BR-001); TO OPEN   *
      *  CSH-BR-034 SAME CLIENT -> AUTO-APPROVED; DIFFERENT CLIENTS -> *
      *          LOA REFERENCE + MAKER AND A DIFFERENT CHECKER         *
      *  CSH-BR-034 IRA LEG: INTO AN IRA CN/CP/RO (CN = CURRENT TAX    *
      *          YEAR, CP = PRIOR YEAR UNTIL 15 APRIL; CN/CP CAPPED AT *
      *          REF IRA_CONTRIB_LIM + IRA_CATCHUP_AMT FROM AGE 50,    *
      *          YEAR-TO-DATE FROM THE JOURNAL LOG); OUT OF AN IRA     *
      *          DN (AGE 60+) OR DE; IRA -> IRA TR, SAME CLIENT ONLY.  *
      * POSTING: FROM = FREE CASH FIRST, THEN SWEEP REDEMPTION (MOVE   *
      * JNLD, BUCKET C); TO = CASH CREDIT (JNLC). EVERY REQUEST IS     *
      * LOGGED (PO / RJ) IN WCL.CSH.JOURNAL.KSDS.                      *
      * NO GL: BOTH LEGS ARE CLIENT FREE CREDITS (NETS TO ZERO).       *
      * RESTART: FROM THE TOP (LOGGED REQUESTS ARE SKIPPED).           *
      * IN: JRNLIN  READ: CLIACCT, REFPARM  I-O: CSHBAL, JRNLOG        *
      * OUT: MOVES(+1). RC 4 = AT LEAST ONE REQUEST REJECTED.          *
      * RULES : CSH-BR-001, CSH-BR-003, CSH-BR-030, CSH-BR-034,        *
      *         WC-TRC-002                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB5400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT JRN-FILE     ASSIGN TO JRNLIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT LOG-FILE     ASSIGN TO JRNLOG
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS JLF-KEY FILE STATUS IS WS-FS-JL.
           SELECT MOVE-FILE    ASSIGN TO MOVES
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  JRN-FILE RECORDING MODE F.
       01  JRN-REC                      PIC X(200).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  LOG-FILE.
       01  JLF-REC.
           05  JLF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-OUT                     PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-JL                     PIC X(2).
       01  WS-JRN-EOF                   PIC X(1) VALUE 'N'.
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
       01  WS-LIMIT                     PIC S9(13)V99 COMP-3.
       01  WS-CATCHUP                   PIC S9(13)V99 COMP-3.
       01  WS-YTD                       PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-BUS-YEAR                  PIC 9(4).
       01  WS-PRIOR-CUTOFF              PIC 9(8).
       01  WS-I                         PIC 9(4) COMP.
       01  WS-R                         PIC 9(4) COMP.
       01  WS-RST-HIT                   PIC X(8).
       01  WS-DEBIT-MOVE                PIC X(16).
       01  WS-CREDIT-MOVE               PIC X(16).
       01  WS-MV-CNT                    PIC 9(9) VALUE 0.
       01  WS-MV-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-CNT-POSTED                PIC 9(7) VALUE 0.
       01  WS-CNT-REJECTED              PIC 9(7) VALUE 0.
       01  WS-CNT-REPLAY                PIC 9(7) VALUE 0.
       01  WS-POSTED-AMT                PIC S9(15)V99 COMP-3 VALUE 0.
      *    FROM / TO ACCOUNT SNAPSHOTS
       01  WS-FROM-CLIENT               PIC X(10).
       01  WS-FROM-TYPE                 PIC X(2).
       01  WS-FROM-STATUS               PIC X(8).
       01  WS-FROM-AGE                  PIC 9(3).
       01  WS-TO-CLIENT                 PIC X(10).
       01  WS-TO-TYPE                   PIC X(2).
       01  WS-TO-STATUS                 PIC X(8).
       01  WS-TO-AGE                    PIC 9(3).
      *    IRA CONTRIBUTIONS YEAR TO DATE (FROM THE JOURNAL LOG)
       01  WS-YTD-N                     PIC 9(4) COMP VALUE 0.
       01  WS-YTD-TAB.
           05  WS-YTD-ROW OCCURS 2000 TIMES INDEXED BY YX.
               10  YT-ACCT              PIC X(10).
               10  YT-YEAR              PIC 9(4).
               10  YT-AMT               PIC S9(13)V99 COMP-3.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY CSHCJRNL.
       COPY CSHCJLOG.
       COPY WCSEQLNK.
       COPY REFCPLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB5400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT JRN-FILE ACCT-FILE
           OPEN I-O BAL-FILE LOG-FILE
           OPEN OUTPUT MOVE-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CB NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-JL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL, CLIACCT OR JRNLOG'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE(1:4) TO WS-BUS-YEAR
           COMPUTE WS-PRIOR-CUTOFF = WS-BUS-YEAR * 10000 + 415
           PERFORM 1000-LOAD-PARMS
           PERFORM 1050-LOAD-YTD
           PERFORM 8100-HEADER
           PERFORM 1100-READ-HEADER
           PERFORM UNTIL WS-JRN-EOF = 'Y'
               PERFORM 1200-READ-NEXT
               IF WS-JRN-EOF NOT = 'Y'
                   PERFORM 2000-ONE-REQUEST
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           MOVE WS-POSTED-AMT TO WS-ED-AMT
           DISPLAY 'CSHB5400 TOTALS POSTED ' WS-CNT-POSTED
                   ' REJECTED ' WS-CNT-REJECTED
                   ' REPLAYED ' WS-CNT-REPLAY
                   ' AMOUNT ' WS-ED-AMT
           CLOSE JRN-FILE ACCT-FILE BAL-FILE LOG-FILE MOVE-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CSH-BR-034 IRA CONTRIBUTION LIMIT IS A REF PARAMETER
       1000-LOAD-PARMS.
           INITIALIZE REF-PARM-PARMS
           MOVE 'IRA_CONTRIB_LIM' TO PP-PARAM-ID
           MOVE RX-BUS-DATE       TO PP-AS-OF-DATE
           CALL 'REFU0400' USING REF-PARM-PARMS
           IF NOT PP-OK
               MOVE 'U0410' TO RX-ABEND-CODE
               MOVE 'REF PARAMETER IRA_CONTRIB_LIM NOT EFFECTIVE'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE PP-VALUE TO WS-LIMIT
           INITIALIZE REF-PARM-PARMS
           MOVE 'IRA_CATCHUP_AMT' TO PP-PARAM-ID
           MOVE RX-BUS-DATE       TO PP-AS-OF-DATE
           CALL 'REFU0400' USING REF-PARM-PARMS
           IF PP-OK
               MOVE PP-VALUE TO WS-CATCHUP
           ELSE
               MOVE 0 TO WS-CATCHUP
           END-IF.
       1050-LOAD-YTD.
           MOVE LOW-VALUES TO JLF-KEY
           START LOG-FILE KEY IS NOT LESS THAN JLF-KEY
               INVALID KEY MOVE '10' TO WS-FS-JL
           END-START
           PERFORM UNTIL WS-FS-JL = '10'
               READ LOG-FILE NEXT INTO CSH-JOURNAL-LOG
                   AT END MOVE '10' TO WS-FS-JL
               END-READ
               IF WS-FS-JL NOT = '10' AND JL-POSTED
                  AND (JL-IRA-CODE = 'CN' OR JL-IRA-CODE = 'CP')
                   MOVE JL-TO-ACCT  TO JR-TO-ACCT
                   MOVE JL-TAX-YEAR TO JR-TAX-YEAR
                   MOVE JL-AMOUNT   TO WS-AMT
                   PERFORM 6900-ADD-YTD
               END-IF
           END-PERFORM
           MOVE '00' TO WS-FS-JL.
      *> RULE WC-TRC-002 JOURNAL FILE HEADER/TRAILER
       1100-READ-HEADER.
           READ JRN-FILE
               AT END MOVE 'Y' TO WS-JRN-EOF
           END-READ
           MOVE JRN-REC(1:160) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'JOURNAL'   TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-NEXT.
           READ JRN-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'JRNLIN ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF JRN-REC(1:2) = 'TL'
               MOVE JRN-REC(1:160) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-JRN-EOF
           ELSE
               MOVE JRN-REC TO CSH-JOURNAL-REQ
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '        TO FH-CTL-FUNCTION
               MOVE JR-AMOUNT     TO FH-CTL-AMOUNT
               MOVE JR-REQUEST-ID TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-ONE-REQUEST.
           MOVE JR-REQUEST-ID TO JLF-KEY
           READ LOG-FILE INTO CSH-JOURNAL-LOG
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-JL = '00'
               ADD 1 TO WS-CNT-REPLAY
               DISPLAY 'CSHB5400 RESULT ' JR-REQUEST-ID ' REPLAY '
                       JL-STATUS ' ' JL-RULE-ID
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-OK
           MOVE SPACES TO WS-RULE WS-FIELD WS-VALUE WS-MSG
                          WS-APPROVAL WS-DEBIT-MOVE WS-CREDIT-MOVE
           PERFORM 3000-BASIC-CHECKS
           IF REQ-OK
               PERFORM 3200-RESTRICTIONS
           END-IF
           IF REQ-OK
               PERFORM 3400-APPROVAL
           END-IF
           IF REQ-OK
               PERFORM 3600-IRA-RULES
           END-IF
           IF REQ-OK
               PERFORM 4000-POST
           END-IF
           IF REQ-OK
               ADD 1 TO WS-CNT-POSTED
               ADD JR-AMOUNT TO WS-POSTED-AMT
               MOVE JR-AMOUNT TO WS-ED-AMT
               DISPLAY 'CSHB5400 RESULT ' JR-REQUEST-ID ' POSTED '
                       WS-APPROVAL ' ' JR-FROM-ACCT ' -> '
                       JR-TO-ACCT ' ' WS-ED-AMT
           ELSE
               ADD 1 TO WS-CNT-REJECTED
               MOVE WS-RULE       TO ER-RULE-ID
               MOVE 4             TO ER-SEVERITY
               MOVE JR-REQUEST-ID TO ER-RECORD-KEY
               MOVE WS-FIELD      TO ER-FIELD-NAME
               MOVE WS-VALUE      TO ER-FIELD-VALUE
               MOVE WS-MSG        TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               DISPLAY 'CSHB5400 RESULT ' JR-REQUEST-ID ' REJECTED '
                       WS-RULE ' ' WS-MSG(1:60)
           END-IF
           PERFORM 5000-LOG.
       3000-BASIC-CHECKS.
      *> RULE CSH-BR-003 A MOVEMENT NEEDS AN AMOUNT AND BOTH ACCOUNTS
           IF JR-AMOUNT NOT > 0
               MOVE 'CSH-BR-003' TO WS-RULE
               MOVE 'JR-AMOUNT'  TO WS-FIELD
               MOVE 'JOURNAL AMOUNT MUST BE POSITIVE' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF JR-FROM-ACCT = JR-TO-ACCT OR JR-TO-ACCT = SPACES
               MOVE 'CSH-BR-003' TO WS-RULE
               MOVE 'JR-TO-ACCT' TO WS-FIELD
               MOVE JR-TO-ACCT   TO WS-VALUE
               MOVE 'TO ACCOUNT MISSING OR SAME AS FROM ACCOUNT'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE JR-TO-ACCT TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'CSH-BR-003' TO WS-RULE
                   MOVE 'JR-TO-ACCT' TO WS-FIELD
                   MOVE JR-TO-ACCT   TO WS-VALUE
                   MOVE 'TO ACCOUNT NOT FOUND IN CLI' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
           MOVE AC-CLIENT-ID  TO WS-TO-CLIENT
           MOVE AC-ACCT-TYPE  TO WS-TO-TYPE
           MOVE AC-STATUS     TO WS-TO-STATUS
           MOVE AC-CLIENT-AGE TO WS-TO-AGE
           MOVE JR-FROM-ACCT TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'CSH-BR-003'   TO WS-RULE
                   MOVE 'JR-FROM-ACCT' TO WS-FIELD
                   MOVE JR-FROM-ACCT   TO WS-VALUE
                   MOVE 'FROM ACCOUNT NOT FOUND IN CLI' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
           MOVE AC-CLIENT-ID  TO WS-FROM-CLIENT
           MOVE AC-ACCT-TYPE  TO WS-FROM-TYPE
           MOVE AC-STATUS     TO WS-FROM-STATUS
           MOVE AC-CLIENT-AGE TO WS-FROM-AGE.
      *> RULE CSH-BR-030 STATUS AND RESTRICTIONS BLOCK THE DEBIT LEG
       3200-RESTRICTIONS.
           MOVE 'CSH-BR-030' TO WS-RULE
           IF WS-FROM-STATUS NOT = 'OPEN'
               MOVE 'AC-STATUS'    TO WS-FIELD
               MOVE WS-FROM-STATUS TO WS-VALUE
               MOVE 'FROM ACCOUNT NOT OPEN - JOURNAL BLOCKED' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF WS-TO-STATUS NOT = 'OPEN'
               MOVE 'AC-STATUS'  TO WS-FIELD
               MOVE WS-TO-STATUS TO WS-VALUE
               MOVE 'TO ACCOUNT NOT OPEN - JOURNAL BLOCKED' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
      *    CLI-ACCOUNT-REC STILL HOLDS THE FROM ACCOUNT (READ LAST)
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
               STRING 'FROM ACCOUNT RESTRICTED (' WS-RST-HIT
                      ') - JOURNAL BLOCKED' DELIMITED BY SIZE
                   INTO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE JR-FROM-ACCT TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   MOVE 'CB-ACCOUNT-NO' TO WS-FIELD
                   MOVE JR-FROM-ACCT    TO WS-VALUE
                   MOVE 'FROM ACCOUNT HAS NO CASH BALANCE' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
      *> RULE CSH-BR-001 AVAILABLE = CASH CREDIT + SWEEP - PENDING DR
           COMPUTE WS-AVAIL = CB-SWEEP-BAL - CB-PENDING-DEBIT
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO WS-AVAIL
           END-IF
           IF WS-AVAIL < 0
               MOVE 0 TO WS-AVAIL
           END-IF
           IF JR-AMOUNT > WS-AVAIL
               MOVE JR-AMOUNT TO WS-ED-AMT
               MOVE WS-AVAIL  TO WS-ED-AMT2
               MOVE 'JR-AMOUNT' TO WS-FIELD
               STRING 'JOURNAL ' WS-ED-AMT ' EXCEEDS AVAILABLE '
                      WS-ED-AMT2 DELIMITED BY SIZE INTO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF.
      *> RULE CSH-BR-034 SAME OWNER AUTO; OTHERWISE LOA + MAKER-CHECKER
       3400-APPROVAL.
           IF WS-FROM-CLIENT = WS-TO-CLIENT
               MOVE 'AUTO' TO WS-APPROVAL
               EXIT PARAGRAPH
           END-IF
           MOVE 'CSH-BR-034' TO WS-RULE
           EVALUATE TRUE
               WHEN JR-LOA-REF = SPACES
                   MOVE 'JR-LOA-REF' TO WS-FIELD
                   MOVE 'THIRD-PARTY JOURNAL NEEDS A SIGNED LOA'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN JR-MAKER = SPACES OR JR-CHECKER = SPACES
                   MOVE 'JR-CHECKER' TO WS-FIELD
                   MOVE 'THIRD-PARTY JOURNAL NEEDS MAKER AND CHECKER'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN JR-MAKER = JR-CHECKER
                   MOVE 'JR-CHECKER' TO WS-FIELD
                   MOVE JR-CHECKER   TO WS-VALUE
                   MOVE 'MAKER CANNOT APPROVE OWN JOURNAL' TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN OTHER
                   MOVE 'MKCK' TO WS-APPROVAL
           END-EVALUATE.
      *> RULE CSH-BR-034 IRA CONTRIBUTION / DISTRIBUTION CODES, LIMITS
       3600-IRA-RULES.
           MOVE 'CSH-BR-034' TO WS-RULE
           MOVE 'JR-IRA-CODE' TO WS-FIELD
           MOVE JR-IRA-CODE   TO WS-VALUE
           EVALUATE TRUE
               WHEN WS-FROM-TYPE = 'IR' AND WS-TO-TYPE = 'IR'
                   IF JR-IRA-CODE NOT = 'TR'
                      OR WS-FROM-CLIENT NOT = WS-TO-CLIENT
                       MOVE 'IRA TO IRA NEEDS CODE TR AND ONE OWNER'
                         TO WS-MSG
                       MOVE 'N' TO WS-OK
                   END-IF
               WHEN WS-TO-TYPE = 'IR'
                   PERFORM 3700-CONTRIBUTION
               WHEN WS-FROM-TYPE = 'IR'
                   EVALUATE TRUE
                       WHEN NOT JR-IRA-OUT
                           MOVE 'IRA DISTRIBUTION NEEDS CODE DN OR DE'
                             TO WS-MSG
                           MOVE 'N' TO WS-OK
                       WHEN JR-IRA-CODE = 'DN' AND WS-FROM-AGE < 60
                           MOVE 'DN NORMAL DISTRIBUTION BEFORE AGE 60 -
      -                         ' - USE DE' TO WS-MSG
                           MOVE 'N' TO WS-OK
                   END-EVALUATE
           END-EVALUATE.
       3700-CONTRIBUTION.
           IF NOT JR-IRA-IN
               MOVE 'IRA DEPOSIT NEEDS CODE CN, CP OR RO' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF JR-IRA-CODE = 'RO'
               EXIT PARAGRAPH
           END-IF
           MOVE 'JR-TAX-YEAR' TO WS-FIELD
           MOVE JR-TAX-YEAR   TO WS-VALUE
           IF JR-IRA-CODE = 'CN' AND JR-TAX-YEAR NOT = WS-BUS-YEAR
               MOVE 'CN CONTRIBUTION MUST BE FOR THE CURRENT TAX YEAR'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF JR-IRA-CODE = 'CP'
              AND (JR-TAX-YEAR NOT = WS-BUS-YEAR - 1
                   OR RX-BUS-DATE > WS-PRIOR-CUTOFF)
               MOVE 'CP PRIOR-YEAR CONTRIBUTION ONLY UNTIL 15 APRIL'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-YTD
           PERFORM VARYING YX FROM 1 BY 1 UNTIL YX > WS-YTD-N
               IF YT-ACCT(YX) = JR-TO-ACCT
                  AND YT-YEAR(YX) = JR-TAX-YEAR
                   MOVE YT-AMT(YX) TO WS-YTD
               END-IF
           END-PERFORM
           MOVE WS-LIMIT TO WS-AVAIL
           IF WS-TO-AGE >= 50
               ADD WS-CATCHUP TO WS-AVAIL
           END-IF
           IF WS-YTD + JR-AMOUNT > WS-AVAIL
               COMPUTE WS-ED-AMT = WS-AVAIL - WS-YTD
               MOVE 'JR-AMOUNT' TO WS-FIELD
               MOVE SPACES TO WS-VALUE
               STRING 'IRA CONTRIBUTION LIMIT: ROOM LEFT ' WS-ED-AMT
                   DELIMITED BY SIZE INTO WS-MSG
               MOVE 'N' TO WS-OK
           END-IF.
      *----------------------------------------------------------------*
       4000-POST.
      *    DEBIT LEG (BALANCE RECORD READ IN 3200): CASH, THEN SWEEP
           MOVE 0 TO WS-REDEEM
           IF CB-CASH-BAL < JR-AMOUNT
               IF CB-CASH-BAL > 0
                   COMPUTE WS-REDEEM = JR-AMOUNT - CB-CASH-BAL
               ELSE
                   MOVE JR-AMOUNT TO WS-REDEEM
               END-IF
           END-IF
           SUBTRACT WS-REDEEM FROM CB-SWEEP-BAL
           COMPUTE CB-CASH-BAL = CB-CASH-BAL - JR-AMOUNT + WS-REDEEM
           MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           IF WS-FS-CB NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CSHBAL (FROM)'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'JNLD' TO MV-TYPE
           COMPUTE WS-AMT = 0 - JR-AMOUNT
           MOVE JR-FROM-ACCT TO MV-ACCOUNT-NO
           PERFORM 4500-RECORD-MOVE
           MOVE MV-MOVE-ID TO WS-DEBIT-MOVE
      *    CREDIT LEG: CASH BUCKET OF THE RECEIVING ACCOUNT
           MOVE JR-TO-ACCT TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   INITIALIZE CSH-BALANCE-REC
                   MOVE JR-TO-ACCT TO CB-ACCOUNT-NO
                   MOVE '23' TO WS-FS-CB
           END-READ
           ADD JR-AMOUNT TO CB-CASH-BAL
           MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
           MOVE CSH-BALANCE-REC TO CBF-REC
           IF WS-FS-CB = '23'
               WRITE CBF-REC
           ELSE
               REWRITE CBF-REC
           END-IF
           IF WS-FS-CB NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CSHBAL (TO)' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 0 TO WS-REDEEM
           MOVE 'JNLC' TO MV-TYPE
           MOVE JR-AMOUNT TO WS-AMT
           MOVE JR-TO-ACCT TO MV-ACCOUNT-NO
           PERFORM 4500-RECORD-MOVE
           MOVE MV-MOVE-ID TO WS-CREDIT-MOVE
           IF JR-CONTRIB
               PERFORM 6900-ADD-YTD
           END-IF.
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
           STRING 'JNL ' JR-REQUEST-ID DELIMITED BY SIZE
               INTO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           ADD 1 TO WS-MV-CNT WS-WRITE-CNT WS-CTL-COUNT
           ADD MV-AMOUNT TO WS-MV-HASH
           IF WS-AMT > 0
               ADD WS-AMT TO WS-CTL-AMOUNT
           END-IF.
       5000-LOG.
           INITIALIZE CSH-JOURNAL-LOG
           MOVE JR-REQUEST-ID  TO JL-REQUEST-ID
           MOVE JR-FROM-ACCT   TO JL-FROM-ACCT
           MOVE JR-TO-ACCT     TO JL-TO-ACCT
           MOVE JR-AMOUNT      TO JL-AMOUNT
           MOVE JR-IRA-CODE    TO JL-IRA-CODE
           MOVE JR-TAX-YEAR    TO JL-TAX-YEAR
           IF REQ-OK
               MOVE 'PO' TO JL-STATUS
           ELSE
               MOVE 'RJ' TO JL-STATUS
               MOVE WS-RULE TO JL-RULE-ID
           END-IF
           MOVE WS-APPROVAL    TO JL-APPROVAL
           MOVE RX-BUS-DATE    TO JL-BUS-DATE
           MOVE WS-DEBIT-MOVE  TO JL-DEBIT-MOVE
           MOVE WS-CREDIT-MOVE TO JL-CREDIT-MOVE
           MOVE RX-RUN-ID      TO JL-RUN-ID
           MOVE CSH-JOURNAL-LOG TO JLF-REC
           WRITE JLF-REC
           IF WS-FS-JL NOT = '00'
               MOVE 'U0107' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON JRNLOG' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       6900-ADD-YTD.
           PERFORM VARYING YX FROM 1 BY 1
                   UNTIL YX > WS-YTD-N
                      OR (YT-ACCT(YX) = JR-TO-ACCT
                          AND YT-YEAR(YX) = JR-TAX-YEAR)
           END-PERFORM
           IF YX > WS-YTD-N
               IF WS-YTD-N >= 2000
                   MOVE 'U0108' TO RX-ABEND-CODE
                   MOVE 'IRA YTD TABLE FULL (2000)' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               ADD 1 TO WS-YTD-N
               MOVE JR-TO-ACCT  TO YT-ACCT(YX)
               MOVE JR-TAX-YEAR TO YT-YEAR(YX)
               MOVE 0           TO YT-AMT(YX)
           END-IF
           ADD WS-AMT TO YT-AMT(YX).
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
