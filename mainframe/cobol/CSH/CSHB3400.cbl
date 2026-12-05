      *================================================================*
      * CSHB3400 - SWEEP BANK ALLOCATION (FDIC LIMIT)                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHFDIC STEP CF010 (EOD, AFTER THE SWEEP JCSHSWEP).       *
      * SWEEP BALANCES ARE SUMMED PER DEPOSITOR (CLI CLIENT) AND       *
      * OWNERSHIP CATEGORY, THEN SPREAD OVER THE ACTIVE PROGRAM BANKS  *
      * IN PB-SEQ ORDER UP TO PB-CAP ($246,000) PER BANK; THE EXCESS   *
      * GOES TO THE OVERFLOW MONEY FUND 'MMF-OVFL' (NOT INSURED).      *
      * OWNERSHIP CATEGORY: IRA ACCOUNT (TYPE IR) -> IRA, ELSE CLIENT  *
      * TYPE IND -> SGL, JNT -> JNT, ENT -> CORP, TRST -> TRST.        *
      * FULL SNAPSHOT EACH RUN (RE-RUNNABLE).                          *
      * RC 0 OK; RC 4 SWEEP ACCOUNT WITHOUT A CLI ACCOUNT/CLIENT;      *
      * RC 8 CONTROL: ALLOCATED TOTAL NOT EQUAL TO THE SWEEP TOTAL,    *
      *      NO ACTIVE PROGRAM BANK, OR TABLE OVERFLOW.                *
      * RULES : CSH-BR-013                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB3400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT BANK-FILE    ASSIGN TO PGMBANK
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PBF-KEY FILE STATUS IS WS-FS-PB.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT CLT-FILE     ASSIGN TO CLICLNT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CLF-KEY FILE STATUS IS WS-FS-CL.
           SELECT ALOC-FILE    ASSIGN TO BANKALOC
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  BANK-FILE.
       01  PBF-REC.
           05  PBF-KEY                  PIC X(2).
           05  FILLER                   PIC X(78).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  CLT-FILE.
       01  CLF-REC.
           05  CLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  ALOC-FILE RECORDING MODE F.
       01  ALOC-OUT                     PIC X(100).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CSHCBALM.
       COPY CSHCBANK.
       COPY CSHCBALC.
       COPY CLICACCT.
       COPY CLICCLNT.
       01  WS-FS-CB                     PIC X(2).
       01  WS-FS-PB                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-CL                     PIC X(2).
       01  WS-CAT                       PIC X(4).
       01  WS-A-SEQ                     PIC 9(2).
       01  WS-A-BANK                    PIC X(8).
       01  WS-A-INS                     PIC X(1).
       01  WS-I                         PIC S9(5) COMP VALUE 0.
       01  WS-B                         PIC S9(5) COMP VALUE 0.
       01  WS-IX                        PIC S9(5) COMP VALUE 0.
       01  WS-N-BANK                    PIC S9(5) COMP VALUE 0.
       01  WS-N-GRP                     PIC S9(5) COMP VALUE 0.
       01  WS-REST                      PIC S9(13)V99 COMP-3.
       01  WS-PART                      PIC S9(13)V99 COMP-3.
       01  WS-TOT-SWEEP                 PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-TOT-ALLOC                 PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-TOT-INS                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-TOT-OVF                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-D-AMT                     PIC -(12)9.99.
       01  WS-D-AMT2                    PIC -(12)9.99.
       01  WS-D-AMT3                    PIC -(12)9.99.
       01  WS-BANK-TAB.
           05  WS-BK OCCURS 20 TIMES.
               10  WS-BK-ID             PIC X(8).
               10  WS-BK-SEQ            PIC 9(2).
               10  WS-BK-CAP            PIC S9(13)V99 COMP-3.
       01  WS-GRP-TAB.
           05  WS-GR OCCURS 2000 TIMES.
               10  WS-GR-CLIENT         PIC X(10).
               10  WS-GR-CAT            PIC X(4).
               10  WS-GR-AMT            PIC S9(13)V99 COMP-3.
               10  WS-GR-CNT            PIC 9(3).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB3400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT BAL-FILE BANK-FILE ACCT-FILE CLT-FILE
           OPEN OUTPUT ALOC-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CB NOT = '00' OR WS-FS-PB NOT = '00'
              OR WS-FS-AC NOT = '00' OR WS-FS-CL NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL/PGMBANK/CLIACCT/CLICLNT'
                   TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-LOAD-BANKS
           IF WS-N-BANK = 0
               MOVE 'NO ACTIVE PROGRAM BANK' TO ER-MESSAGE
               PERFORM 8900-CONTROL-FAIL
           ELSE
               PERFORM 2000-GROUP-SWEEP
               PERFORM 3000-ALLOCATE
                   VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N-GRP
               PERFORM 4000-CONTROL
           END-IF
           CLOSE BAL-FILE BANK-FILE ACCT-FILE CLT-FILE ALOC-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LOAD-BANKS.
           PERFORM UNTIL WS-FS-PB NOT = '00'
               READ BANK-FILE NEXT RECORD
                   AT END MOVE '10' TO WS-FS-PB
               END-READ
               IF WS-FS-PB = '00'
                   MOVE PBF-REC TO CSH-PGM-BANK-REC
                   IF PB-ACTIVE AND PB-CAP > 0 AND WS-N-BANK < 20
                       ADD 1 TO WS-N-BANK
                       MOVE PB-BANK-ID TO WS-BK-ID(WS-N-BANK)
                       MOVE PB-SEQ     TO WS-BK-SEQ(WS-N-BANK)
                       MOVE PB-CAP     TO WS-BK-CAP(WS-N-BANK)
                   END-IF
               END-IF
           END-PERFORM.
       2000-GROUP-SWEEP.
           PERFORM UNTIL WS-FS-CB NOT = '00'
               READ BAL-FILE NEXT RECORD
                   AT END MOVE '10' TO WS-FS-CB
               END-READ
               IF WS-FS-CB = '00'
                   MOVE CBF-REC TO CSH-BALANCE-REC
                   ADD 1 TO WS-READ-CNT
                   IF CB-SWEEP-BAL > 0
                       PERFORM 2100-ONE-ACCOUNT
                   END-IF
               END-IF
           END-PERFORM.
       2100-ONE-ACCOUNT.
           MOVE CB-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE
           IF WS-FS-AC NOT = '00'
               MOVE 'CSH-BR-013' TO ER-RULE-ID
               MOVE 04 TO ER-SEVERITY
               MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'SWEEP BALANCE ON AN ACCOUNT UNKNOWN TO CLI'
                   TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE ACF-REC TO CLI-ACCOUNT-REC
           MOVE AC-CLIENT-ID TO CLF-KEY
           READ CLT-FILE
           IF WS-FS-CL NOT = '00'
               MOVE 'CSH-BR-013' TO ER-RULE-ID
               MOVE 04 TO ER-SEVERITY
               MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE AC-CLIENT-ID TO ER-FIELD-VALUE
               MOVE 'SWEEP ACCOUNT CLIENT NOT ON THE CLIENT MASTER'
                   TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE CLF-REC TO CLI-CLIENT-REC
           EVALUATE TRUE
               WHEN AC-IRA          MOVE 'IRA ' TO WS-CAT
               WHEN CC-JOINT        MOVE 'JNT ' TO WS-CAT
               WHEN CC-ENTITY       MOVE 'CORP' TO WS-CAT
               WHEN CC-TRUST        MOVE 'TRST' TO WS-CAT
               WHEN OTHER           MOVE 'SGL ' TO WS-CAT
           END-EVALUATE
           ADD CB-SWEEP-BAL TO WS-TOT-SWEEP
           MOVE 0 TO WS-IX
           PERFORM VARYING WS-B FROM 1 BY 1 UNTIL WS-B > WS-N-GRP
               IF WS-GR-CLIENT(WS-B) = AC-CLIENT-ID
                  AND WS-GR-CAT(WS-B) = WS-CAT
                   MOVE WS-B TO WS-IX
                   MOVE WS-N-GRP TO WS-B
               END-IF
           END-PERFORM
           IF WS-IX = 0
               IF WS-N-GRP >= 2000
                   MOVE 'DEPOSITOR TABLE OVERFLOW (2000)' TO ER-MESSAGE
                   PERFORM 8900-CONTROL-FAIL
                   EXIT PARAGRAPH
               END-IF
               ADD 1 TO WS-N-GRP
               MOVE WS-N-GRP TO WS-IX
               MOVE AC-CLIENT-ID TO WS-GR-CLIENT(WS-IX)
               MOVE WS-CAT       TO WS-GR-CAT(WS-IX)
               MOVE 0            TO WS-GR-AMT(WS-IX) WS-GR-CNT(WS-IX)
           END-IF
           ADD CB-SWEEP-BAL TO WS-GR-AMT(WS-IX)
           ADD 1 TO WS-GR-CNT(WS-IX).
       3000-ALLOCATE.
           MOVE WS-GR-AMT(WS-I) TO WS-REST
           PERFORM VARYING WS-B FROM 1 BY 1
                   UNTIL WS-B > WS-N-BANK OR WS-REST = 0
               IF WS-REST > WS-BK-CAP(WS-B)
                   MOVE WS-BK-CAP(WS-B) TO WS-PART
               ELSE
                   MOVE WS-REST TO WS-PART
               END-IF
               SUBTRACT WS-PART FROM WS-REST
               ADD WS-PART TO WS-TOT-INS
               MOVE WS-BK-SEQ(WS-B) TO WS-A-SEQ
               MOVE WS-BK-ID(WS-B)  TO WS-A-BANK
               MOVE 'Y' TO WS-A-INS
               PERFORM 3100-WRITE-ALLOC
           END-PERFORM
           IF WS-REST > 0
               MOVE WS-REST TO WS-PART
               ADD WS-PART TO WS-TOT-OVF
               MOVE 99 TO WS-A-SEQ
               MOVE 'MMF-OVFL' TO WS-A-BANK
               MOVE 'N' TO WS-A-INS
               PERFORM 3100-WRITE-ALLOC
           END-IF.
       3100-WRITE-ALLOC.
           INITIALIZE CSH-BANK-ALLOC-REC
               REPLACING ALPHANUMERIC BY SPACES NUMERIC BY ZERO
           MOVE RX-BUS-DATE       TO BA-BUS-DATE
           MOVE WS-GR-CLIENT(WS-I) TO BA-CLIENT-ID
           MOVE WS-GR-CAT(WS-I)   TO BA-CATEGORY
           MOVE WS-PART           TO BA-AMOUNT
           MOVE WS-GR-CNT(WS-I)   TO BA-ACCT-COUNT
           MOVE RX-RUN-ID         TO BA-RUN-ID
           MOVE WS-A-SEQ          TO BA-BANK-SEQ
           MOVE WS-A-BANK         TO BA-BANK-ID
           MOVE WS-A-INS          TO BA-INSURED
           WRITE ALOC-OUT FROM CSH-BANK-ALLOC-REC
           ADD 1 TO WS-WRITE-CNT
           ADD WS-PART TO WS-TOT-ALLOC WS-CTL-AMOUNT
           MOVE WS-PART TO WS-D-AMT
           DISPLAY 'CSHB3400 ALLOC ' BA-CLIENT-ID ' ' BA-CATEGORY ' '
                   BA-BANK-ID ' ' BA-INSURED ' ' WS-D-AMT.
       4000-CONTROL.
           MOVE WS-TOT-SWEEP TO WS-D-AMT
           MOVE WS-TOT-INS   TO WS-D-AMT2
           MOVE WS-TOT-OVF   TO WS-D-AMT3
           DISPLAY 'CSHB3400 TOTALS SWEEP ' WS-D-AMT ' INSURED '
                   WS-D-AMT2 ' OVERFLOW ' WS-D-AMT3
           IF WS-TOT-ALLOC NOT = WS-TOT-SWEEP
               MOVE 'ALLOCATED TOTAL NOT EQUAL TO SWEEP TOTAL'
                   TO ER-MESSAGE
               PERFORM 8900-CONTROL-FAIL
           END-IF.
       8900-CONTROL-FAIL.
           MOVE 'CSH-BR-013' TO ER-RULE-ID
           MOVE 08 TO ER-SEVERITY
           MOVE 'CONTROL' TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
       COPY WCPSTD.
