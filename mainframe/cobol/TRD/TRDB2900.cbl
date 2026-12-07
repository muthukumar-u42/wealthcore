      *================================================================*
      * TRDB2900 - BOOKED TRADE DB2 MIRROR AND CONTROL REPORT          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDDBMR STEP DM010 (DAILY 22:01 ET, AFTER JRECLIFE: ALL   *
      * OF THE DAY'S STAGE STAMPS - BOOK, CONFIRM, CANCEL, SETTLE - ARE*
      * ON TRDMAST).                                                   *
      * EVERY TRADE ON TRDMAST WITH A FILL (ORIGINALS AND CANCEL       *
      * RECORDS) IS MIRRORED TO DB2 SO THE TRD STORED PROCEDURES       *
      * (TRDSP001 INQUIRY, TRDSP005 BLOTTER, TRDSP003/004 CANCEL) READ *
      * WHAT THE BATCH BOOKED:                                         *
      *  - WCL_TRD.TRD_TRADE   UPSERT (TRD SECTION + ACCOUNT, SIDE,    *
      *    SECURITY, SETTLE DATE, CONFIRM, STAGE / STATUS)             *
      *  - WCL_TRD.TRD_CHARGE  REPLACED PER TRADE: COMM (ALWAYS, 0 ON  *
      *    WRAP), SEC, TAF, HAND WHEN NOT ZERO (TRD-BR-030..036)       *
      * ONE COMMIT AT THE END; ANY SQL ERROR ROLLS BACK THE WHOLE SYNC *
      * (RC 8, REJECT TRD-SYNC) - THE REPORT IS STILL WRITTEN.         *
      * WITHOUT DATASRC THE REPORT IS PRODUCED AND NOTHING IS SYNCED.  *
      * IDEMPOTENT: A RERUN REWRITES THE SAME ROWS (UPD_SEQ + 1).      *
      * REPORT: COUNT / PRINCIPAL / CHARGES / NET BY STATUS, CONTROL   *
      * TOTALS AND THE SYNC OUTCOME (WC-NFR-004 CONTROL LINE).         *
      * READ : TRDMAST (KSDS, SEQUENTIAL)                              *
      * OUT  : RPTOUT -> WCL.TRD.JTRDDBMR.CTLRPT(+1) (133, ASA),       *
      *        WCL_TRD.TRD_TRADE, WCL_TRD.TRD_CHARGE                   *
      * RULES: TRD-BR-010..037 (MIRRORED), WC-NFR-004                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDB2900.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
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
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCSPWS.
       COPY WCTRDREC.
       01  WS-FS-TM                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-SYNC                      PIC X(1) VALUE 'N'.
       01  WS-SQL-OK                    PIC X(1) VALUE 'Y'.
       01  WS-TRD-CNT                   PIC 9(7) VALUE 0.
       01  WS-UPS                       PIC 9(7) VALUE 0.
       01  WS-CHG-ROWS                  PIC 9(7) VALUE 0.
       01  WS-CHARGES                   PIC S9(11)V99 COMP-3.
       01  WS-T-PRIN                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-T-CHG                     PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-T-NET                     PIC S9(15)V99 COMP-3 VALUE 0.
      *    TOTALS BY STATUS (BK / CF / ST / CX ...), KEPT IN CODE ORDER
       01  WS-ST-CNT                    PIC 9(2) VALUE 0.
       01  WS-ST-TABLE.
           05  WS-ST OCCURS 20 TIMES.
               10  WS-ST-CODE           PIC X(2).
               10  WS-ST-TRADES         PIC 9(7).
               10  WS-ST-PRIN           PIC S9(15)V99 COMP-3.
               10  WS-ST-CHG            PIC S9(13)V99 COMP-3.
               10  WS-ST-NET            PIC S9(15)V99 COMP-3.
       01  WS-I                         PIC 9(2).
       01  WS-J                         PIC 9(2).
       01  WS-ST-HOLD                   PIC X(40).
       01  WS-E-CNT2                    PIC Z,ZZZ,ZZ9.
      *    HOST VARIABLES
       01  WS-H-TRADE                   PIC X(20).
       01  WS-H-ORIG                    PIC X(20).
       01  WS-H-REV                     PIC X(1).
       01  WS-H-ORDER                   PIC X(16).
       01  WS-H-TDATE                   PIC X(8).
       01  WS-H-BDATE                   PIC X(8).
       01  WS-H-SDATE                   PIC X(8).
       01  WS-H-STAGE                   PIC X(3).
       01  WS-H-STATUS                  PIC X(2).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-ATYPE                   PIC X(2).
       01  WS-H-SIDE                    PIC X(2).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-SYMBOL                  PIC X(10).
       01  WS-H-ASSET                   PIC X(2).
       01  WS-H-CAP                     PIC X(1).
       01  WS-H-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-H-AVG                     PIC S9(9)V9(6) COMP-3.
       01  WS-H-PRIN                    PIC S9(13)V99 COMP-3.
       01  WS-H-AI                      PIC S9(11)V99 COMP-3.
       01  WS-H-COMM                    PIC S9(9)V99 COMP-3.
       01  WS-H-SEC-FEE                 PIC S9(7)V99 COMP-3.
       01  WS-H-TAF                     PIC S9(7)V99 COMP-3.
       01  WS-H-OTHER                   PIC S9(7)V99 COMP-3.
       01  WS-H-NET                     PIC S9(13)V99 COMP-3.
       01  WS-H-CONF                    PIC X(12).
       01  WS-H-CONF-ST                 PIC X(1).
       01  WS-H-ADV                     PIC X(8).
       01  WS-H-RUN                     PIC X(16).
       01  WS-H-CTYPE                   PIC X(4).
       01  WS-H-AMT                     PIC S9(11)V99 COMP-3.
       01  WS-H-BASIS                   PIC S9(15)V99 COMP-3.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDB2900' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-CONNECT
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF TR-FILLED-QTY NOT = 0
                       PERFORM 2000-ONE-TRADE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-SYNC = 'Y' AND WS-SQL-OK = 'Y'
               EXEC SQL COMMIT END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9100-SQL-FAIL
               END-IF
           END-IF
           PERFORM 5000-REPORT
           MOVE WS-TRD-CNT TO WS-CTL-COUNT
           MOVE WS-T-NET   TO WS-CTL-AMOUNT
           DISPLAY 'TRDB2900 TRADES ' WS-TRD-CNT ' PG TRADES ' WS-UPS
                   ' CHARGE ROWS ' WS-CHG-ROWS ' SYNC ' WS-SYNC
                   ' SQL-OK ' WS-SQL-OK
           CLOSE TRDMAST-FILE REJECT-FILE AUDHIST-FILE
           IF WS-CONNECTED = 'Y'
               EXEC SQL CONNECT RESET END-EXEC
               MOVE 'N' TO WS-CONNECTED
           END-IF
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-CONNECT.
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           IF WS-DATASRC = SPACES
               DISPLAY 'TRDB2900 NO DATASRC - REPORT ONLY'
               EXIT PARAGRAPH
           END-IF
           DISPLAY 'DATASRC_USR' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBUSR FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_PWD' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBPWD FROM ENVIRONMENT-VALUE
           EXEC SQL
               CONNECT TO :WS-DATASRC USER :WS-DBUSR USING :WS-DBPWD
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-CONNECTED WS-SYNC.
      *> RULE TRD-BR-037 CHARGES = COMMISSION + SEC + TAF + HANDLING
       2000-ONE-TRADE.
           ADD 1 TO WS-TRD-CNT
           COMPUTE WS-CHARGES = TR-COMMISSION + TR-SEC-FEE + TR-TAF-FEE
                              + TR-OTHER-FEE
           ADD TR-PRINCIPAL  TO WS-T-PRIN
           ADD WS-CHARGES    TO WS-T-CHG
           ADD TR-NET-AMOUNT TO WS-T-NET
           PERFORM 2100-STATUS-TOTAL
           IF WS-SYNC = 'Y' AND WS-SQL-OK = 'Y'
               PERFORM 3000-UPSERT-TRADE
           END-IF
           IF WS-SYNC = 'Y' AND WS-SQL-OK = 'Y'
               PERFORM 3100-CHARGES
           END-IF.
       2100-STATUS-TOTAL.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-ST-CNT
                      OR WS-ST-CODE(WS-I) = TR-CURR-STATUS
               CONTINUE
           END-PERFORM
           IF WS-I > WS-ST-CNT
               IF WS-ST-CNT >= 20
                   MOVE 20 TO WS-I
               ELSE
                   ADD 1 TO WS-ST-CNT
                   MOVE WS-ST-CNT TO WS-I
                   MOVE TR-CURR-STATUS TO WS-ST-CODE(WS-I)
                   MOVE 0 TO WS-ST-TRADES(WS-I) WS-ST-PRIN(WS-I)
                             WS-ST-CHG(WS-I) WS-ST-NET(WS-I)
               END-IF
           END-IF
           ADD 1             TO WS-ST-TRADES(WS-I)
           ADD TR-PRINCIPAL  TO WS-ST-PRIN(WS-I)
           ADD WS-CHARGES    TO WS-ST-CHG(WS-I)
           ADD TR-NET-AMOUNT TO WS-ST-NET(WS-I).
       3000-UPSERT-TRADE.
           MOVE TR-TRADE-ID      TO WS-H-TRADE
           MOVE TR-ORIG-TRADE-ID TO WS-H-ORIG
           MOVE TR-REVERSAL-IND  TO WS-H-REV
           MOVE TR-ORDER-ID      TO WS-H-ORDER
           MOVE TR-TRADE-DATE    TO WS-H-TDATE
           MOVE TR-BUS-DATE      TO WS-H-BDATE
           MOVE TR-SETTLE-DATE   TO WS-H-SDATE
           MOVE TR-CURR-STAGE    TO WS-H-STAGE
           MOVE TR-CURR-STATUS   TO WS-H-STATUS
           MOVE TR-ACCOUNT-NO    TO WS-H-ACCT
           MOVE TR-ACCT-TYPE     TO WS-H-ATYPE
           MOVE TR-SIDE          TO WS-H-SIDE
           MOVE TR-SECURITY-ID   TO WS-H-SEC
           MOVE TR-SYMBOL        TO WS-H-SYMBOL
           MOVE TR-ASSET-CLASS   TO WS-H-ASSET
           MOVE TR-CAPACITY      TO WS-H-CAP
           MOVE TR-FILLED-QTY    TO WS-H-QTY
           MOVE TR-AVG-PRICE     TO WS-H-AVG
           MOVE TR-PRINCIPAL     TO WS-H-PRIN
           MOVE TR-ACCRUED-INT   TO WS-H-AI
           MOVE TR-COMMISSION    TO WS-H-COMM
           MOVE TR-SEC-FEE       TO WS-H-SEC-FEE
           MOVE TR-TAF-FEE       TO WS-H-TAF
           MOVE TR-OTHER-FEE     TO WS-H-OTHER
           MOVE TR-NET-AMOUNT    TO WS-H-NET
           MOVE TR-CONFIRM-NO    TO WS-H-CONF
           MOVE TR-CONFIRM-STATUS TO WS-H-CONF-ST
           MOVE SPACES           TO WS-H-ADV
           IF TR-ADV-SPLIT-CNT > 0
               MOVE TR-ADV-ID(1) TO WS-H-ADV
           END-IF
           MOVE RX-RUN-ID        TO WS-H-RUN
           EXEC SQL
               INSERT INTO WCL_TRD.TRD_TRADE
                   (TRADE_ID, ORDER_ID, TRADE_DATE, AVG_PRICE,
                    PRINCIPAL, ACCRUED_INT, COMMISSION, SEC_FEE,
                    TAF_FEE, NET_AMOUNT, STATUS, RUN_ID,
                    ORIG_TRADE_ID, REVERSAL_IND, BUS_DATE, STAGE,
                    ACCOUNT_NO, ACCT_TYPE, SIDE, SECURITY_ID, SYMBOL,
                    ASSET_CLASS, CAPACITY, FILLED_QTY, OTHER_FEE,
                    SETTLE_DATE, CONFIRM_NO, CONFIRM_STATUS,
                    ADVISOR_ID)
               VALUES (TRIM(:WS-H-TRADE), TRIM(:WS-H-ORDER),
                    TO_DATE(:WS-H-TDATE, 'YYYYMMDD'), :WS-H-AVG,
                    :WS-H-PRIN, :WS-H-AI, :WS-H-COMM, :WS-H-SEC-FEE,
                    :WS-H-TAF, :WS-H-NET, :WS-H-STATUS, :WS-H-RUN,
                    NULLIF(TRIM(:WS-H-ORIG), ''),
                    NULLIF(TRIM(:WS-H-REV), ''),
                    TO_DATE(NULLIF(:WS-H-BDATE, '00000000'),
                            'YYYYMMDD'),
                    TRIM(:WS-H-STAGE), TRIM(:WS-H-ACCT),
                    TRIM(:WS-H-ATYPE), TRIM(:WS-H-SIDE),
                    TRIM(:WS-H-SEC), TRIM(:WS-H-SYMBOL),
                    TRIM(:WS-H-ASSET), NULLIF(TRIM(:WS-H-CAP), ''),
                    :WS-H-QTY, :WS-H-OTHER,
                    TO_DATE(NULLIF(:WS-H-SDATE, '00000000'),
                            'YYYYMMDD'),
                    NULLIF(TRIM(:WS-H-CONF), ''),
                    NULLIF(TRIM(:WS-H-CONF-ST), ''),
                    NULLIF(TRIM(:WS-H-ADV), ''))
               ON CONFLICT ON CONSTRAINT TRD_TRADE_PK DO UPDATE SET
                    ORDER_ID = EXCLUDED.ORDER_ID,
                    TRADE_DATE = EXCLUDED.TRADE_DATE,
                    AVG_PRICE = EXCLUDED.AVG_PRICE,
                    PRINCIPAL = EXCLUDED.PRINCIPAL,
                    ACCRUED_INT = EXCLUDED.ACCRUED_INT,
                    COMMISSION = EXCLUDED.COMMISSION,
                    SEC_FEE = EXCLUDED.SEC_FEE,
                    TAF_FEE = EXCLUDED.TAF_FEE,
                    NET_AMOUNT = EXCLUDED.NET_AMOUNT,
                    STATUS = EXCLUDED.STATUS,
                    RUN_ID = EXCLUDED.RUN_ID,
                    ORIG_TRADE_ID = EXCLUDED.ORIG_TRADE_ID,
                    REVERSAL_IND = EXCLUDED.REVERSAL_IND,
                    BUS_DATE = EXCLUDED.BUS_DATE,
                    STAGE = EXCLUDED.STAGE,
                    ACCOUNT_NO = EXCLUDED.ACCOUNT_NO,
                    ACCT_TYPE = EXCLUDED.ACCT_TYPE,
                    SIDE = EXCLUDED.SIDE,
                    SECURITY_ID = EXCLUDED.SECURITY_ID,
                    SYMBOL = EXCLUDED.SYMBOL,
                    ASSET_CLASS = EXCLUDED.ASSET_CLASS,
                    CAPACITY = EXCLUDED.CAPACITY,
                    FILLED_QTY = EXCLUDED.FILLED_QTY,
                    OTHER_FEE = EXCLUDED.OTHER_FEE,
                    SETTLE_DATE = EXCLUDED.SETTLE_DATE,
                    CONFIRM_NO = EXCLUDED.CONFIRM_NO,
                    CONFIRM_STATUS = EXCLUDED.CONFIRM_STATUS,
                    ADVISOR_ID = EXCLUDED.ADVISOR_ID,
                    UPD_TS = NOW(),
                    UPD_SEQ = TRD_TRADE.UPD_SEQ + 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-UPS.
      *> CHARGE ROWS ARE REPLACED SO A REBILL (TRDB6200) NEVER LEAVES
      *> A STALE CHARGE BEHIND
       3100-CHARGES.
           EXEC SQL
               DELETE FROM WCL_TRD.TRD_CHARGE
                WHERE TRADE_ID = TRIM(:WS-H-TRADE)
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
      *    TRD-BR-030/031/032 COMMISSION (0 WITH FEE WAIVER ON WRAP)
           MOVE 'COMM'         TO WS-H-CTYPE
           MOVE TR-COMMISSION  TO WS-H-AMT
           MOVE TR-PRINCIPAL   TO WS-H-BASIS
           PERFORM 3200-INSERT-CHARGE
      *    TRD-BR-033 SEC SECTION 31 FEE (SELLS, BASIS PRINCIPAL)
           IF TR-SEC-FEE NOT = 0 AND WS-SQL-OK = 'Y'
               MOVE 'SEC'      TO WS-H-CTYPE
               MOVE TR-SEC-FEE TO WS-H-AMT
               MOVE TR-PRINCIPAL TO WS-H-BASIS
               PERFORM 3200-INSERT-CHARGE
           END-IF
      *    TRD-BR-034 FINRA TAF (SELLS, BASIS QUANTITY)
           IF TR-TAF-FEE NOT = 0 AND WS-SQL-OK = 'Y'
               MOVE 'TAF'      TO WS-H-CTYPE
               MOVE TR-TAF-FEE TO WS-H-AMT
               MOVE TR-FILLED-QTY TO WS-H-BASIS
               PERFORM 3200-INSERT-CHARGE
           END-IF
      *    TRD-BR-036 HANDLING FEE (PER CONFIRM)
           IF TR-OTHER-FEE NOT = 0 AND WS-SQL-OK = 'Y'
               MOVE 'HAND'       TO WS-H-CTYPE
               MOVE TR-OTHER-FEE TO WS-H-AMT
               MOVE 0            TO WS-H-BASIS
               PERFORM 3200-INSERT-CHARGE
           END-IF.
       3200-INSERT-CHARGE.
           EXEC SQL
               INSERT INTO WCL_TRD.TRD_CHARGE
                   (TRADE_ID, CHARGE_TYPE, AMOUNT, BASIS, RUN_ID)
               VALUES (TRIM(:WS-H-TRADE), TRIM(:WS-H-CTYPE), :WS-H-AMT,
                    :WS-H-BASIS, :WS-H-RUN)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-CHG-ROWS.
      *----------------------------------------------------------------*
       5000-REPORT.
           MOVE 'TRD' TO RP-APP
           MOVE 'BOOKED TRADE DB2 MIRROR - CONTROL REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 5100-SORT-STATUS
           MOVE 'TRADES ON TRDMAST BY END-OF-DAY STATUS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'STATUS     TRADES          PRINCIPAL'
                  '          CHARGES         NET AMOUNT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ST-CNT
               MOVE SPACES TO RP-TEXT
               MOVE WS-ST-TRADES(WS-I) TO WS-E-CNT2
               MOVE WS-ST-PRIN(WS-I)   TO RP-E-AMT
               MOVE WS-ST-CHG(WS-I)    TO RP-E-AMT2
               STRING '  ' WS-ST-CODE(WS-I) '    ' WS-E-CNT2
                      RP-E-AMT RP-E-AMT2
                      DELIMITED BY SIZE INTO RP-TEXT
               MOVE WS-ST-NET(WS-I)    TO RP-E-AMT
               MOVE RP-E-AMT TO RP-TEXT(57:19)
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           IF WS-ST-CNT = 0
               MOVE '   NONE - NO TRADES ON TRDMAST' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE SPACES TO RP-TEXT
           MOVE WS-TRD-CNT TO WS-E-CNT2
           MOVE WS-T-PRIN  TO RP-E-AMT
           MOVE WS-T-CHG   TO RP-E-AMT2
           STRING 'TOTAL   ' WS-E-CNT2 RP-E-AMT RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           MOVE WS-T-NET   TO RP-E-AMT
           MOVE RP-E-AMT TO RP-TEXT(57:19)
           MOVE RP-TEXT TO RP-HOLD
           PERFORM 8040-RPT-BLANK
           MOVE RP-HOLD TO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM 5200-CONTROL.
      *    CODES IN ASCENDING ORDER (A HANDFUL: SIMPLE EXCHANGE SORT)
       5100-SORT-STATUS.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I >= WS-ST-CNT
               PERFORM VARYING WS-J FROM WS-I BY 1
                       UNTIL WS-J > WS-ST-CNT
                   IF WS-ST-CODE(WS-J) < WS-ST-CODE(WS-I)
                       MOVE WS-ST(WS-I) TO WS-ST-HOLD
                       MOVE WS-ST(WS-J) TO WS-ST(WS-I)
                       MOVE WS-ST-HOLD  TO WS-ST(WS-J)
                   END-IF
               END-PERFORM
           END-PERFORM.
       5200-CONTROL.
           MOVE 'SYNC TO WCL_TRD (TRDSP001-006 READ THESE ROWS)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE SPACES TO RP-TEXT
           MOVE WS-READ-CNT TO WS-E-CNT2
           STRING 'TRDMAST RECORDS READ        ' WS-E-CNT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE SPACES TO RP-TEXT
           MOVE WS-TRD-CNT TO WS-E-CNT2
           STRING 'TRADES WITH FILLS           ' WS-E-CNT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE SPACES TO RP-TEXT
           MOVE WS-UPS TO WS-E-CNT2
           STRING 'TRD_TRADE ROWS UPSERTED     ' WS-E-CNT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE SPACES TO RP-TEXT
           MOVE WS-CHG-ROWS TO WS-E-CNT2
           STRING 'TRD_CHARGE ROWS WRITTEN     ' WS-E-CNT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE SPACES TO RP-TEXT
           EVALUATE TRUE
               WHEN WS-SYNC NOT = 'Y' AND WS-SQL-OK = 'Y'
                   STRING 'SYNC OUTCOME                '
                          'NOT RUN (NO DATASRC)'
                       DELIMITED BY SIZE INTO RP-TEXT
               WHEN WS-SQL-OK = 'Y'
                   MOVE 'SYNC OUTCOME                COMMITTED'
                     TO RP-TEXT
               WHEN OTHER
                   STRING 'SYNC OUTCOME                ROLLED BACK - '
                          'SQLCODE ' WS-E-SQLCODE ' (SEE REJECTS)'
                       DELIMITED BY SIZE INTO RP-TEXT
           END-EVALUATE
           PERFORM 8020-RPT-DETAIL
           PERFORM 8090-RPT-CLOSE.
       9100-SQL-FAIL.
           MOVE 'N' TO WS-SQL-OK
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE 8 TO ER-SEVERITY
           MOVE 'TRD-SYNC' TO ER-RULE-ID
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE SPACES TO ER-MESSAGE
           STRING 'TRADE MIRROR SQL ERROR ' WS-E-SQLCODE ' ' SQLSTATE
                  ' - ROLLED BACK, REPORT STILL WRITTEN'
               DELIMITED BY SIZE INTO ER-MESSAGE
           DISPLAY 'TRDB2900 ' ER-MESSAGE
           IF WS-CONNECTED = 'Y'
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           PERFORM 9200-WRITE-REJECT.
       COPY WCRPTP.
       COPY WCPSTD.
       9999-END-OF-PROGRAM.
           GOBACK.
