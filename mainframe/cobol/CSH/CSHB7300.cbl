      *================================================================*
      * CSHB7300 - 15c3-3 FREE-CREDIT FILE TO GLX                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCSHFREE STEP FC010 (CSH EOD, AFTER THE TRADE-DATE CASH    *
      * PROJECTION, WHICH SETS THE PENDING BUCKETS). READS EVERY       *
      * ACCOUNT ON WCL.CSH.BALANCE.KSDS WITH ITS CLI ACCOUNT AND       *
      * WRITES ONE FC RECORD (CSHCFREE) PER ACCOUNT TO FREERAW, FRAMED *
      * BY A HEADER AND A TRAILER (WCSU0030):                          *
      *   FREE CREDIT  = CASH BALANCE WHEN IT IS A CREDIT (CUS-BR-020) *
      *   SHORT CREDIT = SHORT-SALE PROCEEDS IN THE SHORT BUCKET       *
      *                  (ABSOLUTE VALUE, CSH-BR-022)                  *
      *   IN-TRANSIT   = PENDING CREDIT (UNSETTLED SALE PROCEEDS AND   *
      *                  SCHEDULED ACH DEPOSITS)                       *
      *   CREDIT TOTAL = FREE + SHORT + IN-TRANSIT, CUSTOMER ACCOUNTS  *
      *   SWEEP EXCLUDED = SWEEP BALANCE AT THE PROGRAM BANKS          *
      *                  (CUS-BR-022)                                  *
      *   MARGIN DEBIT = CUSTOMER DEBIT SECURED BY COLLATERAL          *
      * HOUSE ACCOUNTS (AC-ACCT-TYPE HO) ARE LISTED WITH CLASS HOUS    *
      * AND ZERO CREDIT TOTAL. BALANCES WITHOUT A CLI ACCOUNT ARE      *
      * CLASS NOCL AND COUNTED AS CUSTOMER CREDITS.                    *
      * THE SAME FILE IS WRITTEN TO WCL.CSH.FREECUR (CURRENT COPY FOR  *
      * THE CSH DAILY DECISION REPORT).                                *
      * REJECTS: BALANCE WITHOUT A CLI ACCOUNT (SEV 4, ER HOUSE        *
      *   ACCOUNTS EXEMPT), NEGATIVE SWEEP BALANCE (SEV 4).            *
      * RULES : CUS-BR-020, CUS-BR-022, CSH-BR-022, CSH-BR-003         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHB7300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BLF-KEY FILE STATUS IS WS-FS-BL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT OUT-FILE     ASSIGN TO FREERAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO FREECUR
               ORGANIZATION IS SEQUENTIAL.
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
       FD  OUT-FILE RECORDING MODE F.
       01  OUT-REC                      PIC X(200).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-REC                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CSHCBALM.
       COPY CSHCFREE.
       01  WS-FS-BL                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-BAL-EOF                   PIC X(1) VALUE 'N'.
       01  WS-ACCT-OK                   PIC X(1).
       01  WS-AMT                       PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-AMT2                   PIC -(12)9.99.
       01  WS-CNT.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-CUST                PIC 9(7) VALUE 0.
           05  WS-C-HOUSE               PIC 9(7) VALUE 0.
           05  WS-C-NOCLI               PIC 9(7) VALUE 0.
           05  WS-C-FREE-N              PIC 9(7) VALUE 0.
           05  WS-T-FREE                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-SHORT               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-TRANSIT             PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-CREDIT              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-SWEEP               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-DEBIT               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-HOUSE               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-HASH                  PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CSHB7300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT BAL-FILE ACCT-FILE
           OPEN OUTPUT OUT-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-BL NOT = '00' OR WS-FS-AC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CSHBAL/CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-BAL-EOF = 'Y'
               READ BAL-FILE NEXT INTO CSH-BALANCE-REC
                   AT END MOVE 'Y' TO WS-BAL-EOF
               END-READ
               IF WS-BAL-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-ONE-ACCOUNT
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           MOVE WS-T-FREE   TO WS-ED-AMT
           MOVE WS-T-CREDIT TO WS-ED-AMT2
           DISPLAY 'CSHB7300 FREE-CREDIT FILE ' RX-BUS-DATE
                   ' ACCOUNTS ' WS-C-ACCT
                   ' CUSTOMER ' WS-C-CUST
                   ' HOUSE ' WS-C-HOUSE
                   ' NO CLI ' WS-C-NOCLI
           DISPLAY 'CSHB7300 FREE CREDITS ' WS-ED-AMT
                   ' CREDIT TOTAL ' WS-ED-AMT2
           MOVE WS-T-SHORT TO WS-ED-AMT
           MOVE WS-T-TRANSIT TO WS-ED-AMT2
           DISPLAY 'CSHB7300 SHORT CREDITS ' WS-ED-AMT
                   ' IN-TRANSIT ' WS-ED-AMT2
           MOVE WS-T-SWEEP TO WS-ED-AMT
           MOVE WS-T-DEBIT TO WS-ED-AMT2
           DISPLAY 'CSHB7300 SWEEP EXCLUDED ' WS-ED-AMT
                   ' MARGIN DEBITS ' WS-ED-AMT2
           CLOSE BAL-FILE ACCT-FILE OUT-FILE CUR-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-ACCOUNT.
           INITIALIZE CSH-FREE-CREDIT-REC
           MOVE 'FC'            TO FC-REC-TYPE
           MOVE CB-ACCOUNT-NO   TO FC-ACCOUNT-NO
           MOVE RX-BUS-DATE     TO FC-BUS-DATE
           MOVE CB-CASH-BAL     TO FC-CASH-BAL
           MOVE CB-SWEEP-BAL    TO FC-SWEEP-BAL
           MOVE CB-MARGIN-DEBIT TO FC-MARGIN-DEBIT
           MOVE CB-SHORT-BAL    TO FC-SHORT-BAL
           MOVE CB-PENDING-CREDIT TO FC-PENDING-CREDIT
           MOVE CB-PENDING-DEBIT  TO FC-PENDING-DEBIT
           MOVE RX-RUN-ID       TO FC-RUN-ID
           MOVE '2'             TO FC-SORT-SEQ
           PERFORM 2100-ACCOUNT-INFO
      *> RULE CUS-BR-020 FREE CREDITS: CREDIT CASH BALANCES
           IF CB-CASH-BAL > 0
               MOVE CB-CASH-BAL TO FC-FREE-CREDIT
           END-IF
      *> RULE CSH-BR-022 SHORT-SALE PROCEEDS HELD IN THE SHORT BUCKET
           MOVE CB-SHORT-BAL TO WS-AMT
           IF WS-AMT < 0
               COMPUTE WS-AMT = 0 - WS-AMT
           END-IF
           MOVE WS-AMT TO FC-SHORT-CREDIT
           IF CB-PENDING-CREDIT > 0
               MOVE CB-PENDING-CREDIT TO FC-INTRANSIT
           END-IF
           MOVE CB-SWEEP-BAL TO FC-SWEEP-EXCL
           IF CB-SWEEP-BAL < 0
               MOVE 'CSH-BR-010' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'CB-SWEEP-BAL' TO ER-FIELD-NAME
               MOVE 'NEGATIVE SWEEP BALANCE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           ADD 1 TO WS-C-ACCT
           IF FC-CLASS = 'HOUS'
               ADD 1 TO WS-C-HOUSE
               IF CB-CASH-BAL > 0
                   ADD CB-CASH-BAL TO WS-T-HOUSE
               END-IF
               ADD CB-SWEEP-BAL TO WS-T-HOUSE
           ELSE
               ADD 1 TO WS-C-CUST
               COMPUTE FC-CREDIT-TOTAL = FC-FREE-CREDIT
                     + FC-SHORT-CREDIT + FC-INTRANSIT
               IF FC-FREE-CREDIT > 0
                   ADD 1 TO WS-C-FREE-N
               END-IF
               ADD FC-FREE-CREDIT  TO WS-T-FREE
               ADD FC-SHORT-CREDIT TO WS-T-SHORT
               ADD FC-INTRANSIT    TO WS-T-TRANSIT
               ADD FC-CREDIT-TOTAL TO WS-T-CREDIT
               ADD FC-SWEEP-EXCL   TO WS-T-SWEEP
               IF CB-MARGIN-DEBIT > 0
                   ADD CB-MARGIN-DEBIT TO WS-T-DEBIT
               END-IF
           END-IF
           ADD FC-CREDIT-TOTAL TO WS-HASH
           WRITE OUT-REC FROM CSH-FREE-CREDIT-REC
           WRITE CUR-REC FROM CSH-FREE-CREDIT-REC
           ADD 1 TO WS-WRITE-CNT.
       2100-ACCOUNT-INFO.
           MOVE 'Y' TO WS-ACCT-OK
           MOVE CB-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY MOVE 'N' TO WS-ACCT-OK
           END-READ
           IF WS-ACCT-OK NOT = 'Y'
               MOVE 'NOCL' TO FC-CLASS
               IF CB-ACCOUNT-NO(1:2) = 'ER'
                   MOVE 'HOUS' TO FC-CLASS
               ELSE
                   ADD 1 TO WS-C-NOCLI
                   MOVE 'CSH-BR-003' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE CB-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'CB-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'CASH BALANCE WITHOUT A CLI ACCOUNT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
               EXIT PARAGRAPH
           END-IF
           MOVE AC-CLIENT-ID TO FC-CLIENT-ID
           MOVE AC-ACCT-TYPE TO FC-ACCT-TYPE
           MOVE AC-STATUS    TO FC-ACCT-STATUS
           IF AC-HOUSE
               MOVE 'HOUS' TO FC-CLASS
           ELSE
               MOVE 'CUST' TO FC-CLASS
           END-IF.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'FREECRED'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO OUT-REC
           MOVE WC-FILHDR-REC TO OUT-REC(1:160)
           MOVE '1' TO OUT-REC(200:1)
           WRITE OUT-REC
           WRITE CUR-REC FROM OUT-REC.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'FREECRED'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-ACCT     TO FH-CTL-COUNT
           MOVE WS-HASH       TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO OUT-REC
           MOVE WC-FILHDR-REC TO OUT-REC(1:160)
           MOVE '3' TO OUT-REC(200:1)
           WRITE OUT-REC
           WRITE CUR-REC FROM OUT-REC.
       COPY WCPSTD.
