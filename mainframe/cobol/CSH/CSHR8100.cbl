      *================================================================*
      * CSHR8100 - DAILY CASH TRANSACTION REPORT                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHRTRN STEP CT020 (AFTER SORT CSHSMOVE). LISTS EVERY     *
      * CASH MOVEMENT VALUED ON THE BUSINESS DATE (SETTLEMENT, SWEEP,  *
      * MARGIN ROLL, JOURNALS, ACH, INTEREST) BY ACCOUNT WITH ACCOUNT  *
      * SUBTOTALS, THEN TOTALS BY MOVE TYPE AND THE CLOSING LEDGER     *
      * (CASH, SWEEP, MARGIN DEBIT, PENDING) FROM WCL.CSH.BALANCE.KSDS.*
      * IN : MOVESRT (SORTED MOVES, CSHCMOVE)  READ: CSHBAL            *
      * OUT: RPTOUT -> WCL.CSH.JCSHRTRN.TRNRPT(+1) (133, ASA)          *
      * RULES : WC-NFR-004, CSH-BR-001                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MOVE-FILE    ASSIGN TO MOVESRT
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-MV.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BLF-KEY FILE STATUS IS WS-FS-BL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-IN                      PIC X(150).
       FD  BAL-FILE.
       01  BLF-REC.
           05  BLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       01  WS-FS-MV                     PIC X(2).
       01  WS-FS-BL                     PIC X(2).
       01  WS-MV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-BL-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PREV-ACCT                 PIC X(10) VALUE SPACES.
       01  WS-ACCT-CNT                  PIC 9(7) VALUE 0.
       01  WS-ACCT-NET                  PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-TOT-CR                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-TOT-DR                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-MOVE-CNT                  PIC 9(7) VALUE 0.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-TYPES.
           05  WS-TY-CNT                PIC S9(4) COMP VALUE 0.
           05  WS-TY OCCURS 40 TIMES.
               10  WS-TY-CODE           PIC X(4).
               10  WS-TY-N              PIC 9(7).
               10  WS-TY-AMT            PIC S9(15)V99 COMP-3.
       01  WS-LEDGER.
           05  WS-L-ACCTS               PIC 9(7) VALUE 0.
           05  WS-L-CASH                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-L-SWEEP               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-L-MARGIN              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-L-PEND-CR             PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-L-PEND-DR             PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-E-SWP                     PIC -ZZZ,ZZZ,ZZ9.99.
       COPY CSHCMOVE.
       COPY CSHCBALM.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT MOVE-FILE BAL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MV NOT = '00' OR WS-FS-BL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON MOVESRT/CSHBAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CSH' TO RP-APP
           MOVE 'DAILY CASH TRANSACTION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-MOVES
           PERFORM 2000-TYPE-TOTALS
           PERFORM 3000-LEDGER
           PERFORM 8090-RPT-CLOSE
           CLOSE MOVE-FILE BAL-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-MOVE-CNT TO WS-CTL-COUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-MOVES.
           MOVE 'CASH MOVEMENTS VALUED TODAY BY ACCOUNT' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    TYPE B           AMOUNT   SWEEP REDEEM'
                  '        BALANCE AFTER APP SOURCE REFERENCE      '
                  'ST MOVE ID'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM UNTIL WS-MV-EOF = 'Y'
               READ MOVE-FILE INTO CSH-MOVE-REC
                   AT END MOVE 'Y' TO WS-MV-EOF
               END-READ
               IF WS-MV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF MV-VALUE-DATE = RX-BUS-DATE
                       PERFORM 1100-ONE-MOVE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-PREV-ACCT NOT = SPACES
               PERFORM 1200-ACCT-TOTAL
           END-IF
           IF WS-MOVE-CNT = 0
               MOVE '   NONE - NO CASH MOVEMENTS TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ONE-MOVE.
           IF MV-ACCOUNT-NO NOT = WS-PREV-ACCT
               IF WS-PREV-ACCT NOT = SPACES
                   PERFORM 1200-ACCT-TOTAL
               END-IF
               MOVE MV-ACCOUNT-NO TO WS-PREV-ACCT
               MOVE 0 TO WS-ACCT-NET
               ADD 1 TO WS-ACCT-CNT
           END-IF
           ADD 1 TO WS-MOVE-CNT
           ADD MV-AMOUNT TO WS-ACCT-NET WS-CTL-AMOUNT
           IF MV-AMOUNT >= 0
               ADD MV-AMOUNT TO WS-TOT-CR
           ELSE
               ADD MV-AMOUNT TO WS-TOT-DR
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-TY-CNT OR WS-TY-CODE(WS-I) = MV-TYPE
               CONTINUE
           END-PERFORM
           IF WS-I > WS-TY-CNT AND WS-TY-CNT < 40
               ADD 1 TO WS-TY-CNT
               MOVE WS-TY-CNT TO WS-I
               MOVE MV-TYPE TO WS-TY-CODE(WS-I)
               MOVE 0 TO WS-TY-N(WS-I) WS-TY-AMT(WS-I)
           END-IF
           IF WS-I <= WS-TY-CNT
               ADD 1 TO WS-TY-N(WS-I)
               ADD MV-AMOUNT TO WS-TY-AMT(WS-I)
           END-IF
           MOVE MV-AMOUNT TO RP-E-AMT
           MOVE MV-SWEEP-REDEEM TO WS-E-SWP
           MOVE MV-BAL-AFTER TO RP-E-AMT2
           STRING MV-ACCOUNT-NO ' ' MV-TYPE ' ' MV-BUCKET ' ' RP-E-AMT
                  ' ' WS-E-SWP ' ' RP-E-AMT2 ' ' MV-SOURCE-APP ' '
                  MV-SOURCE-REF ' ' MV-STATUS ' ' MV-MOVE-ID
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       1200-ACCT-TOTAL.
           MOVE WS-ACCT-NET TO RP-E-AMT
           STRING '           ACCOUNT ' WS-PREV-ACCT ' NET MOVEMENT'
                  RP-E-AMT DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM 8040-RPT-BLANK.
       2000-TYPE-TOTALS.
           MOVE 'TOTALS BY MOVE TYPE' TO RP-SECTION
           MOVE 'TYPE      COUNT               AMOUNT' TO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TY-CNT
               MOVE WS-TY-N(WS-I) TO RP-E-CNT
               MOVE WS-TY-AMT(WS-I) TO RP-E-AMT
               STRING WS-TY-CODE(WS-I) ' ' RP-E-CNT ' ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE WS-MOVE-CNT TO RP-E-CNT
           MOVE WS-ACCT-CNT TO WS-DISP-CNT
           STRING 'ALL  ' RP-E-CNT ' MOVEMENTS ON' WS-DISP-CNT
                  ' ACCOUNTS' DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-TOT-CR TO RP-E-AMT
           MOVE WS-TOT-DR TO RP-E-AMT2
           STRING 'CREDITS ' RP-E-AMT '   DEBITS ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CTL-AMOUNT TO RP-E-AMT
           STRING 'NET     ' RP-E-AMT DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       3000-LEDGER.
           PERFORM UNTIL WS-BL-EOF = 'Y'
               READ BAL-FILE INTO CSH-BALANCE-REC
                   AT END MOVE 'Y' TO WS-BL-EOF
               END-READ
               IF WS-BL-EOF NOT = 'Y'
                   ADD 1 TO WS-L-ACCTS
                   ADD CB-CASH-BAL       TO WS-L-CASH
                   ADD CB-SWEEP-BAL      TO WS-L-SWEEP
                   ADD CB-MARGIN-DEBIT   TO WS-L-MARGIN
                   ADD CB-PENDING-CREDIT TO WS-L-PEND-CR
                   ADD CB-PENDING-DEBIT  TO WS-L-PEND-DR
               END-IF
           END-PERFORM
           MOVE 'CLOSING CASH LEDGER (WCL.CSH.BALANCE.KSDS)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-L-ACCTS TO RP-E-CNT
           STRING 'ACCOUNTS ON LEDGER    ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-L-CASH TO RP-E-AMT
           STRING 'CORE CASH             ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-L-SWEEP TO RP-E-AMT
           STRING 'BANK SWEEP            ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-L-MARGIN TO RP-E-AMT
           STRING 'MARGIN DEBIT          ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-L-PEND-CR TO RP-E-AMT
           MOVE WS-L-PEND-DR TO RP-E-AMT2
           STRING 'PENDING CR / DR       ' RP-E-AMT ' ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
