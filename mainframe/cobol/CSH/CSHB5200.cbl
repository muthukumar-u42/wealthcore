      *================================================================*
      * CSHB5200 - ACH BATCH (DEPOSITS, WITHDRAWALS, RETURNS)          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHACH STEP CA020 (EOD 20:05 ET WHEN ach.yaml IS LANDED). *
      * PASS 1 (ACH LEDGER): NEXT-DAY DEPOSITS (SC) WHOSE EFFECTIVE    *
      *   DATE HAS COME ARE POSTED (PENDING CREDIT -> CASH, ACHD);     *
      *   RETURNED DEPOSITS STILL INSIDE THEIR HOLD BUILD THE HOLD     *
      *   TABLE.                                                       *
      * PASS 2 (CSHCACHR, WCFILHDR FRAMED), PER RECORD:                *
      *  REPLAY  REQUEST ID ALREADY IN THE LEDGER -> SKIPPED           *
      *  AH ENTRY: ACCOUNT KNOWN AND OPEN, NO RST-CIP/OFAC/LEGL;       *
      *   ABA ROUTING CHECK DIGIT (3-7-1); CSH-BR-033 NACHA CUT-OFF:   *
      *   SAME-DAY ONLY WHEN SUBMITTED BY 14:00:00 ET, OTHERWISE THE   *
      *   ENTRY IS EFFECTIVE THE NEXT BUSINESS DAY.                    *
      *   W: AMOUNT <= AVAILABLE (CSH-BR-030); CASH (THEN SWEEP) IS    *
      *      DEBITED AT ACCEPTANCE (ACHW).                             *
      *   D: REJECTED WHILE THE ACCOUNT HAS A RETURN HOLD; SAME-DAY    *
      *      CREDITS CASH (ACHD), NEXT-DAY GOES TO PENDING CREDIT (SC) *
      *      - NOT AVAILABLE UNTIL IT POSTS (CSH-BR-001).              *
      *  AR RETURN (CSH-BR-033): ORIGINAL MUST EXIST; A RETURNED       *
      *   DEPOSIT IS REVERSED (ACHR, OR THE PENDING CREDIT DROPPED)    *
      *   AND THE ACCOUNT'S ACH DEPOSITS ARE HELD FOR 10 DAYS; A       *
      *   RETURNED WITHDRAWAL IS RE-CREDITED.                          *
      * OUT: NACHA FILE (94 BYTES: 1 FILE HEADER, 5/6/8 PER EFFECTIVE  *
      * DATE, 9 FILE CONTROL; TXN 22 CREDIT / 27 DEBIT, ENTRY HASH =   *
      * SUM OF RDFI ROUTING 8 DIGITS) AND MOVES(+1). NO GL HERE: THE   *
      * BANK SETTLEMENT LEG IS POSTED BY TREASURY (OUT OF SCOPE).      *
      * RESTART: FROM THE TOP (LEDGER ROWS ARE SKIPPED).               *
      * RC 4 = AT LEAST ONE RECORD REJECTED.                           *
      * RULES : CSH-BR-001, CSH-BR-003, CSH-BR-030, CSH-BR-033,        *
      *         WC-TRC-002                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB5200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACH-FILE     ASSIGN TO ACHIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT LED-FILE     ASSIGN TO ACHLEDG
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ALF-KEY FILE STATUS IS WS-FS-AL.
           SELECT NACHA-FILE   ASSIGN TO NACHAOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT MOVE-FILE    ASSIGN TO MOVES
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ACH-FILE RECORDING MODE F.
       01  ACH-REC                      PIC X(200).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  LED-FILE.
       01  ALF-REC.
           05  ALF-KEY                  PIC X(16).
           05  FILLER                   PIC X(134).
       FD  NACHA-FILE RECORDING MODE F.
       01  NACHA-REC                    PIC X(94).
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
       01  WS-FS-AL                     PIC X(2).
       01  WS-ACH-EOF                   PIC X(1) VALUE 'N'.
       01  WS-OK                        PIC X(1).
           88  REQ-OK                       VALUE 'Y'.
       01  WS-RULE                      PIC X(12).
       01  WS-FIELD                     PIC X(30).
       01  WS-VALUE                     PIC X(40).
       01  WS-MSG                       PIC X(120).
       01  WS-AMT                       PIC S9(13)V99 COMP-3.
       01  WS-AVAIL                     PIC S9(13)V99 COMP-3.
       01  WS-REDEEM                    PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-EFF-DATE                  PIC 9(8).
       01  WS-HOLD-UNTIL                PIC 9(8).
       01  WS-R                         PIC 9(4) COMP.
       01  WS-RST-HIT                   PIC X(8).
       01  WS-OUTCOME                   PIC X(10).
      *    ABA CHECK DIGIT
       01  WS-RTN                       PIC X(9).
       01  WS-RTN-D REDEFINES WS-RTN.
           05  WS-RD                    PIC 9 OCCURS 9 TIMES.
       01  WS-RTN-SUM                   PIC 9(5).
      *    MOVES TRAILER
       01  WS-MV-CNT                    PIC 9(9) VALUE 0.
       01  WS-MV-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-MV-TYPE                   PIC X(4).
       01  WS-MV-ACCT                   PIC X(10).
       01  WS-MV-REF                    PIC X(16).
       01  WS-CNT-ACCEPTED              PIC 9(7) VALUE 0.
       01  WS-CNT-REJECTED              PIC 9(7) VALUE 0.
       01  WS-CNT-REPLAY                PIC 9(7) VALUE 0.
       01  WS-CNT-RETURNED              PIC 9(7) VALUE 0.
       01  WS-CNT-MATURED               PIC 9(7) VALUE 0.
      *    ACCOUNTS UNDER A RETURN HOLD (CSH-BR-033)
       01  WS-HOLD-N                    PIC 9(4) COMP VALUE 0.
       01  WS-HOLD-TAB.
           05  WS-HOLD-ROW OCCURS 500 TIMES INDEXED BY HX.
               10  HT-ACCT              PIC X(10).
               10  HT-UNTIL             PIC 9(8).
      *    NACHA ENTRIES COLLECTED FOR THE FILE (GROUPED BY EFF DATE)
       01  WS-NE-N                      PIC 9(4) COMP VALUE 0.
       01  WS-NE-TAB.
           05  WS-NE-ROW OCCURS 3000 TIMES INDEXED BY NX.
               10  NE-EFF               PIC 9(8).
               10  NE-TXN               PIC 9(2).
               10  NE-RTN               PIC X(9).
               10  NE-DFI-ACCT          PIC X(17).
               10  NE-AMT               PIC S9(13)V99 COMP-3.
               10  NE-ACCT              PIC X(10).
               10  NE-NAME              PIC X(22).
       01  WS-BATCH-DATES.
           05  WS-BD                    PIC 9(8) OCCURS 2 TIMES.
       01  WS-B                         PIC 9 COMP.
       01  WS-BATCH-NO                  PIC 9(7) VALUE 0.
       01  WS-TRACE                     PIC 9(7) VALUE 0.
       01  WS-B-CNT                     PIC 9(6).
       01  WS-B-HASH                    PIC 9(12).
       01  WS-B-DR                      PIC 9(12).
       01  WS-B-CR                      PIC 9(12).
       01  WS-F-BATCHES                 PIC 9(6) VALUE 0.
       01  WS-F-CNT                     PIC 9(8) VALUE 0.
       01  WS-F-HASH                    PIC 9(12) VALUE 0.
       01  WS-F-DR                      PIC 9(12) VALUE 0.
       01  WS-F-CR                      PIC 9(12) VALUE 0.
       01  WS-F-RECS                    PIC 9(6) VALUE 0.
       01  WS-CENTS                     PIC 9(10).
       01  WS-RTN8                      PIC 9(8).
       01  WS-ODFI                      PIC X(8) VALUE '02100089'.
       01  WS-CO-ID                     PIC X(10) VALUE '1987654321'.
      *    NACHA RECORD LAYOUTS (94 BYTES)
       01  NF-HEADER.
           05  FILLER                   PIC X(3)  VALUE '101'.
           05  FILLER                   PIC X(10) VALUE ' 021000089'.
           05  FILLER                   PIC X(10) VALUE '1987654321'.
           05  NF-CREATE-DATE           PIC 9(6).
           05  FILLER                   PIC X(4)  VALUE '2000'.
           05  FILLER                   PIC X(1)  VALUE 'A'.
           05  FILLER                   PIC X(3)  VALUE '094'.
           05  FILLER                   PIC X(2)  VALUE '10'.
           05  FILLER                   PIC X(1)  VALUE '1'.
           05  FILLER                   PIC X(23)
                                        VALUE 'SYNTHETIC ODFI BANK'.
           05  FILLER                   PIC X(23)
                                        VALUE 'TERRAFORTUNA WEALTHCORE'.
           05  FILLER                   PIC X(8)  VALUE SPACES.
       01  NB-HEADER.
           05  FILLER                   PIC X(1)  VALUE '5'.
           05  FILLER                   PIC X(3)  VALUE '200'.
           05  FILLER                   PIC X(16)
                                        VALUE 'TERRAFORTUNA WC'.
           05  FILLER                   PIC X(20) VALUE SPACES.
           05  FILLER                   PIC X(10) VALUE '1987654321'.
           05  FILLER                   PIC X(3)  VALUE 'PPD'.
           05  FILLER                   PIC X(10) VALUE 'BROKERAGE'.
           05  NB-DESC-DATE             PIC 9(6).
           05  NB-EFF-DATE              PIC 9(6).
           05  FILLER                   PIC X(3)  VALUE SPACES.
           05  FILLER                   PIC X(1)  VALUE '1'.
           05  NB-ODFI                  PIC X(8).
           05  NB-BATCH                 PIC 9(7).
       01  NE-DETAIL.
           05  FILLER                   PIC X(1)  VALUE '6'.
           05  ND-TXN                   PIC 9(2).
           05  ND-RTN                   PIC X(9).
           05  ND-DFI-ACCT              PIC X(17).
           05  ND-AMOUNT                PIC 9(10).
           05  ND-IND-ID                PIC X(15).
           05  ND-NAME                  PIC X(22).
           05  FILLER                   PIC X(2)  VALUE SPACES.
           05  FILLER                   PIC X(1)  VALUE '0'.
           05  ND-TRACE-ODFI            PIC X(8).
           05  ND-TRACE-SEQ             PIC 9(7).
       01  NB-CONTROL.
           05  FILLER                   PIC X(1)  VALUE '8'.
           05  FILLER                   PIC X(3)  VALUE '200'.
           05  NC-COUNT                 PIC 9(6).
           05  NC-HASH                  PIC 9(10).
           05  NC-DR                    PIC 9(12).
           05  NC-CR                    PIC 9(12).
           05  FILLER                   PIC X(10) VALUE '1987654321'.
           05  FILLER                   PIC X(25) VALUE SPACES.
           05  NC-ODFI                  PIC X(8).
           05  NC-BATCH                 PIC 9(7).
       01  NF-CONTROL.
           05  FILLER                   PIC X(1)  VALUE '9'.
           05  NT-BATCHES               PIC 9(6).
           05  NT-BLOCKS                PIC 9(6).
           05  NT-COUNT                 PIC 9(8).
           05  NT-HASH                  PIC 9(10).
           05  NT-DR                    PIC 9(12).
           05  NT-CR                    PIC 9(12).
           05  FILLER                   PIC X(39) VALUE SPACES.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY CSHCACHR.
       COPY CSHCACHL.
       COPY WCSEQLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB5200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACH-FILE ACCT-FILE
           OPEN I-O BAL-FILE LED-FILE
           OPEN OUTPUT NACHA-FILE MOVE-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CB NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-AL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL, CLIACCT OR ACHLEDG'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE  TO WS-BD(1)
           MOVE RX-NEXT-DATE TO WS-BD(2)
           PERFORM 8100-HEADER
           PERFORM 1000-LEDGER-PASS
           PERFORM 1100-READ-HEADER
           PERFORM UNTIL WS-ACH-EOF = 'Y'
               PERFORM 1200-READ-NEXT
               IF WS-ACH-EOF NOT = 'Y'
                   PERFORM 2000-ONE-RECORD
               END-IF
           END-PERFORM
           PERFORM 7000-WRITE-NACHA
           PERFORM 8200-TRAILER
           DISPLAY 'CSHB5200 TOTALS ACCEPTED ' WS-CNT-ACCEPTED
                   ' REJECTED ' WS-CNT-REJECTED
                   ' RETURNED ' WS-CNT-RETURNED
                   ' REPLAYED ' WS-CNT-REPLAY
                   ' MATURED ' WS-CNT-MATURED
           CLOSE ACH-FILE ACCT-FILE BAL-FILE LED-FILE NACHA-FILE
                 MOVE-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CSH-BR-001 NEXT-DAY DEPOSITS POST ON THEIR EFFECTIVE DATE
      *> RULE CSH-BR-033 RETURN HOLDS STILL IN FORCE
       1000-LEDGER-PASS.
           MOVE LOW-VALUES TO ALF-KEY
           START LED-FILE KEY IS NOT LESS THAN ALF-KEY
               INVALID KEY MOVE '10' TO WS-FS-AL
           END-START
           PERFORM UNTIL WS-FS-AL = '10'
               READ LED-FILE NEXT INTO CSH-ACH-LEDGER
                   AT END MOVE '10' TO WS-FS-AL
               END-READ
               IF WS-FS-AL NOT = '10'
                   IF AL-SCHEDULED AND AL-EFF-DATE <= RX-BUS-DATE
                       PERFORM 1010-MATURE-DEPOSIT
                   END-IF
                   IF AL-RETURNED AND AL-DIRECTION = 'D'
                      AND AL-HOLD-UNTIL >= RX-BUS-DATE
                       MOVE AL-ACCOUNT-NO TO WS-MV-ACCT
                       MOVE AL-HOLD-UNTIL TO WS-HOLD-UNTIL
                       PERFORM 6800-ADD-HOLD
                   END-IF
               END-IF
           END-PERFORM
           MOVE '00' TO WS-FS-AL.
       1010-MATURE-DEPOSIT.
           MOVE AL-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   MOVE 'U0105' TO RX-ABEND-CODE
                   MOVE 'SCHEDULED ACH DEPOSIT WITHOUT A CASH BALANCE'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           SUBTRACT AL-AMOUNT FROM CB-PENDING-CREDIT
           ADD AL-AMOUNT TO CB-CASH-BAL
           PERFORM 4900-REWRITE-BAL
           MOVE 0 TO WS-REDEEM
           MOVE 'ACHD'        TO WS-MV-TYPE
           MOVE AL-AMOUNT     TO WS-AMT
           MOVE AL-REQUEST-ID TO WS-MV-REF
           PERFORM 4500-RECORD-MOVE
           MOVE 'PO'       TO AL-STATUS
           MOVE MV-MOVE-ID TO AL-MOVE-ID
           MOVE CSH-ACH-LEDGER TO ALF-REC
           REWRITE ALF-REC
           ADD 1 TO WS-CNT-MATURED
           MOVE AL-AMOUNT TO WS-ED-AMT
           DISPLAY 'CSHB5200 RESULT ' AL-REQUEST-ID ' MATURED '
                   AL-ACCOUNT-NO ' ' WS-ED-AMT.
      *> RULE WC-TRC-002 ACH FILE HEADER/TRAILER
       1100-READ-HEADER.
           READ ACH-FILE
               AT END MOVE 'Y' TO WS-ACH-EOF
           END-READ
           MOVE ACH-REC(1:160) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'ACH'       TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-NEXT.
           READ ACH-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'ACHIN ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF ACH-REC(1:2) = 'TL'
               MOVE ACH-REC(1:160) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-ACH-EOF
           ELSE
               MOVE ACH-REC TO CSH-ACH-REQ
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '        TO FH-CTL-FUNCTION
               MOVE AH-AMOUNT     TO FH-CTL-AMOUNT
               MOVE AH-REQUEST-ID TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-ONE-RECORD.
           MOVE 'Y' TO WS-OK
           MOVE SPACES TO WS-RULE WS-FIELD WS-VALUE WS-MSG WS-OUTCOME
           EVALUATE TRUE
               WHEN AH-ENTRY
                   PERFORM 3000-ENTRY
               WHEN AH-RETURN
                   PERFORM 5000-RETURN
               WHEN OTHER
                   MOVE 'CSH-BR-003'  TO WS-RULE
                   MOVE 'AH-REC-TYPE' TO WS-FIELD
                   MOVE AH-REC-TYPE   TO WS-VALUE
                   MOVE 'UNKNOWN ACH RECORD TYPE' TO WS-MSG
                   MOVE 'N' TO WS-OK
           END-EVALUATE
           EVALUATE TRUE
               WHEN WS-OUTCOME = 'REPLAY'
                   ADD 1 TO WS-CNT-REPLAY
                   DISPLAY 'CSHB5200 RESULT ' AH-REQUEST-ID ' REPLAY'
               WHEN NOT REQ-OK
                   ADD 1 TO WS-CNT-REJECTED
                   MOVE WS-RULE       TO ER-RULE-ID
                   MOVE 4             TO ER-SEVERITY
                   MOVE AH-REQUEST-ID TO ER-RECORD-KEY
                   MOVE WS-FIELD      TO ER-FIELD-NAME
                   MOVE WS-VALUE      TO ER-FIELD-VALUE
                   MOVE WS-MSG        TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   DISPLAY 'CSHB5200 RESULT ' AH-REQUEST-ID
                           ' REJECTED ' WS-RULE ' ' WS-MSG(1:60)
               WHEN OTHER
                   MOVE AH-AMOUNT TO WS-ED-AMT
                   DISPLAY 'CSHB5200 RESULT ' AH-REQUEST-ID ' '
                           WS-OUTCOME ' ' AH-ACCOUNT-NO ' '
                           WS-ED-AMT ' EFF ' WS-EFF-DATE
           END-EVALUATE.
       3000-ENTRY.
           MOVE AH-REQUEST-ID TO ALF-KEY
           READ LED-FILE INTO CSH-ACH-LEDGER
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-AL = '00'
               MOVE 'REPLAY' TO WS-OUTCOME
               EXIT PARAGRAPH
           END-IF
           PERFORM 3100-VALIDATE
           IF REQ-OK
      *> RULE CSH-BR-033 NACHA SAME-DAY CUT-OFF 14:00:00 ET
               IF AH-SAME-DAY = 'Y' AND AH-SUBMIT-TIME <= 140000
                   MOVE RX-BUS-DATE  TO WS-EFF-DATE
               ELSE
                   MOVE RX-NEXT-DATE TO WS-EFF-DATE
               END-IF
               IF AH-WITHDRAWAL
                   PERFORM 4000-WITHDRAW
               ELSE
                   PERFORM 4200-DEPOSIT
               END-IF
           END-IF
           IF REQ-OK
               ADD 1 TO WS-CNT-ACCEPTED
               PERFORM 6900-ADD-NACHA
           END-IF
           PERFORM 6000-LOG-ENTRY.
       3100-VALIDATE.
           IF AH-AMOUNT NOT > 0
              OR (NOT AH-DEPOSIT AND NOT AH-WITHDRAWAL)
               MOVE 'CSH-BR-003'   TO WS-RULE
               MOVE 'AH-AMOUNT'    TO WS-FIELD
               MOVE 'ACH NEEDS A POSITIVE AMOUNT AND DIRECTION D/W'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE AH-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'CSH-BR-003'    TO WS-RULE
                   MOVE 'AH-ACCOUNT-NO' TO WS-FIELD
                   MOVE AH-ACCOUNT-NO   TO WS-VALUE
                   MOVE 'ACCOUNT NOT FOUND IN CLI' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
      *> RULE CSH-BR-033 RDFI ROUTING NUMBER MUST PASS THE ABA CHECK
           MOVE AH-ROUTING TO WS-RTN
           IF WS-RTN NOT NUMERIC
               MOVE 99 TO WS-RTN-SUM
           ELSE
               COMPUTE WS-RTN-SUM =
                   3 * (WS-RD(1) + WS-RD(4) + WS-RD(7))
                 + 7 * (WS-RD(2) + WS-RD(5) + WS-RD(8))
                 +     (WS-RD(3) + WS-RD(6) + WS-RD(9))
           END-IF
           IF WS-RTN NOT NUMERIC
              OR FUNCTION MOD(WS-RTN-SUM, 10) NOT = 0
               MOVE 'CSH-BR-033' TO WS-RULE
               MOVE 'AH-ROUTING' TO WS-FIELD
               MOVE AH-ROUTING   TO WS-VALUE
               MOVE 'RDFI ROUTING NUMBER FAILS THE ABA CHECK DIGIT'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 'CSH-BR-030' TO WS-RULE
           IF AC-STATUS NOT = 'OPEN'
               MOVE 'AC-STATUS' TO WS-FIELD
               MOVE AC-STATUS   TO WS-VALUE
               MOVE 'ACCOUNT NOT OPEN - ACH BLOCKED' TO WS-MSG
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
                      ') - ACH BLOCKED' DELIMITED BY SIZE INTO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE AH-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   INITIALIZE CSH-BALANCE-REC
                   MOVE AH-ACCOUNT-NO TO CB-ACCOUNT-NO
                   MOVE '23' TO WS-FS-CB
           END-READ
           MOVE SPACES TO WS-RULE.
      *> RULE CSH-BR-030 WITHDRAWALS <= AVAILABLE; DEBITED AT ACCEPTANCE
       4000-WITHDRAW.
           COMPUTE WS-AVAIL = CB-SWEEP-BAL - CB-PENDING-DEBIT
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO WS-AVAIL
           END-IF
           IF WS-AVAIL < 0
               MOVE 0 TO WS-AVAIL
           END-IF
           IF AH-AMOUNT > WS-AVAIL OR WS-FS-CB = '23'
               MOVE AH-AMOUNT TO WS-ED-AMT
               MOVE WS-AVAIL  TO WS-ED-AMT2
               MOVE 'CSH-BR-030' TO WS-RULE
               MOVE 'AH-AMOUNT'  TO WS-FIELD
               STRING 'ACH WITHDRAWAL ' WS-ED-AMT
                      ' EXCEEDS AVAILABLE ' WS-ED-AMT2
                   DELIMITED BY SIZE INTO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-REDEEM
           IF CB-CASH-BAL < AH-AMOUNT
               IF CB-CASH-BAL > 0
                   COMPUTE WS-REDEEM = AH-AMOUNT - CB-CASH-BAL
               ELSE
                   MOVE AH-AMOUNT TO WS-REDEEM
               END-IF
           END-IF
           SUBTRACT WS-REDEEM FROM CB-SWEEP-BAL
           COMPUTE CB-CASH-BAL = CB-CASH-BAL - AH-AMOUNT + WS-REDEEM
           PERFORM 4900-REWRITE-BAL
           MOVE 'ACHW' TO WS-MV-TYPE
           COMPUTE WS-AMT = 0 - AH-AMOUNT
           MOVE AH-REQUEST-ID TO WS-MV-REF
           PERFORM 4500-RECORD-MOVE
           MOVE 'ACCEPTED' TO WS-OUTCOME.
      *> RULE CSH-BR-033 NO NEW ACH DEPOSITS DURING A RETURN HOLD
       4200-DEPOSIT.
           PERFORM VARYING HX FROM 1 BY 1 UNTIL HX > WS-HOLD-N
               IF HT-ACCT(HX) = AH-ACCOUNT-NO
                   MOVE 'CSH-BR-033'    TO WS-RULE
                   MOVE 'AH-ACCOUNT-NO' TO WS-FIELD
                   MOVE AH-ACCOUNT-NO   TO WS-VALUE
                   STRING 'ACH DEPOSITS HELD AFTER A RETURN UNTIL '
                          HT-UNTIL DELIMITED BY SIZE INTO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM
           IF WS-EFF-DATE = RX-BUS-DATE
               ADD AH-AMOUNT TO CB-CASH-BAL
               PERFORM 4900-REWRITE-BAL
               MOVE 0 TO WS-REDEEM
               MOVE 'ACHD' TO WS-MV-TYPE
               MOVE AH-AMOUNT TO WS-AMT
               MOVE AH-REQUEST-ID TO WS-MV-REF
               PERFORM 4500-RECORD-MOVE
               MOVE 'ACCEPTED' TO WS-OUTCOME
           ELSE
      *        NEXT-DAY: PENDING CREDIT, NOT AVAILABLE (CSH-BR-001)
               ADD AH-AMOUNT TO CB-PENDING-CREDIT
               PERFORM 4900-REWRITE-BAL
               MOVE SPACES TO MV-MOVE-ID
               MOVE 'SCHEDULED' TO WS-OUTCOME
           END-IF.
       4500-RECORD-MOVE.
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SPACES TO MV-MOVE-ID
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE CB-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE WS-MV-TYPE    TO MV-TYPE
           MOVE 'C'           TO MV-BUCKET
           MOVE WS-AMT        TO MV-AMOUNT
           MOVE WS-REDEEM     TO MV-SWEEP-REDEEM
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE
           MOVE 'CSH'         TO MV-SOURCE-APP
           MOVE SPACES        TO MV-SOURCE-REF
           STRING 'ACH ' WS-MV-REF DELIMITED BY SIZE
               INTO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           ADD 1 TO WS-MV-CNT WS-WRITE-CNT WS-CTL-COUNT
           ADD MV-AMOUNT TO WS-MV-HASH
           IF WS-AMT > 0
               ADD WS-AMT TO WS-CTL-AMOUNT
           ELSE
               SUBTRACT WS-AMT FROM WS-CTL-AMOUNT
           END-IF.
       4900-REWRITE-BAL.
           MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
           MOVE CSH-BALANCE-REC TO CBF-REC
           IF WS-FS-CB = '23'
               WRITE CBF-REC
           ELSE
               REWRITE CBF-REC
           END-IF
           IF WS-FS-CB NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE/REWRITE FAILED ON CSHBAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
      *----------------------------------------------------------------*
      *> RULE CSH-BR-033 RETURN REVERSES THE ENTRY; DEPOSIT 10-DAY HOLD
       5000-RETURN.
           MOVE AH-ORIG-REQ TO ALF-KEY
           READ LED-FILE INTO CSH-ACH-LEDGER
               INVALID KEY
                   MOVE 'CSH-BR-033'  TO WS-RULE
                   MOVE 'AH-ORIG-REQ' TO WS-FIELD
                   MOVE AH-ORIG-REQ   TO WS-VALUE
                   MOVE 'RETURN FOR AN UNKNOWN ACH ENTRY' TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
           IF AL-RETURNED
               MOVE 'REPLAY' TO WS-OUTCOME
               EXIT PARAGRAPH
           END-IF
           IF AH-RETURN-CODE NOT = 'R01' AND NOT = 'R02'
              AND NOT = 'R03' AND NOT = 'R04' AND NOT = 'R08'
              AND NOT = 'R10' AND NOT = 'R16' AND NOT = 'R29'
               MOVE 'CSH-BR-033'     TO WS-RULE
               MOVE 'AH-RETURN-CODE' TO WS-FIELD
               MOVE AH-RETURN-CODE   TO WS-VALUE
               MOVE 'UNSUPPORTED NACHA RETURN REASON CODE' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF NOT AL-POSTED AND NOT AL-SCHEDULED
               MOVE 'CSH-BR-033' TO WS-RULE
               MOVE 'AL-STATUS'  TO WS-FIELD
               MOVE AL-STATUS    TO WS-VALUE
               MOVE 'RETURN FOR AN ENTRY THAT WAS NEVER ACCEPTED'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE AL-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   MOVE 'U0107' TO RX-ABEND-CODE
                   MOVE 'RETURNED ACH ENTRY WITHOUT A CASH BALANCE'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           MOVE 0 TO WS-REDEEM
           MOVE AH-REQUEST-ID TO WS-MV-REF
           MOVE 0 TO WS-HOLD-UNTIL
           EVALUATE TRUE
               WHEN AL-DIRECTION = 'D' AND AL-SCHEDULED
                   SUBTRACT AL-AMOUNT FROM CB-PENDING-CREDIT
                   PERFORM 4900-REWRITE-BAL
               WHEN AL-DIRECTION = 'D'
                   SUBTRACT AL-AMOUNT FROM CB-CASH-BAL
                   PERFORM 4900-REWRITE-BAL
                   MOVE 'ACHR' TO WS-MV-TYPE
                   COMPUTE WS-AMT = 0 - AL-AMOUNT
                   PERFORM 4500-RECORD-MOVE
               WHEN OTHER
                   ADD AL-AMOUNT TO CB-CASH-BAL
                   PERFORM 4900-REWRITE-BAL
                   MOVE 'ACHR' TO WS-MV-TYPE
                   MOVE AL-AMOUNT TO WS-AMT
                   PERFORM 4500-RECORD-MOVE
           END-EVALUATE
           IF AL-DIRECTION = 'D'
               COMPUTE WS-HOLD-UNTIL = FUNCTION DATE-OF-INTEGER(
                   FUNCTION INTEGER-OF-DATE(RX-BUS-DATE) + 10)
               MOVE AL-ACCOUNT-NO TO WS-MV-ACCT
               PERFORM 6800-ADD-HOLD
           END-IF
           MOVE 'RT'           TO AL-STATUS
           MOVE AH-RETURN-CODE TO AL-RETURN-CODE
           MOVE RX-BUS-DATE    TO AL-RETURN-DATE
           MOVE WS-HOLD-UNTIL  TO AL-HOLD-UNTIL
           MOVE CSH-ACH-LEDGER TO ALF-REC
           REWRITE ALF-REC
           IF WS-FS-AL NOT = '00'
               MOVE 'U0108' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON ACHLEDG' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-CNT-RETURNED
           MOVE AL-EFF-DATE TO WS-EFF-DATE
           MOVE AL-ACCOUNT-NO TO AH-ACCOUNT-NO
           MOVE AL-AMOUNT TO AH-AMOUNT
           STRING 'RETURN' AH-RETURN-CODE DELIMITED BY SIZE
               INTO WS-OUTCOME.
      *----------------------------------------------------------------*
       6000-LOG-ENTRY.
           IF WS-OUTCOME = 'REPLAY'
               EXIT PARAGRAPH
           END-IF
           INITIALIZE CSH-ACH-LEDGER
           MOVE AH-REQUEST-ID TO AL-REQUEST-ID
           MOVE AH-ACCOUNT-NO TO AL-ACCOUNT-NO
           MOVE AH-DIRECTION  TO AL-DIRECTION
           MOVE AH-AMOUNT     TO AL-AMOUNT
           MOVE RX-BUS-DATE   TO AL-SUBMIT-DATE
           MOVE RX-RUN-ID     TO AL-RUN-ID
           EVALUATE TRUE
               WHEN NOT REQ-OK
                   MOVE 'RJ'    TO AL-STATUS
                   MOVE WS-RULE TO AL-RULE-ID
               WHEN WS-OUTCOME = 'SCHEDULED'
                   MOVE 'SC'        TO AL-STATUS
                   MOVE WS-EFF-DATE TO AL-EFF-DATE
               WHEN OTHER
                   MOVE 'PO'        TO AL-STATUS
                   MOVE WS-EFF-DATE TO AL-EFF-DATE
                   MOVE MV-MOVE-ID  TO AL-MOVE-ID
           END-EVALUATE
           MOVE CSH-ACH-LEDGER TO ALF-REC
           WRITE ALF-REC
           IF WS-FS-AL NOT = '00'
               MOVE 'U0109' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON ACHLEDG' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       6800-ADD-HOLD.
           PERFORM VARYING HX FROM 1 BY 1
                   UNTIL HX > WS-HOLD-N OR HT-ACCT(HX) = WS-MV-ACCT
           END-PERFORM
           IF HX > WS-HOLD-N
               IF WS-HOLD-N >= 500
                   MOVE 'U0110' TO RX-ABEND-CODE
                   MOVE 'ACH HOLD TABLE FULL (500)' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               ADD 1 TO WS-HOLD-N
               MOVE WS-MV-ACCT TO HT-ACCT(HX)
               MOVE 0 TO HT-UNTIL(HX)
           END-IF
           IF WS-HOLD-UNTIL > HT-UNTIL(HX)
               MOVE WS-HOLD-UNTIL TO HT-UNTIL(HX)
           END-IF.
       6900-ADD-NACHA.
           IF WS-NE-N >= 3000
               MOVE 'U0111' TO RX-ABEND-CODE
               MOVE 'NACHA ENTRY TABLE FULL (3000)' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-NE-N
           SET NX TO WS-NE-N
           MOVE WS-EFF-DATE   TO NE-EFF(NX)
           IF AH-WITHDRAWAL
               MOVE 22 TO NE-TXN(NX)
           ELSE
               MOVE 27 TO NE-TXN(NX)
           END-IF
           MOVE AH-ROUTING    TO NE-RTN(NX)
           MOVE AH-BANK-ACCT  TO NE-DFI-ACCT(NX)
           MOVE AH-AMOUNT     TO NE-AMT(NX)
           MOVE AH-ACCOUNT-NO TO NE-ACCT(NX)
           MOVE AH-NAME       TO NE-NAME(NX).
      *----------------------------------------------------------------*
       7000-WRITE-NACHA.
           MOVE RX-BUS-DATE(3:6) TO NF-CREATE-DATE
           WRITE NACHA-REC FROM NF-HEADER
           ADD 1 TO WS-F-RECS
           PERFORM VARYING WS-B FROM 1 BY 1 UNTIL WS-B > 2
               MOVE 0 TO WS-B-CNT WS-B-HASH WS-B-DR WS-B-CR
               PERFORM VARYING NX FROM 1 BY 1 UNTIL NX > WS-NE-N
                   IF NE-EFF(NX) = WS-BD(WS-B)
                       IF WS-B-CNT = 0
                           PERFORM 7100-BATCH-HEADER
                       END-IF
                       PERFORM 7200-ENTRY-DETAIL
                   END-IF
               END-PERFORM
               IF WS-B-CNT > 0
                   PERFORM 7300-BATCH-CONTROL
               END-IF
           END-PERFORM
           MOVE WS-F-BATCHES TO NT-BATCHES
           ADD 1 TO WS-F-RECS
           COMPUTE NT-BLOCKS = (WS-F-RECS + 9) / 10
           MOVE WS-F-CNT     TO NT-COUNT
           MOVE WS-F-HASH(3:10) TO NT-HASH
           MOVE WS-F-DR      TO NT-DR
           MOVE WS-F-CR      TO NT-CR
           WRITE NACHA-REC FROM NF-CONTROL
           DISPLAY 'CSHB5200 NACHA BATCHES ' WS-F-BATCHES
                   ' ENTRIES ' WS-F-CNT ' DEBIT ' WS-F-DR
                   ' CREDIT ' WS-F-CR.
       7100-BATCH-HEADER.
           ADD 1 TO WS-BATCH-NO WS-F-BATCHES WS-F-RECS
           MOVE RX-BUS-DATE(3:6)  TO NB-DESC-DATE
           MOVE WS-BD(WS-B)(3:6)  TO NB-EFF-DATE
           MOVE WS-ODFI           TO NB-ODFI
           MOVE WS-BATCH-NO       TO NB-BATCH
           WRITE NACHA-REC FROM NB-HEADER.
       7200-ENTRY-DETAIL.
           ADD 1 TO WS-B-CNT WS-F-CNT WS-TRACE WS-F-RECS
           MOVE NE-TXN(NX)      TO ND-TXN
           MOVE NE-RTN(NX)      TO ND-RTN
           MOVE NE-DFI-ACCT(NX) TO ND-DFI-ACCT
           COMPUTE WS-CENTS = NE-AMT(NX) * 100
           MOVE WS-CENTS        TO ND-AMOUNT
           MOVE NE-ACCT(NX)     TO ND-IND-ID
           MOVE NE-NAME(NX)     TO ND-NAME
           MOVE WS-ODFI         TO ND-TRACE-ODFI
           MOVE WS-TRACE        TO ND-TRACE-SEQ
           WRITE NACHA-REC FROM NE-DETAIL
           MOVE NE-RTN(NX)(1:8) TO WS-RTN8
           ADD WS-RTN8 TO WS-B-HASH WS-F-HASH
           IF NE-TXN(NX) = 27
               ADD WS-CENTS TO WS-B-DR WS-F-DR
           ELSE
               ADD WS-CENTS TO WS-B-CR WS-F-CR
           END-IF.
       7300-BATCH-CONTROL.
           ADD 1 TO WS-F-RECS
           MOVE WS-B-CNT        TO NC-COUNT
           MOVE WS-B-HASH(3:10) TO NC-HASH
           MOVE WS-B-DR         TO NC-DR
           MOVE WS-B-CR         TO NC-CR
           MOVE WS-ODFI         TO NC-ODFI
           MOVE WS-BATCH-NO     TO NC-BATCH
           WRITE NACHA-REC FROM NB-CONTROL.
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
