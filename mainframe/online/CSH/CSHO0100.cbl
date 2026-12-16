      *================================================================*
      * CSHO0100 - WIRE ENTRY CS01 (MAP CSHM01A)                       *
      * REACHED FROM THE CASH MENU (OPTION 3), PF5 ON BALANCE INQUIRY  *
      * (CS03) / ACTIVITY (CS04), OR TYPED CS01.                       *
      * CAPTURES ACCOUNT, AMOUNT, BENEFICIARY ID, DATE THE BENEFICIARY *
      * WAS ADDED (YYYYMMDD, BLANK = NEW), THIRD-PARTY FLAG AND LOA    *
      * REFERENCE. SHOWS CLIENT NAME, ACCOUNT STATUS AND AVAILABLE TO  *
      * WITHDRAW (CSHSP002, CSH-BR-030).                               *
      * ENTER  : VALIDATE THE TYPED FIELDS AND REDISPLAY.              *
      * PF5    : VALIDATE, KEEP THE WIRE IN CSHCOMM (SC-WIRE) AND GO   *
      *          TO WIRE VERIFY CS02 (CSHO0200), WHICH CALLS CSHSP003. *
      *          A NEW REQUEST ID IS ASSIGNED ONLY WHEN THE WIRE DATA  *
      *          CHANGED, SO A RE-SENT VERIFY CANNOT CREATE A SECOND   *
      *          WIRE (WC-SP-004 IDEMPOTENT REQUEST ID).               *
      * PF4 BALANCE (CS03), PF2 ACTIVITY (CS04); PF3 RETURN TO THE     *
      * CALLER (RETURN STACK, EMPTY -> CASH MENU).                     *
      * RULES  : CSH-BR-030, CSH-BR-031, CSH-BR-032                    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHO0100.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY CSHCOMM.
       COPY CSHM0100.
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
       01  WS-IN-ACCT                   PIC X(10).
       01  WS-ERR                       PIC X(1)  VALUE 'N'.
       01  WS-ED                        PIC ---,---,---,--9.99.
      *> SAVED WIRE BEFORE THE TYPED CHANGES (REQUEST ID DECISION)
       01  WS-OLD.
           05  WS-O-ACCT                PIC X(10).
           05  WS-O-AMOUNT              PIC S9(13)V99.
           05  WS-O-BENE                PIC X(12).
           05  WS-O-BADD                PIC X(8).
           05  WS-O-THIRD               PIC X(1).
           05  WS-O-LOA                 PIC X(20).
      *> AMOUNT TEXT PARSING
       01  WS-AMT-TXT                   PIC X(18).
       01  WS-AMT-VAL                   PIC 9(13)V99.
       01  WS-INT-DIG                   PIC 9(2).
       01  WS-DEC-DIG                   PIC 9(1).
       01  WS-SEEN-DOT                  PIC X(1).
       01  WS-CH                        PIC X(1).
       01  WS-IX                        PIC 9(2).
      *> DATE CHECK
       01  WS-DATE-IN                   PIC X(8).
       01  WS-DATE-OK                   PIC X(1).
       01  WS-H-DATE-OK                 PIC X(1).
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
           IF SC-FROM-PGM NOT = 'CSHO0100'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CSHO0100' TO SC-FROM-PGM
           EXEC CICS RETURN TRANSID('CS01')
                COMMAREA(CSH-COMMAREA) LENGTH(LENGTH OF CSH-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
      *> COMING BACK FROM VERIFY (PF3 / PF12) KEEPS THE TYPED WIRE
           MOVE SPACES TO SC-STATE
           IF SC-FROM-PGM NOT = 'CSHO0200'
               IF SC-W-REQ-ST = 'D' OR SC-W-REQ-ST = 'C'
                  OR SC-W-AMOUNT = ZERO
                   INITIALIZE SC-WIRE
                   MOVE SPACES TO SC-W-REQ-ID
                   MOVE SPACES TO SC-W-REQ-ST
               END-IF
           END-IF
           IF SC-W-THIRD = SPACES
               MOVE 'N' TO SC-W-THIRD
           END-IF
           IF SC-ACCOUNT = SPACES AND SC-MSG = SPACES
               MOVE 'TYPE AN ACCOUNT NUMBER' TO SC-MSG
           END-IF
           PERFORM 4000-LOAD-ACCOUNT
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               PERFORM 2800-BACK
             WHEN DFHENTER
               PERFORM 2100-RECEIVE
               IF AMOUNTL > 0 OR BENEL > 0 OR BADDL > 0
                  OR THIRDL > 0 OR LOAL > 0
                  OR SC-W-AMOUNT > 0 OR SC-W-BENE NOT = SPACES
                   PERFORM 3000-VALIDATE
               END-IF
               PERFORM 4000-LOAD-ACCOUNT
               PERFORM 5000-SEND
             WHEN DFHPF5
               PERFORM 2100-RECEIVE
               PERFORM 3000-VALIDATE
               PERFORM 4000-LOAD-ACCOUNT
               IF WS-ERR = 'N' AND WS-FOUND = 'Y'
                   PERFORM 2500-TO-VERIFY
               ELSE
                   PERFORM 5000-SEND
               END-IF
             WHEN DFHPF4
               PERFORM 2100-RECEIVE
               MOVE 'CSHO0300' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF2
               PERFORM 2100-RECEIVE
               MOVE 'CSHO0400' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF5 PF4 PF2 PF3' TO SC-MSG
               PERFORM 4000-LOAD-ACCOUNT
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-RECEIVE.
           MOVE SPACES TO WS-IN-ACCT
           MOVE 'N' TO WS-ERR
           MOVE SC-ACCOUNT TO WS-O-ACCT
           MOVE SC-W-AMOUNT TO WS-O-AMOUNT
           MOVE SC-W-BENE TO WS-O-BENE
           MOVE SC-W-BENE-ADDED TO WS-O-BADD
           MOVE SC-W-THIRD TO WS-O-THIRD
           MOVE SC-W-LOA TO WS-O-LOA
           EXEC CICS RECEIVE MAP('CSHM01A') MAPSET('CSHM0100')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           IF ACCTL > 0
               MOVE FUNCTION UPPER-CASE(ACCTI) TO WS-IN-ACCT
               IF WS-IN-ACCT NOT = SC-ACCOUNT
                   MOVE WS-IN-ACCT TO SC-ACCOUNT
               END-IF
           END-IF
           IF AMOUNTL > 0
               MOVE FUNCTION TRIM(AMOUNTI) TO WS-AMT-TXT
               PERFORM 3100-PARSE-AMOUNT
               MOVE WS-AMT-TXT TO SC-W-AMOUNT-TXT
           END-IF
           IF BENEL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(BENEI))
                 TO SC-W-BENE
           END-IF
           IF BADDL > 0
               MOVE FUNCTION TRIM(BADDI) TO SC-W-BENE-ADDED
           END-IF
           IF THIRDL > 0
               MOVE FUNCTION UPPER-CASE(THIRDI) TO SC-W-THIRD
               IF SC-W-THIRD = SPACES
                   MOVE 'N' TO SC-W-THIRD
               END-IF
           END-IF
           IF LOAL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(LOAI))
                 TO SC-W-LOA
           END-IF
           IF SC-W-REQ-ST = 'D'
              AND (ACCTL > 0 OR AMOUNTL > 0 OR BENEL > 0 OR BADDL > 0
                   OR THIRDL > 0 OR LOAL > 0)
               MOVE 'C' TO SC-STATE
           END-IF
           IF SC-STATE = 'C'
               MOVE 'C' TO SC-W-REQ-ST
           END-IF.

       2500-TO-VERIFY.
      *> SC-STATE 'C' = A WIRE FIELD WAS RETYPED SINCE THE LAST CREATED
      *> WIRE. SAME WIRE ALREADY CREATED: KEEP THE REQUEST ID SO VERIFY
      *> SHOWS IT INSTEAD OF CREATING A DUPLICATE; CHANGED -> NEW REQUEST.
           IF SC-W-REQ-ST = 'D' AND SC-STATE NOT = 'C'
               CONTINUE
           ELSE
               IF SC-W-REQ-ST = 'D' OR SC-W-REQ-ST = 'C'
                  OR SC-W-REQ-ID = SPACES
                   PERFORM 4700-REQUEST-ID
               END-IF
               MOVE 'P' TO SC-W-REQ-ST
           END-IF
           MOVE SPACES TO SC-STATE SC-MSG
           IF SC-STACK-N < 6
               ADD 1 TO SC-STACK-N
               MOVE 'CSHO0100' TO SC-STACK(SC-STACK-N)
           END-IF
           MOVE 'CSHO0100' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM('CSHO0200')
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) RESP(WS-RESP) END-EXEC
           IF SC-STACK-N > 0
               SUBTRACT 1 FROM SC-STACK-N
           END-IF
           MOVE 'PROGRAM CSHO0200 IS NOT INSTALLED' TO SC-MSG
           PERFORM 5000-SEND.

       2700-GOTO.
           MOVE SPACES TO SC-STATE
           IF SC-STACK-N < 6
               ADD 1 TO SC-STACK-N
               MOVE 'CSHO0100' TO SC-STACK(SC-STACK-N)
           END-IF
           MOVE 'CSHO0100' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) RESP(WS-RESP) END-EXEC
           IF SC-STACK-N > 0
               SUBTRACT 1 FROM SC-STACK-N
           END-IF
           STRING 'PROGRAM ' WS-TARGET ' IS NOT INSTALLED'
                  DELIMITED BY SIZE INTO SC-MSG
           PERFORM 4000-LOAD-ACCOUNT
           PERFORM 5000-SEND.

       2800-BACK.
           MOVE SPACES TO SC-STATE
           IF SC-STACK-N > 0
               MOVE SC-STACK(SC-STACK-N) TO SC-RETURN-PGM
               SUBTRACT 1 FROM SC-STACK-N
           ELSE
               MOVE 'CSHO0000' TO SC-RETURN-PGM
           END-IF
           MOVE 'CSHO0100' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(SC-RETURN-PGM)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * EDITS                                                          *
      *----------------------------------------------------------------*
       3000-VALIDATE.
           IF WS-ERR = 'Y'
               EXIT PARAGRAPH
           END-IF
           IF SC-ACCOUNT = SPACES
               MOVE 'Y' TO WS-ERR
               MOVE 'ACCOUNT NUMBER REQUIRED' TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-W-AMOUNT NOT > 0
               MOVE 'Y' TO WS-ERR
               MOVE 'CSH-BR-031 WIRE AMOUNT MUST BE POSITIVE'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-W-BENE = SPACES
               MOVE 'Y' TO WS-ERR
               MOVE 'BENEFICIARY ID REQUIRED' TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-W-BENE-ADDED NOT = SPACES
               MOVE SC-W-BENE-ADDED TO WS-DATE-IN
               PERFORM 3200-CHECK-DATE
               IF WS-DATE-OK = 'N'
                   MOVE 'Y' TO WS-ERR
                   MOVE 'BENEFICIARY ADDED DATE MUST BE YYYYMMDD'
                     TO SC-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF SC-W-THIRD NOT = 'Y' AND SC-W-THIRD NOT = 'N'
               MOVE 'Y' TO WS-ERR
               MOVE 'THIRD PARTY MUST BE Y OR N' TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-W-THIRD = 'Y' AND SC-W-LOA = SPACES
               MOVE 'Y' TO WS-ERR
               MOVE 'CSH-BR-032 THIRD-PARTY WIRE NEEDS A SIGNED LOA'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF.

       3100-PARSE-AMOUNT.
           MOVE ZERO TO WS-AMT-VAL WS-INT-DIG WS-DEC-DIG
           MOVE 'N' TO WS-SEEN-DOT
           IF WS-AMT-TXT = SPACES
               MOVE ZERO TO SC-W-AMOUNT
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-IX FROM 1 BY 1 UNTIL WS-IX > 18
               MOVE WS-AMT-TXT(WS-IX:1) TO WS-CH
               EVALUATE TRUE
                 WHEN WS-CH = SPACE OR WS-CH = ','
                   CONTINUE
                 WHEN WS-CH = '.'
                   IF WS-SEEN-DOT = 'Y'
                       PERFORM 3190-BAD-AMOUNT
                   END-IF
                   MOVE 'Y' TO WS-SEEN-DOT
                 WHEN WS-CH >= '0' AND WS-CH <= '9'
                   IF WS-SEEN-DOT = 'N'
                       ADD 1 TO WS-INT-DIG
                       IF WS-INT-DIG > 13
                           PERFORM 3190-BAD-AMOUNT
                       ELSE
                           COMPUTE WS-AMT-VAL = WS-AMT-VAL * 10
                               + FUNCTION NUMVAL(WS-CH)
                       END-IF
                   ELSE
                       ADD 1 TO WS-DEC-DIG
                       IF WS-DEC-DIG > 2
                           PERFORM 3190-BAD-AMOUNT
                       ELSE
                           IF WS-DEC-DIG = 1
                               COMPUTE WS-AMT-VAL = WS-AMT-VAL
                                   + FUNCTION NUMVAL(WS-CH) / 10
                           ELSE
                               COMPUTE WS-AMT-VAL = WS-AMT-VAL
                                   + FUNCTION NUMVAL(WS-CH) / 100
                           END-IF
                       END-IF
                   END-IF
                 WHEN OTHER
                   PERFORM 3190-BAD-AMOUNT
               END-EVALUATE
           END-PERFORM
           IF WS-ERR = 'N'
               MOVE WS-AMT-VAL TO SC-W-AMOUNT
           END-IF.

       3190-BAD-AMOUNT.
           IF WS-ERR = 'N'
               MOVE 'Y' TO WS-ERR
               MOVE 'AMOUNT MUST BE NUMERIC, E.G. 12,500.00' TO SC-MSG
           END-IF
           MOVE ZERO TO SC-W-AMOUNT.

       3200-CHECK-DATE.
           MOVE 'N' TO WS-DATE-OK
           IF WS-DATE-IN NOT NUMERIC
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-H-DATE-OK
           EXEC SQL
               SELECT CASE WHEN TO_CHAR(TO_DATE(:WS-DATE-IN,
                                                'YYYYMMDD'),
                                       'YYYYMMDD') = :WS-DATE-IN
                      THEN 'Y' ELSE 'N' END
                 INTO :WS-H-DATE-OK
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-DATE-OK TO WS-DATE-OK
           END-IF
           EXEC SQL ROLLBACK END-EXEC.

      *----------------------------------------------------------------*
      * ACCOUNT CONTEXT                                                *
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
               IF SC-MSG = SPACES
                   STRING 'ACCOUNT ' SC-ACCOUNT ' NOT FOUND'
                          DELIMITED BY SIZE INTO SC-MSG
               END-IF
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
           STRING 'CS01' WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO W-REQUEST-ID
           MOVE SC-ACCOUNT TO W-ACCOUNT
           MOVE ZERO TO W-AMOUNT W-AVAILABLE
           MOVE SPACES TO W-BLOCKED W-BLOCK-REASON W-RESULT-CODE
                          W-RESULT-MSG
           CALL 'CSHSP002' USING W-REQUEST-ID W-ACCOUNT W-AMOUNT
                W-AVAILABLE W-BLOCKED W-BLOCK-REASON W-RESULT-CODE
                W-RESULT-MSG
           END-CALL.

       4700-REQUEST-ID.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO SC-W-REQ-ID
           STRING 'CS01WIRE' WS-NOW(3:16) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO SC-W-REQ-ID.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CSHM01AO
           MOVE WS-USERID TO USERIDO
           MOVE SC-ACCOUNT TO ACCTO
           IF WS-FOUND = 'Y'
               MOVE WS-C-NAME TO CNAMEO
               MOVE WS-A-STATUS TO ASTATO
               IF W-RESULT-CODE = '0000' OR W-RESULT-CODE = '1423'
                   MOVE W-AVAILABLE TO WS-ED
                   MOVE WS-ED TO WAVAILO
                   IF W-BLOCKED = 'Y'
                       STRING 'BLOCKED: '
                              FUNCTION TRIM(W-BLOCK-REASON)
                              DELIMITED BY SIZE INTO WBLOCKO
                   END-IF
               END-IF
           END-IF
           IF SC-W-AMOUNT > 0
               MOVE SC-W-AMOUNT TO WS-ED
               MOVE WS-ED TO AMOUNTO
           END-IF
           MOVE SC-W-BENE TO BENEO
           MOVE SC-W-BENE-ADDED TO BADDO
           MOVE SC-W-THIRD TO THIRDO
           MOVE SC-W-LOA TO LOAO
           MOVE SC-MSG TO MSGO
           MOVE SPACES TO SC-MSG
           IF SC-W-REQ-ST = 'D'
                   MOVE 'LAST WIRE WAS CREATED ALREADY'
                     TO MSG2O
           END-IF
           MOVE 'ENTER=CHK PF5=VERIFY PF4=BALANCE PF2=ACTIVITY PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CSHM01A') MAPSET('CSHM0100') ERASE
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
