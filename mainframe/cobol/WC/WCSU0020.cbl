      *================================================================*
      * PROGRAM : WCSU0020                                             *
      * TITLE   : RUN CONTEXT, CHECKPOINT AND ABEND SERVICE             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * FUNCTIONS                                                      *
      *   INIT - READ WCBUSDT, VALIDATE BUSINESS DATE, OPEN/LOCATE THE *
      *          WCRUNCTL ROW, DETECT RESTART AFTER AN ABEND           *
      *   CKPT - RECORD A COMMIT: RESTART KEY + CONTROL TOTALS         *
      *   TERM - CLOSE THE STEP: COUNTS, CONTROL AMOUNT, MAX RC        *
      *   ABND - MARK THE RUN ABENDED AND END THE RUN UNIT (RC 222)    *
      * PLATFORM SHIM: ON Z/OS THE JOB/STEP/PARM VALUES COME FROM THE   *
      * JCL (PARM=, JES CONTROL BLOCKS). LOCALLY THE WCRT INTERPRETER  *
      * EXPORTS THEM AS WC_* ENVIRONMENT VARIABLES. THIS IS THE ONLY   *
      * PROGRAM THAT READS THEM. ILLUSTRATIVE.                          *
      * RULES: BO-004, BO-CR-01, BO-CR-05, WC-TRC-001, U0300, U0400     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. WCSU0020.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BUSDT-FILE  ASSIGN TO BUSDT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-BD-FS.
           SELECT RUNCTL-FILE ASSIGN TO RUNCTL
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS RCF-RUN-ID
               FILE STATUS IS WS-RC-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  BUSDT-FILE RECORDING MODE F.
       01  BUSDT-REC                    PIC X(80).
       FD  RUNCTL-FILE.
       01  RUNCTL-FREC.
           05  RCF-RUN-ID               PIC X(16).
           05  FILLER                   PIC X(284).
       WORKING-STORAGE SECTION.
       01  WS-BD-FS                     PIC X(2).
       01  WS-RC-FS                     PIC X(2).
       01  WS-OPEN-SW                   PIC X(1) VALUE 'N'.
       01  WS-ENV-VAL                   PIC X(100).
       01  WS-EXPECT-DATE               PIC 9(8).
       01  WS-NUM-5                     PIC 9(5).
       01  WS-FOUND                     PIC X(1).
       01  WS-CD                        PIC X(21).
       COPY WCBUSDT.
       COPY WCRUNCTL.
       LINKAGE SECTION.
       COPY WCRUNLNK.
       PROCEDURE DIVISION USING WC-RUN-CONTEXT.
       0000-MAIN.
           MOVE '00' TO RX-RESULT
           EVALUATE TRUE
               WHEN RX-FN-INIT  PERFORM 1000-INIT
               WHEN RX-FN-CKPT  PERFORM 2000-CHECKPOINT
               WHEN RX-FN-TERM  PERFORM 3000-TERMINATE
               WHEN RX-FN-ABND  PERFORM 9000-ABEND
               WHEN OTHER       MOVE '99' TO RX-RESULT
           END-EVALUATE
           GOBACK.
      *----------------------------------------------------------------*
       1000-INIT.
           PERFORM 1100-READ-BUSDT
           PERFORM 1200-PLATFORM-VALUES
           PERFORM 1300-OPEN-RUNCTL.
      *> RULE BO-004 EVERY STEP RUNS AGAINST THE WCBUSDT BUSINESS DATE
       1100-READ-BUSDT.
           OPEN INPUT BUSDT-FILE
           IF WS-BD-FS NOT = '00'
               MOVE 'U0300' TO RX-ABEND-CODE
               MOVE 'WCBUSDT NOT AVAILABLE' TO RX-ABEND-REASON
               PERFORM 9000-ABEND
           END-IF
           READ BUSDT-FILE INTO WC-BUSDT-REC
           CLOSE BUSDT-FILE
           MOVE BD-CURR-DATE      TO RX-BUS-DATE
           MOVE BD-PRIOR-DATE     TO RX-PRIOR-DATE
           MOVE BD-NEXT-DATE      TO RX-NEXT-DATE
           MOVE BD-MONTH-END-FLAG TO RX-MONTH-END-FLAG
           MOVE BD-COMP-PERIOD    TO RX-COMP-PERIOD
           MOVE BD-GL-PERIOD      TO RX-GL-PERIOD.
      *> RULE U0300 BUSINESS-DATE MISMATCH BETWEEN SCHEDULER AND WCBUSDT
       1200-PLATFORM-VALUES.
           MOVE SPACES TO WS-ENV-VAL
           ACCEPT WS-ENV-VAL FROM ENVIRONMENT 'WC_BDATE'
           IF WS-ENV-VAL(1:8) IS NUMERIC
               MOVE WS-ENV-VAL(1:8) TO WS-EXPECT-DATE
               IF WS-EXPECT-DATE NOT = RX-BUS-DATE
                   MOVE 'U0300' TO RX-ABEND-CODE
                   STRING 'SCHEDULED ' WS-EXPECT-DATE ' WCBUSDT '
                          RX-BUS-DATE DELIMITED BY SIZE
                          INTO RX-ABEND-REASON
                   PERFORM 9000-ABEND
               END-IF
           END-IF
           ACCEPT RX-JOB-NAME  FROM ENVIRONMENT 'WC_JOB'
           ACCEPT RX-STEP-NAME FROM ENVIRONMENT 'WC_STEP'
           ACCEPT RX-RUN-ID    FROM ENVIRONMENT 'WC_RUN_ID'
           ACCEPT RX-PARM      FROM ENVIRONMENT 'WC_PARM'
           MOVE SPACES TO WS-ENV-VAL
           ACCEPT WS-ENV-VAL FROM ENVIRONMENT 'WC_TIMESTAMP'
           IF WS-ENV-VAL(1:4) IS NUMERIC
               MOVE WS-ENV-VAL(1:26) TO RX-TIMESTAMP
           ELSE
               MOVE FUNCTION CURRENT-DATE TO WS-CD
               STRING WS-CD(1:4) '-' WS-CD(5:2) '-' WS-CD(7:2) '-'
                      WS-CD(9:2) '.' WS-CD(11:2) '.' WS-CD(13:2) '.'
                      WS-CD(15:2) '0000' DELIMITED BY SIZE
                      INTO RX-TIMESTAMP
           END-IF
           MOVE 500 TO RX-COMMIT-FREQ
           MOVE SPACES TO WS-ENV-VAL
           ACCEPT WS-ENV-VAL FROM ENVIRONMENT 'WC_COMMIT_FREQ'
      *    SHORT VALUES ('1') ARE SPACE-PADDED, SO TEST WITH TEST-NUMVAL
           IF WS-ENV-VAL NOT = SPACES
              AND FUNCTION TEST-NUMVAL(WS-ENV-VAL) = 0
              AND FUNCTION NUMVAL(WS-ENV-VAL) > 0
               COMPUTE RX-COMMIT-FREQ = FUNCTION NUMVAL(WS-ENV-VAL)
           END-IF
           MOVE 0 TO RX-ABEND-AT-COMMIT
           MOVE SPACES TO WS-ENV-VAL
           ACCEPT WS-ENV-VAL FROM ENVIRONMENT 'WC_ABEND_PGM'
           IF WS-ENV-VAL(1:8) = RX-PROGRAM
               MOVE SPACES TO WS-ENV-VAL
               ACCEPT WS-ENV-VAL FROM ENVIRONMENT 'WC_ABEND_AT_COMMIT'
               IF WS-ENV-VAL NOT = SPACES
                  AND FUNCTION TEST-NUMVAL(WS-ENV-VAL) = 0
                   COMPUTE RX-ABEND-AT-COMMIT =
                       FUNCTION NUMVAL(WS-ENV-VAL)
               END-IF
           END-IF.
      *> RULE BO-CR-05 AUTOMATIC CHECKPOINT DETECTION: A RUN WHOSE
      *> WCRUNCTL STATUS IS 'A' FOR THIS PROGRAM RESTARTS FROM ITS KEY.
       1300-OPEN-RUNCTL.
           MOVE 'N' TO RX-RESTART-MODE
           MOVE SPACES TO RX-RESTART-KEY
           IF RX-RUN-ID = SPACES
               GO TO 1300-EXIT
           END-IF
           OPEN I-O RUNCTL-FILE
           IF WS-RC-FS = '35'
               OPEN OUTPUT RUNCTL-FILE
               CLOSE RUNCTL-FILE
               OPEN I-O RUNCTL-FILE
           END-IF
           IF WS-RC-FS NOT = '00'
               GO TO 1300-EXIT
           END-IF
           MOVE 'Y' TO WS-OPEN-SW
           MOVE RX-RUN-ID TO RCF-RUN-ID
           READ RUNCTL-FILE INTO WC-RUNCTL-REC
               INVALID KEY MOVE 'N' TO WS-FOUND
               NOT INVALID KEY MOVE 'Y' TO WS-FOUND
           END-READ
           IF WS-FOUND = 'N'
               INITIALIZE WC-RUNCTL-REC
               MOVE RX-RUN-ID   TO RC-RUN-ID
               MOVE RX-BUS-DATE TO RC-BUS-DATE
               MOVE RX-JOB-NAME TO RC-JOB-NAME
           END-IF
           IF WS-FOUND = 'Y' AND RC-ABENDED
              AND RC-PROGRAM = RX-PROGRAM
               MOVE 'R'            TO RX-RESTART-MODE RC-RUN-MODE
               MOVE RC-RESTART-KEY TO RX-RESTART-KEY
               MOVE 0 TO RX-ABEND-AT-COMMIT
           ELSE
               MOVE 'N' TO RC-RUN-MODE
               MOVE 0 TO RC-COMMIT-COUNT RC-RECS-READ
                         RC-RECS-WRITTEN RC-RECS-REJECTED
                         RC-CTL-NET-AMT RC-CTL-DR-AMT RC-CTL-CR-AMT
               MOVE SPACES TO RC-RESTART-KEY RC-ABEND-CODE
           END-IF
           MOVE RX-STEP-NAME   TO RC-STEP-NAME
           MOVE RX-PROGRAM     TO RC-PROGRAM
           MOVE 'R'            TO RC-STATUS
           MOVE RX-TIMESTAMP   TO RC-START-TS
           MOVE RX-COMMIT-FREQ TO RC-COMMIT-FREQ
           PERFORM 8000-WRITE-RUNCTL.
       1300-EXIT.
           EXIT.
      *----------------------------------------------------------------*
      *> RULE BO-CR-01 COMMIT: RESTART KEY + RUNNING TOTALS IN ONE UNIT
       2000-CHECKPOINT.
           IF WS-OPEN-SW NOT = 'Y'
               GO TO 2000-EXIT
           END-IF
           ADD 1 TO RC-COMMIT-COUNT
           MOVE RX-RESTART-KEY TO RC-RESTART-KEY
           MOVE RX-CTL-COUNT   TO RC-RECS-WRITTEN
           MOVE RX-CTL-AMOUNT  TO RC-CTL-NET-AMT
           PERFORM 8000-WRITE-RUNCTL
           IF RX-ABEND-AT-COMMIT > 0 AND
              RC-COMMIT-COUNT = RX-ABEND-AT-COMMIT
               MOVE 'U0999' TO RX-ABEND-CODE
               MOVE 'INJECTED TEST ABEND AFTER COMMIT (GS-30)'
                 TO RX-ABEND-REASON
               PERFORM 9000-ABEND
           END-IF.
       2000-EXIT.
           EXIT.
      *----------------------------------------------------------------*
       3000-TERMINATE.
           IF WS-OPEN-SW NOT = 'Y'
               GO TO 3000-EXIT
           END-IF
           MOVE RX-CTL-COUNT  TO RC-RECS-WRITTEN
           MOVE RX-CTL-AMOUNT TO RC-CTL-NET-AMT
           MOVE SPACES        TO RC-RESTART-KEY
           MOVE RX-TIMESTAMP  TO RC-END-TS
           MOVE 'R'           TO RC-STATUS
           PERFORM 8000-WRITE-RUNCTL
           CLOSE RUNCTL-FILE
           MOVE 'N' TO WS-OPEN-SW.
       3000-EXIT.
           EXIT.
      *----------------------------------------------------------------*
       8000-WRITE-RUNCTL.
           MOVE WC-RUNCTL-REC TO RUNCTL-FREC
           REWRITE RUNCTL-FREC
               INVALID KEY
                   WRITE RUNCTL-FREC
                       INVALID KEY MOVE '91' TO RX-RESULT
                   END-WRITE
           END-REWRITE.
      *----------------------------------------------------------------*
       9000-ABEND.
           DISPLAY 'WCABEND ' RX-ABEND-CODE ' ' RX-PROGRAM ' '
                   RX-ABEND-REASON
           IF WS-OPEN-SW = 'Y'
               MOVE 'A'           TO RC-STATUS
               MOVE RX-ABEND-CODE TO RC-ABEND-CODE
               PERFORM 8000-WRITE-RUNCTL
               CLOSE RUNCTL-FILE
           END-IF
           MOVE 222 TO RETURN-CODE
           STOP RUN.
