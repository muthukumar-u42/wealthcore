      *================================================================*
      * REFB1500 - BUSINESS DATE ROLL (WCBUSDT)                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFCALR. PARM 'ROLL' MOVES WCBUSDT TO THE NEXT NYSE        *
      * BUSINESS DAY; PARM 'SET=YYYYMMDD' INITIALISES IT (FIRST RUN OR *
      * OPERATOR CORRECTION). DERIVES PRIOR/NEXT DATES, PERIOD-END     *
      * FLAGS, CYCLE COUNTERS, CUT-OFF AND COMP/GL PERIODS.            *
      * RULES: REF-BR-010 (NYSE CALENDAR), BO-004 (WCBUSDT DRIVES ALL)  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB1500.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL BUSDT-FILE ASSIGN TO BUSDT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  BUSDT-FILE RECORDING MODE F.
       01  BUSDT-REC                    PIC X(80).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-PARM                      PIC X(100).
       01  WS-OLD-DATE                  PIC 9(8) VALUE 0.
       01  WS-NEW-DATE                  PIC 9(8) VALUE 0.
       01  WS-PRIOR-MM                  PIC 9(2).
       01  WS-EPOCH-X                   PIC X(20).
       01  WS-EPOCH                     PIC 9(8).
       COPY WCBUSDT.
       COPY WCCALLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           ACCEPT WS-PARM FROM ENVIRONMENT 'WC_PARM'
           OPEN INPUT BUSDT-FILE
           IF WS-FS = '00'
               READ BUSDT-FILE INTO WC-BUSDT-REC
                   AT END INITIALIZE WC-BUSDT-REC
               END-READ
               MOVE BD-CURR-DATE TO WS-OLD-DATE
           END-IF
           CLOSE BUSDT-FILE
           EVALUATE TRUE
               WHEN WS-PARM(1:4) = 'SET='
                   MOVE WS-PARM(5:8) TO WS-NEW-DATE
                   PERFORM 1000-CHECK-BUS-DAY
               WHEN WS-PARM(1:4) = 'ROLL'
                   IF WS-OLD-DATE = 0
                       DISPLAY 'WCABEND U0300 REFB1500 NO WCBUSDT'
                       MOVE 222 TO RETURN-CODE
                       STOP RUN
                   END-IF
                   INITIALIZE WC-CAL-PARMS
                   MOVE 'ADD ' TO CL-FUNCTION
                   MOVE 'NYSE ' TO CL-CALENDAR-ID
                   MOVE WS-OLD-DATE TO CL-DATE-IN
                   MOVE 1 TO CL-DAYS
                   CALL 'REFU0010' USING WC-CAL-PARMS
                   MOVE CL-DATE-OUT TO WS-NEW-DATE
               WHEN OTHER
                   DISPLAY 'WCABEND U0301 REFB1500 BAD PARM'
                   MOVE 222 TO RETURN-CODE
                   STOP RUN
           END-EVALUATE
           PERFORM 2000-BUILD
           OPEN OUTPUT BUSDT-FILE
           WRITE BUSDT-REC FROM WC-BUSDT-REC
           CLOSE BUSDT-FILE
           DISPLAY 'REFB1500 WCBUSDT ' WS-OLD-DATE ' -> ' BD-CURR-DATE
                   ' PRIOR ' BD-PRIOR-DATE ' NEXT ' BD-NEXT-DATE
                   ' ME ' BD-MONTH-END-FLAG ' CYCLE ' BD-CYCLE-DAY
           MOVE 0 TO RETURN-CODE
           GOBACK.
       1000-CHECK-BUS-DAY.
           INITIALIZE WC-CAL-PARMS
           MOVE 'ISBD' TO CL-FUNCTION
           MOVE 'NYSE ' TO CL-CALENDAR-ID
           MOVE WS-NEW-DATE TO CL-DATE-IN
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF CL-IS-BUS-DAY NOT = 'Y'
               DISPLAY 'WCABEND U0302 REFB1500 ' WS-NEW-DATE
                       ' IS NOT AN NYSE BUSINESS DAY'
               MOVE 222 TO RETURN-CODE
               STOP RUN
           END-IF.
       2000-BUILD.
           INITIALIZE WC-BUSDT-REC
           MOVE 'BD' TO BD-REC-TYPE
           MOVE WS-NEW-DATE TO BD-CURR-DATE
           INITIALIZE WC-CAL-PARMS
           MOVE 'NYSE ' TO CL-CALENDAR-ID
           MOVE 'PRIR' TO CL-FUNCTION
           MOVE WS-NEW-DATE TO CL-DATE-IN
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-DATE-OUT TO BD-PRIOR-DATE
           MOVE 'ADD ' TO CL-FUNCTION
           MOVE WS-NEW-DATE TO CL-DATE-IN
           MOVE 1 TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-DATE-OUT TO BD-NEXT-DATE
           MOVE 'INFO' TO CL-FUNCTION
           MOVE WS-NEW-DATE TO CL-DATE-IN
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-MONTH-END   TO BD-MONTH-END-FLAG
           MOVE CL-QTR-END     TO BD-QTR-END-FLAG
           MOVE CL-YEAR-END    TO BD-YEAR-END-FLAG
           MOVE CL-EARLY-CLOSE TO BD-EARLY-CLOSE-FLAG
           MOVE BD-PRIOR-DATE(5:2) TO WS-PRIOR-MM
           IF WS-PRIOR-MM NOT = BD-CURR-DATE(5:2)
               MOVE 'Y' TO BD-FIRST-BD-MONTH-FLAG
           ELSE
               MOVE 'N' TO BD-FIRST-BD-MONTH-FLAG
           END-IF
      *> RULE BO-BK-04 CYCLE DAY = BUSINESS DAY NUMBER SINCE THE ESTATE
      *> EPOCH (2026-01-02 = DAY 1; WC_BK_EPOCH OVERRIDES IT FOR TESTS,
      *> E.G. GS-33 USES 20260302). WEEK CYCLE 1-5, MONTH CYCLE = WEEKLY
      *> CYCLE 1-4 WITHIN THE MONTHLY CYCLE, YEAR CYCLE = MONTHLY CYCLE
      *> 1-13 WITHIN THE YEARLY CYCLE (C-07). COUNTERS RUN ACROSS
      *> CALENDAR MONTHS AND YEARS.
           MOVE SPACES TO WS-EPOCH-X
           ACCEPT WS-EPOCH-X FROM ENVIRONMENT 'WC_BK_EPOCH'
           IF WS-EPOCH-X(1:8) IS NUMERIC
               MOVE WS-EPOCH-X(1:8) TO WS-EPOCH
           ELSE
               MOVE 20260102 TO WS-EPOCH
           END-IF
           MOVE 'CNT ' TO CL-FUNCTION
           MOVE WS-EPOCH TO CL-DATE-IN
           MOVE WS-NEW-DATE TO CL-DATE-IN-2
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF WS-NEW-DATE < WS-EPOCH
               MOVE 0 TO BD-CYCLE-DAY BD-WEEK-CYCLE BD-MONTH-CYCLE
                         BD-YEAR-CYCLE
           ELSE
               COMPUTE BD-CYCLE-DAY = CL-COUNT-OUT + 1
               COMPUTE BD-WEEK-CYCLE =
                   FUNCTION MOD(BD-CYCLE-DAY - 1, 5) + 1
               COMPUTE BD-MONTH-CYCLE =
                   FUNCTION MOD(FUNCTION INTEGER-PART(
                       (BD-CYCLE-DAY - 1) / 5), 4) + 1
               COMPUTE BD-YEAR-CYCLE =
                   FUNCTION MOD(FUNCTION INTEGER-PART(
                       (BD-CYCLE-DAY - 1) / 20), 13) + 1
           END-IF
           IF BD-EARLY-CLOSE
               MOVE 1300 TO BD-EOD-CUTOFF-HHMM
           ELSE
               MOVE 1615 TO BD-EOD-CUTOFF-HHMM
           END-IF
           MOVE BD-CURR-DATE(1:6) TO BD-COMP-PERIOD BD-GL-PERIOD.
