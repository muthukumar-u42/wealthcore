      *================================================================*
      * ADVSP003 - TEAM AND REP CODE MAINTENANCE                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR MANAGEMENT SERVICE (JAVA), AD02 TEAM MAINT.  *
      * IN  : REQUEST ID, ACTION R REP CODE / T TEAM / M MEMBER,      *
      *       REP CODE, OWNER TYPE A ADVISOR OR T TEAM, OWNER ID,     *
      *       BRANCH, TEAM ID, TEAM NAME, ADVISOR ID, MEMBER PCT,     *
      *       USER.                                                   *
      * OUT : RESULT ID, STATUS.                                      *
      * ADV-BR-004: A TEAM REP CODE CREDITS A TEAM POOL, DISTRIBUTED  *
      * TO MEMBERS BY THE TEAM INTERNAL PERCENTAGES.                  *
      * R UPSERTS ADV_REP_CODE. OWNER TYPE A NEEDS AN EXISTING        *
      * ADVISOR; OWNER TYPE T NEEDS AN EXISTING TEAM.                 *
      * T UPSERTS ADV_TEAM.                                           *
      * M UPSERTS ADV_TEAM_MEMBER, KEY TEAM ID + ADVISOR ID. THE      *
      * MEMBER PERCENT MUST BE > 0 AND <= 100, AND THE TEAM TOTAL     *
      * INCLUDING THIS MEMBER MUST NOT EXCEED 100.                    *
      * PAYLOADS ARE JSON. THE SRS LISTS THESE TABLES WITHOUT         *
      * COLUMNS, SO THE KEYS ARE DEFINED HERE.                         *
      * IDEMPOTENT ON THE REQUEST ID (ADV_SP_REQUEST_LOG, WC-SP-004). *
      * RESULT : 0000 DONE; 1001 BAD INPUT; 1404 NOT FOUND;           *
      *          1009 TEAM PERCENT OVER 100; 8XXX.                    *
      * RULES  : ADV-BR-004, WC-SP-002, WC-SP-004                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVSP003.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ID                      PIC X(20).
       01  WS-H-OWNER                   PIC X(20).
       01  WS-H-TEAM                    PIC X(20).
       01  WS-H-ADV                     PIC X(8).
       01  WS-H-PAYLOAD                 PIC X(400).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'ADVSP003'.
       01  WS-H-CNT                     PIC S9(9) COMP.
       01  WS-H-SUM                     PIC S9(5)V9(4) COMP-3.
       01  WS-H-PCT                     PIC S9(5)V9(4) COMP-3.
       01  WS-PCT-TXT                   PIC X(12).
       01  WS-STATUS                    PIC X(8) VALUE 'ACTIVE'.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACTION                     PIC X(1).
       01  P-REP-CODE                   PIC X(8).
       01  P-OWNER-TYPE                 PIC X(1).
       01  P-OWNER-ID                   PIC X(20).
       01  P-BRANCH                     PIC X(6).
       01  P-TEAM-ID                    PIC X(8).
       01  P-TEAM-NAME                  PIC X(40).
       01  P-ADVISOR-ID                 PIC X(8).
       01  P-MEMBER-PCT                 PIC X(12).
       01  P-USER                       PIC X(8).
       01  P-RESULT-ID                  PIC X(20).
       01  P-STATUS                     PIC X(8).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACTION P-REP-CODE
               P-OWNER-TYPE P-OWNER-ID P-BRANCH P-TEAM-ID
               P-TEAM-NAME P-ADVISOR-ID P-MEMBER-PCT P-USER
               P-RESULT-ID P-STATUS P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-RESULT-ID P-STATUS
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-NORMALISE
           MOVE P-REQUEST-ID TO WS-H-REQ
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG,
                      COALESCE(ACCOUNT_NO, ' ')
                 INTO :WS-H-CODE, :WS-H-MSG, :WS-H-ID
                 FROM WCL_ADV.ADV_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               MOVE WS-H-ID   TO P-RESULT-ID
               IF WS-H-CODE = '0000'
                   MOVE 'ACTIVE' TO P-STATUS
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               EVALUATE P-ACTION
                   WHEN 'R' PERFORM 4000-REP
                   WHEN 'T' PERFORM 4100-TEAM
                   WHEN 'M' PERFORM 4200-MEMBER
               END-EVALUATE
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ACTION REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-REP-CODE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-OWNER-TYPE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-OWNER-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-BRANCH REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-TEAM-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-TEAM-NAME REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ADVISOR-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-MEMBER-PCT REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-USER REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-ACTION))
             TO P-ACTION
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-OWNER-TYPE))
             TO P-OWNER-TYPE
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-REP-CODE))
             TO P-REP-CODE
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-OWNER-ID))
             TO P-OWNER-ID
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-TEAM-ID))
             TO P-TEAM-ID
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-ADVISOR-ID))
             TO P-ADVISOR-ID.
       2000-VALIDATE.
           IF FUNCTION TRIM(P-REQUEST-ID) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 REQUEST ID REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-ACTION NOT = 'R' AND P-ACTION NOT = 'T'
              AND P-ACTION NOT = 'M'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 ACTION MUST BE R, T OR M'
                 TO P-RESULT-MSG
           END-IF.
       4000-REP.
           IF FUNCTION TRIM(P-REP-CODE) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 REP CODE REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-OWNER-TYPE NOT = 'A' AND P-OWNER-TYPE NOT = 'T'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 OWNER TYPE MUST BE A OR T'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(P-OWNER-ID) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 OWNER ID REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE P-OWNER-ID TO WS-H-OWNER
           IF P-OWNER-TYPE = 'A'
               EXEC SQL
                   SELECT COUNT(*) INTO :WS-H-CNT
                     FROM WCL_ADV.ADV_ADVISOR
                    WHERE ADVISOR_ID = TRIM(:WS-H-OWNER)
               END-EXEC
           ELSE
               EXEC SQL
                   SELECT COUNT(*) INTO :WS-H-CNT
                     FROM WCL_ADV.ADV_TEAM
                    WHERE TEAM_ID = TRIM(:WS-H-OWNER)
               END-EXEC
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1404' TO P-RESULT-CODE
               MOVE 'ADVSP003 OWNER NOT FOUND' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-H-PAYLOAD
           STRING '{"owner_type":"' P-OWNER-TYPE
                  '","owner_id":"'
                  FUNCTION TRIM(P-OWNER-ID)
                  '","branch":"'
                  FUNCTION TRIM(P-BRANCH)
                  '","status":"ACTIVE"}'
               DELIMITED BY SIZE INTO WS-H-PAYLOAD
           MOVE P-REP-CODE TO WS-H-ID
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_REP_CODE
                   (REP_CODE_ID, PAYLOAD, RUN_ID, UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-ID),
                    CAST(:WS-H-PAYLOAD AS JSONB),
                    'ADVSP003', CURRENT_TIMESTAMP, 1)
               ON CONFLICT (REP_CODE_ID) DO UPDATE
                  SET PAYLOAD = EXCLUDED.PAYLOAD,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = ADV_REP_CODE.UPD_SEQ + 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ID TO P-RESULT-ID
           MOVE 'ACTIVE' TO P-STATUS
           STRING 'REP CODE ' FUNCTION TRIM(WS-H-ID) ' SAVED'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       4100-TEAM.
           IF FUNCTION TRIM(P-TEAM-ID) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 TEAM ID REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(P-TEAM-NAME) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 TEAM NAME REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-H-PAYLOAD
           STRING '{"name":"' FUNCTION TRIM(P-TEAM-NAME)
                  '","rep_code":"'
                  FUNCTION TRIM(P-REP-CODE)
                  '","status":"ACTIVE"}'
               DELIMITED BY SIZE INTO WS-H-PAYLOAD
           MOVE P-TEAM-ID TO WS-H-ID
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_TEAM
                   (TEAM_ID, PAYLOAD, RUN_ID, UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-ID),
                    CAST(:WS-H-PAYLOAD AS JSONB),
                    'ADVSP003', CURRENT_TIMESTAMP, 1)
               ON CONFLICT (TEAM_ID) DO UPDATE
                  SET PAYLOAD = EXCLUDED.PAYLOAD,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = ADV_TEAM.UPD_SEQ + 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ID TO P-RESULT-ID
           MOVE 'ACTIVE' TO P-STATUS
           STRING 'TEAM ' FUNCTION TRIM(WS-H-ID) ' SAVED'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       4200-MEMBER.
           IF FUNCTION TRIM(P-TEAM-ID) = SPACES
              OR FUNCTION TRIM(P-ADVISOR-ID) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 TEAM ID AND ADVISOR ID REQUIRED'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION TRIM(P-MEMBER-PCT) TO WS-PCT-TXT
           IF WS-PCT-TXT = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 MEMBER PERCENT REQUIRED'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-H-PCT = FUNCTION NUMVAL(WS-PCT-TXT)
           IF WS-H-PCT <= 0 OR WS-H-PCT > 100
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP003 MEMBER PERCENT MUST BE > 0 AND <= 100'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE P-TEAM-ID TO WS-H-TEAM
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_ADV.ADV_TEAM
                WHERE TEAM_ID = TRIM(:WS-H-TEAM)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1404' TO P-RESULT-CODE
               MOVE 'ADVSP003 TEAM NOT FOUND' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE P-ADVISOR-ID TO WS-H-ADV
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT = 0
               MOVE '1404' TO P-RESULT-CODE
               MOVE 'ADVSP003 ADVISOR NOT FOUND' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-H-ID
           STRING FUNCTION TRIM(P-TEAM-ID) '-'
                  FUNCTION TRIM(P-ADVISOR-ID)
               DELIMITED BY SIZE INTO WS-H-ID
           EXEC SQL
               SELECT COALESCE(SUM(CAST(
                    JSONB_EXTRACT_PATH_TEXT(PAYLOAD, 'pct')
                    AS NUMERIC)), 0)
                 INTO :WS-H-SUM
                 FROM WCL_ADV.ADV_TEAM_MEMBER
                WHERE JSONB_EXTRACT_PATH_TEXT(PAYLOAD, 'team_id')
                    = TRIM(:WS-H-TEAM)
                  AND TEAM_MEMBER_ID <> TRIM(:WS-H-ID)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-SUM + WS-H-PCT > 100
               MOVE '1009' TO P-RESULT-CODE
               MOVE 'ADV-BR-004 TEAM PERCENT WOULD EXCEED 100'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-H-PAYLOAD
           STRING '{"team_id":"' FUNCTION TRIM(P-TEAM-ID)
                  '","advisor_id":"'
                  FUNCTION TRIM(P-ADVISOR-ID)
                  '","pct":"' FUNCTION TRIM(P-MEMBER-PCT)
                  '","status":"ACTIVE"}'
               DELIMITED BY SIZE INTO WS-H-PAYLOAD
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_TEAM_MEMBER
                   (TEAM_MEMBER_ID, PAYLOAD, RUN_ID, UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-ID),
                    CAST(:WS-H-PAYLOAD AS JSONB),
                    'ADVSP003', CURRENT_TIMESTAMP, 1)
               ON CONFLICT (TEAM_MEMBER_ID) DO UPDATE
                  SET PAYLOAD = EXCLUDED.PAYLOAD,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = ADV_TEAM_MEMBER.UPD_SEQ + 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ID TO P-RESULT-ID
           MOVE 'ACTIVE' TO P-STATUS
           STRING 'TEAM MEMBER ' FUNCTION TRIM(WS-H-ID) ' SAVED'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       7100-LOG-REQUEST.
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           MOVE P-RESULT-ID TO WS-H-ID
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP,
                    NULLIF(TRIM(:WS-H-ID), CHR(32)),
                    TRIM(:WS-H-CODE), TRIM(:WS-H-MSG),
                    CURRENT_TIMESTAMP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EXEC SQL COMMIT END-EXEC.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
