      *================================================================*
      * ADVSP002 - UPDATE REGISTRATIONS                                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR MANAGEMENT SERVICE (JAVA).                    *
      * IN  : REQUEST ID, ADVISOR ID, REGISTRATIONS (S7 / S65 / S66),  *
      *       STATES, USER.                                            *
      * OUT : STATUS, REGISTRATIONS, STATES.                           *
      * THE SUPPLIED REGISTRATIONS AND STATES REPLACE THE STORED       *
      * VALUES. ADV-BR-001: AN ADVISOR IS ACTIVE ONLY WITH A VALID     *
      * REGISTRATION (S7, S65 OR S66). IF THE REPLACEMENT HAS AT       *
      * LEAST ONE REGISTRATION, STATUS BECOMES ACTIVE; IF IT HAS       *
      * NONE, STATUS BECOMES PENDING. A TERMINATED ADVISOR (TERM DATE  *
      * PRESENT OR STATUS TERMINATED) IS NOT UPDATED (1031).           *
      * THE STATE LICENCE AGAINST A CLIENT RESIDENCE IS CHECKED BY     *
      * ADVSP005, SO STATES ARE STORED HERE.                           *
      * IDEMPOTENT ON THE REQUEST ID (ADV_SP_REQUEST_LOG, WC-SP-004).  *
      * RESULT : 0000 UPDATED; 1001 BAD INPUT; 1404 UNKNOWN ADVISOR;   *
      *          1031 TERMINATED; 8XXX.                                *
      * RULES  : ADV-BR-001, WC-SP-002, WC-SP-004                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVSP002.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-ADV                     PIC X(8).
       01  WS-H-REG                     PIC X(40).
       01  WS-H-STATES                  PIC X(40).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-TERM                    PIC X(10).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'ADVSP002'.
       01  WS-I                         PIC 9(2).
       01  WS-TOK                       PIC X(8).
       01  WS-TOK-LEN                   PIC 9(2).
       01  WS-REG-CNT                   PIC 9(2).
       01  WS-BAD                       PIC X(1).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ADVISOR-ID                 PIC X(8).
       01  P-REGISTRATIONS              PIC X(40).
       01  P-STATES                     PIC X(40).
       01  P-USER                       PIC X(8).
       01  P-STATUS                     PIC X(10).
       01  P-REGISTRATIONS-OUT          PIC X(40).
       01  P-STATES-OUT                 PIC X(40).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ADVISOR-ID
               P-REGISTRATIONS P-STATES P-USER P-STATUS
               P-REGISTRATIONS-OUT P-STATES-OUT
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-STATUS
                          P-REGISTRATIONS-OUT P-STATES-OUT
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1100-NORMALISE
           MOVE P-REQUEST-ID TO WS-H-REQ
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG,
                      COALESCE(ACCOUNT_NO, ' ')
                 INTO :WS-H-CODE, :WS-H-MSG, :WS-H-ADV
                 FROM WCL_ADV.ADV_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               IF WS-H-CODE = '0000'
                   PERFORM 7200-READ-CURRENT
               END-IF
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-UPDATE
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 7100-LOG-REQUEST
           END-IF
           GOBACK.
       1100-NORMALISE.
           INSPECT P-REQUEST-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-ADVISOR-ID REPLACING ALL LOW-VALUES BY SPACES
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
               MOVE 'ADVSP002 REQUEST ID REQUIRED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-ADVISOR-ID(1:3) NOT = 'ADV'
              OR P-ADVISOR-ID(4:5) IS NOT NUMERIC
              OR FUNCTION LENGTH(FUNCTION TRIM(P-ADVISOR-ID)) NOT = 8
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADV-BR-001 ADVISOR ID MUST BE ADV + 5 DIGITS'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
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
               MOVE 'ADVSP002 STATE MUST BE A 2-LETTER CODE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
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
       4000-UPDATE.
           MOVE P-ADVISOR-ID TO WS-H-ADV
           EXEC SQL
               SELECT COALESCE(STATUS, ' '),
                      COALESCE(CAST(TERM_DATE AS CHAR(10)), ' ')
                 INTO :WS-H-STATUS, :WS-H-TERM
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               MOVE 'ADVSP002 ADVISOR NOT FOUND' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(WS-H-STATUS) = 'TERMINATED'
              OR FUNCTION TRIM(WS-H-TERM) NOT = SPACES
               MOVE '1031' TO P-RESULT-CODE
               MOVE 'ADVSP002 ADVISOR IS TERMINATED' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION TRIM(P-REGISTRATIONS) TO WS-H-REG
           MOVE FUNCTION TRIM(P-STATES) TO WS-H-STATES
           IF WS-REG-CNT > 0
               MOVE 'ACTIVE' TO WS-H-STATUS
           ELSE
               MOVE 'PENDING' TO WS-H-STATUS
           END-IF
           EXEC SQL
               UPDATE WCL_ADV.ADV_ADVISOR
                  SET REGISTRATIONS =
                          NULLIF(TRIM(:WS-H-REG), CHR(32)),
                      STATES = NULLIF(TRIM(:WS-H-STATES), CHR(32)),
                      STATUS = TRIM(:WS-H-STATUS),
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-STATUS TO P-STATUS
           MOVE WS-H-REG TO P-REGISTRATIONS-OUT
           MOVE WS-H-STATES TO P-STATES-OUT
           STRING 'ADVISOR ' WS-H-ADV ' REGISTRATIONS UPDATED '
                  WS-H-STATUS
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       7200-READ-CURRENT.
           EXEC SQL
               SELECT COALESCE(STATUS, ' '),
                      COALESCE(REGISTRATIONS, ' '),
                      COALESCE(STATES, ' ')
                 INTO :P-STATUS, :P-REGISTRATIONS-OUT,
                      :P-STATES-OUT
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE SPACES TO P-STATUS P-REGISTRATIONS-OUT
                              P-STATES-OUT
           END-IF.
       7100-LOG-REQUEST.
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           MOVE P-ADVISOR-ID TO WS-H-ADV
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, ACCOUNT_NO, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP,
                    NULLIF(TRIM(:WS-H-ADV), CHR(32)),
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
