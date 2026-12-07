      *================================================================*
      * GLXR8100 - DAILY GENERAL LEDGER JOURNAL REPORT                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JGLXRTRN STEP GT020 (AFTER SORT GLXSJRNL, DAILY 22:30 ET). *
      *   1 EVERY JOURNAL LINE POSTED ON THE BUSINESS DATE: JOURNAL,   *
      *     LINE, SUBLEDGER, TEMPLATE, TRADE / SOURCE REFERENCE, GL    *
      *     ACCOUNT, COST CENTRE, DEBIT, CREDIT;                       *
      *   2 TOTALS BY SUBLEDGER (JOURNALS, DEBITS, CREDITS);           *
      *   3 ACTIVITY BY GL ACCOUNT WITH THE CHART-OF-ACCOUNTS NAME     *
      *     (DEBITS, CREDITS, NET);                                    *
      *   4 THE DAY'S DR = CR PROOF (GLX-BR-003).                      *
      * IN : JRNLIN (SORTED JOURNAL LINES), GLXCOA (KSDS, RANDOM)      *
      * OUT: RPTOUT -> WCL.GLX.JGLXRTRN.TRNRPT(+1) (133, ASA)          *
      * RULES: GLX-BR-003, GLX-BR-010..013 (REPORTED), WC-NFR-004      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. GLXR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT JRNL-FILE    ASSIGN TO JRNLIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT COA-FILE     ASSIGN TO GLXCOA
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS COF-KEY FILE STATUS IS WS-FS-CO.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  JRNL-FILE RECORDING MODE F.
       01  JRNL-REC                     PIC X(200).
       FD  COA-FILE.
       01  COF-REC.
           05  COF-KEY                  PIC X(10).
           05  FILLER                   PIC X(140).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY GLXCJRNL.
       COPY GLXCCOA.
       01  WS-FS-CO                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-LAST-JRNL                 PIC X(16) VALUE SPACES.
       01  WS-REF                       PIC X(20).
       01  WS-E-DR                      PIC --,---,---,--9.99.
       01  WS-E-CR                      PIC --,---,---,--9.99.
       01  WS-TOT.
           05  WS-LINE-CNT              PIC 9(7) VALUE 0.
           05  WS-JRNL-CNT              PIC 9(7) VALUE 0.
           05  WS-T-DR                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-CR                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-AP.
           05  WS-AP-N                  PIC S9(4) COMP VALUE 0.
           05  WS-AP-E OCCURS 10.
               10  WS-AP-CODE           PIC X(3).
               10  WS-AP-JRNL           PIC 9(7).
               10  WS-AP-DR             PIC S9(15)V99 COMP-3.
               10  WS-AP-CR             PIC S9(15)V99 COMP-3.
       01  WS-AC.
           05  WS-AC-N                  PIC S9(4) COMP VALUE 0.
           05  WS-AC-E OCCURS 100.
               10  WS-AC-ACCT           PIC X(10).
               10  WS-AC-DR             PIC S9(15)V99 COMP-3.
               10  WS-AC-CR             PIC S9(15)V99 COMP-3.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'GLXR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT JRNL-FILE COA-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CO NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON GLXCOA' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'GLX' TO RP-APP
           MOVE 'DAILY GENERAL LEDGER JOURNAL REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-LINES
           PERFORM 2000-BY-APP
           PERFORM 2500-BY-ACCOUNT
           PERFORM 3000-PROOF
           PERFORM 8090-RPT-CLOSE
           MOVE WS-LINE-CNT TO WS-CTL-COUNT
           MOVE WS-T-DR TO WS-CTL-AMOUNT
           CLOSE JRNL-FILE COA-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LINES.
           MOVE 'JOURNAL LINES POSTED TODAY (JGLXPOST JOURNAL GDG)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'JOURNAL ID       LN  APP TEMPLATE         TRADE / '
                  'SOURCE REF        GL ACCT    CC                 '
                  'DEBIT             CREDIT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ JRNL-FILE INTO GLX-JOURNAL-LINE
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND JL-POST-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1100-LINE
               END-IF
           END-PERFORM
           IF WS-LINE-CNT = 0
               MOVE '   NONE - NO JOURNALS POSTED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-LINE.
           ADD 1 TO WS-LINE-CNT
           PERFORM 1200-APP-SLOT
           IF JL-JOURNAL-ID NOT = WS-LAST-JRNL
               ADD 1 TO WS-JRNL-CNT
               ADD 1 TO WS-AP-JRNL(WS-I)
               MOVE JL-JOURNAL-ID TO WS-LAST-JRNL
           END-IF
           MOVE 0 TO WS-E-DR WS-E-CR
           IF JL-DRCR = 'D'
               MOVE JL-AMOUNT TO WS-E-DR
               ADD JL-AMOUNT TO WS-T-DR WS-AP-DR(WS-I)
           ELSE
               MOVE JL-AMOUNT TO WS-E-CR
               ADD JL-AMOUNT TO WS-T-CR WS-AP-CR(WS-I)
           END-IF
           IF JL-TRADE-ID NOT = SPACES
               MOVE JL-TRADE-ID TO WS-REF
           ELSE
               MOVE JL-SOURCE-REF TO WS-REF
           END-IF
           STRING JL-JOURNAL-ID ' ' JL-LINE-NO ' ' JL-SOURCE-APP ' '
                  JL-TEMPLATE-ID ' ' WS-REF ' ' JL-GL-ACCT ' '
                  JL-COST-CTR ' ' WS-E-DR ' ' WS-E-CR
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM 1300-ACCT-SLOT.
       1200-APP-SLOT.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-AP-N
                      OR WS-AP-CODE(WS-I) = JL-SOURCE-APP
               CONTINUE
           END-PERFORM
           IF WS-I > WS-AP-N
               IF WS-AP-N < 10
                   ADD 1 TO WS-AP-N
               ELSE
                   MOVE 10 TO WS-I
               END-IF
               MOVE JL-SOURCE-APP TO WS-AP-CODE(WS-I)
               MOVE 0 TO WS-AP-JRNL(WS-I) WS-AP-DR(WS-I)
                         WS-AP-CR(WS-I)
           END-IF.
       1300-ACCT-SLOT.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-AC-N
                      OR WS-AC-ACCT(WS-I) = JL-GL-ACCT
               CONTINUE
           END-PERFORM
           IF WS-I > WS-AC-N AND WS-AC-N < 100
               ADD 1 TO WS-AC-N
               MOVE JL-GL-ACCT TO WS-AC-ACCT(WS-I)
               MOVE 0 TO WS-AC-DR(WS-I) WS-AC-CR(WS-I)
           END-IF
           IF WS-I <= WS-AC-N
               IF JL-DRCR = 'D'
                   ADD JL-AMOUNT TO WS-AC-DR(WS-I)
               ELSE
                   ADD JL-AMOUNT TO WS-AC-CR(WS-I)
               END-IF
           END-IF.
       2000-BY-APP.
           MOVE 'TOTALS BY SUBLEDGER' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-AP-N
               MOVE WS-AP-JRNL(WS-I) TO RP-E-CNT
               MOVE WS-AP-DR(WS-I) TO RP-E-AMT
               MOVE WS-AP-CR(WS-I) TO RP-E-AMT2
               STRING '  ' WS-AP-CODE(WS-I) ' JOURNALS ' RP-E-CNT
                      ' DEBITS ' RP-E-AMT ' CREDITS ' RP-E-AMT2
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM.
       2500-BY-ACCOUNT.
           MOVE 'ACTIVITY BY GL ACCOUNT' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'GL ACCT    NAME                                    '
                  '                         DEBITS            CREDITS'
                  '                NET'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-AC-N
               MOVE WS-AC-ACCT(WS-I) TO COF-KEY
               READ COA-FILE INTO GLX-COA-REC
                   INVALID KEY
                       MOVE '*** NOT ON CHART OF ACCOUNTS ***'
                         TO CO-NAME
               END-READ
               MOVE WS-AC-DR(WS-I) TO WS-E-DR
               MOVE WS-AC-CR(WS-I) TO WS-E-CR
               COMPUTE RP-E-AMT = WS-AC-DR(WS-I) - WS-AC-CR(WS-I)
               STRING WS-AC-ACCT(WS-I) ' ' CO-NAME ' '
                      WS-E-DR ' ' WS-E-CR ' ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM.
      *> RULE GLX-BR-003 THE DAY'S POSTINGS BALANCE
       3000-PROOF.
           MOVE 'DR = CR PROOF (GLX-BR-003)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-JRNL-CNT TO RP-E-CNT
           STRING 'JOURNALS POSTED          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-LINE-CNT TO RP-E-CNT
           STRING 'JOURNAL LINES            ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-DR TO RP-E-AMT
           STRING 'TOTAL DEBITS             ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-CR TO RP-E-AMT
           STRING 'TOTAL CREDITS            ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF WS-T-DR = WS-T-CR
               MOVE 'PROOF: BALANCED - DEBITS = CREDITS' TO RP-TEXT
           ELSE
               MOVE 'PROOF: *** OUT OF BALANCE ***' TO RP-TEXT
               MOVE 4 TO WS-MAX-SEV
           END-IF
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
