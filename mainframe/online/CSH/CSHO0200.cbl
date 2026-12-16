      *================================================================*
      * CSHO0200 - WIRE VERIFY CS02 (MAP CSHM02A)                      *
      * REACHED FROM WIRE ENTRY CS01 (PF5). SHOWS THE WIRE KEPT IN     *
      * CSHCOMM (ACCOUNT, CLIENT, STATUS, AVAILABLE TO WITHDRAW FROM   *
      * CSHSP002, AMOUNT, BENEFICIARY, THIRD PARTY, LOA, MAKER) AND    *
      * THE EXPECTED CSH-BR-031 OUTCOME (CALL-BACK, CHECKERS).         *
      * PF5    : CREATE THE WIRE REQUEST WITH CSHSP003 (MAKER = THE    *
      *          SIGNED-ON USER). THE REQUEST ID IS THE ONE CS01 PUT   *
      *          IN SC-W-REQ-ID, SO PRESSING PF5 AGAIN, OR RE-SENDING  *
      *          THE SAME WIRE, RETURNS THE WIRE ALREADY CREATED       *
      *          (WC-SP-004). A REJECT (1400/1404/1422/1423/1032) IS   *
      *          SHOWN WITH THE SP MESSAGE; PF12 GOES BACK TO CHANGE.  *
      * PF12   : BACK TO WIRE ENTRY TO CHANGE THE WIRE.                *
      * PF6    : WIRE STATUS CS06 FOR THE CREATED WIRE.                *
      * PF4    : APPROVAL QUEUE CS05.                                  *
      * PF3    : RETURN TO THE CALLER (RETURN STACK).                  *
      * RULES  : CSH-BR-030, CSH-BR-031, CSH-BR-032, WC-SP-004         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHO0200.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY CSHCOMM.
       COPY CSHM0200.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-A-STATUS                  PIC X(10).
       01  WS-C-NAME                    PIC X(40).
       01  WS-TARGET                    PIC X(8).
       01  WS-ED                        PIC ---,---,---,--9.99.
       01  WS-EXP-CB                    PIC X(1).
       01  WS-EXP-NCHK                  PIC X(1).
       01  WS-H-BADD                    PIC X(8).
       01  WS-H-NEWBENE                 PIC X(1).
       01  WS-RSLT                      PIC X(58) VALUE SPACES.
      *> WIRE AS CREATED (READ BACK FROM CSH_WIRE_REQ)
       01  WS-R-WIRE                    PIC X(20).
       01  WS-R-STATUS                  PIC X(8).
       01  WS-R-CB                      PIC X(1).
       01  WS-R-NCHK                    PIC X(1).
       01  WS-R-AML                     PIC X(1).
       01  WS-R-MAKER                   PIC X(8).
       01  WS-R-FOUND                   PIC X(1) VALUE 'N'.
      *> CSHSP002 PARAMETERS
       01  W-REQUEST-ID                 PIC X(36).
       01  W-ACCOUNT                    PIC X(10).
       01  W-AMOUNT                     PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  W-AVAILABLE                  PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  W-BLOCKED                    PIC X(1).
       01  W-BLOCK-REASON               PIC X(40).
       01  W-RESULT-CODE                PIC X(4).
       01  W-RESULT-MSG                 PIC X(200).
      *> CSHSP003 PARAMETERS
       01  M-REQUEST-ID                 PIC X(36).
       01  M-ACCOUNT                    PIC X(10).
       01  M-AMOUNT                     PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  M-BENE                       PIC X(12).
       01  M-BADD                       PIC X(8).
       01  M-THIRD                      PIC X(1).
       01  M-LOA                        PIC X(20).
       01  M-MAKER                      PIC X(8).
       01  M-WIRE-ID                    PIC X(20).
       01  M-STATUS                     PIC X(8).
       01  M-CBREQ                      PIC X(1).
       01  M-NCHK                       PIC X(1).
       01  M-RESULT-CODE                PIC X(4).
       01  M-RESULT-MSG                 PIC X(200).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
               INITIALIZE CSH-COMMAREA
               SET SC-VALID TO TRUE
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO CSH-COMMAREA
               IF NOT SC-VALID
                   EXEC CICS ABEND ABCODE('CSA1') END-EXEC
               END-IF
           END-IF
           IF SC-FROM-PGM NOT = 'CSHO0200'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CSHO0200' TO SC-FROM-PGM
           EXEC CICS RETURN TRANSID('CS02')
                COMMAREA(CSH-COMMAREA) LENGTH(LENGTH OF CSH-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           IF SC-W-AMOUNT NOT > 0 AND SC-MSG = SPACES
               MOVE 'NO WIRE TO VERIFY - ENTER IT ON CS01' TO SC-MSG
           ELSE
               IF SC-W-REQ-ST = 'D'
                   PERFORM 4500-READ-CREATED
                   IF SC-MSG = SPACES
                       STRING 'WIRE ' DELIMITED BY SIZE
                              SC-WIRE-ID DELIMITED BY SPACE
                              ' ALREADY CREATED - PF12 TO ENTER ANOTHER'
                              DELIMITED BY SIZE INTO SC-MSG
                   END-IF
               ELSE
                   IF SC-MSG = SPACES
                       MOVE 'CHECK THE WIRE - PF5 CREATES THE REQUEST'
                         TO SC-MSG
                   END-IF
               END-IF
           END-IF
           PERFORM 4000-LOAD-ACCOUNT
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
             WHEN DFHPF12
               PERFORM 2800-BACK
             WHEN DFHENTER
               PERFORM 4000-LOAD-ACCOUNT
               IF SC-W-REQ-ST = 'D'
                   PERFORM 4500-READ-CREATED
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF5
               PERFORM 3000-CREATE
               PERFORM 4000-LOAD-ACCOUNT
               PERFORM 5000-SEND
             WHEN DFHPF6
               IF SC-W-REQ-ST = 'D' AND SC-WIRE-ID NOT = SPACES
                   MOVE 'CSHO0600' TO WS-TARGET
                   PERFORM 2700-GOTO
               ELSE
                   MOVE 'CREATE THE WIRE FIRST (PF5)' TO SC-MSG
                   PERFORM 4000-LOAD-ACCOUNT
                   PERFORM 5000-SEND
               END-IF
             WHEN DFHPF4
               MOVE 'CSHO0500' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - PF5 PF12 PF6 PF4 PF3' TO SC-MSG
               PERFORM 4000-LOAD-ACCOUNT
               PERFORM 5000-SEND
           END-EVALUATE.

       2700-GOTO.
           MOVE SPACES TO SC-STATE
           IF SC-STACK-N < 6
               ADD 1 TO SC-STACK-N
               MOVE 'CSHO0200' TO SC-STACK(SC-STACK-N)
           END-IF
           MOVE 'CSHO0200' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) RESP(WS-RESP) END-EXEC
           IF SC-STACK-N > 0
               SUBTRACT 1 FROM SC-STACK-N
           END-IF
           STRING 'PROGRAM ' WS-TARGET ' IS NOT INSTALLED'
                  DELIMITED BY SIZE INTO SC-MSG
           PERFORM 4000-LOAD-ACCOUNT
           IF SC-W-REQ-ST = 'D'
               PERFORM 4500-READ-CREATED
           END-IF
           PERFORM 5000-SEND.

       2800-BACK.
           MOVE SPACES TO SC-STATE
           IF SC-STACK-N > 0
               MOVE SC-STACK(SC-STACK-N) TO SC-RETURN-PGM
               SUBTRACT 1 FROM SC-STACK-N
           ELSE
               MOVE 'CSHO0100' TO SC-RETURN-PGM
           END-IF
           MOVE 'CSHO0200' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(SC-RETURN-PGM)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * CREATE (CSHSP003)                                              *
      *----------------------------------------------------------------*
       3000-CREATE.
           IF SC-W-AMOUNT NOT > 0 OR SC-ACCOUNT = SPACES
               MOVE 'NO WIRE TO VERIFY - ENTER IT ON CS01' TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-W-REQ-ST = 'D'
               PERFORM 4500-READ-CREATED
               STRING 'WIRE ' DELIMITED BY SIZE
                      SC-WIRE-ID DELIMITED BY SPACE
                      ' ALREADY CREATED - PF12 TO ENTER ANOTHER'
                      DELIMITED BY SIZE INTO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-W-REQ-ID = SPACES
               MOVE EIBTASKN TO WS-TASKN
               MOVE FUNCTION CURRENT-DATE TO WS-NOW
               STRING 'CS02WIRE' WS-NOW(3:16) WS-TASKN EIBTRMID
                      DELIMITED BY SIZE INTO SC-W-REQ-ID
           END-IF
           MOVE SC-W-REQ-ID TO M-REQUEST-ID
           MOVE SC-ACCOUNT TO M-ACCOUNT
           MOVE SC-W-AMOUNT TO M-AMOUNT
           MOVE SC-W-BENE TO M-BENE
           MOVE SC-W-BENE-ADDED TO M-BADD
           MOVE SC-W-THIRD TO M-THIRD
           MOVE SC-W-LOA TO M-LOA
           MOVE WS-USERID TO M-MAKER
           MOVE SPACES TO M-WIRE-ID M-STATUS M-CBREQ M-NCHK
                          M-RESULT-CODE M-RESULT-MSG
           CALL 'CSHSP003' USING M-REQUEST-ID M-ACCOUNT M-AMOUNT
                M-BENE M-BADD M-THIRD M-LOA M-MAKER M-WIRE-ID
                M-STATUS M-CBREQ M-NCHK M-RESULT-CODE M-RESULT-MSG
           END-CALL
           IF M-RESULT-CODE = '0000'
               MOVE 'D' TO SC-W-REQ-ST
               MOVE M-WIRE-ID TO SC-WIRE-ID
               PERFORM 4500-READ-CREATED
               STRING 'CSHSP003: ' FUNCTION TRIM(M-RESULT-MSG)
                      DELIMITED BY SIZE INTO SC-MSG
           ELSE
               STRING 'CSHSP003 ' M-RESULT-CODE ': '
                      FUNCTION TRIM(M-RESULT-MSG)
                      DELIMITED BY SIZE INTO SC-MSG
               MOVE M-RESULT-CODE TO WS-RSLT
           END-IF.

      *----------------------------------------------------------------*
      * CONTEXT                                                        *
      *----------------------------------------------------------------*
       4000-LOAD-ACCOUNT.
           MOVE 'N' TO WS-FOUND
           MOVE SPACES TO WS-A-STATUS WS-C-NAME
           IF SC-ACCOUNT = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COALESCE(A.STATUS, ' '),
                      COALESCE(C.NAME, ' ')
                 INTO :WS-A-STATUS, :WS-C-NAME
                 FROM WCL_CLI.CLI_ACCOUNT A
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = A.CLIENT_ID
                WHERE A.ACCOUNT_NO = :SC-ACCOUNT
           END-EXEC
           IF SQLCODE = 100
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           MOVE 'Y' TO WS-FOUND
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO W-REQUEST-ID
           STRING 'CS02' WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO W-REQUEST-ID
           MOVE SC-ACCOUNT TO W-ACCOUNT
           MOVE ZERO TO W-AMOUNT W-AVAILABLE
           MOVE SPACES TO W-BLOCKED W-BLOCK-REASON W-RESULT-CODE
                          W-RESULT-MSG
           CALL 'CSHSP002' USING W-REQUEST-ID W-ACCOUNT W-AMOUNT
                W-AVAILABLE W-BLOCKED W-BLOCK-REASON W-RESULT-CODE
                W-RESULT-MSG
           END-CALL
           PERFORM 4200-EXPECTED.

      *> CSH-BR-031 PREVIEW: SAME RULES AS CSHSP003
       4200-EXPECTED.
           MOVE 'N' TO WS-EXP-CB
           IF SC-W-AMOUNT > 50000
               MOVE 'Y' TO WS-EXP-CB
           END-IF
           IF SC-W-BENE-ADDED = SPACES
              OR SC-W-BENE-ADDED NOT NUMERIC
               MOVE 'Y' TO WS-EXP-CB
           ELSE
               MOVE SC-W-BENE-ADDED TO WS-H-BADD
               PERFORM 8000-CONNECT
               IF WS-SQL-OK = 'Y'
                   EXEC SQL
                       SELECT CASE WHEN CURRENT_DATE
                                   - TO_DATE(:WS-H-BADD, 'YYYYMMDD')
                                   < 10
                              THEN 'Y' ELSE 'N' END
                         INTO :WS-H-NEWBENE
                   END-EXEC
                   IF SQLCODE = 0 AND WS-H-NEWBENE = 'Y'
                       MOVE 'Y' TO WS-EXP-CB
                   END-IF
                   EXEC SQL ROLLBACK END-EXEC
               END-IF
           END-IF
           MOVE '1' TO WS-EXP-NCHK
           IF SC-W-AMOUNT > 1000000
               MOVE '2' TO WS-EXP-NCHK
           END-IF.

       4500-READ-CREATED.
           MOVE 'N' TO WS-R-FOUND
           IF SC-W-REQ-ID = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-R-WIRE WS-R-STATUS WS-R-CB WS-R-NCHK
                          WS-R-AML WS-R-MAKER
           EXEC SQL
               SELECT WIRE_REQ_ID,
                      COALESCE(STATUS, ' '),
                      COALESCE(CALLBACK_REQ, ' '),
                      COALESCE(CHECKERS_REQ, ' '),
                      COALESCE(AML_REVIEW, ' '),
                      COALESCE(MAKER, ' ')
                 INTO :WS-R-WIRE, :WS-R-STATUS, :WS-R-CB,
                      :WS-R-NCHK, :WS-R-AML, :WS-R-MAKER
                 FROM WCL_CSH.CSH_WIRE_REQ
                WHERE REQUEST_ID = :SC-W-REQ-ID
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-R-FOUND
               MOVE WS-R-WIRE TO SC-WIRE-ID
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
               END-IF
           END-IF
           EXEC SQL ROLLBACK END-EXEC.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CSHM02AO
           MOVE WS-USERID TO USERIDO
           MOVE SC-ACCOUNT TO ACCTO
           IF WS-FOUND = 'Y'
               MOVE WS-C-NAME TO CNAMEO
               MOVE WS-A-STATUS TO ASTATO
               IF W-RESULT-CODE = '0000' OR W-RESULT-CODE = '1423'
                   MOVE W-AVAILABLE TO WS-ED
                   MOVE WS-ED TO WAVAILO
                   MOVE W-BLOCKED TO WBLOCKO
                   MOVE W-BLOCK-REASON TO WREASO
               END-IF
           END-IF
           MOVE SC-W-AMOUNT TO WS-ED
           MOVE WS-ED TO AMOUNTO
           MOVE SC-W-BENE TO BENEO
           IF SC-W-BENE-ADDED = SPACES
               MOVE 'NEW' TO BADDO
           ELSE
               MOVE SC-W-BENE-ADDED TO BADDO
           END-IF
           MOVE SC-W-THIRD TO THIRDO
           MOVE SC-W-LOA TO LOAO
           MOVE WS-USERID TO MAKERO
           MOVE SPACES TO EXPECTO
           STRING 'CALL-BACK ' WS-EXP-CB '   CHECKERS ' WS-EXP-NCHK
                  DELIMITED BY SIZE INTO EXPECTO
           IF SC-W-REQ-ST = 'D' AND WS-R-FOUND = 'Y'
               MOVE WS-R-WIRE TO WIREIDO
               MOVE WS-R-STATUS TO WSTATO
               MOVE WS-R-CB TO CBREQO
               MOVE WS-R-NCHK TO NCHKO
               MOVE SPACES TO RSLTO
               STRING 'CREATED BY ' WS-R-MAKER '  AML REVIEW '
                      WS-R-AML DELIMITED BY SIZE INTO RSLTO
           ELSE
               IF WS-RSLT NOT = SPACES
                   STRING 'REJECTED ' WS-RSLT
                          DELIMITED BY SIZE INTO RSLTO
               END-IF
           END-IF
           MOVE SC-MSG TO MSGO
           MOVE SPACES TO SC-MSG WS-RSLT
           MOVE 'PF5=CREATE WIRE  PF12=CHANGE  PF6=STATUS  PF4=APPROVALS
      -         ' PF3=BACK' TO KEYSO
           EXEC CICS SEND MAP('CSHM02A') MAPSET('CSHM0200') ERASE
           END-EXEC.

      *----------------------------------------------------------------*
      * SQL (READ ONLY)                                                *
      *----------------------------------------------------------------*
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
       9999-END-OF-PROGRAM.
           GOBACK.
