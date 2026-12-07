      *================================================================*
      * ORDCPSUI - ONLINE SUITABILITY (PROCEDURE): READS THE ORDB1100  *
      *            INPUTS FROM PG AND CALLS THE SAME ENGINE AS THE     *
      *            BATCH INTAKE ORDB1000 (WC-SP-005)                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * NEEDS ORDCSP01 (P-*), ORDCSHVR AND 9000-SQL-ERROR.             *
      * PROFILE: ACCOUNT-LEVEL COLUMNS OF WCL_CLI.CLI_ACCOUNT (SAME AS *
      *   CLICACCT). NO TOLERANCE = FIRM DEFAULT 3; NO PROFILE DATE =  *
      *   STALE (ORD-BR-033 WARNS ON A SOLICITED BUY).                 *
      * PRICE : LIMIT FOR LM, ELSE THE LATEST USABLE WCL_REF.REF_PRICE *
      *   (VIEW REF_PRICE_LATEST); PRINCIPAL = QTY X PRICE.            *
      * MV    : WCL_POS.POS_POSITION X LATEST USABLE PRICE (ACCOUNT    *
      *   AND SAME ISSUER). WITH NO POSITIONS ACCOUNT MV IS 0 AND      *
      *   ORDB1100 SKIPS ORD-BR-031 / ORD-BR-034.                      *
      * CASH  : LATEST WCL_CSH.CSH_BALANCE CASH + SWEEP.               *
      * OUT   : ORD-SUIT-PARMS (SU-RESULT PA / WH / FA, HITS),         *
      *   WS-S-RULES = HIT RULE IDS ('ORD-BR-030 ORD-BR-032'),         *
      *   WS-S-RULE-ID / WS-S-RULE-CODE = FIRST HIT (ORD-BR-030 / 1030)*
      *================================================================*
       2500-SUITABILITY.
           INITIALIZE ORD-SUIT-PARMS
           MOVE P-ACCOUNT-NO TO WS-S-ACCT
           MOVE P-SECURITY-ID TO WS-S-SEC
           EXEC SQL
               SELECT COALESCE(RISK_TOLERANCE, 3),
                      COALESCE(OBJECTIVE, ' '),
                      COALESCE(TIME_HORIZON, 0),
                      COALESCE(LIQUIDITY_NEED, ' '),
                      COALESCE(CONC_EXEMPT, 'N'),
                      COALESCE(CAST(PROFILE_DATE AS CHAR(10)),
                               '0001-01-01'),
                      COALESCE(CLIENT_AGE, 0),
                      COALESCE(AVG_EQUITY_12M, 0),
                      COALESCE(PURCHASES_12M, 0),
                      COALESCE(COSTS_12M, 0)
                 INTO :WS-S-TOL, :WS-S-OBJ, :WS-S-HORIZON, :WS-S-LIQ,
                      :WS-S-CONC, :WS-S-PROF, :WS-S-AGE, :WS-S-AVG-EQ,
                      :WS-S-PURCH, :WS-S-COSTS
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :WS-S-ACCT
                LIMIT 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COALESCE(RISK_CLASS, 0),
                      COALESCE(SUB_TYPE, ' '),
                      COALESCE(ASSET_CLASS, ' '),
                      COALESCE(ISSUER_ID, ' '),
                      COALESCE(CAST(B.MATURITY_DATE AS CHAR(10)),
                               '0001-01-01'),
                      COALESCE(L.PRICE, 0)
                 INTO :WS-S-CLASS, :WS-S-SUBTYPE, :WS-S-ASSET,
                      :WS-S-ISSUER, :WS-S-MAT, :WS-S-LAST
                 FROM WCL_REF.REF_SECURITY S
                 LEFT JOIN WCL_REF.REF_PRICE_LATEST L
                   ON L.SECURITY_ID = S.SECURITY_ID
                 LEFT JOIN WCL_REF.REF_BOND_TERMS B
                   ON B.SECURITY_ID = S.SECURITY_ID
                WHERE S.SECURITY_ID = :WS-S-SEC
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *> HOLDINGS MARKET VALUE AT THE LATEST USABLE PRICE (ORD-BR-031)
           EXEC SQL
               SELECT COALESCE(SUM(P.TD_QTY * COALESCE(L.PRICE, 0)), 0)
                 INTO :WS-S-ACCT-MV
                 FROM WCL_POS.POS_POSITION P
                 LEFT JOIN WCL_REF.REF_PRICE_LATEST L
                   ON L.SECURITY_ID = P.SECURITY_ID
                WHERE P.ACCOUNT_NO = :WS-S-ACCT
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *> SAME-ISSUER EXPOSURE FOR ORD-BR-034 (SEPARATE STATEMENT: GIXPP
      *> MISMAPS A CASE WITH A HOST VARIABLE INSIDE THE SELECT LIST)
           EXEC SQL
               SELECT COALESCE(SUM(P.TD_QTY * COALESCE(L.PRICE, 0)), 0)
                 INTO :WS-S-ISSUER-MV
                 FROM WCL_POS.POS_POSITION P
                 JOIN WCL_REF.REF_SECURITY S
                   ON S.SECURITY_ID = P.SECURITY_ID
                 LEFT JOIN WCL_REF.REF_PRICE_LATEST L
                   ON L.SECURITY_ID = P.SECURITY_ID
                WHERE P.ACCOUNT_NO = :WS-S-ACCT
                  AND S.ISSUER_ID = :WS-S-ISSUER
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT CASH_BAL + COALESCE(SWEEP_BAL, 0)
                 INTO :WS-S-CASH
                 FROM WCL_CSH.CSH_BALANCE_LATEST
                WHERE ACCOUNT_NO = :WS-S-ACCT
           END-EXEC
           IF SQLCODE = 100
               MOVE 0 TO WS-S-CASH
           ELSE IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF END-IF
           IF P-ORDER-TYPE = 'LM' AND P-LIMIT-PX > 0
               MOVE P-LIMIT-PX TO WS-S-PRICE
           ELSE
               MOVE WS-S-LAST TO WS-S-PRICE
           END-IF
           COMPUTE WS-S-PRINCIPAL ROUNDED = P-QTY * WS-S-PRICE
           MOVE FUNCTION CURRENT-DATE TO WS-S-TODAY
           MOVE P-SOLICITED     TO SU-SOLICITED
           MOVE P-SIDE          TO SU-SIDE
           MOVE 'N'             TO SU-WARN-ACK
           MOVE P-ENTERED-BY    TO SU-ENTERED-BY
           MOVE WS-S-TOL        TO SU-RISK-TOLERANCE
           MOVE WS-S-CLASS      TO SU-SEC-RISK-CLASS
           MOVE WS-S-OBJ        TO SU-OBJECTIVE
           MOVE WS-S-SUBTYPE    TO SU-SEC-SUB-TYPE
           MOVE WS-S-ASSET      TO SU-ASSET-CLASS
           STRING WS-S-PROF(1:4) WS-S-PROF(6:2) WS-S-PROF(9:2)
                  DELIMITED BY SIZE INTO SU-PROFILE-DATE
           MOVE WS-S-TODAY(1:8) TO SU-AS-OF-DATE
           MOVE WS-S-LIQ        TO SU-LIQUIDITY-NEED
           MOVE WS-S-AGE        TO SU-CLIENT-AGE
           MOVE WS-S-HORIZON    TO SU-TIME-HORIZON
           IF WS-S-MAT(1:4) = '0001'
               MOVE 0 TO SU-MATURITY-DATE
           ELSE
               STRING WS-S-MAT(1:4) WS-S-MAT(6:2) WS-S-MAT(9:2)
                      DELIMITED BY SIZE INTO SU-MATURITY-DATE
           END-IF
           MOVE WS-S-CONC       TO SU-CONC-EXEMPT
           MOVE WS-S-ISSUER-MV  TO SU-ISSUER-MV
           MOVE WS-S-ACCT-MV    TO SU-ACCOUNT-MV
           MOVE WS-S-PRINCIPAL  TO SU-EST-PRINCIPAL
           IF P-SIDE = 'B ' OR P-SIDE = 'BC'
               COMPUTE SU-CASH-AFTER = WS-S-CASH - WS-S-PRINCIPAL
           ELSE
               COMPUTE SU-CASH-AFTER = WS-S-CASH + WS-S-PRINCIPAL
           END-IF
           MOVE WS-S-AVG-EQ     TO SU-AVG-EQUITY-12M
           MOVE WS-S-PURCH      TO SU-PURCHASES-12M
           MOVE WS-S-COSTS      TO SU-COSTS-12M
           CALL 'ORDB1100' USING ORD-SUIT-PARMS
           PERFORM 2550-RULE-LIST.
      *> SUITABILITY HIT 'ORDBR030' IS RULE ID ORD-BR-030 / CODE 1030
       2550-RULE-LIST.
           MOVE SPACES TO WS-S-RULES WS-S-RULE-ID WS-S-RULE-CODE
           MOVE 1 TO WS-S-PTR
           PERFORM VARYING WS-S-I FROM 1 BY 1
                   UNTIL WS-S-I > SU-HIT-CNT OR WS-S-I > 5
               STRING 'ORD-BR-' SU-HIT-RULE(WS-S-I)(6:3) ' '
                      DELIMITED BY SIZE INTO WS-S-RULES
                      WITH POINTER WS-S-PTR
           END-PERFORM
      *> THE REPORTED RULE IS THE FIRST FAILING HIT ON FA, ELSE THE
      *> FIRST HIT
           PERFORM VARYING WS-S-I FROM 1 BY 1
                   UNTIL WS-S-I > SU-HIT-CNT OR WS-S-I > 5
                      OR WS-S-RULE-ID NOT = SPACES
               IF SU-RESULT NOT = 'FA'
                  OR SU-HIT-SEVERITY(WS-S-I) = 'FA'
                   STRING 'ORD-BR-' SU-HIT-RULE(WS-S-I)(6:3)
                          DELIMITED BY SIZE INTO WS-S-RULE-ID
                   STRING '1' SU-HIT-RULE(WS-S-I)(6:3)
                          DELIMITED BY SIZE INTO WS-S-RULE-CODE
               END-IF
           END-PERFORM.
