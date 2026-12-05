      *================================================================*
      * CSHPSBAL - CSH BALANCE READ + AVAILABLE CASH (SP PROC COPY)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * USED BY CSHSP001 / CSHSP002. NEEDS SQLCA, WCSPWS, THE WS-H-*   *
      * HOST VARIABLES (INLINE IN EACH SP) AND                        *
      * P-RESULT-CODE / P-RESULT-MSG. SET WS-H-ACCT, WS-H-ASOF (BLANK = *
      * LATEST) AND PERFORM 2000-READ-BALANCE: WS-FOUND Y/N, 1404 WHEN  *
      * THE ACCOUNT DOES NOT EXIST.                                     *
      *================================================================*
       2000-READ-BALANCE.
           MOVE 'N' TO WS-FOUND
           EXEC SQL
               SELECT STATUS, ACCT_TYPE
                 INTO :WS-H-ACCT-STATUS, :WS-H-ACCT-TYPE
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'CSH ACCOUNT ' WS-H-ACCT ' NOT FOUND'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-ASOF = SPACES
               MOVE '99991231' TO WS-H-ASOF
           END-IF
           EXEC SQL
               SELECT TO_CHAR(BUS_DATE, 'YYYY-MM-DD'),
                      COALESCE(CASH_BAL, 0), COALESCE(SWEEP_BAL, 0),
                      COALESCE(MARGIN_BAL, 0), COALESCE(SHORT_BAL, 0),
                      COALESCE(PENDING_CREDIT, 0),
                      COALESCE(PENDING_DEBIT, 0)
                 INTO :WS-H-BUS-DATE, :WS-H-CASH, :WS-H-SWEEP,
                      :WS-H-MARGIN, :WS-H-SHORT, :WS-H-PEND-CR,
                      :WS-H-PEND-DR
                 FROM WCL_CSH.CSH_BALANCE
                WHERE ACCOUNT_NO = :WS-H-ACCT
                  AND BUS_DATE <= TO_DATE(:WS-H-ASOF, 'YYYYMMDD')
                ORDER BY BUS_DATE DESC
                LIMIT 1
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
      *> AN ACCOUNT WITH NO CASH HISTORY HAS ZERO IN EVERY BUCKET
                   MOVE SPACES TO WS-H-BUS-DATE
                   MOVE 0 TO WS-H-CASH WS-H-SWEEP WS-H-MARGIN
                             WS-H-SHORT WS-H-PEND-CR WS-H-PEND-DR
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
           MOVE 'Y' TO WS-FOUND
      *> RULE CSH-BR-001 AVAILABLE = SETTLED CASH + SWEEP - PENDING
      *> DEBITS; PENDING CREDITS (UNSETTLED SALES) ADD NOTHING.
      *> RULE CSH-BR-022 THE SHORT BUCKET IS NEVER AVAILABLE.
           COMPUTE WS-AVAILABLE = WS-H-SWEEP - WS-H-PEND-DR
           IF WS-H-CASH > 0
               ADD WS-H-CASH TO WS-AVAILABLE
           END-IF
           IF WS-AVAILABLE < 0
               MOVE 0 TO WS-AVAILABLE
           END-IF.
