      *================================================================*
      * ADVB3000 - ADVISOR PAYOUT CALCULATION / MONTH-END ACCRUAL      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVACCR (MONTH-END, PARM=ACCR) STEP AD010.                 *
      * FOR EVERY LOADED PRODUCTION LEG OF THE COMP PERIOD:             *
      *   RATE = GRID RATE FOR THE ADVISOR'S T12 AT MONTH START         *
      *          (SMALL-TICKET FLAT RATE IF TRADE COMMISSION < LIMIT);  *
      *   PAYOUT = ROUND-HALF-UP(CREDIT X RATE, 2) PER LEG;             *
      *   SAME-PERIOD CLAWBACK LEGS NET AT THE SAME RATE.               *
      * LEGS -> STATUS A; TRADE PAYOUT LEGS + ADV PA STAMP; ONE ADVACCR *
      * POSTING REQUEST PER TRADE (DR 5000-00 / CR 2400-00) TO GLX.     *
      * RULES : ADV-BR-016, ADV-BR-017, ADV-BR-020, ADV-BR-021,         *
      *         ADV-BR-023, ADV-BR-040, GLX-BR-020                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB3000.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT GRID-FILE    ASSIGN TO ADVGRID
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS GRF-KEY FILE STATUS IS WS-FS-GR.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  ADVM-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  GRID-FILE.
       01  GRF-REC.
           05  GRF-KEY                  PIC X(10).
           05  FILLER                   PIC X(150).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-GR                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-PERIOD                    PIC 9(6).
       01  WS-RATE                      PIC S9(1)V9(4) COMP-3.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-T                         PIC S9(4) COMP.
       01  WS-ABS-COMM                  PIC S9(9)V99 COMP-3.
       01  WS-ABS-DISC                  PIC S9(9)V99 COMP-3.
       01  WS-E-AMT                     PIC -ZZZ,ZZ9.99.
       01  WS-E-RATE                    PIC 9.9999.
       01  WS-TRADES.
           05  WS-TR-CNT                PIC S9(4) COMP VALUE 0.
           05  WS-TR OCCURS 2000 TIMES.
               10  WS-TR-ID             PIC X(20).
               10  WS-TR-BRANCH         PIC X(6).
               10  WS-TR-TOTAL          PIC S9(11)V99 COMP-3.
               10  WS-TR-LEG-CNT        PIC S9(4) COMP.
               10  WS-TR-LEG OCCURS 4 TIMES.
                   15  WS-LG-ADV        PIC X(8).
                   15  WS-LG-RATE       PIC S9(1)V9(4) COMP-3.
                   15  WS-LG-AMT        PIC S9(9)V99 COMP-3.
                   15  WS-LG-CLAW       PIC X(1).
       COPY ADVCPROD.
       COPY ADVCADVM.
       COPY ADVCGRID.
       COPY GLXCPOST.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB3000' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           MOVE RX-COMP-PERIOD TO WS-PERIOD
           IF WS-PERIOD = 0
               MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           END-IF
           OPEN I-O PROD-FILE TRDMAST-FILE
           OPEN INPUT ADVM-FILE GRID-FILE
           OPEN OUTPUT GLPOST-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-AM NOT = '00' OR
              WS-FS-GR NOT = '00' OR WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD/ADVMAST/ADVGRID/TRDMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 9520-POST-HEADER
           PERFORM 1000-RATE-LEGS
           PERFORM VARYING WS-T FROM 1 BY 1 UNTIL WS-T > WS-TR-CNT
               PERFORM 3000-TRADE-AND-POST
           END-PERFORM
           PERFORM 9530-POST-TRAILER
           CLOSE PROD-FILE TRDMAST-FILE ADVM-FILE GRID-FILE
                 GLPOST-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-RATE-LEGS.
           MOVE LOW-VALUES TO PRF-KEY
           START PROD-FILE KEY IS NOT LESS THAN PRF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL END-OF-INPUT
               READ PROD-FILE NEXT RECORD INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF NOT END-OF-INPUT
                   ADD 1 TO WS-READ-CNT
                   IF PD-PERIOD = WS-PERIOD AND PD-LOADED
                       PERFORM 1100-RATE-ONE
                   END-IF
               END-IF
           END-PERFORM.
       1100-RATE-ONE.
           MOVE PD-ADVISOR-ID TO AMF-KEY
           READ ADVM-FILE INTO ADV-ADVISOR-REC
               INVALID KEY
                   MOVE 'ADV-BR-001' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE PD-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'ADVISOR NOT ON ADVMAST - LEG NOT PAID'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
      *> RULE ADV-BR-040 CROSS-PERIOD CLAWBACK AT THE RATE ORIGINALLY
      *> PAID (CARRIED BY ADVB1100 FROM THE ORIGINAL LEG - ADV-EX-7)
           IF PD-SRC-CLAWBACK AND PD-ORIG-PERIOD < PD-PERIOD AND
              PD-ORIG-RATE > 0
               MOVE PD-ORIG-RATE TO WS-RATE
               DISPLAY 'ADVB3000 ' PD-TRADE-ID ' CROSS-PERIOD CLAWBACK'
                       ' AT ORIGINAL RATE FROM ' PD-ORIG-PERIOD
           ELSE
               PERFORM 1200-GRID-RATE
           END-IF
           COMPUTE PD-PAYOUT ROUNDED = PD-CREDIT * WS-RATE
           MOVE WS-RATE TO PD-RATE-APPLIED
           IF PD-SRC-CLAWBACK
               MOVE WS-RATE TO PD-ORIG-RATE
           END-IF
           MOVE 'A' TO PD-STATUS
           MOVE RX-RUN-ID TO PD-RUN-ID
           MOVE ADV-PROD-REC TO PRF-REC
           REWRITE PRF-REC
           ADD 1 TO WS-WRITE-CNT
           ADD PD-PAYOUT TO WS-CTL-AMOUNT
           MOVE PD-PAYOUT TO WS-E-AMT
           MOVE WS-RATE TO WS-E-RATE
           DISPLAY 'ADVB3000 ' PD-ADVISOR-ID ' ' PD-TRADE-ID ' '
                   PD-SOURCE ' RATE ' WS-E-RATE ' PAYOUT ' WS-E-AMT
           PERFORM 1300-REMEMBER.
      *> RULE ADV-BR-020/021 GRID RATE FOR T12 AT THE START OF THE MONTH
      *> RULE ADV-BR-017 SMALL TICKET (< LIMIT) PAYS THE FLAT RATE
       1200-GRID-RATE.
           MOVE AM-GRID-ID TO GRF-KEY
           READ GRID-FILE INTO ADV-GRID-REC
               INVALID KEY
                   MOVE 0 TO WS-RATE
                   EXIT PARAGRAPH
           END-READ
           MOVE GR-TIER-RATE(1) TO WS-RATE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > GR-TIER-CNT
               IF AM-T12-PROD >= GR-TIER-FLOOR(WS-I)
                   MOVE GR-TIER-RATE(WS-I) TO WS-RATE
               END-IF
           END-PERFORM
           MOVE PD-TRADE-COMMISSION TO WS-ABS-COMM
           IF WS-ABS-COMM < 0
               COMPUTE WS-ABS-COMM = 0 - WS-ABS-COMM
           END-IF
           IF GR-SMALL-TICKET-LIMIT > 0 AND
              WS-ABS-COMM < GR-SMALL-TICKET-LIMIT
               MOVE GR-SMALL-TICKET-RATE TO WS-RATE
           END-IF
      *> RULE ADV-BR-016 DISCOUNT > 30% OF THE SCHEDULE COMMISSION
      *> (CHARGED + DISCOUNT) CUTS THE RATE ON THAT TRADE BY 5 POINTS
           MOVE PD-DISCOUNT-AMT TO WS-ABS-DISC
           IF WS-ABS-DISC < 0
               COMPUTE WS-ABS-DISC = 0 - WS-ABS-DISC
           END-IF
           IF WS-ABS-DISC > 0 AND
              WS-ABS-DISC * 100 > (WS-ABS-COMM + WS-ABS-DISC) * 30
               IF WS-RATE > 0.05
                   SUBTRACT 0.05 FROM WS-RATE
               ELSE
                   MOVE 0 TO WS-RATE
               END-IF
               DISPLAY 'ADVB3000 ' PD-TRADE-ID ' ADV-BR-016 DEEP '
                       'DISCOUNT HAIRCUT -0.0500'
           END-IF.
       1300-REMEMBER.
           PERFORM VARYING WS-T FROM 1 BY 1 UNTIL WS-T > WS-TR-CNT
               IF WS-TR-ID(WS-T) = PD-TRADE-ID
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF WS-T > WS-TR-CNT
               IF WS-TR-CNT >= 2000
                   EXIT PARAGRAPH
               END-IF
               ADD 1 TO WS-TR-CNT
               MOVE WS-TR-CNT TO WS-T
               MOVE PD-TRADE-ID TO WS-TR-ID(WS-T)
               MOVE AM-BRANCH TO WS-TR-BRANCH(WS-T)
               MOVE 0 TO WS-TR-TOTAL(WS-T) WS-TR-LEG-CNT(WS-T)
           END-IF
           ADD PD-PAYOUT TO WS-TR-TOTAL(WS-T)
           IF WS-TR-LEG-CNT(WS-T) < 4
               ADD 1 TO WS-TR-LEG-CNT(WS-T)
               MOVE WS-TR-LEG-CNT(WS-T) TO WS-J
               MOVE PD-ADVISOR-ID TO WS-LG-ADV(WS-T, WS-J)
               MOVE WS-RATE TO WS-LG-RATE(WS-T, WS-J)
               MOVE PD-PAYOUT TO WS-LG-AMT(WS-T, WS-J)
               IF PD-SRC-CLAWBACK
                   MOVE 'Y' TO WS-LG-CLAW(WS-T, WS-J)
               ELSE
                   MOVE 'N' TO WS-LG-CLAW(WS-T, WS-J)
               END-IF
           END-IF.
      *> RULE GLX-BR-020 MONTH-END ACCRUAL: DR 5000-00 / CR 2400-00
       3000-TRADE-AND-POST.
           MOVE WS-TR-ID(WS-T) TO TMF-KEY
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY EXIT PARAGRAPH
           END-READ
           MOVE WS-TR-LEG-CNT(WS-T) TO TR-PAYOUT-CNT
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 4
               INITIALIZE TR-PAYOUT(WS-J)
           END-PERFORM
           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > WS-TR-LEG-CNT(WS-T)
               MOVE WS-LG-ADV(WS-T, WS-J)  TO TR-PAY-ADV-ID(WS-J)
               MOVE WS-LG-RATE(WS-T, WS-J) TO TR-PAY-GRID-RATE(WS-J)
               MOVE WS-LG-AMT(WS-T, WS-J)  TO TR-PAY-AMT(WS-J)
               MOVE WS-PERIOD              TO TR-PAY-PERIOD(WS-J)
               MOVE WS-LG-CLAW(WS-T, WS-J) TO TR-PAY-CLAWBACK-IND(WS-J)
           END-PERFORM
           MOVE 'ADV' TO SP-STAGE
           MOVE 'PA'  TO SP-NEW-STATUS
           MOVE WS-TR-LEG-CNT(WS-T) TO WS-CTL-COUNT
           PERFORM 9100-STAMP-RECORD
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           IF WS-TR-TOTAL(WS-T) NOT = 0
               PERFORM 9500-INIT-POST
               MOVE 'ADVACCR' TO GP-EVENT
               MOVE 'AD' TO GP-PRODUCT
               MOVE WS-TR-BRANCH(WS-T) TO GP-COST-CTR
               INITIALIZE GP-AMOUNTS
               MOVE WS-TR-TOTAL(WS-T) TO GP-AMT-NET
               PERFORM 9510-WRITE-POST
           END-IF.
       COPY WCPOSTP.
       COPY WCPSTD.
