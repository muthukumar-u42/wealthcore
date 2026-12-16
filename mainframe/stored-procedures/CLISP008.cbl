      *================================================================*
      * CLISP008 - BENEFICIARY MAINTENANCE (CL07)                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT SERVICING (JAVA), CL07 BENEFICIARY.            *
      * IN  : REQUEST ID, ACCOUNT, ACTION A ADD / C CHANGE SHARE /     *
      *       R REMOVE, BENEFICIARY ID (C / R), TIER P PRIMARY /       *
      *       K CONTINGENT (A), NAME, RELATION (SPOUSE CHILD PARENT    *
      *       SIBLING TRUST ESTATE OTHER), DATE OF BIRTH YYYYMMDD      *
      *       (OPTIONAL), SHARE PERCENT nnn.nn (A / C), USER.          *
      * OUT : BENEFICIARY ID, ACTIVE COUNT ON THE ACCOUNT, PRIMARY     *
      *       TOTAL AND CONTINGENT TOTAL AFTER THE CHANGE.             *
      * BENEFICIARIES ARE STORED IN CLI_BENEFICIARY (PAYLOAD JSON).    *
      * CLI_BENEFICIARY IS "SHAPE PENDING" IN THE SRS; THE PAYLOAD     *
      * KEYS ARE DEFINED HERE: account_no, tier, name, relation, dob,  *
      * share, status, added_on, added_by, ended_on, request_id.       *
      * BENEFICIARY ID = ACCOUNT + B + 2-DIGIT SEQUENCE (01-99).       *
      * RULES: THE ACTIVE SHARES OF A TIER NEVER EXCEED 100.00; A      *
      * TIER HOLDS AT MOST 10 ACTIVE BENEFICIARIES; THE SAME NAME IS   *
      * NOT ADDED TWICE TO ONE TIER (1409). REMOVE ENDS THE ROW        *
      * (STATUS REMOVED, ENDED_ON = TODAY), HISTORY KEPT. A CLOSED     *
      * ACCOUNT IS NOT MAINTAINED (CLI-BR-031). THE TOTALS ARE        *
      * RETURNED SO THE CALLER SEES A TIER THAT IS NOT YET 100.00.     *
      * IDEMPOTENT ON THE REQUEST ID (CLI_SP_REQUEST_LOG, WC-SP-004);  *
      * THE OUTPUTS OF THE FIRST CALL ARE KEPT IN REQUEST_JSON.        *
      * RESULT : 0000 DONE; 1001 BAD INPUT; 1031 ACCOUNT CLOSED;       *
      *          1404 ACCOUNT / BENEFICIARY NOT FOUND; 1409 TIER OVER  *
      *          100, TIER FULL OR DUPLICATE NAME; 8XXX.               *
      * RULES  : CLI-BR-031, WC-SP-002, WC-SP-004                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLISP008.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-BENE                    PIC X(20).
       01  WS-H-TIER                    PIC X(1).
       01  WS-H-NAME                    PIC X(40).
       01  WS-H-REL                     PIC X(8).
       01  WS-H-DOB                     PIC X(10).
       01  WS-H-SHARE                   PIC S9(3)V99 COMP-3.
       01  WS-OLD-SHARE                 PIC S9(3)V99 COMP-3.
       01  WS-H-USER                    PIC X(8).
       01  WS-H-PAYLOAD                 PIC X(1000).
       01  WS-H-SUM                     PIC S9(5)V99 COMP-3.
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-SEQ                     PIC S9(4) COMP-3.
       01  WS-H-ACTIVE                  PIC S9(9) COMP-3.
       01  WS-H-PRIM                    PIC S9(5)V99 COMP-3.
       01  WS-H-CONT                    PIC S9(5)V99 COMP-3.
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-JSON                    PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'CLISP008'.
       01  WS-H-TODAY                   PIC X(10).
       01  WS-TODAY-8                   PIC X(8).
       01  WS-SHARE-TXT                 PIC X(6).
       01  WS-SHARE-OK                  PIC X(1).
       01  WS-I                         PIC 9(2).
       01  WS-DOTS                      PIC 9(2).
       01  WS-DEC                       PIC 9(2).
       01  WS-ED-SEQ                    PIC 99.
       01  WS-ED-CNT                    PIC ZZZ9.
       01  WS-ED-SUM                    PIC ZZ9.99.
       01  WS-ED-SHARE                  PIC ZZ9.99.
       01  WS-REPLAY.
           05  WS-RP-BENE               PIC X(20).
           05  WS-RP-CNT                PIC X(4).
           05  WS-RP-PRIM               PIC X(6).
           05  WS-RP-CONT               PIC X(6).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-ACTION                     PIC X(1).
       01  P-BENEFICIARY-ID             PIC X(20).
       01  P-TIER                       PIC X(1).
       01  P-NAME                       PIC X(40).
       01  P-RELATION                   PIC X(8).
       01  P-DOB                        PIC X(8).
       01  P-SHARE                      PIC X(6).
       01  P-USER                       PIC X(8).
       01  P-OUT-BENEFICIARY-ID         PIC X(20).
       01  P-ACTIVE-COUNT               PIC X(4).
       01  P-PRIMARY-TOTAL              PIC X(6).
       01  P-CONTINGENT-TOTAL           PIC X(6).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-ACTION
               P-BENEFICIARY-ID P-TIER P-NAME P-RELATION P-DOB
               P-SHARE P-USER P-OUT-BENEFICIARY-ID P-ACTIVE-COUNT
               P-PRIMARY-TOTAL P-CONTINGENT-TOTAL P-RESULT-CODE
               P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-OUT-BENEFICIARY-ID
                          P-ACTIVE-COUNT P-PRIMARY-TOTAL
                          P-CONTINGENT-TOTAL
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-NORMALISE
           MOVE P-REQUEST-ID TO WS-H-REQ
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           EXEC SQL
               SELECT CAST(CURRENT_DATE AS CHAR(10)) INTO :WS-H-TODAY
           END-EXEC
           STRING WS-H-TODAY(1:4) WS-H-TODAY(6:2) WS-H-TODAY(9:2)
               DELIMITED BY SIZE INTO WS-TODAY-8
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
                   MOVE WS-RP-BENE TO P-OUT-BENEFICIARY-ID
                   MOVE WS-RP-CNT  TO P-ACTIVE-COUNT
                   MOVE WS-RP-PRIM TO P-PRIMARY-TOTAL
                   MOVE WS-RP-CONT TO P-CONTINGENT-TOTAL
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2500-ACCOUNT
           END-IF
           IF P-RESULT-CODE = '0000'
               EVALUATE P-ACTION
                   WHEN 'A' PERFORM 3000-ADD
                   WHEN 'C' PERFORM 4000-CHANGE
                   WHEN 'R' PERFORM 5000-REMOVE
               END-EVALUATE
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 6000-TOTALS
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ACCOUNT-NO REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ACTION REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-BENEFICIARY-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-TIER REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-NAME REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-RELATION REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-DOB REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-SHARE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-USER REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(P-ACCOUNT-NO) TO P-ACCOUNT-NO
           MOVE FUNCTION UPPER-CASE(P-ACTION) TO P-ACTION
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-BENEFICIARY-ID))
             TO P-BENEFICIARY-ID
           MOVE FUNCTION UPPER-CASE(P-TIER) TO P-TIER
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-NAME)) TO P-NAME
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-RELATION))
             TO P-RELATION
           MOVE FUNCTION TRIM(P-DOB) TO P-DOB
           MOVE FUNCTION TRIM(P-SHARE) TO WS-SHARE-TXT
           MOVE WS-SHARE-TXT TO P-SHARE
           MOVE FUNCTION UPPER-CASE(P-USER) TO P-USER
           MOVE P-BENEFICIARY-ID TO WS-H-BENE
           MOVE P-TIER TO WS-H-TIER
           MOVE P-NAME TO WS-H-NAME
           MOVE P-RELATION TO WS-H-REL
           MOVE P-USER TO WS-H-USER
           MOVE SPACES TO WS-H-DOB.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-REQUEST-ID = SPACES
                   MOVE 'CLISP008 REQUEST ID IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-ACCOUNT-NO = SPACES
                   MOVE 'CLISP008 ACCOUNT IS REQUIRED' TO P-RESULT-MSG
               WHEN P-ACTION NOT = 'A' AND NOT = 'C' AND NOT = 'R'
                   MOVE 'CLISP008 ACTION MUST BE A, C OR R'
                     TO P-RESULT-MSG
               WHEN P-USER = SPACES
                   MOVE 'CLISP008 USER IS REQUIRED' TO P-RESULT-MSG
               WHEN P-ACTION NOT = 'A' AND P-BENEFICIARY-ID = SPACES
                   MOVE 'CLISP008 BENEFICIARY ID IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-ACTION = 'A' AND P-TIER NOT = 'P'
                    AND P-TIER NOT = 'K'
                   MOVE 'CLISP008 TIER MUST BE P (PRIMARY) OR K'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG = SPACES AND P-TIER = 'K'
              AND P-ACTION = 'A'
               CONTINUE
           END-IF
           IF P-RESULT-MSG = SPACES AND P-ACTION = 'A'
               PERFORM 2100-VALIDATE-ADD
           END-IF
           IF P-RESULT-MSG = SPACES
              AND (P-ACTION = 'A' OR P-ACTION = 'C')
               PERFORM 2200-PARSE-SHARE
           END-IF
           IF P-RESULT-MSG = SPACES AND P-ACTION = 'A'
              AND P-DOB NOT = SPACES
               PERFORM 2300-CHECK-DOB
           END-IF
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
           END-IF.
       2100-VALIDATE-ADD.
           EVALUATE TRUE
               WHEN P-NAME = SPACES
                   MOVE 'CLISP008 BENEFICIARY NAME IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-RELATION NOT = 'SPOUSE' AND NOT = 'CHILD'
                    AND NOT = 'PARENT' AND NOT = 'SIBLING'
                    AND NOT = 'TRUST' AND NOT = 'ESTATE'
                    AND NOT = 'OTHER'
                   STRING 'CLISP008 RELATION: SPOUSE CHILD PARENT'
                          ' SIBLING TRUST ESTATE OTHER'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
           END-EVALUATE.
      *> SHARE: 1 TO 3 DIGITS, OPTIONAL DECIMAL POINT AND 1-2 DECIMALS,
      *> GREATER THAN 0 AND AT MOST 100.00
       2200-PARSE-SHARE.
           MOVE 'Y' TO WS-SHARE-OK
           MOVE 0 TO WS-DOTS WS-DEC
           IF P-SHARE = SPACES
               MOVE 'N' TO WS-SHARE-OK
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > 6 OR P-SHARE(WS-I:1) = SPACE
               IF P-SHARE(WS-I:1) = '.'
                   ADD 1 TO WS-DOTS
               ELSE
                   IF P-SHARE(WS-I:1) IS NOT NUMERIC
                       MOVE 'N' TO WS-SHARE-OK
                   ELSE
                       IF WS-DOTS > 0
                           ADD 1 TO WS-DEC
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-DOTS > 1 OR WS-DEC > 2
               MOVE 'N' TO WS-SHARE-OK
           END-IF
           IF WS-DOTS = 1 AND WS-DEC = 0
               MOVE 'N' TO WS-SHARE-OK
           END-IF
           IF WS-SHARE-OK = 'Y'
               COMPUTE WS-H-SHARE = FUNCTION NUMVAL(P-SHARE)
               IF WS-H-SHARE <= 0 OR WS-H-SHARE > 100
                   MOVE 'N' TO WS-SHARE-OK
               END-IF
           END-IF
           IF WS-SHARE-OK = 'N'
               MOVE 'CLISP008 SHARE MUST BE A PERCENT > 0 UP TO 100.00'
                 TO P-RESULT-MSG
           END-IF.
       2300-CHECK-DOB.
           IF P-DOB IS NOT NUMERIC OR P-DOB > WS-TODAY-8
               MOVE 'CLISP008 DATE OF BIRTH MUST BE YYYYMMDD NOT FUTURE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-DOB(5:2) < '01' OR P-DOB(5:2) > '12'
              OR P-DOB(7:2) < '01' OR P-DOB(7:2) > '31'
               MOVE 'CLISP008 DATE OF BIRTH MUST BE A VALID YYYYMMDD'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           STRING P-DOB(1:4) '-' P-DOB(5:2) '-' P-DOB(7:2)
               DELIMITED BY SIZE INTO WS-H-DOB.
       2500-ACCOUNT.
           EXEC SQL
               SELECT COALESCE(STATUS, ' ') INTO :WS-H-STATUS
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = TRIM(:WS-H-ACCT)
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLISP008 ACCOUNT ' P-ACCOUNT-NO ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
      *> RULE CLI-BR-031 A CLOSED ACCOUNT IS NOT MAINTAINED
           IF WS-H-STATUS = 'CLOSED'
               MOVE '1031' TO P-RESULT-CODE
               STRING 'CLI-BR-031 ACCOUNT ' P-ACCOUNT-NO ' IS CLOSED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       3000-ADD.
           PERFORM 3100-TIER-STATS
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1409' TO P-RESULT-CODE
               STRING 'CLISP008 ' FUNCTION TRIM(P-NAME)
                      ' IS ALREADY A BENEFICIARY OF THIS TIER'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-ACTIVE >= 10
               MOVE '1409' TO P-RESULT-CODE
               MOVE 'CLISP008 TIER ALREADY HOLDS 10 BENEFICIARIES'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-SUM + WS-H-SHARE > 100
               PERFORM 3200-OVER-100
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COALESCE(MAX(CAST(SUBSTR(BENEFICIARY_ID,
                      12, 2) AS INTEGER)), 0)
                 INTO :WS-H-SEQ
                 FROM WCL_CLI.CLI_BENEFICIARY
                WHERE PAYLOAD ->> 'account_no' = TRIM(:WS-H-ACCT)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-SEQ >= 99
               MOVE '1409' TO P-RESULT-CODE
               MOVE 'CLISP008 BENEFICIARY SEQUENCE EXHAUSTED'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-H-SEQ
           MOVE WS-H-SEQ TO WS-ED-SEQ
           MOVE SPACES TO WS-H-BENE
           STRING FUNCTION TRIM(P-ACCOUNT-NO) 'B' WS-ED-SEQ
               DELIMITED BY SIZE INTO WS-H-BENE
           PERFORM 3300-BUILD-PAYLOAD
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_BENEFICIARY
                   (BENEFICIARY_ID, PAYLOAD, UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-BENE), CAST(:WS-H-PAYLOAD AS JSONB),
                       CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-BENE TO P-OUT-BENEFICIARY-ID
           MOVE WS-H-SHARE TO WS-ED-SHARE
           STRING 'BENEFICIARY ' FUNCTION TRIM(WS-H-BENE) ' ADDED ('
                  P-TIER ' ' FUNCTION TRIM(WS-ED-SHARE) '%)'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
      *> ACTIVE ROWS OF THE TIER: COUNT, SHARE SUM, SAME NAME COUNT
       3100-TIER-STATS.
           EXEC SQL
               SELECT COUNT(*),
                      COALESCE(SUM(CAST(PAYLOAD ->> 'share'
                                        AS NUMERIC)), 0),
                      COALESCE(SUM(CASE WHEN UPPER(PAYLOAD ->> 'name')
                                        = TRIM(:WS-H-NAME)
                                   THEN 1 ELSE 0 END), 0)
                 INTO :WS-H-ACTIVE, :WS-H-SUM, :WS-H-CNT
                 FROM WCL_CLI.CLI_BENEFICIARY
                WHERE PAYLOAD ->> 'account_no' = TRIM(:WS-H-ACCT)
                  AND PAYLOAD ->> 'tier' = :WS-H-TIER
                  AND PAYLOAD ->> 'status' = 'ACTIVE'
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF.
       3200-OVER-100.
           MOVE '1409' TO P-RESULT-CODE
           MOVE WS-H-SUM TO WS-ED-SUM
           MOVE WS-H-SHARE TO WS-ED-SHARE
           STRING 'CLISP008 TIER ' WS-H-TIER ' TOTAL '
                  FUNCTION TRIM(WS-ED-SUM) ' + '
                  FUNCTION TRIM(WS-ED-SHARE) ' EXCEEDS 100.00'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       3300-BUILD-PAYLOAD.
           EXEC SQL
               SELECT CAST(JSONB_BUILD_OBJECT(
                   'account_no', TRIM(:WS-H-ACCT),
                   'tier', :WS-H-TIER,
                   'name', TRIM(:WS-H-NAME),
                   'relation', TRIM(:WS-H-REL),
                   'dob', NULLIF(TRIM(:WS-H-DOB), CHR(32)),
                   'share', CAST(:WS-H-SHARE AS NUMERIC(5,2)),
                   'status', 'ACTIVE',
                   'added_on', :WS-H-TODAY,
                   'added_by', TRIM(:WS-H-USER),
                   'ended_on', NULL,
                   'request_id', TRIM(:WS-H-REQ)) AS VARCHAR(1000))
                 INTO :WS-H-PAYLOAD
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF.
       4000-CHANGE.
           PERFORM 4500-READ-BENEFICIARY
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           PERFORM 3100-TIER-STATS
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           IF WS-H-SUM - WS-OLD-SHARE + WS-H-SHARE > 100
               COMPUTE WS-H-SUM = WS-H-SUM - WS-OLD-SHARE
               PERFORM 3200-OVER-100
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               UPDATE WCL_CLI.CLI_BENEFICIARY
                  SET PAYLOAD = PAYLOAD || JSONB_BUILD_OBJECT(
                          'share', CAST(:WS-H-SHARE AS NUMERIC(5,2)),
                          'changed_by', TRIM(:WS-H-USER),
                          'changed_on', :WS-H-TODAY),
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE BENEFICIARY_ID = TRIM(:WS-H-BENE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-BENE TO P-OUT-BENEFICIARY-ID
           MOVE WS-OLD-SHARE TO WS-ED-SUM
           MOVE WS-H-SHARE TO WS-ED-SHARE
           STRING 'BENEFICIARY ' FUNCTION TRIM(WS-H-BENE) ' SHARE '
                  FUNCTION TRIM(WS-ED-SUM) '% -> '
                  FUNCTION TRIM(WS-ED-SHARE) '%'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       4500-READ-BENEFICIARY.
           EXEC SQL
               SELECT COALESCE(PAYLOAD ->> 'tier', ' '),
                      COALESCE(PAYLOAD ->> 'name', ' '),
                      COALESCE(CAST(PAYLOAD ->> 'share' AS NUMERIC), 0)
                 INTO :WS-H-TIER, :WS-H-NAME, :WS-OLD-SHARE
                 FROM WCL_CLI.CLI_BENEFICIARY
                WHERE BENEFICIARY_ID = TRIM(:WS-H-BENE)
                  AND PAYLOAD ->> 'account_no' = TRIM(:WS-H-ACCT)
                  AND PAYLOAD ->> 'status' = 'ACTIVE'
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'CLISP008 BENEFICIARY '
                          FUNCTION TRIM(P-BENEFICIARY-ID)
                          ' NOT ACTIVE ON ' P-ACCOUNT-NO
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
           END-EVALUATE.
       5000-REMOVE.
           PERFORM 4500-READ-BENEFICIARY
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               UPDATE WCL_CLI.CLI_BENEFICIARY
                  SET PAYLOAD = PAYLOAD || JSONB_BUILD_OBJECT(
                          'status', 'REMOVED',
                          'ended_on', :WS-H-TODAY,
                          'removed_by', TRIM(:WS-H-USER)),
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE BENEFICIARY_ID = TRIM(:WS-H-BENE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-BENE TO P-OUT-BENEFICIARY-ID
           STRING 'BENEFICIARY ' FUNCTION TRIM(WS-H-BENE) ' REMOVED'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       6000-TOTALS.
           EXEC SQL
               SELECT COUNT(*),
                      COALESCE(SUM(CASE WHEN PAYLOAD ->> 'tier' = 'P'
                           THEN CAST(PAYLOAD ->> 'share' AS NUMERIC)
                           ELSE 0 END), 0),
                      COALESCE(SUM(CASE WHEN PAYLOAD ->> 'tier' = 'K'
                           THEN CAST(PAYLOAD ->> 'share' AS NUMERIC)
                           ELSE 0 END), 0)
                 INTO :WS-H-ACTIVE, :WS-H-PRIM, :WS-H-CONT
                 FROM WCL_CLI.CLI_BENEFICIARY
                WHERE PAYLOAD ->> 'account_no' = TRIM(:WS-H-ACCT)
                  AND PAYLOAD ->> 'status' = 'ACTIVE'
           END-EXEC
           IF SQLCODE NOT = 0
               IF P-RESULT-CODE = '0000'
                   PERFORM 9000-SQL-ERROR
               END-IF
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ACTIVE TO WS-ED-CNT
           MOVE WS-ED-CNT TO P-ACTIVE-COUNT
           INSPECT P-ACTIVE-COUNT REPLACING LEADING SPACE BY '0'
           MOVE WS-H-PRIM TO WS-ED-SUM
           MOVE WS-ED-SUM TO P-PRIMARY-TOTAL
           MOVE FUNCTION TRIM(P-PRIMARY-TOTAL) TO P-PRIMARY-TOTAL
           MOVE WS-H-CONT TO WS-ED-SUM
           MOVE WS-ED-SUM TO P-CONTINGENT-TOTAL
           MOVE FUNCTION TRIM(P-CONTINGENT-TOTAL)
             TO P-CONTINGENT-TOTAL.
       7100-LOG-REQUEST.
           MOVE SPACES TO WS-H-JSON
           IF P-RESULT-CODE = '0000'
               MOVE P-OUT-BENEFICIARY-ID TO WS-RP-BENE
               MOVE P-ACTIVE-COUNT TO WS-RP-CNT
               MOVE P-PRIMARY-TOTAL TO WS-RP-PRIM
               MOVE P-CONTINGENT-TOTAL TO WS-RP-CONT
               MOVE WS-REPLAY TO WS-H-JSON
           END-IF
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, REQUEST_JSON, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP,
                    NULLIF(TRIM(:WS-H-ACCT), CHR(32)),
                    TRIM(:WS-H-CODE), TRIM(:WS-H-MSG),
                    NULLIF(TRIM(:WS-H-JSON), CHR(32)),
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
