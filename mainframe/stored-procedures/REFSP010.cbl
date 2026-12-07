      *================================================================*
      * REFSP010 - BUSINESS-DAY CALCULATION STORED PROCEDURE           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ORDER ENTRY (SETTLEMENT DATE), CASH, ADVISOR PORTAL.  *
      * SAME ANSWERS AS THE BATCH CALENDAR SERVICE REFU0010.           *
      * IN  : FUNCTION ADD / CNT / INFO, CALENDAR NYSE (DEFAULT) OR    *
      *       SIFMA, DATE-IN, DATE-IN-2 (CNT), DAYS (ADD, MAY BE < 0). *
      *  ADD : DATE-IN + DAYS BUSINESS DAYS (REF-BR-010). A DATE-IN    *
      *        THAT IS NOT A BUSINESS DAY IS FIRST ROLLED FORWARD      *
      *        (REF-BR-011), BACKWARD WHEN DAYS IS NEGATIVE; DAYS 0    *
      *        RETURNS THE ROLLED DATE (SETTLE T+1 = ADD 1).           *
      *  CNT : BUSINESS DAYS AFTER DATE-IN UP TO DATE-IN-2 INCLUSIVE.  *
      *  INFO: BUSINESS DAY, MONTH END, EARLY CLOSE, HOLIDAY NAME.     *
      * THE COUNT USES THE RUNNING BUSINESS-DAY SEQUENCE OF THE        *
      * CALENDAR (A NON-BUSINESS DAY CARRIES THE PREVIOUS SEQUENCE).   *
      * OUT : DATE-OUT, COUNT, FLAGS OF THE RESULT DATE.               *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 OK; 1001 BAD FUNCTION / CALENDAR / DATE / RANGE; *
      *          1404 DATE OUTSIDE THE LOADED CALENDAR (REF-BR-013);   *
      *          8XXX TECHNICAL.                                       *
      * RULES  : REF-BR-010, REF-BR-011, REF-BR-012, REF-BR-013        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFSP010.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-CAL                     PIC X(5).
       01  WS-H-D1                      PIC X(8).
       01  WS-H-D2                      PIC X(8).
       01  WS-H-OUT                     PIC X(8).
       01  WS-H-ISO                     PIC X(10).
       01  WS-H-SEQ                     PIC S9(9) COMP-3.
       01  WS-H-SEQ2                    PIC S9(9) COMP-3.
       01  WS-H-TARGET                  PIC S9(9) COMP-3.
       01  WS-H-BUS                     PIC X(1).
       01  WS-H-ME                      PIC X(1).
       01  WS-H-EC                      PIC X(1).
       01  WS-H-HOL                     PIC X(30).
       01  WS-D9                        PIC 9(8).
       01  WS-DAYS                      PIC S9(5).
       01  WS-E-DAYS                    PIC -(5)9.
       01  WS-E-CNT                     PIC -(6)9.
       01  WS-ROLLED                    PIC X(1).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-FUNCTION                   PIC X(4).
       01  P-CALENDAR                   PIC X(5).
       01  P-DATE-IN                    PIC X(8).
       01  P-DATE-IN-2                  PIC X(8).
       01  P-DAYS                       PIC S9(5)
                                        SIGN LEADING SEPARATE.
       01  P-DATE-OUT                   PIC X(8).
       01  P-COUNT                      PIC S9(7)
                                        SIGN LEADING SEPARATE.
       01  P-IS-BUS-DAY                 PIC X(1).
       01  P-MONTH-END                  PIC X(1).
       01  P-EARLY-CLOSE                PIC X(1).
       01  P-HOLIDAY                    PIC X(30).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-FUNCTION P-CALENDAR
               P-DATE-IN P-DATE-IN-2 P-DAYS P-DATE-OUT P-COUNT
               P-IS-BUS-DAY P-MONTH-END P-EARLY-CLOSE P-HOLIDAY
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-DATE-OUT P-IS-BUS-DAY P-MONTH-END
                          P-EARLY-CLOSE P-HOLIDAY P-RESULT-MSG
           MOVE 0 TO P-COUNT
           MOVE '0000' TO P-RESULT-CODE
           MOVE 'N' TO WS-ROLLED
           PERFORM 0100-VALIDATE
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-DATE-IN TO WS-H-D1
           PERFORM 2000-READ-DAY
           IF P-RESULT-CODE = '0000'
               EVALUATE P-FUNCTION
                   WHEN 'ADD '  PERFORM 3000-ADD
                   WHEN 'CNT '  PERFORM 4000-COUNT
                   WHEN OTHER   PERFORM 5000-INFO
               END-EVALUATE
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
      *----------------------------------------------------------------*
       0100-VALIDATE.
           IF P-FUNCTION NOT = 'ADD ' AND NOT = 'CNT '
              AND NOT = 'INFO'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'REF-BR-010 FUNCTION MUST BE ADD, CNT OR INFO'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION UPPER-CASE(P-CALENDAR) TO WS-H-CAL
           IF WS-H-CAL = SPACES
               MOVE 'NYSE' TO WS-H-CAL
           END-IF
           IF WS-H-CAL NOT = 'NYSE' AND NOT = 'SIFMA'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'REF-BR-010 CALENDAR MUST BE NYSE OR SIFMA'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-DATE-IN IS NOT NUMERIC
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'DATE-IN MUST BE YYYYMMDD' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE P-DATE-IN TO WS-D9
           IF FUNCTION TEST-DATE-YYYYMMDD(WS-D9) NOT = 0
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'DATE-IN IS NOT A VALID DATE' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-FUNCTION = 'CNT '
               IF P-DATE-IN-2 IS NOT NUMERIC
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'DATE-IN-2 MUST BE YYYYMMDD' TO P-RESULT-MSG
                   EXIT PARAGRAPH
               END-IF
               MOVE P-DATE-IN-2 TO WS-D9
               IF FUNCTION TEST-DATE-YYYYMMDD(WS-D9) NOT = 0
                  OR P-DATE-IN-2 < P-DATE-IN
                   MOVE '1001' TO P-RESULT-CODE
                   MOVE 'DATE-IN-2 INVALID OR BEFORE DATE-IN'
                     TO P-RESULT-MSG
               END-IF
           END-IF.
      *> RULE REF-BR-013 ONLY DATES OF THE LOADED CALENDAR ARE ANSWERED
       2000-READ-DAY.
           EXEC SQL
               SELECT COALESCE(BUS_DAY_SEQ, 0),
                      COALESCE(IS_BUS_DAY, 'N'),
                      COALESCE(MONTH_END, 'N'),
                      COALESCE(EARLY_CLOSE, 'N'),
                      COALESCE(HOLIDAY_NAME, ' ')
                 INTO :WS-H-SEQ, :WS-H-BUS, :WS-H-ME, :WS-H-EC,
                      :WS-H-HOL
                 FROM WCL_REF.REF_CALENDAR
                WHERE CAL_ID = TRIM(:WS-H-CAL)
                  AND CAL_DATE = TO_DATE(:WS-H-D1, 'YYYYMMDD')
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'REF-BR-013 ' DELIMITED BY SIZE
                          WS-H-CAL DELIMITED BY SPACE
                          ' ' WS-H-D1
                          ' IS OUTSIDE THE LOADED CALENDAR'
                          DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
           END-EVALUATE.
      *> RULE REF-BR-010/011 ADD BUSINESS DAYS, ROLL A NON-BUSINESS T
       3000-ADD.
           MOVE P-DAYS TO WS-DAYS
           EVALUATE TRUE
               WHEN WS-H-BUS = 'Y'
                   COMPUTE WS-H-TARGET = WS-H-SEQ + WS-DAYS
               WHEN WS-DAYS < 0
                   MOVE 'Y' TO WS-ROLLED
                   COMPUTE WS-H-TARGET = WS-H-SEQ + WS-DAYS
                   ADD 1 TO WS-H-TARGET
               WHEN OTHER
                   MOVE 'Y' TO WS-ROLLED
                   COMPUTE WS-H-TARGET = WS-H-SEQ + WS-DAYS
                   ADD 1 TO WS-H-TARGET
           END-EVALUATE
           EXEC SQL
               SELECT CAST(CAL_DATE AS CHAR(10)),
                      COALESCE(MONTH_END, 'N'),
                      COALESCE(EARLY_CLOSE, 'N')
                 INTO :WS-H-ISO, :WS-H-ME, :WS-H-EC
                 FROM WCL_REF.REF_CALENDAR
                WHERE CAL_ID = TRIM(:WS-H-CAL)
                  AND BUS_DAY_SEQ = :WS-H-TARGET
                  AND IS_BUS_DAY = 'Y'
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'REF-BR-013 RESULT DATE IS OUTSIDE THE '
                          'LOADED ' DELIMITED BY SIZE
                          WS-H-CAL DELIMITED BY SPACE
                          ' CALENDAR'
                          DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
               WHEN OTHER
                   STRING WS-H-ISO(1:4) WS-H-ISO(6:2) WS-H-ISO(9:2)
                          DELIMITED BY SIZE INTO WS-H-OUT
                   MOVE WS-H-OUT TO P-DATE-OUT
                   MOVE 'Y'      TO P-IS-BUS-DAY
                   MOVE WS-H-ME  TO P-MONTH-END
                   MOVE WS-H-EC  TO P-EARLY-CLOSE
                   MOVE WS-DAYS  TO P-COUNT
                   MOVE WS-DAYS  TO WS-E-DAYS
                   IF WS-ROLLED = 'Y'
                       MOVE WS-H-HOL TO P-HOLIDAY
                       STRING WS-H-CAL DELIMITED BY SPACE
                              ' ' WS-H-D1 ' '
                              FUNCTION TRIM(WS-E-DAYS)
                              DELIMITED BY SIZE
                              ' BUSINESS DAYS = ' WS-H-OUT
                              ' (DATE-IN NOT A BUSINESS DAY, ROLLED -'
                              ' REF-BR-011)'
                              DELIMITED BY SIZE INTO P-RESULT-MSG
                   ELSE
                       STRING WS-H-CAL DELIMITED BY SPACE
                              ' ' WS-H-D1 ' '
                              FUNCTION TRIM(WS-E-DAYS)
                              DELIMITED BY SIZE
                              ' BUSINESS DAYS = ' WS-H-OUT
                              DELIMITED BY SIZE INTO P-RESULT-MSG
                   END-IF
           END-EVALUATE.
       4000-COUNT.
           MOVE WS-H-SEQ TO WS-H-SEQ2
           MOVE P-DATE-IN-2 TO WS-H-D1
           PERFORM 2000-READ-DAY
           IF P-RESULT-CODE NOT = '0000'
               EXIT PARAGRAPH
           END-IF
           COMPUTE P-COUNT = WS-H-SEQ - WS-H-SEQ2
           MOVE P-DATE-IN-2 TO P-DATE-OUT
           MOVE WS-H-BUS TO P-IS-BUS-DAY
           MOVE WS-H-ME  TO P-MONTH-END
           MOVE WS-H-EC  TO P-EARLY-CLOSE
           MOVE WS-H-HOL TO P-HOLIDAY
           MOVE P-COUNT TO WS-E-CNT
           STRING WS-H-CAL DELIMITED BY SPACE
                  ' BUSINESS DAYS AFTER ' P-DATE-IN
                  ' TO ' P-DATE-IN-2 ' = ' FUNCTION TRIM(WS-E-CNT)
                  DELIMITED BY SIZE INTO P-RESULT-MSG.
      *> RULE REF-BR-012 MONTH END = LAST BUSINESS DAY OF THE MONTH
       5000-INFO.
           MOVE P-DATE-IN TO P-DATE-OUT
           MOVE WS-H-BUS TO P-IS-BUS-DAY
           MOVE WS-H-ME  TO P-MONTH-END
           MOVE WS-H-EC  TO P-EARLY-CLOSE
           MOVE WS-H-HOL TO P-HOLIDAY
           MOVE WS-H-SEQ TO P-COUNT
           IF WS-H-BUS = 'Y'
               STRING WS-H-CAL DELIMITED BY SPACE
                      ' ' P-DATE-IN ' IS A BUSINESS DAY'
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               STRING WS-H-CAL DELIMITED BY SPACE
                      ' ' P-DATE-IN ' IS NOT A BUSINESS DAY'
                      DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
