      *================================================================*
      * CLISP003 - UPDATE PROFILE (CL06)                               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT SERVICING / ONBOARDING (JAVA) OR THE CL06      *
      *          PROFILE SCREEN PATH.                                  *
      * IN  : REQUEST ID, CLIENT, OBJECTIVE, RISK TOLERANCE, TIME      *
      *       HORIZON, LIQUIDITY NEED, LIQUID NET WORTH, AML RISK      *
      *       RATING, PEP FLAG, W-9 STATUS, USER. A BLANK FIELD KEEPS  *
      *       ITS CURRENT VALUE (SAME RULE AS CLIO0600).               *
      * OUT : PROFILE AFTER THE SAVE (OBJECTIVE, TOLERANCE, HORIZON,   *
      *       LIQUIDITY, LIQUID NET WORTH), PROFILE DATE, NUMBER OF    *
      *       CLIENT ACCOUNTS THE PROFILE WAS APPLIED TO, NUMBER OF    *
      *       CHANGED ATTRIBUTES.                          **
      * VALIDATION (AS CLIO0600): OBJECTIVE INCOME / PRESERV(ATION) /  *
      * BALANCED / GROWTH / SPECUL(ATIVE); RISK TOLERANCE 1-5; TIME    *
      * HORIZON 1-50 YEARS; LIQUIDITY LOW / MED / HIGH; LIQUID NET     *
      * WORTH A NUMBER >= 0 (DIGITS, COMMAS, 2 DECIMALS); AML RISK     *
      * LOW / MED / HIGH; PEP Y / N; W-9 CERT / UNC / MISS / EXMP.     *
      * THE PROFILE IS WRITTEN TO CLI_INVEST_PROFILE (KEY = CLIENT ID, *
      * INSERTED WHEN ABSENT) AND PROPAGATED TO THE CLIENT'S ACCOUNTS *
      * THAT ARE NOT CLOSED (CLI_ACCOUNT OBJECTIVE, RISK_TOLERANCE,    *
      * TIME_HORIZON, LIQUIDITY_NEED) WITH PROFILE_DATE = TODAY        *
      * (CLI-BR-024: A SAVE WITHOUT CHANGES IS A REFRESH). AML RISK,   *
      * PEP AND W-9 CHANGES UPDATE CLI_CLIENT. EVERY SAVE WRITES A     *
      * CLI_KYC_EVENT ROW (PAYLOAD JSON: CLIENT, CHANGES, USER, DATE). *
      * CLI-BR-005: A CLIENT WITH AN OPEN MARGIN ACCOUNT KEEPS RISK    *
      * TOLERANCE >= 3 AND LIQUID NET WORTH >= 25000; A LOWER PROFILE  *
      * IS REFUSED (1005).                                             *
      * IDEMPOTENT ON THE REQUEST ID (CLI_SP_REQUEST_LOG, WC-SP-004);  *
      * THE OUTPUTS OF THE FIRST CALL ARE KEPT IN REQUEST_JSON.        *
      * RESULT : 0000 DONE; 1001 BAD INPUT; 1005 CLI-BR-005; 1031      *
      *          CLIENT CLOSED; 1404 CLIENT NOT FOUND; 8XXX.           *
      * RULES  : CLI-BR-005, CLI-BR-024, CLI-BR-031, WC-SP-002,        *
      *          WC-SP-004                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP003.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-CLIENT                  PIC X(10).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-JSON                    PIC X(500).
       01  WS-H-SP                      PIC X(8) VALUE 'CLISP003'.
       01  WS-H-USER                    PIC X(8).
       01  WS-H-TODAY                   PIC X(10).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-MG-CNT                  PIC S9(9) COMP-3.
       01  WS-C-RISK                    PIC X(4).
       01  WS-C-PEP                     PIC X(1).
       01  WS-C-W9                      PIC X(4).
       01  WS-P-FOUND                   PIC X(1).
       01  WS-P-OBJ                     PIC X(12).
       01  WS-P-RTOL                    PIC 9.
       01  WS-P-THOR                    PIC S9(4) COMP-3.
       01  WS-P-LIQ                     PIC X(4).
       01  WS-P-LNW                     PIC S9(15)V99 COMP-3.
       01  WS-N-OBJ                     PIC X(12).
       01  WS-N-RTOL                    PIC 9.
       01  WS-N-THOR                    PIC S9(4) COMP-3.
       01  WS-N-LIQ                     PIC X(4).
       01  WS-N-LNW                     PIC S9(15)V99 COMP-3.
       01  WS-N-RISK                    PIC X(4).
       01  WS-N-PEP                     PIC X(1).
       01  WS-N-W9                      PIC X(4).
       01  WS-ACCT-N                    PIC S9(9) COMP-3.
       01  WS-CHG-N                     PIC 9.
       01  WS-CHG-LINE                  PIC X(60).
       01  WS-CHG-TAB.
           05  WS-CHG                   PIC X(60) OCCURS 8.
       01  WS-I                         PIC 9(2).
       01  WS-J                         PIC 9(2).
       01  WS-K                         PIC 9(2).
       01  WS-THOR-TXT                  PIC X(2).
       01  WS-THOR-OK                   PIC X(1).
       01  WS-NUM-TXT                   PIC X(15).
       01  WS-NUM-CLEAN                 PIC X(15).
       01  WS-NUM-OK                    PIC X(1).
       01  WS-DEC                       PIC 9.
       01  WS-NUM-VAL                   PIC S9(15)V99 COMP-3.
       01  WS-ED-RT                     PIC 9.
       01  WS-ED-RT2                    PIC 9.
       01  WS-ED-TH                     PIC Z9.
       01  WS-ED-TH2                    PIC Z9.
       01  WS-ED-OLD                    PIC Z(13)9.99.
       01  WS-ED-NEW                    PIC Z(13)9.99.
       01  WS-ED-CHG                    PIC 9.
       01  WS-ED-ACCT                   PIC ZZZ9.
       01  WS-NOW                       PIC X(21).
       01  WS-EVT-ID                    PIC X(20).
       01  WS-JSON                      PIC X(1000).
       01  WS-JSON-LEN                  PIC 9(4).
       01  WS-REPLAY.
           05  WS-RP-OBJ                PIC X(12).
           05  WS-RP-RTOL               PIC X(1).
           05  WS-RP-THOR               PIC X(2).
           05  WS-RP-LIQ                PIC X(4).
           05  WS-RP-LNW                PIC X(17).
           05  WS-RP-DATE               PIC X(10).
           05  WS-RP-ACCT               PIC X(4).
           05  WS-RP-CHG                PIC X(1).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-CLIENT-ID                  PIC X(10).
       01  P-OBJECTIVE                  PIC X(12).
       01  P-RISK-TOLERANCE             PIC X(1).
       01  P-TIME-HORIZON               PIC X(2).
       01  P-LIQUIDITY-NEED             PIC X(4).
       01  P-LIQUID-NET-WORTH           PIC X(15).
       01  P-RISK-RATING                PIC X(4).
       01  P-PEP-FLAG                   PIC X(1).
       01  P-W9-STATUS                  PIC X(4).
       01  P-USER                       PIC X(8).
       01  P-OUT-OBJECTIVE              PIC X(12).
       01  P-OUT-RISK-TOLERANCE         PIC X(1).
       01  P-OUT-TIME-HORIZON           PIC X(2).
       01  P-OUT-LIQUIDITY-NEED         PIC X(4).
       01  P-OUT-LIQUID-NET-WORTH       PIC X(17).
       01  P-PROFILE-DATE               PIC X(10).
       01  P-ACCOUNTS                   PIC X(4).
       01  P-CHANGES                    PIC X(1).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-CLIENT-ID P-OBJECTIVE
               P-RISK-TOLERANCE P-TIME-HORIZON P-LIQUIDITY-NEED
               P-LIQUID-NET-WORTH P-RISK-RATING P-PEP-FLAG
               P-W9-STATUS P-USER P-OUT-OBJECTIVE
               P-OUT-RISK-TOLERANCE P-OUT-TIME-HORIZON
               P-OUT-LIQUIDITY-NEED P-OUT-LIQUID-NET-WORTH
               P-PROFILE-DATE P-ACCOUNTS P-CHANGES
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-OUT-OBJECTIVE
                          P-OUT-RISK-TOLERANCE P-OUT-TIME-HORIZON
                          P-OUT-LIQUIDITY-NEED P-OUT-LIQUID-NET-WORTH
                          P-PROFILE-DATE P-ACCOUNTS P-CHANGES
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-NORMALISE
           MOVE P-REQUEST-ID TO WS-H-REQ
           MOVE P-CLIENT-ID TO WS-H-CLIENT
           EXEC SQL
               SELECT CAST(CURRENT_DATE AS CHAR(10)) INTO :WS-H-TODAY
           END-EXEC
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT AND OUTPUTS
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG,
                      COALESCE(REQUEST_JSON, ' ')
                 INTO :WS-H-CODE, :WS-H-MSG, :WS-H-JSON
                 FROM WCL_CLI.CLI_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               IF WS-H-JSON NOT = SPACES
                   MOVE WS-H-JSON TO WS-REPLAY
                   PERFORM 7200-REPLAY-OUTPUTS
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2500-CLIENT
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-VALIDATE-PROFILE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-COLLECT-CHANGES
               PERFORM 4500-MARGIN-GUARD
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 5000-WRITE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 7000-OUTPUTS
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
      *> INPUTS ARRIVE UPPER CASE AND LEFT ALIGNED; LOW-VALUES = BLANK
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-CLIENT-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-OBJECTIVE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-RISK-TOLERANCE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-TIME-HORIZON REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-LIQUIDITY-NEED REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-LIQUID-NET-WORTH REPLACING ALL LOW-VALUES
               BY SPACES
           INSPECT P-RISK-RATING REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-PEP-FLAG REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-W9-STATUS REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-USER REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(P-CLIENT-ID) TO P-CLIENT-ID
           MOVE FUNCTION UPPER-CASE(P-OBJECTIVE) TO P-OBJECTIVE
           MOVE FUNCTION UPPER-CASE(P-LIQUIDITY-NEED)
             TO P-LIQUIDITY-NEED
           MOVE FUNCTION UPPER-CASE(P-RISK-RATING) TO P-RISK-RATING
           MOVE FUNCTION UPPER-CASE(P-PEP-FLAG) TO P-PEP-FLAG
           MOVE FUNCTION UPPER-CASE(P-W9-STATUS) TO P-W9-STATUS
           MOVE FUNCTION TRIM(P-OBJECTIVE) TO P-OBJECTIVE
           MOVE FUNCTION TRIM(P-RISK-TOLERANCE) TO P-RISK-TOLERANCE
           MOVE FUNCTION TRIM(P-TIME-HORIZON) TO WS-THOR-TXT
           MOVE WS-THOR-TXT TO P-TIME-HORIZON
           MOVE FUNCTION TRIM(P-LIQUIDITY-NEED) TO P-LIQUIDITY-NEED
           MOVE FUNCTION TRIM(P-LIQUID-NET-WORTH)
             TO P-LIQUID-NET-WORTH
           MOVE FUNCTION TRIM(P-RISK-RATING) TO P-RISK-RATING
           MOVE FUNCTION TRIM(P-W9-STATUS) TO P-W9-STATUS.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-REQUEST-ID = SPACES
                   MOVE 'CLISP003 REQUEST ID IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-CLIENT-ID = SPACES
                   MOVE 'CLISP003 CLIENT IS REQUIRED' TO P-RESULT-MSG
               WHEN P-USER = SPACES
                   MOVE 'CLISP003 USER IS REQUIRED' TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF.
       2500-CLIENT.
           EXEC SQL
               SELECT COALESCE(STATUS, ' '),
                      COALESCE(RISK_RATING, ' '),
                      COALESCE(PEP_FLAG, ' '),
                      COALESCE(W9_STATUS, ' ')
                 INTO :WS-H-STATUS, :WS-C-RISK, :WS-C-PEP, :WS-C-W9
                 FROM WCL_CLI.CLI_CLIENT
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLISP003 CLIENT ' P-CLIENT-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
      *> RULE CLI-BR-031 A CLOSED CLIENT IS NOT MAINTAINED
           IF WS-H-STATUS = 'CLOSED'
               MOVE '1031' TO P-RESULT-CODE
               STRING 'CLI-BR-031 CLIENT ' P-CLIENT-ID
                      ' IS CLOSED - PROFILE NOT MAINTAINED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-P-FOUND
           MOVE SPACES TO WS-P-OBJ WS-P-LIQ
           MOVE 0 TO WS-P-RTOL WS-P-LNW WS-P-THOR
           EXEC SQL
               SELECT COALESCE(OBJECTIVE, ' '),
                      COALESCE(RISK_TOLERANCE, 0),
                      CASE WHEN TRIM(COALESCE(TIME_HORIZON,
                           CHR(32))) = CHR(32) THEN 0
                           ELSE CAST(TRIM(TIME_HORIZON) AS INTEGER)
                      END,
                      COALESCE(LIQUIDITY_NEED, ' '),
                      COALESCE(LIQUID_NET_WORTH, 0)
                 INTO :WS-P-OBJ, :WS-P-RTOL, :WS-P-THOR, :WS-P-LIQ,
                      :WS-P-LNW
                 FROM WCL_CLI.CLI_INVEST_PROFILE
                WHERE INVEST_PROFILE_ID = TRIM(:WS-H-CLIENT)
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-P-FOUND
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 9000-SQL-ERROR
               END-IF
           END-IF.
       3000-VALIDATE-PROFILE.
           MOVE WS-P-OBJ  TO WS-N-OBJ
           MOVE WS-P-RTOL TO WS-N-RTOL
           MOVE WS-P-THOR TO WS-N-THOR
           MOVE WS-P-LIQ  TO WS-N-LIQ
           MOVE WS-P-LNW  TO WS-N-LNW
           MOVE WS-C-RISK TO WS-N-RISK
           MOVE WS-C-PEP  TO WS-N-PEP
           MOVE WS-C-W9   TO WS-N-W9
           EVALUATE P-OBJECTIVE
             WHEN SPACES CONTINUE
             WHEN 'INCOME'       MOVE 'INCOME' TO WS-N-OBJ
             WHEN 'PRESERV'      MOVE 'PRESERVATION' TO WS-N-OBJ
             WHEN 'PRESERVATION' MOVE 'PRESERVATION' TO WS-N-OBJ
             WHEN 'BALANCED'     MOVE 'BALANCED' TO WS-N-OBJ
             WHEN 'GROWTH'       MOVE 'GROWTH' TO WS-N-OBJ
             WHEN 'SPECUL'       MOVE 'SPECULATIVE' TO WS-N-OBJ
             WHEN 'SPECULATIVE'  MOVE 'SPECULATIVE' TO WS-N-OBJ
             WHEN OTHER
               MOVE 'OBJECTIVE: INCOME PRESERV BALANCED GROWTH SPECUL'
                 TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG = SPACES AND P-RISK-TOLERANCE NOT = SPACES
               IF P-RISK-TOLERANCE IS NUMERIC
                  AND P-RISK-TOLERANCE >= '1'
                  AND P-RISK-TOLERANCE <= '5'
                   MOVE P-RISK-TOLERANCE TO WS-N-RTOL
               ELSE
                   MOVE 'RISK TOLERANCE MUST BE 1 TO 5' TO P-RESULT-MSG
               END-IF
           END-IF
           IF P-RESULT-MSG = SPACES AND P-TIME-HORIZON NOT = SPACES
               MOVE 'N' TO WS-THOR-OK
               IF P-TIME-HORIZON(1:1) IS NUMERIC
                  AND (P-TIME-HORIZON(2:1) IS NUMERIC
                       OR P-TIME-HORIZON(2:1) = SPACE)
                   MOVE 'Y' TO WS-THOR-OK
               END-IF
               IF WS-THOR-OK = 'Y'
                   IF FUNCTION NUMVAL(P-TIME-HORIZON) >= 1
                      AND FUNCTION NUMVAL(P-TIME-HORIZON) <= 50
                       MOVE FUNCTION NUMVAL(P-TIME-HORIZON)
                         TO WS-N-THOR
                   ELSE
                       MOVE 'N' TO WS-THOR-OK
                   END-IF
               END-IF
               IF WS-THOR-OK = 'N'
                   MOVE 'TIME HORIZON MUST BE 1 TO 50 YEARS'
                     TO P-RESULT-MSG
               END-IF
           END-IF
           IF P-RESULT-MSG = SPACES
               EVALUATE P-LIQUIDITY-NEED
                 WHEN SPACES CONTINUE
                 WHEN 'LOW'  MOVE 'LOW' TO WS-N-LIQ
                 WHEN 'MED'  MOVE 'MED' TO WS-N-LIQ
                 WHEN 'HIGH' MOVE 'HIGH' TO WS-N-LIQ
                 WHEN OTHER
                   MOVE 'LIQUIDITY NEED MUST BE LOW, MED OR HIGH'
                     TO P-RESULT-MSG
               END-EVALUATE
           END-IF
           IF P-RESULT-MSG = SPACES
              AND P-LIQUID-NET-WORTH NOT = SPACES
               MOVE P-LIQUID-NET-WORTH TO WS-NUM-TXT
               PERFORM 3100-PARSE-AMOUNT
               IF WS-NUM-OK = 'Y'
                   MOVE WS-NUM-VAL TO WS-N-LNW
               ELSE
                   MOVE 'LIQUID NET WORTH MUST BE A NUMBER >= 0'
                     TO P-RESULT-MSG
               END-IF
           END-IF
           IF P-RESULT-MSG = SPACES
               EVALUATE P-RISK-RATING
                 WHEN SPACES CONTINUE
                 WHEN 'LOW'  MOVE 'LOW' TO WS-N-RISK
                 WHEN 'MED'  MOVE 'MED' TO WS-N-RISK
                 WHEN 'HIGH' MOVE 'HIGH' TO WS-N-RISK
                 WHEN OTHER
                   MOVE 'AML RISK RATING MUST BE LOW, MED OR HIGH'
                     TO P-RESULT-MSG
               END-EVALUATE
           END-IF
           IF P-RESULT-MSG = SPACES AND P-PEP-FLAG NOT = SPACES
               IF P-PEP-FLAG = 'Y' OR P-PEP-FLAG = 'N'
                   MOVE P-PEP-FLAG TO WS-N-PEP
               ELSE
                   MOVE 'PEP FLAG MUST BE Y OR N' TO P-RESULT-MSG
               END-IF
           END-IF
           IF P-RESULT-MSG = SPACES
               EVALUATE P-W9-STATUS
                 WHEN SPACES CONTINUE
                 WHEN 'CERT' MOVE 'CERT' TO WS-N-W9
                 WHEN 'UNC'  MOVE 'UNC' TO WS-N-W9
                 WHEN 'MISS' MOVE 'MISS' TO WS-N-W9
                 WHEN 'EXMP' MOVE 'EXMP' TO WS-N-W9
                 WHEN OTHER
                   MOVE 'W-9 STATUS MUST BE CERT, UNC, MISS OR EXMP'
                     TO P-RESULT-MSG
               END-EVALUATE
           END-IF
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF.
      *> AMOUNT: DIGITS, OPTIONAL COMMAS, OPTIONAL 2 DECIMALS, NO SIGN
       3100-PARSE-AMOUNT.
           MOVE 'Y' TO WS-NUM-OK
           MOVE SPACES TO WS-NUM-CLEAN
           MOVE 0 TO WS-K
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 15
               IF WS-NUM-TXT(WS-J:1) NOT = ','
                  AND WS-NUM-TXT(WS-J:1) NOT = SPACE
                   ADD 1 TO WS-K
                   MOVE WS-NUM-TXT(WS-J:1) TO WS-NUM-CLEAN(WS-K:1)
               END-IF
           END-PERFORM
           IF WS-K = 0
               MOVE 'N' TO WS-NUM-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-I
           INSPECT WS-NUM-CLEAN TALLYING WS-I FOR ALL '.'
           IF WS-I > 1
               MOVE 'N' TO WS-NUM-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-DEC
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-K
               IF WS-NUM-CLEAN(WS-J:1) = '.'
                   MOVE 9 TO WS-DEC
               ELSE
                   IF WS-NUM-CLEAN(WS-J:1) NOT NUMERIC
                       MOVE 'N' TO WS-NUM-OK
                   ELSE
                       IF WS-DEC > 0
                           SUBTRACT 1 FROM WS-DEC
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
      *> MORE THAN 2 DECIMALS WOULD BE ROUNDED SILENTLY
           IF WS-DEC > 0 AND WS-DEC < 7
               MOVE 'N' TO WS-NUM-OK
           END-IF
           IF WS-NUM-OK = 'Y'
               COMPUTE WS-NUM-VAL = FUNCTION NUMVAL(WS-NUM-CLEAN)
               IF WS-NUM-VAL > 9999999999999.99
                   MOVE 'N' TO WS-NUM-OK
               END-IF
           END-IF.
       4000-COLLECT-CHANGES.
           MOVE 0 TO WS-CHG-N
           IF WS-N-OBJ NOT = WS-P-OBJ
               MOVE SPACES TO WS-CHG-LINE
               STRING 'OBJECTIVE ' FUNCTION TRIM(WS-P-OBJ) ' -> '
                      FUNCTION TRIM(WS-N-OBJ)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 4100-ADD-CHANGE
           END-IF
           IF WS-N-RTOL NOT = WS-P-RTOL
               MOVE SPACES TO WS-CHG-LINE
               MOVE WS-P-RTOL TO WS-ED-RT
               MOVE WS-N-RTOL TO WS-ED-RT2
               STRING 'RISK TOLERANCE ' WS-ED-RT ' -> ' WS-ED-RT2
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 4100-ADD-CHANGE
           END-IF
           IF WS-N-THOR NOT = WS-P-THOR
               MOVE SPACES TO WS-CHG-LINE
               MOVE WS-P-THOR TO WS-ED-TH
               MOVE WS-N-THOR TO WS-ED-TH2
               STRING 'TIME HORIZON ' FUNCTION TRIM(WS-ED-TH) ' -> '
                      FUNCTION TRIM(WS-ED-TH2) ' Y'
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 4100-ADD-CHANGE
           END-IF
           IF WS-N-LIQ NOT = WS-P-LIQ
               MOVE SPACES TO WS-CHG-LINE
               STRING 'LIQUIDITY NEED ' FUNCTION TRIM(WS-P-LIQ)
                      ' -> ' FUNCTION TRIM(WS-N-LIQ)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 4100-ADD-CHANGE
           END-IF
           IF WS-N-LNW NOT = WS-P-LNW
               MOVE SPACES TO WS-CHG-LINE
               MOVE WS-P-LNW TO WS-ED-OLD
               MOVE WS-N-LNW TO WS-ED-NEW
               STRING 'LIQUID NET WORTH ' FUNCTION TRIM(WS-ED-OLD)
                      ' -> ' FUNCTION TRIM(WS-ED-NEW)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 4100-ADD-CHANGE
           END-IF
           IF WS-N-RISK NOT = WS-C-RISK
               MOVE SPACES TO WS-CHG-LINE
               STRING 'AML RISK ' FUNCTION TRIM(WS-C-RISK) ' -> '
                      FUNCTION TRIM(WS-N-RISK)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 4100-ADD-CHANGE
           END-IF
           IF WS-N-PEP NOT = WS-C-PEP
               MOVE SPACES TO WS-CHG-LINE
               STRING 'PEP FLAG ' WS-C-PEP ' -> ' WS-N-PEP
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 4100-ADD-CHANGE
           END-IF
           IF WS-N-W9 NOT = WS-C-W9
               MOVE SPACES TO WS-CHG-LINE
               STRING 'W-9 STATUS ' FUNCTION TRIM(WS-C-W9) ' -> '
                      FUNCTION TRIM(WS-N-W9)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 4100-ADD-CHANGE
           END-IF.
       4100-ADD-CHANGE.
           IF WS-CHG-N < 8
               ADD 1 TO WS-CHG-N
               MOVE WS-CHG-LINE TO WS-CHG(WS-CHG-N)
           END-IF.
      *> RULE CLI-BR-005 A MARGIN ACCOUNT NEEDS RISK TOLERANCE >= 3 AND
      *> LIQUID NET WORTH >= 25000; A PROFILE UPDATE MAY NOT BREAK IT
       4500-MARGIN-GUARD.
           IF WS-N-RTOL >= 3 AND WS-N-LNW >= 25000
              AND WS-N-RTOL NOT = 0
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-MG-CNT
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND ACCT_TYPE = 'MG'
                  AND STATUS NOT IN ('CLOSED')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-MG-CNT = 0
               EXIT PARAGRAPH
           END-IF
           IF WS-N-RTOL < 3
               MOVE '1005' TO P-RESULT-CODE
               STRING 'CLI-BR-005 MARGIN ACCOUNT: RISK TOLERANCE '
                      WS-N-RTOL ' BELOW 3' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
           ELSE
               IF WS-N-LNW < 25000
                   MOVE '1005' TO P-RESULT-CODE
                   MOVE WS-N-LNW TO WS-ED-NEW
                   STRING 'CLI-BR-005 MARGIN ACCOUNT: LIQUID NET '
                          'WORTH ' FUNCTION TRIM(WS-ED-NEW)
                          ' BELOW 25000' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               END-IF
           END-IF.
       5000-WRITE.
           IF WS-P-FOUND = 'Y'
               EXEC SQL
                   UPDATE WCL_CLI.CLI_INVEST_PROFILE
                      SET OBJECTIVE = :WS-N-OBJ,
                          RISK_TOLERANCE = :WS-N-RTOL,
                          TIME_HORIZON = CASE WHEN :WS-N-THOR = 0
                                         THEN TIME_HORIZON
                                         ELSE CAST(:WS-N-THOR AS
                                              VARCHAR) END,
                          LIQUIDITY_NEED = :WS-N-LIQ,
                          LIQUID_NET_WORTH = :WS-N-LNW,
                          UPD_TS = CURRENT_TIMESTAMP,
                          UPD_SEQ = UPD_SEQ + 1
                    WHERE INVEST_PROFILE_ID = TRIM(:WS-H-CLIENT)
               END-EXEC
           ELSE
               EXEC SQL
                   INSERT INTO WCL_CLI.CLI_INVEST_PROFILE
                       (INVEST_PROFILE_ID, OBJECTIVE, RISK_TOLERANCE,
                        TIME_HORIZON, LIQUIDITY_NEED, LIQUID_NET_WORTH,
                        UPD_TS, UPD_SEQ)
                   VALUES (TRIM(:WS-H-CLIENT), :WS-N-OBJ, :WS-N-RTOL,
                           CAST(:WS-N-THOR AS VARCHAR), :WS-N-LIQ,
                           :WS-N-LNW, CURRENT_TIMESTAMP, 1)
               END-EXEC
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *> RULE CLI-BR-024 THE REFRESH DATE IS THE SAVE DATE, ALSO WHEN
      *> NOTHING CHANGED
           EXEC SQL
               UPDATE WCL_CLI.CLI_ACCOUNT
                  SET OBJECTIVE = :WS-N-OBJ,
                      RISK_TOLERANCE = :WS-N-RTOL,
                      TIME_HORIZON = CASE WHEN :WS-N-THOR = 0
                                     THEN TIME_HORIZON
                                     ELSE :WS-N-THOR END,
                      LIQUIDITY_NEED = :WS-N-LIQ,
                      PROFILE_DATE = CURRENT_DATE,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND STATUS NOT IN ('CLOSED')
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*) INTO :WS-ACCT-N
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
                  AND STATUS NOT IN ('CLOSED')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-N-RISK NOT = WS-C-RISK OR WS-N-PEP NOT = WS-C-PEP
              OR WS-N-W9 NOT = WS-C-W9
               EXEC SQL
                   UPDATE WCL_CLI.CLI_CLIENT
                      SET RISK_RATING = :WS-N-RISK,
                          PEP_FLAG = :WS-N-PEP,
                          W9_STATUS = :WS-N-W9,
                          UPD_TS = CURRENT_TIMESTAMP,
                          UPD_SEQ = UPD_SEQ + 1
                    WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
           END-IF
           PERFORM 5100-BUILD-EVENT
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_KYC_EVENT
                   (KYC_EVENT_ID, PAYLOAD, UPD_TS, UPD_SEQ)
               VALUES (:WS-EVT-ID, CAST(:WS-JSON AS JSONB),
                       CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF.
       5100-BUILD-EVENT.
           MOVE P-USER TO WS-H-USER
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO WS-EVT-ID
           STRING 'K3' WS-NOW(3:14) WS-H-REQ(33:4)
                  DELIMITED BY SIZE INTO WS-EVT-ID
           MOVE SPACES TO WS-JSON
           MOVE 1 TO WS-JSON-LEN
           STRING '{"client_id":"' FUNCTION TRIM(P-CLIENT-ID)
                  '","type":"PROFILE_KYC","source":"CLISP003","user":"'
                  FUNCTION TRIM(WS-H-USER) '","date":"' WS-H-TODAY
                  '","request_id":"' FUNCTION TRIM(P-REQUEST-ID)
                  '","changes":['
                  DELIMITED BY SIZE INTO WS-JSON
                  WITH POINTER WS-JSON-LEN
           END-STRING
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CHG-N
               IF WS-I > 1
                   STRING ',' DELIMITED BY SIZE INTO WS-JSON
                          WITH POINTER WS-JSON-LEN
                   END-STRING
               END-IF
               STRING '"' FUNCTION TRIM(WS-CHG(WS-I)) '"'
                      DELIMITED BY SIZE INTO WS-JSON
                      WITH POINTER WS-JSON-LEN
               END-STRING
           END-PERFORM
           STRING ']}' DELIMITED BY SIZE INTO WS-JSON
                  WITH POINTER WS-JSON-LEN
           END-STRING.
       7000-OUTPUTS.
           MOVE WS-N-OBJ  TO P-OUT-OBJECTIVE
           MOVE WS-N-RTOL TO P-OUT-RISK-TOLERANCE
           MOVE WS-N-THOR TO WS-ED-TH
           MOVE WS-ED-TH  TO P-OUT-TIME-HORIZON
           INSPECT P-OUT-TIME-HORIZON REPLACING LEADING SPACE BY '0'
           MOVE WS-N-LIQ  TO P-OUT-LIQUIDITY-NEED
           MOVE WS-N-LNW  TO WS-ED-NEW
           MOVE WS-ED-NEW TO P-OUT-LIQUID-NET-WORTH
           MOVE FUNCTION TRIM(P-OUT-LIQUID-NET-WORTH)
             TO P-OUT-LIQUID-NET-WORTH
           MOVE WS-H-TODAY TO P-PROFILE-DATE
           MOVE WS-ACCT-N TO WS-ED-ACCT
           MOVE WS-ED-ACCT TO P-ACCOUNTS
           INSPECT P-ACCOUNTS REPLACING LEADING SPACE BY '0'
           MOVE WS-CHG-N TO P-CHANGES
           MOVE WS-CHG-N TO WS-ED-CHG
           MOVE WS-ACCT-N TO WS-ED-ACCT
           IF WS-CHG-N = 0
               STRING 'PROFILE REFRESHED (CLI-BR-024) - NO CHANGES, '
                      'APPLIED TO ' FUNCTION TRIM(WS-ED-ACCT)
                      ' ACCOUNT(S)' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
           ELSE
               STRING 'SAVED ' WS-ED-CHG ' CHANGE(S), PROFILE APPLIED '
                      'TO ' FUNCTION TRIM(WS-ED-ACCT) ' ACCOUNT(S)'
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       7200-REPLAY-OUTPUTS.
           MOVE WS-RP-OBJ  TO P-OUT-OBJECTIVE
           MOVE WS-RP-RTOL TO P-OUT-RISK-TOLERANCE
           MOVE WS-RP-THOR TO P-OUT-TIME-HORIZON
           MOVE WS-RP-LIQ  TO P-OUT-LIQUIDITY-NEED
           MOVE WS-RP-LNW  TO P-OUT-LIQUID-NET-WORTH
           MOVE WS-RP-DATE TO P-PROFILE-DATE
           MOVE WS-RP-ACCT TO P-ACCOUNTS
           MOVE WS-RP-CHG  TO P-CHANGES.
       7100-LOG-REQUEST.
           MOVE SPACES TO WS-H-JSON
           IF P-RESULT-CODE = '0000'
               MOVE P-OUT-OBJECTIVE TO WS-RP-OBJ
               MOVE P-OUT-RISK-TOLERANCE TO WS-RP-RTOL
               MOVE P-OUT-TIME-HORIZON TO WS-RP-THOR
               MOVE P-OUT-LIQUIDITY-NEED TO WS-RP-LIQ
               MOVE P-OUT-LIQUID-NET-WORTH TO WS-RP-LNW
               MOVE P-PROFILE-DATE TO WS-RP-DATE
               MOVE P-ACCOUNTS TO WS-RP-ACCT
               MOVE P-CHANGES TO WS-RP-CHG
               MOVE WS-REPLAY TO WS-H-JSON
           END-IF
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, REQUEST_JSON, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP,
                    NULLIF(TRIM(:WS-H-CLIENT), ''),
                    TRIM(:WS-H-CODE), TRIM(:WS-H-MSG),
                    NULLIF(TRIM(:WS-H-JSON), ''), CURRENT_TIMESTAMP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *    LOCAL ONLY: OWN CONNECTION -> COMMIT HERE (SEE ORDSP001).
           EXEC SQL COMMIT END-EXEC.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
