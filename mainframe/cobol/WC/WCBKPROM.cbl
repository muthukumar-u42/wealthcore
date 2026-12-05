      *================================================================*
      * WCBKPROM - BACKUP PROMOTION DECISION (WEEKLY / MONTHLY / YEARLY)
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * STEP OF EVERY BACKUP PROC P<APP>Z<ABC>. READS WCBUSDT CYCLE    *
      * COUNTERS (BO-BK-04) AND SETS THE STEP RETURN CODE:             *
      *   RC 1 = PROMOTION DUE (THE FOLLOWING REPRO STEP RUNS)         *
      *   RC 0 = NOT DUE (THE REPRO STEP IS BYPASSED BY COND)          *
      * PARM 'W' WEEKLY : WEEK CYCLE DAY = 5 (EVERY 5 BUSINESS DAYS)   *
      *      'M' MONTHLY: AND MONTH CYCLE = 4 (EVERY 4 WEEKLY CYCLES)  *
      *      'Y' YEARLY : AND YEAR CYCLE = 13 (EVERY 13 MONTHLY CYCLES)*
      * PROMOTION ONLY FOLLOWS A VERIFIED DAILY COPY (BO-BK-02): THE   *
      * PROC BYPASSES THIS STEP WHEN THE VERIFIER ENDED RC > 0.        *
      * RULES : BO-BK-02, BO-BK-04, C-07                               *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. WCBKPROM.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BUSDT-FILE ASSIGN TO BUSDT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  BUSDT-FILE RECORDING MODE F.
       01  BUSDT-REC                    PIC X(80).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-PARM                      PIC X(100).
       01  WS-DUE                       PIC X(1) VALUE 'N'.
       01  WS-LEVEL                     PIC X(7).
       COPY WCBUSDT.
       PROCEDURE DIVISION.
       0000-MAIN.
           ACCEPT WS-PARM FROM ENVIRONMENT 'WC_PARM'
           OPEN INPUT BUSDT-FILE
           IF WS-FS NOT = '00'
               DISPLAY 'WCABEND U0300 WCBKPROM NO WCBUSDT'
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           READ BUSDT-FILE INTO WC-BUSDT-REC
               AT END INITIALIZE WC-BUSDT-REC
           END-READ
           CLOSE BUSDT-FILE
           EVALUATE WS-PARM(1:1)
               WHEN 'W'
                   MOVE 'WEEKLY ' TO WS-LEVEL
                   IF BD-WEEK-CYCLE = 5
                       MOVE 'Y' TO WS-DUE
                   END-IF
               WHEN 'M'
                   MOVE 'MONTHLY' TO WS-LEVEL
                   IF BD-WEEK-CYCLE = 5 AND BD-MONTH-CYCLE = 4
                       MOVE 'Y' TO WS-DUE
                   END-IF
               WHEN 'Y'
                   MOVE 'YEARLY ' TO WS-LEVEL
                   IF BD-WEEK-CYCLE = 5 AND BD-MONTH-CYCLE = 4
                      AND BD-YEAR-CYCLE = 13
                       MOVE 'Y' TO WS-DUE
                   END-IF
               WHEN OTHER
                   DISPLAY 'WCBKPROM INVALID PARM ' WS-PARM(1:8)
                   MOVE 12 TO RETURN-CODE
                   STOP RUN
           END-EVALUATE
           DISPLAY 'WCBKPROM ' BD-CURR-DATE ' CYCLE ' BD-CYCLE-DAY
                   ' W' BD-WEEK-CYCLE ' M' BD-MONTH-CYCLE
                   ' Y' BD-YEAR-CYCLE ' ' WS-LEVEL ' DUE ' WS-DUE
           IF WS-DUE = 'Y'
               MOVE 1 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           STOP RUN.
