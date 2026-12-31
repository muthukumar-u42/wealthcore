      *================================================================*
      * ADVO0400 - PAYOUT GRID MAINTENANCE AD04 (MAP ADVM04A)          *
      * FINANCE MAKER-CHECKER. ACTION I INQUIRE, S SUBMIT, A APPROVE,  *
      * R REJECT. THE LIVE GRID IS WCL.ADV.GRID.KSDS. A SUBMIT STORES  *
      * THE PROPOSED GRID IN WCL_ADV.ADV_GRID AND DOES NOT CHANGE THE  *
      * LIVE GRID. APPROVAL BY A DIFFERENT USER WITH ROLE FIN-CTL      *
      * REWRITES THE LIVE GRID. THE MAKER ROLE IS ADV-ADM.             *
      * SEC-MC-01: CHECKER MUST BE A DIFFERENT USER FROM THE MAKER.    *
      * PF3 RETURNS TO ADVISOR INQUIRY ADVO0100.                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVO0400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT GRID-FILE ASSIGN TO ADVGRID
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS GR-GRID-ID FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  GRID-FILE.
       COPY ADVCGRID.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       COPY ADVCOMM.
       COPY ADVM0400.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-SQL-OK                    PIC X(1) VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
       01  WS-FS                        PIC XX.
       01  WS-WORK                      PIC X(120).
       01  WS-PATH                      PIC X(160).
       01  WS-IN-DESC                   PIC X(30).
       01  WS-IN-TCNT                   PIC X(1).
       01  WS-IN-TF.
           05  WS-IN-TFI                PIC X(12) OCCURS 6.
       01  WS-IN-TR.
           05  WS-IN-TRI                PIC X(8) OCCURS 6.
       01  WS-IN-STL                    PIC X(10).
       01  WS-IN-STR                    PIC X(8).
       01  WS-IN-HDP                    PIC X(10).
       01  WS-IN-HR                     PIC X(8).
       01  WS-IN-GUAR                   PIC X(8).
       01  WS-IN-DTH                    PIC X(12).
       01  WS-IN-DP                     PIC X(8).
       01  WS-GRID                      PIC X(10) VALUE SPACES.
       01  WS-ACT                       PIC X(1) VALUE SPACES.
       01  WS-ROLE                      PIC X(8) VALUE SPACES.
       01  WS-DESC                      PIC X(30) VALUE SPACES.
       01  WS-TCNT                      PIC 9(1) VALUE 0.
       01  WS-TIER.
           05  WS-TF                    PIC S9(11)V99 OCCURS 6.
           05  WS-TR                    PIC S9(1)V9(4) OCCURS 6.
       01  WS-STL                       PIC S9(7)V99.
       01  WS-STR                       PIC S9(1)V9(4).
       01  WS-HDP                       PIC S9(3)V9(4).
       01  WS-HR                        PIC S9(1)V9(4).
       01  WS-GUAR                      PIC S9(1)V9(4).
       01  WS-DTH                       PIC S9(9)V99.
       01  WS-DP                        PIC S9(1)V9(4).
       01  WS-FOUND                     PIC X(1).
       01  WS-PEND                      PIC X(1).
       01  WS-PSTAT                     PIC X(10).
       01  WS-MAKER                     PIC X(8).
       01  WS-IDX                       PIC 9(1).
       01  WS-NUM                       PIC S9(11)V9(4).
       01  WS-TXT                       PIC X(900).
       01  WS-EFLOOR                    PIC ZZZZZZZZ9.99.
       01  WS-ERATE                     PIC 9.9(4).
       01  WS-EPCT                      PIC ZZ9.9(4).
       01  WS-H-GRID                    PIC X(10).
       01  WS-H-PAYLOAD                 PIC X(900).
       01  WS-H-STAT                    PIC X(10).
       01  WS-H-MAKER                   PIC X(8).
       01  WS-H-DESC                    PIC X(30).
       01  WS-H-VAL                     PIC X(20).
       01  WS-H-KEY                     PIC X(8).
       01  WS-KEY                       PIC X(8).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
               INITIALIZE ADV-COMMAREA
               SET AC-VALID TO TRUE
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO ADV-COMMAREA
               IF NOT AC-VALID
                   EXEC CICS ABEND ABCODE('ACA1') END-EXEC
               END-IF
           END-IF
           IF AC-FROM-PGM NOT = 'ADVO0400'
               MOVE 'ENTER GRID ID AND ACTION I S A R'
                 TO AC-MSG
               PERFORM 5000-SEND
           ELSE
               MOVE AC-GGRID TO WS-GRID
               MOVE AC-GACT TO WS-ACT
               MOVE AC-GROLE TO WS-ROLE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ADVO0400' TO AC-FROM-PGM
           EXEC CICS RETURN TRANSID('AD04')
                COMMAREA(ADV-COMMAREA) LENGTH(LENGTH OF ADV-COMMAREA)
           END-EXEC.
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE 'ADVO0400' TO AC-FROM-PGM
               EXEC CICS XCTL PROGRAM('ADVO0100')
                    COMMAREA(ADV-COMMAREA)
                    LENGTH(LENGTH OF ADV-COMMAREA) END-EXEC
             WHEN DFHENTER
             WHEN DFHPF5
               PERFORM 2100-RECEIVE
               PERFORM 3000-ACTION
               PERFORM 5000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF5 PF3' TO AC-MSG
               PERFORM 5000-SEND
           END-EVALUATE.
       2100-RECEIVE.
           EXEC CICS RECEIVE MAP('ADVM04A') MAPSET('ADVM0400')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           INSPECT GRIDI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT ACTI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT ROLEI REPLACING ALL LOW-VALUES BY SPACES
           IF FUNCTION TRIM(GRIDI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(GRIDI) TO WS-GRID
           END-IF
           IF FUNCTION TRIM(ACTI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ACTI) TO WS-ACT
           END-IF
           IF FUNCTION TRIM(ROLEI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ROLEI) TO WS-ROLE
           END-IF
           INSPECT DESCI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT TCNTI REPLACING ALL LOW-VALUES BY SPACES
           MOVE DESCI TO WS-IN-DESC
           MOVE TCNTI TO WS-IN-TCNT
           MOVE T1FI TO WS-IN-TFI(1)
           MOVE T1RI TO WS-IN-TRI(1)
           MOVE T2FI TO WS-IN-TFI(2)
           MOVE T2RI TO WS-IN-TRI(2)
           MOVE T3FI TO WS-IN-TFI(3)
           MOVE T3RI TO WS-IN-TRI(3)
           MOVE T4FI TO WS-IN-TFI(4)
           MOVE T4RI TO WS-IN-TRI(4)
           MOVE T5FI TO WS-IN-TFI(5)
           MOVE T5RI TO WS-IN-TRI(5)
           MOVE T6FI TO WS-IN-TFI(6)
           MOVE T6RI TO WS-IN-TRI(6)
           MOVE STLI TO WS-IN-STL
           MOVE STRI TO WS-IN-STR
           MOVE HDPI TO WS-IN-HDP
           MOVE HRI TO WS-IN-HR
           MOVE GUARI TO WS-IN-GUAR
           MOVE DTHI TO WS-IN-DTH
           MOVE DPI TO WS-IN-DP
           INSPECT WS-IN-DESC REPLACING ALL LOW-VALUES BY SPACES
           INSPECT WS-IN-TCNT REPLACING ALL LOW-VALUES BY SPACES.
       3000-ACTION.
           IF WS-GRID = SPACES
               MOVE 'GRID ID REQUIRED' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF EIBAID = DFHENTER
               IF WS-ACT = SPACES OR WS-ACT = 'I'
                   MOVE 'I' TO WS-ACT
               ELSE
                   MOVE 'PRESS PF5 TO SUBMIT, APPROVE OR REJECT'
                     TO AC-MSG
                   EXIT PARAGRAPH
               END-IF
           END-IF
           EVALUATE WS-ACT
             WHEN 'I'
               PERFORM 3100-INQUIRE
             WHEN 'S'
               PERFORM 3200-SUBMIT
             WHEN 'A'
               PERFORM 3400-APPROVE
             WHEN 'R'
               PERFORM 3500-REJECT
             WHEN OTHER
               MOVE 'ACTION MUST BE I, S, A OR R' TO AC-MSG
           END-EVALUATE.
       3100-INQUIRE.
           PERFORM 6000-READ-GRID
           IF WS-FOUND NOT = 'Y'
               MOVE 'GRID NOT FOUND' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 6200-FROM-GRID
           PERFORM 7000-READ-PENDING
           IF WS-PEND = 'Y'
               PERFORM 7200-FROM-PENDING
               MOVE 'PENDING CHANGE SHOWN - CHECKER APPROVES'
                 TO AC-MSG
           ELSE
               MOVE 'GRID FOUND' TO AC-MSG
           END-IF.
       6000-READ-GRID.
           MOVE 'N' TO WS-FOUND
           PERFORM 6100-OPEN-GRID
           IF WS-FS NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-GRID TO GR-GRID-ID
           READ GRID-FILE
           IF WS-FS = '00'
               MOVE 'Y' TO WS-FOUND
           END-IF
           CLOSE GRID-FILE.
       6100-OPEN-GRID.
           DISPLAY 'WC_WORK' UPON ENVIRONMENT-NAME
           ACCEPT WS-WORK FROM ENVIRONMENT-VALUE
           IF WS-WORK = SPACES
               MOVE 'work' TO WS-WORK
           END-IF
           MOVE SPACES TO WS-PATH
           STRING FUNCTION TRIM(WS-WORK)
                  '/data/WCL.ADV.GRID.KSDS'
               DELIMITED BY SIZE INTO WS-PATH
           SET ENVIRONMENT 'DD_ADVGRID' TO WS-PATH
           OPEN INPUT GRID-FILE.
       6200-FROM-GRID.
           MOVE GR-DESCRIPTION TO WS-DESC
           MOVE GR-TIER-CNT TO WS-TCNT
           PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 6
               MOVE GR-TIER-FLOOR(WS-IDX) TO WS-TF(WS-IDX)
               MOVE GR-TIER-RATE(WS-IDX) TO WS-TR(WS-IDX)
           END-PERFORM
           MOVE GR-SMALL-TICKET-LIMIT TO WS-STL
           MOVE GR-SMALL-TICKET-RATE TO WS-STR
           MOVE GR-HAIRCUT-DISC-PCT TO WS-HDP
           MOVE GR-HAIRCUT-RATE TO WS-HR
           MOVE GR-GUARANTEE-RATE TO WS-GUAR
           MOVE GR-DEFER-THRESHOLD TO WS-DTH
           MOVE GR-DEFER-PCT TO WS-DP.
       7000-READ-PENDING.
           MOVE 'N' TO WS-PEND
           MOVE SPACES TO WS-PSTAT WS-MAKER
           PERFORM 8000-CONNECT
           IF WS-CONNECTED NOT = 'Y'
               MOVE WS-DB-ERR TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-GRID TO WS-H-GRID
           MOVE SPACES TO WS-H-STAT WS-H-MAKER WS-H-PAYLOAD
           EXEC SQL
               SELECT COALESCE(JSONB_EXTRACT_PATH_TEXT(
                          PAYLOAD, 'status'), ' '),
                      COALESCE(JSONB_EXTRACT_PATH_TEXT(
                          PAYLOAD, 'maker'), ' '),
                      COALESCE(PAYLOAD::TEXT, ' ')
                 INTO :WS-H-STAT, :WS-H-MAKER, :WS-H-PAYLOAD
                 FROM WCL_ADV.ADV_GRID
                WHERE GRID_ID = TRIM(:WS-H-GRID)
           END-EXEC
           IF SQLCODE = 0
               MOVE FUNCTION TRIM(WS-H-STAT) TO WS-PSTAT
               MOVE WS-H-MAKER TO WS-MAKER
               IF WS-PSTAT = 'PENDING'
                   MOVE 'Y' TO WS-PEND
               END-IF
               EXEC SQL COMMIT END-EXEC
           ELSE
               IF SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
                   MOVE WS-DB-ERR TO AC-MSG
               ELSE
                   EXEC SQL COMMIT END-EXEC
               END-IF
           END-IF.
       3200-SUBMIT.
           IF FUNCTION TRIM(WS-ROLE) NOT = 'ADV-ADM'
               MOVE '1403 MAKER ROLE MUST BE ADV-ADM' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 6000-READ-GRID
           IF WS-FOUND NOT = 'Y'
               MOVE 'GRID NOT FOUND' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 6200-FROM-GRID
           PERFORM 7000-READ-PENDING
           IF WS-PEND = 'Y'
               MOVE '1409 GRID CHANGE ALREADY PENDING' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 3300-OVERLAY
           IF WS-SQL-OK NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           PERFORM 3600-VALIDATE
           IF WS-SQL-OK NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           PERFORM 3700-BUILD-PAYLOAD
           PERFORM 3800-SAVE-PENDING
           IF WS-SQL-OK = 'Y'
               MOVE 'PENDING' TO WS-PSTAT
               MOVE WS-USERID TO WS-MAKER
               MOVE 'SUBMITTED - PENDING FIN-CTL CHECKER' TO AC-MSG
           END-IF.
       3300-OVERLAY.
           MOVE 'Y' TO WS-SQL-OK
           IF FUNCTION TRIM(WS-IN-DESC) NOT = SPACES
               MOVE WS-IN-DESC TO WS-DESC
           END-IF
           IF FUNCTION TRIM(WS-IN-TCNT) NOT = SPACES
               IF WS-IN-TCNT NOT NUMERIC
                   MOVE 'N' TO WS-SQL-OK
                   MOVE 'TIER COUNT MUST BE 1 TO 6' TO AC-MSG
                   EXIT PARAGRAPH
               END-IF
               MOVE WS-IN-TCNT TO WS-TCNT
           END-IF
           PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 6
               IF FUNCTION TRIM(WS-IN-TFI(WS-IDX)) NOT = SPACES
                   COMPUTE WS-TF(WS-IDX) =
                       FUNCTION NUMVAL(WS-IN-TFI(WS-IDX))
               END-IF
               IF FUNCTION TRIM(WS-IN-TRI(WS-IDX)) NOT = SPACES
                   COMPUTE WS-TR(WS-IDX) =
                       FUNCTION NUMVAL(WS-IN-TRI(WS-IDX))
               END-IF
           END-PERFORM
           IF FUNCTION TRIM(WS-IN-STL) NOT = SPACES
               COMPUTE WS-STL = FUNCTION NUMVAL(WS-IN-STL)
           END-IF
           IF FUNCTION TRIM(WS-IN-STR) NOT = SPACES
               COMPUTE WS-STR = FUNCTION NUMVAL(WS-IN-STR)
           END-IF
           IF FUNCTION TRIM(WS-IN-HDP) NOT = SPACES
               COMPUTE WS-HDP = FUNCTION NUMVAL(WS-IN-HDP)
           END-IF
           IF FUNCTION TRIM(WS-IN-HR) NOT = SPACES
               COMPUTE WS-HR = FUNCTION NUMVAL(WS-IN-HR)
           END-IF
           IF FUNCTION TRIM(WS-IN-GUAR) NOT = SPACES
               COMPUTE WS-GUAR = FUNCTION NUMVAL(WS-IN-GUAR)
           END-IF
           IF FUNCTION TRIM(WS-IN-DTH) NOT = SPACES
               COMPUTE WS-DTH = FUNCTION NUMVAL(WS-IN-DTH)
           END-IF
           IF FUNCTION TRIM(WS-IN-DP) NOT = SPACES
               COMPUTE WS-DP = FUNCTION NUMVAL(WS-IN-DP)
           END-IF.
       3600-VALIDATE.
           MOVE 'Y' TO WS-SQL-OK
           IF WS-TCNT < 1 OR WS-TCNT > 6
               MOVE 'N' TO WS-SQL-OK
               MOVE 'TIER COUNT MUST BE 1 TO 6' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-IDX FROM 1 BY 1
                   UNTIL WS-IDX > WS-TCNT
               IF WS-TR(WS-IDX) < 0 OR WS-TR(WS-IDX) > 1
                   MOVE 'N' TO WS-SQL-OK
                   MOVE 'TIER RATE MUST BE BETWEEN 0 AND 1'
                     TO AC-MSG
               END-IF
               IF WS-IDX > 1
                   IF WS-TF(WS-IDX) < WS-TF(WS-IDX - 1)
                       MOVE 'N' TO WS-SQL-OK
                       MOVE 'TIER FLOORS MUST NOT DECREASE'
                         TO AC-MSG
                   END-IF
               END-IF
           END-PERFORM
           IF WS-GUAR < 0 OR WS-GUAR > 1
               MOVE 'N' TO WS-SQL-OK
               MOVE 'GUARANTEE RATE MUST BE BETWEEN 0 AND 1'
                 TO AC-MSG
           END-IF.
       3700-BUILD-PAYLOAD.
           MOVE SPACES TO WS-H-PAYLOAD
           MOVE WS-TCNT TO WS-TXT
           STRING '{"status":"PENDING","maker":"'
                  FUNCTION TRIM(WS-USERID)
                  '","desc":"'
                  FUNCTION TRIM(WS-DESC)
                  '","tcnt":"' WS-TCNT '"'
               DELIMITED BY SIZE INTO WS-H-PAYLOAD
           END-STRING
           PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 6
               PERFORM 3710-APPEND-TIER
           END-PERFORM
           MOVE WS-STL TO WS-EFLOOR
           PERFORM 3720-APP-STL
           MOVE WS-STR TO WS-ERATE
           PERFORM 3720-APP-STR
           MOVE WS-HDP TO WS-EPCT
           PERFORM 3720-APP-HDP
           MOVE WS-HR TO WS-ERATE
           PERFORM 3720-APP-HR
           MOVE WS-GUAR TO WS-ERATE
           PERFORM 3720-APP-GUAR
           MOVE WS-DTH TO WS-EFLOOR
           PERFORM 3720-APP-DTH
           MOVE WS-DP TO WS-ERATE
           PERFORM 3720-APP-DP.
       3710-APPEND-TIER.
           MOVE WS-TF(WS-IDX) TO WS-EFLOOR
           MOVE WS-TR(WS-IDX) TO WS-ERATE
           MOVE SPACES TO WS-TXT
           STRING FUNCTION TRIM(WS-H-PAYLOAD)
                  ',"t' WS-IDX 'f":"'
                  FUNCTION TRIM(WS-EFLOOR) '"'
                  ',"t' WS-IDX 'r":"'
                  FUNCTION TRIM(WS-ERATE) '"'
               DELIMITED BY SIZE INTO WS-TXT
           END-STRING
           MOVE WS-TXT TO WS-H-PAYLOAD.
       3720-APP-STL.
           MOVE SPACES TO WS-TXT
           STRING FUNCTION TRIM(WS-H-PAYLOAD)
                  ',"stl":"' FUNCTION TRIM(WS-EFLOOR) '"'
               DELIMITED BY SIZE INTO WS-TXT
           MOVE WS-TXT TO WS-H-PAYLOAD.
       3720-APP-STR.
           MOVE SPACES TO WS-TXT
           STRING FUNCTION TRIM(WS-H-PAYLOAD)
                  ',"str":"' FUNCTION TRIM(WS-ERATE) '"'
               DELIMITED BY SIZE INTO WS-TXT
           MOVE WS-TXT TO WS-H-PAYLOAD.
       3720-APP-HDP.
           MOVE SPACES TO WS-TXT
           STRING FUNCTION TRIM(WS-H-PAYLOAD)
                  ',"hdp":"' FUNCTION TRIM(WS-EPCT) '"'
               DELIMITED BY SIZE INTO WS-TXT
           MOVE WS-TXT TO WS-H-PAYLOAD.
       3720-APP-HR.
           MOVE SPACES TO WS-TXT
           STRING FUNCTION TRIM(WS-H-PAYLOAD)
                  ',"hr":"' FUNCTION TRIM(WS-ERATE) '"'
               DELIMITED BY SIZE INTO WS-TXT
           MOVE WS-TXT TO WS-H-PAYLOAD.
       3720-APP-GUAR.
           MOVE SPACES TO WS-TXT
           STRING FUNCTION TRIM(WS-H-PAYLOAD)
                  ',"guar":"' FUNCTION TRIM(WS-ERATE) '"'
               DELIMITED BY SIZE INTO WS-TXT
           MOVE WS-TXT TO WS-H-PAYLOAD.
       3720-APP-DTH.
           MOVE SPACES TO WS-TXT
           STRING FUNCTION TRIM(WS-H-PAYLOAD)
                  ',"dth":"' FUNCTION TRIM(WS-EFLOOR) '"'
               DELIMITED BY SIZE INTO WS-TXT
           MOVE WS-TXT TO WS-H-PAYLOAD.
       3720-APP-DP.
           MOVE SPACES TO WS-TXT
           STRING FUNCTION TRIM(WS-H-PAYLOAD)
                  ',"dp":"' FUNCTION TRIM(WS-ERATE) '"}'
               DELIMITED BY SIZE INTO WS-TXT
           MOVE WS-TXT TO WS-H-PAYLOAD.
       3800-SAVE-PENDING.
           MOVE 'Y' TO WS-SQL-OK
           PERFORM 8000-CONNECT
           IF WS-CONNECTED NOT = 'Y'
               MOVE 'N' TO WS-SQL-OK
               MOVE WS-DB-ERR TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-GRID TO WS-H-GRID
           EXEC SQL
               INSERT INTO WCL_ADV.ADV_GRID (GRID_ID, PAYLOAD)
               VALUES (TRIM(:WS-H-GRID),
                       CAST(:WS-H-PAYLOAD AS JSONB))
               ON CONFLICT (GRID_ID) DO UPDATE
                  SET PAYLOAD = EXCLUDED.PAYLOAD,
                      UPD_TS = NOW()
           END-EXEC
           IF SQLCODE = 0
               EXEC SQL COMMIT END-EXEC
           ELSE
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO AC-MSG
           END-IF.
       7200-FROM-PENDING.
           PERFORM 7210-GET-DESC
           MOVE 'tcnt' TO WS-KEY
           PERFORM 7300-GET-KEY
           IF FUNCTION TRIM(WS-H-VAL) NOT = SPACES
               MOVE WS-H-VAL(1:1) TO WS-TCNT
           END-IF
           PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 6
               MOVE SPACES TO WS-KEY
               STRING 't' WS-IDX 'f' DELIMITED BY SIZE INTO WS-KEY
               PERFORM 7300-GET-KEY
               IF FUNCTION TRIM(WS-H-VAL) NOT = SPACES
                   COMPUTE WS-TF(WS-IDX) =
                       FUNCTION NUMVAL(WS-H-VAL)
               END-IF
               MOVE SPACES TO WS-KEY
               STRING 't' WS-IDX 'r' DELIMITED BY SIZE INTO WS-KEY
               PERFORM 7300-GET-KEY
               IF FUNCTION TRIM(WS-H-VAL) NOT = SPACES
                   COMPUTE WS-TR(WS-IDX) =
                       FUNCTION NUMVAL(WS-H-VAL)
               END-IF
           END-PERFORM
           MOVE 'stl' TO WS-KEY
           PERFORM 7300-GET-KEY
           COMPUTE WS-STL = FUNCTION NUMVAL(WS-H-VAL)
           MOVE 'str' TO WS-KEY
           PERFORM 7300-GET-KEY
           COMPUTE WS-STR = FUNCTION NUMVAL(WS-H-VAL)
           MOVE 'hdp' TO WS-KEY
           PERFORM 7300-GET-KEY
           COMPUTE WS-HDP = FUNCTION NUMVAL(WS-H-VAL)
           MOVE 'hr' TO WS-KEY
           PERFORM 7300-GET-KEY
           COMPUTE WS-HR = FUNCTION NUMVAL(WS-H-VAL)
           MOVE 'guar' TO WS-KEY
           PERFORM 7300-GET-KEY
           COMPUTE WS-GUAR = FUNCTION NUMVAL(WS-H-VAL)
           MOVE 'dth' TO WS-KEY
           PERFORM 7300-GET-KEY
           COMPUTE WS-DTH = FUNCTION NUMVAL(WS-H-VAL)
           MOVE 'dp' TO WS-KEY
           PERFORM 7300-GET-KEY
           COMPUTE WS-DP = FUNCTION NUMVAL(WS-H-VAL).
       7210-GET-DESC.
           MOVE WS-GRID TO WS-H-GRID
           MOVE SPACES TO WS-H-DESC
           EXEC SQL
               SELECT COALESCE(JSONB_EXTRACT_PATH_TEXT(
                          PAYLOAD, 'desc'), ' ')
                 INTO :WS-H-DESC
                 FROM WCL_ADV.ADV_GRID
                WHERE GRID_ID = TRIM(:WS-H-GRID)
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-DESC TO WS-DESC
           END-IF.
       7300-GET-KEY.
           MOVE WS-GRID TO WS-H-GRID
           MOVE WS-KEY TO WS-H-KEY
           MOVE SPACES TO WS-H-VAL
           EXEC SQL
               SELECT COALESCE(JSONB_EXTRACT_PATH_TEXT(
                          PAYLOAD, TRIM(:WS-H-KEY)), ' ')
                 INTO :WS-H-VAL
                 FROM WCL_ADV.ADV_GRID
                WHERE GRID_ID = TRIM(:WS-H-GRID)
           END-EXEC
           IF SQLCODE NOT = 0
               MOVE SPACES TO WS-H-VAL
           END-IF.
       3400-APPROVE.
           IF FUNCTION TRIM(WS-ROLE) NOT = 'FIN-CTL'
               MOVE '1403 CHECKER ROLE MUST BE FIN-CTL' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 7000-READ-PENDING
           IF WS-PEND NOT = 'Y'
               MOVE '1409 NO PENDING GRID CHANGE' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(WS-MAKER) = FUNCTION TRIM(WS-USERID)
               MOVE '1403 CHECKER MUST NOT BE THE MAKER' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 6000-READ-GRID
           IF WS-FOUND NOT = 'Y'
               MOVE 'GRID NOT FOUND' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 6200-FROM-GRID
           PERFORM 7200-FROM-PENDING
           PERFORM 6400-REWRITE-GRID
           IF WS-FS NOT = '00'
               MOVE 'GRID REWRITE FAILED' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE 'APPROVED' TO WS-PSTAT
           PERFORM 3900-SET-STATUS
           MOVE 'GRID CHANGE APPROVED' TO AC-MSG.
       3500-REJECT.
           IF FUNCTION TRIM(WS-ROLE) NOT = 'FIN-CTL'
               MOVE '1403 CHECKER ROLE MUST BE FIN-CTL' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 7000-READ-PENDING
           IF WS-PEND NOT = 'Y'
               MOVE '1409 NO PENDING GRID CHANGE' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(WS-MAKER) = FUNCTION TRIM(WS-USERID)
               MOVE '1403 CHECKER MUST NOT BE THE MAKER' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE 'REJECTED' TO WS-PSTAT
           PERFORM 3900-SET-STATUS
           PERFORM 3100-INQUIRE
           MOVE 'GRID CHANGE REJECTED' TO AC-MSG.
       3900-SET-STATUS.
           PERFORM 8000-CONNECT
           IF WS-CONNECTED NOT = 'Y'
               MOVE WS-DB-ERR TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-GRID TO WS-H-GRID
           MOVE WS-PSTAT TO WS-H-STAT
           EXEC SQL
               UPDATE WCL_ADV.ADV_GRID
                  SET PAYLOAD = JSONB_SET(PAYLOAD, '{status}',
                          TO_JSONB(TRIM(:WS-H-STAT)::TEXT)),
                      UPD_TS = NOW()
                WHERE GRID_ID = TRIM(:WS-H-GRID)
           END-EXEC
           IF SQLCODE = 0
               EXEC SQL COMMIT END-EXEC
           ELSE
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO AC-MSG
           END-IF.
       6400-REWRITE-GRID.
           PERFORM 6100-OPEN-IO
           IF WS-FS NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-GRID TO GR-GRID-ID
           READ GRID-FILE
           IF WS-FS NOT = '00'
               CLOSE GRID-FILE
               EXIT PARAGRAPH
           END-IF
           MOVE WS-DESC TO GR-DESCRIPTION
           MOVE WS-TCNT TO GR-TIER-CNT
           PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 6
               MOVE WS-TF(WS-IDX) TO GR-TIER-FLOOR(WS-IDX)
               MOVE WS-TR(WS-IDX) TO GR-TIER-RATE(WS-IDX)
           END-PERFORM
           MOVE WS-STL TO GR-SMALL-TICKET-LIMIT
           MOVE WS-STR TO GR-SMALL-TICKET-RATE
           MOVE WS-HDP TO GR-HAIRCUT-DISC-PCT
           MOVE WS-HR TO GR-HAIRCUT-RATE
           MOVE WS-GUAR TO GR-GUARANTEE-RATE
           MOVE WS-DTH TO GR-DEFER-THRESHOLD
           MOVE WS-DP TO GR-DEFER-PCT
           REWRITE ADV-GRID-REC
           CLOSE GRID-FILE.
       6100-OPEN-IO.
           DISPLAY 'WC_WORK' UPON ENVIRONMENT-NAME
           ACCEPT WS-WORK FROM ENVIRONMENT-VALUE
           IF WS-WORK = SPACES
               MOVE 'work' TO WS-WORK
           END-IF
           MOVE SPACES TO WS-PATH
           STRING FUNCTION TRIM(WS-WORK)
                  '/data/WCL.ADV.GRID.KSDS'
               DELIMITED BY SIZE INTO WS-PATH
           SET ENVIRONMENT 'DD_ADVGRID' TO WS-PATH
           OPEN I-O GRID-FILE.
       5000-SEND.
           MOVE WS-GRID TO AC-GGRID
           MOVE WS-ACT TO AC-GACT
           MOVE WS-ROLE TO AC-GROLE
           MOVE LOW-VALUES TO ADVM04AO
           MOVE WS-USERID TO USERIDO
           MOVE WS-GRID TO GRIDO
           MOVE WS-ACT TO ACTO
           MOVE WS-ROLE TO ROLEO
           MOVE WS-DESC TO DESCO
           IF WS-TCNT > 0
               MOVE WS-TCNT TO TCNTO
           END-IF
           MOVE WS-TF(1) TO WS-EFLOOR
           MOVE WS-EFLOOR TO T1FO
           MOVE WS-TR(1) TO WS-ERATE
           MOVE WS-ERATE TO T1RO
           MOVE WS-TF(2) TO WS-EFLOOR
           MOVE WS-EFLOOR TO T2FO
           MOVE WS-TR(2) TO WS-ERATE
           MOVE WS-ERATE TO T2RO
           MOVE WS-TF(3) TO WS-EFLOOR
           MOVE WS-EFLOOR TO T3FO
           MOVE WS-TR(3) TO WS-ERATE
           MOVE WS-ERATE TO T3RO
           MOVE WS-TF(4) TO WS-EFLOOR
           MOVE WS-EFLOOR TO T4FO
           MOVE WS-TR(4) TO WS-ERATE
           MOVE WS-ERATE TO T4RO
           MOVE WS-TF(5) TO WS-EFLOOR
           MOVE WS-EFLOOR TO T5FO
           MOVE WS-TR(5) TO WS-ERATE
           MOVE WS-ERATE TO T5RO
           MOVE WS-TF(6) TO WS-EFLOOR
           MOVE WS-EFLOOR TO T6FO
           MOVE WS-TR(6) TO WS-ERATE
           MOVE WS-ERATE TO T6RO
           MOVE WS-STL TO WS-EFLOOR
           MOVE WS-EFLOOR TO STLO
           MOVE WS-STR TO WS-ERATE
           MOVE WS-ERATE TO STRO
           MOVE WS-HDP TO WS-EPCT
           MOVE WS-EPCT TO HDPO
           MOVE WS-HR TO WS-ERATE
           MOVE WS-ERATE TO HRO
           MOVE WS-GUAR TO WS-ERATE
           MOVE WS-ERATE TO GUARO
           MOVE WS-DTH TO WS-EFLOOR
           MOVE WS-EFLOOR TO DTHO
           MOVE WS-DP TO WS-ERATE
           MOVE WS-ERATE TO DPO
           MOVE WS-PSTAT TO STATO
           MOVE WS-MAKER TO MAKERO
           MOVE AC-MSG TO MSGO
           MOVE SPACES TO AC-MSG
           MOVE 'ENTER=INQUIRE PF5=APPLY PF3=ADVISOR INQUIRY'
             TO KEYSO
           EXEC CICS SEND MAP('ADVM04A') MAPSET('ADVM0400') ERASE
           END-EXEC.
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
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
