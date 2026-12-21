      *================================================================*
      * CSHB5600 - OFAC RE-SCREEN OF BENEFICIARIES                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHOFAC STEP OF020 (NIGHTLY, AFTER CLI-DAILY WATCH SCREEN)*
      * 1 REFRESH (WHEN DATASRC IS SET): THE BATCH MIRROR              *
      *   WCL.CLI.BENEF.KSDS IS RELOADED FROM WCL_CLI.CLI_BENEFICIARY  *
      *   (CLISP008 PAYLOAD); SCREEN RESULTS ALREADY ON THE MIRROR ARE *
      *   KEPT; ROWS NO LONGER IN DB2 ARE DELETED. WITHOUT DATASRC THE *
      *   MIRROR IS SCREENED AS IT IS (VSAM-ONLY BOXES, GOLDEN).       *
      * 2 RE-SCREEN EVERY ACTIVE BENEFICIARY AGAINST THE ACTIVE       *
      *   SYNTHETIC WATCH LIST (CLI-BR-021): HIT = JARO-WINKLER       *
      *   >= 0.9200 ON THE NORMALISED NAME (CLIU2210), OR THE SAME    *
      *   NAME TOKEN SET AND THE SAME DATE OF BIRTH. THE BEST HIT IS  *
      *   KEPT. REMOVED BENEFICIARIES ARE NOT SCREENED.                *
      *   NEW HIT        -> RESULT HIT, REJECT SEV 4 (COMPLIANCE)     *
      *   HIT REPORTED BEFORE ON THE SAME ENTRY -> RVW, SEV 2         *
      *   NO MATCH       -> CLR                                        *
      *   ACCOUNT ALREADY RST-OFAC -> ACCT-ACTION RSTOFAC; CLOSED      *
      *   ACCOUNT -> CLOSED (THE HIT IS STILL REPORTED).               *
      *   A BENEFICIARY WHOSE ACCOUNT IS NOT ON CLI.ACCOUNT IS         *
      *   REJECTED SEV 4 (CSH-BR-003 REFERENCE).                       *
      * 3 ONE RESULT PER SCREENED BENEFICIARY -> &&OFCRAW, SORTED BY  *
      *   RESULT (HIT, RVW, CLR) AND ACCOUNT (CSHSOFCR).              *
      * RESTART: FROM THE TOP (A HIT KEEPS ITS FIRST HIT DATE).        *
      * RC 4 = AT LEAST ONE NEW HIT OR REJECT.                         *
      * RULES : CLI-BR-021, CLI-BR-030, CSH-BR-030, CSH-BR-032         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB5600.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BEN-FILE     ASSIGN TO BENEF
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS BNF-KEY FILE STATUS IS WS-FS-BN.
           SELECT WL-FILE      ASSIGN TO WATCHLST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS WLF-KEY FILE STATUS IS WS-FS-WL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT RES-FILE     ASSIGN TO OFCRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BEN-FILE.
       01  BNF-REC.
           05  BNF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  WL-FILE.
       01  WLF-REC.
           05  WLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(140).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  RES-FILE RECORDING MODE F.
       01  RES-OUT                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY WCSPWS.
       COPY CLICBENF.
       COPY CLICWTCH.
       COPY CLICACCT.
       COPY CLICVDLK.
       COPY CSHCOFAC.
       01  WS-FS-BN                     PIC X(2).
       01  WS-FS-WL                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-SQL-OK                    PIC X(1) VALUE 'Y'.
       01  WS-DB                        PIC X(1) VALUE 'N'.
       01  WS-BEN-EOF                       PIC X(1).
       01  WS-FOUND                     PIC X(1).
       01  WS-ACCT-OK                   PIC X(1).
       01  WS-HIT                       PIC X(1).
       01  WS-SQL-ED                 PIC -9(9).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-R                         PIC 9(4) COMP.
       01  WS-BEST                      PIC S9(4) COMP.
       01  WS-BEST-SCORE                PIC 9V9(4).
       01  WS-BEST-TYPE                 PIC X(4).
       01  WS-THRESHOLD                 PIC 9V9(4) VALUE 0.9200.
       01  WS-RST-HIT                   PIC X(1).
       01  WS-WL-TAB.
           05  WS-WL-N                  PIC S9(4) COMP VALUE 0.
           05  WS-WL-E OCCURS 1000 TIMES.
               10  WT-ENTRY-ID          PIC X(10).
               10  WT-NAME              PIC X(60).
               10  WT-DOB               PIC 9(8).
               10  WT-PROGRAM           PIC X(10).
       01  WS-DB-TAB.
           05  WS-DB-N                  PIC S9(4) COMP VALUE 0.
           05  WS-DB-E OCCURS 5000 TIMES.
               10  DB-ID                PIC X(20).
       01  WS-DEL-TAB.
           05  WS-DEL-N                 PIC S9(4) COMP VALUE 0.
           05  WS-DEL-E OCCURS 5000 TIMES.
               10  DL-ID                PIC X(20).
       01  WS-K                         PIC S9(4) COMP.
       01  WS-CNT.
           05  WS-C-REFRESH             PIC 9(7) VALUE 0.
           05  WS-C-DELETED             PIC 9(7) VALUE 0.
           05  WS-C-SCREENED            PIC 9(7) VALUE 0.
           05  WS-C-REMOVED             PIC 9(7) VALUE 0.
           05  WS-C-CLR                 PIC 9(7) VALUE 0.
           05  WS-C-HIT                 PIC 9(7) VALUE 0.
           05  WS-C-RVW                 PIC 9(7) VALUE 0.
           05  WS-C-NOACCT              PIC 9(7) VALUE 0.
       01  WS-ED-SCORE                  PIC 9.9999.
       01  WS-MSG                       PIC X(120).
       01  WS-H.
           05  WS-H-ID                  PIC X(20).
           05  WS-H-ACCT                PIC X(10).
           05  WS-H-TIER                PIC X(1).
           05  WS-H-NAME                PIC X(40).
           05  WS-H-REL                 PIC X(8).
           05  WS-H-DOB                 PIC X(10).
           05  WS-H-SHARE               PIC S9(3)V99 COMP-3.
           05  WS-H-STATUS              PIC X(8).
           05  WS-H-ADDED               PIC X(10).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB5600' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O BEN-FILE
           OPEN INPUT WL-FILE ACCT-FILE
           OPEN OUTPUT RES-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-BN NOT = '00' OR WS-FS-WL NOT = '00'
              OR WS-FS-AC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON BENEF/WATCHLST/CLIACCT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-CONNECT
           IF WS-DB = 'Y' AND WS-SQL-OK = 'Y'
               PERFORM 1200-REFRESH
           END-IF
           IF WS-SQL-OK = 'Y'
               PERFORM 2000-LOAD-WATCHLIST
               PERFORM 3000-SCREEN-ALL
           END-IF
           IF WS-CONNECTED = 'Y'
               EXEC SQL COMMIT END-EXEC
           END-IF
           DISPLAY 'CSHB5600 TOTALS REFRESHED ' WS-C-REFRESH
                   ' DELETED ' WS-C-DELETED
                   ' SCREENED ' WS-C-SCREENED
                   ' REMOVED ' WS-C-REMOVED
                   ' CLEAR ' WS-C-CLR ' NEW HITS ' WS-C-HIT
                   ' OPEN HITS ' WS-C-RVW
                   ' NO ACCOUNT ' WS-C-NOACCT
           CLOSE BEN-FILE WL-FILE ACCT-FILE RES-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-CONNECT.
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           IF WS-DATASRC = SPACES
               DISPLAY 'CSHB5600 REFRESH SKIPPED - NO DATASRC, MIRROR '
                       'SCREENED AS IT IS'
               EXIT PARAGRAPH
           END-IF
           DISPLAY 'DATASRC_USR' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBUSR FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_PWD' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBPWD FROM ENVIRONMENT-VALUE
           EXEC SQL
               CONNECT TO :WS-DATASRC USER :WS-DBUSR USING :WS-DBPWD
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-CONNECTED WS-DB.
      *> MIRROR = DB2 ROWS; SCREEN HISTORY OF A ROW IS KEPT
       1200-REFRESH.
      *> GixSQL cursor-init flag has no VALUE; -std=ibm WS is LOW-VALUES
           MOVE SPACE TO GIXSQL-CI-F-CSHB5600-CBEN
           EXEC SQL
               DECLARE CBEN CURSOR FOR
                 SELECT BENEFICIARY_ID,
                        COALESCE(PAYLOAD ->> 'account_no', ' '),
                        COALESCE(PAYLOAD ->> 'tier', ' '),
                        COALESCE(PAYLOAD ->> 'name', ' '),
                        COALESCE(PAYLOAD ->> 'relation', ' '),
                        COALESCE(PAYLOAD ->> 'dob', ' '),
                        CAST(COALESCE(PAYLOAD ->> 'share', '0')
                             AS NUMERIC(5,2)),
                        COALESCE(PAYLOAD ->> 'status', ' '),
                        COALESCE(PAYLOAD ->> 'added_on', ' ')
                   FROM WCL_CLI.CLI_BENEFICIARY
                  ORDER BY BENEFICIARY_ID
           END-EXEC
           EXEC SQL OPEN CBEN END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL SQLCODE NOT = 0
               EXEC SQL
                   FETCH CBEN INTO
                       :WS-H-ID, :WS-H-ACCT, :WS-H-TIER, :WS-H-NAME,
                       :WS-H-REL, :WS-H-DOB, :WS-H-SHARE,
                       :WS-H-STATUS, :WS-H-ADDED
               END-EXEC
               IF SQLCODE = 0
                   PERFORM 1300-UPSERT
               ELSE
                   IF SQLCODE NOT = 100
                       PERFORM 9100-SQL-FAIL
                   END-IF
               END-IF
           END-PERFORM
           EXEC SQL CLOSE CBEN END-EXEC
           IF WS-SQL-OK = 'Y'
               PERFORM 1400-DELETE-GONE
           END-IF.
       1300-UPSERT.
           IF WS-DB-N < 5000
               ADD 1 TO WS-DB-N
               MOVE WS-H-ID TO DB-ID(WS-DB-N)
           END-IF
           MOVE WS-H-ID TO BNF-KEY
           READ BEN-FILE INTO CLI-BENEF-REC
               INVALID KEY MOVE 'N' TO WS-FOUND
               NOT INVALID KEY MOVE 'Y' TO WS-FOUND
           END-READ
           IF WS-FOUND NOT = 'Y'
               INITIALIZE CLI-BENEF-REC
               MOVE WS-H-ID TO BN-BENEF-ID
           END-IF
           MOVE WS-H-ACCT   TO BN-ACCOUNT-NO
           MOVE WS-H-TIER   TO BN-TIER
           MOVE WS-H-NAME   TO BN-NAME
           MOVE WS-H-REL    TO BN-RELATION
           MOVE WS-H-SHARE  TO BN-SHARE
           MOVE WS-H-STATUS TO BN-STATUS
           MOVE 0 TO BN-DOB BN-ADDED-ON
           IF WS-H-DOB(1:4) IS NUMERIC AND WS-H-DOB(6:2) IS NUMERIC
              AND WS-H-DOB(9:2) IS NUMERIC
               STRING WS-H-DOB(1:4) WS-H-DOB(6:2) WS-H-DOB(9:2)
                   DELIMITED BY SIZE INTO BN-DOB
           ELSE
               IF WS-H-DOB(1:8) IS NUMERIC
                   MOVE WS-H-DOB(1:8) TO BN-DOB
               END-IF
           END-IF
           IF WS-H-ADDED(1:4) IS NUMERIC
              AND WS-H-ADDED(6:2) IS NUMERIC
              AND WS-H-ADDED(9:2) IS NUMERIC
               STRING WS-H-ADDED(1:4) WS-H-ADDED(6:2) WS-H-ADDED(9:2)
                   DELIMITED BY SIZE INTO BN-ADDED-ON
           END-IF
           IF WS-FOUND = 'Y'
               REWRITE BNF-REC FROM CLI-BENEF-REC
           ELSE
               WRITE BNF-REC FROM CLI-BENEF-REC
           END-IF
           IF WS-FS-BN NOT = '00'
               MOVE 'U0107' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON BENEF' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-C-REFRESH.
       1400-DELETE-GONE.
           MOVE 'N' TO WS-BEN-EOF
           MOVE LOW-VALUES TO BNF-KEY
           START BEN-FILE KEY IS NOT LESS THAN BNF-KEY
               INVALID KEY MOVE 'Y' TO WS-BEN-EOF
           END-START
           PERFORM UNTIL WS-BEN-EOF = 'Y'
               READ BEN-FILE NEXT INTO CLI-BENEF-REC
                   AT END MOVE 'Y' TO WS-BEN-EOF
               END-READ
               IF WS-BEN-EOF NOT = 'Y'
                   MOVE 'N' TO WS-FOUND
                   PERFORM VARYING WS-K FROM 1 BY 1
                           UNTIL WS-K > WS-DB-N OR WS-FOUND = 'Y'
                       IF DB-ID(WS-K) = BN-BENEF-ID
                           MOVE 'Y' TO WS-FOUND
                       END-IF
                   END-PERFORM
                   IF WS-FOUND = 'N' AND WS-DEL-N < 5000
                       ADD 1 TO WS-DEL-N
                       MOVE BN-BENEF-ID TO DL-ID(WS-DEL-N)
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-DEL-N
               MOVE DL-ID(WS-K) TO BNF-KEY
               DELETE BEN-FILE
               ADD 1 TO WS-C-DELETED
           END-PERFORM.
       2000-LOAD-WATCHLIST.
           PERFORM UNTIL WS-FS-WL NOT = '00'
               READ WL-FILE INTO CLI-WATCH-REC
                   AT END MOVE '10' TO WS-FS-WL
               END-READ
               IF WS-FS-WL = '00' AND WL-STATUS = 'A'
                  AND WS-WL-N < 1000
                   ADD 1 TO WS-WL-N
                   MOVE WL-ENTRY-ID  TO WT-ENTRY-ID(WS-WL-N)
                   MOVE WL-FULL-NAME TO WT-NAME(WS-WL-N)
                   MOVE WL-DOB       TO WT-DOB(WS-WL-N)
                   MOVE WL-PROGRAM   TO WT-PROGRAM(WS-WL-N)
               END-IF
           END-PERFORM.
       3000-SCREEN-ALL.
           MOVE 'N' TO WS-BEN-EOF
           MOVE LOW-VALUES TO BNF-KEY
           START BEN-FILE KEY IS NOT LESS THAN BNF-KEY
               INVALID KEY MOVE 'Y' TO WS-BEN-EOF
           END-START
           PERFORM UNTIL WS-BEN-EOF = 'Y'
               READ BEN-FILE NEXT INTO CLI-BENEF-REC
                   AT END MOVE 'Y' TO WS-BEN-EOF
               END-READ
               IF WS-BEN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF BN-ACTIVE
                       PERFORM 4000-ONE-BENEF
                   ELSE
                       ADD 1 TO WS-C-REMOVED
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE CLI-BR-021 JW >= 0.92 OR TOKEN SET + DOB
       4000-ONE-BENEF.
           ADD 1 TO WS-C-SCREENED
           MOVE 0 TO WS-BEST WS-BEST-SCORE
           MOVE SPACES TO WS-BEST-TYPE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-WL-N
               MOVE BN-NAME       TO JW-NAME-1
               MOVE WT-NAME(WS-I) TO JW-NAME-2
               CALL 'CLIU2210' USING CLI-VD-PARMS CLI-JW-PARMS
               MOVE 'N' TO WS-HIT
               IF JW-SCORE >= WS-THRESHOLD
                   MOVE 'Y' TO WS-HIT
               END-IF
               IF JW-TOKENS-EQUAL = 'Y' AND BN-DOB NOT = 0
                  AND BN-DOB = WT-DOB(WS-I)
                   MOVE 'Y' TO WS-HIT
               END-IF
               IF WS-HIT = 'Y' AND
                  (WS-BEST = 0 OR JW-SCORE > WS-BEST-SCORE)
                   MOVE WS-I TO WS-BEST
                   MOVE JW-SCORE TO WS-BEST-SCORE
                   IF JW-SCORE >= WS-THRESHOLD
                       MOVE 'JW' TO WS-BEST-TYPE
                   ELSE
                       MOVE 'TKDB' TO WS-BEST-TYPE
                   END-IF
               END-IF
           END-PERFORM
           INITIALIZE CSH-OFAC-RES
           MOVE BN-BENEF-ID   TO OF-BENEF-ID
           MOVE RX-BUS-DATE   TO OF-BUS-DATE
           MOVE BN-ACCOUNT-NO TO OF-ACCOUNT-NO
           MOVE BN-TIER       TO OF-TIER
           MOVE BN-NAME       TO OF-NAME
           MOVE BN-RELATION   TO OF-RELATION
           MOVE BN-DOB        TO OF-DOB
           MOVE BN-SHARE      TO OF-SHARE
           MOVE RX-RUN-ID     TO OF-RUN-ID
           MOVE 'NONE'        TO OF-ACCT-ACTION
           PERFORM 4200-ACCOUNT
           IF WS-BEST = 0
               MOVE 'CLR' TO OF-RESULT
               ADD 1 TO WS-C-CLR
               IF BN-SCREEN-RES = 'HIT' OR 'RVW'
                   DISPLAY 'CSHB5600 CLEARED ' BN-BENEF-ID
                           ' PREVIOUS HIT ' BN-WATCH-ENTRY
               END-IF
               MOVE SPACES TO BN-WATCH-ENTRY
               MOVE 0 TO BN-SCORE BN-HIT-DATE
           ELSE
               MOVE WT-ENTRY-ID(WS-BEST) TO OF-WATCH-ENTRY
               MOVE WT-PROGRAM(WS-BEST)  TO OF-WATCH-PROGRAM
               MOVE WS-BEST-SCORE        TO OF-SCORE
               MOVE WS-BEST-TYPE         TO OF-MATCH-TYPE
               IF (BN-SCREEN-RES = 'HIT' OR 'RVW')
                  AND BN-WATCH-ENTRY = WT-ENTRY-ID(WS-BEST)
                   MOVE 'RVW' TO OF-RESULT
                   ADD 1 TO WS-C-RVW
               ELSE
                   MOVE 'HIT' TO OF-RESULT
                   MOVE RX-BUS-DATE TO BN-HIT-DATE
                   ADD 1 TO WS-C-HIT
               END-IF
               MOVE BN-HIT-DATE          TO OF-HIT-DATE
               MOVE WT-ENTRY-ID(WS-BEST) TO BN-WATCH-ENTRY
               MOVE WS-BEST-SCORE        TO BN-SCORE
           END-IF
           MOVE OF-RESULT   TO BN-SCREEN-RES
           MOVE RX-BUS-DATE TO BN-SCREEN-DATE
           REWRITE BNF-REC FROM CLI-BENEF-REC
           IF WS-FS-BN NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON BENEF' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           EVALUATE OF-RESULT
               WHEN 'HIT'  MOVE 1 TO OF-PRIO
               WHEN 'RVW'  MOVE 2 TO OF-PRIO
               WHEN OTHER  MOVE 3 TO OF-PRIO
           END-EVALUATE
           WRITE RES-OUT FROM CSH-OFAC-RES
           ADD 1 TO WS-WRITE-CNT
           MOVE OF-SCORE TO WS-ED-SCORE
           DISPLAY 'CSHB5600 RESULT ' OF-BENEF-ID ' ' OF-ACCOUNT-NO
                   ' ' OF-RESULT ' ' OF-WATCH-ENTRY ' ' WS-ED-SCORE
                   ' ' OF-MATCH-TYPE ' ' OF-ACCT-ACTION
           IF OF-RESULT = 'HIT ' OR 'RVW '
               PERFORM 5000-HIT-REJECT
           END-IF.
       4200-ACCOUNT.
           MOVE 'Y' TO WS-ACCT-OK
           MOVE BN-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY MOVE 'N' TO WS-ACCT-OK
           END-READ
           IF WS-ACCT-OK NOT = 'Y'
               ADD 1 TO WS-C-NOACCT
               MOVE 'CSH-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE BN-BENEF-ID TO ER-RECORD-KEY
               MOVE 'BN-ACCOUNT-NO' TO ER-FIELD-NAME
               MOVE BN-ACCOUNT-NO TO ER-FIELD-VALUE
               MOVE 'BENEFICIARY ACCOUNT NOT ON CLI.ACCOUNT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE AC-CLIENT-ID TO OF-CLIENT-ID
           MOVE AC-STATUS    TO OF-ACCT-STATUS
           IF AC-STATUS = 'CLOSED'
               MOVE 'CLOSED' TO OF-ACCT-ACTION
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-RST-HIT
           PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > 5
               IF AC-RST-CODE(WS-R) = 'RST-OFAC'
                  AND (AC-RST-EXPIRY(WS-R) = 0
                   OR AC-RST-EXPIRY(WS-R) >= RX-BUS-DATE)
                   MOVE 'Y' TO WS-RST-HIT
               END-IF
           END-PERFORM
           IF WS-RST-HIT = 'Y'
               MOVE 'RSTOFAC' TO OF-ACCT-ACTION
           END-IF.
       5000-HIT-REJECT.
           MOVE 'CLI-BR-021'  TO ER-RULE-ID
           IF OF-RESULT = 'HIT '
               MOVE 4 TO ER-SEVERITY
           ELSE
               MOVE 2 TO ER-SEVERITY
           END-IF
           MOVE OF-BENEF-ID   TO ER-RECORD-KEY
           MOVE 'BN-NAME'     TO ER-FIELD-NAME
           MOVE OF-WATCH-ENTRY TO ER-FIELD-VALUE
           MOVE OF-SCORE TO WS-ED-SCORE
           MOVE SPACES TO WS-MSG
           IF OF-RESULT = 'HIT '
               STRING 'BENEFICIARY WATCH-LIST HIT ' OF-WATCH-ENTRY
                      ' SCORE ' WS-ED-SCORE ' ' OF-MATCH-TYPE
                      ' - COMPLIANCE REVIEW' DELIMITED BY SIZE
                   INTO WS-MSG
           ELSE
               STRING 'BENEFICIARY HIT ' OF-WATCH-ENTRY
                      ' STILL OPEN SINCE ' OF-HIT-DATE
                      ' - COMPLIANCE REVIEW' DELIMITED BY SIZE
                   INTO WS-MSG
           END-IF
           MOVE WS-MSG TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       9100-SQL-FAIL.
           MOVE SQLCODE TO WS-SQL-ED
           MOVE SPACES TO ER-MESSAGE
           STRING 'SQL ERROR SQLCODE ' WS-SQL-ED
                  ' ' SQLSTATE ' ' SQLERRMC
               DELIMITED BY SIZE INTO ER-MESSAGE
           EXEC SQL ROLLBACK END-EXEC
           MOVE 'N' TO WS-SQL-OK
           MOVE 8 TO ER-SEVERITY
           MOVE 'CSH-OFAC' TO ER-RULE-ID
           MOVE 'CONTROL' TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
