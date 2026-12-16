      *================================================================*
      * CLIO0200 - CLIENT SUMMARY CL02 (MAP CLIM02A)                   *
      * REACHED FROM CLIENT SEARCH (S ON A ROW) OR TYPED CL02.         *
      * SHOWS THE CLIENT MASTER (CLI_CLIENT), THE INVESTMENT PROFILE   *
      * (CLI_INVEST_PROFILE) AND THE CLIENT'S ACCOUNTS (CLI_ACCOUNT)   *
      * WITH STATUS, REGISTRATION, ADVISOR, BRANCH AND THE ACTIVE      *
      * RESTRICTION CODES (CLI_RESTRICTION, EFF_TO >= BUSINESS DATE).  *
      * A DIFFERENT CLIENT ID TYPED -> THAT CLIENT.                    *
      * S ON AN ACCOUNT -> ACCOUNT DETAIL (CLIO0400).                  *
      * PF5 ACCOUNT LIST (CLIO0300), PF6 HOUSEHOLD (CLIO0700),         *
      * PF9 PROFILE / KYC (CLIO0600), PF3 RETURN TO CC-RETURN-PGM.     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIO0200.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC2-ACCT-DECL EXTERNAL    PIC X(1).
       01  WS-XC2-RST-DECL EXTERNAL     PIC X(1).
       COPY CLICOMM.
       COPY CLIM0200.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-C-NAME                    PIC X(40).
       01  WS-C-TYPE                    PIC X(4).
       01  WS-C-STATUS                  PIC X(8).
       01  WS-C-CIP                     PIC X(4).
       01  WS-C-RISK                    PIC X(4).
       01  WS-C-PEP                     PIC X(1).
       01  WS-C-W9                      PIC X(8).
       01  WS-C-W8                      PIC X(10).
       01  WS-C-DOB                     PIC X(10).
       01  WS-C-CITZ                    PIC X(3).
       01  WS-C-RESD                    PIC X(3).
       01  WS-P-FOUND                   PIC X(1)  VALUE 'N'.
       01  WS-P-OBJ                     PIC X(12).
       01  WS-P-RTOL                    PIC S9(4).
       01  WS-P-THOR                    PIC X(8).
       01  WS-P-LIQ                     PIC X(6).
       01  WS-P-LNW                     PIC S9(13)V99.
       01  WS-LNW-ED                    PIC ---,---,---,--9.99.
       01  WS-RTOL-ED                   PIC 9.
       01  WS-A-N                       PIC 9(2) VALUE 0.
       01  WS-A-EOF                     PIC X(1) VALUE 'N'.
       01  WS-A-MORE                    PIC X(1) VALUE 'N'.
       01  WS-A-ID OCCURS 6             PIC X(10).
       01  WS-A-TAB.
           05  WS-A-ROW OCCURS 6.
               10  AT-ACCOUNT           PIC X(10).
               10  AT-TYPE              PIC X(2).
               10  AT-STATUS            PIC X(10).
               10  AT-REG               PIC X(16).
               10  AT-ADVISOR           PIC X(8).
               10  AT-BRANCH            PIC X(6).
       01  WS-F-ACCOUNT                 PIC X(10).
       01  WS-F-TYPE                    PIC X(2).
       01  WS-F-STATUS                  PIC X(10).
       01  WS-F-REG                     PIC X(16).
       01  WS-F-ADVISOR                 PIC X(8).
       01  WS-F-BRANCH                  PIC X(6).
       01  WS-R-EOF                     PIC X(1) VALUE 'N'.
       01  WS-R-CODE                    PIC X(8).
       01  WS-R-TEXT                    PIC X(40).
       01  WS-BDATE                     PIC X(10).
       01  WS-SEL                       PIC X(1).
       01  WS-SEL-N                     PIC 9(2).
       01  WS-SEL-CNT                   PIC 9(2).
       01  WS-I                         PIC 9(2).
       01  WS-NXT                       PIC 9(2).
       01  WS-IN-CLIENT                 PIC X(10).
       01  WS-TARGET                    PIC X(8).
       01  WS-LINE.
           05  AL-ACCOUNT               PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  AL-TYPE                  PIC X(2).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  AL-STATUS                PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  AL-REG                   PIC X(12).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  AL-ADVISOR               PIC X(8).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  AL-BRANCH                PIC X(6).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  AL-RST                   PIC X(20).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
               INITIALIZE CLI-COMMAREA
               SET CC-VALID TO TRUE
               MOVE 'CLIO0100' TO CC-RETURN-PGM
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO CLI-COMMAREA
               IF NOT CC-VALID
                   EXEC CICS ABEND ABCODE('CCA1') END-EXEC
               END-IF
           END-IF
           IF CC-RETURN-PGM = SPACES OR CC-RETURN-PGM = 'CLIO0200'
               MOVE 'CLIO0100' TO CC-RETURN-PGM
           END-IF
           IF CC-FROM-PGM NOT = 'CLIO0200'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CLIO0200' TO CC-FROM-PGM
           EXEC CICS RETURN TRANSID('CL02')
                COMMAREA(CLI-COMMAREA) LENGTH(LENGTH OF CLI-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO CC-STATE
           IF CC-CLIENT = SPACES
               MOVE 'TYPE A CLIENT ID' TO CC-MSG
           ELSE
               PERFORM 4000-READ-CLIENT
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE SPACES TO CC-STATE
               MOVE 'CLIO0200' TO CC-FROM-PGM
               IF CC-STACK-N > 0
                   MOVE CC-STACK(CC-STACK-N) TO CC-RETURN-PGM
                   SUBTRACT 1 FROM CC-STACK-N
               ELSE
                   MOVE 'CLIO0100' TO CC-RETURN-PGM
               END-IF
               EXEC CICS XCTL PROGRAM(CC-RETURN-PGM)
                    COMMAREA(CLI-COMMAREA)
                    LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-ENTER
             WHEN DFHPF5
               PERFORM 2300-GOTO-ACCOUNTS
             WHEN DFHPF6
               PERFORM 2400-GOTO-HOUSEHOLD
             WHEN DFHPF9
               PERFORM 2500-GOTO-PROFILE
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF3 PF5 PF6 PF9' TO CC-MSG
               PERFORM 4000-READ-CLIENT
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           EXEC CICS RECEIVE MAP('CLIM02A') MAPSET('CLIM0200')
                RESP(WS-RESP) END-EXEC
           MOVE SPACES TO WS-IN-CLIENT
           IF WS-RESP = 0 AND CLIDL > 0
               MOVE FUNCTION UPPER-CASE(CLIDI) TO WS-IN-CLIENT
           END-IF
           IF WS-IN-CLIENT NOT = SPACES
              AND WS-IN-CLIENT NOT = CC-CLIENT
               MOVE WS-IN-CLIENT TO CC-CLIENT
               MOVE SPACES TO CC-ACCOUNT
               PERFORM 4000-READ-CLIENT
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           PERFORM 2200-ACCOUNT-SELECT
           PERFORM 5000-SEND.

       2200-ACCOUNT-SELECT.
           PERFORM 4000-READ-CLIENT
           MOVE 0 TO WS-SEL-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 6
               MOVE SPACES TO WS-SEL
               EVALUATE WS-I
                 WHEN 1 IF SEL01L > 0 MOVE SEL01I TO WS-SEL END-IF
                 WHEN 2 IF SEL02L > 0 MOVE SEL02I TO WS-SEL END-IF
                 WHEN 3 IF SEL03L > 0 MOVE SEL03I TO WS-SEL END-IF
                 WHEN 4 IF SEL04L > 0 MOVE SEL04I TO WS-SEL END-IF
                 WHEN 5 IF SEL05L > 0 MOVE SEL05I TO WS-SEL END-IF
                 WHEN 6 IF SEL06L > 0 MOVE SEL06I TO WS-SEL END-IF
               END-EVALUATE
               IF WS-SEL NOT = SPACES
                   MOVE FUNCTION UPPER-CASE(WS-SEL) TO WS-SEL
                   IF WS-SEL NOT = 'S'
                       MOVE 'ONLY S (ACCOUNT DETAIL) IS VALID'
                            TO CC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   IF WS-I > WS-A-N
                       MOVE 'NO ACCOUNT ON THAT LINE' TO CC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   ADD 1 TO WS-SEL-CNT
                   MOVE WS-I TO WS-SEL-N
               END-IF
           END-PERFORM
           EVALUATE TRUE
             WHEN CC-MSG NOT = SPACES
               CONTINUE
             WHEN WS-SEL-CNT > 1
               MOVE 'SELECT ONE ACCOUNT AT A TIME' TO CC-MSG
             WHEN WS-SEL-CNT = 1
               MOVE WS-A-ID(WS-SEL-N) TO CC-ACCOUNT
               PERFORM 2600-GOTO-DETAIL
             WHEN OTHER
               CONTINUE
           END-EVALUATE.

       2300-GOTO-ACCOUNTS.
           PERFORM 4000-READ-CLIENT
           IF CC-CLIENT = SPACES OR WS-FOUND = 'N'
               PERFORM 4100-NEED-CLIENT
               EXIT PARAGRAPH
           END-IF
           MOVE 'CLIO0300' TO WS-TARGET
           PERFORM 2700-XCTL-PUSH.

       2400-GOTO-HOUSEHOLD.
           PERFORM 4000-READ-CLIENT
           IF CC-CLIENT = SPACES OR WS-FOUND = 'N'
               PERFORM 4100-NEED-CLIENT
               EXIT PARAGRAPH
           END-IF
           MOVE 'CLIO0700' TO WS-TARGET
           PERFORM 2700-XCTL-PUSH.

       2500-GOTO-PROFILE.
           PERFORM 4000-READ-CLIENT
           IF CC-CLIENT = SPACES OR WS-FOUND = 'N'
               PERFORM 4100-NEED-CLIENT
               EXIT PARAGRAPH
           END-IF
           MOVE 'CLIO0600' TO WS-TARGET
           PERFORM 2700-XCTL-PUSH.

       2600-GOTO-DETAIL.
           MOVE 'CLIO0400' TO WS-TARGET
           PERFORM 2700-XCTL-PUSH.

       2700-XCTL-PUSH.
           MOVE SPACES TO CC-STATE
           IF CC-STACK-N < 6
               ADD 1 TO CC-STACK-N
               MOVE 'CLIO0200' TO CC-STACK(CC-STACK-N)
           END-IF
           MOVE 'CLIO0200' TO CC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CLI-COMMAREA)
                LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC.

       4100-NEED-CLIENT.
           MOVE 'ENTER A CLIENT ID FIRST' TO CC-MSG
           PERFORM 4000-READ-CLIENT
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * READ CLIENT, PROFILE, ACCOUNTS                                 *
      *----------------------------------------------------------------*
       4000-READ-CLIENT.
           MOVE 'N' TO WS-FOUND WS-P-FOUND
           MOVE 0 TO WS-A-N
           MOVE 'N' TO WS-A-MORE
           IF CC-CLIENT = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COALESCE(NAME, ' '), COALESCE(TYPE, ' '),
                      COALESCE(STATUS, ' '),
                      COALESCE(CIP_STATUS, ' '),
                      COALESCE(RISK_RATING, ' '),
                      COALESCE(PEP_FLAG, ' '),
                      COALESCE(W9_STATUS, ' '),
                      COALESCE(W8_EXPIRY, ' '),
                      COALESCE(CAST(DOB AS CHAR(10)), ' '),
                      COALESCE(CITIZENSHIP, ' '),
                      COALESCE(RESIDENCE, ' ')
                 INTO :WS-C-NAME, :WS-C-TYPE, :WS-C-STATUS, :WS-C-CIP,
                      :WS-C-RISK, :WS-C-PEP, :WS-C-W9, :WS-C-W8,
                      :WS-C-DOB, :WS-C-CITZ, :WS-C-RESD
                 FROM WCL_CLI.CLI_CLIENT
                WHERE CLIENT_ID = :CC-CLIENT
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               STRING 'CLIENT ' CC-CLIENT ' NOT FOUND'
                      DELIMITED BY SIZE INTO CC-MSG
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-EVALUATE
           MOVE 'Y' TO WS-FOUND
           EXEC SQL
               SELECT COALESCE(OBJECTIVE, ' '),
                      COALESCE(RISK_TOLERANCE, 0),
                      COALESCE(TIME_HORIZON, ' '),
                      COALESCE(LIQUIDITY_NEED, ' '),
                      COALESCE(LIQUID_NET_WORTH, 0)
                 INTO :WS-P-OBJ, :WS-P-RTOL, :WS-P-THOR, :WS-P-LIQ,
                      :WS-P-LNW
                 FROM WCL_CLI.CLI_INVEST_PROFILE
                WHERE INVEST_PROFILE_ID = :CC-CLIENT
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-P-FOUND
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
               END-IF
           END-IF
           IF WS-SQL-OK = 'Y'
               PERFORM 8100-DECLARE-ACCTS
               EXEC SQL OPEN CACCT END-EXEC
               MOVE 'N' TO WS-A-EOF
               PERFORM UNTIL WS-A-EOF = 'Y' OR WS-SQL-OK = 'N'
                   PERFORM 8200-FETCH-ACCT
               END-PERFORM
               EXEC SQL CLOSE CACCT END-EXEC
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
           END-IF.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CLIM02AO
           MOVE WS-USERID TO USERIDO
           MOVE CC-CLIENT TO CLIDO
           MOVE 'S ACCOUNT    TYPE STATUS     REGISTRATION ADVISOR '
             TO AHDRO
           MOVE 'BRANCH RESTRICTIONS' TO AHDRO(58:20)
           IF WS-FOUND = 'Y'
               MOVE WS-C-NAME TO NAMEO
               MOVE WS-C-TYPE TO TYPEO
               MOVE WS-C-STATUS TO STATO
               MOVE WS-C-CIP TO CIPO
               MOVE WS-C-RISK TO RISKO
               MOVE WS-C-PEP TO PEPO
               MOVE WS-C-W9 TO W9O
               MOVE WS-C-W8 TO W8O
               MOVE WS-C-DOB TO DOBO
               MOVE WS-C-CITZ TO CITZO
               MOVE WS-C-RESD TO RESDO
               IF WS-P-FOUND = 'Y'
                   MOVE WS-P-OBJ TO OBJO
                   MOVE WS-P-RTOL TO WS-RTOL-ED
                   MOVE WS-RTOL-ED TO RTOLO
                   MOVE WS-P-THOR TO THORO
                   MOVE WS-P-LIQ TO LIQO
                   MOVE WS-P-LNW TO WS-LNW-ED
                   MOVE WS-LNW-ED TO LNWO
               ELSE
                   MOVE 'NO PROFILE' TO OBJO
               END-IF
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-A-N
                   MOVE AT-ACCOUNT(WS-I) TO AL-ACCOUNT
                   MOVE AT-TYPE(WS-I)    TO AL-TYPE
                   MOVE AT-STATUS(WS-I)  TO AL-STATUS
                   MOVE AT-REG(WS-I)     TO AL-REG
                   MOVE AT-ADVISOR(WS-I) TO AL-ADVISOR
                   MOVE AT-BRANCH(WS-I)  TO AL-BRANCH
                   MOVE WS-A-ID(WS-I)    TO AL-ACCOUNT
                   PERFORM 4200-RESTRICTIONS
                   MOVE WS-R-TEXT TO AL-RST
                   PERFORM 5300-PUT-LINE
               END-PERFORM
               MOVE SPACES TO ACOUNTO
               IF WS-A-N = 0
                   MOVE 'NO ACCOUNTS' TO ACOUNTO
               ELSE
                   STRING WS-A-N ' ACCOUNT(S)'
                          DELIMITED BY SIZE INTO ACOUNTO
               END-IF
               IF WS-A-MORE = 'Y'
                   MOVE '  MORE ACCOUNTS - PF5 ACCOUNT LIST'
                        TO ACOUNTO(15:34)
               END-IF
           END-IF
           COMPUTE WS-NXT = WS-A-N + 1
           PERFORM VARYING WS-I FROM WS-NXT BY 1 UNTIL WS-I > 6
               PERFORM 5400-PROTECT-SEL
           END-PERFORM
           MOVE CC-MSG TO MSGO
           MOVE SPACES TO CC-MSG
           MOVE 'S=ACCOUNT DETAIL PF5=ACCOUNTS PF6=HOUSEHOLD PF9=PROFILE
      -         '/KYC PF3=BACK' TO KEYSO
           EXEC CICS SEND MAP('CLIM02A') MAPSET('CLIM0200') ERASE
           END-EXEC.

       5300-PUT-LINE.
           EVALUATE WS-I
             WHEN 1 MOVE WS-LINE TO LIN01O
             WHEN 2 MOVE WS-LINE TO LIN02O
             WHEN 3 MOVE WS-LINE TO LIN03O
             WHEN 4 MOVE WS-LINE TO LIN04O
             WHEN 5 MOVE WS-LINE TO LIN05O
             WHEN 6 MOVE WS-LINE TO LIN06O
           END-EVALUATE.

       5400-PROTECT-SEL.
           EVALUATE WS-I
             WHEN 1 MOVE DFHBMPRO TO SEL01A
             WHEN 2 MOVE DFHBMPRO TO SEL02A
             WHEN 3 MOVE DFHBMPRO TO SEL03A
             WHEN 4 MOVE DFHBMPRO TO SEL04A
             WHEN 5 MOVE DFHBMPRO TO SEL05A
             WHEN 6 MOVE DFHBMPRO TO SEL06A
           END-EVALUATE.

      *----------------------------------------------------------------*
      * SQL                                                            *
      *----------------------------------------------------------------*
       4200-RESTRICTIONS.
           MOVE SPACES TO WS-R-TEXT
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               EXIT PARAGRAPH
           END-IF
           PERFORM 8300-DECLARE-RST
           MOVE WS-A-ID(WS-I) TO WS-F-ACCOUNT
           EXEC SQL OPEN CRST END-EXEC
           MOVE 'N' TO WS-R-EOF
           PERFORM UNTIL WS-R-EOF = 'Y' OR WS-SQL-OK = 'N'
               EXEC SQL FETCH CRST INTO :WS-R-CODE END-EXEC
               EVALUATE TRUE
                 WHEN SQLCODE = 100
                   MOVE 'Y' TO WS-R-EOF
                 WHEN SQLCODE NOT = 0
                   PERFORM 8900-SQL-ERROR
                   MOVE 'Y' TO WS-R-EOF
                 WHEN OTHER
                   IF WS-R-TEXT = SPACES
                       MOVE WS-R-CODE TO WS-R-TEXT
                   ELSE
                       STRING FUNCTION TRIM(WS-R-TEXT) ' '
                              FUNCTION TRIM(WS-R-CODE)
                              DELIMITED BY SIZE INTO WS-R-TEXT
                   END-IF
               END-EVALUATE
           END-PERFORM
           EXEC SQL CLOSE CRST END-EXEC
           EXEC SQL ROLLBACK END-EXEC.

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

       8100-DECLARE-ACCTS.
           IF WS-XC2-ACCT-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0200-CACCT
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0200-CACCT
           END-IF
           EXEC SQL
               DECLARE CACCT CURSOR FOR
               SELECT ACCOUNT_NO, COALESCE(ACCT_TYPE, ' '),
                      COALESCE(STATUS, ' '),
                      COALESCE(REGISTRATION, ' '),
                      COALESCE(PRIMARY_ADVISOR_ID, ' '),
                      COALESCE(BRANCH, ' ')
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = :CC-CLIENT
                ORDER BY ACCOUNT_NO
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC2-ACCT-DECL
           END-IF.

       8200-FETCH-ACCT.
           EXEC SQL
               FETCH CACCT INTO :WS-F-ACCOUNT, :WS-F-TYPE,
                    :WS-F-STATUS, :WS-F-REG, :WS-F-ADVISOR,
                    :WS-F-BRANCH
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-A-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-A-EOF
             WHEN WS-A-N >= 6
               MOVE 'Y' TO WS-A-MORE WS-A-EOF
             WHEN OTHER
               ADD 1 TO WS-A-N
               MOVE WS-F-ACCOUNT TO AT-ACCOUNT(WS-A-N)
               MOVE WS-F-TYPE    TO AT-TYPE(WS-A-N)
               MOVE WS-F-STATUS  TO AT-STATUS(WS-A-N)
               MOVE WS-F-REG     TO AT-REG(WS-A-N)
               MOVE WS-F-ADVISOR TO AT-ADVISOR(WS-A-N)
               MOVE WS-F-BRANCH  TO AT-BRANCH(WS-A-N)
               MOVE WS-F-ACCOUNT TO WS-A-ID(WS-A-N)
           END-EVALUATE.

       8300-DECLARE-RST.
           IF WS-XC2-RST-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0200-CRST
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0200-CRST
           END-IF
           EXEC SQL
               DECLARE CRST CURSOR FOR
               SELECT CODE
                 FROM WCL_CLI.CLI_RESTRICTION
                WHERE ACCOUNT_NO = :WS-F-ACCOUNT
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= CURRENT_DATE)
                ORDER BY CODE
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC2-RST-DECL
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
