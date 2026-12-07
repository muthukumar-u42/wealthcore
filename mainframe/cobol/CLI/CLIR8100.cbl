      *================================================================*
      * CLIR8100 - DAILY CLIENT / ACCOUNT TRANSACTION REPORT           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCLIRTRN STEP CT010 (DAILY 22:04 ET, AFTER CLI-DAILY).     *
      *   1 CLIENTS CREATED OR MAINTAINED TODAY (CLIMAST: CREATED OR   *
      *     LAST-MAINT DATE = BUSINESS DATE) WITH THE RESULTING STATUS,*
      *     CIP, AML RATING, WATCH, EDD AND W-9 STATE;                 *
      *   2 ACCOUNTS OPENED OR CHANGING STATUS TODAY (ACCOUNT: OPEN OR *
      *     STATUS DATE = BUSINESS DATE) WITH ACTIVE RESTRICTIONS;     *
      *   TOTALS: NEW / CHANGED CLIENTS, OPENED ACCOUNTS, ACCOUNTS BY  *
      *   RESULTING STATUS.                                            *
      * READ : CLICLNT, CLIACCT (KSDS, SEQUENTIAL)                     *
      * OUT  : RPTOUT -> WCL.CLI.JCLIRTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: CLI-BR-002..007, CLI-BR-020..025 (REPORTED), WC-NFR-004 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CLTF-KEY FILE STATUS IS WS-FS-CLT.
           SELECT ACT-FILE     ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ACTF-KEY FILE STATUS IS WS-FS-ACT.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CLT-FILE.
       01  CLTF-REC.
           05  CLTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ACT-FILE.
       01  ACTF-REC.
           05  ACTF-KEY                 PIC X(10).
           05  FILLER                   PIC X(590).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       01  WS-FS-CLT                    PIC X(2).
       01  WS-FS-ACT                    PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-ACT                       PIC X(6).
       01  WS-NAME                      PIC X(32).
       01  WS-RST-LIST                  PIC X(45).
       01  WS-RST-PTR                   PIC S9(4) COMP.
       01  WS-CNT.
           05  WS-C-NEW                 PIC 9(7) VALUE 0.
           05  WS-C-CHG                 PIC 9(7) VALUE 0.
           05  WS-A-OPEN                PIC 9(7) VALUE 0.
           05  WS-A-STAT                PIC 9(7) VALUE 0.
       01  WS-TALLY.
           05  WS-ST-N                  PIC S9(4) COMP VALUE 0.
           05  WS-ST OCCURS 12.
               10  WS-ST-CODE           PIC X(8).
               10  WS-ST-CNT            PIC 9(7).
       COPY CLICCLNT.
       COPY CLICACCT.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CLIR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CLT-FILE ACT-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CLT NOT = '00' OR WS-FS-ACT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLICLNT/CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CLI' TO RP-APP
           MOVE 'DAILY CLIENT / ACCOUNT TRANSACTION REPORT'
             TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-CLIENTS
           PERFORM 2000-ACCOUNTS
           PERFORM 3000-TOTALS
           PERFORM 8090-RPT-CLOSE
           COMPUTE WS-CTL-COUNT = WS-C-NEW + WS-C-CHG + WS-A-OPEN
                 + WS-A-STAT
           CLOSE CLT-FILE ACT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CLI-BR-002..007 / 020..025 - CLIENT STATE AFTER TODAY
       1000-CLIENTS.
           MOVE 'CLIENTS CREATED OR MAINTAINED TODAY (CLIMAST)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'CLIENT     TYPE ACT    NAME                        '
                  '     STATUS   CIP  SCR RISK AML WL EDD  W9   '
                  'NEXT REVW'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ CLT-FILE INTO CLI-CLIENT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   IF CC-CREATED-DATE = RX-BUS-DATE
                       ADD 1 TO WS-C-NEW WS-READ-CNT
                       MOVE 'NEW' TO WS-ACT
                       PERFORM 1100-CLIENT-LINE
                   ELSE
                       IF CC-LAST-MAINT-DATE = RX-BUS-DATE
                           ADD 1 TO WS-C-CHG WS-READ-CNT
                           MOVE 'CHANGE' TO WS-ACT
                           PERFORM 1100-CLIENT-LINE
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-C-NEW + WS-C-CHG = 0
               MOVE '   NONE - NO CLIENT MAINTENANCE TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-CLIENT-LINE.
           MOVE SPACES TO WS-NAME
           STRING CC-LAST-NAME DELIMITED BY '  '
                  ', ' DELIMITED BY SIZE
                  CC-FIRST-NAME DELIMITED BY '  '
                  INTO WS-NAME
           END-STRING
           STRING CC-CLIENT-ID ' ' CC-CLIENT-TYPE ' ' WS-ACT ' '
                  WS-NAME ' ' CC-STATUS ' ' CC-CIP-STATUS ' '
                  CC-CIP-SCORE ' ' CC-RISK-RATING ' ' CC-AML-SCORE
                  ' ' CC-WATCH-STATUS ' ' CC-EDD-STATUS ' '
                  CC-W9-STATUS ' ' CC-NEXT-REVIEW-DATE
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> ACCOUNTS OPENED / STATUS CHANGES (CLI-BR-005/006/020/031)
       2000-ACCOUNTS.
           MOVE 'ACCOUNTS OPENED OR CHANGING STATUS TODAY (ACCOUNT)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    CLIENT     TY ACT    STATUS   OPENED   '
                  'ADVISOR  BRANCH AML  RESTRICTIONS'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ACT-FILE INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   IF AC-OPEN-DATE = RX-BUS-DATE
                       ADD 1 TO WS-A-OPEN WS-READ-CNT
                       MOVE 'OPENED' TO WS-ACT
                       PERFORM 2100-ACCOUNT-LINE
                   ELSE
                       IF AC-STATUS-DATE = RX-BUS-DATE
                           ADD 1 TO WS-A-STAT WS-READ-CNT
                           MOVE 'STATUS' TO WS-ACT
                           PERFORM 2100-ACCOUNT-LINE
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-A-OPEN + WS-A-STAT = 0
               MOVE '   NONE - NO ACCOUNT ACTIVITY TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2100-ACCOUNT-LINE.
           MOVE SPACES TO WS-RST-LIST
           MOVE 1 TO WS-RST-PTR
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               IF AC-RST-CODE(WS-I) NOT = SPACES
                   STRING AC-RST-CODE(WS-I) DELIMITED BY SPACE
                          ' ' DELIMITED BY SIZE
                          INTO WS-RST-LIST WITH POINTER WS-RST-PTR
                   END-STRING
               END-IF
           END-PERFORM
           STRING AC-ACCOUNT-NO ' ' AC-CLIENT-ID ' ' AC-ACCT-TYPE ' '
                  WS-ACT ' ' AC-STATUS ' ' AC-OPEN-DATE ' '
                  AC-PRIMARY-ADV ' ' AC-BRANCH ' ' AC-AML-RATING ' '
                  WS-RST-LIST
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-ST-N OR WS-ST-CODE(WS-I) = AC-STATUS
               CONTINUE
           END-PERFORM
           IF WS-I > WS-ST-N AND WS-ST-N < 12
               ADD 1 TO WS-ST-N
               MOVE AC-STATUS TO WS-ST-CODE(WS-I)
               MOVE 0 TO WS-ST-CNT(WS-I)
           END-IF
           IF WS-I <= WS-ST-N
               ADD 1 TO WS-ST-CNT(WS-I)
           END-IF.
       3000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-C-NEW TO RP-E-CNT
           STRING 'CLIENTS CREATED          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-CHG TO RP-E-CNT
           STRING 'CLIENTS MAINTAINED       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-OPEN TO RP-E-CNT
           STRING 'ACCOUNTS OPENED          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-STAT TO RP-E-CNT
           STRING 'ACCOUNT STATUS CHANGES   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ST-N
               MOVE WS-ST-CNT(WS-I) TO RP-E-CNT
               STRING '  ACCOUNTS NOW ' WS-ST-CODE(WS-I) '  '
                      RP-E-CNT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM.
       COPY WCRPTP.
       COPY WCPSTD.
