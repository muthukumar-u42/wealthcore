      *================================================================*
      * CLIO0600 - PROFILE / KYC UPDATE CL06 (MAP CLIM06A)             *
      * REACHED FROM THE CLIENT SUMMARY (PF9) OR TYPED CL06.           *
      * SHOWS THE INVESTMENT PROFILE (CLI_INVEST_PROFILE, KEY =        *
      * CLIENT ID) AND THE KYC ATTRIBUTES OF THE CLIENT (CLI_CLIENT:   *
      * AML RISK RATING, PEP FLAG, CIP STATUS, W-9 STATUS), PLUS THE   *
      * LAST PROFILE REFRESH DATE AND THE LAST PROFILE / KYC CHANGES.  *
      * ONLY TYPED FIELDS CHANGE (A BLANK FIELD KEEPS ITS VALUE).      *
      * PF5 SAVES: VALIDATES OBJECTIVE (INCOME PRESERV PRESERVATION    *
      * BALANCED GROWTH SPECUL SPECULATIVE), RISK TOLERANCE 1-5, TIME  *
      * HORIZON 1-50 YEARS, LIQUIDITY NEED LOW MED HIGH, LIQUID NET    *
      * WORTH >= 0, AML RISK LOW MED HIGH, PEP Y/N, W-9 STATUS CERT    *
      * UNC MISS EXMP. THE PROFILE IS WRITTEN TO CLI_INVEST_PROFILE    *
      * AND PROPAGATED TO THE CLIENT'S ACCOUNTS (CLI_ACCOUNT OBJECTIVE *
      * RISK_TOLERANCE TIME_HORIZON LIQUIDITY_NEED, WHICH ORD          *
      * SUITABILITY READS) WITH PROFILE_DATE = TODAY (CLI-BR-024       *
      * REFRESH; A SAVE WITHOUT CHANGES IS A REFRESH). RISK RATING,    *
      * PEP AND W-9 CHANGES UPDATE CLI_CLIENT. EVERY SAVE WRITES A     *
      * CLI_KYC_EVENT ROW (PAYLOAD JSON: CHANGES, USER, DATE).         *
      * PF4 CLIENT ACCOUNTS (CLIO0300), PF2 CLIENT SUMMARY (CLIO0200), *
      * PF3 RETURN TO THE CALLER (RETURN STACK).                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIO0600.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION.
      *> NAMES MUST BE UNIQUE ACROSS PROGRAMS (EXTERNAL = SHARED).
       01  WS-XC6-EVT-DECL EXTERNAL     PIC X(1).
       COPY CLICOMM.
       COPY CLIM0600.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-P-FOUND                   PIC X(1)  VALUE 'N'.
       01  WS-KEEP-ENTRY                PIC X(1)  VALUE 'N'.
       01  WS-C-NAME                    PIC X(40).
       01  WS-C-STATUS                  PIC X(10).
       01  WS-C-RISK                    PIC X(4).
       01  WS-C-PEP                     PIC X(1).
       01  WS-C-CIP                     PIC X(4).
       01  WS-C-W9                      PIC X(8).
       01  WS-P-OBJ                     PIC X(12).
       01  WS-P-RTOL                    PIC S9(4).
       01  WS-P-THOR                    PIC S9(4).
       01  WS-P-LIQ                     PIC X(6).
       01  WS-P-LNW                     PIC S9(13)V99.
       01  WS-P-DATE                    PIC X(10).
       01  WS-N-OBJ                     PIC X(12).
       01  WS-N-RTOL                    PIC S9(4).
       01  WS-N-THOR                    PIC S9(4).
       01  WS-N-LIQ                     PIC X(6).
       01  WS-N-LNW                     PIC S9(13)V99.
       01  WS-N-RISK                    PIC X(4).
       01  WS-N-PEP                     PIC X(1).
       01  WS-N-W9                      PIC X(8).
       01  WS-O-THOR                    PIC S9(4).
       01  WS-IN-CLID                   PIC X(10).
       01  WS-IN-OBJ                    PIC X(12).
       01  WS-IN-RTOL                   PIC X(1).
       01  WS-IN-THOR                   PIC X(2).
       01  WS-IN-LIQ                    PIC X(4).
       01  WS-IN-LNW                    PIC X(15).
       01  WS-IN-RISK                   PIC X(4).
       01  WS-IN-PEP                    PIC X(1).
       01  WS-IN-W9                     PIC X(4).
       01  WS-NUM-TXT                   PIC X(15).
       01  WS-NUM-CLEAN                 PIC X(15).
       01  WS-NUM-VAL                   PIC S9(13)V99.
       01  WS-NUM-OK                    PIC X(1).
       01  WS-THOR-OK                   PIC X(1).
       01  WS-THOR-TXT                  PIC X(8).
       01  WS-ED-TH2                    PIC Z9.
       01  WS-I                         PIC 9(2).
       01  WS-J                         PIC 9(2).
       01  WS-K                         PIC 9(2).
       01  WS-CHG-N                     PIC 9(2) VALUE 0.
       01  WS-PROF-CHG                  PIC X(1) VALUE 'N'.
       01  WS-CHG-TAB.
           05  WS-CHG OCCURS 8          PIC X(76).
       01  WS-CHG-LINE                  PIC X(76).
       01  WS-ED-OLD                    PIC Z(11)9.99.
       01  WS-ED-NEW                    PIC Z(11)9.99.
       01  WS-ED-RT                     PIC 9.
       01  WS-ED-RT2                    PIC 9.
       01  WS-ED-TH                     PIC Z9.
       01  WS-JSON                      PIC X(1000).
       01  WS-JSON-LEN                  PIC 9(4).
       01  WS-EVT-ID                    PIC X(20).
       01  WS-EVT-N                     PIC 9(2) VALUE 0.
       01  WS-EVT-EOF                   PIC X(1) VALUE 'N'.
       01  WS-G-EVT                     PIC X(76).
       01  WS-EVT-TAB.
           05  WS-EVT OCCURS 4          PIC X(76).
       01  WS-TARGET                    PIC X(8).
       01  WS-ACCT-N                    PIC S9(9).
       01  WS-ACCT-ED                   PIC Z9.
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
           MOVE 0 TO WS-CHG-N
           IF CC-FROM-PGM NOT = 'CLIO0600'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'CLIO0600' TO CC-FROM-PGM
           EXEC CICS RETURN TRANSID('CL06')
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
               MOVE 'CLIO0600' TO CC-FROM-PGM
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
               PERFORM 2300-SAVE
             WHEN DFHPF4
               MOVE 'CLIO0300' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN DFHPF2
               MOVE 'CLIO0200' TO WS-TARGET
               PERFORM 2700-GOTO
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF2 PF3 PF4 PF5' TO CC-MSG
               PERFORM 4000-READ-CLIENT
               PERFORM 5000-SEND
           END-EVALUATE.

       2200-RECEIVE.
           MOVE SPACES TO WS-IN-CLID WS-IN-OBJ WS-IN-RTOL WS-IN-THOR
                          WS-IN-LIQ WS-IN-LNW WS-IN-RISK WS-IN-PEP
                          WS-IN-W9
           EXEC CICS RECEIVE MAP('CLIM06A') MAPSET('CLIM0600')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           IF CLIDL > 0
               MOVE FUNCTION UPPER-CASE(CLIDI) TO WS-IN-CLID
           END-IF
           IF OBJL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(OBJI))
                 TO WS-IN-OBJ
           END-IF
           IF RTOLL > 0
               MOVE FUNCTION TRIM(RTOLI) TO WS-IN-RTOL
           END-IF
           IF THORL > 0
               MOVE FUNCTION TRIM(THORI) TO WS-IN-THOR
           END-IF
           IF LIQL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(LIQI))
                 TO WS-IN-LIQ
           END-IF
           IF LNWL > 0
               MOVE LNWI TO WS-IN-LNW
           END-IF
           IF RISKL > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(RISKI))
                 TO WS-IN-RISK
           END-IF
           IF PEPL > 0
               MOVE FUNCTION UPPER-CASE(PEPI) TO WS-IN-PEP
           END-IF
           IF W9L > 0
               MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(W9I))
                 TO WS-IN-W9
           END-IF.

       2100-ENTER.
           PERFORM 2200-RECEIVE
           IF WS-IN-CLID NOT = SPACES
              AND WS-IN-CLID NOT = CC-CLIENT
               MOVE WS-IN-CLID TO CC-CLIENT
               MOVE SPACES TO CC-ACCOUNT
           ELSE
               IF WS-IN-OBJ NOT = SPACES OR WS-IN-RTOL NOT = SPACES
                  OR WS-IN-THOR NOT = SPACES OR WS-IN-LIQ NOT = SPACES
                  OR WS-IN-LNW NOT = SPACES OR WS-IN-RISK NOT = SPACES
                  OR WS-IN-PEP NOT = SPACES OR WS-IN-W9 NOT = SPACES
                   MOVE 'Y' TO WS-KEEP-ENTRY
                   MOVE 'CHANGES NOT SAVED - PRESS PF5 TO SAVE'
                     TO CC-MSG
               END-IF
           END-IF
           PERFORM 4000-READ-CLIENT
           PERFORM 5000-SEND.

       2300-SAVE.
           PERFORM 2200-RECEIVE
           IF WS-IN-CLID NOT = SPACES
              AND WS-IN-CLID NOT = CC-CLIENT
               MOVE WS-IN-CLID TO CC-CLIENT
               MOVE SPACES TO CC-ACCOUNT
               PERFORM 4000-READ-CLIENT
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           PERFORM 4000-READ-CLIENT
           IF WS-FOUND NOT = 'Y'
               IF CC-MSG = SPACES
                   MOVE 'ENTER A CLIENT ID FIRST' TO CC-MSG
               END-IF
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           IF WS-C-STATUS = 'CLOSED'
               MOVE 'CLIENT IS CLOSED - PROFILE NOT MAINTAINED'
                 TO CC-MSG
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           PERFORM 3000-VALIDATE
           IF CC-MSG NOT = SPACES
               MOVE 'Y' TO WS-KEEP-ENTRY
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           PERFORM 3200-COLLECT-CHANGES
           PERFORM 6000-WRITE
           IF WS-SQL-OK = 'Y'
               IF WS-CHG-N = 0
                   MOVE 'PROFILE REFRESHED (CLI-BR-024) - NO CHANGES'
                     TO CC-MSG
               ELSE
                   MOVE WS-ACCT-N TO WS-ACCT-ED
               MOVE WS-CHG-N TO WS-ED-RT
                   MOVE SPACES TO CC-MSG
                   STRING 'SAVED ' WS-ED-RT ' CHANGE(S), PROFILE '
                          'APPLIED TO ' WS-ACCT-ED ' ACCOUNT(S)'
                          DELIMITED BY SIZE INTO CC-MSG
               END-IF
               PERFORM 4000-READ-CLIENT
           ELSE
               MOVE WS-DB-ERR TO CC-MSG
               MOVE 'Y' TO WS-KEEP-ENTRY
           END-IF
           PERFORM 5000-SEND.

       2700-GOTO.
           PERFORM 4000-READ-CLIENT
           IF WS-FOUND NOT = 'Y'
               IF CC-MSG = SPACES
                   MOVE 'ENTER A CLIENT ID FIRST' TO CC-MSG
               END-IF
               PERFORM 5000-SEND
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO CC-STATE
           IF CC-STACK-N < 6
               ADD 1 TO CC-STACK-N
               MOVE 'CLIO0600' TO CC-STACK(CC-STACK-N)
           END-IF
           MOVE 'CLIO0600' TO CC-FROM-PGM
           EXEC CICS XCTL PROGRAM(WS-TARGET)
                COMMAREA(CLI-COMMAREA)
                LENGTH(LENGTH OF CLI-COMMAREA) END-EXEC.

      *----------------------------------------------------------------*
      * VALIDATION                                                     *
      *----------------------------------------------------------------*
       3000-VALIDATE.
           MOVE WS-P-OBJ  TO WS-N-OBJ
           MOVE WS-P-RTOL TO WS-N-RTOL
           MOVE WS-P-LIQ  TO WS-N-LIQ
           MOVE WS-P-LNW  TO WS-N-LNW
           MOVE WS-C-RISK TO WS-N-RISK
           MOVE WS-C-PEP  TO WS-N-PEP
           MOVE WS-C-W9   TO WS-N-W9
           MOVE 0 TO WS-O-THOR WS-N-THOR
           MOVE WS-P-THOR TO WS-O-THOR
           MOVE WS-O-THOR TO WS-N-THOR
           EVALUATE WS-IN-OBJ
             WHEN SPACES CONTINUE
             WHEN 'INCOME'       MOVE 'INCOME' TO WS-N-OBJ
             WHEN 'PRESERV'      MOVE 'PRESERVATION' TO WS-N-OBJ
             WHEN 'PRESERVATION' MOVE 'PRESERVATION' TO WS-N-OBJ
             WHEN 'BALANCED'     MOVE 'BALANCED' TO WS-N-OBJ
             WHEN 'GROWTH'       MOVE 'GROWTH' TO WS-N-OBJ
             WHEN 'SPECUL'       MOVE 'SPECULATIVE' TO WS-N-OBJ
             WHEN 'SPECULATIVE'  MOVE 'SPECULATIVE' TO WS-N-OBJ
             WHEN OTHER
               MOVE 'OBJECTIVE: INCOME PRESERV BALANCED GROWTH SPECUL'
                 TO CC-MSG
               EXIT PARAGRAPH
           END-EVALUATE
           IF WS-IN-RTOL NOT = SPACES
               IF WS-IN-RTOL >= '1' AND WS-IN-RTOL <= '5'
                  AND WS-IN-RTOL IS NUMERIC
                   MOVE WS-IN-RTOL TO WS-N-RTOL
               ELSE
                   MOVE 'RISK TOLERANCE MUST BE 1 TO 5' TO CC-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF WS-IN-THOR NOT = SPACES
               MOVE 'N' TO WS-THOR-OK
               IF WS-IN-THOR(1:1) IS NUMERIC
                  AND (WS-IN-THOR(2:1) IS NUMERIC
                       OR WS-IN-THOR(2:1) = SPACE)
                   MOVE 'Y' TO WS-THOR-OK
               END-IF
               IF WS-THOR-OK = 'Y'
                   IF FUNCTION NUMVAL(WS-IN-THOR) >= 1
                      AND FUNCTION NUMVAL(WS-IN-THOR) <= 50
                       MOVE WS-IN-THOR TO WS-N-THOR
                   ELSE
                       MOVE 'TIME HORIZON MUST BE 1 TO 50 YEARS'
                         TO CC-MSG
                       EXIT PARAGRAPH
                   END-IF
               ELSE
                   MOVE 'TIME HORIZON MUST BE 1 TO 50 YEARS' TO CC-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           EVALUATE WS-IN-LIQ
             WHEN SPACES CONTINUE
             WHEN 'LOW'  MOVE 'LOW' TO WS-N-LIQ
             WHEN 'MED'  MOVE 'MED' TO WS-N-LIQ
             WHEN 'HIGH' MOVE 'HIGH' TO WS-N-LIQ
             WHEN OTHER
               MOVE 'LIQUIDITY NEED MUST BE LOW, MED OR HIGH' TO CC-MSG
               EXIT PARAGRAPH
           END-EVALUATE
           IF WS-IN-LNW NOT = SPACES
               MOVE WS-IN-LNW TO WS-NUM-TXT
               PERFORM 3100-PARSE-AMOUNT
               IF WS-NUM-OK = 'Y'
                   MOVE WS-NUM-VAL TO WS-N-LNW
               ELSE
                   MOVE 'LIQUID NET WORTH MUST BE A NUMBER >= 0'
                     TO CC-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           EVALUATE WS-IN-RISK
             WHEN SPACES CONTINUE
             WHEN 'LOW'  MOVE 'LOW' TO WS-N-RISK
             WHEN 'MED'  MOVE 'MED' TO WS-N-RISK
             WHEN 'HIGH' MOVE 'HIGH' TO WS-N-RISK
             WHEN OTHER
               MOVE 'AML RISK RATING MUST BE LOW, MED OR HIGH'
                 TO CC-MSG
               EXIT PARAGRAPH
           END-EVALUATE
           IF WS-IN-PEP NOT = SPACES
               IF WS-IN-PEP = 'Y' OR WS-IN-PEP = 'N'
                   MOVE WS-IN-PEP TO WS-N-PEP
               ELSE
                   MOVE 'PEP FLAG MUST BE Y OR N' TO CC-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           EVALUATE WS-IN-W9
             WHEN SPACES CONTINUE
             WHEN 'CERT' MOVE 'CERT' TO WS-N-W9
             WHEN 'UNC'  MOVE 'UNC' TO WS-N-W9
             WHEN 'MISS' MOVE 'MISS' TO WS-N-W9
             WHEN 'EXMP' MOVE 'EXMP' TO WS-N-W9
             WHEN OTHER
               MOVE 'W-9 STATUS MUST BE CERT, UNC, MISS OR EXMP'
                 TO CC-MSG
               EXIT PARAGRAPH
           END-EVALUATE.

      *> AMOUNT: DIGITS, OPTIONAL COMMAS, OPTIONAL 2 DECIMALS, NO SIGN
       3100-PARSE-AMOUNT.
           MOVE 'Y' TO WS-NUM-OK
           MOVE SPACES TO WS-NUM-CLEAN
           MOVE 0 TO WS-K
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 15
               IF WS-NUM-TXT(WS-J:1) NOT = ','
                  AND WS-NUM-TXT(WS-J:1) NOT = SPACE
                   ADD 1 TO WS-K
                   MOVE WS-NUM-TXT(WS-J:1) TO WS-NUM-CLEAN(WS-K:1)
               END-IF
           END-PERFORM
           IF WS-K = 0
               MOVE 'N' TO WS-NUM-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-I
           INSPECT WS-NUM-CLEAN TALLYING WS-I FOR ALL '.'
           IF WS-I > 1
               MOVE 'N' TO WS-NUM-OK
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-K
               IF WS-NUM-CLEAN(WS-J:1) NOT NUMERIC
                  AND WS-NUM-CLEAN(WS-J:1) NOT = '.'
                   MOVE 'N' TO WS-NUM-OK
               END-IF
           END-PERFORM
           IF WS-NUM-OK = 'Y'
               COMPUTE WS-NUM-VAL = FUNCTION NUMVAL(WS-NUM-CLEAN)
               IF WS-NUM-VAL > 9999999999999.99
                   MOVE 'N' TO WS-NUM-OK
               END-IF
           END-IF.

       3200-COLLECT-CHANGES.
           MOVE 0 TO WS-CHG-N
           MOVE 'N' TO WS-PROF-CHG
           IF WS-N-OBJ NOT = WS-P-OBJ
               MOVE SPACES TO WS-CHG-LINE
               STRING 'OBJECTIVE ' FUNCTION TRIM(WS-P-OBJ) ' -> '
                      FUNCTION TRIM(WS-N-OBJ)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 3300-ADD-CHANGE
               MOVE 'Y' TO WS-PROF-CHG
           END-IF
           IF WS-N-RTOL NOT = WS-P-RTOL
               MOVE SPACES TO WS-CHG-LINE
               MOVE WS-P-RTOL TO WS-ED-RT
               MOVE WS-N-RTOL TO WS-ED-RT2
               STRING 'RISK TOLERANCE ' WS-ED-RT ' -> ' WS-ED-RT2
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 3300-ADD-CHANGE
               MOVE 'Y' TO WS-PROF-CHG
           END-IF
           IF WS-N-THOR NOT = WS-O-THOR
               MOVE SPACES TO WS-CHG-LINE
               MOVE WS-O-THOR TO WS-ED-TH
               MOVE WS-N-THOR TO WS-ED-TH2
               STRING 'TIME HORIZON ' WS-ED-TH ' -> ' WS-ED-TH2 ' Y'
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 3300-ADD-CHANGE
               MOVE 'Y' TO WS-PROF-CHG
           END-IF
           IF WS-N-LIQ NOT = WS-P-LIQ
               MOVE SPACES TO WS-CHG-LINE
               STRING 'LIQUIDITY NEED ' FUNCTION TRIM(WS-P-LIQ)
                      ' -> ' FUNCTION TRIM(WS-N-LIQ)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 3300-ADD-CHANGE
               MOVE 'Y' TO WS-PROF-CHG
           END-IF
           IF WS-N-LNW NOT = WS-P-LNW
               MOVE SPACES TO WS-CHG-LINE
               MOVE WS-P-LNW TO WS-ED-OLD
               MOVE WS-N-LNW TO WS-ED-NEW
               STRING 'LIQUID NET WORTH ' FUNCTION TRIM(WS-ED-OLD)
                      ' -> ' FUNCTION TRIM(WS-ED-NEW)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 3300-ADD-CHANGE
               MOVE 'Y' TO WS-PROF-CHG
           END-IF
           IF WS-N-RISK NOT = WS-C-RISK
               MOVE SPACES TO WS-CHG-LINE
               STRING 'AML RISK ' FUNCTION TRIM(WS-C-RISK) ' -> '
                      FUNCTION TRIM(WS-N-RISK)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 3300-ADD-CHANGE
           END-IF
           IF WS-N-PEP NOT = WS-C-PEP
               MOVE SPACES TO WS-CHG-LINE
               STRING 'PEP FLAG ' WS-C-PEP ' -> ' WS-N-PEP
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 3300-ADD-CHANGE
           END-IF
           IF WS-N-W9 NOT = WS-C-W9
               MOVE SPACES TO WS-CHG-LINE
               STRING 'W-9 STATUS ' FUNCTION TRIM(WS-C-W9) ' -> '
                      FUNCTION TRIM(WS-N-W9)
                      DELIMITED BY SIZE INTO WS-CHG-LINE
               PERFORM 3300-ADD-CHANGE
           END-IF.

       3300-ADD-CHANGE.
           IF WS-CHG-N < 8
               ADD 1 TO WS-CHG-N
               MOVE WS-CHG-LINE TO WS-CHG(WS-CHG-N)
           END-IF.

      *----------------------------------------------------------------*
      * READ CLIENT, PROFILE, EVENTS                                   *
      *----------------------------------------------------------------*
       4000-READ-CLIENT.
           MOVE 'N' TO WS-FOUND WS-P-FOUND
           MOVE 0 TO WS-EVT-N
           IF CC-CLIENT = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COALESCE(NAME, ' '), COALESCE(STATUS, ' '),
                      COALESCE(RISK_RATING, ' '),
                      COALESCE(PEP_FLAG, ' '),
                      COALESCE(CIP_STATUS, ' '),
                      COALESCE(W9_STATUS, ' ')
                 INTO :WS-C-NAME, :WS-C-STATUS, :WS-C-RISK,
                      :WS-C-PEP, :WS-C-CIP, :WS-C-W9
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
           MOVE SPACES TO WS-P-OBJ WS-P-LIQ
           MOVE 0 TO WS-P-RTOL WS-P-LNW WS-P-THOR
           EXEC SQL
               SELECT COALESCE(OBJECTIVE, ' '),
                      COALESCE(RISK_TOLERANCE, 0),
                      CASE WHEN TRIM(COALESCE(TIME_HORIZON,
                           CHR(32))) = CHR(32) THEN 0
                           ELSE CAST(TRIM(TIME_HORIZON) AS INTEGER)
                      END,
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
           MOVE SPACES TO WS-P-DATE
           EXEC SQL
               SELECT COALESCE(CAST(MAX(PROFILE_DATE) AS CHAR(10)),
                               ' ')
                 INTO :WS-P-DATE
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = :CC-CLIENT
           END-EXEC
           IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
               PERFORM 8900-SQL-ERROR
           END-IF
           PERFORM 8300-DECLARE-EVT
           EXEC SQL OPEN CEVT6 END-EXEC
           MOVE 'N' TO WS-EVT-EOF
           PERFORM UNTIL WS-EVT-EOF = 'Y' OR WS-SQL-OK = 'N'
               PERFORM 8400-FETCH-EVT
           END-PERFORM
           EXEC SQL CLOSE CEVT6 END-EXEC
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO CC-MSG
           END-IF.

      *----------------------------------------------------------------*
      * WRITE                                                          *
      *----------------------------------------------------------------*
       6000-WRITE.
           MOVE 'Y' TO WS-SQL-OK
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               EXIT PARAGRAPH
           END-IF
           IF WS-P-FOUND = 'Y'
               EXEC SQL
                   UPDATE WCL_CLI.CLI_INVEST_PROFILE
                      SET OBJECTIVE = :WS-N-OBJ,
                          RISK_TOLERANCE = :WS-N-RTOL,
                          TIME_HORIZON = CAST(:WS-N-THOR AS VARCHAR),
                          LIQUIDITY_NEED = :WS-N-LIQ,
                          LIQUID_NET_WORTH = :WS-N-LNW,
                          UPD_TS = CURRENT_TIMESTAMP,
                          UPD_SEQ = UPD_SEQ + 1
                    WHERE INVEST_PROFILE_ID = :CC-CLIENT
               END-EXEC
           ELSE
               EXEC SQL
                   INSERT INTO WCL_CLI.CLI_INVEST_PROFILE
                       (INVEST_PROFILE_ID, OBJECTIVE, RISK_TOLERANCE,
                        TIME_HORIZON, LIQUIDITY_NEED, LIQUID_NET_WORTH,
                        UPD_TS, UPD_SEQ)
                   VALUES (:CC-CLIENT, :WS-N-OBJ, :WS-N-RTOL,
                           CAST(:WS-N-THOR AS VARCHAR), :WS-N-LIQ,
                           :WS-N-LNW, CURRENT_TIMESTAMP, 1)
               END-EXEC
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-ACCT-N
           EXEC SQL
               UPDATE WCL_CLI.CLI_ACCOUNT
                  SET OBJECTIVE = :WS-N-OBJ,
                      RISK_TOLERANCE = :WS-N-RTOL,
                      TIME_HORIZON = :WS-N-THOR,
                      LIQUIDITY_NEED = :WS-N-LIQ,
                      PROFILE_DATE = CURRENT_DATE,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE CLIENT_ID = :CC-CLIENT
                  AND STATUS NOT IN ('CLOSED')
           END-EXEC
           IF SQLCODE = 0 OR SQLCODE = 100
               CONTINUE
           ELSE
               PERFORM 8900-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT COUNT(*)
                 INTO :WS-ACCT-N
                 FROM WCL_CLI.CLI_ACCOUNT
                WHERE CLIENT_ID = :CC-CLIENT
                  AND STATUS NOT IN ('CLOSED')
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           IF WS-N-RISK NOT = WS-C-RISK OR WS-N-PEP NOT = WS-C-PEP
              OR WS-N-W9 NOT = WS-C-W9
               EXEC SQL
                   UPDATE WCL_CLI.CLI_CLIENT
                      SET RISK_RATING = :WS-N-RISK,
                          PEP_FLAG = :WS-N-PEP,
                          W9_STATUS = :WS-N-W9,
                          UPD_TS = CURRENT_TIMESTAMP,
                          UPD_SEQ = UPD_SEQ + 1
                    WHERE CLIENT_ID = :CC-CLIENT
               END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 8900-SQL-ERROR
                   EXIT PARAGRAPH
               END-IF
           END-IF
           PERFORM 6100-BUILD-EVENT
           EXEC SQL
               INSERT INTO WCL_CLI.CLI_KYC_EVENT
                   (KYC_EVENT_ID, PAYLOAD, UPD_TS, UPD_SEQ)
               VALUES (:WS-EVT-ID, CAST(:WS-JSON AS JSONB),
                       CURRENT_TIMESTAMP, 1)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           EXEC SQL COMMIT END-EXEC.

       6100-BUILD-EVENT.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO WS-EVT-ID
           STRING 'K6' WS-NOW(3:14) WS-TASKN(4:4)
                  DELIMITED BY SIZE INTO WS-EVT-ID
           MOVE SPACES TO WS-JSON
           MOVE 1 TO WS-JSON-LEN
           STRING '{"client_id":"' FUNCTION TRIM(CC-CLIENT)
                  '","type":"PROFILE_KYC","user":"'
                  FUNCTION TRIM(WS-USERID) '","changes":['
                  DELIMITED BY SIZE INTO WS-JSON
                  WITH POINTER WS-JSON-LEN
           END-STRING
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CHG-N
               IF WS-I > 1
                   STRING ',' DELIMITED BY SIZE INTO WS-JSON
                          WITH POINTER WS-JSON-LEN
                   END-STRING
               END-IF
               STRING '"' FUNCTION TRIM(WS-CHG(WS-I)) '"'
                      DELIMITED BY SIZE INTO WS-JSON
                      WITH POINTER WS-JSON-LEN
               END-STRING
           END-PERFORM
           STRING ']}' DELIMITED BY SIZE INTO WS-JSON
                  WITH POINTER WS-JSON-LEN
           END-STRING.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO CLIM06AO
           MOVE WS-USERID TO USERIDO
           MOVE CC-CLIENT TO CLIDO
           IF WS-FOUND = 'Y'
               MOVE WS-C-NAME TO CNAMEO
               MOVE WS-C-STATUS TO STATO
               MOVE WS-C-CIP TO CIPO
               MOVE WS-P-DATE TO PDATEO
               MOVE WS-P-OBJ TO OBJO
               IF WS-P-FOUND = 'Y'
                   MOVE WS-P-RTOL TO WS-ED-RT
                   MOVE WS-ED-RT TO RTOLO
                   IF WS-P-THOR > 0
                       MOVE WS-P-THOR TO WS-ED-TH2
                       MOVE WS-ED-TH2 TO THORO
                   END-IF
                   MOVE WS-P-LIQ TO LIQO
                   MOVE WS-P-LNW TO WS-ED-OLD
                   MOVE WS-ED-OLD TO LNWO
               END-IF
               MOVE WS-C-RISK TO RISKO
               MOVE WS-C-PEP TO PEPO
               MOVE WS-C-W9 TO W9O
               IF WS-KEEP-ENTRY = 'Y'
                   IF WS-IN-OBJ NOT = SPACES
                       MOVE WS-IN-OBJ TO OBJO
                   END-IF
                   IF WS-IN-RTOL NOT = SPACES
                       MOVE WS-IN-RTOL TO RTOLO
                   END-IF
                   IF WS-IN-THOR NOT = SPACES
                       MOVE WS-IN-THOR TO THORO
                   END-IF
                   IF WS-IN-LIQ NOT = SPACES
                       MOVE WS-IN-LIQ TO LIQO
                   END-IF
                   IF WS-IN-LNW NOT = SPACES
                       MOVE WS-IN-LNW TO LNWO
                   END-IF
                   IF WS-IN-RISK NOT = SPACES
                       MOVE WS-IN-RISK TO RISKO
                   END-IF
                   IF WS-IN-PEP NOT = SPACES
                       MOVE WS-IN-PEP TO PEPO
                   END-IF
                   IF WS-IN-W9 NOT = SPACES
                       MOVE WS-IN-W9 TO W9O
                   END-IF
               END-IF
               IF WS-CHG-N > 0
                   MOVE 'CHANGES SAVED' TO CHDRO
                   PERFORM VARYING WS-I FROM 1 BY 1
                           UNTIL WS-I > WS-CHG-N OR WS-I > 4
                       MOVE WS-CHG(WS-I) TO WS-CHG-LINE
                       PERFORM 5300-PUT-LINE
                   END-PERFORM
               ELSE
                   MOVE 'RECENT PROFILE / KYC EVENTS' TO CHDRO
                   PERFORM VARYING WS-I FROM 1 BY 1
                           UNTIL WS-I > WS-EVT-N
                       MOVE WS-EVT(WS-I) TO WS-CHG-LINE
                       PERFORM 5300-PUT-LINE
                   END-PERFORM
               END-IF
           END-IF
           MOVE CC-MSG TO MSGO
           MOVE SPACES TO CC-MSG
           MOVE 'ENTER=CLNT PF5=SAVE PF4=ACCOUNTS PF2=SUMMARY PF3=BACK'
             TO KEYSO
           EXEC CICS SEND MAP('CLIM06A') MAPSET('CLIM0600') ERASE
           END-EXEC.

       5300-PUT-LINE.
           EVALUATE WS-I
             WHEN 1 MOVE WS-CHG-LINE TO CLIN01O
             WHEN 2 MOVE WS-CHG-LINE TO CLIN02O
             WHEN 3 MOVE WS-CHG-LINE TO CLIN03O
             WHEN 4 MOVE WS-CHG-LINE TO CLIN04O
           END-EVALUATE.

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

       8300-DECLARE-EVT.
           IF WS-XC6-EVT-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-CLIO0600-CEVT6
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-CLIO0600-CEVT6
           END-IF
           EXEC SQL
               DECLARE CEVT6 CURSOR FOR
               SELECT LEFT(CAST(UPD_TS AS CHAR(16))
                      || CHR(32)
                      || RPAD(COALESCE(PAYLOAD ->> CAST(
                           CHR(117) || CHR(115) || CHR(101) ||
                           CHR(114) AS TEXT), CHR(32)), 8, CHR(32))
                      || CHR(32)
                      || COALESCE(CAST(PAYLOAD -> CAST(
                           CHR(99) || CHR(104) || CHR(97) ||
                           CHR(110) || CHR(103) || CHR(101) ||
                           CHR(115) AS TEXT) AS TEXT), CHR(32)), 76)
                 FROM WCL_CLI.CLI_KYC_EVENT
                WHERE PAYLOAD ->> 'client_id' = :CC-CLIENT
                ORDER BY UPD_TS DESC, KYC_EVENT_ID DESC
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-XC6-EVT-DECL
           END-IF.

       8400-FETCH-EVT.
           EXEC SQL
               FETCH CEVT6 INTO :WS-G-EVT
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-EVT-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-EVT-EOF
             WHEN WS-EVT-N >= 4
               MOVE 'Y' TO WS-EVT-EOF
             WHEN OTHER
               ADD 1 TO WS-EVT-N
               MOVE WS-G-EVT TO WS-EVT(WS-EVT-N)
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
