      *================================================================*
      * ADVB1100 - DAILY COMMISSION PRODUCTION CREDIT LOAD             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVPRDL STEP AD010, AFTER JTRDAVGP / JTRDCXLP.             *
      * ONE PRODUCTION ROW PER TRADE SPLIT LEG (ADV.PROD KSDS), KEYED   *
      * ADVISOR + COMP PERIOD + TRADE + LEG, SO A RERUN ADDS NOTHING.   *
      * A CANCEL RECORD (REVERSAL C) LOADS NEGATIVE 'CLAW' LEGS FOR THE *
      * SAME ADVISORS AND PERCENTAGES IN THE CURRENT COMP PERIOD; A    *
      * CROSS-PERIOD CANCEL CARRIES THE ORIGINAL LEG'S RATE (ADV-EX-7). *
      * ERROR/HOUSE ACCOUNTS (NO SPLIT LEGS) EARN NO CREDIT.            *
      * RULES : ADV-BR-010, ADV-BR-040, ADV-BR-044                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB1100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-SIGN                      PIC S9(1) COMP-3.
       01  WS-PERIOD                    PIC 9(6).
       01  WS-SRC                       PIC X(4).
       01  WS-E-AMT                     PIC -ZZZ,ZZ9.99.
       COPY ADVCPROD.
       COPY ADVCPROD REPLACING ==ADV-PROD-REC== BY ==ORIG-PROD-REC==
                               LEADING ==PD-== BY ==OP-==.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB1100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE
           OPEN I-O PROD-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-PR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST/ADVPROD' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL END-OF-INPUT
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF NOT END-OF-INPUT
                   ADD 1 TO WS-READ-CNT
                   IF TR-ADV-SPLIT-CNT > 0 AND TR-NET-AMOUNT NOT = 0
                      AND TR-CURR-STATUS NOT = 'FL'
                      AND TR-TRADE-DATE <= RX-BUS-DATE
                       PERFORM 2000-LOAD-TRADE
                   END-IF
               END-IF
           END-PERFORM
           CLOSE TRDMAST-FILE PROD-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE ADV-BR-010 CREDIT = TRD SPLIT CREDIT ON THE TRADE DATE
      *> RULE ADV-BR-040 CANCEL -> NEGATIVE LEG, SAME ADVISORS AND PCT
       2000-LOAD-TRADE.
           IF TR-REVERSAL-IND = 'C'
               MOVE -1 TO WS-SIGN
               MOVE 'CLAW' TO WS-SRC
               MOVE RX-COMP-PERIOD TO WS-PERIOD
           ELSE
               MOVE 1 TO WS-SIGN
               MOVE 'COMM' TO WS-SRC
               MOVE TR-TRADE-DATE(1:6) TO WS-PERIOD
           END-IF
           IF WS-PERIOD = 0
               MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > TR-ADV-SPLIT-CNT OR WS-I > 4
               INITIALIZE ADV-PROD-REC
               MOVE TR-ADV-ID(WS-I) TO PD-ADVISOR-ID
               MOVE WS-PERIOD       TO PD-PERIOD
               MOVE TR-TRADE-ID     TO PD-TRADE-ID
               MOVE WS-I            TO PD-LEG-NO
               MOVE PD-KEY TO PRF-KEY
               READ PROD-FILE
                   INVALID KEY PERFORM 2100-WRITE-LEG
               END-READ
           END-PERFORM.
       2100-WRITE-LEG.
           MOVE RX-BUS-DATE TO PD-BUS-DATE
           MOVE WS-SRC TO PD-SOURCE
           MOVE TR-ADV-ROLE(WS-I) TO PD-ROLE
           MOVE TR-ADV-SPLIT-PCT(WS-I) TO PD-SPLIT-PCT
           COMPUTE PD-CREDIT = WS-SIGN * TR-ADV-CREDIT-AMT(WS-I)
           COMPUTE PD-TRADE-COMMISSION = WS-SIGN * TR-COMMISSION
      *> FEE-BR-002 DISCOUNT (FEEB1300) KEPT FOR THE ADV-BR-016 CUT
           COMPUTE PD-DISCOUNT-AMT = WS-SIGN * TR-FEE-DISCOUNT-AMT
           IF TR-REVERSAL-IND = 'C'
               MOVE TR-ORIG-TRADE-ID TO PD-ORIG-TRADE-ID
               MOVE TR-TRADE-DATE(1:6) TO PD-ORIG-PERIOD
               IF PD-ORIG-PERIOD < PD-PERIOD
                   PERFORM 2200-ORIG-RATE
               END-IF
           END-IF
           MOVE 'L' TO PD-STATUS
           MOVE RX-RUN-ID TO PD-RUN-ID
           MOVE ADV-PROD-REC TO PRF-REC
           WRITE PRF-REC
           ADD 1 TO WS-WRITE-CNT
           ADD PD-CREDIT TO WS-CTL-AMOUNT
           MOVE PD-CREDIT TO WS-E-AMT
           DISPLAY 'ADVB1100 ' PD-ADVISOR-ID ' ' PD-PERIOD ' '
                   PD-TRADE-ID ' ' PD-SOURCE ' CREDIT ' WS-E-AMT.
      *> RULE ADV-BR-040 CROSS-PERIOD CANCEL: THE ORIGINAL LEG WAS
      *> ALREADY ACCRUED/PAID - KEEP ITS RATE SO ADVB3000 CLAWS BACK AT
      *> THE RATE ORIGINALLY PAID (ADV-EX-7), NOT TODAY'S GRID RATE
       2200-ORIG-RATE.
           MOVE PD-ADVISOR-ID    TO OP-ADVISOR-ID
           MOVE PD-ORIG-PERIOD   TO OP-PERIOD
           MOVE TR-ORIG-TRADE-ID TO OP-TRADE-ID
           MOVE WS-I             TO OP-LEG-NO
           MOVE OP-KEY TO PRF-KEY
           READ PROD-FILE INTO ORIG-PROD-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF OP-ACCRUED OR OP-PAID
               MOVE OP-RATE-APPLIED TO PD-ORIG-RATE
           END-IF.
       COPY WCPSTD.
