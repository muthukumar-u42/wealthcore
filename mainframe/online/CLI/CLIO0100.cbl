      *================================================================*
      * CLIO0100 - CLIENT SEARCH CL01 (MAP CLIM01A)                    *
      * ENTRY POINT OF THE CLI SCREENS (TYPED CL01).                   *
      * SEARCH BY CLIENT ID (EXACT) AND/OR NAME (STARTS WITH, CASE     *
      * INSENSITIVE); BOTH BLANK LISTS ALL CLIENTS. RESULTS BY CLIENT  *
      * ID, 8 PER PAGE; PF7 / PF8 PAGE (KEYSET ON CLIENT ID, PAGE KEYS *
      * IN TS QUEUE CL01 + TERMINAL).                                  *
      * S ON A ROW -> CLIENT SUMMARY (CLIO0200), A -> ACCOUNT LIST     *
      * (CLIO0300), BOTH WITH CC-CLIENT SET.                           *
      * PF3 ENDS THE CLI SESSION.                                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIO0100.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC1-SRCH-DECL EXTERNAL    PIC X(1).
       COPY CLICOMM.
       COPY CLIM0100.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-L-N                       PIC 9(2) VALUE 0.
       01  WS-L-MORE                    PIC X(1) VALUE 'N'.
       01  WS-L-EOF                     PIC X(1) VALUE 'N'.
       01  WS-L-ID OCCURS 8             PIC X(10).
       01  WS-L-TAB.
           05  WS-L-ROW OCCURS 8.
               10  LT-CLIENT            PIC X(10).
               10  LT-NAME              PIC X(30).
               10  LT-TYPE              PIC X(4).
               10  LT-STATUS            PIC X(8).
               10  LT-CIP               PIC X(4).
               10  LT-RISK              PIC X(4).
               10  LT-ACCTS             PIC 9(3).
       01  WS-F-CLIENT                  PIC X(10).
       01  WS-F-NAME                    PIC X(30).
       01  WS-F-TYPE                    PIC X(4).
       01  WS-F-STATUS                  PIC X(8).
       01  WS-F-CIP                     PIC X(4).
       01  WS-F-RISK                    PIC X(4).
       01  WS-F-ACCTS                   PIC S9(9).
       01  WS-AFTER                     PIC X(10).
       01  WS-QNAME                     PIC X(8).
       01  WS-KEY                       PIC X(10).
       01  WS-ITEM                      PIC S9(4) COMP.
       01  WS-PAGE-ED                   PIC Z9.
       01  WS-PAGE-TXT                  PIC X(60).
       01  WS-SEL                       PIC X(1).
       01  WS-SEL-N                     PIC 9(2).
       01  WS-SEL-CNT                   PIC 9(2).
       01  WS-SEL-ACT                   PIC X(1).
       01  WS-I                         PIC 9(2).
       01  WS-NXT                       PIC 9(2).
       01  WS-NEW-SEARCH                PIC X(1) VALUE 'N'.
       01  WS-TARGET                    PIC X(8).
       01  WS-LINE.
           05  LN-CLIENT                PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-NAME                  PIC X(30).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-TYPE                  PIC X(4).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-STATUS                PIC X(8).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-CIP                   PIC X(4).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-RISK                  PIC X(4).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  LN-ACCTS                 PIC ZZ9.
       01  WS-END-MSG                   PIC X(40)
           VALUE 'CLI SESSION ENDED'.
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           MOVE SPACES TO WS-QNAME
           STRING 'CL01' EIBTRMID DELIMITED BY SIZE INTO WS-QNAME
           IF EIBCALEN = 0
               INITIALIZE CLI-COMMAREA
               SET CC-VALID TO TRUE
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO CLI-COMMAREA
               IF NOT CC-VALID
                   EXEC CICS ABEND ABCODE('CCA1') END-EXEC
               END-IF
           END-IF
           IF CC-FROM-PGM NOT = 'CLIO0100'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CLIO0100' TO CC-FROM-PGM
           EXEC CICS RETURN TRANSID('CL01')
                COMMAREA(CLI-COMMAREA) LENGTH(LENGTH OF CLI-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO CC-STATE
           EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP) END-EXEC
           IF CC-SRCH-ID = SPACES AND CC-SRCH-NAME = SPACES
               PERFORM 3000-LIST-FIRST
               IF WS-L-N > 0
                   MOVE 'ENTER A CLIENT ID OR A NAME START, OR SELECT'
                        TO CC-MSG
               END-IF
           ELSE
               PERFORM 3000-LIST-FIRST
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
             WHEN DFHCLEAR
               EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP)
               END-EXEC
               EXEC CICS SEND TEXT FROM(WS-END-MSG) ERASE END-EXEC
               EXEC CICS RETURN END-EXEC
             WHEN DFHENTER
               PERFORM 2100-ENTER
             WHEN DFHPF4
               MOVE SPACES TO CC-SRCH-ID CC-SRCH-NAME
               PERFORM 3000-LIST-FIRST
               MOVE 'SEARCH CLEARED - ALL CLIENTS' TO CC-MSG
               PERFORM 5000-SEND
             WHEN DFHPF8
               PERFORM 3200-LIST-NEXT
               PERFORM 5000-SEND
             WHEN DFHPF7
               PERFORM 3300-LIST-PREV
               PERFORM 5000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF3 PF4 PF7 PF8' TO CC-MSG
               PERFORM 3100-LIST-PAGE
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           EXEC CICS RECEIVE MAP('CLIM01A') MAPSET('CLIM0100')
                RESP(WS-RESP) END-EXEC
           MOVE 'N' TO WS-NEW-SEARCH
           IF WS-RESP = 0
               IF SRCHIDL > 0
                   MOVE FUNCTION UPPER-CASE(SRCHIDI) TO CC-SRCH-ID
                   MOVE 'Y' TO WS-NEW-SEARCH
               END-IF
               IF SRCHNML > 0
                   MOVE FUNCTION UPPER-CASE(SRCHNMI) TO CC-SRCH-NAME
                   MOVE 'Y' TO WS-NEW-SEARCH
               END-IF
           END-IF
           PERFORM 2200-LIST-SELECT
           PERFORM 5000-SEND.

       2200-LIST-SELECT.
           PERFORM 3100-LIST-PAGE
           MOVE 0 TO WS-SEL-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 8
               MOVE SPACES TO WS-SEL
               EVALUATE WS-I
                 WHEN 1 IF SEL01L > 0 MOVE SEL01I TO WS-SEL END-IF
                 WHEN 2 IF SEL02L > 0 MOVE SEL02I TO WS-SEL END-IF
                 WHEN 3 IF SEL03L > 0 MOVE SEL03I TO WS-SEL END-IF
                 WHEN 4 IF SEL04L > 0 MOVE SEL04I TO WS-SEL END-IF
                 WHEN 5 IF SEL05L > 0 MOVE SEL05I TO WS-SEL END-IF
                 WHEN 6 IF SEL06L > 0 MOVE SEL06I TO WS-SEL END-IF
                 WHEN 7 IF SEL07L > 0 MOVE SEL07I TO WS-SEL END-IF
                 WHEN 8 IF SEL08L > 0 MOVE SEL08I TO WS-SEL END-IF
               END-EVALUATE
               IF WS-SEL NOT = SPACES
                   MOVE FUNCTION UPPER-CASE(WS-SEL) TO WS-SEL
                   IF WS-SEL NOT = 'S' AND WS-SEL NOT = 'A'
                       MOVE 'ONLY S (SUMMARY) OR A (ACCOUNTS) IS VALID'
                            TO CC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   IF WS-I > WS-L-N
                       MOVE 'NO CLIENT ON THAT LINE' TO CC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   ADD 1 TO WS-SEL-CNT
                   MOVE WS-I TO WS-SEL-N
                   MOVE WS-SEL TO WS-SEL-ACT
               END-IF
           END-PERFORM
           EVALUATE TRUE
             WHEN CC-MSG NOT = SPACES
               CONTINUE
             WHEN WS-SEL-CNT > 1
               MOVE 'SELECT ONE CLIENT AT A TIME' TO CC-MSG
             WHEN WS-SEL-CNT = 1
               MOVE WS-L-ID(WS-SEL-N) TO CC-CLIENT
               MOVE SPACES TO CC-ACCOUNT CC-STATE
               IF CC-STACK-N < 6
                   ADD 1 TO CC-STACK-N
                   MOVE 'CLIO0100' TO CC-STACK(CC-STACK-N)
               END-IF
               MOVE 'CLIO0100' TO CC-FROM-PGM
               IF WS-SEL-ACT = 'A'
                   MOVE 'CLIO0300' TO WS-TARGET
               ELSE
                   MOVE 'CLIO0200' TO WS-TARGET
               END-IF
               EXEC CICS XCTL PROGRAM(WS-TARGET)
                    COMMAREA(CLI-COMMAREA)
                    LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC
             WHEN WS-NEW-SEARCH = 'Y'
               PERFORM 3000-LIST-FIRST
             WHEN OTHER
               CONTINUE
           END-EVALUATE.

      *----------------------------------------------------------------*
      * RESULT LIST (KEYSET PAGES OF 8)                                *
      *----------------------------------------------------------------*
       3000-LIST-FIRST.
           EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP) END-EXEC
           MOVE SPACES TO WS-KEY
           EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                RESP(WS-RESP) END-EXEC
           MOVE 1 TO CC-PAGE CC-TSQ-ITEMS
           PERFORM 3100-LIST-PAGE
           IF WS-L-N = 0 AND CC-MSG = SPACES
               MOVE 'NO CLIENT MATCHES THE SEARCH' TO CC-MSG
           END-IF.

       3100-LIST-PAGE.
           MOVE SPACES TO WS-AFTER
           IF CC-PAGE > 1
               MOVE CC-PAGE TO WS-ITEM
               EXEC CICS READQ TS QUEUE(WS-QNAME) INTO(WS-KEY)
                    ITEM(WS-ITEM) RESP(WS-RESP) END-EXEC
               IF WS-RESP = 0
                   MOVE WS-KEY TO WS-AFTER
               END-IF
           END-IF
           PERFORM 8000-CONNECT
           MOVE 0 TO WS-L-N
           MOVE 'N' TO WS-L-EOF WS-L-MORE
           IF WS-SQL-OK = 'Y'
               PERFORM 8100-DECLARE-LIST
               EXEC SQL OPEN CCLI END-EXEC
               PERFORM UNTIL WS-L-EOF = 'Y' OR WS-SQL-OK = 'N'
                   PERFORM 8200-FETCH-LIST
               END-PERFORM
               EXEC SQL CLOSE CCLI END-EXEC
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
           END-IF.

       3200-LIST-NEXT.
           PERFORM 3100-LIST-PAGE
           IF WS-L-MORE = 'N'
               MOVE 'NO MORE CLIENTS' TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO CC-PAGE
           MOVE WS-L-ID(WS-L-N) TO WS-KEY
           IF CC-PAGE > CC-TSQ-ITEMS
               EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                    RESP(WS-RESP) END-EXEC
               MOVE CC-PAGE TO CC-TSQ-ITEMS
           ELSE
               MOVE CC-PAGE TO WS-ITEM
               EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                    ITEM(WS-ITEM) REWRITE RESP(WS-RESP) END-EXEC
           END-IF
           PERFORM 3100-LIST-PAGE.

       3300-LIST-PREV.
           IF CC-PAGE <= 1
               MOVE 'ALREADY AT THE FIRST PAGE' TO CC-MSG
               PERFORM 3100-LIST-PAGE
               EXIT PARAGRAPH
           END-IF
           SUBTRACT 1 FROM CC-PAGE
           PERFORM 3100-LIST-PAGE.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CLIM01AO
           MOVE WS-USERID TO USERIDO
           MOVE CC-SRCH-ID TO SRCHIDO
           MOVE CC-SRCH-NAME TO SRCHNMO
           MOVE 'S CLIENT ID  NAME                          TYP '
             TO HDRO
           MOVE 'STATUS   CIP  RISK ACCTS' TO HDRO(49:24)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-L-N
               MOVE LT-CLIENT(WS-I) TO LN-CLIENT
               MOVE LT-NAME(WS-I)   TO LN-NAME
               MOVE LT-TYPE(WS-I)   TO LN-TYPE
               MOVE LT-STATUS(WS-I) TO LN-STATUS
               MOVE LT-CIP(WS-I)    TO LN-CIP
               MOVE LT-RISK(WS-I)   TO LN-RISK
               MOVE LT-ACCTS(WS-I)  TO LN-ACCTS
               MOVE WS-L-ID(WS-I)   TO LN-CLIENT
               PERFORM 5300-PUT-LINE
           END-PERFORM
           COMPUTE WS-NXT = WS-L-N + 1
           PERFORM VARYING WS-I FROM WS-NXT BY 1 UNTIL WS-I > 8
               PERFORM 5400-PROTECT-SEL
           END-PERFORM
           MOVE CC-PAGE TO WS-PAGE-ED
           MOVE SPACES TO WS-PAGE-TXT
           STRING 'PAGE ' WS-PAGE-ED '  ' WS-L-N ' CLIENT(S) ON PAGE'
                  DELIMITED BY SIZE INTO WS-PAGE-TXT
           IF WS-L-MORE = 'Y'
               MOVE '  MORE' TO WS-PAGE-TXT(35:6)
           END-IF
           MOVE WS-PAGE-TXT TO PAGEO
           MOVE CC-MSG TO MSGO
           MOVE SPACES TO CC-MSG
           MOVE 'S=SUMMARY A=ACCOUNTS ENTER=SEARCH PF4=ALL PF7/PF8=PAGE
      -         ' PF3=EXIT' TO KEYSO
           EXEC CICS SEND MAP('CLIM01A') MAPSET('CLIM0100') ERASE
           END-EXEC.

       5300-PUT-LINE.
           EVALUATE WS-I
             WHEN 1 MOVE WS-LINE TO LIN01O
             WHEN 2 MOVE WS-LINE TO LIN02O
             WHEN 3 MOVE WS-LINE TO LIN03O
             WHEN 4 MOVE WS-LINE TO LIN04O
             WHEN 5 MOVE WS-LINE TO LIN05O
             WHEN 6 MOVE WS-LINE TO LIN06O
             WHEN 7 MOVE WS-LINE TO LIN07O
             WHEN 8 MOVE WS-LINE TO LIN08O
           END-EVALUATE.

       5400-PROTECT-SEL.
           EVALUATE WS-I
             WHEN 1 MOVE DFHBMPRO TO SEL01A
             WHEN 2 MOVE DFHBMPRO TO SEL02A
             WHEN 3 MOVE DFHBMPRO TO SEL03A
             WHEN 4 MOVE DFHBMPRO TO SEL04A
             WHEN 5 MOVE DFHBMPRO TO SEL05A
             WHEN 6 MOVE DFHBMPRO TO SEL06A
             WHEN 7 MOVE DFHBMPRO TO SEL07A
             WHEN 8 MOVE DFHBMPRO TO SEL08A
           END-EVALUATE.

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

       8100-DECLARE-LIST.
      *>    CLEAR THE CURSOR-INIT FLAG ON THE FIRST CALL IN THE REGION
      *>    ONLY; A SECOND DECLARE FAILS WITH SQLCODE -110
           IF WS-XC1-SRCH-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0100-CCLI
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0100-CCLI
           END-IF
           EXEC SQL
               DECLARE CCLI CURSOR FOR
               SELECT C.CLIENT_ID, COALESCE(C.NAME, ' '),
                      COALESCE(C.TYPE, ' '), COALESCE(C.STATUS, ' '),
                      COALESCE(C.CIP_STATUS, ' '),
                      COALESCE(C.RISK_RATING, ' '),
                      (SELECT COUNT(*)
                         FROM WCL_CLI.CLI_ACCOUNT A
                        WHERE A.CLIENT_ID = C.CLIENT_ID)
                 FROM WCL_CLI.CLI_CLIENT C
                WHERE (TRIM(:CC-SRCH-ID) = ''
                       OR TRIM(C.CLIENT_ID) = TRIM(:CC-SRCH-ID))
                  AND (TRIM(:CC-SRCH-NAME) = ''
                       OR UPPER(C.NAME) LIKE
                          UPPER(TRIM(:CC-SRCH-NAME)) || '%')
                  AND (TRIM(:WS-AFTER) = ''
                       OR C.CLIENT_ID > :WS-AFTER)
                ORDER BY C.CLIENT_ID
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC1-SRCH-DECL
           END-IF.

       8200-FETCH-LIST.
           EXEC SQL
               FETCH CCLI INTO :WS-F-CLIENT, :WS-F-NAME, :WS-F-TYPE,
                    :WS-F-STATUS, :WS-F-CIP, :WS-F-RISK, :WS-F-ACCTS
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-L-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-L-EOF
             WHEN WS-L-N >= 8
               MOVE 'Y' TO WS-L-MORE WS-L-EOF
             WHEN OTHER
               ADD 1 TO WS-L-N
               MOVE WS-F-CLIENT TO LT-CLIENT(WS-L-N)
               MOVE WS-F-NAME   TO LT-NAME(WS-L-N)
               MOVE WS-F-TYPE   TO LT-TYPE(WS-L-N)
               MOVE WS-F-STATUS TO LT-STATUS(WS-L-N)
               MOVE WS-F-CIP    TO LT-CIP(WS-L-N)
               MOVE WS-F-RISK   TO LT-RISK(WS-L-N)
               MOVE WS-F-ACCTS  TO LT-ACCTS(WS-L-N)
               MOVE WS-F-CLIENT TO WS-L-ID(WS-L-N)
           END-EVALUATE.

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
