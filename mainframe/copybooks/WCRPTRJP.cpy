      *================================================================*
      * WCRPTRJP - DECISION REPORT: REJECTIONS / EXCEPTIONS / BREAKS   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * 8500-REJ-SECTION LISTS EVERY REJECT/EXCEPTION THE APP RAISED   *
      * ON THE BUSINESS DATE (ALL JOBS, SORTED BY SEVERITY / RULE),    *
      * THEN COUNTS BY SEVERITY AND BY RULE. NEEDS WCRPTWS, WCRPTRJW,  *
      * WCRPTP AND FD DECIN-FILE / 01 DECIN-REC PIC X(400).            *
      * SEVERITY: 00 INFO (DECISION NOTED), 04 WARNING / OVERRIDE,     *
      * 08 ERROR (RECORD REJECTED / HELD), 12 SEVERE.                  *
      * RULES : BO-006, WC-NFR-004                                     *
      *================================================================*
       8500-REJ-SECTION.
           MOVE SPACES TO RP-SECTION RP-COLHDR1
           STRING 'REJECTIONS, EXCEPTIONS AND BREAKS RAISED ON THE '
                  'BUSINESS DATE (ALL JOBS, WORST FIRST)'
                  DELIMITED BY SIZE INTO RP-SECTION
           STRING 'SV RULE         JOB      PROGRAM  RECORD KEY'
                  '               MESSAGE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           INITIALIZE RJ-CTL
           OPEN INPUT DECIN-FILE
           PERFORM UNTIL RJ-EOF = 'Y'
               READ DECIN-FILE INTO RJ-IN-REC
                   AT END MOVE 'Y' TO RJ-EOF
               END-READ
               IF RJ-EOF NOT = 'Y' AND RJ-REC-TYPE = 'ER' AND
                  RJ-BUS-DATE = RX-BUS-DATE
                   PERFORM 8510-REJ-LINE
               END-IF
           END-PERFORM
           CLOSE DECIN-FILE
           IF RJ-TODAY-CNT = 0
               MOVE '   NONE - NO REJECTIONS OR EXCEPTIONS TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           PERFORM 8520-REJ-SUMMARY.
       8510-REJ-LINE.
           ADD 1 TO RJ-TODAY-CNT
           EVALUATE TRUE
               WHEN RJ-SEVERITY < 4  ADD 1 TO RJ-SEV-CNT(1)
               WHEN RJ-SEVERITY < 8  ADD 1 TO RJ-SEV-CNT(2)
               WHEN RJ-SEVERITY < 12 ADD 1 TO RJ-SEV-CNT(3)
               WHEN OTHER            ADD 1 TO RJ-SEV-CNT(4)
           END-EVALUATE
           PERFORM VARYING RJ-I FROM 1 BY 1
                   UNTIL RJ-I > RJ-RULE-CNT
                      OR RJ-R-ID(RJ-I) = RJ-RULE-ID
               CONTINUE
           END-PERFORM
           IF RJ-I > RJ-RULE-CNT AND RJ-RULE-CNT < 60
               ADD 1 TO RJ-RULE-CNT
               MOVE RJ-RULE-CNT TO RJ-I
               MOVE RJ-RULE-ID TO RJ-R-ID(RJ-I)
               MOVE 0 TO RJ-R-CNT(RJ-I) RJ-R-MAXSEV(RJ-I)
           END-IF
           IF RJ-I <= RJ-RULE-CNT
               ADD 1 TO RJ-R-CNT(RJ-I)
               IF RJ-SEVERITY > RJ-R-MAXSEV(RJ-I)
                   MOVE RJ-SEVERITY TO RJ-R-MAXSEV(RJ-I)
               END-IF
           END-IF
           MOVE SPACES TO RP-TEXT
           STRING RJ-SEVERITY ' ' RJ-RULE-ID ' ' RJ-JOB ' '
                  RJ-PROGRAM ' ' RJ-RECORD-KEY(1:24) ' '
                  RJ-MESSAGE(1:58)
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF RJ-FIELD-NAME NOT = SPACES
               STRING '                                    '
                      '                 FIELD ' RJ-FIELD-NAME(1:20)
                      ' = ' RJ-FIELD-VALUE(1:40)
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       8520-REJ-SUMMARY.
           MOVE 'REJECTION / EXCEPTION SUMMARY BY SEVERITY AND RULE'
             TO RP-SECTION
           MOVE 'RULE         COUNT    MAX SEVERITY' TO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING RJ-I FROM 1 BY 1 UNTIL RJ-I > RJ-RULE-CNT
               MOVE RJ-R-CNT(RJ-I) TO RP-E-CNT
               MOVE RJ-R-MAXSEV(RJ-I) TO RJ-E-SEV
               STRING RJ-R-ID(RJ-I) ' ' RP-E-CNT '    ' RJ-E-SEV
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'TOTAL RAISED TODAY ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-SEV-CNT(1) TO RP-E-CNT
           STRING '  INFO / NOTED   (00-03) ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-SEV-CNT(2) TO RP-E-CNT
           STRING '  WARNING        (04-07) ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-SEV-CNT(3) TO RP-E-CNT
           STRING '  ERROR / HELD   (08-11) ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-SEV-CNT(4) TO RP-E-CNT
           STRING '  SEVERE         (12+)   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
