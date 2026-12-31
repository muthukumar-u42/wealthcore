      *================================================================*
      * ADVO0100 - ADVISOR INQUIRY AD01 (MAP ADVM01A)                  *
      * TYPE AN ADVISOR ID AND PRESS ENTER. SHOWS THE ADVISOR MASTER   *
      * IN WCL_ADV.ADV_ADVISOR: NAME, STATUS, BRANCH, REGISTRATIONS,   *
      * STATES, HIRE DATE, TERM DATE AND CRD.                          *
      * PF3 ENDS THE ADV SESSION.                                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVO0100.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY ADVCOMM.
       COPY ADVM0100.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1) VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-IN-ADV                    PIC X(8).
       01  WS-H-ADV                     PIC X(8).
       01  WS-NAME                      PIC X(40).
       01  WS-STATUS                    PIC X(10).
       01  WS-BRANCH                    PIC X(6).
       01  WS-REGS                      PIC X(40).
       01  WS-STATES                    PIC X(40).
       01  WS-HIRE                      PIC X(10).
       01  WS-TERM                      PIC X(10).
       01  WS-CRD                       PIC X(20).
       01  WS-END-MSG                   PIC X(40)
           VALUE 'ADV SESSION ENDED'.
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
               INITIALIZE ADV-COMMAREA
               SET AC-VALID TO TRUE
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO ADV-COMMAREA
               IF NOT AC-VALID
                   EXEC CICS ABEND ABCODE('ACA1') END-EXEC
               END-IF
           END-IF
           IF AC-FROM-PGM NOT = 'ADVO0100'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ADVO0100' TO AC-FROM-PGM
           EXEC CICS RETURN TRANSID('AD01')
                COMMAREA(ADV-COMMAREA) LENGTH(LENGTH OF ADV-COMMAREA)
           END-EXEC.
       1100-FIRST-ENTRY.
           IF AC-ADVISOR = SPACES
               MOVE 'TYPE AN ADVISOR ID' TO AC-MSG
           ELSE
               PERFORM 4000-READ-ADVISOR
           END-IF
           PERFORM 5000-SEND.
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               EXEC CICS SEND TEXT FROM(WS-END-MSG)
                    LENGTH(LENGTH OF WS-END-MSG) ERASE FREEKB
               END-EXEC
               EXEC CICS RETURN END-EXEC
             WHEN DFHENTER
               PERFORM 2100-ENTER
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER OR PF3' TO AC-MSG
               PERFORM 5000-SEND
           END-EVALUATE.
       2100-ENTER.
           EXEC CICS RECEIVE MAP('ADVM01A') MAPSET('ADVM0100')
                RESP(WS-RESP) END-EXEC
           MOVE SPACES TO WS-IN-ADV
           IF WS-RESP = 0 AND ADVIDL > 0
               MOVE FUNCTION UPPER-CASE(ADVIDI) TO WS-IN-ADV
           END-IF
           IF WS-IN-ADV NOT = SPACES
               MOVE WS-IN-ADV TO AC-ADVISOR
           END-IF
           IF AC-ADVISOR = SPACES
               MOVE 'TYPE AN ADVISOR ID' TO AC-MSG
           ELSE
               PERFORM 4000-READ-ADVISOR
           END-IF
           PERFORM 5000-SEND.
       4000-READ-ADVISOR.
           PERFORM 8000-CONNECT
           IF WS-CONNECTED NOT = 'Y'
               MOVE WS-DB-ERR TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE AC-ADVISOR TO WS-H-ADV
           MOVE SPACES TO WS-NAME WS-STATUS WS-BRANCH WS-REGS
                          WS-STATES WS-HIRE WS-TERM WS-CRD
           EXEC SQL
               SELECT COALESCE(NAME, ' '),
                      COALESCE(STATUS, ' '),
                      COALESCE(BRANCH, ' '),
                      COALESCE(REGISTRATIONS, ' '),
                      COALESCE(STATES, ' '),
                      COALESCE(TO_CHAR(HIRE_DATE, 'YYYY-MM-DD'), ' '),
                      COALESCE(TO_CHAR(TERM_DATE, 'YYYY-MM-DD'), ' '),
                      COALESCE(CRD_NO, ' ')
                 INTO :WS-NAME, :WS-STATUS, :WS-BRANCH, :WS-REGS,
                      :WS-STATES, :WS-HIRE, :WS-TERM, :WS-CRD
                 FROM WCL_ADV.ADV_ADVISOR
                WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
           END-EXEC
           IF SQLCODE = 100
               MOVE 'ADVISOR NOT FOUND' TO AC-MSG
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO AC-MSG
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
           END-IF
           MOVE 'ADVISOR FOUND' TO AC-MSG
           EXEC SQL ROLLBACK END-EXEC.
       5000-SEND.
           MOVE LOW-VALUES TO ADVM01AO
           MOVE WS-USERID TO USERIDO
           MOVE AC-ADVISOR TO ADVIDO
           MOVE WS-NAME TO NAMEO
           MOVE WS-STATUS TO STATO
           MOVE WS-BRANCH TO BRANCHO
           MOVE WS-REGS TO REGSO
           MOVE WS-STATES TO STATESO
           MOVE WS-HIRE TO HIREO
           MOVE WS-TERM TO TERMO
           MOVE WS-CRD TO CRDO
           MOVE AC-MSG TO MSGO
           MOVE SPACES TO AC-MSG
           MOVE 'ENTER=INQUIRE PF3=END' TO KEYSO
           EXEC CICS SEND MAP('ADVM01A') MAPSET('ADVM0100') ERASE
           END-EXEC.
       8000-CONNECT.
           MOVE 'Y' TO WS-SQL-OK
           IF WS-CONNECTED = 'Y'
               EXIT PARAGRAPH
           END-IF
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_USR' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBUSR FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_PWD' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBPWD FROM ENVIRONMENT-VALUE
           EXEC SQL
               CONNECT TO :WS-DATASRC USER :WS-DBUSR USING :WS-DBPWD
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-CONNECTED
           ELSE
               PERFORM 8900-SQL-ERROR
           END-IF.
       8900-SQL-ERROR.
           MOVE 'N' TO WS-SQL-OK
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE SPACES TO WS-DB-ERR
           STRING 'DATABASE ERROR SQLCODE ' WS-E-SQLCODE
                  DELIMITED BY SIZE INTO WS-DB-ERR
           EXEC SQL ROLLBACK END-EXEC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
