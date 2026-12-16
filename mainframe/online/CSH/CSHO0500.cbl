      *================================================================*
      * CSHO0500 - WIRE APPROVAL QUEUE CS05 (MAP CSHM05A)              *
      * REACHED FROM THE CASH MENU (OPTION 4), WIRE VERIFY (PF4) OR    *
      * TYPED CS05.                                                    *
      * LISTS WIRE REQUESTS (CSH_WIRE_REQ) AWAITING APPROVAL, OLDEST   *
      * FIRST, 10 PER PAGE: WIRE ID, ACCOUNT, AMOUNT, MAKER, STATUS,   *
      * CALL-BACK REQUIRED, CHECKERS REQUIRED, AML REVIEW, CREATED.    *
      * FILTERS: ACCOUNT (BLANK = ALL) AND STATUS PENDING / AWAIT2     *
      * (BLANK = BOTH).                                                *
      * ROW ACTION (ONE ROW PER TRANSMISSION):                         *
      *   S  WIRE STATUS CS06 (CSHO0600)                               *
      *   A  APPROVE WITH CSHSP005, CALL-BACK NOT CONFIRMED            *
      *   C  APPROVE WITH CSHSP005, CALL-BACK CONFIRMED                *
      * CSHSP005 ENFORCES CSH-BR-031: CHECKER <> MAKER (1030), SECOND  *
      * CHECKER <> FIRST (1030), CALL-BACK CONFIRMED WHEN REQUIRED     *
      * (1033), PENDING -> AWAIT2 WHEN 2 CHECKERS ARE NEEDED.          *
      * PF7/PF8 PAGE, PF3 RETURN TO THE CALLER (RETURN STACK).         *
      * RULES  : CSH-BR-031, GS-31                                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHO0500.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC50-WIRE-DECL EXTERNAL   PIC X(1).
       COPY CSHCOMM.
       COPY CSHM0500.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-IN-ACCT                   PIC X(10).
       01  WS-IN-STAT                   PIC X(8).
       01  WS-ACCT-TYPED                PIC X(1)  VALUE 'N'.
       01  WS-STAT-TYPED                PIC X(1)  VALUE 'N'.
       01  WS-TARGET                    PIC X(8).
       01  WS-EOF                       PIC X(1)  VALUE 'N'.
       01  WS-MORE                      PIC X(1)  VALUE 'N'.
       01  WS-SEEN                      PIC 9(5)  VALUE 0.
       01  WS-SKIP                      PIC 9(5)  VALUE 0.
       01  WS-N                         PIC 9(2)  VALUE 0.
       01  WS-IX                        PIC 9(2)  VALUE 0.
       01  WS-SEL-ROW                   PIC 9(2)  VALUE 0.
       01  WS-SEL-ACT                   PIC X(1)  VALUE SPACE.
       01  WS-SEL-N                     PIC 9(2)  VALUE 0.
       01  WS-CB-DONE                   PIC X(1)  VALUE 'N'.
       01  WS-PAGES                     PIC 9(4)  VALUE 0.
       01  WS-ED                        PIC ---,---,---,--9.99.
       01  WS-ED-A                      PIC ZZ,ZZZ,ZZZ,ZZ9.99.
       01  WS-G-CRF                     PIC X(11).
       01  WS-ED-N                      PIC Z,ZZ9.
       01  WS-ED-P                      PIC ZZ9.
       01  WS-LINE                      PIC X(75).
      *> TOTALS OVER THE FILTER
       01  WS-T-N                       PIC S9(9).
       01  WS-T-PEND                    PIC S9(9).
       01  WS-T-AW2                     PIC S9(9).
       01  WS-T-AMT                     PIC S9(13)V99.
       01  WS-T-CB                      PIC S9(9).
       01  WS-T-MINE                    PIC S9(9).
      *> FETCHED WIRE
       01  WS-G-ID                      PIC X(12).
       01  WS-G-ACCT                    PIC X(10).
       01  WS-G-AMT                     PIC S9(13)V99.
       01  WS-G-MAKER                   PIC X(8).
       01  WS-G-STATUS                  PIC X(8).
       01  WS-G-CB                      PIC X(1).
       01  WS-G-NCHK                    PIC X(1).
       01  WS-G-AML                     PIC X(1).
       01  WS-G-CREATED                 PIC X(16).
      *> PAGE TABLE
       01  WS-PAGE-TAB.
           05  WS-PT OCCURS 10.
               10  PT-ID                PIC X(12).
               10  PT-ACCT              PIC X(10).
               10  PT-AMT               PIC S9(13)V99.
               10  PT-MAKER             PIC X(8).
               10  PT-STATUS            PIC X(8).
               10  PT-CB                PIC X(1).
               10  PT-NCHK              PIC X(1).
               10  PT-AML               PIC X(1).
               10  PT-CREATED           PIC X(16).
      *> CSHSP005 PARAMETERS
       01  K-REQUEST-ID                 PIC X(36).
       01  K-WIRE-ID                    PIC X(20).
       01  K-CHECKER                    PIC X(8).
       01  K-CALLBACK-DONE              PIC X(1).
       01  K-STATUS                     PIC X(8).
       01  K-RESULT-CODE                PIC X(4).
       01  K-RESULT-MSG                 PIC X(200).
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
           IF SC-FROM-PGM NOT = 'CSHO0500'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CSHO0500' TO SC-FROM-PGM
           EXEC CICS RETURN TRANSID('CS05')
                COMMAREA(CSH-COMMAREA) LENGTH(LENGTH OF CSH-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
      *> RETURNING FROM WIRE STATUS KEEPS FILTERS AND PAGE
           IF SC-FROM-PGM NOT = 'CSHO0600'
               MOVE SPACES TO SC-STATE SC-ACT-TYPE
               MOVE 1 TO SC-PAGE
           END-IF
           IF SC-PAGE < 1
               MOVE 1 TO SC-PAGE
           END-IF
           PERFORM 4000-READ-QUEUE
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
               MOVE 'CSHO0500' TO SC-FROM-PGM
               EXEC CICS XCTL PROGRAM(SC-RETURN-PGM)
                    COMMAREA(CSH-COMMAREA)
                    LENGTH(LENGTH OF CSH-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-RECEIVE
               IF WS-SEL-N > 0
                   PERFORM 3000-ROW-ACTION
               ELSE
                   PERFORM 2200-FILTERS
                   PERFORM 4000-READ-QUEUE
                   PERFORM 5000-SEND
               END-IF
             WHEN DFHPF4
               MOVE SPACES TO SC-ACCOUNT SC-ACT-TYPE
               MOVE 1 TO SC-PAGE
               MOVE 'FILTERS CLEARED - ALL ACCOUNTS, PENDING AND AWAIT2'
                 TO SC-MSG
               PERFORM 4000-READ-QUEUE
               PERFORM 5000-SEND
             WHEN DFHPF7
               PERFORM 2100-RECEIVE
               PERFORM 2200-FILTERS
               IF SC-PAGE > 1
                   SUBTRACT 1 FROM SC-PAGE
               ELSE
                   MOVE 'FIRST PAGE' TO SC-MSG
               END-IF
               PERFORM 4000-READ-QUEUE
               PERFORM 5000-SEND
             WHEN DFHPF8
               PERFORM 2100-RECEIVE
               PERFORM 2200-FILTERS
               PERFORM 4000-READ-QUEUE
               IF WS-MORE = 'Y'
                   ADD 1 TO SC-PAGE
                   PERFORM 4000-READ-QUEUE
               ELSE
                   MOVE 'LAST PAGE' TO SC-MSG
               END-IF
               PERFORM 5000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF4 PF7 PF8 PF3' TO SC-MSG
               PERFORM 4000-READ-QUEUE
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-RECEIVE.
           MOVE 'N' TO WS-ACCT-TYPED WS-STAT-TYPED
           MOVE SPACES TO WS-IN-ACCT WS-IN-STAT WS-SEL-ACT
           MOVE 0 TO WS-SEL-ROW WS-SEL-N
           EXEC CICS RECEIVE MAP('CSHM05A') MAPSET('CSHM0500')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           IF ACCTL > 0
               MOVE 'Y' TO WS-ACCT-TYPED
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(ACCTI))
                 TO WS-IN-ACCT
           END-IF
           IF QSTATL > 0
               MOVE 'Y' TO WS-STAT-TYPED
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(QSTATI))
                 TO WS-IN-STAT
           END-IF
           PERFORM 2150-SELECTIONS.

       2150-SELECTIONS.
           IF SEL01L > 0
               IF FUNCTION TRIM(SEL01I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 1 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL01I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL02L > 0
               IF FUNCTION TRIM(SEL02I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 2 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL02I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL03L > 0
               IF FUNCTION TRIM(SEL03I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 3 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL03I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL04L > 0
               IF FUNCTION TRIM(SEL04I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 4 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL04I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL05L > 0
               IF FUNCTION TRIM(SEL05I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 5 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL05I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL06L > 0
               IF FUNCTION TRIM(SEL06I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 6 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL06I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL07L > 0
               IF FUNCTION TRIM(SEL07I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 7 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL07I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL08L > 0
               IF FUNCTION TRIM(SEL08I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 8 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL08I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL09L > 0
               IF FUNCTION TRIM(SEL09I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 9 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL09I) TO WS-SEL-ACT
               END-IF
           END-IF
           IF SEL10L > 0
               IF FUNCTION TRIM(SEL10I) NOT = SPACES
                   ADD 1 TO WS-SEL-N
                   MOVE 10 TO WS-SEL-ROW
                   MOVE FUNCTION UPPER-CASE(SEL10I) TO WS-SEL-ACT
               END-IF
           END-IF
           .

       2200-FILTERS.
           IF WS-ACCT-TYPED = 'Y'
               MOVE WS-IN-ACCT TO SC-ACCOUNT
               MOVE 1 TO SC-PAGE
           END-IF
           IF WS-STAT-TYPED = 'Y'
               IF WS-IN-STAT = SPACES OR WS-IN-STAT = 'PENDING'
                  OR WS-IN-STAT = 'AWAIT2'
                   MOVE WS-IN-STAT TO SC-ACT-TYPE
                   MOVE 1 TO SC-PAGE
               ELSE
                   MOVE 'STATUS FILTER MUST BE PENDING OR AWAIT2'
                     TO SC-MSG
               END-IF
           END-IF.

      *----------------------------------------------------------------*
      * ROW ACTION                                                     *
      *----------------------------------------------------------------*
       3000-ROW-ACTION.
           PERFORM 4000-READ-QUEUE
           IF WS-SEL-N > 1
               MOVE 'SELECT ONE ROW AT A TIME' TO SC-MSG
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           IF WS-SEL-ROW > WS-N
               MOVE 'NO WIRE ON THE SELECTED ROW' TO SC-MSG
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           EVALUATE WS-SEL-ACT
             WHEN 'S'
               MOVE PT-ID(WS-SEL-ROW) TO SC-WIRE-ID
               MOVE 'CSHO0600' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN 'A'
               MOVE 'N' TO WS-CB-DONE
               PERFORM 3200-APPROVE
             WHEN 'C'
               MOVE 'Y' TO WS-CB-DONE
               PERFORM 3200-APPROVE
             WHEN OTHER
               MOVE 'ROW ACTION MUST BE S, A OR C' TO SC-MSG
               PERFORM 5000-SEND
           END-EVALUATE.

       2700-GOTO.
           MOVE SPACES TO SC-STATE
           IF SC-STACK-N < 6
               ADD 1 TO SC-STACK-N
               MOVE 'CSHO0500' TO SC-STACK(SC-STACK-N)
           END-IF
           MOVE 'CSHO0500' TO SC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CSH-COMMAREA)
                LENGTH(LENGTH OF CSH-COMMAREA) RESP(WS-RESP) END-EXEC
           IF SC-STACK-N > 0
               SUBTRACT 1 FROM SC-STACK-N
           END-IF
           STRING 'PROGRAM ' WS-TARGET ' IS NOT INSTALLED'
                  DELIMITED BY SIZE INTO SC-MSG
           PERFORM 5000-SEND.

       3200-APPROVE.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO K-REQUEST-ID
           STRING 'CS05' WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO K-REQUEST-ID
           MOVE SPACES TO K-WIRE-ID
           MOVE PT-ID(WS-SEL-ROW) TO K-WIRE-ID
           MOVE WS-USERID TO K-CHECKER
           MOVE WS-CB-DONE TO K-CALLBACK-DONE
           MOVE SPACES TO K-STATUS K-RESULT-CODE K-RESULT-MSG
           CALL 'CSHSP005' USING K-REQUEST-ID K-WIRE-ID K-CHECKER
                K-CALLBACK-DONE K-STATUS K-RESULT-CODE K-RESULT-MSG
           END-CALL
           IF K-RESULT-CODE = '0000'
               STRING 'CSHSP005: ' FUNCTION TRIM(K-RESULT-MSG)
                      DELIMITED BY SIZE INTO SC-MSG
           ELSE
               STRING 'CSHSP005 ' K-RESULT-CODE ': '
                      FUNCTION TRIM(K-RESULT-MSG)
                      DELIMITED BY SIZE INTO SC-MSG
           END-IF
           PERFORM 4000-READ-QUEUE
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * QUEUE                                                          *
      *----------------------------------------------------------------*
       4000-READ-QUEUE.
           MOVE 0 TO WS-N
           MOVE 'N' TO WS-MORE WS-EOF
           MOVE ZERO TO WS-T-N WS-T-PEND WS-T-AW2 WS-T-AMT WS-T-CB
                        WS-T-MINE
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 8300-DECLARE-WIRE
           EXEC SQL OPEN CWIRE50 END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-SEEN
           COMPUTE WS-SKIP = (SC-PAGE - 1) * 10
           PERFORM UNTIL WS-EOF = 'Y' OR WS-SQL-OK = 'N'
               PERFORM 8400-FETCH-WIRE
           END-PERFORM
           EXEC SQL CLOSE CWIRE50 END-EXEC
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO SC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-N = 0 AND WS-T-N > 0 AND SC-PAGE > 1
               MOVE 1 TO SC-PAGE
               PERFORM 4000-READ-QUEUE
               EXIT PARAGRAPH
           END-IF
           IF WS-T-N = 0 AND SC-MSG = SPACES
               MOVE 'NO WIRES AWAITING APPROVAL FOR THIS SELECTION'
                 TO SC-MSG
           END-IF.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CSHM05AO
           MOVE WS-USERID TO USERIDO
           MOVE SC-ACCOUNT TO ACCTO
           MOVE SC-ACT-TYPE TO QSTATO
           PERFORM VARYING WS-IX FROM 1 BY 1 UNTIL WS-IX > 10
               MOVE SPACES TO WS-LINE
               IF WS-IX <= WS-N
                   MOVE PT-AMT(WS-IX) TO WS-ED-A
                   MOVE PT-ID(WS-IX) TO WS-LINE(1:12)
                   MOVE PT-ACCT(WS-IX) TO WS-LINE(13:10)
                   MOVE WS-ED-A TO WS-LINE(23:17)
                   MOVE PT-MAKER(WS-IX) TO WS-LINE(40:8)
                   MOVE PT-STATUS(WS-IX) TO WS-LINE(48:8)
                   MOVE PT-CB(WS-IX) TO WS-LINE(56:1)
                   MOVE PT-NCHK(WS-IX) TO WS-LINE(58:1)
                   MOVE PT-AML(WS-IX) TO WS-LINE(60:1)
                   MOVE PT-CREATED(WS-IX) TO WS-G-CRF
                   IF PT-CREATED(WS-IX) NOT = SPACES
                       STRING PT-CREATED(WS-IX)(1:2) '-'
                              PT-CREATED(WS-IX)(3:2) ' '
                              PT-CREATED(WS-IX)(5:2) '.'
                              PT-CREATED(WS-IX)(7:2)
                              DELIMITED BY SIZE INTO WS-G-CRF
                   END-IF
                   MOVE WS-G-CRF TO WS-LINE(62:11)
               END-IF
               EVALUATE WS-IX
                 WHEN 1 MOVE WS-LINE TO LIN01O
                 WHEN 2 MOVE WS-LINE TO LIN02O
                 WHEN 3 MOVE WS-LINE TO LIN03O
                 WHEN 4 MOVE WS-LINE TO LIN04O
                 WHEN 5 MOVE WS-LINE TO LIN05O
                 WHEN 6 MOVE WS-LINE TO LIN06O
                 WHEN 7 MOVE WS-LINE TO LIN07O
                 WHEN 8 MOVE WS-LINE TO LIN08O
                 WHEN 9 MOVE WS-LINE TO LIN09O
                 WHEN 10 MOVE WS-LINE TO LIN10O
               END-EVALUATE
           END-PERFORM
           MOVE SC-PAGE TO WS-ED-P
           MOVE SPACES TO PAGEO
           STRING 'PAGE ' WS-ED-P '   WIRES ' DELIMITED BY SIZE
                  INTO PAGEO
           MOVE WS-T-N TO WS-ED-N
           MOVE WS-ED-N TO PAGEO(19:5)
           IF WS-MORE = 'Y'
               MOVE 'MORE' TO PAGEO(27:4)
           END-IF
           MOVE WS-T-PEND TO WS-ED-N
           MOVE SPACES TO TOTSO
           STRING 'PENDING ' WS-ED-N DELIMITED BY SIZE INTO TOTSO
           MOVE WS-T-AW2 TO WS-ED-N
           MOVE SPACES TO WS-LINE
           STRING '   AWAIT2 ' WS-ED-N DELIMITED BY SIZE INTO WS-LINE
           MOVE WS-LINE(1:15) TO TOTSO(15:15)
           MOVE WS-T-AMT TO WS-ED
           STRING '   AMOUNT ' WS-ED DELIMITED BY SIZE INTO WS-LINE
           MOVE WS-LINE(1:28) TO TOTSO(30:28)
           MOVE WS-T-CB TO WS-ED-N
           STRING '   CB ' WS-ED-N DELIMITED BY SIZE INTO WS-LINE
           MOVE WS-LINE(1:11) TO TOTSO(58:11)
           MOVE SC-MSG TO MSGO
           MOVE SPACES TO SC-MSG
           MOVE WS-T-MINE TO WS-ED-N
           IF WS-T-MINE > 0
               STRING WS-ED-N ' WIRE(S) IN THIS QUEUE WERE ENTERED BY '
                      'YOU - YOU CANNOT APPROVE THEM'
                      DELIMITED BY SIZE INTO MSG2O
           END-IF
           MOVE 'ENTER=FILTER/ACT PF4=ALL PF7=BACK PF8=FWD PF3=RETURN'
             TO KEYSO
           EXEC CICS SEND MAP('CSHM05A') MAPSET('CSHM0500') ERASE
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

       8300-DECLARE-WIRE.
           IF WS-XC50-WIRE-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CSHO0500-CWIRE50
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CSHO0500-CWIRE50
           END-IF
           EXEC SQL
               DECLARE CWIRE50 CURSOR FOR
               SELECT LEFT(WIRE_REQ_ID, 12),
                      LEFT(COALESCE(ACCOUNT_NO, ' '), 10),
                      COALESCE(AMOUNT, 0),
                      LEFT(COALESCE(MAKER, ' '), 8),
                      LEFT(COALESCE(STATUS, ' '), 8),
                      COALESCE(CALLBACK_REQ, ' '),
                      COALESCE(CHECKERS_REQ, ' '),
                      COALESCE(AML_REVIEW, ' '),
                      COALESCE(TO_CHAR(CREATED_TS,'MMDDHH24MI'),' ')
                 FROM WCL_CSH.CSH_WIRE_REQ
                WHERE STATUS IN ('PENDING', 'AWAIT2')
                  AND (TRIM(:SC-ACCOUNT) = ''
                       OR ACCOUNT_NO = TRIM(:SC-ACCOUNT))
                  AND (TRIM(:SC-ACT-TYPE) = ''
                       OR STATUS = TRIM(:SC-ACT-TYPE))
                ORDER BY CREATED_TS, WIRE_REQ_ID
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC50-WIRE-DECL
           END-IF.

       8400-FETCH-WIRE.
           EXEC SQL
               FETCH CWIRE50 INTO :WS-G-ID, :WS-G-ACCT, :WS-G-AMT,
                    :WS-G-MAKER, :WS-G-STATUS, :WS-G-CB, :WS-G-NCHK,
                    :WS-G-AML, :WS-G-CREATED
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-EOF
             WHEN OTHER
               ADD 1 TO WS-T-N
               ADD WS-G-AMT TO WS-T-AMT
               IF WS-G-STATUS = 'PENDING'
                   ADD 1 TO WS-T-PEND
               ELSE
                   ADD 1 TO WS-T-AW2
               END-IF
               IF WS-G-CB = 'Y'
                   ADD 1 TO WS-T-CB
               END-IF
               IF WS-G-MAKER = WS-USERID
                   ADD 1 TO WS-T-MINE
               END-IF
               ADD 1 TO WS-SEEN
               IF WS-SEEN > WS-SKIP
                   IF WS-N < 10
                       ADD 1 TO WS-N
                       MOVE WS-G-ID      TO PT-ID(WS-N)
                       MOVE WS-G-ACCT    TO PT-ACCT(WS-N)
                       MOVE WS-G-AMT     TO PT-AMT(WS-N)
                       MOVE WS-G-MAKER   TO PT-MAKER(WS-N)
                       MOVE WS-G-STATUS  TO PT-STATUS(WS-N)
                       MOVE WS-G-CB      TO PT-CB(WS-N)
                       MOVE WS-G-NCHK    TO PT-NCHK(WS-N)
                       MOVE WS-G-AML     TO PT-AML(WS-N)
                       MOVE WS-G-CREATED TO PT-CREATED(WS-N)
                   ELSE
                       MOVE 'Y' TO WS-MORE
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
