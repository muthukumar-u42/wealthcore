      *================================================================*
      * CUSB4100 - CUSTOMER RESERVE COMPUTATION (SEC RULE 15C3-3)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSRSRV, WEEKLY AS OF FRIDAY CLOSE. FROM THE CSH BALANCE  *
      * KSDS (CUSTOMER ACCOUNTS ONLY - HOUSE 'HO' ACCOUNTS EXCLUDED):  *
      *   CREDITS = FREE CREDIT CASH BALANCES + SHORT-SALE PROCEEDS +  *
      *             IN-TRANSIT CREDITS (PENDING). BANK SWEEP BALANCES  *
      *             ARE AT THE PROGRAM BANKS, NOT FIRM CREDITS         *
      *             (CUS-BR-022) - REPORTED AS EXCLUDED.               *
      *   DEBITS  = MARGIN DEBITS (SECURED). UNSECURED CASH-ACCOUNT    *
      *             DEBIT BALANCES ARE NOT FORMULA DEBITS.             *
      *   REQUIREMENT = MAX(0, CREDITS - DEBITS X (1 - 0.03)).         *
      *   ON DEPOSIT  = THE PRIOR COMPUTATION'S BALANCE AFTER ITS      *
      *                 REQUIRED DEPOSIT (FIRST RUN: REF PARAMETER     *
      *                 SRBA_ON_DEPOSIT).                              *
      *   DEPOSIT     = REQUIREMENT - ON DEPOSIT, DUE 10:00 ET ON THE  *
      *                 2ND BUSINESS DAY; ELSE WITHDRAWAL ALLOWED.     *
      * ONE RECORD PER CALC DATE ON WCL.CUS.RESERVE.KSDS (A RERUN      *
      * RECOMPUTES THE SAME DATE). UNKNOWN ACCOUNTS: CREDITS COUNT,    *
      * DEBITS DO NOT (CONSERVATIVE), RJ CUS-BR-020 RC 4.              *
      * CUS-EX-3: 150,000,000 - 90,000,000 X 0.97 = 62,700,000; ON     *
      * DEPOSIT 60,000,000 -> DEPOSIT 2,700,000 BY TUESDAY 10:00 ET.   *
      * RULES : CUS-BR-020, CUS-BR-021, CUS-BR-022                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB4100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BLF-KEY FILE STATUS IS WS-FS-BL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT RSV-FILE     ASSIGN TO CUSRSRV
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS RSF-KEY FILE STATUS IS WS-FS-RS.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  BAL-FILE.
       01  BLF-REC.
           05  BLF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  RSV-FILE.
       01  RSF-REC.
           05  RSF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-BL                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-RS                     PIC X(2).
       01  WS-BAL-EOF                   PIC X(1) VALUE 'N'.
       01  WS-RSV-EOF                   PIC X(1) VALUE 'N'.
       01  WS-PRIOR-FOUND               PIC X(1) VALUE 'N'.
       01  WS-TODAY-FOUND               PIC X(1) VALUE 'N'.
       01  WS-PRIOR-ON-DEP              PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-PRIOR-DEP-REQ             PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-DEBIT-FACTOR              PIC S9V99 COMP-3 VALUE 0.97.
       01  WS-AMT                       PIC S9(13)V99 COMP-3.
       01  WS-CUSTOMER                  PIC X(1).
       01  WS-E-AMT                     PIC -ZZZ,ZZZ,ZZZ,ZZ9.99.
       01  WS-E-AMT2                    PIC -ZZZ,ZZZ,ZZZ,ZZ9.99.
       COPY CSHCBALM.
       COPY CLICACCT.
       COPY CUSCRSRV.
       COPY REFCPLNK.
       COPY WCCALLNK.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB4100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT BAL-FILE ACCT-FILE
           OPEN I-O RSV-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-BL NOT = '00' OR WS-FS-AC NOT = '00' OR
              WS-FS-RS NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL/CLIACCT/CUSRSRV'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-PRIOR-COMPUTATION
           INITIALIZE CUS-RESERVE-REC
           MOVE RX-BUS-DATE TO RS-CALC-DATE
           PERFORM UNTIL WS-BAL-EOF = 'Y'
               READ BAL-FILE INTO CSH-BALANCE-REC
                   AT END MOVE 'Y' TO WS-BAL-EOF
               END-READ
               IF WS-BAL-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-ONE-ACCOUNT
               END-IF
           END-PERFORM
           PERFORM 3000-FORMULA
           PERFORM 4000-SAVE
           CLOSE BAL-FILE ACCT-FILE RSV-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> THE LATEST COMPUTATION BEFORE TODAY GIVES THE SRBA BALANCE
       1000-PRIOR-COMPUTATION.
           MOVE LOW-VALUES TO RSF-KEY
           START RSV-FILE KEY IS NOT LESS THAN RSF-KEY
               INVALID KEY MOVE 'Y' TO WS-RSV-EOF
           END-START
           PERFORM UNTIL WS-RSV-EOF = 'Y'
               READ RSV-FILE NEXT RECORD INTO CUS-RESERVE-REC
                   AT END MOVE 'Y' TO WS-RSV-EOF
               END-READ
               IF WS-RSV-EOF NOT = 'Y'
                   IF RS-CALC-DATE < RX-BUS-DATE
                       MOVE 'Y' TO WS-PRIOR-FOUND
                       MOVE RS-ON-DEPOSIT  TO WS-PRIOR-ON-DEP
                       MOVE RS-DEPOSIT-REQ TO WS-PRIOR-DEP-REQ
                   ELSE
                       IF RS-CALC-DATE = RX-BUS-DATE
                           MOVE 'Y' TO WS-TODAY-FOUND
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-PRIOR-FOUND = 'N'
               INITIALIZE REF-PARM-PARMS
               MOVE 'SRBA_ON_DEPOSIT' TO PP-PARAM-ID
               MOVE RX-BUS-DATE       TO PP-AS-OF-DATE
               CALL 'REFU0400' USING REF-PARM-PARMS
               IF PP-OK
                   MOVE PP-VALUE TO WS-PRIOR-ON-DEP
               END-IF
           END-IF.
       2000-ONE-ACCOUNT.
           MOVE 'Y' TO WS-CUSTOMER
           MOVE CB-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE 'N' TO WS-CUSTOMER
                   MOVE 'CUS-BR-020' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'BALANCE ACCOUNT NOT ON CLIACCT - CREDITS ONLY'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
           END-READ
           IF WS-CUSTOMER = 'Y' AND AC-HOUSE
               COMPUTE RS-HOUSE-EXCLUDED = RS-HOUSE-EXCLUDED
                   + CB-CASH-BAL + CB-SWEEP-BAL
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO RS-ACCT-CNT
      *> RULE CUS-BR-020 CREDITS: FREE CREDITS, SHORT PROCEEDS, PAYABLE
           IF CB-CASH-BAL > 0
               ADD CB-CASH-BAL TO RS-FREE-CREDITS
           END-IF
           MOVE CB-SHORT-BAL TO WS-AMT
           IF WS-AMT < 0
               COMPUTE WS-AMT = 0 - WS-AMT
           END-IF
           ADD WS-AMT TO RS-SHORT-CREDITS
           IF CB-PENDING-CREDIT > 0
               ADD CB-PENDING-CREDIT TO RS-INTRANSIT-CREDITS
           END-IF
      *> RULE CUS-BR-022 SWEEP BALANCES SIT AT THE PROGRAM BANKS
           ADD CB-SWEEP-BAL TO RS-SWEEP-EXCLUDED
      *> RULE CUS-BR-020 DEBITS: MARGIN DEBITS SECURED BY COLLATERAL
           IF WS-CUSTOMER = 'Y' AND CB-MARGIN-DEBIT > 0
               ADD CB-MARGIN-DEBIT TO RS-MARGIN-DEBITS
           END-IF.
      *> RULE CUS-BR-020 REQUIREMENT = MAX(0, CREDITS - DEBITS X 0.97)
      *> RULE CUS-BR-021 DEPOSIT BY 10:00 ET ON THE 2ND BUSINESS DAY
       3000-FORMULA.
           COMPUTE RS-TOTAL-CREDITS = RS-FREE-CREDITS
                 + RS-SHORT-CREDITS + RS-INTRANSIT-CREDITS
           COMPUTE RS-NET-DEBITS ROUNDED =
                 RS-MARGIN-DEBITS * WS-DEBIT-FACTOR
           COMPUTE RS-REQUIREMENT = RS-TOTAL-CREDITS - RS-NET-DEBITS
           IF RS-REQUIREMENT < 0
               MOVE 0 TO RS-REQUIREMENT
           END-IF
           COMPUTE RS-ON-DEPOSIT = WS-PRIOR-ON-DEP + WS-PRIOR-DEP-REQ
           IF RS-REQUIREMENT > RS-ON-DEPOSIT
               COMPUTE RS-DEPOSIT-REQ = RS-REQUIREMENT - RS-ON-DEPOSIT
           ELSE
               COMPUTE RS-WITHDRAW-OK = RS-ON-DEPOSIT - RS-REQUIREMENT
           END-IF
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD '      TO CL-FUNCTION
           MOVE 'NYSE'      TO CL-CALENDAR-ID
           MOVE RX-BUS-DATE TO CL-DATE-IN
           MOVE 2           TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF CL-OK
               MOVE CL-DATE-OUT TO RS-DEADLINE
           END-IF
           MOVE RX-RUN-ID TO RS-RUN-ID
           MOVE RS-TOTAL-CREDITS TO WS-E-AMT
           MOVE RS-MARGIN-DEBITS TO WS-E-AMT2
           DISPLAY 'CUSB4100 ' RS-CALC-DATE ' CREDITS ' WS-E-AMT
                   ' DEBITS ' WS-E-AMT2
           MOVE RS-REQUIREMENT TO WS-E-AMT
           MOVE RS-ON-DEPOSIT TO WS-E-AMT2
           DISPLAY 'CUSB4100 REQUIREMENT ' WS-E-AMT ' ON DEPOSIT '
                   WS-E-AMT2
           MOVE RS-SWEEP-EXCLUDED TO WS-E-AMT
           DISPLAY 'CUSB4100 SWEEP EXCLUDED (CUS-BR-022) ' WS-E-AMT
           IF RS-DEPOSIT-REQ > 0
               MOVE RS-DEPOSIT-REQ TO WS-E-AMT
               DISPLAY 'CUSB4100 DEPOSIT REQUIRED ' WS-E-AMT
                       ' BY 10:00 ET ' RS-DEADLINE
           ELSE
               MOVE RS-WITHDRAW-OK TO WS-E-AMT
               DISPLAY 'CUSB4100 NO DEPOSIT - WITHDRAWAL ALLOWED '
                       WS-E-AMT
           END-IF.
       4000-SAVE.
           MOVE RS-CALC-DATE TO RSF-KEY
           IF WS-TODAY-FOUND = 'Y'
               READ RSV-FILE
                   INVALID KEY CONTINUE
               END-READ
               REWRITE RSF-REC FROM CUS-RESERVE-REC
           ELSE
               WRITE RSF-REC FROM CUS-RESERVE-REC
           END-IF
           IF WS-FS-RS NOT = '00'
               MOVE 'U0104' TO RX-ABEND-CODE
               MOVE 'RESERVE KSDS WRITE FAILED' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT
           ADD RS-DEPOSIT-REQ TO WS-CTL-AMOUNT.
       COPY WCPSTD.
