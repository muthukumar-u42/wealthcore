      *================================================================*
      * CLISP001 - CREATE CLIENT                                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT ONBOARDING SERVICE (JAVA) AFTER APPROVAL. THE  *
      *          ONLINE COUNTERPART OF CLIB1100 CODE NC.               *
      * IN  : REQUEST ID, CLIENT TYPE IND / JNT / ENT / TRST, LAST /   *
      *       LEGAL NAME, FIRST NAME, DOB YYYYMMDD, TAX ID HASH, TIN   *
      *       TYPE, CITIZENSHIP, RESIDENCE, ADDRESS LINE 1, EMPLOYMENT *
      *       STATUS, TRUSTED CONTACT Y GIVEN / D DECLINED, PEP Y / N, *
      *       RISK TOLERANCE 1-5, OBJECTIVE, LIQUID NET WORTH, W-9     *
      *       STATUS, W-8 SIGN DATE YYYYMMDD, FORCE-NEW Y, COMPLIANCE  *
      *       APPROVER, USER.                                          *
      * OUT : CLIENT ID (NEW, OR THE EXISTING ONE ON 1007), STATUS,    *
      *       CIP STATUS (PEND: CLIB2100 VERIFIES, CLI-BR-020).        *
      * VALIDATION IN THE CLIB1100 ORDER:                              *
      *   CLI-BR-002 MANDATORY DATA (1002): TYPE, LEGAL NAME, TIN, AND *
      *     FOR INDIVIDUALS / JOINTS FIRST NAME, DOB, RESIDENTIAL      *
      *     ADDRESS (NO PO BOX), CITIZENSHIP, EMPLOYMENT, INVESTMENT   *
      *     PROFILE (RISK 1-5 + OBJECTIVE), TRUSTED CONTACT GIVEN OR   *
      *     DECLINED.                                                  *
      *   CLI-BR-003 AGE >= 18 FOR IND / JNT (1003).                   *
      *   CLI-BR-007 SAME TAX ID HASH + DOB -> 1007 AND THE EXISTING   *
      *     CLIENT ID, UNLESS FORCE-NEW = Y WITH A COMPLIANCE APPROVER.*
      * CLIENT ID = CL + 8 DIGITS FROM CLI_CLIENT_SEQ (50000001+, SO   *
      * IT NEVER MEETS THE BATCH SEQCTL RANGE). THE CLIENT IS WRITTEN  *
      * TO CLI_CLIENT (STATUS ACTIVE, CIP PEND, RISK LOW - CLIB2300    *
      * SCORES IT, CLI-BR-022) AND THE INVESTMENT PROFILE TO           *
      * CLI_INVEST_PROFILE (KEY = CLIENT ID). NAME = FIRST + LAST.     *
      * CLI-BR-025: W-9 STATUS STORED; W-8BEN EXPIRY = 31 DEC OF THE   *
      * 3RD CALENDAR YEAR AFTER SIGNING (CLI-EX-4).                    *
      * PG LIMIT: CLI_CLIENT HAS NO ADDRESS / EMPLOYMENT / TRUSTED     *
      * CONTACT COLUMNS; THOSE INPUTS ARE VALIDATED, NOT STORED.       *
      * IDEMPOTENT ON THE REQUEST ID (CLI_SP_REQUEST_LOG, WC-SP-004):  *
      * A REPLAY RETURNS THE CLIENT ID OF THE FIRST CALL.              *
      * RESULT : 0000 CREATED; 1001 BAD INPUT; 1002 CLI-BR-002; 1003   *
      *          CLI-BR-003; 1007 CLI-BR-007 DUPLICATE; 8XXX.          *
      * RULES  : CLI-BR-001..003, CLI-BR-007, CLI-BR-020, CLI-BR-025,  *
      *          WC-SP-002, WC-SP-004                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP001.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-TYPE                    PIC X(4).
       01  WS-H-LAST                    PIC X(30).
       01  WS-H-FIRST                   PIC X(30).
       01  WS-H-NAME                    PIC X(120).
       01  WS-H-DOB                     PIC X(10).
       01  WS-H-TIN                     PIC X(16).
       01  WS-H-TIN-TYPE                PIC X(4).
       01  WS-H-CIT                     PIC X(2).
       01  WS-H-RES                     PIC X(2).
       01  WS-H-W9                      PIC X(4).
       01  WS-H-W8-EXP                  PIC X(10).
       01  WS-H-PEP                     PIC X(1).
       01  WS-H-RTOL                    PIC 9.
       01  WS-H-OBJ                     PIC X(12).
       01  WS-H-LNW                     PIC S9(13)V99 COMP-3.
       01  WS-H-CLIENT                  PIC X(10).
       01  WS-H-DUP                     PIC X(10).
       01  WS-H-SEQ                     PIC 9(9).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'CLISP001'.
       01  WS-H-TODAY                   PIC X(10).
       01  WS-TODAY-8                   PIC 9(8).
       01  WS-DOB-8                     PIC 9(8).
       01  WS-W8-8                      PIC 9(8).
       01  WS-AGE                       PIC 9(4).
       01  WS-ED-AGE                    PIC Z9.
       01  WS-ADDR-UP                   PIC X(40).
       01  WS-PO-CNT                    PIC 9(2).
       01  WS-NUM-TXT                   PIC X(16).
       01  WS-NUM-OK                    PIC X(1).
       01  WS-I                         PIC 9(2).
       01  WS-DOTS                      PIC 9(2).
       01  WS-DEC                       PIC 9(2).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-CLIENT-TYPE                PIC X(4).
       01  P-LAST-NAME                  PIC X(30).
       01  P-FIRST-NAME                 PIC X(30).
       01  P-DOB                        PIC X(8).
       01  P-TAX-ID-HASH                PIC X(16).
       01  P-TIN-TYPE                   PIC X(4).
       01  P-CITIZENSHIP                PIC X(2).
       01  P-RESIDENCE                  PIC X(2).
       01  P-ADDR-LINE1                 PIC X(40).
       01  P-EMPLOYMENT                 PIC X(4).
       01  P-TRUSTED-CONTACT            PIC X(1).
       01  P-PEP-FLAG                   PIC X(1).
       01  P-RISK-TOLERANCE             PIC X(1).
       01  P-OBJECTIVE                  PIC X(12).
       01  P-LIQUID-NET-WORTH           PIC X(16).
       01  P-W9-STATUS                  PIC X(4).
       01  P-W8-SIGN-DATE               PIC X(8).
       01  P-FORCE-NEW                  PIC X(1).
       01  P-APPROVED-BY                PIC X(8).
       01  P-USER                       PIC X(8).
       01  P-CLIENT-ID                  PIC X(10).
       01  P-STATUS                     PIC X(10).
       01  P-CIP-STATUS                 PIC X(4).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-CLIENT-TYPE P-LAST-NAME
               P-FIRST-NAME P-DOB P-TAX-ID-HASH P-TIN-TYPE
               P-CITIZENSHIP P-RESIDENCE P-ADDR-LINE1 P-EMPLOYMENT
               P-TRUSTED-CONTACT P-PEP-FLAG P-RISK-TOLERANCE
               P-OBJECTIVE P-LIQUID-NET-WORTH P-W9-STATUS
               P-W8-SIGN-DATE P-FORCE-NEW P-APPROVED-BY P-USER
               P-CLIENT-ID P-STATUS P-CIP-STATUS P-RESULT-CODE
               P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-CLIENT-ID P-STATUS
                          P-CIP-STATUS
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-NORMALISE
           MOVE P-REQUEST-ID TO WS-H-REQ
           EXEC SQL
               SELECT CAST(CURRENT_DATE AS CHAR(10)) INTO :WS-H-TODAY
           END-EXEC
           MOVE WS-H-TODAY(1:4) TO WS-TODAY-8(1:4)
           MOVE WS-H-TODAY(6:2) TO WS-TODAY-8(5:2)
           MOVE WS-H-TODAY(9:2) TO WS-TODAY-8(7:2)
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME CLIENT
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG,
                      COALESCE(ACCOUNT_NO, ' ')
                 INTO :WS-H-CODE, :WS-H-MSG, :WS-H-CLIENT
                 FROM WCL_CLI.CLI_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               MOVE WS-H-CLIENT TO P-CLIENT-ID
               IF WS-H-CODE = '0000'
                   PERFORM 7200-READ-STATUS
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-INPUT
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-MANDATORY
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3200-AGE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 3300-DUPLICATE
           END-IF
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-CREATE
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-CLIENT-TYPE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-LAST-NAME REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-FIRST-NAME REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-DOB REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-TAX-ID-HASH REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-TIN-TYPE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-CITIZENSHIP REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-RESIDENCE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ADDR-LINE1 REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-EMPLOYMENT REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-TRUSTED-CONTACT REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-PEP-FLAG REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-RISK-TOLERANCE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-OBJECTIVE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-LIQUID-NET-WORTH REPLACING ALL LOW-VALUES
               BY SPACES
           INSPECT P-W9-STATUS REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-W8-SIGN-DATE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-FORCE-NEW REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-APPROVED-BY REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-USER REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-CLIENT-TYPE))
             TO P-CLIENT-TYPE
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-LAST-NAME))
             TO P-LAST-NAME
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-FIRST-NAME))
             TO P-FIRST-NAME
           MOVE FUNCTION TRIM(P-DOB) TO P-DOB
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-TAX-ID-HASH))
             TO P-TAX-ID-HASH
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-TIN-TYPE))
             TO P-TIN-TYPE
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-CITIZENSHIP))
             TO P-CITIZENSHIP
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-RESIDENCE))
             TO P-RESIDENCE
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-EMPLOYMENT))
             TO P-EMPLOYMENT
           MOVE FUNCTION UPPER-CASE(P-TRUSTED-CONTACT)
             TO P-TRUSTED-CONTACT
           MOVE FUNCTION UPPER-CASE(P-PEP-FLAG) TO P-PEP-FLAG
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-OBJECTIVE))
             TO P-OBJECTIVE
           MOVE FUNCTION TRIM(P-LIQUID-NET-WORTH) TO WS-NUM-TXT
           MOVE WS-NUM-TXT TO P-LIQUID-NET-WORTH
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-W9-STATUS))
             TO P-W9-STATUS
           MOVE FUNCTION TRIM(P-W8-SIGN-DATE) TO P-W8-SIGN-DATE
           MOVE FUNCTION UPPER-CASE(P-FORCE-NEW) TO P-FORCE-NEW
           MOVE P-CLIENT-TYPE TO WS-H-TYPE
           MOVE P-LAST-NAME TO WS-H-LAST
           MOVE P-FIRST-NAME TO WS-H-FIRST
           MOVE P-TAX-ID-HASH TO WS-H-TIN
           MOVE P-TIN-TYPE TO WS-H-TIN-TYPE
           MOVE P-CITIZENSHIP TO WS-H-CIT
           MOVE P-RESIDENCE TO WS-H-RES
           MOVE P-OBJECTIVE TO WS-H-OBJ
           MOVE P-W9-STATUS TO WS-H-W9
           MOVE 'N' TO WS-H-PEP
           IF P-PEP-FLAG = 'Y'
               MOVE 'Y' TO WS-H-PEP
           END-IF
           MOVE 0 TO WS-H-RTOL WS-H-LNW WS-DOB-8 WS-W8-8
           IF P-RISK-TOLERANCE IS NUMERIC
               MOVE P-RISK-TOLERANCE TO WS-H-RTOL
           END-IF
           IF P-DOB IS NUMERIC AND P-DOB NOT = SPACES
               MOVE P-DOB TO WS-DOB-8
           END-IF
           IF P-W8-SIGN-DATE IS NUMERIC AND P-W8-SIGN-DATE NOT = SPACES
               MOVE P-W8-SIGN-DATE TO WS-W8-8
           END-IF
           MOVE SPACES TO WS-H-DOB WS-H-W8-EXP.
       2000-INPUT.
           EVALUATE TRUE
               WHEN P-REQUEST-ID = SPACES
                   MOVE 'CLISP001 REQUEST ID IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-USER = SPACES
                   MOVE 'CLISP001 USER IS REQUIRED' TO P-RESULT-MSG
               WHEN P-DOB NOT = SPACES AND (P-DOB IS NOT NUMERIC
                    OR P-DOB(5:2) < '01' OR P-DOB(5:2) > '12'
                    OR P-DOB(7:2) < '01' OR P-DOB(7:2) > '31'
                    OR WS-DOB-8 > WS-TODAY-8)
                   MOVE 'CLISP001 DOB MUST BE A VALID YYYYMMDD'
                     TO P-RESULT-MSG
               WHEN P-W8-SIGN-DATE NOT = SPACES
                    AND (P-W8-SIGN-DATE IS NOT NUMERIC
                         OR WS-W8-8 > WS-TODAY-8)
                   MOVE 'CLISP001 W-8 SIGN DATE MUST BE YYYYMMDD'
                     TO P-RESULT-MSG
               WHEN P-W9-STATUS NOT = SPACES AND NOT = 'CERT'
                    AND NOT = 'UNC' AND NOT = 'MISS' AND NOT = 'EXMP'
                   MOVE 'CLISP001 W-9 STATUS: CERT UNC MISS EXMP'
                     TO P-RESULT-MSG
               WHEN P-PEP-FLAG NOT = SPACES AND NOT = 'Y'
                    AND NOT = 'N'
                   MOVE 'CLISP001 PEP FLAG MUST BE Y OR N'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG = SPACES AND P-LIQUID-NET-WORTH NOT = SPACES
               PERFORM 2100-PARSE-LNW
           END-IF
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF
           IF WS-DOB-8 > 0
               STRING P-DOB(1:4) '-' P-DOB(5:2) '-' P-DOB(7:2)
                   DELIMITED BY SIZE INTO WS-H-DOB
           END-IF.
      *> LIQUID NET WORTH: DIGITS, OPTIONAL POINT AND 1-2 DECIMALS
       2100-PARSE-LNW.
           MOVE 'Y' TO WS-NUM-OK
           MOVE 0 TO WS-DOTS WS-DEC
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > 16 OR P-LIQUID-NET-WORTH(WS-I:1) = SPACE
               IF P-LIQUID-NET-WORTH(WS-I:1) = '.'
                   ADD 1 TO WS-DOTS
               ELSE
                   IF P-LIQUID-NET-WORTH(WS-I:1) IS NOT NUMERIC
                       MOVE 'N' TO WS-NUM-OK
                   ELSE
                       IF WS-DOTS > 0
                           ADD 1 TO WS-DEC
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-DOTS > 1 OR WS-DEC > 2
               MOVE 'N' TO WS-NUM-OK
           END-IF
           IF WS-NUM-OK = 'Y'
               COMPUTE WS-H-LNW =
                   FUNCTION NUMVAL(P-LIQUID-NET-WORTH)
           ELSE
               MOVE 'CLISP001 LIQUID NET WORTH MUST BE A NUMBER >= 0'
                 TO P-RESULT-MSG
           END-IF.
      *> RULE CLI-BR-002 MANDATORY DATA FOR INDIVIDUALS (NO PO BOX,
      *> TIN OR FOREIGN ID, CITIZENSHIP, EMPLOYMENT, PROFILE, TRUSTED
      *> CONTACT GIVEN OR DECLINED); ENTITIES NEED NAME + TIN
       3000-MANDATORY.
           MOVE FUNCTION UPPER-CASE(P-ADDR-LINE1) TO WS-ADDR-UP
           MOVE 0 TO WS-PO-CNT
           INSPECT WS-ADDR-UP TALLYING WS-PO-CNT FOR ALL 'PO BOX'
                                                     ALL 'P.O. BOX'
                                                     ALL 'P O BOX'
           EVALUATE TRUE
               WHEN WS-H-TYPE NOT = 'IND' AND NOT = 'JNT'
                    AND NOT = 'ENT' AND NOT = 'TRST'
                  MOVE 'CLI-BR-002 CLIENT TYPE MUST BE IND JNT ENT TRST'
                     TO P-RESULT-MSG
               WHEN P-LAST-NAME = SPACES
                   MOVE 'CLI-BR-002 LEGAL NAME REQUIRED' TO P-RESULT-MSG
               WHEN P-TAX-ID-HASH = SPACES
                   MOVE 'CLI-BR-002 TIN OR FOREIGN ID REQUIRED'
                     TO P-RESULT-MSG
               WHEN WS-H-TYPE = 'ENT' OR WS-H-TYPE = 'TRST'
                   CONTINUE
               WHEN P-FIRST-NAME = SPACES
                   MOVE 'CLI-BR-002 LEGAL NAME REQUIRED' TO P-RESULT-MSG
               WHEN WS-DOB-8 = 0
                   MOVE 'CLI-BR-002 DATE OF BIRTH REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-ADDR-LINE1 = SPACES OR WS-PO-CNT > 0
                   STRING 'CLI-BR-002 RESIDENTIAL ADDRESS REQUIRED'
                          ' - NO PO BOX' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               WHEN P-CITIZENSHIP = SPACES
                   MOVE 'CLI-BR-002 CITIZENSHIP REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-EMPLOYMENT = SPACES
                   MOVE 'CLI-BR-002 EMPLOYMENT STATUS REQUIRED'
                     TO P-RESULT-MSG
               WHEN WS-H-RTOL < 1 OR WS-H-RTOL > 5
                    OR P-OBJECTIVE = SPACES
                   STRING 'CLI-BR-002 INVESTMENT PROFILE REQUIRED'
                          ' (RISK 1-5)' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               WHEN P-TRUSTED-CONTACT NOT = 'Y'
                    AND P-TRUSTED-CONTACT NOT = 'D'
                   STRING 'CLI-BR-002 TRUSTED CONTACT MUST BE GIVEN'
                          ' OR DECLINED' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1002' TO P-RESULT-CODE
           END-IF.
      *> RULE CLI-BR-003 INDIVIDUALS MUST BE 18 OR OLDER
       3200-AGE.
           IF WS-H-TYPE NOT = 'IND' AND NOT = 'JNT'
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-AGE = (WS-TODAY-8 - WS-DOB-8) / 10000
           IF WS-AGE < 18
               MOVE '1003' TO P-RESULT-CODE
               MOVE WS-AGE TO WS-ED-AGE
               STRING 'CLI-BR-003 CLIENT UNDER 18 (AGE '
                      FUNCTION TRIM(WS-ED-AGE) ')'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
      *> RULE CLI-BR-007 DUPLICATE TIN HASH + DOB -> 1007 UNLESS
      *> FORCE-NEW WITH COMPLIANCE APPROVAL
       3300-DUPLICATE.
           MOVE SPACES TO WS-H-DUP
           IF WS-DOB-8 = 0
               EXEC SQL
                   SELECT MIN(CLIENT_ID) INTO :WS-H-DUP
                     FROM WCL_CLI.CLI_CLIENT
                    WHERE TAX_ID_HASH = TRIM(:WS-H-TIN)
                      AND DOB IS NULL
               END-EXEC
           ELSE
               EXEC SQL
                   SELECT MIN(CLIENT_ID) INTO :WS-H-DUP
                     FROM WCL_CLI.CLI_CLIENT
                    WHERE TAX_ID_HASH = TRIM(:WS-H-TIN)
                      AND DOB = CAST(:WS-H-DOB AS DATE)
               END-EXEC
           END-IF
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-DUP = SPACES
               EXIT PARAGRAPH
           END-IF
           IF P-FORCE-NEW = 'Y' AND P-APPROVED-BY NOT = SPACES
               EXIT PARAGRAPH
           END-IF
           MOVE '1007' TO P-RESULT-CODE
           MOVE WS-H-DUP TO P-CLIENT-ID
           STRING 'CLI-BR-007 DUPLICATE CLIENT - EXISTING '
                  FUNCTION TRIM(WS-H-DUP)
               DELIMITED BY SIZE INTO P-RESULT-MSG.
      *> RULE CLI-BR-001 CLIENT ID = CL + 8-DIGIT SEQUENCE
       4000-CREATE.
           EXEC SQL
               SELECT NEXTVAL('WCL_CLI.CLI_CLIENT_SEQ') INTO :WS-H-SEQ
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-H-CLIENT
           STRING 'CL' WS-H-SEQ(2:8) DELIMITED BY SIZE
               INTO WS-H-CLIENT
           MOVE SPACES TO WS-H-NAME
           IF WS-H-FIRST = SPACES
               MOVE WS-H-LAST TO WS-H-NAME
           ELSE
               STRING FUNCTION TRIM(WS-H-FIRST) ' '
                      FUNCTION TRIM(WS-H-LAST)
                   DELIMITED BY SIZE INTO WS-H-NAME
           END-IF
      *> RULE CLI-BR-025 W-8BEN VALID TO THE END OF THE 3RD CALENDAR
      *> YEAR AFTER SIGNING (CLI-EX-4)
           IF WS-W8-8 > 0
               STRING P-W8-SIGN-DATE(1:4) '-12-31'
                   DELIMITED BY SIZE INTO WS-H-W8-EXP
               COMPUTE WS-W8-8 = WS-W8-8 + 30000
               MOVE WS-W8-8(1:4) TO WS-H-W8-EXP(1:4)
           END-IF
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_CLIENT
                   (CLIENT_ID, TYPE, NAME, TAX_ID_HASH, TIN_TYPE, DOB,
                    CITIZENSHIP, RESIDENCE, W9_STATUS, W8_EXPIRY,
                    RISK_RATING, PEP_FLAG, CIP_STATUS, STATUS,
                    UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-CLIENT), TRIM(:WS-H-TYPE),
                    TRIM(:WS-H-NAME), TRIM(:WS-H-TIN),
                    NULLIF(TRIM(:WS-H-TIN-TYPE), CHR(32)),
                    CASE WHEN LENGTH(TRIM(:WS-H-DOB)) = 0 THEN NULL
                         ELSE CAST(TRIM(:WS-H-DOB) AS DATE) END,
                    NULLIF(TRIM(:WS-H-CIT), CHR(32)),
                    NULLIF(TRIM(:WS-H-RES), CHR(32)),
                    NULLIF(TRIM(:WS-H-W9), CHR(32)),
                    NULLIF(TRIM(:WS-H-W8-EXP), CHR(32)),
                    'LOW', 'N', 'PEND', 'ACTIVE',
                    CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *> PEP IN A SECOND STATEMENT: GIXPP LEFT THE 11TH HOST VARIABLE
      *> OF THE INSERT UNSUBSTITUTED
           IF WS-H-PEP = 'Y'
               EXEC SQL
                   UPDATE WCL_CLI.CLI_CLIENT
                      SET PEP_FLAG = 'Y'
                    WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
           END-IF
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_INVEST_PROFILE
                   (INVEST_PROFILE_ID, OBJECTIVE, RISK_TOLERANCE,
                    LIQUID_NET_WORTH, UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-CLIENT),
                    NULLIF(TRIM(:WS-H-OBJ), CHR(32)),
                    NULLIF(:WS-H-RTOL, 0), :WS-H-LNW,
                    CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-CLIENT TO P-CLIENT-ID
           MOVE 'ACTIVE' TO P-STATUS
           MOVE 'PEND' TO P-CIP-STATUS
           STRING 'CLIENT ' WS-H-CLIENT ' CREATED, CIP PENDING'
               DELIMITED BY SIZE INTO P-RESULT-MSG
           IF WS-H-DUP NOT = SPACES
               STRING 'CLIENT ' WS-H-CLIENT
                      ' CREATED (FORCE-NEW APPROVED, DUPLICATE OF '
                      FUNCTION TRIM(WS-H-DUP) ')'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       7200-READ-STATUS.
           EXEC SQL
               SELECT COALESCE(STATUS, ' '), COALESCE(CIP_STATUS, ' ')
                 INTO :P-STATUS, :P-CIP-STATUS
                 FROM WCL_CLI.CLI_CLIENT
                WHERE CLIENT_ID = TRIM(:WS-H-CLIENT)
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE SPACES TO P-STATUS P-CIP-STATUS
           END-IF.
       7100-LOG-REQUEST.
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           MOVE SPACES TO WS-H-DUP
           IF P-RESULT-CODE = '0000' OR P-RESULT-CODE = '1007'
               MOVE P-CLIENT-ID TO WS-H-DUP
           END-IF
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP,
                    NULLIF(TRIM(:WS-H-DUP), CHR(32)),
                    TRIM(:WS-H-CODE), TRIM(:WS-H-MSG),
                    CURRENT_TIMESTAMP)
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
