      *================================================================*
      * CLIPCOMN - CLI BATCH COMMON PROCEDURES                          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * REQUIRES: CLIWCOMN, CLICACCT, CLICCLNT IN WORKING STORAGE AND  *
      * ACT-FILE (DD CLIACCT, ACCESS DYNAMIC, KEY ACTF-KEY).            *
      *  8000-LOAD-ACCOUNTS  ACCOUNT -> CLIENT TABLE (NO AIX LOCALLY;  *
      *                      THE SRS AIX ON CLIENT_ID IS EMULATED)     *
      *  8100-ADD-MONTHS     WS-DT-IN + WS-DT-MONTHS -> WS-DT-OUT       *
      *                      (DAY CLAMPED TO THE MONTH END)            *
      *  8150-ADD-DAYS       WS-DT-IN + WS-DT-DAYS   -> WS-DT-OUT       *
      *  8500-CLIENT-ACCOUNTS APPLY WS-ACT-OP TO EVERY ACCOUNT OF      *
      *                      CC-CLIENT-ID: SYNC / RSTA / RSTD / STAT   *
      *================================================================*
       8000-LOAD-ACCOUNTS.
           MOVE 0 TO WS-ACT-N
           MOVE LOW-VALUES TO ACTF-KEY
           START ACT-FILE KEY IS NOT LESS THAN ACTF-KEY
               INVALID KEY MOVE '10' TO WS-FS-ACT
           END-START
           PERFORM UNTIL WS-FS-ACT = '10'
               READ ACT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE '10' TO WS-FS-ACT
               END-READ
               IF WS-FS-ACT NOT = '10' AND WS-ACT-N < 3000
                   PERFORM 8050-ADD-ACCT-TAB
               END-IF
           END-PERFORM
           MOVE '00' TO WS-FS-ACT.
       8050-ADD-ACCT-TAB.
           ADD 1 TO WS-ACT-N
           MOVE AC-ACCOUNT-NO  TO AT-ACCOUNT(WS-ACT-N)
           MOVE AC-CLIENT-ID   TO AT-CLIENT(WS-ACT-N)
           MOVE AC-OPEN-DATE   TO AT-OPEN-DATE(WS-ACT-N)
           MOVE AC-BRANCH      TO AT-BRANCH(WS-ACT-N)
           MOVE AC-PRIMARY-ADV TO AT-ADVISOR(WS-ACT-N)
           MOVE AC-STATUS      TO AT-STATUS(WS-ACT-N).
      *    EARLIEST OPEN DATE / FIRST BRANCH OF THE CURRENT CLIENT
       8060-CLIENT-SUMMARY.
           MOVE 99999999 TO WS-EARLIEST-OPEN
           MOVE SPACES TO WS-FIRST-BRANCH WS-FIRST-ADVISOR
           MOVE 0 TO WS-ACT-HITS
           PERFORM VARYING WS-AX FROM 1 BY 1 UNTIL WS-AX > WS-ACT-N
               IF AT-CLIENT(WS-AX) = CC-CLIENT-ID
                   ADD 1 TO WS-ACT-HITS
                   IF WS-FIRST-BRANCH = SPACES
                       MOVE AT-BRANCH(WS-AX)  TO WS-FIRST-BRANCH
                       MOVE AT-ADVISOR(WS-AX) TO WS-FIRST-ADVISOR
                   END-IF
                   IF AT-OPEN-DATE(WS-AX) < WS-EARLIEST-OPEN
                       MOVE AT-OPEN-DATE(WS-AX) TO WS-EARLIEST-OPEN
                   END-IF
               END-IF
           END-PERFORM.
       8100-ADD-MONTHS.
           MOVE WS-DT-IN TO WS-DT-NUM
           COMPUTE WS-DT-TOTM = WS-DT-Y * 12 + WS-DT-M - 1
                              + WS-DT-MONTHS
           COMPUTE WS-DT-Y = WS-DT-TOTM / 12
           COMPUTE WS-DT-M = FUNCTION MOD(WS-DT-TOTM, 12) + 1
           PERFORM UNTIL FUNCTION TEST-DATE-YYYYMMDD(WS-DT-NUM) = 0
               SUBTRACT 1 FROM WS-DT-D
           END-PERFORM
           MOVE WS-DT-NUM TO WS-DT-OUT.
       8150-ADD-DAYS.
           COMPUTE WS-DT-OUT = FUNCTION DATE-OF-INTEGER(
                   FUNCTION INTEGER-OF-DATE(WS-DT-IN) + WS-DT-DAYS).
       8500-CLIENT-ACCOUNTS.
           MOVE 0 TO WS-ACT-HITS
           PERFORM VARYING WS-AX FROM 1 BY 1 UNTIL WS-AX > WS-ACT-N
               IF AT-CLIENT(WS-AX) = CC-CLIENT-ID
                   MOVE AT-ACCOUNT(WS-AX) TO ACTF-KEY
                   READ ACT-FILE INTO CLI-ACCOUNT-REC
                       INVALID KEY MOVE '23' TO WS-FS-ACT
                   END-READ
                   IF WS-FS-ACT = '00'
                       MOVE 'N' TO WS-ACT-CHANGED
                       PERFORM 8510-ACCT-OP
                       IF WS-ACT-CHANGED = 'Y'
                           MOVE CLI-ACCOUNT-REC TO ACTF-REC
                           REWRITE ACTF-REC
                           MOVE AC-STATUS TO AT-STATUS(WS-AX)
                           ADD 1 TO WS-ACT-HITS
                       END-IF
                   END-IF
                   MOVE '00' TO WS-FS-ACT
               END-IF
           END-PERFORM.
       8510-ACCT-OP.
           EVALUATE WS-ACT-OP
               WHEN 'SYNC'
                   MOVE CLI-ACCOUNT-REC TO WS-ACCT-BEFORE
                   PERFORM 8520-SYNC-FIELDS
                   IF CLI-ACCOUNT-REC NOT = WS-ACCT-BEFORE
                       MOVE 'Y' TO WS-ACT-CHANGED
                   END-IF
               WHEN 'RSTA'
                   PERFORM 8530-ADD-RESTRICTION
               WHEN 'RSTD'
                   PERFORM 8540-DEL-RESTRICTION
               WHEN 'STAT'
                   PERFORM 8550-SET-STATUS
           END-EVALUATE.
      *> RULE CLI-BR-022 RATING, WATCH RESULT AND REVIEW DATES ARE
      *> MIRRORED ON EVERY ACCOUNT OF THE CLIENT (READ BY ORD CLIU1010)
       8520-SYNC-FIELDS.
           MOVE CC-RISK-RATING      TO AC-AML-RATING
           EVALUATE TRUE
               WHEN CC-WATCH-BLOCKED  MOVE 'T' TO AC-WATCH-HIT
               WHEN CC-WATCH-REVIEW   MOVE 'R' TO AC-WATCH-HIT
               WHEN OTHER             MOVE 'N' TO AC-WATCH-HIT
           END-EVALUATE
           MOVE CC-NEXT-REVIEW-DATE TO AC-KYC-NEXT-REVIEW
           MOVE CC-PROFILE-DATE     TO AC-PROFILE-DATE
           MOVE CC-RISK-TOLERANCE   TO AC-RISK-TOLERANCE
           IF CC-WH-BACKUP
               MOVE 'B' TO AC-TIN-STATUS
           ELSE
               MOVE 'V' TO AC-TIN-STATUS
           END-IF
           IF CC-CITIZENSHIP NOT = 'US' AND CC-RESIDENCE NOT = 'US'
               MOVE 'Y' TO AC-NRA-FLAG
           ELSE
               MOVE 'N' TO AC-NRA-FLAG
           END-IF.
      *> RULE CLI-BR-030 RESTRICTION ADD (IDEMPOTENT, 5 SLOTS)
       8530-ADD-RESTRICTION.
           PERFORM VARYING WS-RX FROM 1 BY 1 UNTIL WS-RX > 5
               IF AC-RST-CODE(WS-RX) = WS-RST-CODE
                   IF AC-RST-EXPIRY(WS-RX) NOT = WS-RST-EXPIRY
                       MOVE WS-RST-EXPIRY TO AC-RST-EXPIRY(WS-RX)
                       MOVE 'Y' TO WS-ACT-CHANGED
                   END-IF
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM
           PERFORM VARYING WS-RX FROM 1 BY 1 UNTIL WS-RX > 5
               IF AC-RST-CODE(WS-RX) = SPACES
                   MOVE WS-RST-CODE   TO AC-RST-CODE(WS-RX)
                   MOVE WS-RST-EXPIRY TO AC-RST-EXPIRY(WS-RX)
                   MOVE 'Y' TO WS-ACT-CHANGED
                   DISPLAY WS-PGM-ID ' RESTRICTION ADDED ' AC-ACCOUNT-NO
                           ' ' WS-RST-CODE ' EXPIRES ' WS-RST-EXPIRY
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM
           DISPLAY WS-PGM-ID ' NO FREE RESTRICTION SLOT ' AC-ACCOUNT-NO
                   ' ' WS-RST-CODE.
       8540-DEL-RESTRICTION.
           PERFORM VARYING WS-RX FROM 1 BY 1 UNTIL WS-RX > 5
               IF AC-RST-CODE(WS-RX) = WS-RST-CODE
                   MOVE SPACES TO AC-RST-CODE(WS-RX)
                   MOVE 0      TO AC-RST-EXPIRY(WS-RX)
                   MOVE 'Y' TO WS-ACT-CHANGED
                   DISPLAY WS-PGM-ID ' RESTRICTION REMOVED '
                           AC-ACCOUNT-NO ' ' WS-RST-CODE
               END-IF
           END-PERFORM.
      *> RULE CLI-BR-031 STATUS LIFECYCLE PENDING > OPEN > RESTRICTED >
      *> CLOSING > CLOSED; NOTHING LEAVES CLOSING/CLOSED HERE
       8550-SET-STATUS.
           IF AC-STATUS = 'CLOSED' OR AC-STATUS = 'CLOSING'
               EXIT PARAGRAPH
           END-IF
           IF WS-NEW-STATUS = 'OPEN' AND AC-STATUS NOT = 'PENDING'
              AND AC-STATUS NOT = 'RESTRICT'
               EXIT PARAGRAPH
           END-IF
           IF AC-STATUS NOT = WS-NEW-STATUS
               MOVE WS-NEW-STATUS TO AC-STATUS
               MOVE RX-BUS-DATE   TO AC-STATUS-DATE
               MOVE 'Y' TO WS-ACT-CHANGED
               DISPLAY WS-PGM-ID ' ACCOUNT STATUS ' AC-ACCOUNT-NO ' '
                       AC-STATUS
           END-IF.
