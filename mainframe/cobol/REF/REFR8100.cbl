      *================================================================*
      * REFR8100 - DAILY REFERENCE DATA TRANSACTION REPORT             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFRTRN STEP RT010 (DAILY 22:00 ET, AFTER JREFPRCL).      *
      *   1 EVERY PRICE RECORDED FOR THE BUSINESS DATE (PRICEDLY):     *
      *     WINNING SOURCE, TYPE, PRICE, SPLIT-ADJUSTED PRIOR, CHANGE%,*
      *     STATUS (OK ACCEPTED / PR PENDING REVIEW / CF CARRIED       *
      *     FORWARD / LD LOADED NOT VALIDATED) AND STALE FLAG;         *
      *     TOTALS BY STATUS AND BY WINNING SOURCE.                    *
      *   2 SECURITY MASTER MAINTENANCE APPLIED TODAY (SM-LAST-MAINT-  *
      *     DATE = BUSINESS DATE: ADDS, CHANGES, STATUS CHANGES, CA    *
      *     DELIST / RENAME), TOTALS BY RESULTING STATUS.              *
      * READ : PRICEDLY, REFSEC (KSDS, SEQUENTIAL)                     *
      * OUT  : RPTOUT -> WCL.REF.JREFRTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: REF-BR-004, REF-BR-020..024 (REPORTED), WC-NFR-004      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PRC-FILE     ASSIGN TO PRICEDLY
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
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
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-SM                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-E-PRICE                   PIC ZZZ,ZZZ,ZZ9.999999.
       01  WS-E-PREV                    PIC ZZZ,ZZZ,ZZ9.999999.
       01  WS-E-PCT                     PIC ----9.99.
       01  WS-E-VOL                     PIC ZZ,ZZZ,ZZZ,ZZ9.
       01  WS-PRC-CNT                   PIC 9(7) VALUE 0.
       01  WS-SEC-CNT                   PIC 9(7) VALUE 0.
      *> STATUS / SOURCE / MASTER-STATUS TALLIES (CODE + COUNT)
       01  WS-TALLY.
           05  WS-ST-N                  PIC S9(4) COMP VALUE 0.
           05  WS-ST OCCURS 12.
               10  WS-ST-CODE           PIC X(8).
               10  WS-ST-CNT            PIC 9(7).
           05  WS-SR-N                  PIC S9(4) COMP VALUE 0.
           05  WS-SR OCCURS 12.
               10  WS-SR-CODE           PIC X(8).
               10  WS-SR-CNT            PIC 9(7).
           05  WS-MS-N                  PIC S9(4) COMP VALUE 0.
           05  WS-MS OCCURS 12.
               10  WS-MS-CODE           PIC X(8).
               10  WS-MS-CNT            PIC 9(7).
       01  WS-STALE-CNT                 PIC 9(7) VALUE 0.
       01  WS-FV-CNT                    PIC 9(7) VALUE 0.
       01  WS-CODE                      PIC X(8).
       COPY REFCPRIC.
       COPY REFCSECM.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PRC-FILE SEC-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-SM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PRICEDLY/REFSEC' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'REF' TO RP-APP
           MOVE 'DAILY REFERENCE DATA TRANSACTION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-PRICES
           PERFORM 2000-MASTER
           PERFORM 8090-RPT-CLOSE
           COMPUTE WS-CTL-COUNT = WS-PRC-CNT + WS-SEC-CNT
           CLOSE PRC-FILE SEC-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE REF-BR-020..023 - THE DAY'S PRICE RECORDS AS VALIDATED
       1000-PRICES.
           MOVE 'PRICES RECORDED FOR THE BUSINESS DATE (PRICEDLY)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SECURITY     SRC  TYPE                 PRICE'
                  '         PRIOR (ADJ)  CHANGE% ST SF'
                  '          VOLUME'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PRC-FILE INTO REF-PRICE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PR-PRICE-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT WS-PRC-CNT
                   PERFORM 1100-PRICE-LINE
               END-IF
           END-PERFORM
           IF WS-PRC-CNT = 0
               MOVE '   NONE - NO PRICES RECORDED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           PERFORM 8040-RPT-BLANK
           MOVE WS-PRC-CNT TO RP-E-CNT
           STRING 'PRICES RECORDED       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ST-N
               MOVE WS-ST-CNT(WS-I) TO RP-E-CNT
               STRING '  STATUS ' WS-ST-CODE(WS-I) '     '
                      RP-E-CNT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SR-N
               MOVE WS-SR-CNT(WS-I) TO RP-E-CNT
               STRING '  SOURCE ' WS-SR-CODE(WS-I) '     '
                      RP-E-CNT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE WS-STALE-CNT TO RP-E-CNT
           STRING '  STALE (ST)          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-FV-CNT TO RP-E-CNT
           STRING '  FAIR VALUE (FV)     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       1100-PRICE-LINE.
           MOVE PR-PRICE      TO WS-E-PRICE
           MOVE PR-PREV-ADJ   TO WS-E-PREV
           MOVE PR-CHANGE-PCT TO WS-E-PCT
           MOVE PR-VOLUME     TO WS-E-VOL
           STRING PR-SECURITY-ID ' ' PR-SOURCE ' ' PR-PRICE-TYPE ' '
                  WS-E-PRICE ' ' WS-E-PREV ' ' WS-E-PCT ' '
                  PR-STATUS ' ' PR-STALE-FLAG ' ' WS-E-VOL
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE PR-STATUS TO WS-CODE
           PERFORM 1200-TALLY-STATUS
           MOVE PR-SOURCE TO WS-CODE
           PERFORM 1300-TALLY-SOURCE
           IF PR-STALE-FLAG = 'ST'
               ADD 1 TO WS-STALE-CNT
           END-IF
           IF PR-STALE-FLAG = 'FV'
               ADD 1 TO WS-FV-CNT
           END-IF.
       1200-TALLY-STATUS.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-ST-N OR WS-ST-CODE(WS-I) = WS-CODE
               CONTINUE
           END-PERFORM
           IF WS-I > WS-ST-N AND WS-ST-N < 12
               ADD 1 TO WS-ST-N
               MOVE WS-CODE TO WS-ST-CODE(WS-I)
               MOVE 0 TO WS-ST-CNT(WS-I)
           END-IF
           IF WS-I <= WS-ST-N
               ADD 1 TO WS-ST-CNT(WS-I)
           END-IF.
       1300-TALLY-SOURCE.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-SR-N OR WS-SR-CODE(WS-I) = WS-CODE
               CONTINUE
           END-PERFORM
           IF WS-I > WS-SR-N AND WS-SR-N < 12
               ADD 1 TO WS-SR-N
               MOVE WS-CODE TO WS-SR-CODE(WS-I)
               MOVE 0 TO WS-SR-CNT(WS-I)
           END-IF
           IF WS-I <= WS-SR-N
               ADD 1 TO WS-SR-CNT(WS-I)
           END-IF.
      *> RULE REF-BR-004 - MASTER RECORDS MAINTAINED TODAY
       2000-MASTER.
           MOVE 'SECURITY MASTER MAINTENANCE APPLIED TODAY (REFSEC)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SECURITY     SYMBOL     CUSIP     CL SUB-TYPE     '
                  'STATUS   INACTIVE DESCRIPTION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ SEC-FILE INTO REF-SECMAST-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND SM-LAST-MAINT-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT WS-SEC-CNT
                   STRING SM-SECURITY-ID ' ' SM-SYMBOL ' ' SM-CUSIP
                          ' ' SM-ASSET-CLASS ' ' SM-SUB-TYPE ' '
                          SM-STATUS ' ' SM-INACTIVE-DATE ' '
                          SM-DESCRIPTION(1:44)
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
                   MOVE SM-STATUS TO WS-CODE
                   PERFORM 2100-TALLY-MASTER
               END-IF
           END-PERFORM
           IF WS-SEC-CNT = 0
               MOVE '   NONE - NO MASTER MAINTENANCE TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           PERFORM 8040-RPT-BLANK
           MOVE WS-SEC-CNT TO RP-E-CNT
           STRING 'SECURITIES MAINTAINED ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-MS-N
               MOVE WS-MS-CNT(WS-I) TO RP-E-CNT
               STRING '  NOW ' WS-MS-CODE(WS-I) '        '
                      RP-E-CNT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM.
       2100-TALLY-MASTER.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-MS-N OR WS-MS-CODE(WS-I) = WS-CODE
               CONTINUE
           END-PERFORM
           IF WS-I > WS-MS-N AND WS-MS-N < 12
               ADD 1 TO WS-MS-N
               MOVE WS-CODE TO WS-MS-CODE(WS-I)
               MOVE 0 TO WS-MS-CNT(WS-I)
           END-IF
           IF WS-I <= WS-MS-N
               ADD 1 TO WS-MS-CNT(WS-I)
           END-IF.
       COPY WCRPTP.
       COPY WCPSTD.
