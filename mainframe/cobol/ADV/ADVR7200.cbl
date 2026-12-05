      *================================================================*
      * ADVR7200 - MONTHLY ADVISOR PAYOUT CALCULATION AND STATEMENT    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVPAYC STEP AP010, RUNS EVERY BUSINESS DAY AND ACTS ONLY *
      * ON BD+3 OF THE MONTH (PARM 'FORCE' = OFF-CYCLE RERUN). PAYS THE*
      * PRIOR COMP MONTH FROM THE LEGS JADVACCR ACCRUED (STATUS A):    *
      *   LEG PAYOUT (+ SAME-PERIOD CLAWBACK LEGS) AT THE START RATE,  *
      *   + TIER-CROSSING UPLIFT (ADVU3200, ADV-BR-022),               *
      *   + GUARANTEE TOP-UP TO THE GUARANTEE RATE (ADV-BR-053),       *
      *   - DEFERRAL 10% ABOVE 20,000 (ADV-BR-050),                    *
      *   NEGATIVE NET -> ZERO + ADVISOR RECEIVABLE (ADV-BR-041).      *
      * PAY DATE = THE 15TH OR NEXT NYSE BUSINESS DAY (ADV-BR-060).    *
      * OUTPUT: PAYOUT KSDS (ADVCPAYO), PAYRPT STATEMENT WITH FOOTING  *
      * CHECK (ADV-BR-061), LEGS -> STATUS P. RERUN-SAFE: AN ADVISOR   *
      * WITH A PAYOUT RECORD FOR THE PERIOD IS NOT PAID AGAIN.         *
      * NOT HERE: FEE-BASED CREDIT (ADVB1200), BONUSES (ADVB3500), GL  *
      * DEFERRAL RECLASS (ADVB7300), PAYROLL FILE (ADVB7100).          *
      * RULES : ADV-BR-021, ADV-BR-022, ADV-BR-041, ADV-BR-050,        *
      *         ADV-BR-053, ADV-BR-060, ADV-BR-061                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVR7200.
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
           SELECT PAYO-FILE    ASSIGN TO PAYOUT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS POF-KEY FILE STATUS IS WS-FS-PO.
           SELECT PAYRPT-FILE  ASSIGN TO PAYRPT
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
       FD  PAYO-FILE.
       01  POF-REC.
           05  POF-KEY                  PIC X(14).
           05  FILLER                   PIC X(186).
       FD  PAYRPT-FILE RECORDING MODE F.
       01  PAYRPT-REC                   PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-GR                     PIC X(2).
       01  WS-FS-PO                     PIC X(2).
       01  WS-PERIOD                    PIC 9(6).
       01  WS-PERIOD-X REDEFINES WS-PERIOD.
           05  WS-PER-YYYY              PIC 9(4).
           05  WS-PER-MM                PIC 9(2).
       01  WS-BD-OF-MONTH               PIC S9(5) COMP-3.
       01  WS-INT                       PIC S9(9) COMP.
       01  WS-DATE                      PIC 9(8).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-A                         PIC S9(4) COMP.
       01  WS-PROD-EOF                  PIC X(1).
       01  WS-RATE                      PIC S9(1)V9(4) COMP-3.
       01  WS-RAW                       PIC S9(11)V9(6) COMP-3.
       01  WS-CHECK                     PIC S9(9)V99   COMP-3.
       01  WS-PAID-CNT                  PIC S9(4) COMP VALUE 0.
       01  WS-TOT-NET                   PIC S9(11)V99  COMP-3 VALUE 0.
      *> ADVISORS SEEN IN THE COMP MONTH (PASS 1)
       01  WS-ADVS.
           05  WS-ADV-CNT               PIC S9(4) COMP VALUE 0.
           05  WS-ADV OCCURS 500 TIMES.
               10  WA-ID                PIC X(8).
               10  WA-LEGS              PIC S9(5) COMP-3.
               10  WA-UNACCR            PIC S9(5) COMP-3.
               10  WA-PAIDLEG           PIC S9(5) COMP-3.
               10  WA-PROD-COMM         PIC S9(11)V99 COMP-3.
               10  WA-PROD-CLAW         PIC S9(11)V99 COMP-3.
               10  WA-PAY-COMM          PIC S9(9)V99  COMP-3.
               10  WA-PAY-CLAW          PIC S9(9)V99  COMP-3.
               10  WA-PAY-FLAG          PIC X(1).
                   88  WA-PAY               VALUE 'Y'.
       01  WS-E-AMT                     PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-AMT2                    PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-T12                     PIC -ZZZ,ZZZ,ZZ9.99.
       01  WS-E-RATE                    PIC 9.9999.
       01  WS-E-RATE2                   PIC 9.9999.
       01  WS-LINE                      PIC X(133).
       COPY ADVCPROD.
       COPY ADVCADVM.
       COPY ADVCGRID.
       COPY ADVCPAYO.
       COPY ADVCTLNK.
       COPY WCCALLNK.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVR7200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN OUTPUT PAYRPT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           PERFORM 0100-CYCLE-CHECK
           IF WS-BD-OF-MONTH NOT = 3 AND RX-PARM(1:5) NOT = 'FORCE'
               MOVE WS-BD-OF-MONTH TO WS-DISP-CNT
               DISPLAY 'ADVR7200 BUSINESS DAY' WS-DISP-CNT
                       ' OF THE MONTH - PAYOUT RUNS ON BD+3, '
                       'NOTHING TO DO'
           ELSE
               PERFORM 0200-OPEN-MASTERS
               PERFORM 1000-COLLECT
               PERFORM VARYING WS-A FROM 1 BY 1 UNTIL WS-A > WS-ADV-CNT
                   PERFORM 2000-PAY-ADVISOR
               END-PERFORM
               PERFORM 3000-MARK-PAID
               MOVE WS-PAID-CNT TO WS-DISP-CNT
               MOVE WS-TOT-NET TO WS-DISP-AMT
               DISPLAY 'ADVR7200 PERIOD ' WS-PERIOD ' ADVISORS PAID'
                       WS-DISP-CNT ' NET ' WS-DISP-AMT
               CLOSE PROD-FILE ADVM-FILE GRID-FILE PAYO-FILE
           END-IF
           CLOSE PAYRPT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE ADV-BR-060 PAYOUT RUN = BD+3 AFTER MONTH END; THE COMP
      *> MONTH PAID IS THE CALENDAR MONTH BEFORE THE BUSINESS DATE
       0100-CYCLE-CHECK.
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           IF WS-PER-MM = 1
               MOVE 12 TO WS-PER-MM
               SUBTRACT 1 FROM WS-PER-YYYY
           ELSE
               SUBTRACT 1 FROM WS-PER-MM
           END-IF
           COMPUTE WS-DATE = FUNCTION NUMVAL(RX-BUS-DATE(1:6))
                           * 100 + 1
           COMPUTE WS-INT = FUNCTION INTEGER-OF-DATE(WS-DATE) - 1
           INITIALIZE WC-CAL-PARMS
           MOVE 'CNT '      TO CL-FUNCTION
           MOVE 'NYSE'      TO CL-CALENDAR-ID
           COMPUTE CL-DATE-IN = FUNCTION DATE-OF-INTEGER(WS-INT)
           MOVE RX-BUS-DATE TO CL-DATE-IN-2
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF NOT CL-OK
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE 'CALENDAR COUNT FAILED (REFU0010)'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE CL-COUNT-OUT TO WS-BD-OF-MONTH.
       0200-OPEN-MASTERS.
           OPEN I-O PROD-FILE PAYO-FILE
           OPEN INPUT ADVM-FILE GRID-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-AM NOT = '00' OR
              WS-FS-GR NOT = '00' OR WS-FS-PO NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD/ADVMAST/ADVGRID/PAYOUT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE SPACES TO WS-LINE
           STRING '1WEALTHCORE ADVISOR PAYOUT STATEMENTS - COMP PERIOD '
                  WS-PERIOD '  RUN ' RX-RUN-ID
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE PAYRPT-REC FROM WS-LINE.
      *> PASS 1: ACCUMULATE THE COMP MONTH'S LEGS BY ADVISOR
       1000-COLLECT.
           MOVE 'N' TO WS-PROD-EOF
           MOVE LOW-VALUES TO PRF-KEY
           START PROD-FILE KEY IS NOT LESS THAN PRF-KEY
               INVALID KEY MOVE 'Y' TO WS-PROD-EOF
           END-START
           PERFORM UNTIL WS-PROD-EOF = 'Y'
               READ PROD-FILE NEXT RECORD INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-PROD-EOF
               END-READ
               IF WS-PROD-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF PD-PERIOD = WS-PERIOD
                       PERFORM 1100-ADD-LEG
                   END-IF
               END-IF
           END-PERFORM.
       1100-ADD-LEG.
           IF WS-ADV-CNT = 0 OR WA-ID(WS-ADV-CNT) NOT = PD-ADVISOR-ID
               IF WS-ADV-CNT >= 500
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'MORE THAN 500 ADVISORS IN THE COMP MONTH'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               ADD 1 TO WS-ADV-CNT
               INITIALIZE WS-ADV(WS-ADV-CNT)
               MOVE PD-ADVISOR-ID TO WA-ID(WS-ADV-CNT)
           END-IF
           MOVE WS-ADV-CNT TO WS-A
           ADD 1 TO WA-LEGS(WS-A)
           EVALUATE TRUE
               WHEN PD-LOADED
                   ADD 1 TO WA-UNACCR(WS-A)
               WHEN PD-PAID
                   ADD 1 TO WA-PAIDLEG(WS-A)
               WHEN PD-SRC-CLAWBACK
                   ADD PD-CREDIT TO WA-PROD-CLAW(WS-A)
                   ADD PD-PAYOUT TO WA-PAY-CLAW(WS-A)
               WHEN OTHER
                   ADD PD-CREDIT TO WA-PROD-COMM(WS-A)
                   ADD PD-PAYOUT TO WA-PAY-COMM(WS-A)
           END-EVALUATE.
       2000-PAY-ADVISOR.
           MOVE 'N' TO WA-PAY-FLAG(WS-A)
           MOVE WA-ID(WS-A) TO PO-ADVISOR-ID
           MOVE WS-PERIOD   TO PO-PERIOD
           MOVE PO-KEY TO POF-KEY
           READ PAYO-FILE
               INVALID KEY CONTINUE
               NOT INVALID KEY
                   DISPLAY 'ADVR7200 ' WA-ID(WS-A) ' PERIOD ' WS-PERIOD
                           ' ALREADY CALCULATED - NOT PAID AGAIN'
                   EXIT PARAGRAPH
           END-READ
           IF WA-UNACCR(WS-A) > 0
               MOVE 'ADV-BR-060' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE WA-ID(WS-A) TO ER-RECORD-KEY
               MOVE 'PD-STATUS' TO ER-FIELD-NAME
               MOVE 'L' TO ER-FIELD-VALUE
               MOVE 'LEGS NOT ACCRUED - RUN JADVACCR, ADVISOR HELD'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           IF WA-PAIDLEG(WS-A) = WA-LEGS(WS-A)
               EXIT PARAGRAPH
           END-IF
           MOVE WA-ID(WS-A) TO AMF-KEY
           READ ADVM-FILE INTO ADV-ADVISOR-REC
               INVALID KEY
                   MOVE 'ADV-BR-001' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE WA-ID(WS-A) TO ER-RECORD-KEY
                   MOVE 'ADVISOR NOT ON ADVMAST - NOT PAID'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           MOVE AM-GRID-ID TO GRF-KEY
           READ GRID-FILE INTO ADV-GRID-REC
               INVALID KEY
                   MOVE 'ADV-BR-020' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE WA-ID(WS-A) TO ER-RECORD-KEY
                   MOVE 'AM-GRID-ID' TO ER-FIELD-NAME
                   MOVE AM-GRID-ID TO ER-FIELD-VALUE
                   MOVE 'PAYOUT GRID NOT FOUND - NOT PAID' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           INITIALIZE ADV-PAYOUT-REC
           MOVE WA-ID(WS-A) TO PO-ADVISOR-ID
           MOVE WS-PERIOD   TO PO-PERIOD
           MOVE AM-T12-PROD TO PO-T12-START
           MOVE WA-PROD-COMM(WS-A) TO PO-PROD-COMM
           MOVE WA-PROD-CLAW(WS-A) TO PO-PROD-CLAW
           MOVE WA-PAY-COMM(WS-A)  TO PO-LEG-PAYOUT
           MOVE WA-PAY-CLAW(WS-A)  TO PO-CLAW-PAYOUT
           COMPUTE PO-LEG-CNT = WA-LEGS(WS-A) - WA-PAIDLEG(WS-A)
      *> RULE ADV-BR-022 TIER CROSSING ON THE NET MONTH PRODUCTION
           MOVE AM-T12-PROD TO AT-T12-START
           COMPUTE AT-MONTH-PROD = PO-PROD-COMM + PO-PROD-CLAW
           CALL 'ADVU3200' USING ADV-TIER-LINK ADV-GRID-REC
           MOVE AT-RATE-START TO PO-RATE-START
           MOVE AT-RATE-END   TO PO-RATE-END
           MOVE AT-UPLIFT     TO PO-TIER-ADJ
      *> RULE ADV-BR-053 NEW HIRE IN THE GUARANTEE WINDOW: TOP UP THE
      *> MONTH TO THE GUARANTEE RATE WHEN IT BEATS THE EARNED RATE
           IF AM-GUARANTEE-END > 0 AND
              AM-GUARANTEE-END(1:6) >= WS-PERIOD AND
              GR-GUARANTEE-RATE > AT-RATE-END AND
              AT-MONTH-PROD > 0
               COMPUTE PO-GUAR-ADJ ROUNDED =
                   AT-MONTH-PROD * (GR-GUARANTEE-RATE - AT-RATE-START)
                   - PO-TIER-ADJ
               MOVE GR-GUARANTEE-RATE TO PO-RATE-END
           END-IF
           COMPUTE PO-GROSS = PO-LEG-PAYOUT + PO-CLAW-PAYOUT
                            + PO-TIER-ADJ + PO-GUAR-ADJ
      *> RULE ADV-BR-050 10% OF THE MONTHLY PAYOUT ABOVE 20,000 DEFERRED
           IF GR-DEFER-PCT > 0 AND PO-GROSS > GR-DEFER-THRESHOLD
               COMPUTE PO-DEFERRED ROUNDED =
                   (PO-GROSS - GR-DEFER-THRESHOLD) * GR-DEFER-PCT
           END-IF
           COMPUTE PO-NET = PO-GROSS - PO-DEFERRED
      *> RULE ADV-BR-041 NEGATIVE NET PAYS ZERO; SHORTFALL = RECEIVABLE
           IF PO-NET < 0
               COMPUTE PO-RECEIVABLE = 0 - PO-NET
               MOVE 0 TO PO-NET
           END-IF
           PERFORM 2100-PAY-DATE
           MOVE 'C' TO PO-STATUS
           MOVE RX-RUN-ID TO PO-RUN-ID
           WRITE POF-REC FROM ADV-PAYOUT-REC
               INVALID KEY
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE 'PAYOUT KSDS WRITE FAILED' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-WRITE
           MOVE 'Y' TO WA-PAY-FLAG(WS-A)
           ADD 1 TO WS-PAID-CNT WS-WRITE-CNT
           ADD PO-NET TO WS-TOT-NET WS-CTL-AMOUNT
           PERFORM 2200-STATEMENT.
      *> RULE ADV-BR-060 PAYMENT ON THE 15TH OR THE NEXT BUSINESS DAY
       2100-PAY-DATE.
           COMPUTE WS-DATE = FUNCTION NUMVAL(RX-BUS-DATE(1:6))
                           * 100 + 14
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD '  TO CL-FUNCTION
           MOVE 'NYSE'  TO CL-CALENDAR-ID
           MOVE WS-DATE TO CL-DATE-IN
           MOVE 1       TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF CL-OK
               MOVE CL-DATE-OUT TO PO-PAY-DATE
           ELSE
               COMPUTE PO-PAY-DATE = WS-DATE + 1
           END-IF.
      *> RULE ADV-BR-061 STATEMENT + FOOTING CHECK
       2200-STATEMENT.
           MOVE SPACES TO WS-LINE
           MOVE PO-T12-START TO WS-E-T12
           STRING ' ADVISOR ' PO-ADVISOR-ID ' ' AM-NAME
                  ' BRANCH ' AM-BRANCH ' T12 AT MONTH START ' WS-E-T12
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE PAYRPT-REC FROM WS-LINE
           MOVE PO-PROD-COMM TO WS-E-AMT
           MOVE PO-LEG-PAYOUT TO WS-E-AMT2
           MOVE PO-RATE-START TO WS-E-RATE
           PERFORM 2210-LINE-PROD
           MOVE PO-PROD-CLAW TO WS-E-AMT
           MOVE PO-CLAW-PAYOUT TO WS-E-AMT2
           MOVE SPACES TO WS-LINE
           STRING '   CLAWBACK PRODUCTION ' WS-E-AMT
                  '  CLAWBACK PAYOUT      ' WS-E-AMT2
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE PAYRPT-REC FROM WS-LINE
           MOVE PO-TIER-ADJ TO WS-E-AMT
           MOVE PO-RATE-END TO WS-E-RATE2
           MOVE SPACES TO WS-LINE
           STRING '   TIER CROSSING UPLIFT ' WS-E-AMT
                  '  RATE AT MONTH END    ' WS-E-RATE2
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE PAYRPT-REC FROM WS-LINE
           MOVE PO-GUAR-ADJ TO WS-E-AMT
           MOVE PO-GROSS TO WS-E-AMT2
           MOVE SPACES TO WS-LINE
           STRING '   GUARANTEE TOP-UP     ' WS-E-AMT
                  '  GROSS PAYOUT         ' WS-E-AMT2
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE PAYRPT-REC FROM WS-LINE
           MOVE PO-DEFERRED TO WS-E-AMT
           MOVE PO-RECEIVABLE TO WS-E-AMT2
           MOVE SPACES TO WS-LINE
           STRING '   DEFERRED (10%>20K)   ' WS-E-AMT
                  '  ADVISOR RECEIVABLE   ' WS-E-AMT2
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE PAYRPT-REC FROM WS-LINE
           COMPUTE WS-CHECK = PO-LEG-PAYOUT + PO-CLAW-PAYOUT
                 + PO-TIER-ADJ + PO-GUAR-ADJ - PO-DEFERRED
                 + PO-RECEIVABLE
           MOVE PO-NET TO WS-E-AMT
           MOVE SPACES TO WS-LINE
           IF WS-CHECK = PO-NET
               STRING '   NET PAY              ' WS-E-AMT
                      '  PAY DATE ' PO-PAY-DATE '  FOOTING OK'
                      DELIMITED BY SIZE INTO WS-LINE
           ELSE
               STRING '   NET PAY              ' WS-E-AMT
                      '  PAY DATE ' PO-PAY-DATE '  FOOTING BREAK'
                      DELIMITED BY SIZE INTO WS-LINE
               MOVE 'ADV-BR-061' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE PO-ADVISOR-ID TO ER-RECORD-KEY
               MOVE 'STATEMENT DOES NOT FOOT' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           WRITE PAYRPT-REC FROM WS-LINE
           MOVE PO-GROSS TO WS-E-AMT
           MOVE PO-NET TO WS-E-AMT2
           DISPLAY 'ADVR7200 PAY ' PO-ADVISOR-ID ' RATE ' WS-E-RATE
                   '->' WS-E-RATE2 ' GROSS ' WS-E-AMT ' NET ' WS-E-AMT2.
       2210-LINE-PROD.
           MOVE SPACES TO WS-LINE
           STRING '   COMMISSION PRODUCTION' WS-E-AMT
                  '  LEG PAYOUT @ ' WS-E-RATE '  ' WS-E-AMT2
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE PAYRPT-REC FROM WS-LINE.
      *> PASS 2: LEGS OF THE PAID ADVISORS -> STATUS P
       3000-MARK-PAID.
           MOVE 'N' TO WS-PROD-EOF
           MOVE 0 TO WS-A
           MOVE LOW-VALUES TO PRF-KEY
           START PROD-FILE KEY IS NOT LESS THAN PRF-KEY
               INVALID KEY MOVE 'Y' TO WS-PROD-EOF
           END-START
           PERFORM UNTIL WS-PROD-EOF = 'Y'
               READ PROD-FILE NEXT RECORD INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-PROD-EOF
               END-READ
               IF WS-PROD-EOF NOT = 'Y' AND PD-PERIOD = WS-PERIOD
                  AND PD-ACCRUED
                   PERFORM VARYING WS-I FROM 1 BY 1
                           UNTIL WS-I > WS-ADV-CNT
                              OR WA-ID(WS-I) = PD-ADVISOR-ID
                       CONTINUE
                   END-PERFORM
                   IF WS-I <= WS-ADV-CNT
                       IF WA-PAY(WS-I)
                           MOVE 'P' TO PD-STATUS
                           REWRITE PRF-REC FROM ADV-PROD-REC
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       COPY WCPSTD.
