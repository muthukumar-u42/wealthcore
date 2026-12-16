      *================================================================*
      * CSHO0700 - JOURNAL BETWEEN ACCOUNTS CS07 (MAP CSHM07A)         *
      * REACHED FROM THE CASH MENU (OPTION 6), BALANCE INQUIRY (PF6),  *
      * OR TYPED CS07.                                                 *
      * ONLINE EQUIVALENT OF THE JOURNAL BATCH CSHB5400, POSTED AT     *
      * ONCE TO THE LATEST CASH BALANCE ROWS AND CSH_MOVEMENT:         *
      *  CSH-BR-003 AMOUNT > 0, BOTH ACCOUNTS KNOWN, FROM <> TO        *
      *  CSH-BR-030 FROM / TO ACCOUNT OPEN, NO ACTIVE RST-CIP /        *
      *          RST-OFAC / RST-LEGL ON THE FROM ACCOUNT, AMOUNT <=    *
      *          AVAILABLE (CSH-BR-001: CASH CREDIT + SWEEP - PENDING  *
      *          DEBIT)                                                *
      *  CSH-BR-034 SAME CLIENT -> AUTO-APPROVED; DIFFERENT CLIENTS -> *
      *          LOA REFERENCE + MAKER (SIGNED-ON USER) AND A          *
      *          DIFFERENT CHECKER                                     *
      *  CSH-BR-034 IRA: INTO AN IRA CN / CP / RO (CN = CURRENT TAX    *
      *          YEAR, CP = PRIOR YEAR UNTIL 15 APRIL; CN / CP CAPPED  *
      *          AT REF IRA_CONTRIB_LIM + IRA_CATCHUP_AMT FROM AGE 50, *
      *          YEAR TO DATE FROM EARLIER ONLINE JOURNALS); OUT OF AN *
      *          IRA DN (AGE 60+) OR DE; IRA -> IRA TR, SAME CLIENT.   *
      * POSTING: FROM = FREE CASH FIRST, THEN SWEEP (JNLD); TO = CASH  *
      *          CREDIT (JNLC). BOTH ROWS CARRY 'JNL <REQUEST ID>'.    *
      * ENTER : CHECK THE JOURNAL AND SHOW OWNERSHIP / RESULT.         *
      * PF5   : CHECK AND POST. A POSTED JOURNAL IS NOT POSTED AGAIN   *
      *         UNTIL A FIELD IS RETYPED.                              *
      * PF4 BALANCE OF THE FROM ACCOUNT, PF2 ACTIVITY; PF3 RETURN TO   *
      * THE CALLER (RETURN STACK, EMPTY -> CASH MENU).                 *
      * RULES : CSH-BR-001, CSH-BR-003, CSH-BR-030, CSH-BR-034         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHO0700.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY CSHCOMM.
       COPY CSHM0700.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-OK                        PIC X(1)  VALUE 'Y'.
       01  WS-ERR                       PIC X(1)  VALUE 'N'.
       01  WS-TARGET                    PIC X(8).
       01  WS-CHANGED                   PIC X(1)  VALUE 'N'.
       01  WS-ED                        PIC ---,---,---,--9.99.
       01  WS-ED2                       PIC ---,---,---,--9.99.
       01  WS-REQ-ID                    PIC X(16).
       01  WS-RESULT                    PIC X(58) VALUE SPACES.
       01  WS-MOVES                     PIC X(58) VALUE SPACES.
       01  WS-OWNER                     PIC X(40) VALUE SPACES.
      *> BUSINESS DATE = LATEST BALANCE DATE
       01  WS-BUS-DATE                  PIC X(10).
       01  WS-BUS-YEAR                  PIC 9(4).
       01  WS-BUS-MD                    PIC 9(4).
      *> AMOUNT TEXT PARSING
       01  WS-AMT-TXT                   PIC X(18).
       01  WS-AMT-VAL                   PIC 9(13)V99.
       01  WS-INT-DIG                   PIC 9(2).
       01  WS-DEC-DIG                   PIC 9(1).
       01  WS-SEEN-DOT                  PIC X(1).
       01  WS-CH                        PIC X(1).
       01  WS-IX                        PIC 9(2).
      *> FROM / TO ACCOUNT SNAPSHOTS
       01  WS-F-FOUND                   PIC X(1) VALUE 'N'.
       01  WS-F-CLIENT                  PIC X(10).
       01  WS-F-TYPE                    PIC X(2).
       01  WS-F-STATUS                  PIC X(10).
       01  WS-F-AGE                     PIC S9(4).
       01  WS-F-NAME                    PIC X(30).
       01  WS-F-DATE                    PIC X(10).
       01  WS-F-CASH                    PIC S9(13)V99.
       01  WS-F-SWEEP                   PIC S9(13)V99.
       01  WS-F-PEND                    PIC S9(13)V99.
       01  WS-F-BAL                     PIC X(1) VALUE 'N'.
       01  WS-AVAIL                     PIC S9(13)V99.
       01  WS-REDEEM                    PIC S9(13)V99.
       01  WS-RST                       PIC X(8).
       01  WS-CNT                       PIC S9(9).
       01  WS-CNT-PAD                   PIC X(4).
       01  WS-T-FOUND                   PIC X(1) VALUE 'N'.
       01  WS-T-CLIENT                  PIC X(10).
       01  WS-T-TYPE                    PIC X(2).
       01  WS-T-STATUS                  PIC X(10).
       01  WS-T-AGE                     PIC S9(4).
       01  WS-T-NAME                    PIC X(30).
       01  WS-T-DATE                    PIC X(10).
       01  WS-T-CASH                    PIC S9(13)V99.
       01  WS-T-BAL                     PIC X(1) VALUE 'N'.
       01  WS-APPROVAL                  PIC X(4).
      *> IRA LIMITS
       01  WS-LIMIT                     PIC S9(13)V99.
       01  WS-CATCHUP                   PIC S9(13)V99.
       01  WS-YTD                       PIC S9(13)V99.
       01  WS-ROOM                      PIC S9(13)V99.
       01  WS-TAX-YEAR                  PIC 9(4).
       01  WS-TAXYR-TXT                 PIC X(4).
       01  WS-REF                       PIC X(40).
       01  WS-MV-DR                     PIC X(20).
       01  WS-MV-CR                     PIC X(20).
       01  WS-AMT-NEG                   PIC S9(13)V99.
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
           IF SC-FROM-PGM NOT = 'CSHO0700'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CSHO0700' TO SC-FROM-PGM
           EXEC CICS RETURN TRANSID('CS07')
                COMMAREA(CSH-COMMAREA) LENGTH(LENGTH OF CSH-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           IF SC-STATE = 'D' OR SC-STATE = 'C'
               INITIALIZE SC-JOURNAL
               MOVE SPACES TO SC-J-TAX-YEAR
           END-IF
           MOVE SPACES TO SC-STATE
           IF SC-ACCOUNT = SPACES AND SC-MSG = SPACES
               MOVE 'TYPE THE FROM ACCOUNT' TO SC-MSG
           END-IF
           PERFORM 4000-LOAD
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
               MOVE 'CSHO0700' TO SC-FROM-PGM
               EXEC CICS XCTL PROGRAM(SC-RETURN-PGM)
                    COMMAREA(CSH-COMMAREA)
                    LENGTH(LENGTH OF CSH-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-RECEIVE
               IF WS-ERR = 'N'
                   IF SC-J-TO NOT = SPACES
                      OR SC-J-AMOUNT > 0
                       PERFORM 3000-CHECK
                   END-IF
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF5
               PERFORM 2100-RECEIVE
               IF WS-ERR = 'N'
                   PERFORM 3000-CHECK
                   IF WS-OK = 'Y'
                       PERFORM 6000-POST
                   END-IF
               END-IF
               PERFORM 4000-LOAD
               PERFORM 5000-SEND
             WHEN DFHPF4
               MOVE 'CSHO0300' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF2
               MOVE 'CSHO0400' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF5 PF4 PF2 PF3' TO SC-MSG
               PERFORM 4000-LOAD
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-RECEIVE.
           MOVE 'N' TO WS-ERR WS-CHANGED
           EXEC CICS RECEIVE MAP('CSHM07A') MAPSET('CSHM0700')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               PERFORM 4000-LOAD
               EXIT PARAGRAPH
           END-IF
           IF FACCTL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(FACCTI))
                 TO SC-ACCOUNT
               MOVE 'Y' TO WS-CHANGED
           END-IF
           IF TACCTL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(TACCTI))
                 TO SC-J-TO
               MOVE 'Y' TO WS-CHANGED
           END-IF
           IF AMOUNTL > 0
               MOVE FUNCTION TRIM(AMOUNTI) TO WS-AMT-TXT
               PERFORM 3100-PARSE-AMOUNT
               MOVE 'Y' TO WS-CHANGED
           END-IF
           IF IRACDL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(IRACDI))
                 TO SC-J-CODE
               MOVE 'Y' TO WS-CHANGED
           END-IF
           IF TAXYRL > 0
               MOVE FUNCTION TRIM(TAXYRI) TO SC-J-TAX-YEAR
               MOVE 'Y' TO WS-CHANGED
           END-IF
           IF LOAL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(LOAI))
                 TO SC-J-LOA
               MOVE 'Y' TO WS-CHANGED
           END-IF
           IF CHECKERL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(CHECKERI))
                 TO SC-J-CHECKER
               MOVE 'Y' TO WS-CHANGED
           END-IF
           IF WS-CHANGED = 'Y' AND SC-STATE = 'D'
               MOVE 'C' TO SC-STATE
           END-IF
           PERFORM 4000-LOAD.

       2700-GOTO.
           MOVE SPACES TO SC-STATE
           IF SC-STACK-N < 6
               ADD 1 TO SC-STACK-N
               MOVE 'CSHO0700' TO SC-STACK(SC-STACK-N)
           END-IF
           MOVE 'CSHO0700' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) RESP(WS-RESP) END-EXEC
           IF SC-STACK-N > 0
               SUBTRACT 1 FROM SC-STACK-N
           END-IF
           STRING 'PROGRAM ' WS-TARGET ' IS NOT INSTALLED'
                  DELIMITED BY SIZE INTO SC-MSG
           PERFORM 4000-LOAD
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * EDITS (SAME ORDER AS CSHB5400)                                 *
      *----------------------------------------------------------------*
       3000-CHECK.
           MOVE 'Y' TO WS-OK
           MOVE SPACES TO WS-RESULT WS-OWNER
           IF SC-STATE = 'D'
               MOVE 'N' TO WS-OK
               MOVE 'JOURNAL ALREADY POSTED - CHANGE A FIELD FOR A NEW O
      -             'NE' TO SC-MSG
               EXIT PARAGRAPH
           END-IF
      *> RULE CSH-BR-003 A MOVEMENT NEEDS AN AMOUNT AND BOTH ACCOUNTS
           IF SC-ACCOUNT = SPACES
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-003 FROM ACCOUNT REQUIRED' TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-J-AMOUNT NOT > 0
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-003 JOURNAL AMOUNT MUST BE POSITIVE'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-J-TO = SPACES OR SC-J-TO = SC-ACCOUNT
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-003 TO ACCOUNT MISSING OR SAME AS FROM'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-T-FOUND NOT = 'Y'
               PERFORM 3900-REJECT
               STRING 'CSH-BR-003 TO ACCOUNT ' SC-J-TO ' NOT FOUND'
                      DELIMITED BY SIZE INTO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-F-FOUND NOT = 'Y'
               PERFORM 3900-REJECT
               STRING 'CSH-BR-003 FROM ACCOUNT ' SC-ACCOUNT
                      ' NOT FOUND' DELIMITED BY SIZE INTO SC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 3200-RESTRICTIONS
           IF WS-OK = 'Y'
               PERFORM 3400-APPROVAL
           END-IF
           IF WS-OK = 'Y'
               PERFORM 3600-IRA-RULES
           END-IF
           IF WS-OK = 'Y'
               STRING 'OK - ' WS-APPROVAL ' APPROVAL - PF5 POSTS'
                      DELIMITED BY SIZE INTO WS-RESULT
               IF SC-MSG = SPACES
                   MOVE 'JOURNAL CHECKED - PF5 TO POST' TO SC-MSG
               END-IF
           END-IF.

       3900-REJECT.
           MOVE 'N' TO WS-OK.

      *> RULE CSH-BR-030 STATUS AND RESTRICTIONS BLOCK THE DEBIT LEG
       3200-RESTRICTIONS.
           IF WS-F-STATUS NOT = 'OPEN'
               PERFORM 3900-REJECT
               STRING 'CSH-BR-030 FROM ACCOUNT NOT OPEN ('
                      FUNCTION TRIM(WS-F-STATUS) ') - JOURNAL BLOCKED'
                      DELIMITED BY SIZE INTO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-T-STATUS NOT = 'OPEN'
               PERFORM 3900-REJECT
               STRING 'CSH-BR-030 TO ACCOUNT NOT OPEN ('
                      FUNCTION TRIM(WS-T-STATUS) ') - JOURNAL BLOCKED'
                      DELIMITED BY SIZE INTO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-RST NOT = SPACES
               PERFORM 3900-REJECT
               STRING 'CSH-BR-030 FROM ACCOUNT RESTRICTED ('
                      FUNCTION TRIM(WS-RST) ') - JOURNAL BLOCKED'
                      DELIMITED BY SIZE INTO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-F-BAL = 'N'
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-030 FROM ACCOUNT HAS NO CASH BALANCE'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-J-AMOUNT > WS-AVAIL
               PERFORM 3900-REJECT
               MOVE SC-J-AMOUNT TO WS-ED
               MOVE WS-AVAIL TO WS-ED2
               STRING 'CSH-BR-030 JOURNAL ' FUNCTION TRIM(WS-ED)
                      ' EXCEEDS AVAILABLE ' FUNCTION TRIM(WS-ED2)
                      DELIMITED BY SIZE INTO SC-MSG
           END-IF.

      *> RULE CSH-BR-034 SAME OWNER AUTO; OTHERWISE LOA + MAKER-CHECKER
       3400-APPROVAL.
           IF WS-F-CLIENT = WS-T-CLIENT
               MOVE 'AUTO' TO WS-APPROVAL
               MOVE 'SAME OWNER - AUTO-APPROVED' TO WS-OWNER
               EXIT PARAGRAPH
           END-IF
           MOVE 'DIFFERENT OWNERS - LOA + MAKER-CHECKER' TO WS-OWNER
           EVALUATE TRUE
             WHEN SC-J-LOA = SPACES
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-034 THIRD-PARTY JOURNAL NEEDS A SIGNED LOA'
                 TO SC-MSG
             WHEN SC-J-CHECKER = SPACES
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-034 THIRD-PARTY JOURNAL NEEDS A CHECKER'
                 TO SC-MSG
             WHEN SC-J-CHECKER = WS-USERID
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-034 MAKER CANNOT APPROVE OWN JOURNAL'
                 TO SC-MSG
             WHEN OTHER
               MOVE 'MKCK' TO WS-APPROVAL
           END-EVALUATE.

      *> RULE CSH-BR-034 IRA CONTRIBUTION / DISTRIBUTION CODES, LIMITS
       3600-IRA-RULES.
           EVALUATE TRUE
             WHEN WS-F-TYPE = 'IR' AND WS-T-TYPE = 'IR'
               IF SC-J-CODE NOT = 'TR'
                  OR WS-F-CLIENT NOT = WS-T-CLIENT
                   PERFORM 3900-REJECT
                   MOVE 'CSH-BR-034 IRA TO IRA NEEDS CODE TR AND ONE OWN
      -                 'ER' TO SC-MSG
               END-IF
             WHEN WS-T-TYPE = 'IR'
               PERFORM 3700-CONTRIBUTION
             WHEN WS-F-TYPE = 'IR'
               EVALUATE TRUE
                 WHEN SC-J-CODE NOT = 'DN' AND SC-J-CODE NOT = 'DE'
                   PERFORM 3900-REJECT
                   MOVE 'CSH-BR-034 IRA DISTRIBUTION NEEDS DN OR DE'
                     TO SC-MSG
                 WHEN SC-J-CODE = 'DN' AND WS-F-AGE < 60
                   PERFORM 3900-REJECT
                   MOVE 'CSH-BR-034 DN NORMAL DISTRIBUTION BEFORE AGE 60
      -                 ' - USE DE' TO SC-MSG
               END-EVALUATE
           END-EVALUATE.

       3700-CONTRIBUTION.
           IF SC-J-CODE NOT = 'CN' AND SC-J-CODE NOT = 'CP'
              AND SC-J-CODE NOT = 'RO'
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-034 IRA DEPOSIT NEEDS CODE CN, CP OR RO'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-J-CODE = 'RO'
               EXIT PARAGRAPH
           END-IF
           MOVE SC-J-TAX-YEAR TO WS-TAXYR-TXT
           IF WS-TAXYR-TXT NOT NUMERIC
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-034 TAX YEAR YYYY REQUIRED FOR CN / CP'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-TAXYR-TXT TO WS-TAX-YEAR
           IF SC-J-CODE = 'CN' AND WS-TAX-YEAR NOT = WS-BUS-YEAR
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-034 CN CONTRIBUTION MUST BE FOR THE CURRENT
      -             ' TAX YEAR' TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF SC-J-CODE = 'CP'
              AND (WS-TAX-YEAR NOT = WS-BUS-YEAR - 1
                   OR WS-BUS-MD > 415)
               PERFORM 3900-REJECT
               MOVE 'CSH-BR-034 CP PRIOR-YEAR CONTRIBUTION ONLY UNTIL 15
      -             ' APRIL' TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 3800-YTD
           MOVE WS-LIMIT TO WS-ROOM
           IF WS-T-AGE >= 50
               ADD WS-CATCHUP TO WS-ROOM
           END-IF
           IF WS-YTD + SC-J-AMOUNT > WS-ROOM
               PERFORM 3900-REJECT
               SUBTRACT WS-YTD FROM WS-ROOM
               IF WS-ROOM < 0
                   MOVE 0 TO WS-ROOM
               END-IF
               MOVE WS-ROOM TO WS-ED
               STRING 'CSH-BR-034 IRA CONTRIBUTION LIMIT: ROOM LEFT '
                      FUNCTION TRIM(WS-ED)
                      DELIMITED BY SIZE INTO SC-MSG
           END-IF.

      *> YEAR TO DATE CN / CP CONTRIBUTIONS POSTED ONLINE TO THE TO IRA
       3800-YTD.
           MOVE ZERO TO WS-YTD
           MOVE SPACES TO WS-REF
           STRING '% ' WS-TAXYR-TXT DELIMITED BY SIZE INTO WS-REF
           EXEC SQL
               SELECT COALESCE(SUM(AMOUNT), 0)
                 INTO :WS-YTD
                 FROM WCL_CSH.CSH_MOVEMENT
                WHERE ACCOUNT_NO = :SC-J-TO
                  AND TYPE = 'JNLC'
                  AND SOURCE_APP = 'CSHO0700'
                  AND (SOURCE_REF LIKE '% CN ____'
                       OR SOURCE_REF LIKE '% CP ____')
                  AND SOURCE_REF LIKE :WS-REF
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE ZERO TO WS-YTD
           END-IF
           EXEC SQL ROLLBACK END-EXEC.

       3100-PARSE-AMOUNT.
           MOVE ZERO TO WS-AMT-VAL WS-INT-DIG WS-DEC-DIG
           MOVE 'N' TO WS-SEEN-DOT
           IF WS-AMT-TXT = SPACES
               MOVE ZERO TO SC-J-AMOUNT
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
               MOVE WS-AMT-VAL TO SC-J-AMOUNT
           END-IF.

       3190-BAD-AMOUNT.
           IF WS-ERR = 'N'
               MOVE 'Y' TO WS-ERR
               MOVE 'AMOUNT MUST BE NUMERIC, E.G. 12,500.00' TO SC-MSG
           END-IF
           MOVE ZERO TO SC-J-AMOUNT.

      *----------------------------------------------------------------*
      * LOAD ACCOUNT SNAPSHOTS                                         *
      *----------------------------------------------------------------*
       4000-LOAD.
           MOVE 'N' TO WS-F-FOUND WS-T-FOUND WS-F-BAL WS-T-BAL
           MOVE SPACES TO WS-F-CLIENT WS-F-TYPE WS-F-STATUS WS-F-NAME
                          WS-T-CLIENT WS-T-TYPE WS-T-STATUS WS-T-NAME
                          WS-RST WS-F-DATE WS-T-DATE
           MOVE ZERO TO WS-F-AGE WS-T-AGE WS-F-CASH WS-F-SWEEP
                        WS-F-PEND WS-T-CASH WS-AVAIL
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COALESCE(CAST(MAX(BUS_DATE) AS CHAR(10)),
                               CAST(CURRENT_DATE AS CHAR(10)))
                 INTO :WS-BUS-DATE
                 FROM WCL_CSH.CSH_BALANCE
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-BUS-DATE(1:4) TO WS-BUS-YEAR
           MOVE ZERO TO WS-LIMIT WS-CATCHUP
           EXEC SQL
               SELECT CAST(COALESCE(VALUE, 0) AS NUMERIC(15,2))
                 INTO :WS-LIMIT
                 FROM WCL_REF.REF_REG_PARAM
                WHERE PARAM_ID = 'IRA_CONTRIB_LIM'
                  AND EFF_FROM <= CAST(:WS-BUS-DATE AS DATE)
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= CAST(:WS-BUS-DATE AS DATE))
                ORDER BY EFF_FROM DESC
                LIMIT 1
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE ZERO TO WS-LIMIT
           END-IF
           EXEC SQL
               SELECT CAST(COALESCE(VALUE, 0) AS NUMERIC(15,2))
                 INTO :WS-CATCHUP
                 FROM WCL_REF.REF_REG_PARAM
                WHERE PARAM_ID = 'IRA_CATCHUP_AMT'
                  AND EFF_FROM <= CAST(:WS-BUS-DATE AS DATE)
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= CAST(:WS-BUS-DATE AS DATE))
                ORDER BY EFF_FROM DESC
                LIMIT 1
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE ZERO TO WS-CATCHUP
           END-IF
           COMPUTE WS-BUS-MD = FUNCTION NUMVAL(WS-BUS-DATE(6:2)) * 100
                             + FUNCTION NUMVAL(WS-BUS-DATE(9:2))
           IF SC-ACCOUNT NOT = SPACES
               PERFORM 4100-READ-FROM
           END-IF
           IF SC-J-TO NOT = SPACES
               PERFORM 4200-READ-TO
           END-IF
           EXEC SQL ROLLBACK END-EXEC.

       4100-READ-FROM.
           EXEC SQL
               SELECT LEFT(COALESCE(A.CLIENT_ID, ' '), 10),
                      LEFT(COALESCE(A.ACCT_TYPE, ' '), 2),
                      LEFT(COALESCE(A.STATUS, ' '), 10),
                      COALESCE(A.CLIENT_AGE, 0),
                      LEFT(COALESCE(C.NAME, ' '), 30)
                 INTO :WS-F-CLIENT, :WS-F-TYPE, :WS-F-STATUS,
                      :WS-F-AGE, :WS-F-NAME
                 FROM WCL_CLI.CLI_ACCOUNT A
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = A.CLIENT_ID
                WHERE A.ACCOUNT_NO = :SC-ACCOUNT
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-F-FOUND
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
               END-IF
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT CAST(B.BUS_DATE AS CHAR(10)),
                      COALESCE(B.CASH_BAL, 0),
                      COALESCE(B.SWEEP_BAL, 0),
                      COALESCE(B.PENDING_DEBIT, 0)
                 INTO :WS-F-DATE, :WS-F-CASH, :WS-F-SWEEP, :WS-F-PEND
                 FROM WCL_CSH.CSH_BALANCE B
                WHERE B.ACCOUNT_NO = :SC-ACCOUNT
                ORDER BY B.BUS_DATE DESC
                LIMIT 1
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-F-BAL
      *> RULE CSH-BR-001 AVAILABLE = CASH CREDIT + SWEEP - PENDING DR
               COMPUTE WS-AVAIL = WS-F-SWEEP - WS-F-PEND
               IF WS-F-CASH > 0
                   ADD WS-F-CASH TO WS-AVAIL
               END-IF
               IF WS-AVAIL < 0
                   MOVE 0 TO WS-AVAIL
               END-IF
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
               END-IF
           END-IF
           MOVE SPACES TO WS-RST
           EXEC SQL
               SELECT COALESCE(MIN(CODE), ' ')
                 INTO :WS-RST
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE ACCOUNT_NO = :SC-ACCOUNT
                  AND CODE IN ('RST-CIP', 'RST-OFAC', 'RST-LEGL')
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= CAST(:WS-BUS-DATE AS DATE))
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE SPACES TO WS-RST
           END-IF.

       4200-READ-TO.
           MOVE 0 TO WS-CNT
           EXEC SQL
               SELECT COUNT(*) INTO :WS-CNT
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE ACCOUNT_NO = :SC-J-TO
           END-EXEC
           IF SQLCODE NOT = 0 OR WS-CNT = 0
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT LEFT(COALESCE(A.CLIENT_ID, ' '), 10),
                      LEFT(COALESCE(A.ACCT_TYPE, ' '), 2),
                      LEFT(COALESCE(A.STATUS, ' '), 10),
                      COALESCE(A.CLIENT_AGE, 0),
                      LEFT(COALESCE(C.NAME, ' '), 30)
                 INTO :WS-T-CLIENT, :WS-T-TYPE, :WS-T-STATUS,
                      :WS-T-AGE, :WS-T-NAME
                 FROM WCL_CLI.CLI_ACCOUNT A
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = A.CLIENT_ID
                WHERE A.ACCOUNT_NO = :SC-J-TO
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-T-FOUND
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
               END-IF
           END-IF.

      *----------------------------------------------------------------*
      * POSTING                                                        *
      *----------------------------------------------------------------*
       6000-POST.
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
      *> LOCK THE FROM ACCOUNT ROW (SERIALISES JOURNALS ON IT), THEN
      *> RE-READ AND RE-CHECK AVAILABLE
           EXEC SQL
               UPDATE WCL_CLI.CLI_ACCOUNT
                  SET UPD_SEQ = UPD_SEQ
                WHERE ACCOUNT_NO = :SC-ACCOUNT
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
      *> LOCK THE FROM BALANCE ROW AND RE-CHECK AVAILABLE
           EXEC SQL
               SELECT CAST(B.BUS_DATE AS CHAR(10)),
                      COALESCE(B.CASH_BAL, 0),
                      COALESCE(B.SWEEP_BAL, 0),
                      COALESCE(B.PENDING_DEBIT, 0)
                 INTO :WS-F-DATE, :WS-F-CASH, :WS-F-SWEEP, :WS-F-PEND
                 FROM WCL_CSH.CSH_BALANCE B
                WHERE B.ACCOUNT_NO = :SC-ACCOUNT
                ORDER BY B.BUS_DATE DESC
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'FROM ACCOUNT BALANCE COULD NOT BE LOCKED'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-AVAIL = WS-F-SWEEP - WS-F-PEND
           IF WS-F-CASH > 0
               ADD WS-F-CASH TO WS-AVAIL
           END-IF
           IF SC-J-AMOUNT > WS-AVAIL
               EXEC SQL ROLLBACK END-EXEC
               MOVE 'CSH-BR-030 AVAILABLE CASH CHANGED - NOT POSTED'
                 TO SC-MSG
               EXIT PARAGRAPH
           END-IF
      *> DEBIT LEG: CASH FIRST, THEN SWEEP REDEMPTION
           MOVE 0 TO WS-REDEEM
           IF WS-F-CASH < SC-J-AMOUNT
               IF WS-F-CASH > 0
                   COMPUTE WS-REDEEM = SC-J-AMOUNT - WS-F-CASH
               ELSE
                   MOVE SC-J-AMOUNT TO WS-REDEEM
               END-IF
           END-IF
           SUBTRACT WS-REDEEM FROM WS-F-SWEEP
           COMPUTE WS-F-CASH = WS-F-CASH - SC-J-AMOUNT + WS-REDEEM
           EXEC SQL
               UPDATE WCL_CSH.CSH_BALANCE
                  SET CASH_BAL = :WS-F-CASH,
                      SWEEP_BAL = :WS-F-SWEEP,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE ACCOUNT_NO = :SC-ACCOUNT
                  AND BUS_DATE = CAST(:WS-F-DATE AS DATE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
      *> CREDIT LEG: CASH BUCKET OF THE RECEIVING ACCOUNT
           MOVE 'N' TO WS-T-BAL
           EXEC SQL
               SELECT CAST(B.BUS_DATE AS CHAR(10)),
                      COALESCE(B.CASH_BAL, 0)
                 INTO :WS-T-DATE, :WS-T-CASH
                 FROM WCL_CSH.CSH_BALANCE B
                WHERE B.ACCOUNT_NO = :SC-J-TO
                ORDER BY B.BUS_DATE DESC
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-T-BAL
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
                   MOVE WS-DB-ERR TO SC-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF WS-T-BAL = 'Y'
               ADD SC-J-AMOUNT TO WS-T-CASH
               EXEC SQL
                   UPDATE WCL_CSH.CSH_BALANCE
                      SET CASH_BAL = :WS-T-CASH,
                          UPD_TS = CURRENT_TIMESTAMP,
                          UPD_SEQ = UPD_SEQ + 1
                    WHERE ACCOUNT_NO = :SC-J-TO
                      AND BUS_DATE = CAST(:WS-T-DATE AS DATE)
               END-EXEC
           ELSE
               MOVE SC-J-AMOUNT TO WS-T-CASH
               EXEC SQL
                   INSERT INTO WCL_CSH.CSH_BALANCE
                       (ACCOUNT_NO, BUS_DATE, CASH_BAL, MARGIN_BAL,
                        SHORT_BAL, SWEEP_BAL, PENDING_CREDIT,
                        PENDING_DEBIT, UPD_TS, UPD_SEQ)
                   VALUES (:SC-J-TO, CAST(:WS-BUS-DATE AS DATE),
                        :WS-T-CASH, 0, 0, 0, 0, 0,
                        CURRENT_TIMESTAMP, 1)
               END-EXEC
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO WS-REQ-ID
           STRING WS-NOW(3:12) WS-TASKN(5:3) DELIMITED BY SIZE
             INTO WS-REQ-ID
           MOVE SPACES TO WS-REF
           STRING 'JNL ' WS-REQ-ID ' ' SC-J-CODE ' ' SC-J-TAX-YEAR
                  DELIMITED BY SIZE INTO WS-REF
           MOVE SPACES TO WS-MV-DR WS-MV-CR
           STRING 'JD' WS-REQ-ID DELIMITED BY SIZE INTO WS-MV-DR
           STRING 'JC' WS-REQ-ID DELIMITED BY SIZE INTO WS-MV-CR
           COMPUTE WS-AMT-NEG = 0 - SC-J-AMOUNT
           EXEC SQL
               INSERT INTO WCL_CSH.CSH_MOVEMENT
                   (MOVE_ID, ACCOUNT_NO, TYPE, AMOUNT, VALUE_DATE,
                    SOURCE_APP, SOURCE_REF, STATUS, UPD_TS, UPD_SEQ)
               VALUES (:WS-MV-DR, :SC-ACCOUNT, 'JNLD', :WS-AMT-NEG,
                    CAST(:WS-BUS-DATE AS DATE), 'CSHO0700',
                    TRIM(:WS-REF), 'PO', CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               INSERT INTO WCL_CSH.CSH_MOVEMENT
                   (MOVE_ID, ACCOUNT_NO, TYPE, AMOUNT, VALUE_DATE,
                    SOURCE_APP, SOURCE_REF, STATUS, UPD_TS, UPD_SEQ)
               VALUES (:WS-MV-CR, :SC-J-TO, 'JNLC', :SC-J-AMOUNT,
                    CAST(:WS-BUS-DATE AS DATE), 'CSHO0700',
                    TRIM(:WS-REF), 'PO', CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL COMMIT END-EXEC
           MOVE 'D' TO SC-STATE
           MOVE SC-J-AMOUNT TO WS-ED
           STRING 'POSTED ' WS-APPROVAL ' ' FUNCTION TRIM(WS-ED)
                  ' ' SC-ACCOUNT DELIMITED BY SIZE
                  ' -> ' SC-J-TO DELIMITED BY SIZE
                  INTO WS-RESULT
           STRING WS-MV-DR DELIMITED BY SPACE ' / ' WS-MV-CR
                  DELIMITED BY SIZE INTO WS-MOVES
           MOVE 'JOURNAL POSTED' TO SC-MSG.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CSHM07AO
           MOVE WS-USERID TO USERIDO
           MOVE SC-ACCOUNT TO FACCTO
           MOVE SC-J-TO TO TACCTO
           IF WS-F-FOUND = 'Y'
               STRING WS-F-CLIENT ' ' WS-F-TYPE ' '
                      FUNCTION TRIM(WS-F-STATUS) ' '
                      FUNCTION TRIM(WS-F-NAME)
                      DELIMITED BY SIZE INTO FINFOO
               IF WS-F-BAL = 'Y'
                   MOVE WS-AVAIL TO WS-ED
                   MOVE WS-ED TO FAVAILO
               END-IF
               IF WS-RST NOT = SPACES
                   STRING 'RESTRICTED ' WS-RST DELIMITED BY SIZE
                     INTO FRESTRO
               END-IF
           END-IF
           IF WS-T-FOUND = 'Y'
               STRING WS-T-CLIENT ' ' WS-T-TYPE ' '
                      FUNCTION TRIM(WS-T-STATUS) ' '
                      FUNCTION TRIM(WS-T-NAME)
                      DELIMITED BY SIZE INTO TINFOO
           END-IF
           IF SC-J-AMOUNT > 0
               MOVE SC-J-AMOUNT TO WS-ED
               MOVE WS-ED TO AMOUNTO
           END-IF
           MOVE SC-J-CODE TO IRACDO
           MOVE SC-J-TAX-YEAR TO TAXYRO
           MOVE SC-J-LOA TO LOAO
           MOVE SC-J-CHECKER TO CHECKERO
           IF WS-OWNER = SPACES
              AND WS-F-FOUND = 'Y' AND WS-T-FOUND = 'Y'
               IF WS-F-CLIENT = WS-T-CLIENT
                   MOVE 'SAME OWNER - AUTO-APPROVED' TO WS-OWNER
               ELSE
                   MOVE 'DIFFERENT OWNERS - LOA + MAKER-CHECKER'
                     TO WS-OWNER
               END-IF
           END-IF
           MOVE WS-OWNER TO OWNERO
           MOVE WS-RESULT TO RSLTO
           MOVE WS-MOVES TO MOVESO
           MOVE SPACES TO WS-RESULT WS-MOVES
           MOVE SC-MSG TO MSGO
           MOVE SPACES TO SC-MSG
           IF SC-STATE = 'D'
               MOVE 'POSTED - RETYPE A FIELD TO ENTER ANOTHER JOURNAL'
                 TO MSG2O
           END-IF
           MOVE 'ENTER=CHECK PF5=POST PF4=BALANCE PF2=ACTIVITY PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CSHM07A') MAPSET('CSHM0700') ERASE
           END-EXEC.

      *----------------------------------------------------------------*
      * SQL                                                            *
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
