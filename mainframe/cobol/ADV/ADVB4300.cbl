      *================================================================*
      * ADVB4300 - FEE-REFUND CLAWBACK                                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVFRCL STEP FC010, DAILY AFTER THE T12 ROLL (ADVB1500).  *
      * READS THE FEE REFUND RESULT OF THE BUSINESS DATE               *
      * WCL.FEE.RFNDCUR (FEEB3300). EACH REFUND CREDITED TODAY         *
      * (RF-RESULT RFND) IS A TERMINATION REFUND (FEE-BR-031).         *
      * ADV-BR-042: CLAW BACK THE ADVISOR PAYOUT ON THE REFUNDED       *
      * AMOUNT AT THE ORIGINAL RATE.                                   *
      * THE ORIGINAL BILL IS THE QUARTER BILL (TYPE Q, ELSE N) OF THE  *
      * SAME ACCOUNT AND BILLING PERIOD. ITS FEE-BASED PRODUCTION      *
      * LEGS (SOURCE FEE, PD-TRADE-ID = ORIGINAL INVOICE) GIVE THE     *
      * ADVISORS AND SPLIT PERCENTAGES.                                *
      * ONE CLAWBACK ROW PER ORIGINAL LEG IN WCL.ADV.PROD.KSDS,        *
      * KEYED ADVISOR + COMP PERIOD (YYYYMM OF THE BUSINESS DATE) +    *
      * REFUNDED ACCOUNT + LEG, SOURCE 'CLAW', STATUS L, CREDIT =      *
      * (THE REFUND INVOICE ID IS NOT UNIQUE ACROSS ACCOUNTS, SO THE   *
      * ACCOUNT NUMBER IS THE PRODUCTION TRADE ID.)                    *
      * THE LEG'S SHARE OF THE REFUND, NEGATIVE. NON-PRIMARY LEGS      *
      * ARE ROUNDED HALF-UP; THE PRIMARY LEG TAKES THE RESIDUAL CENT   *
      * (TRD-BR-041). PD-ORIG-TRADE-ID = ORIGINAL INVOICE,             *
      * PD-ORIG-PERIOD = COMP PERIOD OF THE ORIGINAL LEG,              *
      * PD-ORIG-RATE = RATE APPLIED ON THE ORIGINAL LEG WHEN THAT      *
      * RATE IS ALREADY KNOWN (STATUS A OR P), ELSE 0 SO THE PAYOUT    *
      * USES THE MONTH RATE.                                           *
      * A KEY ALREADY PRESENT IS NOT WRITTEN AGAIN (DUP).              *
      * ONE FC RECORD (ADVCFCLW) PER LEG, OR ONE RECORD WHEN NO        *
      * ORIGINAL LEG EXISTS, TO FCRAW AND WCL.ADV.FRCLCUR, FRAMED.     *
      * REJECTS: STALE (SEV 2), NO ORIGINAL FEE CREDIT (SEV 2),        *
      *   REFUND NOT POSITIVE OR ABOVE THE ORIGINAL CREDIT (SEV 4).    *
      * RULES : ADV-BR-042, FEE-BR-031, TRD-BR-041                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB4300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL RFND-FILE ASSIGN TO RFNDCUR
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-RF.
           SELECT INV-FILE     ASSIGN TO INVOICE
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS IVF-KEY FILE STATUS IS WS-FS-IV.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT RAW-FILE     ASSIGN TO FCRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO FRCLCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  RFND-FILE RECORDING MODE F.
       01  RFND-IN                      PIC X(150).
       FD  INV-FILE.
       01  IVF-REC.
           05  IVF-KEY                  PIC X(17).
           05  FILLER                   PIC X(133).
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(180).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(180).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY FEECRFND.
       COPY FEECINVC.
       COPY ADVCPROD.
       COPY ADVCFCLW.
       01  WS-FS-RF                     PIC X(2).
       01  WS-FS-IV                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PR-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PERIOD                    PIC 9(6).
       01  WS-ORIG-INV                  PIC X(16).
       01  WS-ORIG-FOUND                PIC X(1).
       01  WS-LEG-N                     PIC 9(2) VALUE 0.
       01  WS-PRIM                      PIC 9(2) VALUE 0.
       01  WS-I                         PIC 9(2).
       01  WS-SHARE                     PIC S9(9)V99 COMP-3.
       01  WS-ALLOC                     PIC S9(9)V99 COMP-3.
       01  WS-ORIG-CREDIT               PIC S9(11)V99 COMP-3.
       01  WS-REFUND                    PIC S9(13)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-LEGS.
           05  WS-LEG OCCURS 8 TIMES.
               10  WL-ADV               PIC X(8).
               10  WL-LEG               PIC 9(1).
               10  WL-ROLE              PIC X(1).
               10  WL-PCT               PIC S9(3)V9(4) COMP-3.
               10  WL-CREDIT            PIC S9(9)V99 COMP-3.
               10  WL-PERIOD            PIC 9(6).
               10  WL-RATE              PIC S9(1)V9(4) COMP-3.
               10  WL-SHARE             PIC S9(9)V99 COMP-3.
       01  WS-CNT.
           05  WS-C-REF                 PIC 9(7) VALUE 0.
           05  WS-C-LOAD                PIC 9(7) VALUE 0.
           05  WS-C-DUP                 PIC 9(7) VALUE 0.
           05  WS-C-NORG                PIC 9(7) VALUE 0.
           05  WS-C-STALE               PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-LOAD                PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB4300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT RFND-FILE INV-FILE
           OPEN I-O PROD-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-IV NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD/INVOICE'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           PERFORM 8100-HEADER
           IF WS-FS-RF = '00' OR WS-FS-RF = '97'
               PERFORM UNTIL WS-IN-EOF = 'Y'
                   READ RFND-FILE INTO RFND-IN
                       AT END MOVE 'Y' TO WS-IN-EOF
                   END-READ
                   IF WS-IN-EOF NOT = 'Y'
                      AND RFND-IN(1:2) NOT = 'HD'
                      AND RFND-IN(1:2) NOT = 'TL'
                       MOVE RFND-IN TO FEE-REFUND-REC
                       IF RF-RESULT = 'RFND'
                           ADD 1 TO WS-READ-CNT
                           ADD 1 TO WS-C-REF
                           PERFORM 2000-ONE-REFUND
                       END-IF
                   END-IF
               END-PERFORM
           END-IF
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB4300 FEE REFUND CLAWBACK ' RX-BUS-DATE
                   ' REFUNDS ' WS-C-REF
                   ' LOADED ' WS-C-LOAD
                   ' ALREADY LOADED ' WS-C-DUP
           DISPLAY 'ADVB4300 NO ORIGINAL ' WS-C-NORG
                   ' STALE ' WS-C-STALE
                   ' REJECTED ' WS-C-REJ
           MOVE WS-T-LOAD TO WS-ED-AMT
           DISPLAY 'ADVB4300 CLAWBACK CREDIT LOADED ' WS-ED-AMT
           CLOSE RFND-FILE INV-FILE PROD-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-LOAD TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-REFUND.
           IF RF-BUS-DATE NOT NUMERIC
               MOVE 0 TO RF-BUS-DATE
           END-IF
           IF RF-REFUND NOT NUMERIC
               MOVE 0 TO RF-REFUND
           END-IF
           MOVE RF-REFUND TO WS-REFUND
           IF RF-BUS-DATE NOT = 0
              AND RF-BUS-DATE NOT = RX-BUS-DATE
               ADD 1 TO WS-C-STALE
               MOVE 'ADV-BR-042' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE RF-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'RF-BUS-DATE' TO ER-FIELD-NAME
               MOVE 'FEE REFUND OF ANOTHER BUSINESS DATE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 6000-INIT-RESULT
               MOVE 'STALE' TO FC-RESULT
               MOVE '3' TO FC-SORT-SEQ
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           IF WS-REFUND <= 0
               ADD 1 TO WS-C-REJ
               MOVE 'ADV-BR-042' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE RF-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'RF-REFUND' TO ER-FIELD-NAME
               MOVE 'FEE REFUND IS NOT POSITIVE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 6000-INIT-RESULT
               MOVE 'REJ' TO FC-RESULT
               MOVE '3' TO FC-SORT-SEQ
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           PERFORM 2200-FIND-ORIGINAL
           PERFORM 2300-COLLECT-LEGS
           IF WS-LEG-N = 0
               ADD 1 TO WS-C-NORG
               MOVE 'ADV-BR-042' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE RF-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'RF-ACCOUNT-NO' TO ER-FIELD-NAME
               MOVE 'NO FEE-BASED CREDIT FOR THE ORIGINAL BILL'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 6000-INIT-RESULT
               MOVE 'NORG' TO FC-RESULT
               MOVE '3' TO FC-SORT-SEQ
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           IF WS-REFUND > WS-ORIG-CREDIT
               ADD 1 TO WS-C-REJ
               MOVE 'ADV-BR-042' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE RF-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'RF-REFUND' TO ER-FIELD-NAME
               MOVE 'REFUND EXCEEDS THE ORIGINAL FEE CREDIT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               PERFORM 6000-INIT-RESULT
               MOVE 'REJ' TO FC-RESULT
               MOVE '3' TO FC-SORT-SEQ
               PERFORM 7000-WRITE-RESULT
               EXIT PARAGRAPH
           END-IF
           PERFORM 2400-ALLOCATE
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-LEG-N
               PERFORM 3000-LOAD-LEG
           END-PERFORM.
       2200-FIND-ORIGINAL.
           MOVE SPACES TO WS-ORIG-INV
           MOVE 'N' TO WS-ORIG-FOUND
           INITIALIZE FEE-INVOICE-REC
           MOVE RF-ACCOUNT-NO TO FI-ACCOUNT-NO
           MOVE RF-PERIOD TO FI-PERIOD
           MOVE 'Q' TO FI-BILL-TYPE
           MOVE FI-KEY TO IVF-KEY
           READ INV-FILE INTO FEE-INVOICE-REC
               NOT INVALID KEY
                   MOVE 'Y' TO WS-ORIG-FOUND
           END-READ
           IF WS-ORIG-FOUND = 'N'
               INITIALIZE FEE-INVOICE-REC
               MOVE RF-ACCOUNT-NO TO FI-ACCOUNT-NO
               MOVE RF-PERIOD TO FI-PERIOD
               MOVE 'N' TO FI-BILL-TYPE
               MOVE FI-KEY TO IVF-KEY
               READ INV-FILE INTO FEE-INVOICE-REC
                   NOT INVALID KEY
                       MOVE 'Y' TO WS-ORIG-FOUND
               END-READ
           END-IF
           IF WS-ORIG-FOUND = 'Y'
               MOVE FI-INVOICE-ID TO WS-ORIG-INV
           END-IF.
       2300-COLLECT-LEGS.
           MOVE 0 TO WS-LEG-N WS-PRIM WS-ORIG-CREDIT
           IF WS-ORIG-FOUND NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE LOW-VALUES TO PRF-KEY
           START PROD-FILE KEY NOT < PRF-KEY
               INVALID KEY
                   EXIT PARAGRAPH
           END-START
           MOVE 'N' TO WS-PR-EOF
           PERFORM UNTIL WS-PR-EOF = 'Y'
               READ PROD-FILE NEXT INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-PR-EOF
               END-READ
               IF WS-PR-EOF NOT = 'Y'
                  AND PD-SOURCE = 'FEE '
                  AND PD-TRADE-ID = WS-ORIG-INV
                  AND WS-LEG-N < 8
                   ADD 1 TO WS-LEG-N
                   MOVE PD-ADVISOR-ID TO WL-ADV(WS-LEG-N)
                   MOVE PD-LEG-NO TO WL-LEG(WS-LEG-N)
                   MOVE PD-ROLE TO WL-ROLE(WS-LEG-N)
                   MOVE PD-SPLIT-PCT TO WL-PCT(WS-LEG-N)
                   MOVE PD-CREDIT TO WL-CREDIT(WS-LEG-N)
                   MOVE PD-PERIOD TO WL-PERIOD(WS-LEG-N)
                   IF PD-RATE-APPLIED > 0
                      AND (PD-STATUS = 'A' OR PD-STATUS = 'P')
                       MOVE PD-RATE-APPLIED TO WL-RATE(WS-LEG-N)
                   ELSE
                       MOVE 0 TO WL-RATE(WS-LEG-N)
                   END-IF
                   ADD PD-CREDIT TO WS-ORIG-CREDIT
                   IF PD-ROLE = 'P'
                       MOVE WS-LEG-N TO WS-PRIM
                   END-IF
               END-IF
           END-PERFORM.
       2400-ALLOCATE.
           IF WS-PRIM = 0
               MOVE WS-LEG-N TO WS-PRIM
           END-IF
           MOVE 0 TO WS-ALLOC
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-LEG-N
               IF WS-I NOT = WS-PRIM
                   COMPUTE WS-SHARE ROUNDED =
                       WS-REFUND * WL-PCT(WS-I) / 100
                   MOVE WS-SHARE TO WL-SHARE(WS-I)
                   ADD WS-SHARE TO WS-ALLOC
               END-IF
           END-PERFORM
           COMPUTE WL-SHARE(WS-PRIM) = WS-REFUND - WS-ALLOC.
       3000-LOAD-LEG.
           PERFORM 6000-INIT-RESULT
           MOVE WL-ADV(WS-I) TO FC-ADVISOR-ID
           MOVE WL-LEG(WS-I) TO FC-LEG-NO
           MOVE WL-ROLE(WS-I) TO FC-ROLE
           MOVE WL-PCT(WS-I) TO FC-SPLIT-PCT
           MOVE WL-PERIOD(WS-I) TO FC-ORIG-PERIOD
           MOVE WL-RATE(WS-I) TO FC-ORIG-RATE
           COMPUTE FC-CREDIT = 0 - WL-SHARE(WS-I)
           INITIALIZE ADV-PROD-REC
           MOVE WL-ADV(WS-I) TO PD-ADVISOR-ID
           MOVE WS-PERIOD TO PD-PERIOD
           MOVE RF-ACCOUNT-NO TO PD-TRADE-ID
           MOVE WL-LEG(WS-I) TO PD-LEG-NO
           MOVE PD-KEY TO PRF-KEY
           READ PROD-FILE
               INVALID KEY PERFORM 3100-WRITE-PROD
               NOT INVALID KEY
                   MOVE 'DUP' TO FC-RESULT
                   MOVE '2' TO FC-SORT-SEQ
                   ADD 1 TO WS-C-DUP
           END-READ
           PERFORM 7000-WRITE-RESULT.
       3100-WRITE-PROD.
           MOVE RX-BUS-DATE TO PD-BUS-DATE
           MOVE 'CLAW' TO PD-SOURCE
           MOVE WL-ROLE(WS-I) TO PD-ROLE
           MOVE WL-PCT(WS-I) TO PD-SPLIT-PCT
           COMPUTE PD-CREDIT = 0 - WL-SHARE(WS-I)
           MOVE 0 TO PD-TRADE-COMMISSION
           MOVE 0 TO PD-DISCOUNT-AMT
           MOVE WS-ORIG-INV TO PD-ORIG-TRADE-ID
           MOVE WL-PERIOD(WS-I) TO PD-ORIG-PERIOD
           MOVE WL-RATE(WS-I) TO PD-ORIG-RATE
           MOVE 'L' TO PD-STATUS
           MOVE RX-RUN-ID TO PD-RUN-ID
           MOVE ADV-PROD-REC TO PRF-REC
           WRITE PRF-REC
           ADD 1 TO WS-WRITE-CNT
           MOVE 'LOAD' TO FC-RESULT
           MOVE '1' TO FC-SORT-SEQ
           ADD 1 TO WS-C-LOAD
           ADD PD-CREDIT TO WS-T-LOAD.
       6000-INIT-RESULT.
           INITIALIZE ADV-FEE-CLAW-REC
           MOVE 'FC' TO FC-REC-TYPE
           MOVE RF-ACCOUNT-NO TO FC-ACCOUNT-NO
           MOVE RF-INVOICE-ID TO FC-REFUND-INV
           MOVE WS-ORIG-INV TO FC-ORIG-INV
           MOVE WS-PERIOD TO FC-PERIOD
           MOVE WS-REFUND TO FC-REFUND
           MOVE RX-BUS-DATE TO FC-BUS-DATE
           MOVE RX-RUN-ID TO FC-RUN-ID.
       7000-WRITE-RESULT.
           WRITE RAW-OUT FROM ADV-FEE-CLAW-REC
           WRITE CUR-OUT FROM ADV-FEE-CLAW-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'FRCLAW'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:179)
           MOVE '0' TO RAW-OUT(180:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'FRCLAW'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-LOAD     TO FH-CTL-COUNT
           MOVE WS-T-LOAD     TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:179)
           MOVE '4' TO RAW-OUT(180:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
