      *================================================================*
      * ORDB1000 - ORDER CAPTURE AND PRE-TRADE VALIDATION (BATCH)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JORDCAPT STEP OR010. READS THE ORDER FILE LANDED FROM THE  *
      * ADVISOR WORKSTATION / FIX GATEWAY, CREATES THE COMMON TRADE    *
      * RECORD (NW), RUNS ACCOUNT, SECURITY, BUYING POWER AND          *
      * SUITABILITY CHECKS (SA/SR) AND WRITES IT TO WCL.TRD.TRDMAST.   *
      * INPUT : ORDIN   (WCFILHDR + ORDCORDR)                          *
      * I-O   : TRDMAST (KSDS, KEY TR-TRADE-ID)                        *
      * OUTPUT: ORDOUT  (GDG, CAPTURED TRADE RECORDS), REJECTS, AUDHIST*
      * READ  : REFSEC, REFBOND, POSMAST, CSHBAL; VIA CALLS CLIACCT,   *
      *         FEESCHD                                                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDB1000.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ORDIN-FILE   ASSIGN TO ORDIN
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-IN.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT ORDOUT-FILE  ASSIGN TO ORDOUT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-OUT.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SECF-KEY FILE STATUS IS WS-FS-SEC.
           SELECT BOND-FILE    ASSIGN TO REFBOND
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS BTF-KEY FILE STATUS IS WS-FS-BT.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS POSF-KEY FILE STATUS IS WS-FS-POS.
           SELECT CSH-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ORDIN-FILE RECORDING MODE F.
       01  ORDIN-REC                    PIC X(300).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  ORDOUT-FILE RECORDING MODE F.
       01  ORDOUT-REC                   PIC X(3000).
       FD  SEC-FILE.
       01  SECF-REC.
           05  SECF-KEY                 PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  BOND-FILE.
       01  BTF-REC.
           05  BTF-KEY                  PIC X(12).
           05  FILLER                   PIC X(188).
       FD  POS-FILE.
       01  POSF-REC.
           05  POSF-KEY.
               10  POSF-ACCT            PIC X(10).
               10  POSF-SEC             PIC X(12).
           05  FILLER                   PIC X(178).
       FD  CSH-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-IN                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-OUT                    PIC X(2).
       01  WS-FS-SEC                    PIC X(2).
       01  WS-FS-BT                     PIC X(2).
       01  WS-FS-POS                    PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-OK                        PIC X(1).
           88  ORDER-OK                     VALUE 'Y'.
       01  WS-BUY                       PIC X(1).
           88  IS-BUY                       VALUE 'Y'.
       01  WS-SCAN-END                  PIC X(1).
       01  WS-REF-PRICE                 PIC S9(9)V9(6)  COMP-3.
       01  WS-EST-PRINCIPAL             PIC S9(13)V99   COMP-3.
       01  WS-LIM-PRINCIPAL             PIC S9(13)V99   COMP-3.
       01  WS-EST-COST                  PIC S9(13)V99   COMP-3.
       01  WS-BUYING-POWER              PIC S9(13)V99   COMP-3.
       01  WS-CASH                      PIC S9(13)V99   COMP-3.
       01  WS-ACCT-MV                   PIC S9(13)V99   COMP-3.
       01  WS-SEC-MV                    PIC S9(13)V99   COMP-3.
       01  WS-ISSUER-MV                 PIC S9(13)V99   COMP-3.
       01  WS-POS-QTY                   PIC S9(13)V9(4) COMP-3.
       01  WS-WORK                      PIC S9(13)V9(6) COMP-3.
       01  WS-FRAC                      PIC S9(13)V9(6) COMP-3.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-TIME-DIFF                 PIC S9(9) COMP.
      *    ORDERS ACCEPTED IN THIS RUN (OPEN BUY COST, OPEN SELL QTY,
      *    DUPLICATE CHECK ORD-BR-051)
       01  WS-RUN-ORDERS.
           05  WS-RO-CNT                PIC S9(4) COMP VALUE 0.
           05  WS-RO OCCURS 500 TIMES.
               10  WS-RO-ACCT           PIC X(10).
               10  WS-RO-SIDE           PIC X(2).
               10  WS-RO-SEC            PIC X(12).
               10  WS-RO-QTY            PIC S9(13)V9(4) COMP-3.
               10  WS-RO-TIME           PIC 9(9).
               10  WS-RO-COST           PIC S9(13)V99   COMP-3.
       01  WS-OPEN-COST                 PIC S9(13)V99   COMP-3.
       01  WS-OPEN-SELL                 PIC S9(13)V9(4) COMP-3.
       01  WS-TRADE-ID                  PIC X(20).
       01  WS-OUT-CNT                   PIC 9(9) VALUE 0.
       01  WS-OUT-HASH                  PIC S9(15)V99 COMP-3 VALUE 0.
       COPY ORDCORDR.
       COPY ORDCSUIT.
       COPY CLICVLNK.
       COPY CLICACCT.
       COPY REFCSECM.
       COPY REFCSECM REPLACING LEADING ==SM-== BY ==SX-==
                               ==REF-SECMAST-REC== BY ==WS-SCAN-SEC==.
       COPY REFCBOND.
       COPY POSCPOSM.
       COPY CSHCBALM.
       COPY FEECCLNK.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ORDB1000' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 1000-OPEN
           PERFORM 1100-READ-HEADER
           PERFORM 1200-READ-ORDER
           PERFORM 2000-PROCESS-ORDER UNTIL END-OF-INPUT
           PERFORM 8000-CLOSE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-OPEN.
           OPEN INPUT  ORDIN-FILE SEC-FILE BOND-FILE POS-FILE CSH-FILE
           OPEN I-O    TRDMAST-FILE
           OPEN OUTPUT ORDOUT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-IN NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               STRING 'OPEN FAILED ORDIN=' WS-FS-IN ' TRDMAST=' WS-FS-TM
                   DELIMITED BY SIZE INTO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'ORDOUT'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO ORDOUT-REC
           MOVE WC-FILHDR-REC TO ORDOUT-REC(1:160)
           WRITE ORDOUT-REC.
      *> RULE WC-TRC-001 FIRST RECORD MUST BE THE WCFILHDR HEADER
       1100-READ-HEADER.
           READ ORDIN-FILE
               AT END MOVE 'Y' TO WS-EOF
           END-READ
           MOVE ORDIN-REC(1:160) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'ORDIN'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-ORDER.
           READ ORDIN-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'ORDIN ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF ORDIN-REC(1:2) = 'TL'
               MOVE ORDIN-REC(1:160) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-EOF
           ELSE
               MOVE ORDIN-REC TO ORD-ORDER-IN-REC
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '          TO FH-CTL-FUNCTION
               MOVE OI-ORDER-QTY    TO FH-CTL-AMOUNT
               MOVE OI-ORDER-ID     TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-PROCESS-ORDER.
           MOVE 'Y' TO WS-OK
           IF OI-SIDE = 'B ' OR OI-SIDE = 'BC'
               MOVE 'Y' TO WS-BUY
           ELSE
               MOVE 'N' TO WS-BUY
           END-IF
           STRING 'WC20' OI-ORDER-ID(2:6) 'ORD' OI-ORDER-ID(10:7)
               DELIMITED BY SIZE INTO WS-TRADE-ID
           PERFORM 2100-ACCOUNT
           IF ORDER-OK PERFORM 2200-SECURITY      END-IF
           IF ORDER-OK PERFORM 2300-FIELD-EDITS   END-IF
           IF ORDER-OK PERFORM 2400-ACCOUNT-VALUES END-IF
           IF ORDER-OK PERFORM 2500-ESTIMATES     END-IF
           IF ORDER-OK PERFORM 2600-BUYING-POWER  END-IF
           IF ORDER-OK PERFORM 2700-DUPLICATE     END-IF
           IF ORDER-OK PERFORM 3000-SUITABILITY   END-IF
           IF ORDER-OK
               PERFORM 4000-BUILD-RECORD
           END-IF
           PERFORM 1200-READ-ORDER.
      *> RULE ORD-BR-010 / ORD-BR-015 / CLI-BR-030 ACCOUNT CHECKS (CLI)
       2100-ACCOUNT.
           INITIALIZE CLI-VALID-PARMS
           MOVE OI-ACCOUNT-NO TO CV-ACCOUNT-NO
           MOVE OI-SIDE       TO CV-SIDE
           MOVE OI-SOLICITED  TO CV-SOLICITED
           MOVE RX-BUS-DATE   TO CV-AS-OF-DATE
           CALL 'CLIU1010' USING CLI-VALID-PARMS
           IF NOT CV-OK
               MOVE CV-RULE-ID TO ER-RULE-ID
               MOVE CV-MESSAGE TO ER-MESSAGE
               MOVE 'ACCOUNT'  TO ER-FIELD-NAME
               MOVE OI-ACCOUNT-NO TO ER-FIELD-VALUE
               PERFORM 2900-REJECT
           ELSE
               MOVE CV-ACCOUNT-DATA TO CLI-ACCOUNT-REC
           END-IF.
      *> RULE ORD-BR-012 SECURITY ACTIVE; ORD-BR-041 RESTRICTED LIST
       2200-SECURITY.
           MOVE OI-SECURITY-ID TO SECF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY
                   MOVE 'ORD-BR-012' TO ER-RULE-ID
                   MOVE 'SECURITY NOT ON REF MASTER' TO ER-MESSAGE
                   PERFORM 2900-REJECT
                   EXIT PARAGRAPH
           END-READ
           IF SM-HALTED
               MOVE 'ORD-BR-012' TO ER-RULE-ID
               MOVE 'SECURITY HALTED - ORDER QUEUED, NOT ROUTED'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           IF NOT SM-ACTIVE
               MOVE 'ORD-BR-012' TO ER-RULE-ID
               MOVE 'SECURITY NOT ACTIVE' TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           IF SM-RESTRICTED = 'R' AND
              (OI-SOLICITED = 'S' OR AC-EMPLOYEE-FLAG = 'Y')
               MOVE 'ORD-BR-041' TO ER-RULE-ID
               MOVE 'SECURITY ON THE FIRM RESTRICTED LIST'
                 TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           INITIALIZE REF-BONDTERM-REC
           IF SM-IS-DEBT
               MOVE OI-SECURITY-ID TO BTF-KEY
               READ BOND-FILE INTO REF-BONDTERM-REC
                   INVALID KEY
                       MOVE 'REF-BR-030' TO ER-RULE-ID
                       MOVE 'BOND TERMS MISSING' TO ER-MESSAGE
                       PERFORM 2900-REJECT
               END-READ
           END-IF.
      *----------------------------------------------------------------*
      *> RULE ORD-BR-001 QUANTITY; ORD-BR-002 PRICE TICK; ORD-BR-003 TIF
      *----------------------------------------------------------------*
       2300-FIELD-EDITS.
           IF OI-ORDER-QTY NOT > 0
               MOVE 'ORD-BR-001' TO ER-RULE-ID
               MOVE 'QUANTITY MUST BE GREATER THAN ZERO' TO ER-MESSAGE
               PERFORM 2900-REJECT
               EXIT PARAGRAPH
           END-IF
           IF SM-IS-DEBT
               COMPUTE WS-FRAC = FUNCTION MOD(OI-ORDER-QTY, 1000)
               IF BT-MIN-PIECE = 0
                   MOVE 1000 TO BT-MIN-PIECE
               END-IF
               IF WS-FRAC NOT = 0 OR OI-ORDER-QTY < BT-MIN-PIECE
                   MOVE 'ORD-BR-001' TO ER-RULE-ID
                   MOVE 'BOND FACE NOT A 1000 MULTIPLE OR < MIN PIECE'
                     TO ER-MESSAGE
                   PERFORM 2900-REJECT
                   EXIT PARAGRAPH
               END-IF
           ELSE
               COMPUTE WS-FRAC = OI-ORDER-QTY
                               - FUNCTION INTEGER-PART(OI-ORDER-QTY)
               IF WS-FRAC NOT = 0 AND
                  NOT (SM-FRACTIONAL-OK = 'Y' AND AC-ADVISORY)
                   MOVE 'ORD-BR-001' TO ER-RULE-ID
                   MOVE 'FRACTIONAL SHARES NOT ALLOWED' TO ER-MESSAGE
                   PERFORM 2900-REJECT
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF OI-ORDER-TYPE = 'LM'
               EVALUATE TRUE
                   WHEN OI-LIMIT-PRICE NOT > 0
                       MOVE 0.5 TO WS-FRAC
                   WHEN SM-IS-DEBT
                       COMPUTE WS-FRAC =
                           FUNCTION MOD(OI-LIMIT-PRICE * 1000, 1)
                   WHEN OI-LIMIT-PRICE >= 1
                       COMPUTE WS-FRAC =
                           FUNCTION MOD(OI-LIMIT-PRICE * 100, 1)
                   WHEN OTHER
                       COMPUTE WS-FRAC =
                           FUNCTION MOD(OI-LIMIT-PRICE * 10000, 1)
               END-EVALUATE
               IF WS-FRAC NOT = 0
                   MOVE 'ORD-BR-002' TO ER-RULE-ID
                   MOVE 'LIMIT PRICE MISSING OR NOT ON A VALID TICK'
                     TO ER-MESSAGE
                   PERFORM 2900-REJECT
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF OI-ORDER-TYPE = 'MK' AND
              NOT (OI-TIF = 'DAY' OR OI-TIF = 'IOC')
               MOVE 'ORD-BR-003' TO ER-RULE-ID
               MOVE 'MARKET ORDERS ARE DAY OR IOC ONLY' TO ER-MESSAGE
               PERFORM 2900-REJECT
           END-IF.
      *----------------------------------------------------------------*
      * ACCOUNT MARKET VALUE, ISSUER MARKET VALUE AND HELD QUANTITY     *
      * FROM POS POSITIONS PRICED AT THE REF LAST PRICE, PLUS CASH.     *
      *----------------------------------------------------------------*
       2400-ACCOUNT-VALUES.
           MOVE 0 TO WS-ACCT-MV WS-ISSUER-MV WS-POS-QTY WS-CASH
           INITIALIZE CSH-BALANCE-REC
           MOVE OI-ACCOUNT-NO TO CBF-KEY
           READ CSH-FILE INTO CSH-BALANCE-REC
               INVALID KEY CONTINUE
           END-READ
           COMPUTE WS-CASH = CB-CASH-BAL + CB-SWEEP-BAL
           COMPUTE WS-ACCT-MV = WS-CASH - CB-MARGIN-DEBIT
           MOVE OI-ACCOUNT-NO TO POSF-ACCT
           MOVE LOW-VALUES    TO POSF-SEC
           MOVE 'N' TO WS-SCAN-END
           START POS-FILE KEY IS NOT LESS THAN POSF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ POS-FILE NEXT RECORD INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   IF PM-ACCOUNT-NO NOT = OI-ACCOUNT-NO
                       MOVE 'Y' TO WS-SCAN-END
                   ELSE
                       PERFORM 2410-PRICE-POSITION
                   END-IF
               END-IF
           END-PERFORM.
       2410-PRICE-POSITION.
           IF PM-SECURITY-ID = OI-SECURITY-ID
               MOVE PM-TD-QTY TO WS-POS-QTY
           END-IF
           MOVE PM-SECURITY-ID TO SECF-KEY
           READ SEC-FILE INTO WS-SCAN-SEC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           COMPUTE WS-SEC-MV ROUNDED =
               PM-TD-QTY * SX-LAST-PRICE * SX-PRICE-MULT
           ADD WS-SEC-MV TO WS-ACCT-MV
           IF SX-ISSUER-ID = SM-ISSUER-ID
               ADD WS-SEC-MV TO WS-ISSUER-MV
           END-IF.
      *----------------------------------------------------------------*
      *> RULE ORD-BR-020 ESTIMATED COST = QTY X REF PRICE + EST COMM,
      *> REF PRICE = LIMIT (LM) OR LAST X 1.05 (MK). THE ORD-BR-031
      *> CONCENTRATION ESTIMATE IS A MARKET-VALUE RATIO, SO IT PRICES
      *> THE ORDER AT THE REF LAST PRICE (SEE ERRATA E-02).
      *----------------------------------------------------------------*
       2500-ESTIMATES.
           IF OI-ORDER-TYPE = 'LM'
               MOVE OI-LIMIT-PRICE TO WS-REF-PRICE
           ELSE
               COMPUTE WS-REF-PRICE ROUNDED = SM-LAST-PRICE * 1.05
           END-IF
           COMPUTE WS-LIM-PRINCIPAL ROUNDED =
               OI-ORDER-QTY * WS-REF-PRICE * SM-PRICE-MULT
           COMPUTE WS-EST-PRINCIPAL ROUNDED =
               OI-ORDER-QTY * SM-LAST-PRICE * SM-PRICE-MULT
           INITIALIZE FEE-COMM-PARMS
           IF SM-IS-DEBT
               MOVE AC-COMM-SCHED-FI TO FC-SCHED-ID
           ELSE
               MOVE AC-COMM-SCHED-EQ TO FC-SCHED-ID
           END-IF
           MOVE AC-ACCT-TYPE     TO FC-ACCT-TYPE
           MOVE SM-ASSET-CLASS   TO FC-ASSET-CLASS
           MOVE WS-LIM-PRINCIPAL TO FC-PRINCIPAL
           MOVE OI-ORDER-QTY     TO FC-FACE-QTY
           CALL 'FEEU1300' USING FEE-COMM-PARMS
           COMPUTE WS-EST-COST = WS-LIM-PRINCIPAL + FC-COMMISSION.
      *----------------------------------------------------------------*
      *> RULE ORD-BR-020 CASH ACCOUNT BUYING POWER (SETTLED CASH + SWEEP
      *> - OPEN BUYS). ORD-BR-021 MARGIN BP IS OWNED BY RSK (RSKSP001);
      *> UNTIL RSK IS BUILT THE BATCH PATH USES 50% LOAN VALUE OF THE
      *> PRICED POSITIONS AS A PROXY.  ORD-BR-024 SELLS <= HELD - OPEN.
      *----------------------------------------------------------------*
       2600-BUYING-POWER.
           MOVE 0 TO WS-OPEN-COST WS-OPEN-SELL
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RO-CNT
               IF WS-RO-ACCT(WS-I) = OI-ACCOUNT-NO
                   IF WS-RO-SIDE(WS-I) = 'B ' OR
                      WS-RO-SIDE(WS-I) = 'BC'
                       ADD WS-RO-COST(WS-I) TO WS-OPEN-COST
                   ELSE
                       IF WS-RO-SEC(WS-I) = OI-SECURITY-ID
                           ADD WS-RO-QTY(WS-I) TO WS-OPEN-SELL
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF IS-BUY
               IF AC-MARGIN
                   COMPUTE WS-BUYING-POWER = WS-CASH - WS-OPEN-COST
                       + (WS-ACCT-MV - WS-CASH) * 0.5
               ELSE
                   COMPUTE WS-BUYING-POWER = WS-CASH - WS-OPEN-COST
               END-IF
               IF WS-EST-COST > WS-BUYING-POWER
                   MOVE 'ORD-BR-020' TO ER-RULE-ID
                   MOVE 'INSUFFICIENT BUYING POWER' TO ER-MESSAGE
                   MOVE WS-EST-COST TO WS-DISP-AMT
                   MOVE WS-DISP-AMT TO ER-FIELD-VALUE
                   MOVE 'EST-COST' TO ER-FIELD-NAME
                   PERFORM 2900-REJECT
               END-IF
           ELSE
               IF OI-SIDE = 'S ' AND
                  OI-ORDER-QTY > WS-POS-QTY - WS-OPEN-SELL
                   MOVE 'ORD-BR-024' TO ER-RULE-ID
                   MOVE 'SELL QUANTITY EXCEEDS LONG POSITION'
                     TO ER-MESSAGE
                   PERFORM 2900-REJECT
               END-IF
               IF OI-SIDE = 'SS' AND NOT AC-MARGIN
                   MOVE 'ORD-BR-040' TO ER-RULE-ID
                   MOVE 'SHORT SALE NEEDS A MARGIN ACCOUNT'
                     TO ER-MESSAGE
                   PERFORM 2900-REJECT
               END-IF
           END-IF.
      *> RULE ORD-BR-051 SAME ACCOUNT/SIDE/SECURITY/QTY WITHIN 60 SECONDS
      *> RULE ORD-BR-050 AGGRESSIVE LIMIT (BUY > LAST X 1.10, SELL <
      *> LAST X 0.90) -> WARNING THAT NEEDS AN ACKNOWLEDGEMENT
       2700-DUPLICATE.
           IF OI-WARN-ACK = 'Y'
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RO-CNT
               IF WS-RO-ACCT(WS-I) = OI-ACCOUNT-NO AND
                  WS-RO-SIDE(WS-I) = OI-SIDE AND
                  WS-RO-SEC(WS-I)  = OI-SECURITY-ID AND
                  WS-RO-QTY(WS-I)  = OI-ORDER-QTY
                   COMPUTE WS-TIME-DIFF =
                       FUNCTION ABS(OI-ORDER-TIME - WS-RO-TIME(WS-I))
                   IF WS-TIME-DIFF <= 100000
                       MOVE 'ORD-BR-051' TO ER-RULE-ID
                       MOVE 'POSSIBLE DUPLICATE HELD FOR CONFIRMATION'
                         TO ER-MESSAGE
                       PERFORM 2900-REJECT
                       EXIT PARAGRAPH
                   END-IF
               END-IF
           END-PERFORM
           IF OI-ORDER-TYPE = 'LM' AND SM-LAST-PRICE > 0
               IF (IS-BUY AND OI-LIMIT-PRICE > SM-LAST-PRICE * 1.10)
                  OR (NOT IS-BUY AND
                      OI-LIMIT-PRICE < SM-LAST-PRICE * 0.90)
                   MOVE 'ORD-BR-050' TO ER-RULE-ID
                   MOVE 'AGGRESSIVE LIMIT HELD FOR ACKNOWLEDGEMENT'
                     TO ER-MESSAGE
                   PERFORM 2900-REJECT
               END-IF
           END-IF.
      *> RULE ORD-BR-030..038 SUITABILITY ENGINE (ORDB1100)
       3000-SUITABILITY.
           INITIALIZE ORD-SUIT-PARMS
           MOVE OI-SOLICITED       TO SU-SOLICITED
           MOVE OI-SIDE            TO SU-SIDE
           MOVE OI-WARN-ACK        TO SU-WARN-ACK
           MOVE OI-OVERRIDE-BY     TO SU-OVERRIDE-BY
           MOVE OI-OVERRIDE-ROLE   TO SU-OVERRIDE-ROLE
           MOVE OI-ENTERED-BY      TO SU-ENTERED-BY
           MOVE AC-RISK-TOLERANCE  TO SU-RISK-TOLERANCE
           MOVE SM-RISK-CLASS      TO SU-SEC-RISK-CLASS
           MOVE AC-OBJECTIVE       TO SU-OBJECTIVE
           MOVE SM-SUB-TYPE        TO SU-SEC-SUB-TYPE
           MOVE SM-ASSET-CLASS     TO SU-ASSET-CLASS
           MOVE AC-PROFILE-DATE    TO SU-PROFILE-DATE
           MOVE RX-BUS-DATE        TO SU-AS-OF-DATE
           MOVE AC-LIQUIDITY-NEED  TO SU-LIQUIDITY-NEED
           MOVE AC-CLIENT-AGE      TO SU-CLIENT-AGE
           MOVE AC-TIME-HORIZON    TO SU-TIME-HORIZON
           MOVE BT-MATURITY-DATE   TO SU-MATURITY-DATE
           MOVE AC-CONC-EXEMPT     TO SU-CONC-EXEMPT
           MOVE WS-ISSUER-MV       TO SU-ISSUER-MV
           MOVE WS-ACCT-MV         TO SU-ACCOUNT-MV
           MOVE WS-EST-PRINCIPAL   TO SU-EST-PRINCIPAL
           IF IS-BUY
               COMPUTE SU-CASH-AFTER = WS-CASH - WS-EST-COST
           ELSE
               COMPUTE SU-CASH-AFTER = WS-CASH + WS-EST-PRINCIPAL
           END-IF
           MOVE AC-AVG-EQUITY-12M  TO SU-AVG-EQUITY-12M
           MOVE AC-PURCHASES-12M   TO SU-PURCHASES-12M
           MOVE AC-COSTS-12M       TO SU-COSTS-12M
           CALL 'ORDB1100' USING ORD-SUIT-PARMS
           IF SU-RESULT = 'WH'
               PERFORM 3100-RULE-ID
               MOVE SU-MESSAGE     TO ER-MESSAGE
               PERFORM 2900-REJECT
           END-IF.
      *    SUITABILITY HIT 'ORDBR030' IS REPORTED AS RULE ID ORD-BR-030
       3100-RULE-ID.
           IF SU-HIT-RULE(1)(1:5) = 'ORDBR'
               STRING 'ORD-BR-' SU-HIT-RULE(1)(6:3) DELIMITED BY SIZE
                   INTO ER-RULE-ID
           ELSE
               MOVE SU-HIT-RULE(1) TO ER-RULE-ID
           END-IF.
      *----------------------------------------------------------------*
      *> RULE CTR-BR-001 CREATE THE COMMON TRADE RECORD: STAMP NW, THEN
      *> SA (PA/WA/OV) OR SR (FA, TERMINAL). TRADE ID = 'WC' + 20YYMMDD
      *> + 'ORD' + LAST 7 DIGITS OF THE ORDER ID.
      *----------------------------------------------------------------*
       4000-BUILD-RECORD.
           MOVE SPACES TO WC-TRADE-RECORD
           INITIALIZE WC-TRADE-RECORD
           MOVE 'TR'             TO TR-REC-TYPE
           MOVE 200              TO TR-LAYOUT-VER
           MOVE WS-TRADE-ID      TO TR-TRADE-ID
           MOVE 'N'              TO TR-REVERSAL-IND
           MOVE RX-RUN-ID        TO TR-ORIGIN-RUN-ID
           MOVE OI-CORREL-ID     TO TR-CORREL-ID
           MOVE OI-ORDER-ID      TO TR-ORDER-ID
           MOVE OI-ORDER-DATE    TO TR-ORDER-DATE
           MOVE OI-ORDER-TIME    TO TR-ORDER-TIME
           MOVE OI-CHANNEL       TO TR-CHANNEL
           MOVE OI-ACCOUNT-NO    TO TR-ACCOUNT-NO
           MOVE AC-CLIENT-ID     TO TR-CLIENT-ID
           MOVE AC-HOUSEHOLD-ID  TO TR-HOUSEHOLD-ID
           MOVE AC-ACCT-TYPE     TO TR-ACCT-TYPE
           MOVE OI-SIDE          TO TR-SIDE
           MOVE OI-SECURITY-ID   TO TR-SECURITY-ID
           MOVE SM-CUSIP         TO TR-CUSIP
           MOVE SM-SYMBOL        TO TR-SYMBOL
           MOVE SM-ASSET-CLASS   TO TR-ASSET-CLASS
           MOVE SM-PRICE-MULT    TO TR-PRICE-MULT
           MOVE OI-ORDER-TYPE    TO TR-ORDER-TYPE
           MOVE OI-LIMIT-PRICE   TO TR-LIMIT-PRICE
           MOVE OI-TIF           TO TR-TIF
           MOVE OI-ORDER-QTY     TO TR-ORDER-QTY
           MOVE OI-SOLICITED     TO TR-SOLICITED-IND
           MOVE OI-DISCRETION    TO TR-DISCRETION-IND
           MOVE OI-CAPACITY      TO TR-CAPACITY
           MOVE CV-AML-RESULT    TO TR-AML-RESULT
           MOVE 1                TO WS-CTL-COUNT
           MOVE WS-EST-PRINCIPAL TO WS-CTL-AMOUNT
           MOVE 'ORD' TO SP-STAGE
           MOVE 'NW'  TO SP-NEW-STATUS
           PERFORM 9100-STAMP-RECORD
           MOVE SU-RESULT        TO TR-SUIT-RESULT
           MOVE SU-HIT-CNT       TO TR-SUIT-HIT-CNT
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 5
               MOVE SU-HIT-RULE(WS-J) TO TR-SUIT-RULE(WS-J)
           END-PERFORM
           MOVE SU-CONC-PCT-POST TO TR-CONC-PCT-POST
           IF SU-OVERRIDDEN
               MOVE OI-OVERRIDE-BY TO TR-APPROVER-ID
               MOVE RX-TIMESTAMP   TO TR-APPROVAL-TS
           END-IF
           MOVE 'ORD' TO SP-STAGE
           IF SU-FAIL
               MOVE 'SR' TO SP-NEW-STATUS
           ELSE
               MOVE 'SA' TO SP-NEW-STATUS
           END-IF
           PERFORM 9100-STAMP-RECORD
           WRITE TMF-REC FROM WC-TRADE-RECORD
               INVALID KEY
                   MOVE 'ORD-BR-051' TO ER-RULE-ID
                   MOVE 'TRADE ID ALREADY ON TRDMAST (DUPLICATE ORDER)'
                     TO ER-MESSAGE
                   PERFORM 2900-REJECT
                   EXIT PARAGRAPH
           END-WRITE
           IF SU-FAIL
               PERFORM 3100-RULE-ID
               MOVE SU-MESSAGE     TO ER-MESSAGE
               PERFORM 2900-REJECT
           ELSE
               PERFORM 4100-REMEMBER-ORDER
           END-IF
           WRITE ORDOUT-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT
           PERFORM 4200-ACCUMULATE-OUT.
       4100-REMEMBER-ORDER.
           IF WS-RO-CNT < 500
               ADD 1 TO WS-RO-CNT
               MOVE OI-ACCOUNT-NO  TO WS-RO-ACCT(WS-RO-CNT)
               MOVE OI-SIDE        TO WS-RO-SIDE(WS-RO-CNT)
               MOVE OI-SECURITY-ID TO WS-RO-SEC(WS-RO-CNT)
               MOVE OI-ORDER-QTY   TO WS-RO-QTY(WS-RO-CNT)
               MOVE OI-ORDER-TIME  TO WS-RO-TIME(WS-RO-CNT)
               MOVE WS-EST-COST    TO WS-RO-COST(WS-RO-CNT)
           END-IF.
       4200-ACCUMULATE-OUT.
           ADD 1            TO WS-OUT-CNT
           ADD TR-ORDER-QTY TO WS-OUT-HASH.
       2900-REJECT.
           MOVE 'N' TO WS-OK
           IF ER-SEVERITY = 0
               MOVE 4 TO ER-SEVERITY
           END-IF
           MOVE OI-ORDER-ID TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       8000-CLOSE.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'ORDOUT'      TO FH-CTL-FILE-ID
           MOVE WS-OUT-CNT    TO FH-CTL-COUNT
           MOVE WS-OUT-HASH   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO ORDOUT-REC
           MOVE WC-FILHDR-REC TO ORDOUT-REC(1:160)
           WRITE ORDOUT-REC
           CLOSE ORDIN-FILE SEC-FILE BOND-FILE POS-FILE CSH-FILE
                 TRDMAST-FILE ORDOUT-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-WRITE-CNT TO WS-CTL-COUNT
           MOVE WS-OUT-HASH  TO WS-CTL-AMOUNT.
       COPY WCPSTD.
