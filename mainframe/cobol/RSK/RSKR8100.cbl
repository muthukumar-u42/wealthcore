      *================================================================*
      * RSKR8100 - DAILY MARGIN REPORT                                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRSKRTRN STEP RT010 (DAILY 22:57 ET).                      *
      *   1 ACCOUNT MARGIN: MV LONG / SHORT, CASH NET OF DEBIT, EQUITY,*
      *     REG T, FINRA AND HOUSE REQUIREMENTS, EXCESS, EQUITY %,     *
      *     STATUS (RSK-BR-004);                                       *
      *   2 POSITION REQUIREMENTS: PERCENTS AND DOLLARS PER POSITION   *
      *     AND THE BINDING RULE (RSK-BR-001/002/003);                 *
      *   3 TOTALS: MARGIN ACCOUNTS, MV, NET DEBIT, EQUITY,            *
      *     REQUIREMENTS, EXCESS, DEFICIENCIES.                        *
      *   2B MARGIN CALLS ISSUED AND MET TODAY (RSK-BR-021/022);       *
      * IN   : RSKAMGN, RSKPREQ, RSKCALL (KSDS)                        *
      * OUT  : RPTOUT -> WCL.RSK.JRSKRTRN.TRNRPT(+1) (133, ASA)        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RSKR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MG-FILE      ASSIGN TO RSKAMGN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS MGF-KEY FILE STATUS IS WS-FS-MG.
           SELECT PQ-FILE      ASSIGN TO RSKPREQ
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PQF-KEY FILE STATUS IS WS-FS-PQ.
           SELECT CALL-FILE    ASSIGN TO RSKCALL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS MCF-KEY FILE STATUS IS WS-FS-MC.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MG-FILE.
       01  MGF-REC.
           05  MGF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  PQ-FILE.
       01  PQF-REC.
           05  PQF-KEY                  PIC X(31).
           05  FILLER                   PIC X(169).
       FD  CALL-FILE.
       01  MCF-REC.
           05  MCF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY RSKCAMGN.
       COPY RSKCPREQ.
       COPY RSKCCALL.
       01  WS-FS-MG                     PIC X(2).
       01  WS-FS-MC                     PIC X(2).
       01  WS-E-OA                      PIC --,---,--9.99.
       01  WS-E-OP                      PIC --,---,--9.99.
       01  WS-E-SA                      PIC --,---,--9.99.
       01  WS-CALL-CNT                  PIC 9(7) VALUE 0.
       01  WS-CALL-AMT                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-LIQ-CNT                   PIC 9(7) VALUE 0.
       01  WS-FS-PQ                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-E-MV                      PIC --,---,--9.99.
       01  WS-E-SH                      PIC --,---,--9.99.
       01  WS-E-CSH                     PIC --,---,--9.99.
       01  WS-E-EQ                      PIC --,---,--9.99.
       01  WS-E-MN                      PIC --,---,--9.99.
       01  WS-E-HS                      PIC --,---,--9.99.
       01  WS-E-EX                      PIC --,---,--9.99.
       01  WS-E-EQP                     PIC ----9.99.
       01  WS-E-QTY                     PIC ---,---,--9.9999.
       01  WS-E-PRC                     PIC ----,--9.9999.
       01  WS-E-P1                      PIC ZZ9.99.
       01  WS-E-P2                      PIC ZZ9.99.
       01  WS-E-P3                      PIC ZZ9.99.
       01  WS-E-P4                      PIC ZZ9.99.
       01  WS-TOT.
           05  WS-ACCTS                 PIC 9(7) VALUE 0.
           05  WS-POSNS                 PIC 9(7) VALUE 0.
           05  WS-DEF-CNT               PIC 9(7) VALUE 0.
           05  WS-T-LONG                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-SHORT               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-DEBIT               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-EQUITY              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-REGT                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-MAINT               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-HOUSE               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-DEFIC               PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RSKR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT MG-FILE PQ-FILE CALL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MG NOT = '00' OR WS-FS-PQ NOT = '00'
              OR WS-FS-MC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RSKAMGN / RSKPREQ / RSKCALL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'RSK' TO RP-APP
           MOVE 'DAILY MARGIN REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-ACCOUNTS
           PERFORM 2000-POSITIONS
           PERFORM 2500-CALLS
           PERFORM 3000-TOTALS
           PERFORM 8090-RPT-CLOSE
           CLOSE MG-FILE PQ-FILE CALL-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE RSK-BR-004 EQUITY, REQUIREMENTS AND EXCESS PER ACCOUNT
       1000-ACCOUNTS.
           MOVE 'ACCOUNT MARGIN (RSK-BR-004, TRADE-DATE BASIS)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT          MV LONG      MV SHORT    CASH/DEB'
                  'IT        EQUITY         FINRA         HOUSE      '
                  '  EXCESS     EQ % ST'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ MG-FILE INTO RSK-ACCTMGN-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND MG-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1100-ACCOUNT-LINE
               END-IF
           END-PERFORM
           IF WS-ACCTS = 0
               MOVE '   NONE - NO MARGIN ACCOUNT TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ACCOUNT-LINE.
           ADD 1 TO WS-ACCTS
           ADD MG-MV-LONG   TO WS-T-LONG
           ADD MG-MV-SHORT  TO WS-T-SHORT
           IF MG-CASH-NET < 0
               SUBTRACT MG-CASH-NET FROM WS-T-DEBIT
           END-IF
           ADD MG-EQUITY    TO WS-T-EQUITY
           ADD MG-REGT-REQ  TO WS-T-REGT
           ADD MG-MAINT-REQ TO WS-T-MAINT
           ADD MG-HOUSE-REQ TO WS-T-HOUSE
           IF MG-DEFICIENCY > 0
               ADD 1 TO WS-DEF-CNT
               ADD MG-DEFICIENCY TO WS-T-DEFIC
           END-IF
           MOVE MG-MV-LONG   TO WS-E-MV
           MOVE MG-MV-SHORT  TO WS-E-SH
           COMPUTE WS-E-CSH = MG-CASH-NET + MG-PENDING-TRADE
           MOVE MG-EQUITY    TO WS-E-EQ
           MOVE MG-MAINT-REQ TO WS-E-MN
           MOVE MG-HOUSE-REQ TO WS-E-HS
           MOVE MG-EXCESS    TO WS-E-EX
           MOVE MG-EQUITY-PCT TO WS-E-EQP
           STRING MG-ACCOUNT-NO ' ' WS-E-MV ' ' WS-E-SH ' ' WS-E-CSH
                  ' ' WS-E-EQ ' ' WS-E-MN ' ' WS-E-HS
                  ' ' WS-E-EX ' ' WS-E-EQP ' ' MG-STATUS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE RSK-BR-001 / 002 / 003 POSITION PERCENTS AND DOLLARS
       2000-POSITIONS.
           MOVE 'POSITION REQUIREMENTS (RSK-BR-001/002/003)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    SECURITY     CL S              QTY     '
                  '    PRICE  MARKET VALUE  CONC%  REGT% FINRA% HOUSE'
                  '%        HOUSE REQ RULE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PQ-FILE INTO RSK-POSREQ-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND PQ-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT WS-POSNS
                   MOVE PQ-QTY TO WS-E-QTY
                   MOVE PQ-PRICE TO WS-E-PRC
                   MOVE PQ-MV TO WS-E-MV
                   MOVE PQ-CONC-PCT TO WS-E-P1
                   MOVE PQ-INIT-PCT TO WS-E-P2
                   MOVE PQ-MAINT-PCT TO WS-E-P3
                   MOVE PQ-APPLIED-PCT TO WS-E-P4
                   MOVE PQ-HOUSE-REQ TO WS-E-HS
                   STRING PQ-ACCOUNT-NO ' ' PQ-SECURITY-ID ' '
                          PQ-ASSET-CLASS ' ' PQ-SIDE ' ' WS-E-QTY ' '
                          WS-E-PRC ' ' WS-E-MV ' ' WS-E-P1 ' '
                          WS-E-P2 ' ' WS-E-P3 ' ' WS-E-P4 '    '
                          WS-E-HS ' ' PQ-REASON
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-POSNS = 0
               MOVE '   NONE - NO MARGIN POSITION TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE RSK-BR-021 / 022 CALLS ISSUED AND MET TODAY
       2500-CALLS.
           MOVE 'MARGIN CALLS ISSUED AND MET TODAY (RSK-BR-021/022)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    ISSUED   SQ ST    CALL AMOUNT   OPEN AM'
                  'OUNT  SELL TO MEET DUE      L MET BY'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ CALL-FILE INTO RSK-CALL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND (MC-ISSUE-DATE = RX-BUS-DATE
                       OR (MC-MET AND MC-MET-DATE = RX-BUS-DATE))
                   ADD 1 TO WS-READ-CNT WS-CALL-CNT
                   IF MC-ISSUE-DATE = RX-BUS-DATE
                       ADD MC-ORIG-AMT TO WS-CALL-AMT
                   END-IF
                   MOVE MC-ORIG-AMT TO WS-E-OA
                   MOVE MC-OPEN-AMT TO WS-E-OP
                   MOVE MC-SELL-AMT TO WS-E-SA
                   STRING MC-ACCOUNT-NO ' ' MC-ISSUE-DATE ' ' MC-SEQ
                          ' ' MC-STATUS ' ' WS-E-OA ' ' WS-E-OP ' '
                          WS-E-SA ' ' MC-DUE-DATE ' ' MC-LIQ-ALLOWED
                          ' ' MC-MET-BY
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-CALL-CNT = 0
               MOVE '   NONE - NO CALL ISSUED OR MET TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-ACCTS TO RP-E-CNT
           MOVE WS-T-LONG TO RP-E-AMT
           STRING 'MARGIN ACCOUNTS              ' RP-E-CNT
                  ' MV LONG       ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-POSNS TO RP-E-CNT
           MOVE WS-T-SHORT TO RP-E-AMT
           STRING 'POSITION REQUIREMENTS        ' RP-E-CNT
                  ' MV SHORT      ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-DEBIT TO RP-E-AMT
           MOVE WS-T-EQUITY TO RP-E-AMT2
           STRING 'NET DEBIT BALANCES  ' RP-E-AMT
                  ' EQUITY        ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-REGT TO RP-E-AMT
           MOVE WS-T-MAINT TO RP-E-AMT2
           STRING 'REG T REQUIREMENT   ' RP-E-AMT
                  ' FINRA 4210    ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-HOUSE TO RP-E-AMT
           COMPUTE RP-E-AMT2 = WS-T-EQUITY - WS-T-HOUSE
           STRING 'HOUSE REQUIREMENT   ' RP-E-AMT
                  ' NET EXCESS    ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-DEF-CNT TO RP-E-CNT
           MOVE WS-T-DEFIC TO RP-E-AMT
           STRING 'ACCOUNTS IN DEFICIENCY       ' RP-E-CNT
                  ' DEFICIENCY    ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CALL-AMT TO RP-E-AMT
           MOVE WS-CALL-CNT TO RP-E-CNT
           STRING 'CALLS ISSUED / MET TODAY     ' RP-E-CNT
                  ' ISSUED AMOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-ACCTS TO WS-CTL-COUNT
           MOVE WS-T-HOUSE TO WS-CTL-AMOUNT.
       COPY WCRPTP.
       COPY WCPSTD.
