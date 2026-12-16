      *================================================================*
      * CSHO0600 - WIRE STATUS CS06 (MAP CSHM06A)                      *
      * REACHED FROM THE CASH MENU (OPTION 5, WIRE ID TYPED ON THE     *
      * MENU), WIRE VERIFY CS02 (PF6), APPROVAL QUEUE CS05 (S) OR      *
      * TYPED CS06.                                                    *
      * SHOWS ONE WIRE REQUEST (CSH_WIRE_REQ): ACCOUNT, CLIENT, AMOUNT,*
      * BENEFICIARY, THIRD PARTY / LOA, MAKER, CHECKERS, CALL-BACK,    *
      * AML REVIEW, CREATED / APPROVED TIMES, AND THE NEXT STEP FOR    *
      * THE WIRE UNDER CSH-BR-031 (CALL-BACK, SECOND CHECKER, RELEASE).*
      * A NEW WIRE ID TYPED + ENTER SHOWS THAT WIRE.                   *
      * PF5 APPROVAL QUEUE (CS05), PF4 BALANCE INQUIRY (CS03) FOR THE  *
      * WIRE'S ACCOUNT, PF2 WIRE ENTRY (CS01); PF3 RETURN TO THE       *
      * CALLER (RETURN STACK, EMPTY -> CASH MENU).                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHO0600.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY CSHCOMM.
       COPY CSHM0600.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-TARGET                    PIC X(8).
       01  WS-IN-WIRE                   PIC X(20).
       01  WS-ED                        PIC ---,---,---,--9.99.
       01  WS-TS                        PIC X(12).
       01  WS-TSF                       PIC X(16).
       01  WS-C-NAME                    PIC X(40).
       01  WS-A-STATUS                  PIC X(10).
       01  R-ACCT                       PIC X(10).
       01  R-AMT                        PIC S9(13)V99.
       01  R-BENE                       PIC X(12).
       01  R-BADD                       PIC X(10).
       01  R-THIRD                      PIC X(1).
       01  R-LOA                        PIC X(20).
       01  R-MAKER                      PIC X(8).
       01  R-CHK1                       PIC X(8).
       01  R-CHK2                       PIC X(8).
       01  R-CBREQ                      PIC X(1).
       01  R-CBDONE                     PIC X(1).
       01  R-NCHK                       PIC X(1).
       01  R-AML                        PIC X(1).
       01  R-STATUS                     PIC X(8).
       01  R-CREATED                    PIC X(12).
       01  R-APPROVED                   PIC X(12).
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
           IF SC-FROM-PGM NOT = 'CSHO0600'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CSHO0600' TO SC-FROM-PGM
           EXEC CICS RETURN TRANSID('CS06')
                COMMAREA(CSH-COMMAREA) LENGTH(LENGTH OF CSH-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO SC-STATE
           IF SC-WIRE-ID = SPACES
               MOVE 'TYPE A WIRE ID' TO SC-MSG
           ELSE
               PERFORM 4000-READ-WIRE
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE SPACES TO SC-STATE
               IF SC-STACK-N > 0
                   MOVE SC-STACK(SC-STACK-N) TO SC-RETURN-PGM
                   SUBTRACT 1 FROM SC-STACK-N
               ELSE
                   MOVE 'CSHO0000' TO SC-RETURN-PGM
               END-IF
               MOVE 'CSHO0600' TO SC-FROM-PGM
               EXEC CICS XCTL PROGRAM(SC-RETURN-PGM)
                    COMMAREA(CSH-COMMAREA)
                    LENGTH(LENGTH OF CSH-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-RECEIVE
               PERFORM 4000-READ-WIRE
               PERFORM 5000-SEND
             WHEN DFHPF5
               MOVE 'CSHO0500' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF4
               PERFORM 4000-READ-WIRE
               IF WS-FOUND = 'Y'
                   MOVE R-ACCT TO SC-ACCOUNT
                   MOVE 'CSHO0300' TO WS-TARGET
                   PERFORM 2700-GOTO
               ELSE
                   IF SC-MSG = SPACES
                       MOVE 'SHOW A WIRE FIRST' TO SC-MSG
                   END-IF
                   PERFORM 5000-SEND
               END-IF
             WHEN DFHPF2
               PERFORM 4000-READ-WIRE
               IF WS-FOUND = 'Y'
                   MOVE R-ACCT TO SC-ACCOUNT
               END-IF
               MOVE 'CSHO0100' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF2 PF4 PF5 PF3' TO SC-MSG
               PERFORM 4000-READ-WIRE
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-RECEIVE.
           EXEC CICS RECEIVE MAP('CSHM06A') MAPSET('CSHM0600')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP = 0 AND WIREIDL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(WIREIDI))
                 TO WS-IN-WIRE
               IF WS-IN-WIRE NOT = SPACES
                   MOVE WS-IN-WIRE TO SC-WIRE-ID
               END-IF
           END-IF.

       2700-GOTO.
           MOVE SPACES TO SC-STATE
           IF SC-STACK-N < 6
               ADD 1 TO SC-STACK-N
               MOVE 'CSHO0600' TO SC-STACK(SC-STACK-N)
           END-IF
           MOVE 'CSHO0600' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) RESP(WS-RESP) END-EXEC
           IF SC-STACK-N > 0
               SUBTRACT 1 FROM SC-STACK-N
           END-IF
           STRING 'PROGRAM ' WS-TARGET ' IS NOT INSTALLED'
                  DELIMITED BY SIZE INTO SC-MSG
           PERFORM 4000-READ-WIRE
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * WIRE                                                           *
      *----------------------------------------------------------------*
       4000-READ-WIRE.
           MOVE 'N' TO WS-FOUND
           IF SC-WIRE-ID = SPACES
               IF SC-MSG = SPACES
                   MOVE 'TYPE A WIRE ID' TO SC-MSG
               END-IF
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO R-ACCT R-BENE R-BADD R-THIRD R-LOA R-MAKER
                          R-CHK1 R-CHK2 R-CBREQ R-CBDONE R-NCHK R-AML
                          R-STATUS R-CREATED R-APPROVED WS-C-NAME
                          WS-A-STATUS
           MOVE ZERO TO R-AMT
           EXEC SQL
               SELECT LEFT(COALESCE(W.ACCOUNT_NO, ' '), 10),
                      COALESCE(W.AMOUNT, 0),
                      LEFT(COALESCE(W.BENEFICIARY_ID, ' '), 12),
                      COALESCE(TO_CHAR(W.BENE_ADDED, 'YYYY-MM-DD'),
                               ' '),
                      COALESCE(W.THIRD_PARTY, ' '),
                      LEFT(COALESCE(W.LOA_REF, ' '), 20),
                      LEFT(COALESCE(W.MAKER, ' '), 8),
                      LEFT(COALESCE(W.CHECKER, ' '), 8),
                      LEFT(COALESCE(W.CHECKER2, ' '), 8),
                      COALESCE(W.CALLBACK_REQ, ' '),
                      COALESCE(W.CALLBACK_DONE, ' '),
                      COALESCE(W.CHECKERS_REQ, ' '),
                      COALESCE(W.AML_REVIEW, ' '),
                      LEFT(COALESCE(W.STATUS, ' '), 8),
                      COALESCE(TO_CHAR(W.CREATED_TS, 'YYYYMMDDHH24MI'),
                               ' '),
                      COALESCE(TO_CHAR(W.APPROVED_TS, 'YYYYMMDDHH24MI'),
                               ' '),
                      LEFT(COALESCE(C.NAME, ' '), 40),
                      LEFT(COALESCE(A.STATUS, ' '), 10)
                 INTO :R-ACCT, :R-AMT, :R-BENE, :R-BADD, :R-THIRD,
                      :R-LOA, :R-MAKER, :R-CHK1, :R-CHK2, :R-CBREQ,
                      :R-CBDONE, :R-NCHK, :R-AML, :R-STATUS,
                      :R-CREATED, :R-APPROVED, :WS-C-NAME,
                      :WS-A-STATUS
                 FROM WCL_CSH.CSH_WIRE_REQ W
                 LEFT JOIN WCL_CLI.CLI_ACCOUNT A
                   ON A.ACCOUNT_NO = W.ACCOUNT_NO
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = A.CLIENT_ID
                WHERE W.WIRE_REQ_ID = :SC-WIRE-ID
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 0
               MOVE 'Y' TO WS-FOUND
             WHEN SQLCODE = 100
               IF SC-MSG = SPACES
                   STRING 'WIRE ' DELIMITED BY SIZE
                          SC-WIRE-ID DELIMITED BY SPACE
                          ' NOT FOUND' DELIMITED BY SIZE
                          INTO SC-MSG
               END-IF
             WHEN OTHER
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
           END-EVALUATE
           EXEC SQL ROLLBACK END-EXEC.

       4500-FORMAT-TS.
           MOVE SPACES TO WS-TSF
           IF WS-TS NOT = SPACES
               STRING WS-TS(1:4) '-' WS-TS(5:2) '-' WS-TS(7:2) ' '
                      WS-TS(9:2) ':' WS-TS(11:2)
                      DELIMITED BY SIZE INTO WS-TSF
           END-IF.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CSHM06AO
           MOVE WS-USERID TO USERIDO
           MOVE SC-WIRE-ID TO WIREIDO
           IF WS-FOUND = 'Y'
               MOVE R-STATUS TO WSTATO
               EVALUATE R-STATUS
                 WHEN 'PENDING'
                   MOVE 'AWAITING CHECKER' TO WDESCO
                 WHEN 'AWAIT2'
                   MOVE 'AWAITING 2ND CHECKER' TO WDESCO
                 WHEN 'APPROVED'
                   MOVE 'APPROVED FOR RELEASE' TO WDESCO
                 WHEN 'REJECTED'
                   MOVE 'REJECTED' TO WDESCO
                 WHEN 'SENT'
                   MOVE 'RELEASED TO BANK' TO WDESCO
                 WHEN OTHER
                   MOVE SPACES TO WDESCO
               END-EVALUATE
               MOVE R-ACCT TO ACCTO
               MOVE WS-C-NAME TO CNAMEO
               MOVE WS-A-STATUS TO ASTATO
               MOVE R-AMT TO WS-ED
               MOVE WS-ED TO AMOUNTO
               MOVE R-BENE TO BENEO
               MOVE R-BADD TO BADDO
               MOVE R-THIRD TO THIRDO
               MOVE R-LOA TO LOAO
               MOVE R-MAKER TO MAKERO
               MOVE R-CHK1 TO CHK1O
               MOVE R-CHK2 TO CHK2O
               MOVE R-CREATED TO WS-TS
               PERFORM 4500-FORMAT-TS
               MOVE WS-TSF TO CREATEDO
               MOVE R-APPROVED TO WS-TS
               PERFORM 4500-FORMAT-TS
               MOVE WS-TSF TO APPRO
               MOVE R-CBREQ TO CBREQO
               MOVE R-CBDONE TO CBDONEO
               MOVE R-NCHK TO NCHKO
               MOVE R-AML TO AMLO
               EVALUATE TRUE
                 WHEN R-STATUS = 'PENDING' AND R-CBREQ = 'Y'
                   MOVE 'CALL-BACK TO CLIENT, THEN CHECKER APPROVAL (CS0
      -                 '5)' TO NEXTO
                 WHEN R-STATUS = 'PENDING' AND R-NCHK = '2'
                   MOVE 'FIRST CHECKER APPROVAL, THEN A SECOND CHECKER'
                     TO NEXTO
                 WHEN R-STATUS = 'PENDING'
                   MOVE 'CHECKER APPROVAL ON THE QUEUE (CS05)'
                     TO NEXTO
                 WHEN R-STATUS = 'AWAIT2'
                   MOVE 'SECOND CHECKER (NOT THE FIRST) MUST APPROVE'
                     TO NEXTO
                 WHEN R-STATUS = 'APPROVED'
                   MOVE 'APPROVED - READY FOR RELEASE TO THE BANK'
                     TO NEXTO
                 WHEN OTHER
                   MOVE 'NO ACTION PENDING' TO NEXTO
               END-EVALUATE
               IF R-AML = 'Y'
                   MOVE 'AML REVIEW REQUIRED (CSH-BR-032)' TO MSG2O
               END-IF
           END-IF
           MOVE SC-MSG TO MSGO
           MOVE SPACES TO SC-MSG
           MOVE 'ENTER=SHOW PF5=QUEUE PF4=BALANCE PF2=ENTRY PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CSHM06A') MAPSET('CSHM0600') ERASE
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
