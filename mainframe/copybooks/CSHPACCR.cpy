      *================================================================*
      * CSHPACCR - ACCRUAL DRIVER PARAGRAPHS (PROCEDURE COPYBOOK)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * USED BY CSHB3200 (SW) AND CSHB4200 (MI). REQUIRES IN WS:       *
      * CSHCACCR, CSHCACL, CSHCAOUT, WCBUSDT, WCPGMWS AND THE CSHWACCR *
      * FIELDS; FD ACCR-FILE (KEY CAF-KEY X(18)), ACCROUT-FILE         *
      * (ACCROUT-REC X(100)). THE CALLER SETS WS-ACC-ACCOUNT,          *
      * WS-ACC-BAL, WS-ACC-RATE AND PERFORMS 3000-ACCRUE-ACCOUNT.      *
      *----------------------------------------------------------------*
      *> RULE CSH-BR-012 EOD RUN ON BUSINESS DAY D ACCRUES D .. NEXT
      *> BUSINESS DAY - 1 AT D'S BALANCE (WEEKENDS AND HOLIDAYS CARRY
      *> THE PRIOR BALANCE); A MONTH END INSIDE THE GAP SPLITS IT.
       3500-SET-WINDOW.
           COMPUTE WS-INT = FUNCTION INTEGER-OF-DATE(BD-NEXT-DATE) - 1
           COMPUTE WS-THRU-ALL = FUNCTION DATE-OF-INTEGER(WS-INT)
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD-1
           MOVE 0 TO WS-THRU-2 WS-START-2 WS-PERIOD-2
           IF WS-THRU-ALL(1:6) = RX-BUS-DATE(1:6)
               MOVE WS-THRU-ALL TO WS-THRU-1
           ELSE
               MOVE WS-THRU-ALL(1:6) TO WS-PERIOD-2
               COMPUTE WS-START-2 = WS-PERIOD-2 * 100 + 1
               COMPUTE WS-INT =
                   FUNCTION INTEGER-OF-DATE(WS-START-2) - 1
               COMPUTE WS-THRU-1 = FUNCTION DATE-OF-INTEGER(WS-INT)
               MOVE WS-THRU-ALL TO WS-THRU-2
           END-IF
           DISPLAY WS-PGM-ID ' WINDOW ' RX-BUS-DATE ' THRU ' WS-THRU-1
                   ' SPLIT ' WS-START-2 '-' WS-THRU-2.
       3000-ACCRUE-ACCOUNT.
           MOVE WS-PERIOD-1 TO WS-ACC-PERIOD
           MOVE RX-BUS-DATE TO WS-ACC-START
           MOVE WS-THRU-1   TO WS-ACC-THRU
           PERFORM 3100-ACCRUE-PERIOD
           IF WS-THRU-2 > 0
               MOVE WS-PERIOD-2 TO WS-ACC-PERIOD
               MOVE WS-START-2  TO WS-ACC-START
               MOVE WS-THRU-2   TO WS-ACC-THRU
               PERFORM 3100-ACCRUE-PERIOD
           END-IF.
       3100-ACCRUE-PERIOD.
           INITIALIZE CSH-ACCRUAL-REC
           MOVE WS-ACC-ACCOUNT TO CA-ACCOUNT-NO
           MOVE WS-ACC-TYPE    TO CA-TYPE
           MOVE WS-ACC-PERIOD  TO CA-PERIOD
           MOVE CA-KEY         TO CAF-KEY
           MOVE 'N' TO WS-ACC-NEW
           READ ACCR-FILE INTO CSH-ACCRUAL-REC
               INVALID KEY
                   MOVE 'Y' TO WS-ACC-NEW
                   INITIALIZE CSH-ACCRUAL-REC
                   MOVE WS-ACC-ACCOUNT TO CA-ACCOUNT-NO
                   MOVE WS-ACC-TYPE    TO CA-TYPE
                   MOVE WS-ACC-PERIOD  TO CA-PERIOD
                   MOVE 'O'            TO CA-STATUS
                   MOVE WS-ACC-START   TO CA-FIRST-ACCR-DATE
           END-READ
           IF CA-POSTED
               MOVE 'CSH-BR-012'   TO ER-RULE-ID
               MOVE 8              TO ER-SEVERITY
               MOVE CA-KEY         TO ER-RECORD-KEY
               MOVE 'ACCRUAL INTO A PERIOD ALREADY POSTED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           ELSE
               MOVE WS-ACC-BAL    TO AL-BALANCE
               MOVE WS-ACC-RATE   TO AL-RATE
               MOVE WS-ACC-BASIS  TO AL-BASIS-CODE
               MOVE WS-ACC-THRU   TO AL-THRU-DATE
               CALL 'CSHU3220' USING CSH-ACCRUAL-REC CSH-ACCR-PARMS
               EVALUATE TRUE
                   WHEN AL-OK
                       PERFORM 3200-SAVE-ACCRUAL
                   WHEN AL-NOTHING-TO-DO
      *> RERUN OF THE SAME DATE: ALREADY ACCRUED THROUGH WS-ACC-THRU
                       CONTINUE
                   WHEN OTHER
                       MOVE 'CSH-BR-012' TO ER-RULE-ID
                       MOVE 8            TO ER-SEVERITY
                       MOVE CA-KEY       TO ER-RECORD-KEY
                       STRING 'ACCRUAL ENGINE RESULT ' AL-RESULT
                           DELIMITED BY SIZE INTO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
               END-EVALUATE
           END-IF.
       3200-SAVE-ACCRUAL.
           MOVE RX-RUN-ID TO CA-RUN-ID
           MOVE CSH-ACCRUAL-REC TO CAF-REC
           IF WS-ACC-NEW = 'Y'
               WRITE CAF-REC
           ELSE
               REWRITE CAF-REC
           END-IF
           INITIALIZE CSH-ACCR-OUT
           MOVE CA-ACCOUNT-NO TO AO-ACCOUNT-NO
           MOVE CA-TYPE       TO AO-TYPE
           MOVE RX-BUS-DATE   TO AO-BUS-DATE
           MOVE CA-PERIOD     TO AO-PERIOD
           MOVE AL-BALANCE    TO AO-BALANCE
           MOVE AL-RATE       TO AO-RATE
           MOVE AL-DAYS-ADDED TO AO-DAYS
           MOVE AL-DELTA      TO AO-ACCRUAL
           MOVE CA-MTD-ACCR   TO AO-MTD
           MOVE RX-RUN-ID     TO AO-RUN-ID
           WRITE ACCROUT-REC FROM CSH-ACCR-OUT
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT
           ADD AL-DELTA TO WS-ACC-TOTAL
           MOVE AL-BALANCE  TO WS-ED-BAL
           MOVE AL-RATE     TO WS-ED-RATE
           MOVE CA-MTD-ACCR TO WS-ED-MTD
           DISPLAY WS-PGM-ID ' ' CA-ACCOUNT-NO ' ' CA-TYPE ' '
                   CA-PERIOD ' BAL ' WS-ED-BAL ' RATE ' WS-ED-RATE
                   ' DAYS ' AL-DAYS-ADDED '/' CA-DAYS
                   ' MTD ' WS-ED-MTD.
