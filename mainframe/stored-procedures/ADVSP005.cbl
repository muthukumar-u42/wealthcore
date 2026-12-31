      *================================================================*
      * ADVSP005 - ADVISOR ACTIVE CHECK                                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT ONBOARDING (CLISP002) AND ORDER ACCEPTANCE.   *
      * IN  : ADVISOR ID, BUSINESS C COMMISSION / A ADVISORY / BLANK, *
      *       CLIENT RESIDENCE STATE (BLANK = DO NOT CHECK STATE).    *
      * OUT : STATUS, REGISTRATIONS, STATES, ACTIVE FLAG Y OR N.      *
      * ADV-BR-001: ADVISOR ID ADV + 5 DIGITS. ACTIVE ONLY WITH A     *
      * VALID REGISTRATION FOR THE BUSINESS (S7 FOR COMMISSION,       *
      * S65/S66 FOR ADVISORY) AND, WHEN A STATE IS SUPPLIED, A STATE  *
      * LICENCE FOR THE CLIENT RESIDENCE STATE.                       *
      * READ ONLY. NO REQUEST LOG.                                    *
      * RESULT : 0000 ACTIVE; 1001 BAD INPUT; 1006 NOT ACTIVE OR      *
      *          REGISTRATION OR STATE LICENCE MISSING; 1404 UNKNOWN. *
      * RULES  : ADV-BR-001, CLI-BR-006, WC-SP-002                    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVSP005.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-ADV                     PIC X(8).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-REGS                    PIC X(40).
       01  WS-H-STATES                  PIC X(120).
       01  WS-CNT                       PIC 9(3).
       LINKAGE SECTION.
       01  P-ADVISOR-ID                 PIC X(8).
       01  P-BUSINESS                   PIC X(1).
       01  P-STATE                      PIC X(2).
       01  P-STATUS                     PIC X(10).
       01  P-REGISTRATIONS              PIC X(40).
       01  P-STATES                     PIC X(120).
       01  P-ACTIVE                     PIC X(1).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-ADVISOR-ID P-BUSINESS P-STATE
               P-STATUS P-REGISTRATIONS P-STATES P-ACTIVE
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-STATUS P-REGISTRATIONS
                          P-STATES
           MOVE 'N' TO P-ACTIVE
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           INSPECT P-ADVISOR-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-BUSINESS REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-STATE REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-ADVISOR-ID))
             TO P-ADVISOR-ID
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-BUSINESS))
             TO P-BUSINESS
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-STATE))
             TO P-STATE
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-CHECK
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       2000-VALIDATE.
           IF P-ADVISOR-ID(1:3) NOT = 'ADV'
              OR P-ADVISOR-ID(4:5) IS NOT NUMERIC
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADV-BR-001 ADVISOR ID MUST BE ADV + 5 DIGITS'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-BUSINESS NOT = SPACES
              AND P-BUSINESS NOT = 'C'
              AND P-BUSINESS NOT = 'A'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP005 BUSINESS MUST BE C, A OR BLANK'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-STATE NOT = SPACES
              AND (P-STATE(1:1) < 'A' OR P-STATE(1:1) > 'Z'
               OR P-STATE(2:1) < 'A' OR P-STATE(2:1) > 'Z')
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP005 STATE MUST BE A 2-LETTER CODE'
                 TO P-RESULT-MSG
           END-IF.
       4000-CHECK.
           MOVE P-ADVISOR-ID TO WS-H-ADV
           EXEC SQL
               SELECT COALESCE(STATUS, ' '),
                      COALESCE(REGISTRATIONS, ' '),
                      COALESCE(STATES, ' ')
                 INTO :WS-H-STATUS, :WS-H-REGS, :WS-H-STATES
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               MOVE 'ADVSP005 ADVISOR NOT FOUND' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-STATUS TO P-STATUS
           MOVE WS-H-REGS TO P-REGISTRATIONS
           MOVE WS-H-STATES TO P-STATES
           IF FUNCTION TRIM(WS-H-STATUS) NOT = 'ACTIVE'
               MOVE '1006' TO P-RESULT-CODE
               STRING 'ADV-BR-001 ADVISOR ' FUNCTION TRIM(P-ADVISOR-ID)
                      ' NOT ACTIVE'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-CNT
           IF P-BUSINESS = 'C'
               INSPECT WS-H-REGS TALLYING WS-CNT FOR ALL 'S7'
           ELSE
               IF P-BUSINESS = 'A'
                   INSPECT WS-H-REGS TALLYING WS-CNT FOR ALL 'S65'
                                                        ALL 'S66'
               ELSE
                   INSPECT WS-H-REGS TALLYING WS-CNT FOR ALL 'S7'
                                                        ALL 'S65'
                                                        ALL 'S66'
               END-IF
           END-IF
           IF WS-CNT = 0
               MOVE '1006' TO P-RESULT-CODE
               MOVE 'ADV-BR-001 REGISTRATION NOT VALID FOR THE BUSINESS'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-STATE NOT = SPACES
               MOVE 0 TO WS-CNT
               INSPECT WS-H-STATES TALLYING WS-CNT FOR ALL P-STATE
               IF WS-CNT = 0
                   MOVE '1006' TO P-RESULT-CODE
                   MOVE 'ADV-BR-001 NO STATE LICENCE FOR STATE'
                     TO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           MOVE 'Y' TO P-ACTIVE
           STRING 'ADVISOR ' FUNCTION TRIM(P-ADVISOR-ID) ' ACTIVE'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
