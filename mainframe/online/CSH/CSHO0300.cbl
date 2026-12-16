      *================================================================*
      * CSHO0300 - BALANCE INQUIRY CS03 (MAP CSHM03A)                  *
      * REACHED FROM THE CASH MENU (OPTION 1) OR TYPED CS03.           *
      * CALLS CSHSP001 (BALANCE INQUIRY: CASH, SWEEP, MARGIN DEBIT,    *
      * SHORT, PENDING CREDIT / DEBIT, AVAILABLE CASH, CSH-BR-001)     *
      * FOR THE ACCOUNT, LATEST OR AS OF A DATE YYYYMMDD, AND CSHSP002 *
      * (AVAILABLE TO WITHDRAW, BLOCKED Y/N AND REASON, CSH-BR-030).   *
      * SHOWS THE ACCOUNT'S CLIENT, TYPE AND STATUS.                   *
      * A DIFFERENT ACCOUNT OR AS-OF DATE TYPED + ENTER -> REFRESH.    *
      * PF4 ACTIVITY (CSHO0400), PF5 WIRE ENTRY (CSHO0100), PF6        *
      * JOURNAL (CSHO0700); PF3 RETURN TO THE CALLER (RETURN STACK,    *
      * EMPTY -> CASH MENU).                                           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHO0300.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY CSHCOMM.
       COPY CSHM0300.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-ASOF                      PIC X(8)  VALUE SPACES.
       01  WS-A-CLIENT                  PIC X(10).
       01  WS-A-TYPE                    PIC X(2).
       01  WS-A-STATUS                  PIC X(10).
       01  WS-C-NAME                    PIC X(40).
       01  WS-IN-ACCT                   PIC X(10).
       01  WS-IN-ASOF                   PIC X(8).
       01  WS-TARGET                    PIC X(8).
       01  WS-ED                        PIC ---,---,---,--9.99.
      *> CSHSP001 PARAMETERS
       01  B-REQUEST-ID                 PIC X(36).
       01  B-ACCOUNT                    PIC X(10).
       01  B-AS-OF                      PIC X(8).
       01  B-BUS-DATE                   PIC X(10).
       01  B-CASH                       PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  B-SWEEP                      PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  B-MARGIN                     PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  B-SHORT                      PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  B-PEND-CR                    PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  B-PEND-DR                    PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  B-AVAILABLE                  PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  B-RESULT-CODE                PIC X(4).
       01  B-RESULT-MSG                 PIC X(200).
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
           IF SC-FROM-PGM NOT = 'CSHO0300'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CSHO0300' TO SC-FROM-PGM
           EXEC CICS RETURN TRANSID('CS03')
                COMMAREA(CSH-COMMAREA) LENGTH(LENGTH OF CSH-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO SC-STATE WS-ASOF
           IF SC-ACCOUNT = SPACES
               MOVE 'TYPE AN ACCOUNT NUMBER' TO SC-MSG
           ELSE
               PERFORM 4000-INQUIRE
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE SPACES TO SC-STATE
               MOVE 'CSHO0300' TO SC-FROM-PGM
               IF SC-STACK-N > 0
                   MOVE SC-STACK(SC-STACK-N) TO SC-RETURN-PGM
                   SUBTRACT 1 FROM SC-STACK-N
               ELSE
                   MOVE 'CSHO0000' TO SC-RETURN-PGM
               END-IF
               EXEC CICS XCTL PROGRAM(SC-RETURN-PGM)
                    COMMAREA(CSH-COMMAREA)
                    LENGTH(LENGTH OF CSH-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-ENTER
             WHEN DFHPF4
               MOVE 'CSHO0400' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF5
               MOVE 'CSHO0100' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF6
               MOVE 'CSHO0700' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF3 PF4 PF5 PF6' TO SC-MSG
               PERFORM 4000-INQUIRE
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           MOVE SPACES TO WS-IN-ACCT WS-IN-ASOF
           EXEC CICS RECEIVE MAP('CSHM03A') MAPSET('CSHM0300')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP = 0
               IF ACCTL > 0
                   MOVE FUNCTION UPPER-CASE(ACCTI) TO WS-IN-ACCT
               END-IF
               IF ASOFL > 0
                   MOVE FUNCTION TRIM(ASOFI) TO WS-IN-ASOF
               END-IF
           END-IF
           IF WS-IN-ACCT NOT = SPACES
               MOVE WS-IN-ACCT TO SC-ACCOUNT
           END-IF
           IF ASOFL > 0 AND WS-RESP = 0
               IF WS-IN-ASOF = SPACES
                   MOVE SPACES TO WS-ASOF
               ELSE
                   IF WS-IN-ASOF IS NUMERIC
                      AND WS-IN-ASOF(1:4) >= '1900'
                       MOVE WS-IN-ASOF TO WS-ASOF
                   ELSE
                       MOVE 'AS OF DATE MUST BE YYYYMMDD' TO SC-MSG
                   END-IF
               END-IF
           END-IF
           PERFORM 4000-INQUIRE
           PERFORM 5000-SEND.

       2700-GOTO.
           PERFORM 4000-INQUIRE
           IF WS-FOUND NOT = 'Y'
               IF SC-MSG = SPACES
                   MOVE 'ENTER AN ACCOUNT FIRST' TO SC-MSG
               END-IF
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO SC-STATE
           IF SC-STACK-N < 6
               ADD 1 TO SC-STACK-N
               MOVE 'CSHO0300' TO SC-STACK(SC-STACK-N)
           END-IF
           MOVE 'CSHO0300' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) RESP(WS-RESP) END-EXEC
           IF SC-STACK-N > 0
               SUBTRACT 1 FROM SC-STACK-N
           END-IF
           STRING 'PROGRAM ' WS-TARGET ' IS NOT INSTALLED'
                  DELIMITED BY SIZE INTO SC-MSG
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * INQUIRY                                                        *
      *----------------------------------------------------------------*
       4000-INQUIRE.
           MOVE 'N' TO WS-FOUND
           IF SC-ACCOUNT = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 4700-REQUEST-ID
           MOVE B-REQUEST-ID TO W-REQUEST-ID
           MOVE SC-ACCOUNT TO B-ACCOUNT W-ACCOUNT
           MOVE WS-ASOF TO B-AS-OF
           MOVE SPACES TO B-BUS-DATE B-RESULT-CODE B-RESULT-MSG
           MOVE ZERO TO B-CASH B-SWEEP B-MARGIN B-SHORT B-PEND-CR
                        B-PEND-DR B-AVAILABLE
           CALL 'CSHSP001' USING B-REQUEST-ID B-ACCOUNT B-AS-OF
                B-BUS-DATE B-CASH B-SWEEP B-MARGIN B-SHORT B-PEND-CR
                B-PEND-DR B-AVAILABLE B-RESULT-CODE B-RESULT-MSG
           END-CALL
           IF B-RESULT-CODE = '1404'
               IF SC-MSG = SPACES
                   STRING 'ACCOUNT ' SC-ACCOUNT ' NOT FOUND'
                          DELIMITED BY SIZE INTO SC-MSG
               END-IF
               EXIT PARAGRAPH
           END-IF
           IF B-RESULT-CODE NOT = '0000'
               IF SC-MSG = SPACES
                   STRING 'CSHSP001 ' B-RESULT-CODE ': '
                          FUNCTION TRIM(B-RESULT-MSG)
                          DELIMITED BY SIZE INTO SC-MSG
               END-IF
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-FOUND
           IF B-BUS-DATE = SPACES AND SC-MSG = SPACES
               STRING 'NO BALANCE FOR ' SC-ACCOUNT ' ON OR BEFORE '
                      WS-ASOF DELIMITED BY SIZE INTO SC-MSG
           END-IF
           MOVE ZERO TO W-AMOUNT W-AVAILABLE
           MOVE SPACES TO W-BLOCKED W-BLOCK-REASON W-RESULT-CODE
                          W-RESULT-MSG
           CALL 'CSHSP002' USING W-REQUEST-ID W-ACCOUNT W-AMOUNT
                W-AVAILABLE W-BLOCKED W-BLOCK-REASON W-RESULT-CODE
                W-RESULT-MSG
           END-CALL
           PERFORM 4200-READ-ACCOUNT.

       4200-READ-ACCOUNT.
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-A-CLIENT WS-A-TYPE WS-A-STATUS WS-C-NAME
           EXEC SQL
               SELECT COALESCE(A.CLIENT_ID, ' '),
                      COALESCE(A.ACCT_TYPE, ' '),
                      COALESCE(A.STATUS, ' '),
                      COALESCE(C.NAME, ' ')
                 INTO :WS-A-CLIENT, :WS-A-TYPE, :WS-A-STATUS,
                      :WS-C-NAME
                 FROM WCL_CLI.CLI_ACCOUNT A
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = A.CLIENT_ID
                WHERE A.ACCOUNT_NO = :SC-ACCOUNT
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
           ELSE
               EXEC SQL ROLLBACK END-EXEC
           END-IF.

       4700-REQUEST-ID.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO B-REQUEST-ID
           STRING 'CS03' WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO B-REQUEST-ID.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CSHM03AO
           MOVE WS-USERID TO USERIDO
           MOVE SC-ACCOUNT TO ACCTO
           MOVE WS-ASOF TO ASOFO
           IF WS-FOUND = 'Y'
               MOVE WS-A-CLIENT TO CLIDO
               MOVE WS-C-NAME TO CNAMEO
               MOVE WS-A-TYPE TO ATYPEO
               MOVE WS-A-STATUS TO ASTATO
               MOVE B-BUS-DATE TO BDATEO
               MOVE B-CASH TO WS-ED
               MOVE WS-ED TO CASHO
               MOVE B-SWEEP TO WS-ED
               MOVE WS-ED TO SWEEPO
               MOVE B-MARGIN TO WS-ED
               MOVE WS-ED TO MARGINO
               MOVE B-SHORT TO WS-ED
               MOVE WS-ED TO SHORTO
               MOVE B-PEND-CR TO WS-ED
               MOVE WS-ED TO PENDCRO
               MOVE B-PEND-DR TO WS-ED
               MOVE WS-ED TO PENDDRO
               MOVE B-AVAILABLE TO WS-ED
               MOVE WS-ED TO AVAILO
               IF W-RESULT-CODE = '0000' OR W-RESULT-CODE = '1423'
                   MOVE W-AVAILABLE TO WS-ED
                   MOVE WS-ED TO WAVAILO
                   MOVE W-BLOCKED TO WBLOCKO
                   MOVE W-BLOCK-REASON TO WREASO
               ELSE
                   IF SC-MSG = SPACES
                       STRING 'CSHSP002 ' W-RESULT-CODE ': '
                              FUNCTION TRIM(W-RESULT-MSG)
                              DELIMITED BY SIZE INTO SC-MSG
                   END-IF
               END-IF
           END-IF
           MOVE SC-MSG TO MSGO
           MOVE SPACES TO SC-MSG
           MOVE 'ENTER=REFR PF4=ACTIVITY PF5=WIRE PF6=JOURNAL PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CSHM03A') MAPSET('CSHM0300') ERASE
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
