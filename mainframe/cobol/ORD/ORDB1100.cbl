      *================================================================*
      * ORDB1100 - SUITABILITY ENGINE (REG BI CARE OBLIGATION)         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLED BY ORDB1000 (BATCH INTAKE) AND ORDSP001 (DB2 SP PATH).  *
      * EVALUATES ORD-BR-030..036 AND THE ORD-BR-038 OVERRIDE AND      *
      * RETURNS PA / WA / OV / FA, OR WH (WARNING NOT YET ACKNOWLEDGED)*
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDB1100.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-GAP                       PIC S9(3)  COMP.
       01  WS-HAS-FA                    PIC X(1).
       01  WS-HAS-WA                    PIC X(1).
       01  WS-DENOM                     PIC S9(13)V99 COMP-3.
       01  WS-PCT                       PIC S9(5)V9(6) COMP-3.
       01  WS-TURNOVER                  PIC S9(5)V9(6) COMP-3.
       01  WS-COSTRATIO                 PIC S9(5)V9(6) COMP-3.
       01  WS-MONTHS                    PIC S9(5)  COMP.
       01  WS-AS-OF                     PIC 9(8).
       01  WS-AS-OF-R REDEFINES WS-AS-OF.
           05  WS-AO-YYYY               PIC 9(4).
           05  WS-AO-MM                 PIC 9(2).
           05  WS-AO-DD                 PIC 9(2).
       01  WS-PROF                      PIC 9(8).
       01  WS-PROF-R REDEFINES WS-PROF.
           05  WS-PR-YYYY               PIC 9(4).
           05  WS-PR-MM                 PIC 9(2).
           05  WS-PR-DD                 PIC 9(2).
       01  WS-MAT                       PIC 9(8).
       01  WS-MAT-R REDEFINES WS-MAT.
           05  WS-MT-YYYY               PIC 9(4).
           05  WS-MT-MMDD               PIC 9(4).
       01  WS-RULE                      PIC X(8).
       01  WS-SEV                       PIC X(2).
       LINKAGE SECTION.
       COPY ORDCSUIT.
       PROCEDURE DIVISION USING ORD-SUIT-PARMS.
       0000-MAIN.
           MOVE 0      TO SU-HIT-CNT SU-CONC-PCT-POST
           MOVE SPACES TO SU-MESSAGE SU-REVIEW-QUEUE
           MOVE 'N'    TO WS-HAS-FA WS-HAS-WA
           PERFORM VARYING WS-GAP FROM 1 BY 1 UNTIL WS-GAP > 5
               MOVE SPACES TO SU-HIT(WS-GAP)
           END-PERFORM
           PERFORM 1000-RISK-MATCH
           PERFORM 2000-CONCENTRATION
           PERFORM 3000-OBJECTIVE
           IF SU-SIDE = 'B ' OR SU-SIDE = 'BC'
               PERFORM 4000-STALE-PROFILE
               PERFORM 5000-LIQUIDITY
               PERFORM 6000-AGE-HORIZON
           END-IF
           PERFORM 7000-EXCESSIVE-TRADING
           PERFORM 8000-DECIDE
           GOBACK.
      *----------------------------------------------------------------*
      *> RULE ORD-BR-030 RISK CLASS <= TOLERANCE + 1; GAP 2 WA; GAP>=3
      *> FA SOLICITED / WA UNSOLICITED WITH CLIENT ACKNOWLEDGEMENT
      *----------------------------------------------------------------*
       1000-RISK-MATCH.
           IF NOT (SU-SIDE = 'B ' OR SU-SIDE = 'BC')
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-GAP = SU-SEC-RISK-CLASS - SU-RISK-TOLERANCE
           EVALUATE TRUE
               WHEN WS-GAP >= 3 AND SU-SOLICITED = 'S'
                   MOVE 'ORDBR030' TO WS-RULE  MOVE 'FA' TO WS-SEV
                   PERFORM 9000-ADD-HIT
               WHEN WS-GAP >= 2
                   MOVE 'ORDBR030' TO WS-RULE  MOVE 'WA' TO WS-SEV
                   PERFORM 9000-ADD-HIT
           END-EVALUATE.
      *----------------------------------------------------------------*
      *> RULE ORD-BR-031 POST-TRADE ISSUER CONCENTRATION. A BUY MOVES
      *> CASH INTO SECURITIES SO THE NET CASH CHANGE TO ACCOUNT MV IS 0.
      *----------------------------------------------------------------*
       2000-CONCENTRATION.
           IF NOT (SU-SIDE = 'B ' OR SU-SIDE = 'BC')
              OR SU-ACCOUNT-MV <= 0
               EXIT PARAGRAPH
           END-IF
           MOVE SU-ACCOUNT-MV TO WS-DENOM
           COMPUTE WS-PCT ROUNDED =
               (SU-ISSUER-MV + SU-EST-PRINCIPAL) * 100 / WS-DENOM
           COMPUTE SU-CONC-PCT-POST ROUNDED = WS-PCT
           IF SU-CONC-EXEMPT = 'Y'
               EXIT PARAGRAPH
           END-IF
           EVALUATE TRUE
               WHEN WS-PCT > 50
                   MOVE 'ORDBR031' TO WS-RULE  MOVE 'FA' TO WS-SEV
                   PERFORM 9000-ADD-HIT
               WHEN WS-PCT > 35 AND SU-SOLICITED = 'S'
                   MOVE 'ORDBR031' TO WS-RULE  MOVE 'FA' TO WS-SEV
                   PERFORM 9000-ADD-HIT
               WHEN WS-PCT > 20
                   MOVE 'ORDBR031' TO WS-RULE  MOVE 'WA' TO WS-SEV
                   PERFORM 9000-ADD-HIT
           END-EVALUATE.
      *> RULE ORD-BR-032 INCOME/PRESERVATION VS LEVERAGED/INVERSE/PENNY
       3000-OBJECTIVE.
           IF NOT (SU-SIDE = 'B ' OR SU-SIDE = 'BC')
               EXIT PARAGRAPH
           END-IF
           IF (SU-OBJECTIVE = 'INCOME' OR SU-OBJECTIVE = 'PRESERVATION')
              AND (SU-SEC-SUB-TYPE = 'LEVERAGED-ET' OR
                   SU-SEC-SUB-TYPE = 'INVERSE-ETF' OR
                   SU-SEC-SUB-TYPE = 'PENNY')
               MOVE 'ORDBR032' TO WS-RULE
               IF SU-SOLICITED = 'S'
                   MOVE 'FA' TO WS-SEV
               ELSE
                   MOVE 'WA' TO WS-SEV
               END-IF
               PERFORM 9000-ADD-HIT
           END-IF.
      *> RULE ORD-BR-033 PROFILE OLDER THAN 36 MONTHS (CLI-BR-024)
       4000-STALE-PROFILE.
           IF SU-SOLICITED NOT = 'S'
               EXIT PARAGRAPH
           END-IF
           MOVE SU-AS-OF-DATE   TO WS-AS-OF
           MOVE SU-PROFILE-DATE TO WS-PROF
           COMPUTE WS-MONTHS = (WS-AO-YYYY - WS-PR-YYYY) * 12
                             + (WS-AO-MM - WS-PR-MM)
           IF WS-AO-DD < WS-PR-DD
               SUBTRACT 1 FROM WS-MONTHS
           END-IF
           IF WS-MONTHS >= 36
               MOVE 'ORDBR033' TO WS-RULE  MOVE 'WA' TO WS-SEV
               PERFORM 9000-ADD-HIT
           END-IF.
      *> RULE ORD-BR-034 HIGH LIQUIDITY NEED AND POST-TRADE CASH < 5%
       5000-LIQUIDITY.
           IF SU-LIQUIDITY-NEED = 'HIGH' AND SU-ACCOUNT-MV > 0
              AND SU-CASH-AFTER * 100 < SU-ACCOUNT-MV * 5
               MOVE 'ORDBR034' TO WS-RULE  MOVE 'WA' TO WS-SEV
               PERFORM 9000-ADD-HIT
           END-IF.
      *> RULE ORD-BR-035 AGE >= 75, HORIZON < 3Y, BOND MATURING > 10Y
       6000-AGE-HORIZON.
           IF SU-CLIENT-AGE >= 75 AND SU-TIME-HORIZON < 3
              AND SU-MATURITY-DATE > 0
               MOVE SU-AS-OF-DATE    TO WS-AS-OF
               MOVE SU-MATURITY-DATE TO WS-MAT
               IF WS-MT-YYYY - WS-AO-YYYY > 10 OR
                  (WS-MT-YYYY - WS-AO-YYYY = 10 AND
                   WS-MT-MMDD > WS-AS-OF(5:4))
                   MOVE 'ORDBR035' TO WS-RULE  MOVE 'WA' TO WS-SEV
                   PERFORM 9000-ADD-HIT
               END-IF
           END-IF.
      *----------------------------------------------------------------*
      *> RULE ORD-BR-036 TURNOVER > 4.0 OR COST/EQUITY > 15% -> WA AND
      *> SUPERVISOR QUEUE; > 6.0 OR > 20% -> FA WHEN SOLICITED
      *----------------------------------------------------------------*
       7000-EXCESSIVE-TRADING.
           IF SU-AVG-EQUITY-12M <= 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-TURNOVER ROUNDED =
               (SU-PURCHASES-12M +
                FUNCTION MAX(SU-EST-PRINCIPAL 0)) / SU-AVG-EQUITY-12M
           IF NOT (SU-SIDE = 'B ' OR SU-SIDE = 'BC')
               COMPUTE WS-TURNOVER ROUNDED =
                   SU-PURCHASES-12M / SU-AVG-EQUITY-12M
           END-IF
           COMPUTE WS-COSTRATIO ROUNDED =
               SU-COSTS-12M * 100 / SU-AVG-EQUITY-12M
           EVALUATE TRUE
               WHEN (WS-TURNOVER > 6 OR WS-COSTRATIO > 20)
                    AND SU-SOLICITED = 'S'
                   MOVE 'ORDBR036' TO WS-RULE  MOVE 'FA' TO WS-SEV
                   PERFORM 9000-ADD-HIT
                   MOVE 'Y' TO SU-REVIEW-QUEUE
               WHEN WS-TURNOVER > 4 OR WS-COSTRATIO > 15
                   MOVE 'ORDBR036' TO WS-RULE  MOVE 'WA' TO WS-SEV
                   PERFORM 9000-ADD-HIT
                   MOVE 'Y' TO SU-REVIEW-QUEUE
           END-EVALUATE.
      *----------------------------------------------------------------*
      *> RULE ORD-BR-038 OVERRIDE NEEDS ROLE ORD-SUP AND A DIFFERENT
      *> USER FROM THE ENTERING ADVISOR (SOD-03)
      *----------------------------------------------------------------*
       8000-DECIDE.
           EVALUATE TRUE
               WHEN WS-HAS-FA = 'Y'
                   IF SU-OVERRIDE-BY NOT = SPACES AND
                      SU-OVERRIDE-ROLE = 'ORD-SUP' AND
                      SU-OVERRIDE-BY NOT = SU-ENTERED-BY
                       MOVE 'OV' TO SU-RESULT
                       MOVE 'OVERRIDDEN BY SUPERVISOR' TO SU-MESSAGE
                   ELSE
                       MOVE 'FA' TO SU-RESULT
                       IF SU-OVERRIDE-BY NOT = SPACES
                           MOVE 'SOD-03 OVERRIDE REJECTED'
                             TO SU-MESSAGE
                       ELSE
                           STRING 'SUITABILITY FAIL ' SU-HIT-RULE(1)
                               DELIMITED BY SIZE INTO SU-MESSAGE
                       END-IF
                   END-IF
               WHEN WS-HAS-WA = 'Y'
                   IF SU-WARN-ACK = 'Y'
                       MOVE 'WA' TO SU-RESULT
                   ELSE
                       MOVE 'WH' TO SU-RESULT
                       STRING 'WARNING NOT ACKNOWLEDGED ' SU-HIT-RULE(1)
                           DELIMITED BY SIZE INTO SU-MESSAGE
                   END-IF
               WHEN OTHER
                   MOVE 'PA' TO SU-RESULT
           END-EVALUATE.
       9000-ADD-HIT.
           IF WS-SEV = 'FA'
               MOVE 'Y' TO WS-HAS-FA
           ELSE
               MOVE 'Y' TO WS-HAS-WA
           END-IF
           IF SU-HIT-CNT < 5
               ADD 1 TO SU-HIT-CNT
               MOVE WS-RULE TO SU-HIT-RULE(SU-HIT-CNT)
               MOVE WS-SEV  TO SU-HIT-SEVERITY(SU-HIT-CNT)
           END-IF.
