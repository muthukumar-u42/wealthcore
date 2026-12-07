      *================================================================*
      * PROGRAM : RSKU1110                                             *
      * TITLE   : SECURITY MARGIN REQUIREMENT PERCENT                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * GIVEN THE SECURITY, THE SIDE, ITS SHARE OF THE ACCOUNT LONG MV *
      * AND ANY RISK-MANAGER OVERRIDE (RSK_SEC_REQ) RETURNS THE REG T  *
      * INITIAL, FINRA 4210 MAINTENANCE AND HOUSE PERCENTS, THE        *
      * APPLIED PERCENT = MAX(FINRA, HOUSE), THE SHORT PER-SHARE       *
      * MINIMUM AND THE REASON OF THE BINDING HOUSE RULE.              *
      *  LONG EQUITY / ETF / FUND (RSK-BR-001/002/003):                *
      *   NON-MARGINABLE (FLAG N, PRICE < 5.00, HALTED) 100 / 100 / 100*
      *   ELSE REG T 50, FINRA 25, HOUSE 30 (BASE);                    *
      *   LEVERAGED ETF: FINRA = HOUSE = 25 X FACTOR (OVERRIDE FACTOR, *
      *   DEFAULT 2.0), REG T = MAX(50, FINRA) (LEVETF);               *
      *   CONCENTRATION > 30% OF ACCOUNT LONG MV -> HOUSE 40 (CONC30), *
      *   > 50% -> 50 (CONC50).                                        *
      *  LONG DEBT: INVESTMENT GRADE (RISK CLASS 1-3) 10, HIGH YIELD   *
      *   (4-5) 20, ALL THREE PERCENTS (IGBOND / HYBOND).              *
      *  SHORT (RSK-BR-002): PRICE < 5.00 -> 100% AND 2.50 / SHARE     *
      *   (SHORTLO), ELSE 30% AND 5.00 / SHARE (SHORT); REG T 50.      *
      *  OVERRIDE: RAISES ANY PERCENT, NEVER LOWERS (REASON = OVERRIDE *
      *   REASON WHEN IT BINDS THE HOUSE PERCENT).                     *
      * RULES: RSK-BR-001, RSK-BR-002, RSK-BR-003, RSK-BR-040          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RSKU1110.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-LEVERAGE                  PIC 9(1)V9.
       01  WS-LEV-PCT                   PIC S9(5)V99 COMP-3.
       LINKAGE SECTION.
       COPY RSKCU110.
       PROCEDURE DIVISION USING RSK-U1110-AREA.
       0000-MAIN.
           MOVE 0 TO RU-PER-SHARE
           IF RU-SIDE = 'S'
               PERFORM 3000-SHORT
           ELSE
               IF RU-ASSET-CLASS = 'CB' OR RU-ASSET-CLASS = 'TS'
                   PERFORM 2000-DEBT
               ELSE
                   PERFORM 1000-EQUITY
               END-IF
           END-IF
           PERFORM 4000-OVERRIDE
           IF RU-MAINT-PCT > RU-HOUSE-PCT
               MOVE RU-MAINT-PCT TO RU-APPLIED-PCT
           ELSE
               MOVE RU-HOUSE-PCT TO RU-APPLIED-PCT
           END-IF
           GOBACK.
      *> RULE RSK-BR-001 / 002 / 003 LONG EQUITY
       1000-EQUITY.
           IF RU-MARGINABLE = 'N' OR RU-PRICE < 5.00
              OR RU-SEC-STATUS = 'HALTED'
               MOVE 100 TO RU-INIT-PCT RU-MAINT-PCT RU-HOUSE-PCT
               MOVE 'NONMRG' TO RU-REASON
               EXIT PARAGRAPH
           END-IF
           MOVE 50 TO RU-INIT-PCT
           MOVE 25 TO RU-MAINT-PCT
           MOVE 30 TO RU-HOUSE-PCT
           MOVE 'BASE' TO RU-REASON
           IF RU-SUB-TYPE = 'LEVERAGED-ET'
               MOVE 2.0 TO WS-LEVERAGE
               IF RU-SQ-FOUND = 'Y' AND RU-SQ-LEVERAGE > 0
                   MOVE RU-SQ-LEVERAGE TO WS-LEVERAGE
               END-IF
               COMPUTE WS-LEV-PCT = 25 * WS-LEVERAGE
               IF WS-LEV-PCT > 100
                   MOVE 100 TO WS-LEV-PCT
               END-IF
               MOVE WS-LEV-PCT TO RU-MAINT-PCT
               IF WS-LEV-PCT > RU-HOUSE-PCT
                   MOVE WS-LEV-PCT TO RU-HOUSE-PCT
               END-IF
               IF WS-LEV-PCT > RU-INIT-PCT
                   MOVE WS-LEV-PCT TO RU-INIT-PCT
               END-IF
               MOVE 'LEVETF' TO RU-REASON
           END-IF
      *> RULE RSK-BR-040 ACCOUNT ISSUER CONCENTRATION ADD-ON
           EVALUATE TRUE
               WHEN RU-CONC-PCT > 50 AND RU-HOUSE-PCT < 50
                   MOVE 50 TO RU-HOUSE-PCT
                   MOVE 'CONC50' TO RU-REASON
               WHEN RU-CONC-PCT > 30 AND RU-HOUSE-PCT < 40
                   MOVE 40 TO RU-HOUSE-PCT
                   MOVE 'CONC30' TO RU-REASON
               WHEN OTHER
                   CONTINUE
           END-EVALUATE.
      *> RULE RSK-BR-003 CORPORATE BONDS IG 10% / HIGH YIELD 20%
       2000-DEBT.
           IF RU-RISK-CLASS > 3
               MOVE 20 TO RU-INIT-PCT RU-MAINT-PCT RU-HOUSE-PCT
               MOVE 'HYBOND' TO RU-REASON
           ELSE
               MOVE 10 TO RU-INIT-PCT RU-MAINT-PCT RU-HOUSE-PCT
               MOVE 'IGBOND' TO RU-REASON
           END-IF.
      *> RULE RSK-BR-002 SHORT EQUITY MAINTENANCE
       3000-SHORT.
           MOVE 50 TO RU-INIT-PCT
           IF RU-PRICE < 5.00
               MOVE 100 TO RU-MAINT-PCT RU-HOUSE-PCT
               MOVE 2.50 TO RU-PER-SHARE
               MOVE 'SHORTLO' TO RU-REASON
           ELSE
               MOVE 30 TO RU-MAINT-PCT RU-HOUSE-PCT
               MOVE 5.00 TO RU-PER-SHARE
               MOVE 'SHORT' TO RU-REASON
           END-IF.
      *> RULE RSK-BR-003 RISK-MANAGER OVERRIDE RAISES, NEVER LOWERS
       4000-OVERRIDE.
           IF RU-SQ-FOUND NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           IF RU-SQ-INIT-PCT > RU-INIT-PCT
               MOVE RU-SQ-INIT-PCT TO RU-INIT-PCT
           END-IF
           IF RU-SQ-MAINT-PCT > RU-MAINT-PCT
               MOVE RU-SQ-MAINT-PCT TO RU-MAINT-PCT
           END-IF
           IF RU-SQ-HOUSE-PCT > RU-HOUSE-PCT
               MOVE RU-SQ-HOUSE-PCT TO RU-HOUSE-PCT
               MOVE RU-SQ-REASON TO RU-REASON
               IF RU-SQ-REASON = SPACES
                   MOVE 'SECREQ' TO RU-REASON
               END-IF
           END-IF.
