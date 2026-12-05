      *================================================================*
      * ADVB5300 - SUNSET (RETIRING ADVISOR) PAYOUT SPLIT              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVPAYC STEP AP020, AFTER ADVR7200. FOR EVERY ACTIVE      *
      * SUNSET AGREEMENT WHOSE SUCCESSOR HAS A CALCULATED PAYOUT FOR   *
      * THE COMP MONTH: SUM THE SUCCESSOR'S PAID LEGS ON TRADES IN THE *
      * TRANSITIONED ACCOUNTS (TRDMAST ACCOUNT), TAKE 50% / 30% / 15%  *
      * BY AGREEMENT YEAR, MOVE IT FROM THE SUCCESSOR'S NET TO THE     *
      * RETIRING ADVISOR'S NET (PO-SUNSET-ADJ; A PAYOUT RECORD IS      *
      * CREATED FOR A RETIRING ADVISOR WITH NO PRODUCTION).            *
      * A SUCCESSOR NET BELOW THE SHARE GOES TO ZERO AND THE REST IS A *
      * RECEIVABLE (ADV-BR-041).                                       *
      * RERUN-SAFE: SS-LAST-PERIOD = COMP MONTH IS NOT SPLIT AGAIN.    *
      * ADV-EX-9: YEAR 1, SUCCESSOR PAYOUT 12,000.00 ON THE ACCOUNTS   *
      * -> RETIRING 6,000.00, SUCCESSOR 6,000.00.                      *
      * RULES : ADV-BR-052, ADV-BR-041                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB5300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SUNS-FILE    ASSIGN TO ADVSUNS
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SSF-KEY FILE STATUS IS WS-FS-SS.
           SELECT PAYO-FILE    ASSIGN TO PAYOUT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS POF-KEY FILE STATUS IS WS-FS-PO.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  SUNS-FILE.
       01  SSF-REC.
           05  SSF-KEY                  PIC X(10).
           05  FILLER                   PIC X(290).
       FD  PAYO-FILE.
       01  POF-REC.
           05  POF-KEY                  PIC X(14).
           05  FILLER                   PIC X(186).
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-SS                     PIC X(2).
       01  WS-FS-PO                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-PERIOD                    PIC 9(6).
       01  WS-PERIOD-X REDEFINES WS-PERIOD.
           05  WS-PER-YYYY              PIC 9(4).
           05  WS-PER-MM                PIC 9(2).
       01  WS-SS-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PR-EOF                    PIC X(1).
       01  WS-MONTHS                    PIC S9(5) COMP.
       01  WS-YEAR                      PIC S9(3) COMP.
       01  WS-PCT                       PIC S9(1)V9(4) COMP-3.
       01  WS-BASE                      PIC S9(9)V99 COMP-3.
       01  WS-SHARE                     PIC S9(9)V99 COMP-3.
       01  WS-PAY-DATE                  PIC 9(8).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-HIT                       PIC X(1).
       01  WS-E-AMT                     PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-AMT2                    PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-PCT                     PIC Z9.
       COPY ADVCSUNS.
       COPY ADVCPAYO.
       COPY ADVCPROD.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB5300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           IF WS-PER-MM = 1
               MOVE 12 TO WS-PER-MM
               SUBTRACT 1 FROM WS-PER-YYYY
           ELSE
               SUBTRACT 1 FROM WS-PER-MM
           END-IF
           OPEN I-O SUNS-FILE PAYO-FILE
           OPEN INPUT PROD-FILE TRDMAST-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-SS NOT = '00' OR WS-FS-PO NOT = '00' OR
              WS-FS-PR NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVSUNS/PAYOUT/ADVPROD/TRDMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL WS-SS-EOF = 'Y'
               READ SUNS-FILE INTO ADV-SUNSET-REC
                   AT END MOVE 'Y' TO WS-SS-EOF
               END-READ
               IF WS-SS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF SS-ACTIVE AND SS-LAST-PERIOD < WS-PERIOD
                       PERFORM 1000-ONE-AGREEMENT
                   END-IF
               END-IF
           END-PERFORM
           MOVE WS-CTL-AMOUNT TO WS-DISP-AMT
           DISPLAY 'ADVB5300 PERIOD ' WS-PERIOD ' SUNSET SHARES PAID '
                   WS-DISP-AMT
           CLOSE SUNS-FILE PAYO-FILE PROD-FILE TRDMAST-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ONE-AGREEMENT.
           MOVE SS-SUCCESSOR-ADV TO PO-ADVISOR-ID
           MOVE WS-PERIOD        TO PO-PERIOD
           MOVE PO-KEY TO POF-KEY
           READ PAYO-FILE INTO ADV-PAYOUT-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
      *> RULE ADV-BR-052 AGREEMENT YEAR -> 50% / 30% / 15% / NOTHING
           COMPUTE WS-MONTHS = (WS-PER-YYYY * 12 + WS-PER-MM)
               - (FUNCTION NUMVAL(SS-START-DATE(1:4)) * 12
                  + FUNCTION NUMVAL(SS-START-DATE(5:2)))
           IF WS-MONTHS < 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-YEAR = WS-MONTHS / 12 + 1
           EVALUATE WS-YEAR
               WHEN 1     MOVE 0.50 TO WS-PCT
               WHEN 2     MOVE 0.30 TO WS-PCT
               WHEN 3     MOVE 0.15 TO WS-PCT
               WHEN OTHER MOVE 0    TO WS-PCT
           END-EVALUATE
           PERFORM 1100-ACCOUNT-PAYOUT
           COMPUTE WS-SHARE ROUNDED = WS-BASE * WS-PCT
           MOVE PO-PAY-DATE TO WS-PAY-DATE
           IF WS-SHARE NOT = 0
      *> SUCCESSOR GIVES THE SHARE UP (ADV-BR-041 IF NET GOES BELOW 0)
               SUBTRACT WS-SHARE FROM PO-SUNSET-ADJ PO-NET
               IF PO-NET < 0
                   COMPUTE PO-RECEIVABLE = PO-RECEIVABLE - PO-NET
                   MOVE 0 TO PO-NET
               END-IF
               REWRITE POF-REC FROM ADV-PAYOUT-REC
               PERFORM 1200-CREDIT-RETIRING
           END-IF
           MOVE WS-PERIOD TO SS-LAST-PERIOD
           ADD WS-SHARE TO SS-PAID-TOTAL WS-CTL-AMOUNT
           MOVE RX-RUN-ID TO SS-RUN-ID
           REWRITE SSF-REC FROM ADV-SUNSET-REC
           ADD 1 TO WS-WRITE-CNT
           MOVE WS-BASE TO WS-E-AMT
           MOVE WS-SHARE TO WS-E-AMT2
           COMPUTE WS-E-PCT = WS-PCT * 100
           DISPLAY 'ADVB5300 ' SS-AGREEMENT-ID ' YEAR ' WS-YEAR
                   ' SUCCESSOR ' SS-SUCCESSOR-ADV ' ACCOUNTS PAYOUT '
                   WS-E-AMT ' ' WS-E-PCT '% -> RETIRING '
                   SS-RETIRING-ADV ' ' WS-E-AMT2.
      *> SUCCESSOR'S PAID LEGS OF THE MONTH ON THE TRANSITIONED ACCOUNTS
       1100-ACCOUNT-PAYOUT.
           MOVE 0 TO WS-BASE
           MOVE 'N' TO WS-PR-EOF
           MOVE LOW-VALUES TO PRF-KEY
           MOVE SS-SUCCESSOR-ADV TO PRF-KEY(1:8)
           MOVE WS-PERIOD TO PRF-KEY(9:6)
           START PROD-FILE KEY IS NOT LESS THAN PRF-KEY
               INVALID KEY MOVE 'Y' TO WS-PR-EOF
           END-START
           PERFORM UNTIL WS-PR-EOF = 'Y'
               READ PROD-FILE NEXT RECORD INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-PR-EOF
               END-READ
               IF WS-PR-EOF NOT = 'Y'
                   IF PD-ADVISOR-ID NOT = SS-SUCCESSOR-ADV OR
                      PD-PERIOD NOT = WS-PERIOD
                       MOVE 'Y' TO WS-PR-EOF
                   ELSE
                       IF PD-PAID
                           PERFORM 1110-LEG-ACCOUNT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       1110-LEG-ACCOUNT.
           MOVE PD-TRADE-ID TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY EXIT PARAGRAPH
           END-READ
           MOVE 'N' TO WS-HIT
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > SS-ACCT-CNT OR WS-I > 20
               IF SS-ACCOUNT(WS-I) = TR-ACCOUNT-NO
                   MOVE 'Y' TO WS-HIT
               END-IF
           END-PERFORM
           IF WS-HIT = 'Y'
               ADD PD-PAYOUT TO WS-BASE
           END-IF.
       1200-CREDIT-RETIRING.
           MOVE SS-RETIRING-ADV TO PO-ADVISOR-ID
           MOVE WS-PERIOD       TO PO-PERIOD
           MOVE PO-KEY TO POF-KEY
           READ PAYO-FILE INTO ADV-PAYOUT-REC
               INVALID KEY
                   INITIALIZE ADV-PAYOUT-REC
                   MOVE SS-RETIRING-ADV TO PO-ADVISOR-ID
                   MOVE WS-PERIOD       TO PO-PERIOD
                   MOVE WS-PAY-DATE     TO PO-PAY-DATE
                   MOVE 'C'             TO PO-STATUS
                   MOVE RX-RUN-ID       TO PO-RUN-ID
                   ADD WS-SHARE TO PO-SUNSET-ADJ PO-NET
                   WRITE POF-REC FROM ADV-PAYOUT-REC
                   EXIT PARAGRAPH
           END-READ
           ADD WS-SHARE TO PO-SUNSET-ADJ PO-NET
           REWRITE POF-REC FROM ADV-PAYOUT-REC.
       COPY WCPSTD.
