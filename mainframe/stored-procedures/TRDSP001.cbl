      *================================================================*
      * TRDSP001 - TRADE INQUIRY STORED PROCEDURE                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR WORKSTATION / SERVICE DESK (SAME DATA AS THE  *
      *          TR01 TRADE INQUIRY AND TR04 CHARGES INQUIRY SCREENS). *
      * IN  : REQUEST ID, TRADE ID.                                    *
      * OUT : ORDER, ACCOUNT, SIDE, SECURITY, TRADE / SETTLE DATE,     *
      *       FILLED QTY, AVERAGE PRICE (6 DP, TRD-BR-010), PRINCIPAL, *
      *       ACCRUED INTEREST, COMMISSION, SEC FEE, TAF, OTHER FEES,  *
      *       NET AMOUNT (TRD-BR-037), STATUS / STAGE, CONFIRM NUMBER, *
      *       REVERSAL INDICATOR + ORIGINAL TRADE (CANCEL RECORDS),    *
      *       PRIMARY ADVISOR.                                         *
      * SOURCE : WCL_TRD.TRD_TRADE, THE BATCH MIRROR OF TRDMAST        *
      *          (TRDB2900 / JTRDDBMR AFTER THE EOD CLOSE).            *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 FOUND; 1001 TRADE ID MISSING; 1404 NOT FOUND;    *
      *          8XXX TECHNICAL.                                       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDSP001.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-TRADE                   PIC X(20).
       01  WS-H-ORDER                   PIC X(16).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-SIDE                    PIC X(2).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-SYMBOL                  PIC X(10).
       01  WS-H-TDATE                   PIC X(10).
       01  WS-H-SDATE                   PIC X(10).
       01  WS-H-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-H-AVG                     PIC S9(9)V9(6) COMP-3.
       01  WS-H-PRIN                    PIC S9(13)V99 COMP-3.
       01  WS-H-AI                      PIC S9(11)V99 COMP-3.
       01  WS-H-COMM                    PIC S9(9)V99 COMP-3.
       01  WS-H-SECF                    PIC S9(7)V99 COMP-3.
       01  WS-H-TAF                     PIC S9(7)V99 COMP-3.
       01  WS-H-OTHER                   PIC S9(7)V99 COMP-3.
       01  WS-H-NET                     PIC S9(13)V99 COMP-3.
       01  WS-H-STATUS                  PIC X(2).
       01  WS-H-STAGE                   PIC X(3).
       01  WS-H-CONF                    PIC X(12).
       01  WS-H-REV                     PIC X(1).
       01  WS-H-ORIG                    PIC X(20).
       01  WS-H-ADV                     PIC X(8).
       01  WS-E-NET                     PIC -(12)9.99.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-TRADE-ID                   PIC X(20).
       01  P-ORDER-ID                   PIC X(16).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-SIDE                       PIC X(2).
       01  P-SECURITY-ID                PIC X(12).
       01  P-SYMBOL                     PIC X(10).
       01  P-TRADE-DATE                 PIC X(8).
       01  P-SETTLE-DATE                PIC X(8).
       01  P-FILLED-QTY                 PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
       01  P-AVG-PRICE                  PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  P-PRINCIPAL                  PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-ACCRUED-INT                PIC S9(11)V99
                                        SIGN LEADING SEPARATE.
       01  P-COMMISSION                 PIC S9(9)V99
                                        SIGN LEADING SEPARATE.
       01  P-SEC-FEE                    PIC S9(7)V99
                                        SIGN LEADING SEPARATE.
       01  P-TAF-FEE                    PIC S9(7)V99
                                        SIGN LEADING SEPARATE.
       01  P-OTHER-FEE                  PIC S9(7)V99
                                        SIGN LEADING SEPARATE.
       01  P-NET-AMOUNT                 PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-STATUS                     PIC X(2).
       01  P-STAGE                      PIC X(3).
       01  P-CONFIRM-NO                 PIC X(12).
       01  P-REVERSAL-IND               PIC X(1).
       01  P-ORIG-TRADE-ID              PIC X(20).
       01  P-ADVISOR-ID                 PIC X(8).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-TRADE-ID P-ORDER-ID
               P-ACCOUNT-NO P-SIDE P-SECURITY-ID P-SYMBOL P-TRADE-DATE
               P-SETTLE-DATE P-FILLED-QTY P-AVG-PRICE P-PRINCIPAL
               P-ACCRUED-INT P-COMMISSION P-SEC-FEE P-TAF-FEE
               P-OTHER-FEE P-NET-AMOUNT P-STATUS P-STAGE P-CONFIRM-NO
               P-REVERSAL-IND P-ORIG-TRADE-ID P-ADVISOR-ID
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-ORDER-ID P-ACCOUNT-NO P-SIDE P-SECURITY-ID
                          P-SYMBOL P-TRADE-DATE P-SETTLE-DATE P-STATUS
                          P-STAGE P-CONFIRM-NO P-REVERSAL-IND
                          P-ORIG-TRADE-ID P-ADVISOR-ID P-RESULT-MSG
           MOVE 0 TO P-FILLED-QTY P-AVG-PRICE P-PRINCIPAL P-ACCRUED-INT
                     P-COMMISSION P-SEC-FEE P-TAF-FEE P-OTHER-FEE
                     P-NET-AMOUNT
           MOVE '0000' TO P-RESULT-CODE
           IF P-TRADE-ID = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'TRDSP001 TRADE ID IS REQUIRED' TO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 2000-READ-TRADE
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       2000-READ-TRADE.
           MOVE P-TRADE-ID TO WS-H-TRADE
           EXEC SQL
               SELECT COALESCE(ORDER_ID, ' '), ACCOUNT_NO, SIDE,
                      SECURITY_ID, COALESCE(SYMBOL, ' '),
                      COALESCE(CAST(TRADE_DATE AS CHAR(10)), ' '),
                      COALESCE(CAST(SETTLE_DATE AS CHAR(10)), ' '),
                      COALESCE(FILLED_QTY, 0), COALESCE(AVG_PRICE, 0),
                      COALESCE(PRINCIPAL, 0), COALESCE(ACCRUED_INT, 0),
                      COALESCE(COMMISSION, 0), COALESCE(SEC_FEE, 0),
                      COALESCE(TAF_FEE, 0), COALESCE(OTHER_FEE, 0),
                      COALESCE(NET_AMOUNT, 0), STATUS,
                      COALESCE(STAGE, ' '), COALESCE(CONFIRM_NO, ' '),
                      COALESCE(REVERSAL_IND, ' '),
                      COALESCE(ORIG_TRADE_ID, ' '),
                      COALESCE(ADVISOR_ID, ' ')
                 INTO :WS-H-ORDER, :WS-H-ACCT, :WS-H-SIDE, :WS-H-SEC,
                      :WS-H-SYMBOL, :WS-H-TDATE, :WS-H-SDATE,
                      :WS-H-QTY, :WS-H-AVG, :WS-H-PRIN, :WS-H-AI,
                      :WS-H-COMM, :WS-H-SECF, :WS-H-TAF, :WS-H-OTHER,
                      :WS-H-NET, :WS-H-STATUS, :WS-H-STAGE,
                      :WS-H-CONF, :WS-H-REV, :WS-H-ORIG, :WS-H-ADV
                 FROM WCL_TRD.TRD_TRADE
                WHERE TRADE_ID = TRIM(:WS-H-TRADE)
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'TRDSP001 TRADE ' P-TRADE-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
           MOVE WS-H-ORDER  TO P-ORDER-ID
           MOVE WS-H-ACCT   TO P-ACCOUNT-NO
           MOVE WS-H-SIDE   TO P-SIDE
           MOVE WS-H-SEC    TO P-SECURITY-ID
           MOVE WS-H-SYMBOL TO P-SYMBOL
      *    YYYY-MM-DD FROM CAST(... AS CHAR(10)) -> YYYYMMDD
           IF WS-H-TDATE NOT = SPACES
               STRING WS-H-TDATE(1:4) WS-H-TDATE(6:2) WS-H-TDATE(9:2)
                   DELIMITED BY SIZE INTO P-TRADE-DATE
           END-IF
           IF WS-H-SDATE NOT = SPACES
               STRING WS-H-SDATE(1:4) WS-H-SDATE(6:2) WS-H-SDATE(9:2)
                   DELIMITED BY SIZE INTO P-SETTLE-DATE
           END-IF
           MOVE WS-H-QTY    TO P-FILLED-QTY
           MOVE WS-H-AVG    TO P-AVG-PRICE
           MOVE WS-H-PRIN   TO P-PRINCIPAL
           MOVE WS-H-AI     TO P-ACCRUED-INT
           MOVE WS-H-COMM   TO P-COMMISSION
           MOVE WS-H-SECF   TO P-SEC-FEE
           MOVE WS-H-TAF    TO P-TAF-FEE
           MOVE WS-H-OTHER  TO P-OTHER-FEE
           MOVE WS-H-NET    TO P-NET-AMOUNT
           MOVE WS-H-STATUS TO P-STATUS
           MOVE WS-H-STAGE  TO P-STAGE
           MOVE WS-H-CONF   TO P-CONFIRM-NO
           MOVE WS-H-REV    TO P-REVERSAL-IND
           MOVE WS-H-ORIG   TO P-ORIG-TRADE-ID
           MOVE WS-H-ADV    TO P-ADVISOR-ID
           MOVE WS-H-NET    TO WS-E-NET
           STRING 'TRADE ' FUNCTION TRIM(P-TRADE-ID) ' '
                  FUNCTION TRIM(WS-H-SIDE) ' '
                  FUNCTION TRIM(WS-H-SEC) ' NET '
                  FUNCTION TRIM(WS-E-NET) ' STATUS ' WS-H-STATUS
                  ' STAGE ' WS-H-STAGE
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
