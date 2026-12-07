      *================================================================*
      * PRTB1100 - DAILY VALUATION (POSITIONS AND ACCOUNT VALUE)       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPRTVALU STEP PV020 (21:30 ET, AFTER JREFPRCL, JPOSTDUP /  *
      * JPOSSDRL AND THE CSH EOD CHAIN). DRIVER = CLI ACCOUNT MASTER;  *
      * FOR EVERY ACCOUNT WITH POSITIONS OR A CASH BALANCE:            *
      *  PER POSITION (PRT-BR-001/002/004): PRICE = REF LAST APPROVED  *
      *   PRICE; PENDING REVIEW -> PRIOR APPROVED PRICE KEPT, FLAG     *
      *   PRC-HELD (RC 4); STALE >= 10 DAYS -> FV-REVW (RC 4); NO      *
      *   SECURITY / NO PRICE -> NO-PRICE, VALUED AT ZERO (RC 8).      *
      *   MV = QTY X PRICE X MULT ON TD AND SD QTY; DEBT ADDS ACCRUED  *
      *   INTEREST TO THE BUSINESS DATE (REFU0310 / REFU0300) FOR THE  *
      *   DIRTY VALUE; ALLOCATION USES CLEAN MV. UNREALISED = MV - BAS.*
      *  ACCOUNT (PRT-BR-003): AV = LONG MV + CASH + SWEEP - MARGIN    *
      *   DEBIT - SHORT MV + PENDING TRADE CASH (TRADES ALREADY ON THE *
      *   TD POSITION WHOSE CASH HAS NOT SETTLED: BUY -NET, SELL +NET, *
      *   PRT-BR-004); SD VALUE = SETTLED BASIS WITHOUT IT.            *
      *   FLOWS = TODAY'S EXTERNAL MOVES (ACHD/ACHW/                   *
      *   ACHR/JNLC/JNLD), FEES = AFEE DEBITS, INCOME = CDIV CREDITS.  *
      * OUTPUT: WCx.PRT.VALDLY.KSDS, WCx.PRT.ACCTVAL.KSDS (VALUE PART; *
      *   THE RETURN PART IS FILLED BY PRTB2100 / JPRTPERF).           *
      * RESTART: RE-RUNNABLE - TODAY'S ROWS ARE REWRITTEN.             *
      * IN   : MOVESRT (CSHCMOVE SORTED BY ACCOUNT)                    *
      * READ : ACCOUNT, POSMAST, SECMAST, BONDTERM, CSHBAL, TRDMAST    *
      * I-O  : PRTVALD, PRTAVAL                                        *
      * RULES: PRT-BR-001, PRT-BR-002, PRT-BR-003, PRT-BR-004          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. PRTB1100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE    ASSIGN TO ACCOUNT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT SEC-FILE     ASSIGN TO SECMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT BOND-FILE    ASSIGN TO BONDTERM
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS BTF-KEY FILE STATUS IS WS-FS-BT.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT TRDM-FILE    ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT MOVE-FILE    ASSIGN TO MOVESRT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-MV.
           SELECT VAL-FILE     ASSIGN TO PRTVALD
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS VDF-KEY FILE STATUS IS WS-FS-VD.
           SELECT AVAL-FILE    ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  BOND-FILE.
       01  BTF-REC.
           05  BTF-KEY                  PIC X(12).
           05  FILLER                   PIC X(188).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  TRDM-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  MOVE-FILE RECORDING MODE F.
       01  MVF-REC                      PIC X(150).
       FD  VAL-FILE.
       01  VDF-REC.
           05  VDF-KEY                  PIC X(30).
           05  FILLER                   PIC X(170).
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CLICACCT.
       COPY POSCPOSM.
       COPY REFCSECM.
       COPY REFCBOND.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY PRTCVALD.
       COPY PRTCAVAL.
       COPY REFCDCNT.
       COPY REFCCPLK.
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-PM                     PIC X(2).
       01  WS-FS-SM                     PIC X(2).
       01  WS-FS-BT                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-MV                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-TM-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PT-AMT                    PIC S9(13)V99 COMP-3.
       01  PX                           PIC 9(4) COMP.
       01  WS-PT-CNT                    PIC 9(4) COMP VALUE 0.
       01  WS-PT-TABLE.
           05  WS-PT                    OCCURS 2000 TIMES.
               10  WS-PT-ACCT           PIC X(10).
               10  WS-PT-CASH           PIC S9(13)V99 COMP-3.
       01  WS-FS-VD                     PIC X(2).
       01  WS-FS-AV                     PIC X(2).
       01  WS-AC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PM-EOF                    PIC X(1).
       01  WS-MV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-HAS-BAL                   PIC X(1).
       01  WS-MV-ACCT                   PIC X(10) VALUE LOW-VALUES.
       01  WS-MV-WORK                   PIC S9(15)V9(6) COMP-3.
       01  WS-E-AMT                     PIC -(12)9.99.
       01  WS-E-AMT2                    PIC -(12)9.99.
       01  WS-E-PRC                     PIC -(8)9.999999.
       01  WS-CNT.
           05  WS-ACCTS                 PIC 9(7) VALUE 0.
           05  WS-POSNS                 PIC 9(7) VALUE 0.
           05  WS-HELD                  PIC 9(7) VALUE 0.
           05  WS-FVREV                 PIC 9(7) VALUE 0.
           05  WS-NOPRC                 PIC 9(7) VALUE 0.
           05  WS-FLOWS                 PIC 9(7) VALUE 0.
       01  WS-AUM                       PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'PRTB1100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACCT-FILE POS-FILE SEC-FILE BOND-FILE BAL-FILE
                      MOVE-FILE TRDM-FILE
           OPEN I-O VAL-FILE AVAL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00' OR WS-FS-PM NOT = '00'
              OR WS-FS-SM NOT = '00' OR WS-FS-CB NOT = '00'
              OR WS-FS-VD NOT = '00' OR WS-FS-AV NOT = '00'
              OR WS-FS-MV NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PRTB1100 FILES' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 0500-LOAD-PENDING
           PERFORM 8100-READ-MOVE
           PERFORM UNTIL WS-AC-EOF = 'Y'
               READ ACCT-FILE INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-AC-EOF
               END-READ
               IF WS-AC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE-ACCOUNT
               END-IF
           END-PERFORM
           MOVE WS-AUM TO WS-E-AMT
           DISPLAY 'PRTB1100 ACCOUNTS VALUED ' WS-ACCTS ' POSITIONS '
                   WS-POSNS ' AUM ' WS-E-AMT
           DISPLAY 'PRTB1100 PRICE HELD ' WS-HELD ' FV REVIEW '
                   WS-FVREV ' NO PRICE ' WS-NOPRC ' FLOW MOVES '
                   WS-FLOWS
           MOVE WS-ACCTS TO WS-CTL-COUNT
           MOVE WS-AUM TO WS-CTL-AMOUNT
           CLOSE ACCT-FILE POS-FILE SEC-FILE BOND-FILE BAL-FILE
                 MOVE-FILE VAL-FILE AVAL-FILE REJECT-FILE AUDHIST-FILE
                 TRDM-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
      *> RULE PRT-BR-004 TD BASIS: CASH OF TRADES NOT YET SETTLED
       0500-LOAD-PENDING.
           PERFORM UNTIL WS-TM-EOF = 'Y'
               READ TRDM-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-TM-EOF
               END-READ
               IF WS-TM-EOF NOT = 'Y'
                  AND (TR-CASH-MOVE-ID = SPACES
                       OR TR-CASH-MOVE-ID = LOW-VALUES)
                  AND TR-REVERSAL-IND NOT = 'C'
                  AND TR-CURR-STATUS NOT = 'CX'
                  AND TR-TRADE-DATE NOT > RX-BUS-DATE
                  AND TR-FILLED-QTY > 0
                  AND (TR-LOT-ACTION = 'O' OR TR-LOT-ACTION = 'R')
                   IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
                       COMPUTE WS-PT-AMT = 0 - TR-NET-AMOUNT
                   ELSE
                       MOVE TR-NET-AMOUNT TO WS-PT-AMT
                   END-IF
                   PERFORM 0510-ADD-PENDING
               END-IF
           END-PERFORM.
       0510-ADD-PENDING.
           PERFORM VARYING PX FROM 1 BY 1
                   UNTIL PX > WS-PT-CNT
                      OR WS-PT-ACCT(PX) = TR-ACCOUNT-NO
               CONTINUE
           END-PERFORM
           IF PX > WS-PT-CNT
               IF WS-PT-CNT >= 2000
                   MOVE 'U0110' TO RX-ABEND-CODE
                   MOVE 'PENDING TRADE TABLE FULL (2000 ACCOUNTS)'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               ADD 1 TO WS-PT-CNT
               MOVE TR-ACCOUNT-NO TO WS-PT-ACCT(WS-PT-CNT)
               MOVE 0 TO WS-PT-CASH(WS-PT-CNT)
               MOVE WS-PT-CNT TO PX
           END-IF
           ADD WS-PT-AMT TO WS-PT-CASH(PX).
       1000-ONE-ACCOUNT.
           INITIALIZE PRT-ACCTVAL-REC
           MOVE AC-ACCOUNT-NO TO AV-ACCOUNT-NO
           MOVE RX-BUS-DATE   TO AV-VAL-DATE
           MOVE AC-ACCT-TYPE  TO AV-ACCT-TYPE
           MOVE 'N' TO WS-HAS-BAL
           MOVE AC-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-CB = '00'
               MOVE 'Y' TO WS-HAS-BAL
               MOVE CB-CASH-BAL     TO AV-CASH
               MOVE CB-SWEEP-BAL    TO AV-SWEEP
               MOVE CB-MARGIN-DEBIT TO AV-MARGIN-DEBIT
               COMPUTE AV-PENDING-FLOW = CB-PENDING-CREDIT
                                       - CB-PENDING-DEBIT
           END-IF
           PERFORM VARYING PX FROM 1 BY 1 UNTIL PX > WS-PT-CNT
               IF WS-PT-ACCT(PX) = AC-ACCOUNT-NO
                   MOVE WS-PT-CASH(PX) TO AV-PENDING-TRADE
               END-IF
           END-PERFORM
           PERFORM 3000-POSITIONS
           PERFORM 4000-FLOWS
           IF AV-POS-CNT = 0 AND WS-HAS-BAL = 'N'
               EXIT PARAGRAPH
           END-IF
      *> RULE PRT-BR-003 ACCOUNT VALUE
           COMPUTE AV-ACCT-VALUE = AV-MV-TD + AV-CASH + AV-SWEEP
                                 - AV-MARGIN-DEBIT - AV-SHORT-MV
                                 + AV-PENDING-TRADE
           COMPUTE AV-ACCT-VALUE-SD = AV-MV-SD + AV-CASH + AV-SWEEP
                                 - AV-MARGIN-DEBIT - AV-SHORT-MV
           MOVE RX-RUN-ID TO AV-VALUE-RUN-ID
           MOVE AV-KEY TO AVF-KEY
           READ AVAL-FILE
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-AV = '00'
      *        RERUN: KEEP THE RETURN PART, REPLACE THE VALUE PART
               MOVE AVF-REC(190:111) TO PRT-ACCTVAL-REC(190:111)
               MOVE PRT-ACCTVAL-REC TO AVF-REC
               REWRITE AVF-REC
           ELSE
               MOVE PRT-ACCTVAL-REC TO AVF-REC
               WRITE AVF-REC
           END-IF
           IF WS-FS-AV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON PRTAVAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-ACCTS WS-WRITE-CNT
           ADD AV-ACCT-VALUE TO WS-AUM
           MOVE AV-ACCT-VALUE TO WS-E-AMT
           MOVE AV-MV-TD TO WS-E-AMT2
           DISPLAY 'PRTB1100 ' AV-ACCOUNT-NO ' POSITIONS ' AV-POS-CNT
                   ' MV ' WS-E-AMT2 ' VALUE ' WS-E-AMT.
      *----------------------------------------------------------------*
       3000-POSITIONS.
           MOVE 'N' TO WS-PM-EOF
           MOVE SPACES TO PMF-KEY
           MOVE AC-ACCOUNT-NO TO PMF-KEY(1:10)
           START POS-FILE KEY IS NOT LESS THAN PMF-KEY
               INVALID KEY MOVE 'Y' TO WS-PM-EOF
           END-START
           PERFORM UNTIL WS-PM-EOF = 'Y'
               READ POS-FILE NEXT INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-PM-EOF
               END-READ
               IF WS-PM-EOF NOT = 'Y'
                   IF PM-ACCOUNT-NO NOT = AC-ACCOUNT-NO
                       MOVE 'Y' TO WS-PM-EOF
                   ELSE
                       IF PM-TD-QTY NOT = 0 OR PM-SD-QTY NOT = 0
                          OR PM-SHORT-QTY NOT = 0
                           PERFORM 3100-ONE-POSITION
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE PRT-BR-001 MV = QTY X PRICE X PRICE MULTIPLIER
       3100-ONE-POSITION.
           INITIALIZE PRT-VALDLY-REC
           MOVE PM-ACCOUNT-NO  TO VD-ACCOUNT-NO
           MOVE RX-BUS-DATE    TO VD-VAL-DATE
           MOVE PM-SECURITY-ID TO VD-SECURITY-ID
           MOVE PM-TD-QTY      TO VD-TD-QTY
           MOVE PM-SD-QTY      TO VD-SD-QTY
           MOVE PM-SHORT-QTY   TO VD-SHORT-QTY
           MOVE PM-TOTAL-BASIS TO VD-BASIS
           MOVE PM-SECURITY-ID TO SMF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-SM NOT = '00'
               MOVE 'NO-PRICE' TO VD-PRICE-FLAG
               MOVE 'EQ' TO VD-BUCKET
               PERFORM 3900-NO-PRICE
           ELSE
               MOVE SM-ASSET-CLASS TO VD-ASSET-CLASS
               IF SM-IS-DEBT
                   MOVE 'FI' TO VD-BUCKET
               ELSE
                   MOVE 'EQ' TO VD-BUCKET
               END-IF
               MOVE SM-LAST-PRICE  TO VD-PRICE
               MOVE SM-PRICE-DATE  TO VD-PRICE-DATE
               MOVE SM-PRICE-MULT  TO VD-PRICE-MULT
               MOVE SM-STALE-DAYS  TO VD-STALE-DAYS
               PERFORM 3200-PRICE-FLAG
               IF NOT VD-NO-PRICE
                   COMPUTE VD-MV-TD ROUNDED =
                       PM-TD-QTY * SM-LAST-PRICE * SM-PRICE-MULT
                   COMPUTE VD-MV-SD ROUNDED =
                       PM-SD-QTY * SM-LAST-PRICE * SM-PRICE-MULT
                   COMPUTE VD-SHORT-MV ROUNDED =
                       PM-SHORT-QTY * SM-LAST-PRICE * SM-PRICE-MULT
                   IF SM-IS-DEBT AND PM-TD-QTY NOT = 0
                       PERFORM 3300-ACCRUED
                   END-IF
               END-IF
           END-IF
           COMPUTE VD-MV-DIRTY = VD-MV-TD + VD-AI
           COMPUTE VD-UNREAL = VD-MV-TD - VD-BASIS
           MOVE RX-RUN-ID TO VD-RUN-ID
           MOVE VD-KEY TO VDF-KEY
           READ VAL-FILE
               INVALID KEY CONTINUE
           END-READ
           MOVE PRT-VALDLY-REC TO VDF-REC
           IF WS-FS-VD = '00'
               REWRITE VDF-REC
           ELSE
               WRITE VDF-REC
           END-IF
           IF WS-FS-VD NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON PRTVALD' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO AV-POS-CNT WS-POSNS
           IF NOT VD-PRICE-OK
               ADD 1 TO AV-FLAG-CNT
           END-IF
           ADD VD-MV-TD    TO AV-MV-TD
           ADD VD-MV-SD    TO AV-MV-SD
           ADD VD-SHORT-MV TO AV-SHORT-MV
           ADD VD-AI       TO AV-AI
           ADD VD-UNREAL   TO AV-UNREAL
           IF VD-BKT-FIXED
               ADD VD-MV-TD TO AV-FI-MV
           ELSE
               ADD VD-MV-TD TO AV-EQ-MV
           END-IF
           MOVE VD-MV-TD TO WS-E-AMT
           MOVE VD-PRICE TO WS-E-PRC
           DISPLAY 'PRTB1100 ' VD-ACCOUNT-NO ' ' VD-SECURITY-ID ' @ '
                   WS-E-PRC ' MV ' WS-E-AMT ' ' VD-PRICE-FLAG.
      *> RULE PRT-BR-002 PRICE HIERARCHY / HELD / FAIR-VALUE REVIEW
       3200-PRICE-FLAG.
           EVALUATE TRUE
               WHEN SM-LAST-PRICE NOT > 0
                   MOVE 'NO-PRICE' TO VD-PRICE-FLAG
                   PERFORM 3900-NO-PRICE
               WHEN SM-PRICE-STATUS = 'PR'
                   MOVE 'PRC-HELD' TO VD-PRICE-FLAG
                   ADD 1 TO WS-HELD
                   MOVE 'PRT-BR-002' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   PERFORM 3800-REJ-KEY
                   MOVE 'SM-PRICE-STATUS' TO ER-FIELD-NAME
                   MOVE SM-PRICE-STATUS TO ER-FIELD-VALUE
                   MOVE 'PRICE PENDING REVIEW - PRIOR PRICE HELD'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               WHEN SM-PRICE-STATUS = 'FV' OR SM-STALE-DAYS >= 10
                   MOVE 'FV-REVW ' TO VD-PRICE-FLAG
                   ADD 1 TO WS-FVREV
                   MOVE 'PRT-BR-002' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   PERFORM 3800-REJ-KEY
                   MOVE 'SM-STALE-DAYS' TO ER-FIELD-NAME
                   MOVE SM-STALE-DAYS TO ER-FIELD-VALUE
                   MOVE 'PRICE STALE 10+ DAYS - FAIR VALUE REVIEW'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
           END-EVALUATE.
      *> RULE PRT-BR-001 DEBT: DIRTY VALUE = CLEAN MV + AI TO BUS DATE
       3300-ACCRUED.
           MOVE PM-SECURITY-ID TO BTF-KEY
           READ BOND-FILE INTO REF-BONDTERM-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-BT NOT = '00'
               MOVE 'PRT-BR-001' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               PERFORM 3800-REJ-KEY
               MOVE 'BT-SECURITY-ID' TO ER-FIELD-NAME
               MOVE PM-SECURITY-ID TO ER-FIELD-VALUE
               MOVE 'BOND TERMS MISSING - VALUED CLEAN, NO AI'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           IF BT-FLAT-FLAG = 'Y'
               EXIT PARAGRAPH
           END-IF
           INITIALIZE REF-COUPON-PARMS
           MOVE BT-MATURITY-DATE TO CP-MATURITY-DATE
           MOVE BT-COUPON-FREQ   TO CP-COUPON-FREQ
           MOVE BT-EOM-FLAG      TO CP-EOM-FLAG
           MOVE RX-BUS-DATE      TO CP-AS-OF-DATE
           CALL 'REFU0310' USING REF-COUPON-PARMS
           INITIALIZE REF-DAYCOUNT-PARMS
           MOVE BT-DAY-COUNT     TO DC-CONVENTION
           MOVE BT-EOM-FLAG      TO DC-EOM-FLAG
           MOVE BT-FLAT-FLAG     TO DC-FLAT-FLAG
           MOVE CP-PREV-COUPON   TO DC-START-DATE
           MOVE RX-BUS-DATE      TO DC-END-DATE
           MOVE CP-NEXT-COUPON   TO DC-PERIOD-END-DATE
           MOVE PM-TD-QTY        TO DC-FACE
           MOVE BT-COUPON-RATE   TO DC-COUPON-RATE
           MOVE BT-COUPON-FREQ   TO DC-COUPON-FREQ
           CALL 'REFU0300' USING REF-DAYCOUNT-PARMS
           MOVE DC-ACCRUED TO VD-AI.
       3800-REJ-KEY.
           MOVE SPACES TO ER-RECORD-KEY
           STRING PM-ACCOUNT-NO ' ' PM-SECURITY-ID
               DELIMITED BY SIZE INTO ER-RECORD-KEY.
       3900-NO-PRICE.
           ADD 1 TO WS-NOPRC
           MOVE 'PRT-BR-002' TO ER-RULE-ID
           MOVE 8 TO ER-SEVERITY
           PERFORM 3800-REJ-KEY
           MOVE 'SM-LAST-PRICE' TO ER-FIELD-NAME
           MOVE PM-SECURITY-ID TO ER-FIELD-VALUE
           MOVE 'NO USABLE PRICE - POSITION VALUED AT ZERO'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
      *----------------------------------------------------------------*
      *  TODAY'S CASH MOVES OF THE ACCOUNT (MOVESRT IS IN ACCOUNT ORDER)
       4000-FLOWS.
           PERFORM UNTIL WS-MV-EOF = 'Y'
                      OR WS-MV-ACCT > AC-ACCOUNT-NO
               IF WS-MV-ACCT = AC-ACCOUNT-NO
                  AND MV-VALUE-DATE = RX-BUS-DATE
                  AND MV-STATUS = 'PO'
                   PERFORM 4100-CLASSIFY
               END-IF
               PERFORM 8100-READ-MOVE
           END-PERFORM.
      *> RULE PRT-BR-010 EXTERNAL FLOWS; PRT-BR-016 FEES NOT FLOWS
       4100-CLASSIFY.
           EVALUATE MV-TYPE
               WHEN 'ACHD' WHEN 'ACHW' WHEN 'ACHR'
               WHEN 'JNLC' WHEN 'JNLD'
                   ADD 1 TO WS-FLOWS
                   IF MV-AMOUNT > 0
                       ADD MV-AMOUNT TO AV-FLOW-IN
                   ELSE
                       ADD MV-AMOUNT TO AV-FLOW-OUT
                   END-IF
               WHEN 'AFEE'
                   ADD MV-AMOUNT TO AV-FEES
               WHEN 'CDIV'
                   ADD MV-AMOUNT TO AV-INCOME
               WHEN OTHER
                   CONTINUE
           END-EVALUATE.
       8100-READ-MOVE.
           READ MOVE-FILE INTO CSH-MOVE-REC
               AT END
                   MOVE 'Y' TO WS-MV-EOF
                   MOVE HIGH-VALUES TO WS-MV-ACCT
           END-READ
           IF WS-MV-EOF NOT = 'Y'
               MOVE MV-ACCOUNT-NO TO WS-MV-ACCT
           END-IF.
       COPY WCPSTD.
