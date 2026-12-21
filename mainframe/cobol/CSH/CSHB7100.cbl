      *================================================================*
      * CSHB7100 - CASH EXTRACT TO REC / RPT / RSK                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHXTRC STEP CX020 (AFTER THE CSH EOD CHAIN).             *
      * ONE CSHCXTRC RECORD PER ACCOUNT ON WCL.CSH.BALANCE.KSDS:       *
      *   BUCKETS CASH / SWEEP / MARGIN DEBIT / SHORT, PENDING CREDIT  *
      *   AND DEBIT; CASH NET = CASH + SWEEP - MARGIN DEBIT;           *
      *   FREE CREDIT = CASH CREDIT + SWEEP;                           *
      *   AVAILABLE (CSH-BR-001) = CASH CREDIT + SWEEP - PENDING DEBIT;*
      *   WITHDRAWAL BLOCK (CSH-BR-030): STATUS NOT OPEN OR ACTIVE     *
      *   RST-CIP / RST-OFAC / RST-LEGL, OR NO CLI ACCOUNT.            *
      *   THE DAY'S MOVEMENTS (ALL MOVEMENT GDGS, SORTED BY ACCOUNT,   *
      *   CSHSXTRM) VALUED ON THE BUSINESS DATE, BY CLASS:             *
      *     SETTLE TBUY TSEL TCXL; SWEEP SWPI SWPR SWPX (BUCKET        *
      *     TRANSFERS); MONEY ACHD ACHW ACHR CHKD JNLD JNLC WIRE;      *
      *     INCOME SINT MINT; CA CDIV; MARGIN MDRL MPAY MPYS (BUCKET   *
      *     TRANSFERS) AND ANY OTHER TYPE -> OTHER.                    *
      *   DAY NET = SETTLEMENT + MONEY + INCOME + CA (TRANSFERS ONLY   *
      *   MOVE AMOUNTS BETWEEN BUCKETS).                               *
      *   OPENING CASH NET = CLOSING CASH NET OF THE PREVIOUS EXTRACT  *
      *   (WCL.CSH.XTRCTL.KSDS); RECON OK WHEN OPENING + DAY NET =     *
      *   CLOSING CASH NET, ELSE BREAK (REJECT SEV 4). FIRST EXTRACT   *
      *   OF AN ACCOUNT: RECON NEW. A RERUN ON THE SAME DATE KEEPS THE *
      *   OPENING STORED BY THE FIRST RUN.                             *
      * REJECTS: BALANCE WITHOUT A CLI ACCOUNT (SEV 4, HOUSE ACCOUNTS *
      *   EXEMPT), MOVEMENT OF THE DAY ON AN ACCOUNT WITHOUT A CASH    *
      *   BALANCE (SEV 4).                                             *
      * OUT: CXRAW (HD, RECORDS, TL) -> SORT CSHSXTRC BY CLIENT AND    *
      *   ACCOUNT -> WCL.CSH.JCSHXTRC.CASHOUT(+1).                     *
      * RESTART: RE-RUNNABLE (READ ONLY ON THE MASTERS).               *
      * RULES : CSH-BR-001, CSH-BR-003, CSH-BR-030, REC-BR-010         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB7100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BLF-KEY FILE STATUS IS WS-FS-BL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT MOVE-FILE    ASSIGN TO MOVESRT
               ORGANIZATION IS SEQUENTIAL.
           SELECT CTL-FILE     ASSIGN TO XTRCTL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS XCF-KEY FILE STATUS IS WS-FS-XC.
           SELECT OUT-FILE     ASSIGN TO CXRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BAL-FILE.
       01  BLF-REC.
           05  BLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-IN                      PIC X(150).
       FD  CTL-FILE.
       01  XCF-REC.
           05  XCF-KEY                  PIC X(10).
           05  FILLER                   PIC X(90).
       FD  OUT-FILE RECORDING MODE F.
       01  OUT-REC                      PIC X(300).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY CSHCXTRC.
       COPY CSHCXCTL.
       01  WS-FS-BL                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-XC                     PIC X(2).
       01  WS-CTL-FOUND                 PIC X(1).
       01  WS-OPEN-NET                  PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-BAL-EOF                   PIC X(1) VALUE 'N'.
       01  WS-MV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-ACCT-OK                   PIC X(1).
       01  WS-R                         PIC 9(4) COMP.
       01  WS-MV-CNT                    PIC 9(9) VALUE 0.
       01  WS-MV-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-EXPECT                    PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-D.
           05  WS-D-SETTLE              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-SWEEP               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-MONEY               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-INCOME              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-CA                  PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-OTHER               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-NET                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-D-CNT                 PIC 9(5) VALUE 0.
           05  WS-D-ACCT                PIC X(10) VALUE SPACES.
       01  WS-CNT.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-BREAK               PIC 9(7) VALUE 0.
           05  WS-C-BLOCK               PIC 9(7) VALUE 0.
           05  WS-C-NOCLI               PIC 9(7) VALUE 0.
           05  WS-C-ORPHAN              PIC 9(7) VALUE 0.
           05  WS-T-NET                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-FREE                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-DAY                 PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB7100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT BAL-FILE ACCT-FILE MOVE-FILE
           OPEN I-O CTL-FILE
           OPEN OUTPUT OUT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-BL NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-XC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL, CLIACCT OR XTRCTL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM 1100-NEXT-MOVE
           PERFORM UNTIL WS-BAL-EOF = 'Y'
               READ BAL-FILE NEXT INTO CSH-BALANCE-REC
                   AT END MOVE 'Y' TO WS-BAL-EOF
               END-READ
               IF WS-BAL-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1500-ORPHAN-MOVES
                   PERFORM 2000-DAY-MOVES
                   PERFORM 3000-PREVIOUS
                   PERFORM 4000-ONE-ACCOUNT
               END-IF
           END-PERFORM
           PERFORM 1500-ORPHAN-MOVES
           PERFORM 8200-TRAILER
           MOVE WS-T-NET TO WS-ED-AMT
           DISPLAY 'CSHB7100 TOTALS ACCOUNTS ' WS-C-ACCT
                   ' BREAKS ' WS-C-BREAK
                   ' WITHDRAWAL BLOCKED ' WS-C-BLOCK
                   ' NO CLI ACCOUNT ' WS-C-NOCLI
                   ' ORPHAN MOVEMENTS ' WS-C-ORPHAN
                   ' CASH NET ' WS-ED-AMT
           CLOSE BAL-FILE ACCT-FILE MOVE-FILE CTL-FILE OUT-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> NEXT MOVEMENT OF THE BUSINESS DATE (SORTED BY ACCOUNT)
       1100-NEXT-MOVE.
           PERFORM UNTIL WS-MV-EOF = 'Y'
               READ MOVE-FILE INTO CSH-MOVE-REC
                   AT END MOVE 'Y' TO WS-MV-EOF
               END-READ
               IF WS-MV-EOF = 'Y'
                   EXIT PERFORM
               END-IF
               IF MV-VALUE-DATE = RX-BUS-DATE
                  AND MV-ACCOUNT-NO NOT = SPACES
                   EXIT PERFORM
               END-IF
           END-PERFORM.
      *> MOVEMENTS OF THE DAY ON ACCOUNTS BEFORE THIS BALANCE: NO CASH
      *> BALANCE RECORD
       1500-ORPHAN-MOVES.
           PERFORM UNTIL WS-MV-EOF = 'Y'
               IF WS-BAL-EOF NOT = 'Y'
                  AND MV-ACCOUNT-NO >= CB-ACCOUNT-NO
                   EXIT PERFORM
               END-IF
               ADD 1 TO WS-C-ORPHAN
               MOVE 'CSH-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE MV-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'MV-ACCOUNT-NO' TO ER-FIELD-NAME
               MOVE MV-TYPE TO ER-FIELD-VALUE
               MOVE 'MOVEMENT OF THE DAY ON ACCOUNT WITHOUT A CASH'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 1100-NEXT-MOVE
           END-PERFORM.
       2000-DAY-MOVES.
           INITIALIZE WS-D
           MOVE CB-ACCOUNT-NO TO WS-D-ACCT
           PERFORM UNTIL WS-MV-EOF = 'Y'
                   OR MV-ACCOUNT-NO NOT = CB-ACCOUNT-NO
               ADD 1 TO WS-D-CNT
               EVALUATE MV-TYPE
                   WHEN 'TBUY' ADD MV-AMOUNT TO WS-D-SETTLE
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'TSEL' ADD MV-AMOUNT TO WS-D-SETTLE
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'TCXL' ADD MV-AMOUNT TO WS-D-SETTLE
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'SWPI' ADD MV-AMOUNT TO WS-D-SWEEP
                   WHEN 'SWPR' ADD MV-AMOUNT TO WS-D-SWEEP
                   WHEN 'SWPX' ADD MV-AMOUNT TO WS-D-SWEEP
                   WHEN 'ACHD' ADD MV-AMOUNT TO WS-D-MONEY
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'ACHW' ADD MV-AMOUNT TO WS-D-MONEY
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'ACHR' ADD MV-AMOUNT TO WS-D-MONEY
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'CHKD' ADD MV-AMOUNT TO WS-D-MONEY
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'JNLD' ADD MV-AMOUNT TO WS-D-MONEY
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'JNLC' ADD MV-AMOUNT TO WS-D-MONEY
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'WIRE' ADD MV-AMOUNT TO WS-D-MONEY
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'SINT' ADD MV-AMOUNT TO WS-D-INCOME
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'MINT' ADD MV-AMOUNT TO WS-D-INCOME
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN 'CDIV' ADD MV-AMOUNT TO WS-D-CA
                               ADD MV-AMOUNT TO WS-D-NET
                   WHEN OTHER  ADD MV-AMOUNT TO WS-D-OTHER
               END-EVALUATE
               PERFORM 1100-NEXT-MOVE
           END-PERFORM.
      *> OPENING = CLOSING OF THE LAST EARLIER EXTRACT; A RERUN ON THE
      *> SAME DATE USES THE OPENING STORED BY THE FIRST RUN
       3000-PREVIOUS.
           MOVE 'N' TO WS-CTL-FOUND
           MOVE CB-ACCOUNT-NO TO XCF-KEY
           READ CTL-FILE INTO CSH-XTRCTL-REC
               INVALID KEY CONTINUE
               NOT INVALID KEY MOVE 'Y' TO WS-CTL-FOUND
           END-READ
           MOVE 0 TO WS-OPEN-NET
           IF WS-CTL-FOUND = 'Y'
               IF XC-BUS-DATE < RX-BUS-DATE
                   MOVE XC-CLOSE-NET TO WS-OPEN-NET
               ELSE
                   MOVE XC-OPEN-NET TO WS-OPEN-NET
               END-IF
           END-IF.
       4000-ONE-ACCOUNT.
           INITIALIZE CSH-CASH-EXTRACT
           MOVE 'CX'           TO CX-REC-TYPE
           MOVE CB-ACCOUNT-NO  TO CX-ACCOUNT-NO
           MOVE RX-BUS-DATE    TO CX-BUS-DATE
           MOVE CB-CASH-BAL    TO CX-CASH-BAL
           MOVE CB-SWEEP-BAL   TO CX-SWEEP-BAL
           MOVE CB-MARGIN-DEBIT TO CX-MARGIN-DEBIT
           MOVE CB-SHORT-BAL   TO CX-SHORT-BAL
           MOVE CB-PENDING-CREDIT TO CX-PENDING-CREDIT
           MOVE CB-PENDING-DEBIT  TO CX-PENDING-DEBIT
           MOVE CB-LAST-MOVE-DATE TO CX-LAST-MOVE-DATE
           COMPUTE CX-CASH-NET = CB-CASH-BAL + CB-SWEEP-BAL
                               - CB-MARGIN-DEBIT
           IF CB-CASH-BAL > 0
               MOVE CB-CASH-BAL TO CX-FREE-CR
           END-IF
           ADD CB-SWEEP-BAL TO CX-FREE-CR
           COMPUTE CX-AVAILABLE = CB-SWEEP-BAL - CB-PENDING-DEBIT
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO CX-AVAILABLE
           END-IF
           IF CX-AVAILABLE < 0
               MOVE 0 TO CX-AVAILABLE
           END-IF
           PERFORM 4100-ACCOUNT-INFO
           MOVE WS-D-SETTLE TO CX-DAY-SETTLE
           MOVE WS-D-SWEEP  TO CX-DAY-SWEEP
           MOVE WS-D-MONEY  TO CX-DAY-MONEY
           MOVE WS-D-INCOME TO CX-DAY-INCOME
           MOVE WS-D-CA     TO CX-DAY-CA
           MOVE WS-D-OTHER  TO CX-DAY-OTHER
           MOVE WS-D-NET    TO CX-DAY-NET
           MOVE WS-D-CNT    TO CX-DAY-CNT
           PERFORM 4200-RECON
           MOVE RX-RUN-ID TO CX-RUN-ID
           MOVE CSH-CASH-EXTRACT TO OUT-REC
           MOVE '2' TO OUT-REC(300:1)
           WRITE OUT-REC
           ADD 1 TO WS-WRITE-CNT WS-MV-CNT WS-C-ACCT
           ADD CX-CASH-NET TO WS-MV-HASH WS-T-NET
           ADD CX-FREE-CR  TO WS-T-FREE
           ADD CX-DAY-NET  TO WS-T-DAY.
      *> RULE CSH-BR-030 WITHDRAWAL BLOCK
       4100-ACCOUNT-INFO.
           MOVE 'Y' TO WS-ACCT-OK
           MOVE CB-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY MOVE 'N' TO WS-ACCT-OK
           END-READ
           MOVE 'N' TO CX-WD-BLOCK
           IF WS-ACCT-OK NOT = 'Y'
               MOVE 'Y' TO CX-WD-BLOCK
               IF CB-ACCOUNT-NO(1:2) NOT = 'ER'
                   ADD 1 TO WS-C-NOCLI
                   MOVE 'CSH-BR-003' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'CB-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'CASH BALANCE WITHOUT A CLI ACCOUNT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
               EXIT PARAGRAPH
           END-IF
           MOVE AC-CLIENT-ID TO CX-CLIENT-ID
           MOVE AC-ACCT-TYPE TO CX-ACCT-TYPE
           MOVE AC-STATUS    TO CX-ACCT-STATUS
           IF AC-STATUS NOT = 'OPEN'
               MOVE 'Y' TO CX-WD-BLOCK
           END-IF
           PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > 5
               IF (AC-RST-CODE(WS-R) = 'RST-CIP' OR 'RST-OFAC'
                   OR 'RST-LEGL')
                  AND (AC-RST-EXPIRY(WS-R) = 0
                   OR AC-RST-EXPIRY(WS-R) >= RX-BUS-DATE)
                   MOVE 'Y' TO CX-WD-BLOCK
               END-IF
           END-PERFORM
           IF CX-WD-BLOCK = 'Y'
               ADD 1 TO WS-C-BLOCK
           END-IF.
      *> RULE REC-BR-010 CASH PER ACCOUNT: OPENING + DAY NET = CLOSING
       4200-RECON.
           IF WS-CTL-FOUND NOT = 'Y'
               MOVE 'NEW' TO CX-RECON
               PERFORM 4300-SAVE-CONTROL
               EXIT PARAGRAPH
           END-IF
           MOVE WS-OPEN-NET TO CX-OPEN-NET
           COMPUTE WS-EXPECT = CX-OPEN-NET + CX-DAY-NET
           IF WS-EXPECT = CX-CASH-NET
               MOVE 'OK' TO CX-RECON
           ELSE
               MOVE 'BREAK' TO CX-RECON
               ADD 1 TO WS-C-BREAK
               MOVE WS-EXPECT   TO WS-ED-AMT
               MOVE CX-CASH-NET TO WS-ED-AMT2
               MOVE 'REC-BR-010' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'CX-CASH-NET' TO ER-FIELD-NAME
               MOVE SPACES TO ER-MESSAGE
               STRING 'CASH NET BREAK: OPENING + DAY NET ' WS-ED-AMT
                      ' CLOSING ' WS-ED-AMT2 DELIMITED BY SIZE
                   INTO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           PERFORM 4300-SAVE-CONTROL.
       4300-SAVE-CONTROL.
           IF WS-CTL-FOUND = 'Y' AND XC-BUS-DATE = RX-BUS-DATE
               MOVE CX-CASH-NET TO XC-CLOSE-NET
           ELSE
               MOVE WS-OPEN-NET TO XC-OPEN-NET
               MOVE CX-CASH-NET TO XC-CLOSE-NET
           END-IF
           MOVE CB-ACCOUNT-NO TO XC-ACCOUNT-NO
           MOVE RX-BUS-DATE   TO XC-BUS-DATE
           MOVE RX-RUN-ID     TO XC-RUN-ID
           IF WS-CTL-FOUND = 'Y'
               REWRITE XCF-REC FROM CSH-XTRCTL-REC
           ELSE
               WRITE XCF-REC FROM CSH-XTRCTL-REC
           END-IF
           IF WS-FS-XC NOT = '00'
               MOVE 'U0107' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON XTRCTL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       8100-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'CASHOUT'     TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO OUT-REC
           MOVE WC-FILHDR-REC TO OUT-REC(1:160)
           MOVE '1' TO OUT-REC(300:1)
           WRITE OUT-REC.
       8200-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'CASHOUT'     TO FH-CTL-FILE-ID
           MOVE WS-MV-CNT     TO FH-CTL-COUNT
           MOVE WS-MV-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO OUT-REC
           MOVE WC-FILHDR-REC TO OUT-REC(1:160)
           MOVE '3' TO OUT-REC(300:1)
           WRITE OUT-REC.
       COPY WCPSTD.
