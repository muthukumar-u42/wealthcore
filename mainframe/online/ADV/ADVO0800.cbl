      *================================================================*
      * ADVO0800 - ADJUSTMENT APPROVAL AD08 (MAP ADVM08A)
      * CHECKER APPROVES OR REJECTS A PENDING ADJUSTMENT.
      * ENTER INQUIRES. PF5 APPROVES OR REJECTS.                 *
      * CHECKER ROLE FIN-CTL, AND A DIFFERENT USER FROM THE MAKER.
      * STATUS P BECOMES A ON APPROVAL OR R ON REJECTION.
      * PF3 RETURNS TO ADVISOR INQUIRY ADVO0100.                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVO0800.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ADV-FILE ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  ADV-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY ADVCOMM.
       COPY ADVM0800.
       COPY ADVCADVM.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1) VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FS                        PIC XX.
       01  WS-WORK                      PIC X(120).
       01  WS-PATH                      PIC X(160).
       01  WS-ADJ                       PIC X(16) VALUE SPACES.
       01  WS-ACT                       PIC X(1) VALUE SPACES.
       01  WS-ROLE                      PIC X(8) VALUE SPACES.
       01  WS-ADV                       PIC X(8) VALUE SPACES.
       01  WS-AMT-IN                    PIC X(16) VALUE SPACES.
       01  WS-REASON                    PIC X(4) VALUE SPACES.
       01  WS-AMT                       PIC S9(13)V99 VALUE 0.
       01  WS-FOUND                     PIC X(1) VALUE 'N'.
       01  WS-ADV-OK                    PIC X(1) VALUE 'N'.
       01  WS-STAT                      PIC X(1) VALUE SPACES.
       01  WS-MAKER                     PIC X(8) VALUE SPACES.
       01  WS-CHECKER                   PIC X(8) VALUE SPACES.
       01  WS-STAT-TXT                  PIC X(10) VALUE SPACES.
       01  WS-E-AMT                     PIC -(12)9.99.
       01  WS-H-ADJ                     PIC X(16).
       01  WS-H-ADV                     PIC X(8).
       01  WS-H-AMT                     PIC S9(13)V99.
       01  WS-H-REASON                  PIC X(4).
       01  WS-H-MAKER                   PIC X(8).
       01  WS-H-CHECKER                 PIC X(8).
       01  WS-H-STAT                    PIC X(1).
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
           IF AC-FROM-PGM NOT = 'ADVO0800'
               MOVE 'TYPE AN ADJUSTMENT ID' TO AC-MSG
               PERFORM 5000-SEND
           ELSE
               MOVE AC-ADJID TO WS-ADJ
               MOVE AC-AACT TO WS-ACT
               MOVE AC-AROLE TO WS-ROLE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ADVO0800' TO AC-FROM-PGM
           EXEC CICS RETURN TRANSID('AD08')
                COMMAREA(ADV-COMMAREA) LENGTH(LENGTH OF ADV-COMMAREA)
           END-EXEC.
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE 'ADVO0800' TO AC-FROM-PGM
               EXEC CICS XCTL PROGRAM('ADVO0100')
                    COMMAREA(ADV-COMMAREA)
                    LENGTH(LENGTH OF ADV-COMMAREA) END-EXEC
             WHEN DFHENTER
             WHEN DFHPF5
               PERFORM 2100-RECEIVE
               PERFORM 3000-ACTION
               PERFORM 5000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF5 PF3' TO AC-MSG
               PERFORM 5000-SEND
           END-EVALUATE.
       2100-RECEIVE.
           EXEC CICS RECEIVE MAP('ADVM08A') MAPSET('ADVM0800')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           INSPECT ADJIDI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT ACTI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT ROLEI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT ADVIDI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT AMTI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT REASONI REPLACING ALL LOW-VALUES BY SPACES
           IF FUNCTION TRIM(ADJIDI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ADJIDI) TO WS-ADJ
           END-IF
           IF FUNCTION TRIM(ACTI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ACTI) TO WS-ACT
           END-IF
           IF FUNCTION TRIM(ROLEI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ROLEI) TO WS-ROLE
           END-IF
           IF FUNCTION TRIM(ADVIDI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ADVIDI) TO WS-ADV
           END-IF
           IF FUNCTION TRIM(AMTI) NOT = SPACES
               MOVE AMTI TO WS-AMT-IN
           END-IF
           IF FUNCTION TRIM(REASONI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(REASONI) TO WS-REASON
           END-IF.
       3000-ACTION.
           IF WS-ADJ = SPACES
               MOVE 'TYPE AN ADJUSTMENT ID' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF EIBAID = DFHENTER
               IF WS-ACT = SPACES OR WS-ACT = 'I'
                   MOVE 'I' TO WS-ACT
               ELSE
                   MOVE 'PRESS PF5 TO APPROVE OR REJECT' TO AC-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           EVALUATE WS-ACT
             WHEN 'I'
               PERFORM 3100-INQUIRE
             WHEN 'A'
               IF EIBAID = DFHPF5
                   PERFORM 3300-DECIDE
               ELSE
                   MOVE 'PRESS PF5 TO APPROVE OR REJECT' TO AC-MSG
               END-IF
             WHEN 'R'
               IF EIBAID = DFHPF5
                   PERFORM 3300-DECIDE
               ELSE
                   MOVE 'PRESS PF5 TO APPROVE OR REJECT' TO AC-MSG
               END-IF
             WHEN OTHER
               MOVE 'ACTION MUST BE I, A OR R' TO AC-MSG
           END-EVALUATE.
       3100-INQUIRE.
           PERFORM 7000-READ-REQ
           IF WS-SQL-OK NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           IF WS-FOUND = 'Y'
               MOVE WS-H-ADV TO WS-ADV
               MOVE WS-H-AMT TO WS-AMT
               MOVE WS-H-REASON TO WS-REASON
               MOVE WS-H-STAT TO WS-STAT
               MOVE WS-H-MAKER TO WS-MAKER
               MOVE WS-H-CHECKER TO WS-CHECKER
               MOVE 'ADJUSTMENT FOUND' TO AC-MSG
           ELSE
               MOVE 'ADJUSTMENT NOT FOUND' TO AC-MSG
           END-IF.
       3200-SUBMIT.
           IF FUNCTION TRIM(WS-ROLE) NOT = 'ADV-ADM'
               MOVE '1403 MAKER ROLE MUST BE ADV-ADM' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 7000-READ-REQ
           IF WS-SQL-OK NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           IF WS-FOUND = 'Y'
               MOVE WS-H-ADV TO WS-ADV
               MOVE WS-H-AMT TO WS-AMT
               MOVE WS-H-REASON TO WS-REASON
               MOVE WS-H-STAT TO WS-STAT
               MOVE WS-H-MAKER TO WS-MAKER
               MOVE WS-H-CHECKER TO WS-CHECKER
               MOVE '1409 ADJUSTMENT ID ALREADY EXISTS' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-ADV = SPACES
               MOVE 'ADVISOR ID REQUIRED' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(WS-AMT-IN) = SPACES
               MOVE 'AMOUNT REQUIRED' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-AMT = FUNCTION NUMVAL(WS-AMT-IN)
           IF WS-AMT = 0
               MOVE 'AMOUNT MUST NOT BE ZERO' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-REASON = SPACES
               MOVE 'MANL' TO WS-REASON
           END-IF
           PERFORM 6000-READ-ADVISOR
           IF WS-ADV-OK NOT = 'Y'
               MOVE 'ADVISOR NOT FOUND' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 7100-INSERT
           IF WS-SQL-OK = 'Y'
               MOVE 'P' TO WS-STAT
               MOVE WS-USERID TO WS-MAKER
               MOVE SPACES TO WS-CHECKER
               MOVE 'SUBMITTED - PENDING FIN-CTL CHECKER'
                 TO AC-MSG
           END-IF.
       3300-DECIDE.
           IF FUNCTION TRIM(WS-ROLE) NOT = 'FIN-CTL'
               MOVE '1403 CHECKER ROLE MUST BE FIN-CTL' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 7000-READ-REQ
           IF WS-SQL-OK NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           IF WS-FOUND NOT = 'Y'
               MOVE 'ADJUSTMENT NOT FOUND' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-ADV TO WS-ADV
           MOVE WS-H-AMT TO WS-AMT
           MOVE WS-H-REASON TO WS-REASON
           MOVE WS-H-STAT TO WS-STAT
           MOVE WS-H-MAKER TO WS-MAKER
           MOVE WS-H-CHECKER TO WS-CHECKER
           IF WS-H-STAT NOT = 'P'
               MOVE '1409 ADJUSTMENT IS NOT PENDING' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(WS-H-MAKER) =
              FUNCTION TRIM(WS-USERID)
               MOVE '1403 CHECKER MUST NOT BE THE MAKER' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-ACT = 'A'
               MOVE 'A' TO WS-H-STAT
           ELSE
               MOVE 'R' TO WS-H-STAT
           END-IF
           PERFORM 7300-UPDATE
           IF WS-SQL-OK = 'Y'
               MOVE WS-H-STAT TO WS-STAT
               MOVE WS-USERID TO WS-CHECKER
               IF WS-STAT = 'A'
                   MOVE 'ADJUSTMENT APPROVED' TO AC-MSG
               ELSE
                   MOVE 'ADJUSTMENT REJECTED' TO AC-MSG
               END-IF
           END-IF.
       7300-UPDATE.
           MOVE 'Y' TO WS-SQL-OK
           MOVE WS-ADJ TO WS-H-ADJ
           MOVE WS-USERID TO WS-H-CHECKER
           EXEC SQL
               UPDATE WCL_ADV.ADV_ADJUST_REQ
                  SET STATUS = :WS-H-STAT,
                      CHECKER = :WS-H-CHECKER
                WHERE ADJUST_ID = TRIM(:WS-H-ADJ)
                  AND STATUS = 'P'
           END-EXEC
           IF SQLCODE = 0
               EXEC SQL COMMIT END-EXEC
           ELSE
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO AC-MSG
           END-IF.
       6000-READ-ADVISOR.
           MOVE 'N' TO WS-ADV-OK
           PERFORM 6100-OPEN
           IF WS-FS NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-ADV TO AMF-KEY
           READ ADV-FILE
               INVALID KEY MOVE 'N' TO WS-ADV-OK
               NOT INVALID KEY MOVE 'Y' TO WS-ADV-OK
           END-READ
           CLOSE ADV-FILE.
       6100-OPEN.
           DISPLAY 'WC_WORK' UPON ENVIRONMENT-NAME
           ACCEPT WS-WORK FROM ENVIRONMENT-VALUE
           IF WS-WORK = SPACES
               MOVE 'work' TO WS-WORK
           END-IF
           MOVE SPACES TO WS-PATH
           STRING FUNCTION TRIM(WS-WORK)
                  '/data/WCL.ADV.ADVMAST.KSDS'
               DELIMITED BY SIZE INTO WS-PATH
           SET ENVIRONMENT 'DD_ADVMAST' TO WS-PATH
           OPEN INPUT ADV-FILE.
       7000-READ-REQ.
           MOVE 'N' TO WS-FOUND
           MOVE 'Y' TO WS-SQL-OK
           PERFORM 8000-CONNECT
           IF WS-CONNECTED NOT = 'Y'
               MOVE 'N' TO WS-SQL-OK
               MOVE WS-DB-ERR TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 7200-ENSURE
           IF WS-SQL-OK NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-ADJ TO WS-H-ADJ
           MOVE SPACES TO WS-H-ADV WS-H-REASON
           MOVE SPACES TO WS-H-MAKER WS-H-CHECKER WS-H-STAT
           MOVE 0 TO WS-H-AMT
           EXEC SQL
               SELECT ADVISOR_ID, AMOUNT, REASON,
                      MAKER, CHECKER, STATUS
                 INTO :WS-H-ADV, :WS-H-AMT, :WS-H-REASON,
                      :WS-H-MAKER, :WS-H-CHECKER, :WS-H-STAT
                 FROM WCL_ADV.ADV_ADJUST_REQ
                WHERE ADJUST_ID = TRIM(:WS-H-ADJ)
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-FOUND
               EXEC SQL COMMIT END-EXEC
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
                   MOVE WS-DB-ERR TO AC-MSG
               ELSE
                   EXEC SQL COMMIT END-EXEC
               END-IF
           END-IF.
       7100-INSERT.
           MOVE 'Y' TO WS-SQL-OK
           MOVE WS-ADJ TO WS-H-ADJ
           MOVE WS-ADV TO WS-H-ADV
           MOVE WS-AMT TO WS-H-AMT
           MOVE WS-REASON TO WS-H-REASON
           MOVE WS-USERID TO WS-H-MAKER
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_ADJUST_REQ
                   (ADJUST_ID, ADVISOR_ID, AMOUNT, REASON,
                    MAKER, CHECKER, STATUS, BUS_DATE)
               VALUES (TRIM(:WS-H-ADJ), TRIM(:WS-H-ADV),
                       :WS-H-AMT, :WS-H-REASON,
                       :WS-H-MAKER, ' ', 'P', 0)
           END-EXEC
           IF SQLCODE = 0
               EXEC SQL COMMIT END-EXEC
           ELSE
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO AC-MSG
           END-IF.
       7200-ENSURE.
           EXEC SQL
               CREATE TABLE IF NOT EXISTS
                   WCL_ADV.ADV_ADJUST_REQ (
                   ADJUST_ID VARCHAR(16) NOT NULL,
                   ADVISOR_ID VARCHAR(8) NOT NULL,
                   AMOUNT NUMERIC(15,2) NOT NULL,
                   REASON VARCHAR(4) NOT NULL,
                   MAKER VARCHAR(8) NOT NULL,
                   CHECKER VARCHAR(8) NOT NULL,
                   STATUS CHAR(1) NOT NULL,
                   BUS_DATE INTEGER NOT NULL,
                   PRIMARY KEY (ADJUST_ID))
           END-EXEC
           IF SQLCODE = 0
               EXEC SQL COMMIT END-EXEC
           ELSE
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO AC-MSG
           END-IF.
       5000-SEND.
           MOVE LOW-VALUES TO ADVM08AO
           MOVE WS-USERID TO USERIDO
           MOVE WS-ADJ TO ADJIDO
           MOVE WS-ACT TO ACTO
           MOVE WS-ROLE TO ROLEO
           MOVE WS-ADV TO ADVIDO
           IF WS-AMT NOT = 0
               MOVE WS-AMT TO WS-E-AMT
               MOVE WS-E-AMT TO AMTO
           END-IF
           MOVE WS-REASON TO REASONO
           MOVE SPACES TO WS-STAT-TXT
           EVALUATE WS-STAT
             WHEN 'P' MOVE 'PENDING' TO WS-STAT-TXT
             WHEN 'A' MOVE 'APPROVED' TO WS-STAT-TXT
             WHEN 'R' MOVE 'REJECTED' TO WS-STAT-TXT
             WHEN OTHER MOVE WS-STAT TO WS-STAT-TXT
           END-EVALUATE
           MOVE WS-STAT-TXT TO STATO
           MOVE WS-MAKER TO MAKERO
           MOVE WS-CHECKER TO CHECKERO
           MOVE WS-ADJ TO AC-ADJID
           MOVE WS-ACT TO AC-AACT
           MOVE WS-ROLE TO AC-AROLE
           MOVE AC-MSG TO MSGO
           MOVE SPACES TO AC-MSG
           MOVE 'ENTER=INQUIRE PF5=APPROVE/REJECT PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('ADVM08A') MAPSET('ADVM0800') ERASE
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
