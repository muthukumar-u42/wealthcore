      *================================================================*
      * CUSR8200 - DAILY CUSTODY DECISION REPORT                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSRDEC STEP UD020 (AFTER SORT WCSRDECN). ONE MATCH-MERGE *
      * OF POSMAST (ACCOUNT + SECURITY) WITH CUS.LOCATION (ACCOUNT +   *
      * SECURITY + LOCATION):                                          *
      *   1 POSSESSION AND CONTROL (CUS-BR-010, FULLY-PAID TEST): A    *
      *     SETTLED LONG POSITION NOT 100% IN GOOD CONTROL IS A        *
      *     DEFICIT; THE RESOLUTION STEP FOLLOWS CUS-BR-013 (MOVE FROM *
      *     TRAN WHEN THE LEGEND IS REMOVED, ELSE RECALL / BUY-IN).    *
      *     LOCATED SHARES WITH NO SETTLED POSITION ARE AN EXCESS.     *
      *     (MARGIN EXCESS, CUS-BR-011, IS THE SEGREGATION JOB.)       *
      *   2 STOCK-RECORD BALANCE PROOF PER SECURITY (CUS-BR-001):      *
      *     SETTLED LONG + SHORT (AS POSITIVE) = SUM OF LOCATIONS;     *
      *     A DIFFERENCE IS A STOCK-RECORD BREAK (REC CATEGORY STKREC).*
      *   3 RESERVE DECISION OF THE LATEST COMPUTATION (CUS-BR-021):   *
      *     DEPOSIT DUE BY THE DEADLINE / WITHDRAWAL ALLOWED.          *
      *   4 EVERY CUS REJECT OF THE DAY; 5 DECISION SUMMARY.           *
      * IN : POSMAST, CUSLOCN, CUSRSRV (KSDS), DECIN                   *
      * OUT: RPTOUT -> WCL.CUS.JCUSRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : CUS-BR-001, CUS-BR-003, CUS-BR-010, CUS-BR-013,        *
      *         CUS-BR-021                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT LOC-FILE     ASSIGN TO CUSLOCN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LCF-KEY FILE STATUS IS WS-FS-LC.
           SELECT RSV-FILE     ASSIGN TO CUSRSRV
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS RSF-KEY FILE STATUS IS WS-FS-RS.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  LOC-FILE.
       01  LCF-REC.
           05  LCF-KEY                  PIC X(26).
           05  FILLER                   PIC X(94).
       FD  RSV-FILE.
       01  RSF-REC.
           05  RSF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  DECIN-FILE RECORDING MODE F.
       01  DECIN-REC                    PIC X(400).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCRPTRJW.
       COPY POSCPOSM.
       COPY CUSCLOCN.
       COPY CUSCRSRV.
       01  WS-FS-PM                     PIC X(2).
       01  WS-FS-LC                     PIC X(2).
       01  WS-FS-RS                     PIC X(2).
       01  WS-PM-EOF                    PIC X(1) VALUE 'N'.
       01  WS-CL-EOF                    PIC X(1) VALUE 'N'.
       01  WS-IN-EOF                    PIC X(1).
       01  WS-PM-K                      PIC X(22).
       01  WS-CL-K                      PIC X(22).
       01  WS-K                         PIC X(22).
       01  WS-K-R REDEFINES WS-K.
           05  WS-K-ACCT                PIC X(10).
           05  WS-K-SEC                 PIC X(12).
       01  WS-OWN-LONG                  PIC S9(13)V9(4) COMP-3.
       01  WS-OWN-SHORT                 PIC S9(13)V9(4) COMP-3.
       01  WS-LOC-GOOD                  PIC S9(13)V9(4) COMP-3.
       01  WS-LOC-TRAN                  PIC S9(13)V9(4) COMP-3.
       01  WS-LOC-ALL                   PIC S9(13)V9(4) COMP-3.
       01  WS-DIFF                      PIC S9(15)V9(4) COMP-3.
       01  WS-DECISION                  PIC X(44).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-SHOWN                     PIC 9(7).
       01  WS-E-Q1                      PIC ---,---,--9.9999.
       01  WS-E-Q2                      PIC ---,---,--9.9999.
       01  WS-E-Q3                      PIC ---,---,--9.9999.
       01  WS-SEC-TAB.
           05  WS-SEC-N                 PIC S9(4) COMP VALUE 0.
           05  WS-SEC-ENT OCCURS 500 TIMES.
               10  WS-ST-SEC            PIC X(12).
               10  WS-ST-OWN            PIC S9(15)V9(4) COMP-3.
               10  WS-ST-LOC            PIC S9(15)V9(4) COMP-3.
       01  WS-HAVE-RSV                  PIC X(1) VALUE 'N'.
       01  WS-LAST-RSV                  PIC X(200).
       01  WS-CNT.
           05  WS-PAIRS                 PIC 9(7) VALUE 0.
           05  WS-DEF-CNT               PIC 9(7) VALUE 0.
           05  WS-EXC-CNT               PIC 9(7) VALUE 0.
           05  WS-DEF-QTY               PIC S9(15)V9(4) COMP-3 VALUE 0.
           05  WS-BRK-CNT               PIC 9(7) VALUE 0.
           05  WS-BAL-CNT               PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT POS-FILE LOC-FILE RSV-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PM NOT = '00' OR WS-FS-LC NOT = '00'
              OR WS-FS-RS NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON POSMAST / CUSLOCN / CUSRSRV'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'CUS' TO RP-APP
           MOVE 'DAILY CUSTODY DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-POSS-CONTROL
           PERFORM 2000-PROOF
           PERFORM 3000-RESERVE
           PERFORM 8500-REJ-SECTION
           PERFORM 4000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE POS-FILE LOC-FILE RSV-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CUS-BR-010 / CUS-BR-013 POSSESSION AND CONTROL
       1000-POSS-CONTROL.
           MOVE 'POSSESSION AND CONTROL - DEFICITS AND EXCESSES'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    SECURITY        SETTLED LONG      GOOD '
                  'CONTROL    TRAN/RESTRICTED DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 0 TO WS-SHOWN
           PERFORM 1810-READ-POS
           PERFORM 1820-READ-LOC
           PERFORM UNTIL WS-PM-EOF = 'Y' AND WS-CL-EOF = 'Y'
               IF WS-PM-K < WS-CL-K
                   MOVE WS-PM-K TO WS-K
               ELSE
                   MOVE WS-CL-K TO WS-K
               END-IF
               PERFORM 1100-ONE-PAIR
           END-PERFORM
           IF WS-SHOWN = 0
               MOVE '   NONE - EVERY SETTLED LONG IS IN GOOD CONTROL'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ONE-PAIR.
           ADD 1 TO WS-PAIRS
           MOVE 0 TO WS-OWN-LONG WS-OWN-SHORT WS-LOC-GOOD
                     WS-LOC-TRAN WS-LOC-ALL
           IF WS-PM-K = WS-K
               IF PM-SD-QTY > 0
                   MOVE PM-SD-QTY TO WS-OWN-LONG
               END-IF
               COMPUTE WS-OWN-SHORT = FUNCTION ABS(PM-SHORT-QTY)
               PERFORM 1810-READ-POS
           END-IF
           PERFORM UNTIL WS-CL-K NOT = WS-K
               ADD CL-QTY TO WS-LOC-ALL
               IF CL-RESTRICTED NOT = 'Y'
                  AND (CL-LOCATION = 'DTC ' OR 'FED ' OR 'VLT '
                       OR 'SEG ' OR 'SEGR')
                   ADD CL-QTY TO WS-LOC-GOOD
               ELSE
                   ADD CL-QTY TO WS-LOC-TRAN
               END-IF
               PERFORM 1820-READ-LOC
           END-PERFORM
           PERFORM 1300-ADD-SECURITY
           MOVE SPACES TO WS-DECISION
           EVALUATE TRUE
               WHEN WS-OWN-LONG > WS-LOC-GOOD AND WS-LOC-TRAN > 0
                   MOVE 'DEFICIT - MOVE FROM TRAN ON LEGEND REMOVAL'
                     TO WS-DECISION
               WHEN WS-OWN-LONG > WS-LOC-GOOD
                   MOVE 'DEFICIT - RECALL / BUY-IN BY 10:00 BD+1'
                     TO WS-DECISION
               WHEN WS-LOC-ALL > WS-OWN-LONG + WS-OWN-SHORT
                   MOVE 'EXCESS - NO SETTLED POSITION' TO WS-DECISION
           END-EVALUATE
           IF WS-DECISION(1:7) = 'DEFICIT'
               ADD 1 TO WS-DEF-CNT
               COMPUTE WS-DEF-QTY = WS-DEF-QTY + WS-OWN-LONG
                                  - WS-LOC-GOOD
           END-IF
           IF WS-DECISION(1:6) = 'EXCESS'
               ADD 1 TO WS-EXC-CNT
           END-IF
           IF WS-DECISION NOT = SPACES
               ADD 1 TO WS-SHOWN
               MOVE WS-OWN-LONG TO WS-E-Q1
               MOVE WS-LOC-GOOD TO WS-E-Q2
               MOVE WS-LOC-TRAN TO WS-E-Q3
               STRING WS-K-ACCT ' ' WS-K-SEC ' ' WS-E-Q1 ' ' WS-E-Q2
                      ' ' WS-E-Q3 ' ' WS-DECISION
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1300-ADD-SECURITY.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-SEC-N OR WS-ST-SEC(WS-I) = WS-K-SEC
               CONTINUE
           END-PERFORM
           IF WS-I > WS-SEC-N
               IF WS-SEC-N >= 500
                   MOVE 'U0102' TO RX-ABEND-CODE
                   MOVE 'SECURITY TABLE FULL (500)' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               ADD 1 TO WS-SEC-N
               MOVE WS-SEC-N TO WS-I
               MOVE WS-K-SEC TO WS-ST-SEC(WS-I)
               MOVE 0 TO WS-ST-OWN(WS-I) WS-ST-LOC(WS-I)
           END-IF
           COMPUTE WS-ST-OWN(WS-I) = WS-ST-OWN(WS-I) + WS-OWN-LONG
                                   + WS-OWN-SHORT
           ADD WS-LOC-ALL TO WS-ST-LOC(WS-I).
       1810-READ-POS.
           READ POS-FILE INTO POS-POSITION-REC
               AT END
                   MOVE 'Y' TO WS-PM-EOF
                   MOVE HIGH-VALUES TO WS-PM-K
               NOT AT END
                   ADD 1 TO WS-READ-CNT
                   MOVE PM-KEY TO WS-PM-K
           END-READ.
       1820-READ-LOC.
           READ LOC-FILE INTO CUS-LOCATION-REC
               AT END
                   MOVE 'Y' TO WS-CL-EOF
                   MOVE HIGH-VALUES TO WS-CL-K
               NOT AT END
                   ADD 1 TO WS-READ-CNT
                   MOVE CL-KEY(1:22) TO WS-CL-K
           END-READ.
      *> RULE CUS-BR-001 STOCK RECORD BALANCE PROOF
       2000-PROOF.
           MOVE 'STOCK-RECORD BALANCE PROOF BY SECURITY (SETTLED)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SECURITY            OWNERSHIP          LOCATED     '
                  '   DIFFERENCE RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SEC-N
               COMPUTE WS-DIFF = WS-ST-OWN(WS-I) - WS-ST-LOC(WS-I)
               IF WS-ST-OWN(WS-I) = 0 AND WS-ST-LOC(WS-I) = 0
                   EXIT PERFORM CYCLE
               END-IF
               IF WS-DIFF = 0
                   ADD 1 TO WS-BAL-CNT
                   MOVE 'BALANCED' TO WS-DECISION
               ELSE
                   ADD 1 TO WS-BRK-CNT
                   MOVE 'BREAK - STKREC' TO WS-DECISION
               END-IF
               MOVE WS-ST-OWN(WS-I) TO WS-E-Q1
               MOVE WS-ST-LOC(WS-I) TO WS-E-Q2
               MOVE WS-DIFF TO WS-E-Q3
               STRING WS-ST-SEC(WS-I) ' ' WS-E-Q1 ' ' WS-E-Q2 ' '
                      WS-E-Q3 ' ' WS-DECISION
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           IF WS-SEC-N = 0
               MOVE '   NONE - NO POSITIONS OR LOCATIONS' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE CUS-BR-021 DEPOSIT / WITHDRAWAL DECISION
       3000-RESERVE.
           MOVE 'CUSTOMER RESERVE DECISION (LATEST COMPUTATION)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ RSV-FILE INTO CUS-RESERVE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   IF RS-CALC-DATE > RX-BUS-DATE
                       MOVE 'Y' TO WS-IN-EOF
                   ELSE
                       MOVE CUS-RESERVE-REC TO WS-LAST-RSV
                       MOVE 'Y' TO WS-HAVE-RSV
                   END-IF
               END-IF
           END-PERFORM
           IF WS-HAVE-RSV NOT = 'Y'
               MOVE '   NONE - NO RESERVE COMPUTATION ON FILE'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
               EXIT PARAGRAPH
           END-IF
           MOVE WS-LAST-RSV TO CUS-RESERVE-REC
           MOVE RS-REQUIREMENT TO RP-E-AMT
           MOVE RS-ON-DEPOSIT  TO RP-E-AMT2
           STRING 'CALC ' RS-CALC-DATE ' REQUIREMENT ' RP-E-AMT
                  ' ON DEPOSIT ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           EVALUATE TRUE
               WHEN RS-DEPOSIT-REQ > 0
                   MOVE RS-DEPOSIT-REQ TO RP-E-AMT
                   IF RX-BUS-DATE > RS-DEADLINE
                       MOVE 'DEADLINE PASSED - CONFIRM SRBA DEPOSIT'
                         TO WS-DECISION
                   ELSE
                       IF RX-BUS-DATE = RS-DEADLINE
                           MOVE 'DUE TODAY 10:00 ET' TO WS-DECISION
                       ELSE
                           MOVE 'OPEN' TO WS-DECISION
                       END-IF
                   END-IF
                   STRING 'DEPOSIT REQUIRED      ' RP-E-AMT
                          ' BY ' RS-DEADLINE ' ' WS-DECISION
                          DELIMITED BY SIZE INTO RP-TEXT
               WHEN RS-WITHDRAW-OK > 0
                   MOVE RS-WITHDRAW-OK TO RP-E-AMT
                   STRING 'WITHDRAWAL ALLOWED    ' RP-E-AMT
                          DELIMITED BY SIZE INTO RP-TEXT
               WHEN OTHER
                   STRING 'ON DEPOSIT EQUALS THE REQUIREMENT - '
                          'NO MOVEMENT'
                          DELIMITED BY SIZE INTO RP-TEXT
           END-EVALUATE
           PERFORM 8020-RPT-DETAIL.
       4000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-PAIRS TO RP-E-CNT
           STRING 'ACCOUNT / SECURITY PAIRS     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-DEF-CNT TO RP-E-CNT
           MOVE WS-DEF-QTY TO RP-E-QTY
           STRING '  CONTROL DEFICITS           ' RP-E-CNT
                  ' QTY ' RP-E-QTY
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-EXC-CNT TO RP-E-CNT
           STRING '  EXCESS LOCATIONS           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-BAL-CNT TO RP-E-CNT
           STRING 'SECURITIES BALANCED          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-BRK-CNT TO RP-E-CNT
           STRING 'STOCK-RECORD BREAKS          ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'CUS REJECTS / EXCEPTIONS     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-PAIRS + WS-BRK-CNT + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
