      *================================================================*
      * FEEB1200 - COMMISSION / FEE SCHEDULE VALIDATION                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEVSCH STEP FV010, DAILY BEFORE THE DISCOUNT RUN         *
      * (JFEEDISC), WHICH FEE-STAMPS TRADES WITH THEIR SCHEDULE.       *
      * READS EVERY SCHEDULE ON WCL.FEE.SCHED.KSDS AND CHECKS:         *
      *   METHOD TIER / PERK / ZERO / CLIF;                            *
      *   TIER AND CLIF: 1..5 TIERS; FS-TIER-SIZE IS THE WIDTH OF THE *
      *     TIER SLICE (A ZERO WIDTH ONLY ON THE LAST TIER = NO UPPER *
      *     BOUND), RATES > 0 AND                                     *
      *     <= 10%, UNUSED TIERS EMPTY;                                *
      *   PERK: PER-1000 AMOUNT > 0, NO TIERS;                         *
      *   ZERO: NO RATE, NO MINIMUM, NO MAXIMUM;                       *
      *   MINIMUM / MAXIMUM >= 0, MAXIMUM >= MINIMUM WHEN SET;         *
      *   EFFECTIVE DATES VALID (YYYYMMDD), EFF-FROM <= EFF-TO;        *
      *   FEE-BR-003: MINIMUM ABOVE 5% OF THE FIRST TIER SIZE MEANS    *
      *     SMALL TRADES ARE CAPPED AT 5% (WARNING).                   *
      *   EFFECTIVE PERIOD: NOT YET EFFECTIVE OR EXPIRED (WARNING).    *
      *   REQUIRED STANDARD SCHEDULES EQ-STD-01, FI-STD-01, HOUSE-00   *
      *     (IDS STORED IN 8 CHARACTERS) MUST EXIST AND BE EFFECTIVE.  *
      * ONE VS RECORD (FEECVSCH) PER SCHEDULE TO VSRAW (SORTED BY      *
      * STATUS, SCHEDULE) AND TO WCL.FEE.VSCHCUR FOR THE FEE DECISION  *
      * REPORT. REPORT -> RPTOUT.                                      *
      * REJECTS: ERRORS SEV 4, WARNINGS SEV 2.                         *
      * RULES : FEE-BR-001, FEE-BR-003, TRD-BR-030                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB1200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SCHED-FILE   ASSIGN TO FEESCHD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS FSF-KEY FILE STATUS IS WS-FS-FS.
           SELECT RAW-FILE     ASSIGN TO VSRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO VSCHCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  SCHED-FILE.
       01  FSF-REC.
           05  FSF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(150).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(150).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCTRDREC.
       COPY FEECSCHD.
       COPY FEECVSCH.
       01  WS-FS-FS                     PIC X(2).
       01  WS-SCH-EOF                       PIC X(1) VALUE 'N'.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-DATE                      PIC 9(8).
       01  WS-DATE-OK                   PIC X(1).
       01  WS-YY                        PIC 9(4).
       01  WS-MM                        PIC 9(2).
       01  WS-DD                        PIC 9(2).
       01  WS-MAXDD                     PIC 9(2).
       01  WS-LEAP                      PIC 9(4).
       01  WS-LAST-SIZE                 PIC S9(13)V99 COMP-3.
       01  WS-OPEN-SEEN                 PIC X(1).
       01  WS-CAP                       PIC S9(13)V99 COMP-3.
       01  WS-LINE                      PIC X(132).
       01  WS-E-MIN                     PIC Z,ZZZ,ZZ9.99.
       01  WS-E-MAX                     PIC Z,ZZZ,ZZ9.99.
       01  WS-CNT.
           05  WS-C-SCHED               PIC 9(7) VALUE 0.
           05  WS-C-OK                  PIC 9(7) VALUE 0.
           05  WS-C-WARN                PIC 9(7) VALUE 0.
           05  WS-C-ERR                 PIC 9(7) VALUE 0.
           05  WS-C-MISS                PIC 9(7) VALUE 0.
           05  WS-C-FIND                PIC 9(7) VALUE 0.
       01  WS-REQ-TBL.
           05  WS-REQ OCCURS 3 TIMES.
               10  WR-ID                PIC X(8).
               10  WR-FOUND             PIC X(1).
       01  WS-FIND.
           05  WS-F-CNT                 PIC 9(3) VALUE 0.
           05  WS-F OCCURS 40 TIMES.
               10  WF-SCHED             PIC X(8).
               10  WF-SEV               PIC X(1).
               10  WF-RULE              PIC X(10).
               10  WF-MSG               PIC X(60).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB1200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT SCHED-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-FS NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON FEESCHD' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'EQ-STD-0' TO WR-ID(1)
           MOVE 'FI-STD-0' TO WR-ID(2)
           MOVE 'HOUSE-00' TO WR-ID(3)
           MOVE 'N' TO WR-FOUND(1)
           MOVE 'N' TO WR-FOUND(2)
           MOVE 'N' TO WR-FOUND(3)
           MOVE 'FEE' TO RP-APP
           MOVE 'SCHEDULE VALIDATION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           MOVE 'SCHEDULE VALIDATION RESULTS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SCHEDULE METHOD STATUS TIERS'
                  '        MINIMUM        MAXIMUM'
                  '  EFF FROM  EFF TO  FIRST FINDING'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM UNTIL WS-SCH-EOF = 'Y'
               READ SCHED-FILE NEXT INTO FEE-SCHEDULE-REC
                   AT END MOVE 'Y' TO WS-SCH-EOF
               END-READ
               IF WS-SCH-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-ONE-SCHEDULE
               END-IF
           END-PERFORM
           PERFORM 5000-REQUIRED
           PERFORM 6000-FINDINGS
           PERFORM 7000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           DISPLAY 'FEEB1200 SCHEDULE VALIDATION ' RX-BUS-DATE
                   ' SCHEDULES ' WS-C-SCHED
                   ' OK ' WS-C-OK
                   ' WARN ' WS-C-WARN
                   ' ERR ' WS-C-ERR
                   ' MISSING ' WS-C-MISS
           CLOSE SCHED-FILE RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-C-SCHED TO WS-CTL-COUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-SCHEDULE.
           INITIALIZE FEE-SCHED-VALID-REC
           MOVE 0 TO VS-ERR-CNT VS-WARN-CNT
           MOVE FS-SCHED-ID TO VS-SCHED-ID
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 3
               IF WR-ID(WS-J) = FS-SCHED-ID
                   MOVE 'Y' TO WR-FOUND(WS-J)
               END-IF
           END-PERFORM
           IF FS-SCHED-ID = SPACES
               PERFORM 2100-ERR-ID
           END-IF
           EVALUATE FS-METHOD
               WHEN 'TIER'
               WHEN 'CLIF'
                   PERFORM 3000-TIERS
               WHEN 'PERK'
                   IF FS-PER-1000 <= 0
                       MOVE 'FS-PER-1000' TO ER-FIELD-NAME
                       MOVE 'PER-BOND SCHEDULE WITHOUT A PER-1000 AMT'
                         TO WS-LINE
                       PERFORM 4100-ERROR
                   END-IF
                   IF FS-TIER-CNT > 0
                       MOVE 'FS-TIER-CNT' TO ER-FIELD-NAME
                       MOVE 'PER-BOND SCHEDULE CARRIES TIERS' TO WS-LINE
                       PERFORM 4200-WARNING
                   END-IF
               WHEN 'ZERO'
                   IF FS-MIN > 0 OR FS-MAX > 0 OR FS-PER-1000 > 0
                       MOVE 'FS-MIN' TO ER-FIELD-NAME
                       MOVE 'ZERO SCHEDULE CARRIES A CHARGE' TO WS-LINE
                       PERFORM 4100-ERROR
                   END-IF
                   PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
                       IF FS-TIER-RATE(WS-I) > 0
                           MOVE 'FS-TIER-RATE' TO ER-FIELD-NAME
                           MOVE 'ZERO SCHEDULE CARRIES A TIER RATE'
                             TO WS-LINE
                           PERFORM 4100-ERROR
                       END-IF
                   END-PERFORM
               WHEN OTHER
                   MOVE 'FS-METHOD' TO ER-FIELD-NAME
                   MOVE 'UNKNOWN SCHEDULE METHOD' TO WS-LINE
                   PERFORM 4100-ERROR
           END-EVALUATE
           PERFORM 3500-MIN-MAX
           PERFORM 3600-DATES
           IF VS-ERR-CNT > 0
               MOVE 'ERR' TO VS-STATUS
               MOVE '1' TO VS-SORT-SEQ
               ADD 1 TO WS-C-ERR
           ELSE
               IF VS-WARN-CNT > 0
                   MOVE 'WARN' TO VS-STATUS
                   MOVE '2' TO VS-SORT-SEQ
                   ADD 1 TO WS-C-WARN
               ELSE
                   MOVE 'OK' TO VS-STATUS
                   MOVE '3' TO VS-SORT-SEQ
                   ADD 1 TO WS-C-OK
               END-IF
           END-IF
           PERFORM 4500-WRITE-RESULT.
       2100-ERR-ID.
           MOVE 'FS-SCHED-ID' TO ER-FIELD-NAME
           MOVE 'SCHEDULE WITHOUT AN ID' TO WS-LINE
           PERFORM 4100-ERROR.
      *> RULE TRD-BR-030 TIERED SCHEDULES: TIER SLICE WIDTHS POSITIVE,
      *> THE LAST TIER MAY BE OPEN-ENDED (WIDTH 0)
       3000-TIERS.
           IF FS-TIER-CNT < 1 OR FS-TIER-CNT > 5
               MOVE 'FS-TIER-CNT' TO ER-FIELD-NAME
               MOVE 'TIER COUNT NOT BETWEEN 1 AND 5' TO WS-LINE
               PERFORM 4100-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-LAST-SIZE
           MOVE 'N' TO WS-OPEN-SEEN
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > FS-TIER-CNT
               IF WS-OPEN-SEEN = 'Y'
                   MOVE 'FS-TIER-SIZE' TO ER-FIELD-NAME
                   MOVE 'TIER AFTER AN OPEN-ENDED TIER' TO WS-LINE
                   PERFORM 4100-ERROR
               END-IF
               IF FS-TIER-SIZE(WS-I) < 0
                   MOVE 'FS-TIER-SIZE' TO ER-FIELD-NAME
                   MOVE 'NEGATIVE TIER WIDTH' TO WS-LINE
                   PERFORM 4100-ERROR
               END-IF
               IF FS-TIER-SIZE(WS-I) = 0
                   IF WS-I < FS-TIER-CNT
                       MOVE 'FS-TIER-SIZE' TO ER-FIELD-NAME
                       MOVE 'OPEN-ENDED TIER IS NOT THE LAST TIER'
                         TO WS-LINE
                       PERFORM 4100-ERROR
                   END-IF
                   MOVE 'Y' TO WS-OPEN-SEEN
               ELSE
                   MOVE FS-TIER-SIZE(WS-I) TO WS-LAST-SIZE
               END-IF
               IF FS-TIER-RATE(WS-I) <= 0
                   MOVE 'FS-TIER-RATE' TO ER-FIELD-NAME
                   MOVE 'TIER RATE NOT POSITIVE' TO WS-LINE
                   PERFORM 4100-ERROR
               END-IF
               IF FS-TIER-RATE(WS-I) > 0.10
                   MOVE 'FS-TIER-RATE' TO ER-FIELD-NAME
                   MOVE 'TIER RATE ABOVE 10 PERCENT' TO WS-LINE
                   PERFORM 4200-WARNING
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               IF WS-I > FS-TIER-CNT AND
                  (FS-TIER-SIZE(WS-I) NOT = 0 OR
                   FS-TIER-RATE(WS-I) NOT = 0)
                   MOVE 'FS-TIER' TO ER-FIELD-NAME
                   MOVE 'UNUSED TIER NOT EMPTY' TO WS-LINE
                   PERFORM 4200-WARNING
               END-IF
           END-PERFORM
      *> RULE FEE-BR-003 MINIMUM ABOVE 5% OF PRINCIPAL IS CAPPED
           IF FS-MIN > 0 AND FS-TIER-SIZE(1) > 0
               COMPUTE WS-CAP = FS-TIER-SIZE(1) * 0.05
               IF FS-MIN > WS-CAP
                   MOVE 'FS-MIN' TO ER-FIELD-NAME
                   MOVE 'MINIMUM ABOVE 5 PCT OF FIRST TIER - CAPPED'
                     TO WS-LINE
                   PERFORM 4200-WARNING
               END-IF
           END-IF.
       3500-MIN-MAX.
           IF FS-MIN < 0
               MOVE 'FS-MIN' TO ER-FIELD-NAME
               MOVE 'NEGATIVE MINIMUM' TO WS-LINE
               PERFORM 4100-ERROR
           END-IF
           IF FS-MAX < 0
               MOVE 'FS-MAX' TO ER-FIELD-NAME
               MOVE 'NEGATIVE MAXIMUM' TO WS-LINE
               PERFORM 4100-ERROR
           END-IF
           IF FS-MAX > 0 AND FS-MAX < FS-MIN
               MOVE 'FS-MAX' TO ER-FIELD-NAME
               MOVE 'MAXIMUM BELOW MINIMUM' TO WS-LINE
               PERFORM 4100-ERROR
           END-IF.
       3600-DATES.
           MOVE FS-EFF-FROM TO WS-DATE
           PERFORM 3700-CHECK-DATE
           IF WS-DATE-OK = 'N'
               MOVE 'FS-EFF-FROM' TO ER-FIELD-NAME
               MOVE 'EFFECTIVE-FROM DATE INVALID' TO WS-LINE
               PERFORM 4100-ERROR
           END-IF
           MOVE FS-EFF-TO TO WS-DATE
           PERFORM 3700-CHECK-DATE
           IF WS-DATE-OK = 'N'
               MOVE 'FS-EFF-TO' TO ER-FIELD-NAME
               MOVE 'EFFECTIVE-TO DATE INVALID' TO WS-LINE
               PERFORM 4100-ERROR
           ELSE
               IF FS-EFF-TO < FS-EFF-FROM
                   MOVE 'FS-EFF-TO' TO ER-FIELD-NAME
                   MOVE 'EFFECTIVE-TO BEFORE EFFECTIVE-FROM' TO WS-LINE
                   PERFORM 4100-ERROR
               ELSE
                   IF FS-EFF-TO < RX-BUS-DATE
                       MOVE 'FS-EFF-TO' TO ER-FIELD-NAME
                       MOVE 'SCHEDULE EXPIRED' TO WS-LINE
                       PERFORM 4200-WARNING
                       PERFORM 3650-REQ-EXPIRED
                   ELSE
                       IF FS-EFF-FROM > RX-BUS-DATE
                           MOVE 'FS-EFF-FROM' TO ER-FIELD-NAME
                           MOVE 'SCHEDULE NOT YET EFFECTIVE' TO WS-LINE
                           PERFORM 4200-WARNING
                       END-IF
                   END-IF
               END-IF
           END-IF.
       3650-REQ-EXPIRED.
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 3
               IF WR-ID(WS-J) = FS-SCHED-ID
                   MOVE 'X' TO WR-FOUND(WS-J)
               END-IF
           END-PERFORM.
       3700-CHECK-DATE.
           MOVE 'Y' TO WS-DATE-OK
           IF WS-DATE NOT NUMERIC
               MOVE 'N' TO WS-DATE-OK
               EXIT PARAGRAPH
           END-IF
           MOVE WS-DATE(1:4) TO WS-YY
           MOVE WS-DATE(5:2) TO WS-MM
           MOVE WS-DATE(7:2) TO WS-DD
           IF WS-YY < 1900 OR WS-MM < 1 OR WS-MM > 12
               MOVE 'N' TO WS-DATE-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 31 TO WS-MAXDD
           IF WS-MM = 4 OR WS-MM = 6 OR WS-MM = 9 OR WS-MM = 11
               MOVE 30 TO WS-MAXDD
           END-IF
           IF WS-MM = 2
               MOVE 28 TO WS-MAXDD
               DIVIDE WS-YY BY 4 GIVING WS-LEAP REMAINDER WS-LEAP
               IF WS-LEAP = 0
                   MOVE 29 TO WS-MAXDD
               END-IF
           END-IF
           IF WS-DD < 1 OR WS-DD > WS-MAXDD
               MOVE 'N' TO WS-DATE-OK
           END-IF.
       4100-ERROR.
           ADD 1 TO VS-ERR-CNT
           MOVE 4 TO ER-SEVERITY
           PERFORM 4300-FINDING.
       4200-WARNING.
           ADD 1 TO VS-WARN-CNT
           MOVE 2 TO ER-SEVERITY
           PERFORM 4300-FINDING.
       4300-FINDING.
           MOVE 'FEE-BR-001' TO ER-RULE-ID
           IF WS-LINE(1:7) = 'MINIMUM'
               MOVE 'FEE-BR-003' TO ER-RULE-ID
           END-IF
           MOVE FS-SCHED-ID TO ER-RECORD-KEY
           MOVE WS-LINE TO ER-MESSAGE
           IF VS-FIRST-RULE = SPACES
               MOVE ER-RULE-ID TO VS-FIRST-RULE
               MOVE WS-LINE TO VS-FIRST-MSG
           END-IF
           PERFORM 9200-WRITE-REJECT
           ADD 1 TO WS-C-FIND
           IF VS-FIRST-RULE = SPACES
               MOVE ER-RULE-ID TO VS-FIRST-RULE
               MOVE WS-LINE TO VS-FIRST-MSG
           END-IF
           IF WS-F-CNT < 40
               ADD 1 TO WS-F-CNT
               MOVE FS-SCHED-ID TO WF-SCHED(WS-F-CNT)
               IF ER-SEVERITY = 4
                   MOVE 'E' TO WF-SEV(WS-F-CNT)
               ELSE
                   MOVE 'W' TO WF-SEV(WS-F-CNT)
               END-IF
               MOVE ER-RULE-ID TO WF-RULE(WS-F-CNT)
               MOVE WS-LINE TO WF-MSG(WS-F-CNT)
           END-IF.
       4500-WRITE-RESULT.
           ADD 1 TO WS-C-SCHED
           MOVE RX-BUS-DATE TO VS-BUS-DATE
           MOVE FS-METHOD   TO VS-METHOD
           MOVE FS-TIER-CNT TO VS-TIER-CNT
           MOVE FS-MIN      TO VS-MIN
           MOVE FS-MAX      TO VS-MAX
           MOVE FS-EFF-FROM TO VS-EFF-FROM
           MOVE FS-EFF-TO   TO VS-EFF-TO
           MOVE RX-RUN-ID   TO VS-RUN-ID
           WRITE RAW-OUT FROM FEE-SCHED-VALID-REC
           WRITE CUR-OUT FROM FEE-SCHED-VALID-REC
           ADD 1 TO WS-WRITE-CNT
           MOVE VS-MIN TO WS-E-MIN
           MOVE VS-MAX TO WS-E-MAX
           STRING VS-SCHED-ID ' ' VS-METHOD '   ' VS-STATUS '     '
                  VS-TIER-CNT ' ' WS-E-MIN ' ' WS-E-MAX '  '
                  VS-EFF-FROM '  ' VS-EFF-TO '  ' VS-FIRST-MSG(1:40)
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       5000-REQUIRED.
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 3
               IF WR-FOUND(WS-J) NOT = 'Y'
                   INITIALIZE FEE-SCHED-VALID-REC
                   MOVE WR-ID(WS-J) TO VS-SCHED-ID FS-SCHED-ID
                   MOVE 'MISS' TO VS-STATUS
                   MOVE '1' TO VS-SORT-SEQ
                   MOVE 1 TO VS-ERR-CNT
                   MOVE 0 TO VS-WARN-CNT VS-TIER-CNT VS-MIN VS-MAX
                   MOVE 0 TO VS-EFF-FROM VS-EFF-TO
                   MOVE 'FEE-BR-001' TO VS-FIRST-RULE ER-RULE-ID
                   IF WR-FOUND(WS-J) = 'X'
                       MOVE 'REQUIRED STANDARD SCHEDULE EXPIRED'
                         TO VS-FIRST-MSG
                   ELSE
                       MOVE 'REQUIRED STANDARD SCHEDULE NOT ON FILE'
                         TO VS-FIRST-MSG
                   END-IF
                   MOVE 4 TO ER-SEVERITY
                   MOVE WR-ID(WS-J) TO ER-RECORD-KEY
                   MOVE 'FS-SCHED-ID' TO ER-FIELD-NAME
                   MOVE VS-FIRST-MSG TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-C-MISS
                   IF WS-F-CNT < 40
                       ADD 1 TO WS-F-CNT
                       MOVE VS-SCHED-ID TO WF-SCHED(WS-F-CNT)
                       MOVE 'E' TO WF-SEV(WS-F-CNT)
                       MOVE VS-FIRST-RULE TO WF-RULE(WS-F-CNT)
                       MOVE VS-FIRST-MSG TO WF-MSG(WS-F-CNT)
                   END-IF
                   MOVE RX-BUS-DATE TO VS-BUS-DATE
                   MOVE RX-RUN-ID TO VS-RUN-ID
                   WRITE RAW-OUT FROM FEE-SCHED-VALID-REC
                   WRITE CUR-OUT FROM FEE-SCHED-VALID-REC
                   STRING VS-SCHED-ID ' ' '    ' '   ' VS-STATUS
                          '                          '
                          '                     ' VS-FIRST-MSG(1:40)
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM.
       6000-FINDINGS.
           MOVE 'FINDINGS' TO RP-SECTION
           MOVE 'SCHEDULE E/W RULE       MESSAGE' TO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           IF WS-F-CNT = 0
               MOVE '   NONE - EVERY SCHEDULE VALID' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-F-CNT
               STRING WF-SCHED(WS-I) ' ' WF-SEV(WS-I) '   '
                      WF-RULE(WS-I) ' ' WF-MSG(WS-I)
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM.
       7000-SUMMARY.
           MOVE 'SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-C-SCHED TO RP-E-CNT
           STRING 'SCHEDULES CHECKED             ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-OK TO RP-E-CNT
           STRING 'VALID                         ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-WARN TO RP-E-CNT
           STRING 'WITH WARNINGS                 ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-ERR TO RP-E-CNT
           STRING 'WITH ERRORS                   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-MISS TO RP-E-CNT
           STRING 'REQUIRED SCHEDULES MISSING    ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
