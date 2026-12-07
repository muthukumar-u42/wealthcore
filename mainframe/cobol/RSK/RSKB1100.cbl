      *================================================================*
      * RSKB1100 - DAILY MARGIN REQUIREMENT, EQUITY AND EXCESS         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRSKMRGN STEP RM010 (21:40 ET, AFTER JPRTVALU). FOR EVERY  *
      * MARGIN (MG) ACCOUNT ON THE CLI ACCOUNT MASTER:                 *
      *  TODAY'S PRT ACCOUNT VALUE (TRADE-DATE BASIS) GIVES MV LONG,   *
      *   MV SHORT, CASH NET OF THE MARGIN DEBIT, PENDING TRADE CASH   *
      *   AND THE EQUITY (RSK-BR-004). NO ROW -> NOVL, RC 8.           *
      *  EVERY VALUED POSITION OF THE DAY (PRT VALDLY) GETS ITS        *
      *   PERCENTS FROM RSKU1110 (SECMAST + RSK SECREQ OVERRIDE, SHARE *
      *   OF THE LONG MV FOR CONCENTRATION): REG T = INIT% X MV, FINRA *
      *   = MAINT% X MV, HOUSE = MAX(FINRA, HOUSE)% X MV; A SHORT IS   *
      *   MAX(PER-SHARE MINIMUM X QTY, % X MV). ROW TO RSK POSREQ.     *
      *  EXCESS = EQUITY - HOUSE REQUIREMENT. EXCESS < 0: EQUITY BELOW *
      *   25% OF MV LONG -> LIQD (LIQUIDATION ALLOWED), ELSE CALL      *
      *   (BOTH RC 4: DECISIONS, NOT FAILURES); DEFICIENCY AND THE     *
      *   SECURITIES TO SELL = DEFICIENCY / EFFECTIVE HOUSE RATE       *
      *   (RSK-BR-021). DEBIT WITH NO POSITIONS                        *
      *   -> UNSC (RC 4).                                              *
      * OUTPUT: WCx.RSK.ACCTMGN.KSDS, WCx.RSK.POSREQ.KSDS.             *
      * RESTART: RE-RUNNABLE (TODAY'S ROWS REWRITTEN).                 *
      * READ : ACCOUNT, PRTAVAL, PRTVALD, SECMAST, RSKSREQ             *
      * I-O  : RSKPREQ, RSKAMGN                                        *
      * RULES: RSK-BR-001..004, RSK-BR-021, RSK-BR-040                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RSKB1100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE    ASSIGN TO ACCOUNT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT AVAL-FILE    ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT VAL-FILE     ASSIGN TO PRTVALD
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS VDF-KEY FILE STATUS IS WS-FS-VD.
           SELECT SEC-FILE     ASSIGN TO SECMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT SQ-FILE      ASSIGN TO RSKSREQ
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SQF-KEY FILE STATUS IS WS-FS-SQ.
           SELECT PQ-FILE      ASSIGN TO RSKPREQ
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PQF-KEY FILE STATUS IS WS-FS-PQ.
           SELECT MG-FILE      ASSIGN TO RSKAMGN
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS MGF-KEY FILE STATUS IS WS-FS-MG.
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
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  VAL-FILE.
       01  VDF-REC.
           05  VDF-KEY                  PIC X(30).
           05  FILLER                   PIC X(170).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  SQ-FILE.
       01  SQF-REC.
           05  SQF-KEY                  PIC X(12).
           05  FILLER                   PIC X(88).
       FD  PQ-FILE.
       01  PQF-REC.
           05  PQF-KEY                  PIC X(31).
           05  FILLER                   PIC X(169).
       FD  MG-FILE.
       01  MGF-REC.
           05  MGF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CLICACCT.
       COPY PRTCAVAL.
       COPY PRTCVALD.
       COPY REFCSECM.
       COPY RSKCSREQ.
       COPY RSKCPREQ.
       COPY RSKCAMGN.
       COPY RSKCU110.
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-AV                     PIC X(2).
       01  WS-FS-VD                     PIC X(2).
       01  WS-FS-SM                     PIC X(2).
       01  WS-FS-SQ                     PIC X(2).
       01  WS-FS-PQ                     PIC X(2).
       01  WS-FS-MG                     PIC X(2).
       01  WS-AC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-VD-EOF                    PIC X(1).
       01  WS-SIDE                      PIC X(1).
       01  WS-PCT-REQ                   PIC S9(13)V99 COMP-3.
       01  WS-PS-REQ                    PIC S9(13)V99 COMP-3.
       01  WS-E-AMT                     PIC -(12)9.99.
       01  WS-E-AMT2                    PIC -(12)9.99.
       01  WS-CNT.
           05  WS-MARGIN                PIC 9(7) VALUE 0.
           05  WS-OK                    PIC 9(7) VALUE 0.
           05  WS-CALLS                 PIC 9(7) VALUE 0.
           05  WS-LIQD                  PIC 9(7) VALUE 0.
           05  WS-UNSC                  PIC 9(7) VALUE 0.
           05  WS-NOVL                  PIC 9(7) VALUE 0.
           05  WS-POSNS                 PIC 9(7) VALUE 0.
       01  WS-TOT-DEFIC                 PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RSKB1100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACCT-FILE AVAL-FILE VAL-FILE SEC-FILE SQ-FILE
           OPEN I-O PQ-FILE MG-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00' OR WS-FS-AV NOT = '00'
              OR WS-FS-VD NOT = '00' OR WS-FS-SM NOT = '00'
              OR WS-FS-SQ NOT = '00' OR WS-FS-PQ NOT = '00'
              OR WS-FS-MG NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RSKB1100 FILES' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL WS-AC-EOF = 'Y'
               READ ACCT-FILE INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-AC-EOF
               END-READ
               IF WS-AC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AC-MARGIN
                       PERFORM 1000-ONE-ACCOUNT
                   END-IF
               END-IF
           END-PERFORM
           MOVE WS-TOT-DEFIC TO WS-E-AMT
           DISPLAY 'RSKB1100 MARGIN ACCOUNTS ' WS-MARGIN ' OK ' WS-OK
                   ' CALL ' WS-CALLS ' LIQD ' WS-LIQD ' UNSC '
                   WS-UNSC ' NOVL ' WS-NOVL ' POSITIONS ' WS-POSNS
                   ' DEFICIENCY ' WS-E-AMT
           MOVE WS-MARGIN TO WS-CTL-COUNT
           MOVE WS-TOT-DEFIC TO WS-CTL-AMOUNT
           CLOSE ACCT-FILE AVAL-FILE VAL-FILE SEC-FILE SQ-FILE
                 PQ-FILE MG-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-ONE-ACCOUNT.
           ADD 1 TO WS-MARGIN
           INITIALIZE RSK-ACCTMGN-REC
           MOVE AC-ACCOUNT-NO TO MG-ACCOUNT-NO
           MOVE RX-BUS-DATE   TO MG-DATE
           MOVE AC-ACCT-TYPE  TO MG-ACCT-TYPE
           MOVE AC-ACCOUNT-NO TO AVF-KEY(1:10)
           MOVE RX-BUS-DATE   TO AVF-KEY(11:8)
           READ AVAL-FILE INTO PRT-ACCTVAL-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-AV NOT = '00'
               MOVE 'NOVL' TO MG-STATUS
               ADD 1 TO WS-NOVL
               MOVE 'RSK-BR-004' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AV-VAL-DATE' TO ER-FIELD-NAME
               MOVE RX-BUS-DATE TO ER-FIELD-VALUE
               MOVE 'NO VALUATION TODAY - MARGIN NOT CALCULATED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 5000-SAVE
               EXIT PARAGRAPH
           END-IF
      *> RULE RSK-BR-004 EQUITY = MV LONG + CREDITS - DEBIT - MV SHORT
           MOVE AV-MV-TD        TO MG-MV-LONG
           MOVE AV-SHORT-MV     TO MG-MV-SHORT
           COMPUTE MG-CASH-NET = AV-CASH + AV-SWEEP - AV-MARGIN-DEBIT
           MOVE AV-PENDING-TRADE TO MG-PENDING-TRADE
           MOVE AV-ACCT-VALUE   TO MG-EQUITY
           PERFORM 2000-POSITIONS
           PERFORM 3000-DECIDE
           PERFORM 5000-SAVE.
      *----------------------------------------------------------------*
       2000-POSITIONS.
           MOVE 'N' TO WS-VD-EOF
           MOVE LOW-VALUES TO VDF-KEY
           MOVE AC-ACCOUNT-NO TO VDF-KEY(1:10)
           MOVE RX-BUS-DATE   TO VDF-KEY(11:8)
           START VAL-FILE KEY IS NOT LESS THAN VDF-KEY
               INVALID KEY MOVE 'Y' TO WS-VD-EOF
           END-START
           PERFORM UNTIL WS-VD-EOF = 'Y'
               READ VAL-FILE NEXT INTO PRT-VALDLY-REC
                   AT END MOVE 'Y' TO WS-VD-EOF
               END-READ
               IF WS-VD-EOF NOT = 'Y'
                   IF VD-ACCOUNT-NO NOT = AC-ACCOUNT-NO
                      OR VD-VAL-DATE NOT = RX-BUS-DATE
                       MOVE 'Y' TO WS-VD-EOF
                   ELSE
                       PERFORM 2050-SECURITY
                       IF VD-TD-QTY > 0
                           MOVE 'L' TO WS-SIDE
                           PERFORM 2100-REQUIREMENT
                       END-IF
                       IF VD-SHORT-QTY > 0
                           MOVE 'S' TO WS-SIDE
                           PERFORM 2100-REQUIREMENT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       2050-SECURITY.
           INITIALIZE RSK-U1110-AREA
           MOVE VD-SECURITY-ID TO SMF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-SM = '00'
               MOVE SM-ASSET-CLASS  TO RU-ASSET-CLASS
               MOVE SM-SUB-TYPE     TO RU-SUB-TYPE
               MOVE SM-MARGINABLE   TO RU-MARGINABLE
               MOVE SM-STATUS       TO RU-SEC-STATUS
               MOVE SM-RISK-CLASS   TO RU-RISK-CLASS
           ELSE
      *> RULE RSK-BR-001 UNKNOWN SECURITY HAS NO LOAN VALUE
               MOVE VD-ASSET-CLASS  TO RU-ASSET-CLASS
               MOVE 'N'             TO RU-MARGINABLE
               MOVE 'RSK-BR-001' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               PERFORM 2900-POS-KEY
               MOVE 'VD-SECURITY-ID' TO ER-FIELD-NAME
               MOVE VD-SECURITY-ID TO ER-FIELD-VALUE
               MOVE 'SECURITY NOT ON SECMAST - 100% REQUIREMENT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           MOVE VD-PRICE TO RU-PRICE
           MOVE 'N' TO RU-SQ-FOUND
           MOVE VD-SECURITY-ID TO SQF-KEY
           READ SQ-FILE INTO RSK-SECREQ-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-SQ = '00' AND SQ-ACTIVE
              AND SQ-EFF-DATE NOT > RX-BUS-DATE
               MOVE 'Y'           TO RU-SQ-FOUND
               MOVE SQ-INIT-PCT   TO RU-SQ-INIT-PCT
               MOVE SQ-MAINT-PCT  TO RU-SQ-MAINT-PCT
               MOVE SQ-HOUSE-PCT  TO RU-SQ-HOUSE-PCT
               MOVE SQ-LEVERAGE   TO RU-SQ-LEVERAGE
               MOVE SQ-REASON     TO RU-SQ-REASON
           END-IF.
      *> RULE RSK-BR-001 / 002 / 003 POSITION REQUIREMENT
       2100-REQUIREMENT.
           MOVE WS-SIDE TO RU-SIDE
           MOVE 0 TO RU-CONC-PCT
           IF WS-SIDE = 'L' AND MG-MV-LONG > 0
               COMPUTE RU-CONC-PCT ROUNDED =
                   VD-MV-TD * 100 / MG-MV-LONG
           END-IF
           CALL 'RSKU1110' USING RSK-U1110-AREA
           INITIALIZE RSK-POSREQ-REC
           MOVE AC-ACCOUNT-NO   TO PQ-ACCOUNT-NO
           MOVE RX-BUS-DATE     TO PQ-DATE
           MOVE VD-SECURITY-ID  TO PQ-SECURITY-ID
           MOVE WS-SIDE         TO PQ-SIDE
           MOVE RU-ASSET-CLASS  TO PQ-ASSET-CLASS
           MOVE RU-SUB-TYPE     TO PQ-SUB-TYPE
           MOVE VD-PRICE        TO PQ-PRICE
           MOVE RU-CONC-PCT     TO PQ-CONC-PCT
           MOVE RU-INIT-PCT     TO PQ-INIT-PCT
           MOVE RU-MAINT-PCT    TO PQ-MAINT-PCT
           MOVE RU-HOUSE-PCT    TO PQ-HOUSE-PCT
           MOVE RU-APPLIED-PCT  TO PQ-APPLIED-PCT
           MOVE RU-REASON       TO PQ-REASON
           IF WS-SIDE = 'L'
               MOVE VD-TD-QTY TO PQ-QTY
               MOVE VD-MV-TD  TO PQ-MV
               COMPUTE PQ-REGT-REQ ROUNDED =
                   PQ-MV * RU-INIT-PCT / 100
               COMPUTE PQ-MAINT-REQ ROUNDED =
                   PQ-MV * RU-MAINT-PCT / 100
               COMPUTE PQ-HOUSE-REQ ROUNDED =
                   PQ-MV * RU-APPLIED-PCT / 100
           ELSE
               MOVE VD-SHORT-QTY TO PQ-QTY
               MOVE VD-SHORT-MV  TO PQ-MV
               COMPUTE PQ-REGT-REQ ROUNDED =
                   PQ-MV * RU-INIT-PCT / 100
               COMPUTE WS-PCT-REQ ROUNDED =
                   PQ-MV * RU-APPLIED-PCT / 100
               COMPUTE WS-PS-REQ ROUNDED = PQ-QTY * RU-PER-SHARE
               IF WS-PS-REQ > WS-PCT-REQ
                   MOVE WS-PS-REQ TO WS-PCT-REQ
               END-IF
               MOVE WS-PCT-REQ TO PQ-MAINT-REQ PQ-HOUSE-REQ
           END-IF
           ADD PQ-REGT-REQ  TO MG-REGT-REQ
           ADD PQ-MAINT-REQ TO MG-MAINT-REQ
           ADD PQ-HOUSE-REQ TO MG-HOUSE-REQ
           ADD 1 TO MG-POS-CNT WS-POSNS
           MOVE RX-RUN-ID TO PQ-RUN-ID
           MOVE PQ-KEY TO PQF-KEY
           READ PQ-FILE
               INVALID KEY CONTINUE
           END-READ
           MOVE RSK-POSREQ-REC TO PQF-REC
           IF WS-FS-PQ = '00'
               REWRITE PQF-REC
           ELSE
               WRITE PQF-REC
           END-IF
           IF WS-FS-PQ NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON RSKPREQ' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE PQ-HOUSE-REQ TO WS-E-AMT
           DISPLAY 'RSKB1100 ' PQ-ACCOUNT-NO ' ' PQ-SECURITY-ID ' '
                   PQ-SIDE ' HOUSE ' WS-E-AMT ' ' PQ-REASON.
       2900-POS-KEY.
           MOVE SPACES TO ER-RECORD-KEY
           STRING AC-ACCOUNT-NO ' ' VD-SECURITY-ID
                  DELIMITED BY SIZE INTO ER-RECORD-KEY.
      *> RULE RSK-BR-021 MAINTENANCE DEFICIENCY, LIQUIDATION THRESHOLD
       3000-DECIDE.
           COMPUTE MG-EXCESS = MG-EQUITY - MG-HOUSE-REQ
           COMPUTE MG-FINRA-MIN ROUNDED = MG-MV-LONG * 25 / 100
           IF MG-MV-LONG > 0
               COMPUTE MG-EQUITY-PCT ROUNDED =
                   MG-EQUITY * 100 / MG-MV-LONG
               COMPUTE MG-HOUSE-RATE ROUNDED =
                   MG-HOUSE-REQ / MG-MV-LONG
           END-IF
           MOVE 'RSK-BR-021' TO ER-RULE-ID
           MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
           MOVE 'MG-EXCESS' TO ER-FIELD-NAME
           MOVE MG-EXCESS TO WS-E-AMT
           MOVE WS-E-AMT TO ER-FIELD-VALUE
           EVALUATE TRUE
               WHEN MG-MV-LONG = 0 AND MG-MV-SHORT = 0
                   IF MG-EQUITY < 0
                       MOVE 'UNSC' TO MG-STATUS
                       ADD 1 TO WS-UNSC
                       COMPUTE MG-DEFICIENCY = 0 - MG-EQUITY
                       MOVE 'RSK-BR-004' TO ER-RULE-ID
                       MOVE 4 TO ER-SEVERITY
                       MOVE 'DEBIT BALANCE WITH NO COLLATERAL'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
                   ELSE
                       MOVE 'OK  ' TO MG-STATUS
                       ADD 1 TO WS-OK
                   END-IF
               WHEN MG-EXCESS NOT < 0
                   MOVE 'OK  ' TO MG-STATUS
                   ADD 1 TO WS-OK
               WHEN MG-EQUITY < MG-FINRA-MIN
                   MOVE 'LIQD' TO MG-STATUS
                   ADD 1 TO WS-LIQD
                   PERFORM 3100-DEFICIENCY
                   MOVE 4 TO ER-SEVERITY
                   MOVE 'EQUITY BELOW 25% OF MV - LIQUIDATION ALLOWED'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               WHEN OTHER
                   MOVE 'CALL' TO MG-STATUS
                   ADD 1 TO WS-CALLS
                   PERFORM 3100-DEFICIENCY
                   MOVE 4 TO ER-SEVERITY
                   MOVE 'MAINTENANCE DEFICIENCY - HOUSE CALL REQUIRED'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
           END-EVALUATE
           ADD MG-DEFICIENCY TO WS-TOT-DEFIC.
       3100-DEFICIENCY.
           COMPUTE MG-DEFICIENCY = 0 - MG-EXCESS
           IF MG-HOUSE-RATE > 0
               COMPUTE MG-SELL-AMT ROUNDED =
                   MG-DEFICIENCY * MG-MV-LONG / MG-HOUSE-REQ
           END-IF.
       5000-SAVE.
           MOVE RX-RUN-ID TO MG-RUN-ID
           MOVE MG-KEY TO MGF-KEY
           READ MG-FILE
               INVALID KEY CONTINUE
           END-READ
           MOVE RSK-ACCTMGN-REC TO MGF-REC
           IF WS-FS-MG = '00'
               REWRITE MGF-REC
           ELSE
               WRITE MGF-REC
           END-IF
           IF WS-FS-MG NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON RSKAMGN' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT
           MOVE MG-EQUITY TO WS-E-AMT
           MOVE MG-EXCESS TO WS-E-AMT2
           DISPLAY 'RSKB1100 ' MG-ACCOUNT-NO ' EQUITY ' WS-E-AMT
                   ' EXCESS ' WS-E-AMT2 ' ' MG-STATUS.
       COPY WCPSTD.
