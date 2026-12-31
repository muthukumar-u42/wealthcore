      *================================================================*
      * ADVSP001 - CREATE ADVISOR                                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR MANAGEMENT SERVICE (JAVA) AFTER ONBOARDING.   *
      * IN  : REQUEST ID, ADVISOR ID (BLANK = ASSIGN THE NEXT ID),     *
      *       NAME, CRD NUMBER, HIRE DATE YYYYMMDD (BLANK = TODAY),    *
      *       BRANCH, REGISTRATIONS (S7 / S65 / S66), STATES, USER.    *
      * OUT : ADVISOR ID, STATUS.                                      *
      * ADV-BR-001: ADVISOR ID = ADV + 5 DIGITS. AN ADVISOR IS ACTIVE  *
      * ONLY WITH A VALID REGISTRATION (S7, S65 OR S66). THE STATE     *
      * LICENCE IS CHECKED LATER BY ADVSP005 AGAINST THE CLIENT'S      *
      * RESIDENCE, SO STATES ARE STORED HERE AND NOT REQUIRED.         *
      * A BLANK ADVISOR ID TAKES THE NEXT NUMBER AFTER THE HIGHEST     *
      * ADV##### ALREADY STORED, STARTING AT ADV10001.                 *
      * STATUS ACTIVE WHEN AT LEAST ONE REGISTRATION IS PRESENT,       *
      * OTHERWISE PENDING.                                             *
      * IDEMPOTENT ON THE REQUEST ID (ADV_SP_REQUEST_LOG, WC-SP-004):  *
      * A REPLAY RETURNS THE ADVISOR ID AND RESULT OF THE FIRST CALL.  *
      * RESULT : 0000 CREATED; 1001 BAD INPUT; 1002 NAME OR BRANCH     *
      *          MISSING; 1007 ADVISOR ID ALREADY EXISTS; 1008 CRD     *
      *          NUMBER ALREADY USED; 8XXX.                            *
      * RULES  : ADV-BR-001, WC-SP-002, WC-SP-004                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVSP001.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ADV                     PIC X(8).
       01  WS-H-NAME                    PIC X(40).
       01  WS-H-CRD                     PIC X(20).
       01  WS-H-HIRE                    PIC X(10).
       01  WS-H-BRANCH                  PIC X(6).
       01  WS-H-REG                     PIC X(40).
       01  WS-H-STATES                  PIC X(40).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'ADVSP001'.
       01  WS-H-TODAY                   PIC X(10).
       01  WS-H-CNT                     PIC S9(9) COMP.
       01  WS-H-MAX                     PIC S9(9) COMP.
       01  WS-H-DUP                     PIC X(8).
       01  WS-NEXT                      PIC 9(5).
       01  WS-I                         PIC 9(2).
       01  WS-TOK                       PIC X(8).
       01  WS-TOK-LEN                   PIC 9(2).
       01  WS-REG-CNT                   PIC 9(2).
       01  WS-BAD                       PIC X(1).
       01  WS-DATE-OK                   PIC X(1).
       01  WS-Y                         PIC 9(4).
       01  WS-M                         PIC 9(2).
       01  WS-D                         PIC 9(2).
       01  WS-DIM                       PIC 9(2).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ADVISOR-ID                 PIC X(8).
       01  P-NAME                       PIC X(40).
       01  P-CRD-NO                     PIC X(20).
       01  P-HIRE-DATE                  PIC X(8).
       01  P-BRANCH                     PIC X(6).
       01  P-REGISTRATIONS              PIC X(40).
       01  P-STATES                     PIC X(40).
       01  P-USER                       PIC X(8).
       01  P-ADVISOR-ID-OUT             PIC X(8).
       01  P-STATUS                     PIC X(10).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ADVISOR-ID P-NAME
               P-CRD-NO P-HIRE-DATE P-BRANCH P-REGISTRATIONS
               P-STATES P-USER P-ADVISOR-ID-OUT P-STATUS
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-ADVISOR-ID-OUT P-STATUS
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
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME ADVISOR
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG,
                      COALESCE(ACCOUNT_NO, ' ')
                 INTO :WS-H-CODE, :WS-H-MSG, :WS-H-DUP
                 FROM WCL_ADV.ADV_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               MOVE WS-H-DUP  TO P-ADVISOR-ID-OUT
               IF WS-H-CODE = '0000'
                   PERFORM 7200-READ-STATUS
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-CREATE
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ADVISOR-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-NAME REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-CRD-NO REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-HIRE-DATE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-BRANCH REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-REGISTRATIONS REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-STATES REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-USER REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-ADVISOR-ID))
             TO P-ADVISOR-ID
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-REGISTRATIONS))
             TO P-REGISTRATIONS
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-STATES))
             TO P-STATES.
       2000-VALIDATE.
           IF FUNCTION TRIM(P-REQUEST-ID) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP001 REQUEST ID REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(P-NAME) = SPACES
               MOVE '1002' TO P-RESULT-CODE
               MOVE 'ADVSP001 NAME REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(P-BRANCH) = SPACES
               MOVE '1002' TO P-RESULT-CODE
               MOVE 'ADVSP001 BRANCH REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-ADVISOR-ID NOT = SPACES
               IF P-ADVISOR-ID(1:3) NOT = 'ADV'
                  OR P-ADVISOR-ID(4:5) IS NOT NUMERIC
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'ADV-BR-001 ADVISOR ID MUST BE ADV + 5 DIGITS'
                     TO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF P-HIRE-DATE NOT = SPACES
               PERFORM 2100-CHECK-DATE
               IF WS-DATE-OK NOT = 'Y'
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'ADVSP001 HIRE DATE MUST BE YYYYMMDD'
                     TO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           PERFORM 2200-CHECK-REGS
           IF WS-BAD = 'Y'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADV-BR-001 REGISTRATION MUST BE S7, S65 OR S66'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 2300-CHECK-STATES
           IF WS-BAD = 'Y'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP001 STATE MUST BE A 2-LETTER CODE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF.
       2100-CHECK-DATE.
           MOVE 'N' TO WS-DATE-OK
           IF P-HIRE-DATE IS NOT NUMERIC
               EXIT PARAGRAPH
           END-IF
           MOVE P-HIRE-DATE(1:4) TO WS-Y
           MOVE P-HIRE-DATE(5:2) TO WS-M
           MOVE P-HIRE-DATE(7:2) TO WS-D
           IF WS-Y < 1900 OR WS-M < 1 OR WS-M > 12 OR WS-D < 1
               EXIT PARAGRAPH
           END-IF
           MOVE 31 TO WS-DIM
           IF WS-M = 4 OR WS-M = 6 OR WS-M = 9 OR WS-M = 11
               MOVE 30 TO WS-DIM
           END-IF
           IF WS-M = 2
               MOVE 28 TO WS-DIM
               IF FUNCTION MOD(WS-Y, 4) = 0
                  AND (FUNCTION MOD(WS-Y, 100) NOT = 0
                       OR FUNCTION MOD(WS-Y, 400) = 0)
                   MOVE 29 TO WS-DIM
               END-IF
           END-IF
           IF WS-D <= WS-DIM
               MOVE 'Y' TO WS-DATE-OK
           END-IF.
       2200-CHECK-REGS.
           MOVE 'N' TO WS-BAD
           MOVE 0 TO WS-REG-CNT
           MOVE SPACES TO WS-TOK
           MOVE 0 TO WS-TOK-LEN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 40
               IF P-REGISTRATIONS(WS-I:1) = SPACE
                  OR P-REGISTRATIONS(WS-I:1) = ','
                   PERFORM 2210-END-TOKEN
               ELSE
                   ADD 1 TO WS-TOK-LEN
                   IF WS-TOK-LEN <= 8
                       MOVE P-REGISTRATIONS(WS-I:1)
                         TO WS-TOK(WS-TOK-LEN:1)
                   ELSE
                       MOVE 'Y' TO WS-BAD
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 2210-END-TOKEN.
       2210-END-TOKEN.
           IF WS-TOK-LEN = 0
               EXIT PARAGRAPH
           END-IF
           IF WS-TOK = 'S7' OR WS-TOK = 'S65' OR WS-TOK = 'S66'
               ADD 1 TO WS-REG-CNT
           ELSE
               MOVE 'Y' TO WS-BAD
           END-IF
           MOVE SPACES TO WS-TOK
           MOVE 0 TO WS-TOK-LEN.
       2300-CHECK-STATES.
           MOVE 'N' TO WS-BAD
           MOVE SPACES TO WS-TOK
           MOVE 0 TO WS-TOK-LEN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 40
               IF P-STATES(WS-I:1) = SPACE
                  OR P-STATES(WS-I:1) = ','
                   PERFORM 2310-END-STATE
               ELSE
                   ADD 1 TO WS-TOK-LEN
                   IF WS-TOK-LEN <= 8
                       MOVE P-STATES(WS-I:1) TO WS-TOK(WS-TOK-LEN:1)
                   ELSE
                       MOVE 'Y' TO WS-BAD
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 2310-END-STATE.
       2310-END-STATE.
           IF WS-TOK-LEN = 0
               EXIT PARAGRAPH
           END-IF
           IF WS-TOK-LEN NOT = 2
              OR WS-TOK(1:1) IS NOT ALPHABETIC
              OR WS-TOK(2:1) IS NOT ALPHABETIC
               MOVE 'Y' TO WS-BAD
           END-IF
           MOVE SPACES TO WS-TOK
           MOVE 0 TO WS-TOK-LEN.
       4000-CREATE.
           IF P-ADVISOR-ID = SPACES
               PERFORM 4100-NEXT-ID
           ELSE
               MOVE P-ADVISOR-ID TO WS-H-ADV
           END-IF
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ADV TO WS-H-DUP
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID = TRIM(:WS-H-DUP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1007' TO P-RESULT-CODE
               MOVE WS-H-ADV TO P-ADVISOR-ID-OUT
               STRING 'ADVSP001 ADVISOR ' WS-H-ADV ' ALREADY EXISTS'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION TRIM(P-CRD-NO) TO WS-H-CRD
           IF WS-H-CRD NOT = SPACES
               EXEC SQL
                   SELECT COUNT(*) INTO :WS-H-CNT
                     FROM WCL_ADV.ADV_ADVISOR
                    WHERE CRD_NO = TRIM(:WS-H-CRD)
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
               IF WS-H-CNT > 0
                   MOVE '1008' TO P-RESULT-CODE
                   MOVE 'ADVSP001 CRD NUMBER ALREADY USED'
                     TO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           MOVE FUNCTION TRIM(P-NAME) TO WS-H-NAME
           MOVE FUNCTION TRIM(P-BRANCH) TO WS-H-BRANCH
           MOVE FUNCTION TRIM(P-REGISTRATIONS) TO WS-H-REG
           MOVE FUNCTION TRIM(P-STATES) TO WS-H-STATES
           IF P-HIRE-DATE = SPACES
               MOVE WS-H-TODAY TO WS-H-HIRE
           ELSE
               STRING P-HIRE-DATE(1:4) '-' P-HIRE-DATE(5:2) '-'
                      P-HIRE-DATE(7:2)
                   DELIMITED BY SIZE INTO WS-H-HIRE
           END-IF
           IF WS-REG-CNT > 0
               MOVE 'ACTIVE' TO WS-H-STATUS
           ELSE
               MOVE 'PENDING' TO WS-H-STATUS
           END-IF
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_ADVISOR
                   (ADVISOR_ID, NAME, CRD_NO, STATUS, HIRE_DATE,
                    BRANCH, REGISTRATIONS, STATES, RUN_ID,
                    UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-ADV), TRIM(:WS-H-NAME),
                    NULLIF(TRIM(:WS-H-CRD), CHR(32)),
                    TRIM(:WS-H-STATUS),
                    CAST(TRIM(:WS-H-HIRE) AS DATE),
                    TRIM(:WS-H-BRANCH),
                    NULLIF(TRIM(:WS-H-REG), CHR(32)),
                    NULLIF(TRIM(:WS-H-STATES), CHR(32)),
                    'ADVSP001', CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ADV TO P-ADVISOR-ID-OUT
           MOVE WS-H-STATUS TO P-STATUS
           STRING 'ADVISOR ' WS-H-ADV ' CREATED ' WS-H-STATUS
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       4100-NEXT-ID.
           EXEC SQL
               SELECT COALESCE(MAX(CAST(SUBSTR(ADVISOR_ID, 4, 5)
                      AS INTEGER)), 10000)
                 INTO :WS-H-MAX
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID LIKE 'ADV%'
                  AND LENGTH(TRIM(ADVISOR_ID)) = 8
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-H-MAX
           IF WS-H-MAX > 99999
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP001 NO ADVISOR ID LEFT' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-MAX TO WS-NEXT
           STRING 'ADV' WS-NEXT DELIMITED BY SIZE INTO WS-H-ADV.
       7200-READ-STATUS.
           MOVE P-ADVISOR-ID-OUT TO WS-H-DUP
           EXEC SQL
               SELECT COALESCE(STATUS, ' ')
                 INTO :P-STATUS
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID = TRIM(:WS-H-DUP)
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE SPACES TO P-STATUS
           END-IF.
       7100-LOG-REQUEST.
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           MOVE SPACES TO WS-H-DUP
           IF P-RESULT-CODE = '0000' OR P-RESULT-CODE = '1007'
               MOVE P-ADVISOR-ID-OUT TO WS-H-DUP
           END-IF
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_SP_REQUEST_LOG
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
