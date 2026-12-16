      *================================================================*
      * CSHO0400 - CASH ACTIVITY BROWSE CS04 (MAP CSHM04A)             *
      * REACHED FROM THE CASH MENU (OPTION 2), BALANCE INQUIRY (PF4)   *
      * OR TYPED CS04.                                                 *
      * LISTS THE ACCOUNT'S CASH MOVEMENTS (CSH_MOVEMENT) NEWEST       *
      * VALUE DATE FIRST, 10 PER PAGE: VALUE DATE, TYPE, AMOUNT,       *
      * SOURCE APPLICATION, SOURCE REFERENCE, STATUS, MOVEMENT ID.     *
      * FILTERS (KEPT IN CSHCOMM): TYPE (EXACT), FROM / TO VALUE DATE   *
      * YYYYMMDD. A FILTER TYPED BLANK IS CLEARED WITH PF4 (ALL).      *
      * TOTALS OVER THE FILTER: MOVEMENTS, CREDITS, DEBITS, NET.       *
      * PF7/PF8 PAGE, PF4 CLEAR FILTERS, PF2 BALANCE INQUIRY           *
      * (CSHO0300), PF3 RETURN TO THE CALLER (RETURN STACK).           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHO0400.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC4-MOV-DECL EXTERNAL     PIC X(1).
       COPY CSHCOMM.
       COPY CSHM0400.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-C-NAME                    PIC X(40).
       01  WS-IN-ACCT                   PIC X(10).
       01  WS-IN-TYPE                   PIC X(6).
       01  WS-IN-FROM                   PIC X(8).
       01  WS-IN-TO                     PIC X(8).
       01  WS-FROM-D                    PIC X(10).
       01  WS-TO-D                      PIC X(10).
       01  WS-TARGET                    PIC X(8).
       01  WS-M-N                       PIC 9(2) VALUE 0.
       01  WS-M-EOF                     PIC X(1) VALUE 'N'.
       01  WS-M-MORE                    PIC X(1) VALUE 'N'.
       01  WS-SEEN                      PIC S9(9) VALUE 0.
       01  WS-SKIP                      PIC S9(9) VALUE 0.
       01  WS-M-TAB.
           05  WS-M-ROW OCCURS 10.
               10  MT-DATE              PIC X(10).
               10  MT-TYPE              PIC X(6).
               10  MT-AMOUNT            PIC S9(13)V99.
               10  MT-APP               PIC X(4).
               10  MT-REF               PIC X(16).
               10  MT-STATUS            PIC X(8).
               10  MT-ID                PIC X(12).
       01  WS-G-DATE                    PIC X(10).
       01  WS-G-TYPE                    PIC X(6).
       01  WS-G-AMOUNT                  PIC S9(13)V99.
       01  WS-G-APP                     PIC X(4).
       01  WS-G-REF                     PIC X(16).
       01  WS-G-STATUS                  PIC X(8).
       01  WS-G-ID                      PIC X(12).
       01  WS-T-N                       PIC S9(9) VALUE 0.
       01  WS-T-CR                      PIC S9(13)V99 VALUE 0.
       01  WS-T-DR                      PIC S9(13)V99 VALUE 0.
       01  WS-I                         PIC 9(2).
       01  WS-ED-AMT                    PIC ---,---,---,--9.99.
       01  WS-ED-CR                     PIC ---,---,---,--9.99.
       01  WS-ED-DR                     PIC ---,---,---,--9.99.
       01  WS-ED-NET                    PIC ---,---,---,--9.99.
       01  WS-ED-N                      PIC ZZZ,ZZ9.
       01  WS-ED-P                      PIC ZZ9.
       01  WS-LINE.
           05  AL-DATE                  PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  AL-TYPE                  PIC X(6).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  AL-AMOUNT                PIC ---,---,---,--9.99.
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  AL-APP                   PIC X(4).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  AL-REF                   PIC X(12).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  AL-STATUS                PIC X(8).
           05  FILLER                   PIC X(1) VALUE SPACES.
           05  AL-ID                    PIC X(11).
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
           IF SC-FROM-PGM NOT = 'CSHO0400'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CSHO0400' TO SC-FROM-PGM
           EXEC CICS RETURN TRANSID('CS04')
                COMMAREA(CSH-COMMAREA) LENGTH(LENGTH OF CSH-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO SC-STATE SC-ACT-TYPE SC-ACT-FROM SC-ACT-TO
           MOVE 1 TO SC-PAGE
           IF SC-ACCOUNT = SPACES
               MOVE 'TYPE AN ACCOUNT NUMBER' TO SC-MSG
           ELSE
               PERFORM 4000-READ-ACTIVITY
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE SPACES TO SC-STATE
               MOVE 'CSHO0400' TO SC-FROM-PGM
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
               MOVE SPACES TO SC-ACT-TYPE SC-ACT-FROM SC-ACT-TO
               MOVE 1 TO SC-PAGE
               PERFORM 4000-READ-ACTIVITY
               IF SC-MSG = SPACES
                   MOVE 'FILTERS CLEARED' TO SC-MSG
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF7
               PERFORM 4000-READ-ACTIVITY
               IF SC-PAGE > 1
                   SUBTRACT 1 FROM SC-PAGE
                   PERFORM 4000-READ-ACTIVITY
               ELSE
                   MOVE 'FIRST PAGE' TO SC-MSG
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF8
               PERFORM 4000-READ-ACTIVITY
               IF WS-M-MORE = 'Y'
                   ADD 1 TO SC-PAGE
                   PERFORM 4000-READ-ACTIVITY
               ELSE
                   MOVE 'LAST PAGE' TO SC-MSG
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF2
               MOVE 'CSHO0300' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - PF2 PF3 PF4 PF7 PF8' TO SC-MSG
               PERFORM 4000-READ-ACTIVITY
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           MOVE SPACES TO WS-IN-ACCT WS-IN-TYPE WS-IN-FROM WS-IN-TO
           EXEC CICS RECEIVE MAP('CSHM04A') MAPSET('CSHM0400')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP = 0
               IF ACCTL > 0
                   MOVE FUNCTION UPPER-CASE(ACCTI) TO WS-IN-ACCT
               END-IF
               IF TYPEL > 0
                   MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(TYPEI))
                     TO WS-IN-TYPE
                   MOVE WS-IN-TYPE TO SC-ACT-TYPE
               END-IF
               IF FROMDTL > 0
                   MOVE FUNCTION TRIM(FROMDTI) TO WS-IN-FROM
               END-IF
               IF TODTL > 0
                   MOVE FUNCTION TRIM(TODTI) TO WS-IN-TO
               END-IF
           END-IF
           IF WS-IN-FROM NOT = SPACES
              AND (WS-IN-FROM NOT NUMERIC
                   OR WS-IN-FROM(1:4) < '1900')
               MOVE 'FROM DATE MUST BE YYYYMMDD' TO SC-MSG
           END-IF
           IF WS-IN-TO NOT = SPACES
              AND (WS-IN-TO NOT NUMERIC OR WS-IN-TO(1:4) < '1900')
               MOVE 'TO DATE MUST BE YYYYMMDD' TO SC-MSG
           END-IF
           IF SC-MSG NOT = SPACES
               PERFORM 4000-READ-ACTIVITY
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           IF FROMDTL > 0 AND WS-RESP = 0
               MOVE WS-IN-FROM TO SC-ACT-FROM
           END-IF
           IF TODTL > 0 AND WS-RESP = 0
               MOVE WS-IN-TO TO SC-ACT-TO
           END-IF
           IF SC-ACT-FROM NOT = SPACES AND SC-ACT-TO NOT = SPACES
              AND SC-ACT-FROM > SC-ACT-TO
               MOVE 'FROM DATE IS AFTER TO DATE' TO SC-MSG
           END-IF
           IF WS-IN-ACCT NOT = SPACES
               MOVE WS-IN-ACCT TO SC-ACCOUNT
           END-IF
           IF TYPEL > 0 OR FROMDTL > 0 OR TODTL > 0
              OR WS-IN-ACCT NOT = SPACES
               MOVE 1 TO SC-PAGE
           END-IF
           PERFORM 4000-READ-ACTIVITY
           PERFORM 5000-SEND.

       2700-GOTO.
           PERFORM 4000-READ-ACTIVITY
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
               MOVE 'CSHO0400' TO SC-STACK(SC-STACK-N)
           END-IF
           MOVE 'CSHO0400' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * READ ACTIVITY                                                  *
      *----------------------------------------------------------------*
       4000-READ-ACTIVITY.
           MOVE 'N' TO WS-FOUND WS-M-MORE
           MOVE 0 TO WS-M-N WS-T-N WS-T-CR WS-T-DR
           IF SC-PAGE < 1
               MOVE 1 TO SC-PAGE
           END-IF
           IF SC-ACCOUNT = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-C-NAME
           EXEC SQL
               SELECT COALESCE(C.NAME, ' ')
                 INTO :WS-C-NAME
                 FROM WCL_CLI.CLI_ACCOUNT A
                 LEFT JOIN WCL_CLI.CLI_CLIENT C
                   ON C.CLIENT_ID = A.CLIENT_ID
                WHERE A.ACCOUNT_NO = :SC-ACCOUNT
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               STRING 'ACCOUNT ' SC-ACCOUNT ' NOT FOUND'
                      DELIMITED BY SIZE INTO SC-MSG
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-EVALUATE
           MOVE 'Y' TO WS-FOUND
           MOVE '0001-01-01' TO WS-FROM-D
           MOVE '9999-12-31' TO WS-TO-D
           IF SC-ACT-FROM NOT = SPACES
               STRING SC-ACT-FROM(1:4) '-' SC-ACT-FROM(5:2) '-'
                      SC-ACT-FROM(7:2) DELIMITED BY SIZE
                      INTO WS-FROM-D
           END-IF
           IF SC-ACT-TO NOT = SPACES
               STRING SC-ACT-TO(1:4) '-' SC-ACT-TO(5:2) '-'
                      SC-ACT-TO(7:2) DELIMITED BY SIZE
                      INTO WS-TO-D
           END-IF
           PERFORM 8300-DECLARE-MOV
           EXEC SQL OPEN CMOV4 END-EXEC
           MOVE 'N' TO WS-M-EOF
           MOVE 0 TO WS-SEEN
           COMPUTE WS-SKIP = (SC-PAGE - 1) * 10
           PERFORM UNTIL WS-M-EOF = 'Y' OR WS-SQL-OK = 'N'
               PERFORM 8400-FETCH-MOV
           END-PERFORM
           EXEC SQL CLOSE CMOV4 END-EXEC
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-T-N = 0 AND SC-MSG = SPACES
               MOVE 'NO CASH ACTIVITY FOR THIS SELECTION' TO SC-MSG
           END-IF
           IF WS-M-N = 0 AND WS-T-N > 0 AND SC-PAGE > 1
               MOVE 1 TO SC-PAGE
               PERFORM 4000-READ-ACTIVITY
           END-IF.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CSHM04AO
           MOVE WS-USERID TO USERIDO
           MOVE SC-ACCOUNT TO ACCTO
           MOVE SC-ACT-TYPE TO TYPEO
           MOVE SC-ACT-FROM TO FROMDTO
           MOVE SC-ACT-TO TO TODTO
           MOVE '  VALUE DATE TYPE         AMOUNT APP SOURCE REF   '
             TO AHDRO
           MOVE 'STATUS   MOVEMENT ID' TO AHDRO(56:20)
           IF WS-FOUND = 'Y'
               MOVE WS-C-NAME TO CNAMEO
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-M-N
                   MOVE SPACES TO WS-LINE
                   MOVE MT-DATE(WS-I)   TO AL-DATE
                   MOVE MT-TYPE(WS-I)   TO AL-TYPE
                   MOVE MT-AMOUNT(WS-I) TO AL-AMOUNT
                   MOVE MT-APP(WS-I)    TO AL-APP
                   MOVE MT-REF(WS-I)    TO AL-REF
                   MOVE MT-STATUS(WS-I) TO AL-STATUS
                   MOVE MT-ID(WS-I)     TO AL-ID
                   PERFORM 5300-PUT-LINE
               END-PERFORM
               MOVE SC-PAGE TO WS-ED-P
               MOVE WS-T-N TO WS-ED-N
               MOVE SPACES TO PAGEO
               STRING 'PAGE ' WS-ED-P '   ' WS-ED-N ' MOVEMENT(S)'
                      DELIMITED BY SIZE INTO PAGEO
               IF WS-M-MORE = 'Y'
                   MOVE 'MORE' TO PAGEO(40:4)
               END-IF
               MOVE WS-T-CR TO WS-ED-CR
               MOVE WS-T-DR TO WS-ED-DR
               COMPUTE WS-ED-NET = WS-T-CR + WS-T-DR
               MOVE SPACES TO TOTSO
               STRING 'CREDITS ' FUNCTION TRIM(WS-ED-CR)
                      '   DEBITS ' FUNCTION TRIM(WS-ED-DR)
                      '   NET ' FUNCTION TRIM(WS-ED-NET)
                      DELIMITED BY SIZE INTO TOTSO
           END-IF
           MOVE SC-MSG TO MSGO
           MOVE SPACES TO SC-MSG
           MOVE 'ENTER=FILTER PF4=ALL PF7/PF8=PAGE PF2=BALANCE PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CSHM04A') MAPSET('CSHM0400') ERASE
           END-EXEC.

       5300-PUT-LINE.
           EVALUATE WS-I
             WHEN 1  MOVE WS-LINE TO ALIN01O
             WHEN 2  MOVE WS-LINE TO ALIN02O
             WHEN 3  MOVE WS-LINE TO ALIN03O
             WHEN 4  MOVE WS-LINE TO ALIN04O
             WHEN 5  MOVE WS-LINE TO ALIN05O
             WHEN 6  MOVE WS-LINE TO ALIN06O
             WHEN 7  MOVE WS-LINE TO ALIN07O
             WHEN 8  MOVE WS-LINE TO ALIN08O
             WHEN 9  MOVE WS-LINE TO ALIN09O
             WHEN 10 MOVE WS-LINE TO ALIN10O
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

       8300-DECLARE-MOV.
           IF WS-XC4-MOV-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CSHO0400-CMOV4
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CSHO0400-CMOV4
           END-IF
           EXEC SQL
               DECLARE CMOV4 CURSOR FOR
               SELECT COALESCE(CAST(VALUE_DATE AS CHAR(10)), ' '),
                      LEFT(COALESCE(TYPE, ' '), 6),
                      COALESCE(AMOUNT, 0),
                      LEFT(COALESCE(SOURCE_APP, ' '), 4),
                      LEFT(COALESCE(SOURCE_REF, ' '), 16),
                      LEFT(COALESCE(STATUS, ' '), 8),
                      LEFT(COALESCE(MOVE_ID, ' '), 12)
                 FROM WCL_CSH.CSH_MOVEMENT
                WHERE ACCOUNT_NO = :SC-ACCOUNT
                  AND (TRIM(:SC-ACT-TYPE) = ''
                       OR TRIM(TYPE) = TRIM(:SC-ACT-TYPE))
                  AND VALUE_DATE >= CAST(:WS-FROM-D AS DATE)
                  AND VALUE_DATE <= CAST(:WS-TO-D AS DATE)
                ORDER BY VALUE_DATE DESC, MOVE_ID DESC
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC4-MOV-DECL
           END-IF.

       8400-FETCH-MOV.
           EXEC SQL
               FETCH CMOV4 INTO :WS-G-DATE, :WS-G-TYPE, :WS-G-AMOUNT,
                    :WS-G-APP, :WS-G-REF, :WS-G-STATUS, :WS-G-ID
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-M-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-M-EOF
             WHEN OTHER
               ADD 1 TO WS-T-N
               IF WS-G-AMOUNT >= 0
                   ADD WS-G-AMOUNT TO WS-T-CR
               ELSE
                   ADD WS-G-AMOUNT TO WS-T-DR
               END-IF
               ADD 1 TO WS-SEEN
               IF WS-SEEN > WS-SKIP
                   IF WS-M-N < 10
                       ADD 1 TO WS-M-N
                       MOVE WS-G-DATE   TO MT-DATE(WS-M-N)
                       MOVE WS-G-TYPE   TO MT-TYPE(WS-M-N)
                       MOVE WS-G-AMOUNT TO MT-AMOUNT(WS-M-N)
                       MOVE WS-G-APP    TO MT-APP(WS-M-N)
                       MOVE WS-G-REF    TO MT-REF(WS-M-N)
                       MOVE WS-G-STATUS TO MT-STATUS(WS-M-N)
                       MOVE WS-G-ID     TO MT-ID(WS-M-N)
                   ELSE
                       MOVE 'Y' TO WS-M-MORE
                   END-IF
               END-IF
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
