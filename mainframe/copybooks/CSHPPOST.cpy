      *================================================================*
      * CSHPPOST - MONTH-END INTEREST POSTING PARAGRAPHS (PROC COPY)   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * USED BY CSHB3300 (SW CREDIT) AND CSHB4300 (MI CHARGE).         *
      * REQUIRES: CSHCACCR, CSHCBALM, CSHCMOVE, GLXCPOST, WCSEQLNK,    *
      * WCPGMWS, CSHWPOST IN WS; FD ACCR-FILE (CAF-KEY, DYNAMIC),      *
      * BAL-FILE (CBF-KEY, RANDOM), MOVE-FILE (MOVE-OUT X(150)),       *
      * GLPOST-FILE (GLPOST-REC X(250)). THE CALLER SETS WS-PST-TYPE / *
      * -EVENT / -MVTYPE AND CODES 4500-APPLY-TO-BALANCE, WHICH SETS   *
      * MV-AMOUNT AND MV-BUCKET AND UPDATES CSH-BALANCE-REC.           *
      *----------------------------------------------------------------*
      *> RULE CSH-BR-012 EVERY OPEN ACCRUAL OF A CLOSED MONTH IS ROUNDED
      *> ONCE (HALF-UP) AND POSTED; THE RECORD IS MARKED P (NO REPOST)
       4000-POST-ALL.
           MOVE RX-BUS-DATE(1:6) TO WS-CUR-PERIOD
           MOVE 'N' TO WS-PST-END
           MOVE LOW-VALUES TO CAF-KEY
           START ACCR-FILE KEY IS NOT LESS THAN CAF-KEY
               INVALID KEY MOVE 'Y' TO WS-PST-END
           END-START
           PERFORM UNTIL WS-PST-END = 'Y'
               READ ACCR-FILE NEXT RECORD INTO CSH-ACCRUAL-REC
                   AT END MOVE 'Y' TO WS-PST-END
               END-READ
               IF WS-PST-END = 'N'
                   ADD 1 TO WS-READ-CNT
                   IF CA-TYPE = WS-PST-TYPE AND CA-OPEN AND
                      CA-PERIOD < WS-CUR-PERIOD
                       PERFORM 4100-POST-ONE
                   END-IF
               END-IF
           END-PERFORM.
       4100-POST-ONE.
           COMPUTE WS-PST-AMT ROUNDED = CA-MTD-ACCR
           IF WS-PST-AMT NOT = 0
               MOVE CA-ACCOUNT-NO TO CBF-KEY
               READ BAL-FILE INTO CSH-BALANCE-REC
                   INVALID KEY
                       MOVE 'CSH-BR-003'  TO ER-RULE-ID
                       MOVE 8             TO ER-SEVERITY
                       MOVE CA-KEY        TO ER-RECORD-KEY
                       MOVE 'INTEREST FOR AN ACCOUNT WITH NO BALANCE'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
                       EXIT PARAGRAPH
               END-READ
               INITIALIZE CSH-MOVE-REC
               PERFORM 4500-APPLY-TO-BALANCE
               PERFORM 4200-RECORD-MOVE
               PERFORM 4300-POST-GL
           ELSE
               MOVE SPACES TO MV-MOVE-ID
           END-IF
           MOVE 'P'         TO CA-STATUS
           MOVE WS-PST-AMT  TO CA-POSTED-AMT
           MOVE RX-BUS-DATE TO CA-POST-DATE
           MOVE MV-MOVE-ID  TO CA-MOVE-ID
           MOVE RX-RUN-ID   TO CA-RUN-ID
           REWRITE CAF-REC FROM CSH-ACCRUAL-REC
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT
           ADD WS-PST-AMT TO WS-CTL-AMOUNT
           MOVE CA-MTD-ACCR TO WS-PST-ED-MTD
           MOVE WS-PST-AMT  TO WS-PST-ED-AMT
           DISPLAY WS-PGM-ID ' ' CA-ACCOUNT-NO ' ' CA-TYPE ' '
                   CA-PERIOD ' MTD ' WS-PST-ED-MTD ' POSTED '
                   WS-PST-ED-AMT ' ' MV-MOVE-ID.
      *> RULE CSH-BR-003 THE MOVE CARRIES SOURCE APP + REFERENCE
       4200-RECORD-MOVE.
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE CA-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE WS-PST-MVTYPE TO MV-TYPE
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE CB-LAST-MOVE-DATE
           MOVE 'CSH'         TO MV-SOURCE-APP
           STRING WS-PST-EVENT ' ' CA-PERIOD
               DELIMITED BY SIZE INTO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           ADD 1 TO WS-MV-CNT
           ADD MV-AMOUNT TO WS-MV-HASH.
      *> RULE GLX-BR-010 POSTING REQUEST; TEMPLATE BY GP-EVENT/ZZ
       4300-POST-GL.
           MOVE SPACES TO GLX-POST-REQ
           INITIALIZE GP-AMOUNTS
           MOVE 'PR'            TO GP-REC-TYPE
           MOVE 'CSH'           TO GP-SOURCE-APP
           MOVE WS-PST-EVENT    TO GP-EVENT
           MOVE 'ZZ'            TO GP-PRODUCT
           MOVE ' '             TO GP-CAPACITY
           MOVE '000000'        TO GP-COST-CTR
           MOVE MV-MOVE-ID      TO GP-SOURCE-REF
           MOVE RX-BUS-DATE     TO GP-BUS-DATE
           MOVE CA-LAST-ACCR-DATE TO GP-ORIG-DATE
           MOVE RX-RUN-ID       TO GP-RUN-ID
           MOVE 'N'             TO GP-REVERSAL-IND
           MOVE WS-PST-AMT      TO GP-AMT-NET GP-AMT-PRINCIPAL
           PERFORM 9510-WRITE-POST.
       8100-HEADERS.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT
           PERFORM 9520-POST-HEADER.
       8200-TRAILERS.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE WS-MV-CNT     TO FH-CTL-COUNT
           MOVE WS-MV-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT
           PERFORM 9530-POST-TRAILER.
