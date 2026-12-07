      *================================================================*
      * TRDSP006 - TRADE CHARGES WHAT-IF (TRD-BR-030..037)             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR WORKSTATION / ORDER TICKET (PRE-TRADE COST).  *
      * IN  : REQUEST ID, ACCOUNT, SECURITY, SIDE B/S, QUANTITY (FACE  *
      *       FOR BONDS), PRICE, ACCRUED INTEREST, TRADE DATE, SCHEDULE*
      *       OVERRIDE (BLANK = EQ-STD-0 / FI-STD-0 BY ASSET CLASS),   *
      *       E-DELIVERY Y/N, HOUSEHOLD AUM.                           *
      * OUT : PRINCIPAL, COMMISSION, SEC FEE, TAF, HANDLING, NET,      *
      *       WAIVER CODE, SCHEDULE USED, ASSET CLASS.                 *
      * THE SAME RULES AS THE BOOKING CHAIN (FEEU1300, TRDU2310/2320), *
      * WITH THE SCHEDULE FROM WCL_FEE.FEE_SCHEDULE / FEE_TIER AND THE *
      * RATES FROM WCL_REF.REF_REG_PARAM EFFECTIVE ON THE TRADE DATE.  *
      * NOTHING IS WRITTEN (READ-ONLY, ENDS WITH ROLLBACK).            *
      * RESULT : 0000 COMPUTED; 1001 BAD INPUT; 1404 ACCOUNT, SECURITY,*
      *          SCHEDULE OR PARAMETER NOT FOUND; 8XXX TECHNICAL.      *
      * RULES  : TRD-BR-011, TRD-BR-030..034, TRD-BR-036, TRD-BR-037,  *
      *          WC-SP-002, WC-SP-005                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDSP006.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-ATYPE                   PIC X(2).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-ACLASS                  PIC X(2).
       01  WS-H-MULT                    PIC S9(5)V9(6) COMP-3.
       01  WS-H-SCHED                   PIC X(8).
       01  WS-H-METHOD                  PIC X(4).
       01  WS-H-MIN                     PIC S9(9)V99 COMP-3.
       01  WS-H-MAX                     PIC S9(9)V99 COMP-3.
       01  WS-H-PER-K                   PIC S9(7)V99 COMP-3.
       01  WS-H-DATE                    PIC X(10).
       01  WS-H-PARAM                   PIC X(20).
       01  WS-H-VALUE                   PIC S9(9)V9(8) COMP-3.
       01  WS-H-FROM                    PIC S9(13)V99 COMP-3.
       01  WS-H-TO                      PIC S9(13)V99 COMP-3.
       01  WS-H-RATE                    PIC S9(3)V9(8) COMP-3.
       01  WS-PRIN                      PIC S9(13)V99 COMP-3.
       01  WS-COMM                      PIC S9(9)V99 COMP-3.
       01  WS-COMM-RAW                  PIC S9(11)V9(10) COMP-3.
       01  WS-SLICE                     PIC S9(13)V99 COMP-3.
       01  WS-TOP                       PIC S9(13)V99 COMP-3.
       01  WS-RAW                       PIC S9(11)V9(10) COMP-3.
       01  WS-SEC-FEE                   PIC S9(7)V99 COMP-3.
       01  WS-TAF                       PIC S9(7)V99 COMP-3.
       01  WS-HAND                      PIC S9(7)V99 COMP-3.
       01  WS-NET                       PIC S9(13)V99 COMP-3.
       01  WS-CEIL                      PIC S9(11)V99 COMP-3.
       01  WS-TIER-EOF                  PIC X(1).
       01  WS-COVERED                   PIC X(1).
       01  WS-BOND                      PIC X(1).
       01  WS-E-RATE                    PIC Z9.99999999.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-SECURITY-ID                PIC X(12).
       01  P-SIDE                       PIC X(2).
       01  P-QUANTITY                   PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
       01  P-PRICE                      PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  P-ACCRUED                    PIC S9(11)V99
                                        SIGN LEADING SEPARATE.
       01  P-TRADE-DATE                 PIC X(8).
       01  P-SCHED-ID                   PIC X(8).
       01  P-EDELIVERY                  PIC X(1).
       01  P-HH-AUM                     PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-PRINCIPAL                  PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-COMMISSION                 PIC S9(9)V99
                                        SIGN LEADING SEPARATE.
       01  P-SEC-FEE                    PIC S9(7)V99
                                        SIGN LEADING SEPARATE.
       01  P-TAF-FEE                    PIC S9(7)V99
                                        SIGN LEADING SEPARATE.
       01  P-HANDLING                   PIC S9(7)V99
                                        SIGN LEADING SEPARATE.
       01  P-NET-AMOUNT                 PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-WAIVER-CD                  PIC X(2).
       01  P-SCHED-USED                 PIC X(8).
       01  P-ASSET-CLASS                PIC X(2).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO
               P-SECURITY-ID P-SIDE P-QUANTITY P-PRICE P-ACCRUED
               P-TRADE-DATE P-SCHED-ID P-EDELIVERY P-HH-AUM
               P-PRINCIPAL P-COMMISSION P-SEC-FEE P-TAF-FEE
               P-HANDLING P-NET-AMOUNT P-WAIVER-CD P-SCHED-USED
               P-ASSET-CLASS P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-WAIVER-CD P-SCHED-USED
                          P-ASSET-CLASS
           MOVE 0 TO P-PRINCIPAL P-COMMISSION P-SEC-FEE P-TAF-FEE
                     P-HANDLING P-NET-AMOUNT
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2100-LOOKUPS
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-PRINCIPAL
               PERFORM 4000-COMMISSION
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 5000-REG-FEES
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 6000-HANDLING
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 7000-NET
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           GOBACK.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-ACCOUNT-NO = SPACES OR P-SECURITY-ID = SPACES
                   MOVE 'TRDSP006 ACCOUNT AND SECURITY ARE REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-SIDE NOT = 'B' AND P-SIDE NOT = 'S'
                   MOVE 'TRDSP006 SIDE MUST BE B OR S' TO P-RESULT-MSG
               WHEN P-QUANTITY NOT > 0 OR P-PRICE NOT > 0
                   MOVE 'TRDSP006 QUANTITY AND PRICE MUST BE POSITIVE'
                     TO P-RESULT-MSG
               WHEN P-ACCRUED < 0 OR P-HH-AUM < 0
                   MOVE 'TRDSP006 ACCRUED INTEREST / AUM NEGATIVE'
                     TO P-RESULT-MSG
               WHEN P-TRADE-DATE IS NOT NUMERIC
                   MOVE 'TRDSP006 TRADE DATE MUST BE YYYYMMDD'
                     TO P-RESULT-MSG
               WHEN P-EDELIVERY NOT = 'Y' AND P-EDELIVERY NOT = 'N'
                   MOVE 'TRDSP006 E-DELIVERY MUST BE Y OR N'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF
           STRING P-TRADE-DATE(1:4) '-' P-TRADE-DATE(5:2) '-'
                  P-TRADE-DATE(7:2) DELIMITED BY SIZE INTO WS-H-DATE.
       2100-LOOKUPS.
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           EXEC SQL
               SELECT COALESCE(ACCT_TYPE, '  ') INTO :WS-H-ATYPE
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :WS-H-ACCT
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'TRDSP006 ACCOUNT ' P-ACCOUNT-NO ' NOT FOUND'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE P-SECURITY-ID TO WS-H-SEC
           EXEC SQL
               SELECT COALESCE(ASSET_CLASS, '  '),
                      CAST(COALESCE(NULLIF(TRIM(PRICE_MULT), ''), '1')
                           AS NUMERIC(11,6))
                 INTO :WS-H-ACLASS, :WS-H-MULT
                 FROM WCL_REF.REF_SECURITY
                WHERE SECURITY_ID = :WS-H-SEC
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'TRDSP006 SECURITY ' P-SECURITY-ID ' NOT FOUND'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ACLASS TO P-ASSET-CLASS
      *    BONDS: CORPORATE / MUNI / AGENCY (CB, MB, AG) AND TREASURY TS
           MOVE 'N' TO WS-BOND WS-COVERED
           IF WS-H-ACLASS = 'CB' OR 'MB' OR 'AG' OR 'TS'
               MOVE 'Y' TO WS-BOND
           END-IF
      *> RULE TRD-BR-033 COVERED SECURITIES: EQUITIES AND ETFS
           IF WS-H-ACLASS = 'EQ' OR 'ET'
               MOVE 'Y' TO WS-COVERED
           END-IF
           IF P-SCHED-ID NOT = SPACES
               MOVE P-SCHED-ID TO WS-H-SCHED
           ELSE
               IF WS-BOND = 'Y'
                   MOVE 'FI-STD-0' TO WS-H-SCHED
               ELSE
                   MOVE 'EQ-STD-0' TO WS-H-SCHED
               END-IF
           END-IF
           EXEC SQL
               SELECT COALESCE(METHOD, '    '), COALESCE(MIN_AMT, 0),
                      COALESCE(MAX_AMT, 0), COALESCE(PER_1000, 0)
                 INTO :WS-H-METHOD, :WS-H-MIN, :WS-H-MAX, :WS-H-PER-K
                 FROM WCL_FEE.FEE_SCHEDULE
                WHERE SCHEDULE_ID = :WS-H-SCHED
                  AND CAST(:WS-H-DATE AS DATE)
                      BETWEEN EFF_FROM AND EFF_TO
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'TRDSP006 SCHEDULE ' WS-H-SCHED
                      ' NOT EFFECTIVE ON ' P-TRADE-DATE
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-SCHED TO P-SCHED-USED.
      *> RULE TRD-BR-011 PRINCIPAL = QTY X PRICE X PRICE MULTIPLIER
       3000-PRINCIPAL.
           COMPUTE WS-PRIN ROUNDED = P-QUANTITY * P-PRICE * WS-H-MULT
           MOVE WS-PRIN TO P-PRINCIPAL.
       4000-COMMISSION.
           MOVE 0 TO WS-COMM
      *> RULE TRD-BR-032 ADVISORY / WRAP ACCOUNTS: NO COMMISSION
           EVALUATE TRUE
               WHEN WS-H-ATYPE = 'AD'
                   MOVE 'WR' TO P-WAIVER-CD
               WHEN WS-H-ATYPE = 'HO'
                   MOVE 'HO' TO P-WAIVER-CD
               WHEN WS-H-METHOD = 'ZERO'
                   MOVE 'ZR' TO P-WAIVER-CD
               WHEN WS-H-METHOD = 'TIER'
                   PERFORM 4100-TIERED
               WHEN WS-H-METHOD = 'PERK'
      *> RULE TRD-BR-031 RATE PER $1,000 FACE
                   COMPUTE WS-COMM ROUNDED =
                           P-QUANTITY / 1000 * WS-H-PER-K
                   PERFORM 4200-MIN-MAX
               WHEN OTHER
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'TRDSP006 SCHEDULE ' WS-H-SCHED ' METHOD '
                          WS-H-METHOD ' IS NOT A COMMISSION METHOD'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
           END-EVALUATE
           MOVE WS-COMM TO P-COMMISSION.
      *> RULE TRD-BR-030 EACH BAND RATE ON THE SLICE OF PRINCIPAL IN THE
      *> BAND; THE SUM ROUNDED HALF-UP ONCE, THEN MIN / MAX
       4100-TIERED.
           MOVE 0 TO WS-COMM-RAW
           MOVE 'N' TO WS-TIER-EOF
           EXEC SQL
               DECLARE CTIER CURSOR FOR
               SELECT FROM_AMT, COALESCE(TO_AMT, -1), RATE
                 FROM WCL_FEE.FEE_TIER
                WHERE SCHEDULE_ID = :WS-H-SCHED
                ORDER BY TIER_SEQ
           END-EXEC
           MOVE SPACE TO GIXSQL-CI-F-TRDSP006-CTIER
           EXEC SQL OPEN CTIER END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL WS-TIER-EOF = 'Y'
               EXEC SQL
                   FETCH CTIER INTO :WS-H-FROM, :WS-H-TO, :WS-H-RATE
               END-EXEC
               EVALUATE TRUE
                   WHEN SQLCODE = 100
                       MOVE 'Y' TO WS-TIER-EOF
                   WHEN SQLCODE NOT = 0
                       PERFORM 9000-SQL-ERROR
                       MOVE 'Y' TO WS-TIER-EOF
                   WHEN WS-PRIN > WS-H-FROM
                       MOVE WS-PRIN TO WS-TOP
                       IF WS-H-TO >= 0 AND WS-H-TO < WS-PRIN
                           MOVE WS-H-TO TO WS-TOP
                       END-IF
                       COMPUTE WS-SLICE = WS-TOP - WS-H-FROM
                       COMPUTE WS-COMM-RAW = WS-COMM-RAW +
                               WS-SLICE * WS-H-RATE
               END-EVALUATE
           END-PERFORM
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-COMM ROUNDED = WS-COMM-RAW
           PERFORM 4200-MIN-MAX.
       4200-MIN-MAX.
           IF WS-COMM < WS-H-MIN
               MOVE WS-H-MIN TO WS-COMM
           END-IF
           IF WS-H-MAX > 0 AND WS-COMM > WS-H-MAX
               MOVE WS-H-MAX TO WS-COMM
           END-IF.
       5000-REG-FEES.
           MOVE 0 TO WS-SEC-FEE WS-TAF
           IF P-SIDE NOT = 'S'
               EXIT PARAGRAPH
           END-IF
      *> RULE TRD-BR-033 SEC 31: CEIL_CENT(PRINCIPAL X RATE / 1,000,000)
           IF WS-COVERED = 'Y'
               MOVE 'SEC31_RATE' TO WS-H-PARAM
               PERFORM 5900-PARAM
               IF P-RESULT-CODE NOT = '0000'
                   EXIT PARAGRAPH
               END-IF
               COMPUTE WS-RAW = WS-PRIN * WS-H-VALUE / 1000000
               PERFORM 5800-CEIL-CENT
               MOVE WS-CEIL TO WS-SEC-FEE
      *> RULE TRD-BR-034 TAF: CEIL_CENT(QTY X PER SHARE), CAPPED
               MOVE 'TAF_PER_SHARE' TO WS-H-PARAM
               PERFORM 5900-PARAM
               IF P-RESULT-CODE NOT = '0000'
                   EXIT PARAGRAPH
               END-IF
               COMPUTE WS-RAW = P-QUANTITY * WS-H-VALUE
               PERFORM 5800-CEIL-CENT
               MOVE WS-CEIL TO WS-TAF
               MOVE 'TAF_MAX' TO WS-H-PARAM
           END-IF
      *> RULE TRD-BR-034 BONDS (NOT TREASURIES): PER BOND, CAPPED
           IF WS-BOND = 'Y' AND WS-H-ACLASS NOT = 'TS'
               MOVE 'TAF_PER_BOND' TO WS-H-PARAM
               PERFORM 5900-PARAM
               IF P-RESULT-CODE NOT = '0000'
                   EXIT PARAGRAPH
               END-IF
               COMPUTE WS-RAW = P-QUANTITY / 1000 * WS-H-VALUE
               PERFORM 5800-CEIL-CENT
               MOVE WS-CEIL TO WS-TAF
               MOVE 'TAF_BOND_MAX' TO WS-H-PARAM
           END-IF
           IF WS-COVERED = 'Y' OR
              (WS-BOND = 'Y' AND WS-H-ACLASS NOT = 'TS')
               PERFORM 5900-PARAM
               IF P-RESULT-CODE NOT = '0000'
                   EXIT PARAGRAPH
               END-IF
               IF WS-TAF > WS-H-VALUE
                   COMPUTE WS-TAF ROUNDED = WS-H-VALUE
               END-IF
           END-IF
           MOVE WS-SEC-FEE TO P-SEC-FEE
           MOVE WS-TAF     TO P-TAF-FEE.
       5800-CEIL-CENT.
           COMPUTE WS-CEIL = 0 - FUNCTION INTEGER(0 - WS-RAW * 100)
           COMPUTE WS-CEIL = WS-CEIL / 100.
       5900-PARAM.
           EXEC SQL
               SELECT VALUE INTO :WS-H-VALUE
                 FROM WCL_REF.REF_REG_PARAM
                WHERE PARAM_ID = :WS-H-PARAM
                  AND CAST(:WS-H-DATE AS DATE)
                      BETWEEN EFF_FROM AND EFF_TO
                ORDER BY EFF_FROM DESC
                FETCH FIRST 1 ROW ONLY
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'TRDSP006 PARAMETER ' WS-H-PARAM
                      ' NOT EFFECTIVE ON ' P-TRADE-DATE
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF.
      *> RULE TRD-BR-036 HANDLING PER CONFIRM WITHOUT E-DELIVERY,
      *> WAIVED FOR HOUSEHOLDS WITH AUM AT OR ABOVE THE THRESHOLD
       6000-HANDLING.
           MOVE 0 TO WS-HAND
           IF P-EDELIVERY = 'Y' OR WS-H-ATYPE = 'AD' OR
              WS-H-ATYPE = 'HO'
               EXIT PARAGRAPH
           END-IF
           MOVE 'HANDLING_WAIVE' TO WS-H-PARAM
           PERFORM 5900-PARAM
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           IF P-HH-AUM >= WS-H-VALUE
               EXIT PARAGRAPH
           END-IF
           MOVE 'HANDLING_FEE' TO WS-H-PARAM
           PERFORM 5900-PARAM
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-HAND ROUNDED = WS-H-VALUE
           MOVE WS-HAND TO P-HANDLING.
      *> RULE TRD-BR-037 BUY = PRINCIPAL + AI + COMMISSION + HANDLING;
      *> SELL = PRINCIPAL + AI - COMMISSION - SEC - TAF - HANDLING
       7000-NET.
           IF P-SIDE = 'B'
               COMPUTE WS-NET = WS-PRIN + P-ACCRUED + WS-COMM + WS-HAND
           ELSE
               COMPUTE WS-NET = WS-PRIN + P-ACCRUED - WS-COMM
                              - WS-SEC-FEE - WS-TAF - WS-HAND
           END-IF
           MOVE WS-NET TO P-NET-AMOUNT
           STRING P-SIDE(1:1) ' ' FUNCTION TRIM(P-SECURITY-ID) ' ('
                  WS-H-ACLASS ') SCHEDULE ' WS-H-SCHED
                  ' - CHARGES PER TRD-BR-030..037 AS OF '
                  P-TRADE-DATE
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
