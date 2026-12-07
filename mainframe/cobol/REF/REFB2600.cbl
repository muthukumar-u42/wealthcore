      *================================================================*
      * REFB2600 - DAILY PRICE EXTRACT AND POSTGRES PRICE SYNC         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFPRXT STEP PX010 (DAILY 18:00 ET, AFTER JREFPRCL).      *
      * EVERY WCL.REF.PRICEDLY.KSDS ROW OF THE BUSINESS DATE:          *
      *  1 WRITES A DT RECORD TO WCL.REF.JREFPRXT.PRICEXT(+1) (HD /    *
      *    TL WITH COUNT AND HASH TOTAL), FOR THE REPORTING PORTAL;    *
      *  2 WHEN DATASRC IS SET, UPSERTS WCL_REF.REF_PRICE SO THE       *
      *    PRICE-AS-OF SERVICE (REFSP012) ANSWERS FROM THE SAME PRICE  *
      *    THE BATCH VALUED WITH. ONE COMMIT AT THE END.               *
      * USABLE = N WHILE PENDING REVIEW (REF-BR-021).                  *
      * IDEMPOTENT: A RERUN REWRITES THE SAME ROWS (UPD_SEQ + 1).      *
      * NO PRICE TODAY (NO prices.yaml): HD/TL ONLY, RC 0.             *
      * RC 0 OK; RC 8 SQL / CONTROL FAILURE (REF-SYNC, ROLLED BACK).   *
      * READ : PRICEDLY       OUT: PRICEXT, WCL_REF.REF_PRICE          *
      * RULES: REF-BR-020, REF-BR-021, REF-BR-023                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB2600.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PRC-FILE     ASSIGN TO PRICEDLY
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT XT-FILE      ASSIGN TO PRICEXT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PRC-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  XT-FILE RECORDING MODE F.
       01  XT-REC                       PIC X(120).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY WCSPWS.
       COPY REFCPRIC.
       COPY REFCPXT.
       01  WS-FS-PR                     PIC X(2).
       01  WS-PR-EOF                    PIC X(1) VALUE 'N'.
       01  WS-SYNC                      PIC X(1) VALUE 'N'.
       01  WS-SQL-OK                    PIC X(1) VALUE 'Y'.
       01  WS-CNT                       PIC 9(7) VALUE 0.
       01  WS-HELD                      PIC 9(7) VALUE 0.
       01  WS-UPS                       PIC 9(7) VALUE 0.
       01  WS-HASH                      PIC S9(13)V9(6) COMP-3 VALUE 0.
       01  WS-E-HASH                    PIC -(13)9.9(6).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-DATE                    PIC X(8).
       01  WS-H-SRC                     PIC X(4).
       01  WS-H-RANK                    PIC S9(9) COMP-3.
       01  WS-H-TYPE                    PIC X(6).
       01  WS-H-STATUS                  PIC X(16).
       01  WS-H-PRICE                   PIC S9(9)V9(6) COMP-3.
       01  WS-H-PREV                    PIC S9(9)V9(6) COMP-3.
       01  WS-H-CHG                     PIC S9(5)V9(4) COMP-3.
       01  WS-H-STALE                   PIC X(2).
       01  WS-H-UNCH                    PIC S9(9) COMP-3.
       01  WS-H-USABLE                  PIC X(1).
       01  WS-H-RUN                     PIC X(16).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFB2600' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PRC-FILE
           OPEN OUTPUT XT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PRICEDLY' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-CONNECT
           INITIALIZE REF-PRICEXT-REC
           MOVE 'HD'          TO PX-REC-TYPE
           MOVE 'REFPRICEXT'  TO PX-FILE-ID
           MOVE RX-BUS-DATE   TO PX-BUS-DATE
           MOVE RX-RUN-ID     TO PX-RUN-ID
           WRITE XT-REC FROM REF-PRICEXT-REC
           PERFORM UNTIL WS-PR-EOF = 'Y'
               READ PRC-FILE INTO REF-PRICE-REC
                   AT END MOVE 'Y' TO WS-PR-EOF
               END-READ
               IF WS-PR-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF PR-PRICE-DATE = RX-BUS-DATE
                       PERFORM 2000-ONE-PRICE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-SYNC = 'Y' AND WS-SQL-OK = 'Y'
               EXEC SQL COMMIT END-EXEC
               IF SQLCODE NOT = 0
                   PERFORM 9100-SQL-FAIL
               END-IF
           END-IF
           INITIALIZE REF-PRICEXT-REC
           MOVE 'TL'     TO PX-REC-TYPE
           MOVE WS-CNT   TO PX-TL-COUNT
           MOVE WS-HASH  TO PX-TL-HASH
           MOVE WS-HELD  TO PX-TL-HELD
           WRITE XT-REC FROM REF-PRICEXT-REC
           MOVE WS-HASH TO WS-E-HASH
           DISPLAY 'REFB2600 PRICES ' WS-CNT ' PENDING REVIEW '
                   WS-HELD ' HASH ' WS-E-HASH ' PG UPSERTS ' WS-UPS
                   ' SYNC ' WS-SYNC
           MOVE WS-CNT  TO WS-CTL-COUNT
           MOVE WS-HASH TO WS-CTL-AMOUNT
           CLOSE PRC-FILE XT-FILE REJECT-FILE AUDHIST-FILE
           IF WS-CONNECTED = 'Y'
               EXEC SQL CONNECT RESET END-EXEC
               MOVE 'N' TO WS-CONNECTED
           END-IF
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-CONNECT.
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           IF WS-DATASRC = SPACES
               DISPLAY 'REFB2600 NO DATASRC - EXTRACT ONLY'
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
           MOVE 'Y' TO WS-CONNECTED WS-SYNC.
      *> RULE REF-BR-021 A PRICE PENDING REVIEW IS NOT USABLE
       2000-ONE-PRICE.
           ADD 1 TO WS-CNT
           ADD PR-PRICE TO WS-HASH
           INITIALIZE REF-PRICEXT-REC
           MOVE 'DT'              TO PX-REC-TYPE
           MOVE PR-SECURITY-ID    TO PX-SECURITY-ID
           MOVE PR-PRICE-DATE     TO PX-PRICE-DATE
           MOVE PR-PRICE          TO PX-PRICE
           MOVE PR-PREV-PRICE     TO PX-PREV-PRICE
           MOVE PR-CHANGE-PCT     TO PX-CHANGE-PCT
           MOVE PR-SOURCE         TO PX-SOURCE
           MOVE PR-SOURCE-RANK    TO PX-SOURCE-RANK
           MOVE PR-PRICE-TYPE     TO PX-PRICE-TYPE
           MOVE PR-STATUS         TO PX-STATUS
           MOVE PR-STALE-FLAG     TO PX-STALE-FLAG
           MOVE PR-UNCHANGED-DAYS TO PX-UNCHANGED-DAYS
           IF PR-STATUS = 'PR'
               MOVE 'N' TO PX-USABLE
               ADD 1 TO WS-HELD
           ELSE
               MOVE 'Y' TO PX-USABLE
           END-IF
           WRITE XT-REC FROM REF-PRICEXT-REC
           ADD 1 TO WS-WRITE-CNT
           IF WS-SYNC = 'Y' AND WS-SQL-OK = 'Y'
               PERFORM 3000-UPSERT
           END-IF.
       3000-UPSERT.
           MOVE PR-SECURITY-ID    TO WS-H-SEC
           MOVE PR-PRICE-DATE     TO WS-H-DATE
           MOVE PR-SOURCE         TO WS-H-SRC
           MOVE PR-SOURCE-RANK    TO WS-H-RANK
           MOVE PR-PRICE-TYPE     TO WS-H-TYPE
           EVALUATE PR-STATUS
               WHEN 'OK'   MOVE 'VALID'          TO WS-H-STATUS
               WHEN 'PR'   MOVE 'PENDING-REVIEW' TO WS-H-STATUS
               WHEN 'CF'   MOVE 'CARRIED-FWD'    TO WS-H-STATUS
               WHEN OTHER  MOVE 'LOADED'         TO WS-H-STATUS
           END-EVALUATE
           MOVE PR-PRICE          TO WS-H-PRICE
           MOVE PR-PREV-PRICE     TO WS-H-PREV
           MOVE PR-CHANGE-PCT     TO WS-H-CHG
           MOVE PR-STALE-FLAG     TO WS-H-STALE
           MOVE PR-UNCHANGED-DAYS TO WS-H-UNCH
           MOVE PX-USABLE         TO WS-H-USABLE
           MOVE RX-RUN-ID         TO WS-H-RUN
           EXEC SQL
               INSERT INTO WCL_REF.REF_PRICE
                   (SECURITY_ID, PRICE_DATE, SOURCE, SOURCE_RANK,
                    PRICE, PRICE_TYPE, STATUS, PREV_PRICE, CHANGE_PCT,
                    STALE_FLAG, UNCHANGED_DAYS, USABLE, RUN_ID)
               VALUES (TRIM(:WS-H-SEC),
                    TO_DATE(:WS-H-DATE, 'YYYYMMDD'),
                    TRIM(:WS-H-SRC), :WS-H-RANK, :WS-H-PRICE,
                    TRIM(:WS-H-TYPE), TRIM(:WS-H-STATUS), :WS-H-PREV,
                    :WS-H-CHG, NULLIF(TRIM(:WS-H-STALE), ''),
                    :WS-H-UNCH, :WS-H-USABLE, :WS-H-RUN)
               ON CONFLICT ON CONSTRAINT REF_PRICE_PK DO UPDATE SET
                    SOURCE = EXCLUDED.SOURCE,
                    SOURCE_RANK = EXCLUDED.SOURCE_RANK,
                    PRICE = EXCLUDED.PRICE,
                    PRICE_TYPE = EXCLUDED.PRICE_TYPE,
                    STATUS = EXCLUDED.STATUS,
                    PREV_PRICE = EXCLUDED.PREV_PRICE,
                    CHANGE_PCT = EXCLUDED.CHANGE_PCT,
                    STALE_FLAG = EXCLUDED.STALE_FLAG,
                    UNCHANGED_DAYS = EXCLUDED.UNCHANGED_DAYS,
                    USABLE = EXCLUDED.USABLE,
                    RUN_ID = EXCLUDED.RUN_ID,
                    UPD_TS = NOW(),
                    UPD_SEQ = REF_PRICE.UPD_SEQ + 1
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9100-SQL-FAIL
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-UPS.
       9100-SQL-FAIL.
           MOVE 'N' TO WS-SQL-OK
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE 8 TO ER-SEVERITY
           MOVE 'REF-SYNC' TO ER-RULE-ID
           MOVE 'WCL_REF.REF_PRICE' TO ER-RECORD-KEY
           MOVE SPACES TO ER-MESSAGE
           STRING 'PRICE SYNC SQL ERROR ' WS-E-SQLCODE ' ' SQLSTATE
                  ' - ROLLED BACK, EXTRACT STILL WRITTEN'
               DELIMITED BY SIZE INTO ER-MESSAGE
           DISPLAY 'REFB2600 ' ER-MESSAGE
           IF WS-CONNECTED = 'Y'
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
       9999-END-OF-PROGRAM.
           GOBACK.
