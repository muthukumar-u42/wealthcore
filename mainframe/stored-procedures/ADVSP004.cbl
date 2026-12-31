      *================================================================*
      * ADVSP004 - SPLIT AGREEMENT SUBMIT                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR MANAGEMENT SERVICE (JAVA), AD03 SPLIT MAINT. *
      * IN  : REQUEST ID, AGREEMENT ID, REP CODE, EFF FROM, EFF TO,   *
      *       BUSINESS DATE, LEGS, APPROVED ADVISORS, BRANCH MANAGER, *
      *       COMPLIANCE, FINANCE, USER.                              *
      * LEGS   : ADV10001:P:60.0000;ADV10002:S:40.0000                *
      * OUT : AGREEMENT ID, STATUS.                                   *
      * ADV-BR-002: EFFECTIVE-DATED, 2 TO 4 LEGS SUMMING TO 100.0000, *
      * EXACTLY ONE PRIMARY LEG, APPROVED BY EVERY LEG ADVISOR AND    *
      * THE BRANCH MANAGER.                                           *
      * ADV-BR-003: EFF FROM ON OR BEFORE THE BUSINESS DATE IS        *
      * RETROACTIVE AND NEEDS COMPLIANCE AND FINANCE APPROVAL.        *
      * STORED IN WCL_ADV.ADV_SPLIT_AGREEMENT. LEGS ARE STORED IN     *
      * ADV_SPLIT_LEG, KEY AGREEMENT ID + ':' + ADVISOR ID, BECAUSE   *
      * THAT TABLE'S KEY IS ADVISOR ID ALONE.                         *
      * AN EARLIER AGREEMENT FOR THE SAME REP CODE THAT IS STILL IN   *
      * FORCE IS CLOSED THE DAY BEFORE THE NEW EFF FROM. A LATER OR   *
      * SAME-DAY AGREEMENT FOR THAT REP CODE IS 1010.                 *
      * IDEMPOTENT ON THE REQUEST ID (ADV_SP_REQUEST_LOG, WC-SP-004). *
      * RESULT : 0000 DONE; 1001 BAD INPUT; 1007 AGREEMENT EXISTS;    *
      *          1010 OVERLAP; 1404 ADVISOR NOT FOUND; 1032 APPROVAL; *
      *          8XXX.                                                *
      * RULES  : ADV-BR-002, ADV-BR-003, WC-SP-002, WC-SP-004         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVSP004.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ID                      PIC X(20).
       01  WS-H-AGR                     PIC X(20).
       01  WS-H-REP                     PIC X(20).
       01  WS-H-ADV                     PIC X(8).
       01  WS-H-ROLE                    PIC X(40).
       01  WS-H-PCT                     PIC X(40).
       01  WS-H-FROM                    PIC X(8).
       01  WS-H-TO                      PIC X(8).
       01  WS-H-KEY                     PIC X(20).
       01  WS-H-LEGS                    PIC X(40).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'ADVSP004'.
       01  WS-H-CNT                     PIC S9(9) COMP.
       01  WS-DATE-OK                   PIC X(1).
       01  WS-Y                         PIC 9(4).
       01  WS-M                         PIC 9(2).
       01  WS-D                         PIC 9(2).
       01  WS-DIM                       PIC 9(2).
       01  WS-CHK-DATE                  PIC X(8).
       01  WS-LEG-TXT OCCURS 4          PIC X(30).
       01  WS-LEG-ADV OCCURS 4          PIC X(8).
       01  WS-LEG-ROLE OCCURS 4         PIC X(1).
       01  WS-LEG-PCT OCCURS 4          PIC S9(3)V9(4) COMP-3.
       01  WS-LEG-CNT                   PIC 9(1) VALUE 0.
       01  WS-PRIM-CNT                  PIC 9(1) VALUE 0.
       01  WS-SUM                       PIC S9(5)V9(4) COMP-3.
       01  WS-I                         PIC 9(1).
       01  WS-J                         PIC 9(1).
       01  WS-PART1                     PIC X(20).
       01  WS-PART2                     PIC X(20).
       01  WS-PART3                     PIC X(20).
       01  WS-PART4                     PIC X(20).
       01  WS-FOUND                     PIC X(1).
       01  WS-RETRO                     PIC X(1) VALUE 'N'.
       01  WS-PCT-ED                    PIC ZZ9.9999.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-AGREEMENT-ID               PIC X(12).
       01  P-REP-CODE                   PIC X(8).
       01  P-EFF-FROM                   PIC X(8).
       01  P-EFF-TO                     PIC X(8).
       01  P-BUS-DATE                   PIC X(8).
       01  P-LEGS                       PIC X(120).
       01  P-APPROVED                   PIC X(80).
       01  P-BRANCH-MGR                 PIC X(1).
       01  P-COMPLIANCE                 PIC X(1).
       01  P-FINANCE                    PIC X(1).
       01  P-USER                       PIC X(8).
       01  P-AGREEMENT-OUT              PIC X(12).
       01  P-STATUS                     PIC X(8).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-AGREEMENT-ID
               P-REP-CODE P-EFF-FROM P-EFF-TO P-BUS-DATE P-LEGS
               P-APPROVED P-BRANCH-MGR P-COMPLIANCE P-FINANCE P-USER
               P-AGREEMENT-OUT P-STATUS P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-AGREEMENT-OUT P-STATUS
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
               MOVE WS-H-ID   TO P-AGREEMENT-OUT
               IF WS-H-CODE = '0000'
                   MOVE 'ACTIVE' TO P-STATUS
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-SUBMIT
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-AGREEMENT-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-REP-CODE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-EFF-FROM REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-EFF-TO REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-BUS-DATE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-LEGS REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-APPROVED REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-BRANCH-MGR REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-COMPLIANCE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-FINANCE REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-USER REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-AGREEMENT-ID))
             TO P-AGREEMENT-ID
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-REP-CODE))
             TO P-REP-CODE
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-LEGS)) TO P-LEGS
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-APPROVED))
             TO P-APPROVED
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-BRANCH-MGR))
             TO P-BRANCH-MGR
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-COMPLIANCE))
             TO P-COMPLIANCE
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-FINANCE))
             TO P-FINANCE
           IF FUNCTION TRIM(P-EFF-TO) = SPACES
               MOVE '99991231' TO P-EFF-TO
           END-IF.
       2000-VALIDATE.
           IF FUNCTION TRIM(P-REQUEST-ID) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 REQUEST ID REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(P-AGREEMENT-ID) = SPACES
              OR FUNCTION TRIM(P-REP-CODE) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 AGREEMENT ID AND REP CODE REQUIRED'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE P-EFF-FROM TO WS-CHK-DATE
           PERFORM 2100-CHECK-DATE
           IF WS-DATE-OK NOT = 'Y'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 EFF FROM MUST BE YYYYMMDD'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE P-EFF-TO TO WS-CHK-DATE
           PERFORM 2100-CHECK-DATE
           IF WS-DATE-OK NOT = 'Y'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 EFF TO MUST BE YYYYMMDD' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE P-BUS-DATE TO WS-CHK-DATE
           PERFORM 2100-CHECK-DATE
           IF WS-DATE-OK NOT = 'Y'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 BUSINESS DATE MUST BE YYYYMMDD'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-EFF-TO < P-EFF-FROM
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 EFF TO BEFORE EFF FROM' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 2200-PARSE-LEGS
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           PERFORM 2300-CHECK-APPROVAL.
       2100-CHECK-DATE.
           MOVE 'N' TO WS-DATE-OK
           IF WS-CHK-DATE IS NOT NUMERIC
               EXIT PARAGRAPH
           END-IF
           MOVE WS-CHK-DATE(1:4) TO WS-Y
           MOVE WS-CHK-DATE(5:2) TO WS-M
           MOVE WS-CHK-DATE(7:2) TO WS-D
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
           IF WS-D > WS-DIM
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-DATE-OK.
       2200-PARSE-LEGS.
           MOVE 0 TO WS-LEG-CNT WS-PRIM-CNT WS-SUM
           MOVE SPACES TO WS-PART1 WS-PART2 WS-PART3 WS-PART4
           UNSTRING P-LEGS DELIMITED BY ';'
               INTO WS-PART1 WS-PART2 WS-PART3 WS-PART4
           END-UNSTRING
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
               MOVE SPACES TO WS-LEG-TXT(WS-I)
           END-PERFORM
           MOVE WS-PART1 TO WS-LEG-TXT(1)
           MOVE WS-PART2 TO WS-LEG-TXT(2)
           MOVE WS-PART3 TO WS-LEG-TXT(3)
           MOVE WS-PART4 TO WS-LEG-TXT(4)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
               IF FUNCTION TRIM(WS-LEG-TXT(WS-I)) NOT = SPACES
                   ADD 1 TO WS-LEG-CNT
                   PERFORM 2210-PARSE-ONE
                   IF P-RESULT-CODE NOT = '0000'
                       EXIT PERFORM
                   END-IF
               END-IF
           END-PERFORM
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           IF WS-LEG-CNT < 2 OR WS-LEG-CNT > 4
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADV-BR-002 SPLIT NEEDS 2 TO 4 LEGS'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-PRIM-CNT NOT = 1
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADV-BR-002 EXACTLY ONE PRIMARY LEG REQUIRED'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-SUM NOT = 100
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADV-BR-002 LEGS MUST SUM TO 100.0000'
                 TO P-RESULT-MSG
           END-IF.
       2210-PARSE-ONE.
           MOVE SPACES TO WS-PART1 WS-PART2 WS-PART3
           UNSTRING WS-LEG-TXT(WS-I) DELIMITED BY ':'
               INTO WS-PART1 WS-PART2 WS-PART3
           END-UNSTRING
           MOVE FUNCTION TRIM(WS-PART1) TO WS-LEG-ADV(WS-I)
           MOVE FUNCTION TRIM(WS-PART2) TO WS-LEG-ROLE(WS-I)
           IF WS-LEG-ADV(WS-I)(1:3) NOT = 'ADV'
              OR WS-LEG-ADV(WS-I)(4:5) IS NOT NUMERIC
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADV-BR-001 LEG ADVISOR MUST BE ADV + 5 DIGITS'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-LEG-ROLE(WS-I) NOT = 'P'
              AND WS-LEG-ROLE(WS-I) NOT = 'S'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 LEG ROLE MUST BE P OR S' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(WS-PART3) = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 LEG PERCENT REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-LEG-PCT(WS-I) =
               FUNCTION NUMVAL(FUNCTION TRIM(WS-PART3))
           IF WS-LEG-PCT(WS-I) <= 0
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP004 LEG PERCENT MUST BE POSITIVE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-LEG-ROLE(WS-I) = 'P'
               ADD 1 TO WS-PRIM-CNT
           END-IF
           ADD WS-LEG-PCT(WS-I) TO WS-SUM
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J >= WS-I
               IF WS-LEG-ADV(WS-J) = WS-LEG-ADV(WS-I)
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'ADVSP004 DUPLICATE LEG ADVISOR'
                     TO P-RESULT-MSG
               END-IF
           END-PERFORM.
       2300-CHECK-APPROVAL.
           IF P-BRANCH-MGR NOT = 'Y'
               MOVE '1032' TO P-RESULT-CODE
               MOVE 'ADV-BR-002 BRANCH MANAGER APPROVAL REQUIRED'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEG-CNT
               MOVE 'N' TO WS-FOUND
               IF WS-LEG-ADV(WS-I) NOT = SPACES
                  AND P-APPROVED NOT = SPACES
                   IF FUNCTION TRIM(P-APPROVED) = WS-LEG-ADV(WS-I)
                       MOVE 'Y' TO WS-FOUND
                   END-IF
                   MOVE 0 TO WS-H-CNT
                   INSPECT P-APPROVED TALLYING WS-H-CNT
                       FOR ALL WS-LEG-ADV(WS-I)
                   IF WS-H-CNT > 0
                       MOVE 'Y' TO WS-FOUND
                   END-IF
               END-IF
               IF WS-FOUND NOT = 'Y'
                   MOVE '1032' TO P-RESULT-CODE
                   MOVE 'ADV-BR-002 EVERY LEG ADVISOR MUST APPROVE'
                     TO P-RESULT-MSG
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-RETRO
           IF P-EFF-FROM <= P-BUS-DATE
               MOVE 'Y' TO WS-RETRO
               IF P-COMPLIANCE NOT = 'Y' OR P-FINANCE NOT = 'Y'
                   MOVE '1032' TO P-RESULT-CODE
                   MOVE 'ADV-BR-003 RETROACTIVE SPLIT NEEDS'
                     TO P-RESULT-MSG
                   MOVE ' COMPLIANCE AND FINANCE'
                     TO P-RESULT-MSG(35:)
               END-IF
           END-IF.
       4000-SUBMIT.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEG-CNT
               MOVE WS-LEG-ADV(WS-I) TO WS-H-ADV
               EXEC SQL
                   SELECT COUNT(*) INTO :WS-H-CNT
                     FROM WCL_ADV.ADV_ADVISOR
                    WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PERFORM
               END-IF
               IF WS-H-CNT = 0
                   MOVE '1404' TO P-RESULT-CODE
                   MOVE 'ADVSP004 LEG ADVISOR NOT FOUND'
                     TO P-RESULT-MSG
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           MOVE P-AGREEMENT-ID TO WS-H-AGR
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_ADV.ADV_SPLIT_AGREEMENT
                WHERE AGREEMENT_ID = TRIM(:WS-H-AGR)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1007' TO P-RESULT-CODE
               MOVE 'ADVSP004 AGREEMENT ID ALREADY EXISTS'
                 TO P-RESULT-MSG
               MOVE P-AGREEMENT-ID TO P-AGREEMENT-OUT
               EXIT PARAGRAPH
           END-IF
           MOVE P-REP-CODE TO WS-H-REP
           MOVE P-EFF-FROM TO WS-H-FROM
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_ADV.ADV_SPLIT_AGREEMENT
                WHERE REP_CODE = TRIM(:WS-H-REP)
                  AND EFF_FROM >= TO_DATE(:WS-H-FROM, 'YYYYMMDD')
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= TO_DATE(:WS-H-FROM, 'YYYYMMDD'))
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CNT > 0
               MOVE '1010' TO P-RESULT-CODE
               MOVE 'ADVSP004 LATER SPLIT ALREADY IN FORCE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               UPDATE WCL_ADV.ADV_SPLIT_AGREEMENT
                  SET EFF_TO = TO_DATE(:WS-H-FROM, 'YYYYMMDD') - 1,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE REP_CODE = TRIM(:WS-H-REP)
                  AND EFF_FROM < TO_DATE(:WS-H-FROM, 'YYYYMMDD')
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= TO_DATE(:WS-H-FROM, 'YYYYMMDD'))
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE P-EFF-TO TO WS-H-TO
           MOVE WS-LEG-CNT TO WS-H-LEGS
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_SPLIT_AGREEMENT
                   (AGREEMENT_ID, REP_CODE, EFF_FROM, EFF_TO, LEGS,
                    RUN_ID, UPD_TS, UPD_SEQ)
               VALUES (TRIM(:WS-H-AGR), TRIM(:WS-H-REP),
                    TO_DATE(:WS-H-FROM, 'YYYYMMDD'),
                    TO_DATE(:WS-H-TO, 'YYYYMMDD'),
                    TRIM(:WS-H-LEGS), 'ADVSP004',
                    CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEG-CNT
               MOVE SPACES TO WS-H-KEY
               STRING FUNCTION TRIM(P-AGREEMENT-ID) ':'
                      FUNCTION TRIM(WS-LEG-ADV(WS-I))
                   DELIMITED BY SIZE INTO WS-H-KEY
               IF FUNCTION LENGTH(FUNCTION TRIM(WS-H-KEY)) > 20
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'ADVSP004 AGREEMENT ID TOO LONG FOR LEG KEY'
                     TO P-RESULT-MSG
                   EXIT PERFORM
               END-IF
               MOVE WS-LEG-ROLE(WS-I) TO WS-H-ROLE
               MOVE SPACES TO WS-H-PCT
               MOVE WS-LEG-PCT(WS-I) TO WS-PCT-ED
               MOVE WS-PCT-ED TO WS-H-PCT
               EXEC SQL
                   INSERT INTO WCL_ADV.ADV_SPLIT_LEG
                       (ADVISOR_ID, ROLE, PCT, RUN_ID, UPD_TS, UPD_SEQ)
                   VALUES (TRIM(:WS-H-KEY), TRIM(:WS-H-ROLE),
                        TRIM(:WS-H-PCT), TRIM(:WS-H-AGR),
                        CURRENT_TIMESTAMP, 1)
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           MOVE P-AGREEMENT-ID TO P-AGREEMENT-OUT
           MOVE 'ACTIVE' TO P-STATUS
           IF WS-RETRO = 'Y'
               STRING 'SPLIT ' FUNCTION TRIM(P-AGREEMENT-ID)
                      ' SUBMITTED RETROACTIVE'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               STRING 'SPLIT ' FUNCTION TRIM(P-AGREEMENT-ID)
                      ' SUBMITTED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       7100-LOG-REQUEST.
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           MOVE P-AGREEMENT-OUT TO WS-H-ID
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
