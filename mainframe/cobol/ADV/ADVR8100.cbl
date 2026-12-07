      *================================================================*
      * ADVR8100 - DAILY ADVISOR PRODUCTION CREDIT REPORT              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVRTRN STEP AT010 (DAILY 22:42 ET).                      *
      *   1 EVERY PRODUCTION LEG LOADED TODAY (ADV.PROD KSDS,          *
      *     PD-BUS-DATE = BUSINESS DATE; ADVB1100 COMMISSION LEGS AND  *
      *     CLAW LEGS FOR CANCELS), GROUPED BY ADVISOR (KSDS ORDER)    *
      *     WITH NAME, BRANCH, GRID AND T12 FROM ADVMAST, AND A        *
      *     SUBTOTAL PER ADVISOR WITH THE COMP-PERIOD-TO-DATE CREDIT;  *
      *   2 TOTALS: LEGS, COMMISSION CREDIT, CLAWBACK CREDIT, NET,     *
      *     ADVISORS CREDITED.                                         *
      * READ : ADVPROD (SEQUENTIAL), ADVMAST (RANDOM)                  *
      * OUT  : RPTOUT -> WCL.ADV.JADVRTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: ADV-BR-010, ADV-BR-040 (REPORTED), WC-NFR-004           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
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
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY ADVCPROD.
       COPY ADVCADVM.
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-CUR-ADV                   PIC X(8) VALUE SPACES.
       01  WS-E-PCT                     PIC ZZ9.9999.
       01  WS-E-TCM                     PIC ---,--9.99.
       01  WS-E-DSC                     PIC ---,--9.99.
       01  WS-E-CRD                     PIC ---,--9.99.
       01  WS-E-MTD                     PIC ---,---,--9.99.
       01  WS-E-T12                     PIC ---,---,--9.99.
       01  WS-ADV-LEGS                  PIC 9(7).
       01  WS-ADV-CRD                   PIC S9(11)V99 COMP-3.
       01  WS-ADV-PTD                   PIC S9(11)V99 COMP-3.
       01  WS-HEAD-DONE                 PIC X(1).
       01  WS-TOT.
           05  WS-LEGS                  PIC 9(7) VALUE 0.
           05  WS-ADVS                  PIC 9(7) VALUE 0.
           05  WS-COMM-CNT              PIC 9(7) VALUE 0.
           05  WS-CLAW-CNT              PIC 9(7) VALUE 0.
           05  WS-T-COMM                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-CLAW                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-NET                 PIC S9(13)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PROD-FILE ADVM-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-AM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD / ADVMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'ADV' TO RP-APP
           MOVE 'DAILY ADVISOR PRODUCTION CREDIT REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-LEGS
           PERFORM 3000-TOTALS
           PERFORM 8090-RPT-CLOSE
           MOVE WS-LEGS TO WS-CTL-COUNT
           MOVE WS-T-NET TO WS-CTL-AMOUNT
           CLOSE PROD-FILE ADVM-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LEGS.
           MOVE 'PRODUCTION CREDIT LOADED TODAY BY ADVISOR'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING '  TRADE ID             LG SRC  R  SPLIT PCT '
                  'TRADE COMM   DISCOUNT     CREDIT PERIOD ST'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PROD-FILE INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF PD-ADVISOR-ID NOT = WS-CUR-ADV
                       PERFORM 1050-NEW-ADVISOR
                   END-IF
                   IF PD-PERIOD = RX-BUS-DATE(1:6)
                      AND PD-BUS-DATE NOT > RX-BUS-DATE
                       ADD PD-CREDIT TO WS-ADV-PTD
                   END-IF
                   IF PD-BUS-DATE = RX-BUS-DATE
                       PERFORM 1100-ONE-LEG
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 1050-NEW-ADVISOR
           IF WS-LEGS = 0
               MOVE '   NONE - NO PRODUCTION CREDIT LOADED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> ADVISOR BREAK: SUBTOTAL THE PREVIOUS ONE IF IT HAD LEGS TODAY
       1050-NEW-ADVISOR.
           IF WS-CUR-ADV NOT = SPACES AND WS-ADV-LEGS > 0
               PERFORM 1300-ADV-TOTAL
           END-IF
           MOVE PD-ADVISOR-ID TO WS-CUR-ADV
           MOVE 0 TO WS-ADV-LEGS WS-ADV-CRD WS-ADV-PTD
           MOVE 'N' TO WS-HEAD-DONE.
       1100-ONE-LEG.
           IF WS-HEAD-DONE = 'N'
               PERFORM 1200-ADV-HEAD
           END-IF
           ADD 1 TO WS-LEGS WS-ADV-LEGS
           ADD PD-CREDIT TO WS-ADV-CRD WS-T-NET
           IF PD-SRC-CLAWBACK
               ADD 1 TO WS-CLAW-CNT
               ADD PD-CREDIT TO WS-T-CLAW
           ELSE
               ADD 1 TO WS-COMM-CNT
               ADD PD-CREDIT TO WS-T-COMM
           END-IF
           MOVE PD-SPLIT-PCT        TO WS-E-PCT
           MOVE PD-TRADE-COMMISSION TO WS-E-TCM
           MOVE PD-DISCOUNT-AMT     TO WS-E-DSC
           MOVE PD-CREDIT           TO WS-E-CRD
           STRING '  ' PD-TRADE-ID ' ' PD-LEG-NO '  ' PD-SOURCE ' '
                  PD-ROLE ' ' WS-E-PCT ' ' WS-E-TCM ' ' WS-E-DSC
                  ' ' WS-E-CRD ' ' PD-PERIOD ' ' PD-STATUS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       1200-ADV-HEAD.
           MOVE 'Y' TO WS-HEAD-DONE
           ADD 1 TO WS-ADVS
           MOVE PD-ADVISOR-ID TO AMF-KEY
           READ ADVM-FILE INTO ADV-ADVISOR-REC
               INVALID KEY
                   INITIALIZE ADV-ADVISOR-REC
                   MOVE '** NOT ON ADVMAST **' TO AM-NAME
           END-READ
           MOVE AM-T12-PROD TO WS-E-T12
           STRING 'ADVISOR ' PD-ADVISOR-ID ' ' AM-NAME(1:30)
                  ' BRANCH ' AM-BRANCH ' GRID ' AM-GRID-ID
                  ' T12 ' WS-E-T12
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       1300-ADV-TOTAL.
           MOVE WS-ADV-LEGS TO RP-E-CNT
           MOVE WS-ADV-CRD  TO RP-E-AMT
           MOVE WS-ADV-PTD  TO WS-E-MTD
           STRING '  ADVISOR ' WS-CUR-ADV ' LEGS ' RP-E-CNT
                  ' CREDIT TODAY ' RP-E-AMT ' PERIOD TO DATE '
                  WS-E-MTD
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       3000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-ADVS TO RP-E-CNT
           STRING 'ADVISORS CREDITED        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-COMM-CNT TO RP-E-CNT
           MOVE WS-T-COMM TO RP-E-AMT
           STRING 'COMMISSION LEGS          ' RP-E-CNT
                  ' CREDIT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CLAW-CNT TO RP-E-CNT
           MOVE WS-T-CLAW TO RP-E-AMT
           STRING 'CLAWBACK LEGS            ' RP-E-CNT
                  ' CREDIT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-LEGS TO RP-E-CNT
           MOVE WS-T-NET TO RP-E-AMT
           STRING 'ALL LEGS                 ' RP-E-CNT
                  ' NET    ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
