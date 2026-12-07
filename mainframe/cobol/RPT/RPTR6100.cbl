      *================================================================*
      * RPTR6100 - MARGIN CALL AND LIQUIDATION NOTICES                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRPTNOTC STEP RN010 (DAILY 22:05 ET, AFTER JRSKCALL).      *
      * FOR EVERY HOUSE CALL IN WCL.RSK.CALLS.KSDS:                    *
      *  MCALL - CALL ISSUED TODAY: MARGIN CALL NOTICE WITH AMOUNT,    *
      *          DUE DATE, SECURITIES TO SELL, LIQUIDATION WARNING.    *
      *  MLIQN - CALL IN LIQ (UNMET PAST DUE, RSKB2200): LIQUIDATION   *
      *          NOTICE, ONCE PER CALL.                                *
      * EVERY NOTICE IS INDEXED IN WCL.RPT.DOCINDX.KSDS (RPT-BR-061):  *
      *  RETENTION CLASS 17A4B, HOT TIER 2 YEARS, RETAIN 6 YEARS,      *
      *  NO LEGAL HOLD. A NOTICE ALREADY INDEXED IS NOT REPEATED, SO   *
      *  A RERUN PUBLISHES NOTHING NEW (REPRINTS GO THROUGH RPTSP003). *
      * DELIVERY: EDEL WHEN THE ACCOUNT HAS E-DELIVERY, ELSE MAIL TO   *
      *  NOTICE IS COMPOSED AND INDEXED BUT HELD, RC 4 (RPT-BR-063    *
      *  NOTICE IS COMPOSED AND INDEXED BUT HELD, RC 4 (RPT-BR-063     *
      *  PROPOSAL: AN UNDELIVERABLE NOTICE GOES TO THE BRANCH).        *
      * READ : RSKCALL, RSKAMGN, CLIACCT, CLIMAST                      *
      * I-O  : RPTDIDX       OUT: NOTICES (133, ASA)                   *
      * RULES: RSK-BR-021, RPT-BR-061, RPT-BR-063                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RPTR6100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CALL-FILE    ASSIGN TO RSKCALL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS MCF-KEY FILE STATUS IS WS-FS-MC.
           SELECT MG-FILE      ASSIGN TO RSKAMGN
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS MGF-KEY FILE STATUS IS WS-FS-MG.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT CLNT-FILE    ASSIGN TO CLIMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CCF-KEY FILE STATUS IS WS-FS-CC.
           SELECT DIDX-FILE    ASSIGN TO RPTDIDX
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS DXF-KEY FILE STATUS IS WS-FS-DX.
           SELECT NOTC-FILE    ASSIGN TO NOTICES
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CALL-FILE.
       01  MCF-REC.
           05  MCF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  MG-FILE.
       01  MGF-REC.
           05  MGF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  CLNT-FILE.
       01  CCF-REC.
           05  CCF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  DIDX-FILE.
       01  DXF-REC.
           05  DXF-KEY                  PIC X(25).
           05  FILLER                   PIC X(175).
       FD  NOTC-FILE RECORDING MODE F.
       01  NOTC-REC                     PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY RSKCCALL.
       COPY RSKCAMGN.
       COPY CLICACCT.
       COPY CLICCLNT.
       COPY RPTCDIDX.
       01  WS-FS-MC                     PIC X(2).
       01  WS-FS-MG                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-CC                     PIC X(2).
       01  WS-FS-DX                     PIC X(2).
       01  WS-MC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-TYPE                      PIC X(5).
       01  WS-HAVE-MG                   PIC X(1).
       01  WS-WHY                       PIC X(40).
       01  WS-NOTC-LINES                PIC 9(4).
       01  WS-E-LINES                   PIC Z,ZZZ,ZZ9.
       01  WS-L.
           05  WS-L-CC                  PIC X(1).
           05  WS-L-TEXT                PIC X(132).
       01  WS-NAME                      PIC X(62).
       01  WS-E-AMT                     PIC ZZ,ZZZ,ZZ9.99.
       01  WS-E-AMT2                    PIC ZZ,ZZZ,ZZ9.99.
       01  WS-E-AMT3                    PIC ZZ,ZZZ,ZZ9.99.
       01  WS-E-PCT                     PIC ---9.99.
       01  WS-E-SAMT                    PIC --,---,---,--9.99.
       01  WS-NO-COLL                   PIC X(1).
       01  WS-E-DATE                    PIC X(10).
       01  WS-E-DUE                     PIC X(10).
       01  WS-D8                        PIC 9(8).
       01  WS-D8X REDEFINES WS-D8.
           05  WS-D8-YYYY               PIC 9(4).
           05  WS-D8-MM                 PIC 9(2).
           05  WS-D8-DD                 PIC 9(2).
       01  WS-YEARS                     PIC 9(2).
       01  WS-PLUS                      PIC 9(8).
       01  WS-CNT.
           05  WS-MCALL                 PIC 9(7) VALUE 0.
           05  WS-MLIQN                 PIC 9(7) VALUE 0.
           05  WS-HELD                  PIC 9(7) VALUE 0.
           05  WS-DUP                   PIC 9(7) VALUE 0.
       01  WS-AMT-TOT                   PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RPTR6100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CALL-FILE MG-FILE ACCT-FILE CLNT-FILE
           OPEN I-O DIDX-FILE
           OPEN OUTPUT NOTC-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MC NOT = '00' OR WS-FS-MG NOT = '00'
              OR WS-FS-AC NOT = '00' OR WS-FS-CC NOT = '00'
              OR WS-FS-DX NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RSKCALL/RSKAMGN/CLI/RPTDIDX'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 0500-STREAM-HEADER
           PERFORM UNTIL WS-MC-EOF = 'Y'
               READ CALL-FILE INTO RSK-CALL-REC
                   AT END MOVE 'Y' TO WS-MC-EOF
               END-READ
               IF WS-MC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   EVALUATE TRUE
                       WHEN MC-ISSUE-DATE = RX-BUS-DATE
                           MOVE 'MCALL' TO WS-TYPE
                           PERFORM 1000-ONE-NOTICE
                       WHEN MC-LIQ
                           MOVE 'MLIQN' TO WS-TYPE
                           PERFORM 1000-ONE-NOTICE
                       WHEN OTHER
                           CONTINUE
                   END-EVALUATE
               END-IF
           END-PERFORM
           MOVE WS-AMT-TOT TO WS-E-AMT
           DISPLAY 'RPTR6100 MARGIN CALL NOTICES ' WS-MCALL
                   ' LIQUIDATION NOTICES ' WS-MLIQN ' HELD ' WS-HELD
                   ' ALREADY INDEXED ' WS-DUP ' AMOUNT ' WS-E-AMT
           COMPUTE WS-CTL-COUNT = WS-MCALL + WS-MLIQN
           MOVE WS-AMT-TOT TO WS-CTL-AMOUNT
           PERFORM 0600-STREAM-TRAILER
           CLOSE CALL-FILE MG-FILE ACCT-FILE CLNT-FILE DIDX-FILE
                 NOTC-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
      * PRINT VENDOR CONTROL: STREAM HEADER AND TRAILER (NOTICE COUNT, *
      * AMOUNT) SO THE PRINT RUN RECONCILES; ALWAYS WRITTEN.           *
       0500-STREAM-HEADER.
           MOVE '1' TO WS-L-CC
           MOVE SPACES TO WS-L-TEXT
           STRING 'HDR WCL.RPT.JRPTNOTC.NOTICES BDATE ' RX-BUS-DATE
                  ' RUN ' RX-RUN-ID ' PGM RPTR6100'
                  DELIMITED BY SIZE INTO WS-L-TEXT
           WRITE NOTC-REC FROM WS-L.
       0600-STREAM-TRAILER.
           MOVE '1' TO WS-L-CC
           MOVE SPACES TO WS-L-TEXT
           MOVE WS-CTL-COUNT TO WS-E-LINES
           STRING 'TRL NOTICES ' WS-E-LINES ' AMOUNT ' WS-E-AMT
                  ' HELD ' WS-HELD
                  DELIMITED BY SIZE INTO WS-L-TEXT
           WRITE NOTC-REC FROM WS-L.
      *----------------------------------------------------------------*
       1000-ONE-NOTICE.
           INITIALIZE RPT-DOCINDX-REC
           MOVE WS-TYPE        TO DX-DOC-TYPE
           MOVE MC-ACCOUNT-NO  TO DX-ACCOUNT-NO
           MOVE MC-ISSUE-DATE  TO DX-PERIOD
           MOVE MC-SEQ         TO DX-SEQ
           MOVE DX-DOC-ID      TO DXF-KEY
           READ DIDX-FILE
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-DX = '00'
               ADD 1 TO WS-DUP
               EXIT PARAGRAPH
           END-IF
           PERFORM 1100-LOOKUPS
           PERFORM 2000-COMPOSE
           PERFORM 3000-INDEX.
      *> RULE RPT-BR-063 (PROPOSAL) NO DELIVERY ADDRESS -> NOTICE HELD
       1100-LOOKUPS.
           MOVE SPACES TO WS-WHY WS-NAME
           INITIALIZE CLI-ACCOUNT-REC CLI-CLIENT-REC
           MOVE MC-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY MOVE 'ACCOUNT NOT ON FILE' TO WS-WHY
           END-READ
           IF WS-WHY = SPACES
               MOVE AC-CLIENT-ID TO CCF-KEY
               READ CLNT-FILE INTO CLI-CLIENT-REC
                   INVALID KEY MOVE 'CLIENT NOT ON FILE' TO WS-WHY
               END-READ
           END-IF
           MOVE AC-CLIENT-ID TO DX-CLIENT-ID
           EVALUATE TRUE
               WHEN WS-WHY NOT = SPACES
                   MOVE 'HOLD' TO DX-DELIVERY
               WHEN AC-EDELIVERY = 'Y'
                   MOVE 'EDEL' TO DX-DELIVERY
               WHEN CC-ADDR-LINE1 = SPACES
                   MOVE 'NO MAILING ADDRESS' TO WS-WHY
                   MOVE 'HOLD' TO DX-DELIVERY
               WHEN OTHER
                   MOVE 'MAIL' TO DX-DELIVERY
           END-EVALUATE
           STRING CC-FIRST-NAME DELIMITED BY '  '
                  ' ' DELIMITED BY SIZE
                  CC-LAST-NAME DELIMITED BY '  '
                  INTO WS-NAME
           MOVE 'N' TO WS-HAVE-MG
           MOVE MC-ACCOUNT-NO     TO MGF-KEY(1:10)
           MOVE MC-LAST-EVAL-DATE TO MGF-KEY(11:8)
           READ MG-FILE INTO RSK-ACCTMGN-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-MG = '00'
               MOVE 'Y' TO WS-HAVE-MG
           END-IF.
      *----------------------------------------------------------------*
       2000-COMPOSE.
           MOVE 0 TO WS-NOTC-LINES
           MOVE RX-BUS-DATE TO WS-D8
           PERFORM 2900-FMT-DATE
           MOVE WS-E-DATE TO WS-E-DUE
           MOVE MC-DUE-DATE TO WS-D8
           PERFORM 2900-FMT-DATE
           MOVE '1' TO WS-L-CC
           MOVE SPACES TO WS-L-TEXT
           IF WS-TYPE = 'MCALL'
               STRING 'TERRAFORTUNA WEALTHCORE - MARGIN CALL NOTICE'
                      DELIMITED BY SIZE INTO WS-L-TEXT
           ELSE
               STRING 'TERRAFORTUNA WEALTHCORE - NOTICE OF LIQUIDATION'
                      DELIMITED BY SIZE INTO WS-L-TEXT
           END-IF
           MOVE DX-DOC-ID TO WS-L-TEXT(100:25)
           PERFORM 2800-PUT
           STRING 'DATE: ' WS-E-DUE '   ACCOUNT: ' MC-ACCOUNT-NO
                  '   DELIVERY: ' DX-DELIVERY
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 2800-PUT
           PERFORM 2800-PUT
           MOVE WS-NAME TO WS-L-TEXT
           PERFORM 2800-PUT
           MOVE CC-ADDR-LINE1 TO WS-L-TEXT
           PERFORM 2800-PUT
           STRING CC-ADDR-CITY DELIMITED BY '  '
                  ' ' CC-ADDR-STATE ' ' CC-ADDR-ZIP
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 2800-PUT
           PERFORM 2800-PUT
           MOVE 'N' TO WS-NO-COLL
           IF WS-HAVE-MG = 'Y' AND MG-MV-LONG = 0
               MOVE 'Y' TO WS-NO-COLL
               MOVE MG-EQUITY TO WS-E-SAMT
               STRING 'ACCOUNT EQUITY ' WS-E-SAMT
                      ': A DEBIT BALANCE WITH NO MARGINABLE COLLATERAL.'
                      DELIMITED BY SIZE INTO WS-L-TEXT
               PERFORM 2800-PUT
           END-IF
           IF WS-HAVE-MG = 'Y' AND WS-NO-COLL = 'N'
               MOVE MG-EQUITY    TO WS-E-SAMT
               MOVE MG-HOUSE-REQ TO WS-E-AMT2
               MOVE MG-EQUITY-PCT TO WS-E-PCT
               STRING 'ACCOUNT EQUITY ' WS-E-SAMT ' (' WS-E-PCT
                      '% OF LONG MARKET VALUE) IS BELOW THE HOUSE '
                      'MAINTENANCE REQUIREMENT OF ' WS-E-AMT2 '.'
                      DELIMITED BY SIZE INTO WS-L-TEXT
               PERFORM 2800-PUT
           END-IF
           MOVE MC-ORIG-AMT TO WS-E-AMT
           MOVE MC-OPEN-AMT TO WS-E-AMT2
           MOVE MC-SELL-AMT TO WS-E-AMT3
           IF WS-TYPE = 'MCALL'
               STRING 'A HOUSE MARGIN CALL OF ' WS-E-AMT
                      ' IS DUE BY THE CLOSE OF BUSINESS ON ' WS-E-DATE
                      '.' DELIMITED BY SIZE INTO WS-L-TEXT
               PERFORM 2800-PUT
               IF MC-SELL-AMT > 0
                   STRING 'TO MEET THE CALL, DEPOSIT ' WS-E-AMT
                          ' OR SELL ABOUT ' WS-E-AMT3
                          ' OF MARGINABLE SECURITIES.'
                          DELIMITED BY SIZE INTO WS-L-TEXT
               ELSE
                   STRING 'TO MEET THE CALL, DEPOSIT ' WS-E-AMT
                          ' (NO SECURITIES TO SELL).'
                          DELIMITED BY SIZE INTO WS-L-TEXT
               END-IF
               PERFORM 2800-PUT
               IF MC-LIQ-ALLOWED = 'Y'
                   MOVE 'EQUITY IS BELOW 25% OF LONG MARKET VALUE: POSIT
      -                 'IONS MAY BE SOLD BEFORE THE DUE DATE.'
                     TO WS-L-TEXT
                   PERFORM 2800-PUT
               END-IF
               ADD 1 TO WS-MCALL
               ADD MC-ORIG-AMT TO WS-AMT-TOT
               MOVE MC-ORIG-AMT TO DX-AMOUNT
           ELSE
               MOVE MC-ISSUE-DATE TO WS-D8
               MOVE WS-E-DATE TO WS-E-DUE
               PERFORM 2900-FMT-DATE
               STRING 'THE HOUSE MARGIN CALL OF ' WS-E-AMT
                      ' ISSUED ' WS-E-DATE ' WAS NOT MET BY ITS DUE '
                      'DATE ' WS-E-DUE '.'
                      DELIMITED BY SIZE INTO WS-L-TEXT
               PERFORM 2800-PUT
               IF MC-SELL-AMT > 0
                   STRING 'OPEN AMOUNT ' WS-E-AMT2
                          '. SECURITIES OF ABOUT ' WS-E-AMT3
                          ' WILL BE SOLD TO RESTORE THE HOUSE '
                          'REQUIREMENT.'
                          DELIMITED BY SIZE INTO WS-L-TEXT
               ELSE
                   STRING 'OPEN AMOUNT ' WS-E-AMT2
                          '. THE DEBIT IS REFERRED FOR COLLECTION.'
                          DELIMITED BY SIZE INTO WS-L-TEXT
               END-IF
               PERFORM 2800-PUT
               ADD 1 TO WS-MLIQN
               ADD MC-OPEN-AMT TO WS-AMT-TOT
               MOVE MC-OPEN-AMT TO DX-AMOUNT
           END-IF
           PERFORM 2800-PUT
           MOVE 'UNDER YOUR MARGIN AGREEMENT AND FINRA RULE 4210 WE MAY
      -         'SELL SECURITIES IN YOUR ACCOUNT WITHOUT NOTICE.'
             TO WS-L-TEXT
           PERFORM 2800-PUT
           MOVE 'QUESTIONS: CONTACT YOUR ADVISOR OR THE MARGIN DESK. SIP
      -         'C MEMBER. SYNTHETIC SAMPLE DOCUMENT.'
             TO WS-L-TEXT
           PERFORM 2800-PUT
           MOVE WS-NOTC-LINES TO DX-LINES.
       2800-PUT.
           WRITE NOTC-REC FROM WS-L
           ADD 1 TO WS-NOTC-LINES
           MOVE ' ' TO WS-L-CC
           MOVE SPACES TO WS-L-TEXT.
       2900-FMT-DATE.
           STRING WS-D8-YYYY '-' WS-D8-MM '-' WS-D8-DD
                  DELIMITED BY SIZE INTO WS-E-DATE.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-061 RETENTION CLASS, HOT TIER 2 YEARS, RETAIN 6
       3000-INDEX.
           MOVE RX-BUS-DATE  TO DX-CREATE-DATE
           MOVE RX-RUN-ID    TO DX-RUN-ID
           MOVE 'JRPTNOTC'   TO DX-SOURCE-JOB
           STRING 'NOTICES/' DX-DOC-TYPE '/' DX-ACCOUNT-NO '/'
                  DX-PERIOD '-' DX-SEQ
                  DELIMITED BY SIZE INTO DX-OBJECT-KEY
           MOVE '17A4B'      TO DX-RET-CLASS
           MOVE 2 TO WS-YEARS
           PERFORM 3100-ADD-YEARS
           MOVE WS-PLUS TO DX-HOT-UNTIL
           MOVE 6 TO WS-YEARS
           PERFORM 3100-ADD-YEARS
           MOVE WS-PLUS TO DX-RETAIN-UNTIL
           MOVE 'N' TO DX-LEGAL-HOLD
           IF DX-HELD
               MOVE 'HELD' TO DX-STATUS
               ADD 1 TO WS-HELD
               MOVE 'RPT-BR-063' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE DX-DOC-ID TO ER-RECORD-KEY
               MOVE 'DX-DELIVERY' TO ER-FIELD-NAME
               MOVE WS-WHY TO ER-FIELD-VALUE
               MOVE 'NOTICE HELD - NO DELIVERY ADDRESS, SENT TO BRANCH'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           ELSE
               MOVE 'PUBL' TO DX-STATUS
           END-IF
           MOVE RPT-DOCINDX-REC TO DXF-REC
           WRITE DXF-REC
           IF WS-FS-DX NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON RPTDIDX' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT
           MOVE DX-AMOUNT TO WS-E-AMT
           DISPLAY 'RPTR6100 ' DX-DOC-ID ' ' DX-DELIVERY ' '
                   DX-STATUS ' ' WS-E-AMT ' RETAIN ' DX-RETAIN-UNTIL.
       3100-ADD-YEARS.
           MOVE RX-BUS-DATE TO WS-D8
           ADD WS-YEARS TO WS-D8-YYYY
           IF WS-D8-MM = 2 AND WS-D8-DD = 29
               MOVE 28 TO WS-D8-DD
           END-IF
           MOVE WS-D8 TO WS-PLUS.
       COPY WCPSTD.
