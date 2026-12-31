      *================================================================*
      * ADVR8200 - DAILY ADVISOR COMPENSATION DECISION REPORT          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVRDEC STEP AD020 (AFTER SORT WCSRDECN).                 *
      *   1 CLAWBACKS LOADED TODAY (CLAW LEGS, PD-BUS-DATE = TODAY):   *
      *     SAME-PERIOD (CURRENT GRID) OR CROSS-PERIOD AT THE ORIGINAL *
      *     LEG'S RATE (ADV-EX-7, ADV-BR-040);                         *
      *   2 TRADES BOOKED TODAY THAT EARN NO CREDIT (NO SPLIT LEGS -   *
      *     ERROR / HOUSE ACCOUNTS, ADV-BR-044);                       *
      *   3 PAYOUT DECISIONS IN TODAY'S RUN (PAYOUT KSDS, RUN ID DATED *
      *     TODAY): GRID TIER CROSSING (ADV-BR-031), GUARANTEE TOP-UP  *
      *     (ADV-BR-053), DEFERRAL (ADV-EX-3), ADVISOR RECEIVABLE      *
      *     (ADV-BR-041), SUNSET SPLIT;                                *
      *   4 FORGIVABLE NOTE DECISIONS IN TODAY'S RUN (NOTE KSDS):      *
      *     INSTALMENT FORGIVEN, FULLY FORGIVEN, TERMINATED ->         *
      *     RECEIVABLE (ADV-BR-051);                                   *
      *   5 FEE-BASED PRODUCTION CREDIT LOAD (FEELCUR, ADVB1200) OF    *
      *     THE BUSINESS DATE: ADVISOR LEGS OF COLLECTED ADVISORY FEES *
      *     LOADED INTO ADV.PROD (SOURCE FEE), ALREADY LOADED, STALE;  *
      *   6 TRAIL (12B-1) CREDIT LOAD (TRLLCUR, ADVB1300) OF THE       *
      *     BUSINESS DATE: ADVISOR LEGS OF TRAIL RECEIPTS LOADED INTO  *
      *     ADV.PROD (SOURCE TRAL), ALREADY LOADED, STALE, REJECTED;   *
      *   7 PRODUCTION ADJUSTMENTS (ADJSCUR, ADVB1400) OF THE BUSINESS *
      *     DATE: APPROVED ADJUSTMENTS LOADED INTO ADV.PROD (SOURCE    *
      *     ADJS), ALREADY LOADED, PENDING, STALE, REJECTED;           *
      *   8 T12 ROLL (T12RCUR, ADVB1500) ON THE FIRST BUSINESS DAY OF  *
      *     THE MONTH: T12 ROLLED, KEPT (CONVERSION HISTORY), ALREADY  *
      *     ROLLED;                                                    *
      *   9 FEE-REFUND CLAWBACK (FRCLCUR, ADVB4300) OF THE BUSINESS    *
      *     DATE: CLAWBACK LEGS LOADED INTO ADV.PROD (SOURCE CLAW),    *
      *     ALREADY LOADED, NO ORIGINAL CREDIT, STALE, REJECTED;       *
      *  10 EVERY ADV REJECT OF THE DAY; 11 DECISION SUMMARY.          *
      * IN : ADVPROD, TRDMAST, ADVPAYO, ADVNOTE (KSDS), DECIN          *
      * OUT: RPTOUT -> WCL.ADV.JADVRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : ADV-BR-031/040/041/044/051/053, ADV-EX-3, ADV-EX-7     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT PAYO-FILE    ASSIGN TO ADVPAYO
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS POF-KEY FILE STATUS IS WS-FS-PO.
           SELECT NOTE-FILE    ASSIGN TO ADVNOTE
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS NTF-KEY FILE STATUS IS WS-FS-NT.
           SELECT FEEL-FILE    ASSIGN TO FEELIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT TRLL-FILE    ASSIGN TO TRLLIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT ADJS-FILE    ASSIGN TO ADJSIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT T12R-FILE    ASSIGN TO T12RIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT FRCL-FILE    ASSIGN TO FRCLIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT PAYF-FILE    ASSIGN TO PAYFIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT DEFC-FILE    ASSIGN TO DEFCIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RECV-FILE    ASSIGN TO RECVIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT GLKP-FILE    ASSIGN TO GLKPIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT HAIR-FILE    ASSIGN TO HAIRIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT PCGR-FILE    ASSIGN TO PCGRIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT BONS-FILE    ASSIGN TO BONSIN
               ORGANIZATION IS SEQUENTIAL.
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
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  PAYO-FILE.
       01  POF-REC.
           05  POF-KEY                  PIC X(14).
           05  FILLER                   PIC X(186).
       FD  NOTE-FILE.
       01  NTF-REC.
           05  NTF-KEY                  PIC X(10).
           05  FILLER                   PIC X(140).
       FD  FEEL-FILE RECORDING MODE F.
       01  FEEL-IN                      PIC X(150).
       FD  TRLL-FILE RECORDING MODE F.
       01  TRLL-IN                      PIC X(180).
       FD  ADJS-FILE RECORDING MODE F.
       01  ADJS-IN                      PIC X(160).
       FD  T12R-FILE RECORDING MODE F.
       01  T12R-IN                      PIC X(150).
       FD  FRCL-FILE RECORDING MODE F.
       01  FRCL-IN                      PIC X(180).
       FD  PAYF-FILE RECORDING MODE F.
       01  PAYF-IN                      PIC X(160).
       FD  DEFC-FILE RECORDING MODE F.
       01  DEFC-IN                      PIC X(150).
       FD  RECV-FILE RECORDING MODE F.
       01  RECV-IN                      PIC X(150).
       FD  GLKP-FILE RECORDING MODE F.
       01  GLKP-IN                      PIC X(150).
       FD  HAIR-FILE RECORDING MODE F.
       01  HAIR-IN                      PIC X(150).
       FD  PCGR-FILE RECORDING MODE F.
       01  PCGR-IN                      PIC X(150).
       FD  BONS-FILE RECORDING MODE F.
       01  BONS-IN                      PIC X(150).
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
       COPY ADVCPROD.
       COPY ADVCPAYO.
       COPY ADVCNOTE.
       COPY ADVCFLDC.
       01  WS-FL-CNT                    PIC 9(7) VALUE 0.
       01  WS-FL-LOAD                   PIC 9(7) VALUE 0.
       01  WS-FL-DUP                    PIC 9(7) VALUE 0.
       01  WS-FL-STALE                  PIC 9(7) VALUE 0.
       01  WS-FL-TOTAL                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-FL-E1                     PIC ---,---,--9.99.
       01  WS-FL-E2                     PIC ---,---,--9.99.
       01  WS-FL-E3                     PIC ZZ9.9999.
       COPY ADVCTRLD.
       01  WS-TL-CNT                    PIC 9(7) VALUE 0.
       01  WS-TL-LOAD                   PIC 9(7) VALUE 0.
       01  WS-TL-DUP                    PIC 9(7) VALUE 0.
       01  WS-TL-STALE                  PIC 9(7) VALUE 0.
       01  WS-TL-REJ                    PIC 9(7) VALUE 0.
       01  WS-TL-TOTAL                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-TL-E1                     PIC ---,---,--9.99.
       01  WS-TL-E2                     PIC ---,---,--9.99.
       01  WS-TL-E3                     PIC ZZ9.9999.
       COPY ADVCAJRS.
       01  WS-AJ-CNT                    PIC 9(7) VALUE 0.
       01  WS-AJ-LOAD                   PIC 9(7) VALUE 0.
       01  WS-AJ-DUP                    PIC 9(7) VALUE 0.
       01  WS-AJ-PEND                   PIC 9(7) VALUE 0.
       01  WS-AJ-OTHER                  PIC 9(7) VALUE 0.
       01  WS-AJ-TOTAL                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-AJ-E1                     PIC ---,---,--9.99.
       COPY ADVCT12R.
       01  WS-T2-CNT                    PIC 9(7) VALUE 0.
       01  WS-T2-ROLL                   PIC 9(7) VALUE 0.
       01  WS-T2-KEEP                   PIC 9(7) VALUE 0.
       01  WS-T2-DONE                   PIC 9(7) VALUE 0.
       01  WS-T2-E1                     PIC ---,---,--9.99.
       01  WS-T2-E2                     PIC ---,---,--9.99.
       01  WS-T2-E3                     PIC ---,---,--9.99.
       01  WS-T2-E4                     PIC ---,---,--9.99.
       COPY ADVCFCLW.
       01  WS-FC-CNT                    PIC 9(7) VALUE 0.
       01  WS-FC-LOAD                   PIC 9(7) VALUE 0.
       01  WS-FC-DUP                    PIC 9(7) VALUE 0.
       01  WS-FC-OTHER                  PIC 9(7) VALUE 0.
       01  WS-FC-TOTAL                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-FC-E1                     PIC ---,---,--9.99.
       01  WS-FC-E2                     PIC ---,---,--9.99.
       COPY ADVCPAYF.
       01  WS-PF-CNT                    PIC 9(7) VALUE 0.
       01  WS-PF-NET                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-PF-TAX                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-PF-E1                     PIC ---,---,--9.99.
       01  WS-PF-E2                     PIC ---,---,--9.99.
       COPY ADVCDEFR.
       01  WS-DF-CNT                    PIC 9(7) VALUE 0.
       01  WS-DF-UNVS                   PIC 9(7) VALUE 0.
       01  WS-DF-VEST                   PIC 9(7) VALUE 0.
       01  WS-DF-TERM                   PIC 9(7) VALUE 0.
       COPY ADVCRECV.
       01  WS-RV-CNT                    PIC 9(7) VALUE 0.
       01  WS-RV-NEW                    PIC 9(7) VALUE 0.
       01  WS-RV-RECV                   PIC 9(7) VALUE 0.
       01  WS-RV-DONE                   PIC 9(7) VALUE 0.
       01  WS-RV-REM                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-RV-E1                     PIC ---,---,--9.99.
       01  WS-RV-E2                     PIC ---,---,--9.99.
       COPY ADVCGLKP.
       01  WS-GL-CNT                    PIC 9(7) VALUE 0.
       01  WS-GL-RATE                   PIC 9(7) VALUE 0.
       01  WS-GL-NOGD                   PIC 9(7) VALUE 0.
       01  WS-GL-E1                     PIC ---,---,--9.99.
       01  WS-GL-E2                     PIC 9.9999.
       COPY ADVCHAIR.
       01  WS-HC-CNT                    PIC 9(7) VALUE 0.
       01  WS-HC-GRID                   PIC 9(7) VALUE 0.
       01  WS-HC-SMLL                   PIC 9(7) VALUE 0.
       01  WS-HC-HAIR                   PIC 9(7) VALUE 0.
       01  WS-HC-NOGD                   PIC 9(7) VALUE 0.
       01  WS-HC-E1                     PIC 9.9999.
       01  WS-HC-E2                     PIC 9.9999.
       COPY ADVCPCGR.
       01  WS-PC-CNT                    PIC 9(7) VALUE 0.
       01  WS-PC-PLAT                   PIC 9(7) VALUE 0.
       01  WS-PC-NOAU                   PIC 9(7) VALUE 0.
       01  WS-PC-NOGD                   PIC 9(7) VALUE 0.
       01  WS-PC-E1                     PIC ---,---,--9.99.
       01  WS-PC-E2                     PIC ---,---,--9.99.
       01  WS-PC-E3                     PIC 9.9999.
       COPY ADVCBONS.
       01  WS-BN-CNT                    PIC 9(7) VALUE 0.
       01  WS-BN-NONE                   PIC 9(7) VALUE 0.
       01  WS-BN-SERV                   PIC 9(7) VALUE 0.
       01  WS-BN-NOGD                   PIC 9(7) VALUE 0.
       01  WS-BN-E1                     PIC 9.9999.
       01  WS-BN-E2                     PIC 9.9999.
       01  WS-DF-TOTAL                  PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-DF-E1                     PIC ---,---,--9.99.
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-PO                     PIC X(2).
       01  WS-FS-NT                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-SHOWN                     PIC 9(7).
       01  WS-DECISION                  PIC X(34).
       01  WS-E-RT                      PIC 9.9999.
       01  WS-E-RT2                     PIC 9.9999.
       01  WS-E-RTX                     PIC X(6).
       01  WS-E-A1                      PIC ---,--9.99.
       01  WS-E-A2                      PIC ---,--9.99.
       01  WS-E-A3                      PIC ---,--9.99.
       01  WS-E-A4                      PIC ---,--9.99.
       01  WS-E-A5                      PIC ----,--9.99.
       01  WS-E-A6                      PIC ---,---,--9.99.
       01  WS-CNT.
           05  WS-C-SAME                PIC 9(7) VALUE 0.
           05  WS-C-CROSS               PIC 9(7) VALUE 0.
           05  WS-T-CLAW                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-NOCR                  PIC 9(7) VALUE 0.
           05  WS-P-CNT                 PIC 9(7) VALUE 0.
           05  WS-P-TIER                PIC 9(7) VALUE 0.
           05  WS-P-GUAR                PIC 9(7) VALUE 0.
           05  WS-P-DEF                 PIC 9(7) VALUE 0.
           05  WS-P-RCV                 PIC 9(7) VALUE 0.
           05  WS-P-SUN                 PIC 9(7) VALUE 0.
           05  WS-T-NETPAY              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-N-INST                PIC 9(7) VALUE 0.
           05  WS-N-FULL                PIC 9(7) VALUE 0.
           05  WS-N-TERM                PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PROD-FILE TRDMAST-FILE PAYO-FILE NOTE-FILE
                      FEEL-FILE TRLL-FILE ADJS-FILE T12R-FILE
                      FRCL-FILE PAYF-FILE DEFC-FILE RECV-FILE GLKP-FILE
                      HAIR-FILE PCGR-FILE BONS-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-TM NOT = '00'
              OR WS-FS-PO NOT = '00' OR WS-FS-NT NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD/TRDMAST/ADVPAYO/ADVNOTE'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'ADV' TO RP-APP
           MOVE 'DAILY ADVISOR COMPENSATION DECISION REPORT'
             TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-CLAWBACKS
           PERFORM 2000-NO-CREDIT
           PERFORM 3000-PAYOUTS
           PERFORM 4000-NOTES
           PERFORM 4500-FEELOAD
           PERFORM 4600-TRAILLOAD
           PERFORM 4700-ADJUST
           PERFORM 4800-T12ROLL
           PERFORM 4900-FEECLAW
           PERFORM 4950-PAYFILE
           PERFORM 4970-DEFERRAL
           PERFORM 4980-RECEIVABLE
           PERFORM 4990-GRID-LOOKUP
           PERFORM 4995-HAIRCUT
           PERFORM 4996-PLATFORM
           PERFORM 4997-BONUS
           PERFORM 8500-REJ-SECTION
           PERFORM 5000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE PROD-FILE TRDMAST-FILE PAYO-FILE NOTE-FILE
                 FEEL-FILE TRLL-FILE ADJS-FILE T12R-FILE
                 FRCL-FILE PAYF-FILE DEFC-FILE RECV-FILE GLKP-FILE
                      HAIR-FILE PCGR-FILE BONS-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE ADV-BR-040 / ADV-EX-7 CLAWBACK RATE
       1000-CLAWBACKS.
           MOVE 'CLAWBACKS LOADED TODAY (CANCELLED TRADES)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  CANCEL RECORD        LG ORIGINAL TRADE   '
                  '    ORIG PERIOD  RATE     CREDIT DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 0 TO WS-SHOWN
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PROD-FILE INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF PD-BUS-DATE = RX-BUS-DATE
                      AND PD-SRC-CLAWBACK
                       PERFORM 1100-CLAW-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-SHOWN = 0
               MOVE '   NONE - NO CLAWBACK LOADED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-CLAW-LINE.
           ADD 1 TO WS-SHOWN
           ADD PD-CREDIT TO WS-T-CLAW
           IF PD-ORIG-PERIOD NOT = 0
              AND PD-ORIG-PERIOD NOT = PD-PERIOD
               ADD 1 TO WS-C-CROSS
               MOVE 'CROSS PERIOD - ORIG RATE ADV-EX-7'
                 TO WS-DECISION
               MOVE PD-ORIG-RATE TO WS-E-RT
               MOVE WS-E-RT TO WS-E-RTX
           ELSE
               MOVE '  GRID' TO WS-E-RTX
               ADD 1 TO WS-C-SAME
               MOVE 'SAME PERIOD - CURRENT GRID'
                 TO WS-DECISION
           END-IF
           MOVE PD-CREDIT    TO WS-E-A1
           STRING PD-ADVISOR-ID ' ' PD-TRADE-ID ' ' PD-LEG-NO '  '
                  PD-ORIG-TRADE-ID ' ' PD-ORIG-PERIOD ' ' WS-E-RTX
                  ' ' WS-E-A1 ' ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE ADV-BR-044 ERROR / HOUSE ACCOUNTS EARN NO CREDIT
       2000-NO-CREDIT.
           MOVE 'TRADES BOOKED TODAY EARNING NO PRODUCTION CREDIT'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TRADE ID             ACCOUNT    SD SYMBOL     '
                  'COMMISSION DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND TR-BUS-DATE = RX-BUS-DATE
                  AND TR-ADV-SPLIT-CNT = 0
                   ADD 1 TO WS-NOCR
                   MOVE TR-COMMISSION TO WS-E-A1
                   STRING TR-TRADE-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE
                          ' ' TR-SYMBOL ' ' WS-E-A1
                          ' NO SPLIT LEGS - NO CREDIT ADV-BR-044'
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-NOCR = 0
               MOVE '   NONE - EVERY TRADE TODAY CARRIES ADVISOR CREDIT'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE ADV-BR-031/041/053, ADV-EX-3 PAYOUT ADJUSTMENTS
       3000-PAYOUTS.
           MOVE 'PAYOUT DECISIONS IN TODAY''S RUN (ADVPAYO)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  PERIOD RATE S  RATE E   TIER ADJ   GUAR '
                  'ADJ   DEFERRED RECEIVABLE     NET PAY PAY DATE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PAYO-FILE INTO ADV-PAYOUT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PO-RUN-ID(2:6) = RX-BUS-DATE(3:6)
                   PERFORM 3100-PAYOUT-LINE
               END-IF
           END-PERFORM
           IF WS-P-CNT = 0
               MOVE '   NONE - NO PAYOUT CALCULATED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3100-PAYOUT-LINE.
           ADD 1 TO WS-P-CNT
           ADD PO-NET TO WS-T-NETPAY
           IF PO-TIER-ADJ NOT = 0
               ADD 1 TO WS-P-TIER
           END-IF
           IF PO-GUAR-ADJ NOT = 0
               ADD 1 TO WS-P-GUAR
           END-IF
           IF PO-DEFERRED NOT = 0
               ADD 1 TO WS-P-DEF
           END-IF
           IF PO-RECEIVABLE NOT = 0
               ADD 1 TO WS-P-RCV
           END-IF
           IF PO-SUNSET-ADJ NOT = 0
               ADD 1 TO WS-P-SUN
           END-IF
           MOVE PO-RATE-START TO WS-E-RT
           MOVE PO-RATE-END   TO WS-E-RT2
           MOVE PO-TIER-ADJ   TO WS-E-A1
           MOVE PO-GUAR-ADJ   TO WS-E-A2
           MOVE PO-DEFERRED   TO WS-E-A3
           MOVE PO-RECEIVABLE TO WS-E-A4
           MOVE PO-NET        TO WS-E-A5
           STRING PO-ADVISOR-ID ' ' PO-PERIOD ' ' WS-E-RT ' '
                  WS-E-RT2 ' ' WS-E-A1 ' ' WS-E-A2 ' ' WS-E-A3 ' '
                  WS-E-A4 ' ' WS-E-A5 ' ' PO-PAY-DATE
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF PO-SUNSET-ADJ NOT = 0
               MOVE PO-SUNSET-ADJ TO WS-E-A1
               STRING '         SUNSET SPLIT ADJUSTMENT ' WS-E-A1
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE ADV-BR-051 FORGIVABLE NOTES
       4000-NOTES.
           MOVE 'FORGIVABLE NOTE DECISIONS IN TODAY''S RUN (ADVNOTE)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'NOTE ID    ADVISOR     PRINCIPAL INST     FORGIVEN '
                  '       BALANCE     RECEIVABLE DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 0 TO WS-SHOWN
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ NOTE-FILE INTO ADV-NOTE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND NT-RUN-ID(2:6) = RX-BUS-DATE(3:6)
                   PERFORM 4100-NOTE-LINE
               END-IF
           END-PERFORM
           IF WS-SHOWN = 0
               MOVE '   NONE - NO NOTE AMORTISED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       4100-NOTE-LINE.
           ADD 1 TO WS-SHOWN
           EVALUATE TRUE
               WHEN NT-TERMINATED
                   ADD 1 TO WS-N-TERM
                   MOVE 'TERMINATED - BALANCE RECEIVABLE'
                     TO WS-DECISION
               WHEN NT-FORGIVEN
                   ADD 1 TO WS-N-FULL
                   MOVE 'FULLY FORGIVEN' TO WS-DECISION
               WHEN OTHER
                   ADD 1 TO WS-N-INST
                   MOVE 'INSTALMENT FORGIVEN' TO WS-DECISION
           END-EVALUATE
           MOVE NT-PRINCIPAL    TO WS-E-A6
           MOVE NT-FORGIVEN-AMT TO WS-E-A5
           MOVE NT-BALANCE      TO WS-E-A1
           MOVE NT-RECEIVABLE   TO WS-E-A2
           STRING NT-NOTE-ID ' ' NT-ADVISOR-ID ' ' WS-E-A6 ' '
                  NT-FORGIVEN-CNT '/' NT-TERM-MONTHS ' ' WS-E-A5 ' '
                  WS-E-A1 ' ' WS-E-A2 ' ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       5000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-C-SAME TO RP-E-CNT
           STRING 'CLAWBACKS SAME PERIOD        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-CROSS TO RP-E-CNT
           STRING 'CLAWBACKS CROSS PERIOD       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-CLAW TO RP-E-AMT
           STRING 'CLAWBACK CREDIT TODAY        ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-NOCR TO RP-E-CNT
           STRING 'TRADES WITHOUT CREDIT        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-CNT TO RP-E-CNT
           MOVE WS-T-NETPAY TO RP-E-AMT
           STRING 'ADVISORS PAID TODAY          ' RP-E-CNT
                  '  NET ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-TIER TO RP-E-CNT
           STRING '  GRID TIER CROSSING         ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-GUAR TO RP-E-CNT
           STRING '  GUARANTEE TOP-UP           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-DEF TO RP-E-CNT
           STRING '  DEFERRAL APPLIED           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-RCV TO RP-E-CNT
           STRING '  ADVISOR RECEIVABLE         ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-SUN TO RP-E-CNT
           STRING '  SUNSET SPLIT               ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-N-INST TO RP-E-CNT
           STRING 'NOTES - INSTALMENT FORGIVEN  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-N-FULL TO RP-E-CNT
           STRING 'NOTES - FULLY FORGIVEN       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-N-TERM TO RP-E-CNT
           STRING 'NOTES - TERMINATED           ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           MOVE WS-FL-TOTAL TO RP-E-AMT
           STRING 'FEE-BASED CREDIT LOADED      ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-TL-TOTAL TO RP-E-AMT
           STRING 'TRAIL CREDIT LOADED          ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-AJ-TOTAL TO RP-E-AMT
           STRING 'ADJUSTMENT CREDIT LOADED     ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           STRING 'ADV REJECTS / EXCEPTIONS     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-C-SAME + WS-C-CROSS + WS-NOCR
                                + WS-P-CNT + WS-SHOWN + RJ-TODAY-CNT
           MOVE WS-T-NETPAY TO WS-CTL-AMOUNT.
      *> FEE-BASED PRODUCTION CREDIT LOAD OF THE BUSINESS DATE
       4500-FEELOAD.
           MOVE 'FEE-BASED PRODUCTION CREDIT LOAD (ADVB1200)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  PERIOD INVOICE          L ACCOUNT    '
                  'R  SPLIT PCT'
                  '    COLLECTED'
                  '       CREDIT  SRC   RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ FEEL-FILE INTO ADV-FEELOAD-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND FEEL-IN(1:2) NOT = 'HD'
                  AND FEEL-IN(1:2) NOT = 'TL'
                  AND FL-BUS-DATE = RX-BUS-DATE
                   MOVE FEEL-IN TO ADV-FEELOAD-REC
                   ADD 1 TO WS-FL-CNT
                   EVALUATE FL-RESULT
                       WHEN 'LOAD'
                           ADD 1 TO WS-FL-LOAD
                           ADD FL-CREDIT TO WS-FL-TOTAL
                       WHEN 'DUP'
                           ADD 1 TO WS-FL-DUP
                       WHEN OTHER
                           ADD 1 TO WS-FL-STALE
                   END-EVALUATE
                   MOVE FL-SPLIT-PCT TO WS-FL-E3
                   MOVE FL-COLLECTED TO WS-FL-E1
                   MOVE FL-CREDIT TO WS-FL-E2
                   STRING FL-ADVISOR-ID ' ' FL-PERIOD ' '
                          FL-INVOICE-ID ' ' FL-LEG-NO ' '
                          FL-ACCOUNT-NO ' ' FL-ROLE ' '
                          WS-FL-E3 ' ' WS-FL-E1 ' '
                          WS-FL-E2 '  ' FL-FEE-SOURCE '  '
                          FL-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-FL-CNT = 0
               MOVE '   NONE - NO FEE-BASED PRODUCTION LEG TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-FL-TOTAL TO WS-FL-E2
           STRING 'FEE LEGS ' WS-FL-CNT
                  '  LOADED ' WS-FL-LOAD
                  ' ' WS-FL-E2
                  '  ALREADY LOADED ' WS-FL-DUP
                  '  STALE ' WS-FL-STALE
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> TRAIL (12B-1) CREDIT LOAD OF THE BUSINESS DATE
       4600-TRAILLOAD.
           MOVE 'TRAIL CREDIT LOAD (ADVB1300)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  PERIOD RECEIPT          L ACCOUNT    '
                  'FUND         R  SPLIT PCT'
                  '     RECEIVED'
                  '       CREDIT  ALLOC RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRLL-FILE INTO ADV-TRAIL-LOAD-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND TRLL-IN(1:2) NOT = 'HD'
                  AND TRLL-IN(1:2) NOT = 'TL'
                  AND TL-BUS-DATE = RX-BUS-DATE
                   MOVE TRLL-IN TO ADV-TRAIL-LOAD-REC
                   ADD 1 TO WS-TL-CNT
                   EVALUATE TL-RESULT
                       WHEN 'LOAD'
                           ADD 1 TO WS-TL-LOAD
                           ADD TL-CREDIT TO WS-TL-TOTAL
                       WHEN 'DUP'
                           ADD 1 TO WS-TL-DUP
                       WHEN 'STALE'
                           ADD 1 TO WS-TL-STALE
                       WHEN OTHER
                           ADD 1 TO WS-TL-REJ
                   END-EVALUATE
                   MOVE TL-SPLIT-PCT TO WS-TL-E3
                   MOVE TL-RECEIVED TO WS-TL-E1
                   MOVE TL-CREDIT TO WS-TL-E2
                   STRING TL-ADVISOR-ID ' ' TL-PERIOD ' '
                          TL-RECEIPT-ID ' ' TL-LEG-NO ' '
                          TL-ACCOUNT-NO ' ' TL-FUND-ID ' '
                          TL-ROLE ' ' WS-TL-E3 ' '
                          WS-TL-E1 ' ' WS-TL-E2 '  '
                          TL-ALLOC ' ' TL-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-TL-CNT = 0
               MOVE '   NONE - NO TRAIL RECEIPT TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-TL-TOTAL TO WS-TL-E2
           STRING 'TRAIL LEGS ' WS-TL-CNT
                  '  LOADED ' WS-TL-LOAD
                  ' ' WS-TL-E2
                  '  ALREADY LOADED ' WS-TL-DUP
                  '  STALE ' WS-TL-STALE
                  '  REJECTED ' WS-TL-REJ
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> PRODUCTION ADJUSTMENTS OF THE BUSINESS DATE
       4700-ADJUST.
           MOVE 'PRODUCTION ADJUSTMENTS (ADVB1400)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  PERIOD ADJUSTMENT       '
                  '       AMOUNT  RSN  MAKER    '
                  'CHECKER  S RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ADJS-FILE INTO ADV-ADJUST-RES
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND ADJS-IN(1:2) NOT = 'HD'
                  AND ADJS-IN(1:2) NOT = 'TL'
                  AND AR-BUS-DATE = RX-BUS-DATE
                   MOVE ADJS-IN TO ADV-ADJUST-RES
                   ADD 1 TO WS-AJ-CNT
                   EVALUATE AR-RESULT
                       WHEN 'LOAD'
                           ADD 1 TO WS-AJ-LOAD
                           ADD AR-AMOUNT TO WS-AJ-TOTAL
                       WHEN 'DUP'
                           ADD 1 TO WS-AJ-DUP
                       WHEN 'PEND'
                           ADD 1 TO WS-AJ-PEND
                       WHEN OTHER
                           ADD 1 TO WS-AJ-OTHER
                   END-EVALUATE
                   MOVE AR-AMOUNT TO WS-AJ-E1
                   STRING AR-ADVISOR-ID ' ' AR-PERIOD ' '
                          AR-ADJUST-ID ' ' WS-AJ-E1 ' '
                          AR-REASON ' '
                          AR-MAKER ' ' AR-CHECKER ' '
                          AR-STATUS ' ' AR-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-AJ-CNT = 0
               MOVE '   NONE - NO PRODUCTION ADJUSTMENT TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-AJ-TOTAL TO WS-AJ-E1
           STRING 'ADJUSTMENTS ' WS-AJ-CNT
                  '  LOADED ' WS-AJ-LOAD
                  ' ' WS-AJ-E1
                  '  ALREADY LOADED ' WS-AJ-DUP
                  '  PENDING ' WS-AJ-PEND
                  '  STALE/REJECTED ' WS-AJ-OTHER
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> T12 ROLL OF THE BUSINESS DATE
       4800-T12ROLL.
           MOVE 'T12 ROLL (ADVB1500)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  PAYOUT AS-OF  AS-OF  '
                  '      OLD T12'
                  '        ADDED'
                  '      DROPPED'
                  '      NEW T12  RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ T12R-FILE INTO ADV-T12-ROLL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND T12R-IN(1:2) NOT = 'HD'
                  AND T12R-IN(1:2) NOT = 'TL'
                  AND T2-BUS-DATE = RX-BUS-DATE
                   MOVE T12R-IN TO ADV-T12-ROLL-REC
                   ADD 1 TO WS-T2-CNT
                   EVALUATE T2-RESULT
                       WHEN 'ROLL'
                           ADD 1 TO WS-T2-ROLL
                       WHEN 'KEEP'
                           ADD 1 TO WS-T2-KEEP
                       WHEN OTHER
                           ADD 1 TO WS-T2-DONE
                   END-EVALUATE
                   MOVE T2-OLD-T12 TO WS-T2-E1
                   MOVE T2-ADDED TO WS-T2-E2
                   MOVE T2-DROPPED TO WS-T2-E3
                   MOVE T2-NEW-T12 TO WS-T2-E4
                   STRING T2-ADVISOR-ID ' ' T2-PAY-PERIOD ' '
                          T2-ASOF-BEFORE ' ' T2-ASOF-AFTER ' '
                          WS-T2-E1 ' ' WS-T2-E2 ' '
                          WS-T2-E3 ' ' WS-T2-E4 '  '
                          T2-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-T2-CNT = 0
               MOVE '   NONE - NO T12 ROLL TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           STRING 'T12 ADVISORS ' WS-T2-CNT
                  '  ROLLED ' WS-T2-ROLL
                  '  KEPT ' WS-T2-KEEP
                  '  ALREADY ROLLED ' WS-T2-DONE
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> FEE-REFUND CLAWBACKS OF THE BUSINESS DATE
       4900-FEECLAW.
           MOVE 'FEE-REFUND CLAWBACK (ADVB4300)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  ACCOUNT    REFUND INVOICE   '
                  'ORIG INVOICE     PERIOD  LEG'
                  '       REFUND    CLAWBACK  RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ FRCL-FILE INTO ADV-FEE-CLAW-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND FRCL-IN(1:2) NOT = 'HD'
                  AND FRCL-IN(1:2) NOT = 'TL'
                  AND FC-BUS-DATE = RX-BUS-DATE
                   MOVE FRCL-IN TO ADV-FEE-CLAW-REC
                   ADD 1 TO WS-FC-CNT
                   EVALUATE FC-RESULT
                       WHEN 'LOAD'
                           ADD 1 TO WS-FC-LOAD
                           ADD FC-CREDIT TO WS-FC-TOTAL
                       WHEN 'DUP'
                           ADD 1 TO WS-FC-DUP
                       WHEN OTHER
                           ADD 1 TO WS-FC-OTHER
                   END-EVALUATE
                   MOVE FC-REFUND TO WS-FC-E1
                   MOVE FC-CREDIT TO WS-FC-E2
                   STRING FC-ADVISOR-ID ' ' FC-ACCOUNT-NO ' '
                          FC-REFUND-INV ' '
                          FC-ORIG-INV ' ' FC-PERIOD '   '
                          FC-LEG-NO ' '
                          WS-FC-E1 ' ' WS-FC-E2 '  '
                          FC-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-FC-CNT = 0
               MOVE '   NONE - NO FEE-REFUND CLAWBACK TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-FC-TOTAL TO WS-FC-E1
           STRING 'FEE REFUND CLAWBACKS ' WS-FC-CNT
                  '  LOADED ' WS-FC-LOAD
                  ' ' WS-FC-E1
                  '  ALREADY LOADED ' WS-FC-DUP
                  '  NORG/STALE/REJECTED ' WS-FC-OTHER
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> PAYROLL FILE OF THE BUSINESS DATE
       4950-PAYFILE.
           MOVE 'PAYOUT FILE TO PAYROLL (ADVB7100)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  BRANCH PERIOD PAY DATE '
                  '         NET    DEFERRED RECEIVABLE'
                  '   NOTE FORG     TAXABLE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PAYF-FILE INTO ADV-PAYFILE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PAYF-IN(1:2) NOT = 'HD'
                  AND PAYF-IN(1:2) NOT = 'TL'
                  AND PF-BUS-DATE = RX-BUS-DATE
                   MOVE PAYF-IN TO ADV-PAYFILE-REC
                   ADD 1 TO WS-PF-CNT
                   ADD PF-NET TO WS-PF-NET
                   ADD PF-TAXABLE TO WS-PF-TAX
                   MOVE PF-NET TO WS-PF-E1
                   MOVE PF-TAXABLE TO WS-PF-E2
                   STRING PF-ADVISOR-ID ' ' PF-BRANCH ' '
                          PF-PERIOD ' ' PF-PAY-DATE ' '
                          WS-PF-E1 ' ' WS-PF-E2
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-PF-CNT = 0
               MOVE '   NONE - NO PAYROLL FILE DETAIL TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-PF-NET TO WS-PF-E1
           MOVE WS-PF-TAX TO WS-PF-E2
           STRING 'PAYROLL RECORDS ' WS-PF-CNT
                  '  NET ' WS-PF-E1
                  '  TAXABLE ' WS-PF-E2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> DEFERRED COMPENSATION AND VESTING
       4970-DEFERRAL.
           MOVE 'DEFERRAL AND VESTING (ADVB5100)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  PLAN  DEFERRED BALANCE'
                  '  VEST DATE  TERM DATE  RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ DEFC-FILE INTO ADV-DEFERRAL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND DEFC-IN(1:2) NOT = 'HD'
                  AND DEFC-IN(1:2) NOT = 'TL'
                  AND DF-BUS-DATE = RX-BUS-DATE
                   MOVE DEFC-IN TO ADV-DEFERRAL-REC
                   ADD 1 TO WS-DF-CNT
                   ADD DF-DEFERRED TO WS-DF-TOTAL
                   EVALUATE DF-RESULT
                       WHEN 'VEST' ADD 1 TO WS-DF-VEST
                       WHEN 'TERM' ADD 1 TO WS-DF-TERM
                       WHEN OTHER  ADD 1 TO WS-DF-UNVS
                   END-EVALUATE
                   MOVE DF-DEFERRED TO WS-DF-E1
                   STRING DF-ADVISOR-ID ' ' DF-PLAN-YEAR ' '
                          WS-DF-E1 '  ' DF-VEST-DATE '  '
                          DF-TERM-DATE '  ' DF-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-DF-CNT = 0
               MOVE '   NONE - NO DEFERRED COMPENSATION'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-DF-TOTAL TO WS-DF-E1
           STRING 'DEFERRAL BALANCES ' WS-DF-CNT
                  ' ' WS-DF-E1
                  '  UNVESTED ' WS-DF-UNVS
                  '  VESTED ' WS-DF-VEST
                  '  TERMINATED ' WS-DF-TERM
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> ADVISOR RECEIVABLE RECOVERY
       4980-RECEIVABLE.
           MOVE 'ADVISOR RECEIVABLE (ADVB4200)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  ORIGIN  AS-OF   RECEIVABLE'
                  '   INSTALMENT    RECOVERED    REMAINING'
                  '  MTH RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ RECV-FILE INTO ADV-RECEIVABLE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND RECV-IN(1:2) NOT = 'HD'
                  AND RECV-IN(1:2) NOT = 'TL'
                  AND RV-BUS-DATE = RX-BUS-DATE
                   MOVE RECV-IN TO ADV-RECEIVABLE-REC
                   ADD 1 TO WS-RV-CNT
                   ADD RV-REMAINING TO WS-RV-REM
                   EVALUATE RV-RESULT
                       WHEN 'NEW'  ADD 1 TO WS-RV-NEW
                       WHEN 'RECV' ADD 1 TO WS-RV-RECV
                       WHEN OTHER  ADD 1 TO WS-RV-DONE
                   END-EVALUATE
                   MOVE RV-RECEIVABLE TO WS-RV-E1
                   MOVE RV-REMAINING TO WS-RV-E2
                   STRING RV-ADVISOR-ID ' ' RV-ORIG-PERIOD ' '
                          RV-ASOF-PERIOD ' ' WS-RV-E1 ' '
                          WS-RV-E2 '  ' RV-MONTHS ' '
                          RV-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-RV-CNT = 0
               MOVE '   NONE - NO ADVISOR RECEIVABLE'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-RV-REM TO WS-RV-E1
           STRING 'RECEIVABLES ' WS-RV-CNT
                  '  REMAINING ' WS-RV-E1
                  '  NEW ' WS-RV-NEW
                  '  RECOVERING ' WS-RV-RECV
                  '  RECOVERED ' WS-RV-DONE
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.

      *> PAYOUT GRID LOOKUP
       4990-GRID-LOOKUP.
           MOVE 'PAYOUT GRID LOOKUP (ADVU3100)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  GRID        T12'
                  '            FLOOR     RATE TIER RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ GLKP-FILE INTO ADV-GRID-LOOKUP-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND GLKP-IN(1:2) NOT = 'HD'
                  AND GLKP-IN(1:2) NOT = 'TL'
                  AND GL-BUS-DATE = RX-BUS-DATE
                   MOVE GLKP-IN TO ADV-GRID-LOOKUP-REC
                   ADD 1 TO WS-GL-CNT
                   IF GL-RESULT = 'RATE'
                       ADD 1 TO WS-GL-RATE
                   ELSE
                       ADD 1 TO WS-GL-NOGD
                   END-IF
                   MOVE GL-T12 TO WS-GL-E1
                   MOVE GL-RATE TO WS-GL-E2
                   STRING GL-ADVISOR-ID ' ' GL-GRID-ID ' '
                          WS-GL-E1 ' ' WS-GL-E2 ' '
                          GL-TIER ' ' GL-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-GL-CNT = 0
               MOVE '   NONE - NO GRID LOOKUP'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           STRING 'GRID LOOKUPS ' WS-GL-CNT
                  '  RATE ' WS-GL-RATE
                  '  NO GRID ' WS-GL-NOGD
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.

      *> DISCOUNT AND SMALL-TICKET HAIRCUT
       4995-HAIRCUT.
           MOVE 'DISCOUNT AND SMALL-TICKET HAIRCUT (ADVU3300)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  TRADE                LEG SRC '
                  'GRID RATE  RATE  RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ HAIR-FILE INTO ADV-HAIRCUT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND HAIR-IN(1:2) NOT = 'HD'
                  AND HAIR-IN(1:2) NOT = 'TL'
                  AND HC-BUS-DATE = RX-BUS-DATE
                   MOVE HAIR-IN TO ADV-HAIRCUT-REC
                   ADD 1 TO WS-HC-CNT
                   EVALUATE HC-RESULT
                       WHEN 'GRID' ADD 1 TO WS-HC-GRID
                       WHEN 'SMLL' ADD 1 TO WS-HC-SMLL
                       WHEN 'HAIR' ADD 1 TO WS-HC-HAIR
                       WHEN OTHER  ADD 1 TO WS-HC-NOGD
                   END-EVALUATE
                   MOVE HC-GRID-RATE TO WS-HC-E1
                   MOVE HC-RATE TO WS-HC-E2
                   STRING HC-ADVISOR-ID ' ' HC-TRADE-ID ' '
                          HC-LEG-NO ' ' HC-SOURCE ' '
                          WS-HC-E1 ' ' WS-HC-E2 ' '
                          HC-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-HC-CNT = 0
               MOVE '   NONE - NO HAIRCUT LEGS'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           STRING 'HAIRCUT LEGS ' WS-HC-CNT
                  '  GRID ' WS-HC-GRID
                  '  SMALL ' WS-HC-SMLL
                  '  HAIRCUT ' WS-HC-HAIR
                  '  NO GRID ' WS-HC-NOGD
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.

      *> FEE-BASED PLATFORM CHARGE
       4996-PLATFORM.
           MOVE 'FEE-BASED PLATFORM CHARGE (ADVU3400)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  ACCOUNT    INVOICE'
                  '          PLATFORM        NET     RATE'
                  '   PAYOUT RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PCGR-FILE INTO ADV-PLATFORM-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PCGR-IN(1:2) NOT = 'HD'
                  AND PCGR-IN(1:2) NOT = 'TL'
                  AND PC-BUS-DATE = RX-BUS-DATE
                   MOVE PCGR-IN TO ADV-PLATFORM-REC
                   ADD 1 TO WS-PC-CNT
                   EVALUATE PC-RESULT
                       WHEN 'PLAT' ADD 1 TO WS-PC-PLAT
                       WHEN 'NOAU' ADD 1 TO WS-PC-NOAU
                       WHEN OTHER  ADD 1 TO WS-PC-NOGD
                   END-EVALUATE
                   MOVE PC-PLATFORM TO WS-PC-E1
                   MOVE PC-NET TO WS-PC-E2
                   MOVE PC-RATE TO WS-PC-E3
                   STRING PC-ADVISOR-ID ' ' PC-ACCOUNT-NO ' '
                          PC-INVOICE-ID ' ' WS-PC-E1 ' '
                          WS-PC-E2 ' ' WS-PC-E3 ' '
                          PC-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-PC-CNT = 0
               MOVE '   NONE - NO PLATFORM CHARGE'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           STRING 'PLATFORM LEGS ' WS-PC-CNT
                  '  PLAT ' WS-PC-PLAT
                  '  NO AUM ' WS-PC-NOAU
                  '  NO GRID ' WS-PC-NOGD
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.

      *> BONUS CALCULATION
       4997-BONUS.
           MOVE 'BONUS CALCULATION (ADVB3500)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  YEARS  GRID RATE'
                  '  SERVICE   ADJUSTED  GROWTH  RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ BONS-FILE INTO ADV-BONUS-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND BONS-IN(1:2) NOT = 'HD'
                  AND BONS-IN(1:2) NOT = 'TL'
                  AND BN-BUS-DATE = RX-BUS-DATE
                   MOVE BONS-IN TO ADV-BONUS-REC
                   ADD 1 TO WS-BN-CNT
                   EVALUATE BN-RESULT
                       WHEN 'SERV' ADD 1 TO WS-BN-SERV
                       WHEN 'NONE' ADD 1 TO WS-BN-NONE
                       WHEN OTHER  ADD 1 TO WS-BN-NOGD
                   END-EVALUATE
                   MOVE BN-GRID-RATE TO WS-BN-E1
                   MOVE BN-ADJ-RATE TO WS-BN-E2
                   STRING BN-ADVISOR-ID '    '
                          BN-SERVICE-YEARS '   '
                          WS-BN-E1 '  ' WS-BN-E2 '  '
                          BN-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-BN-CNT = 0
               MOVE '   NONE - NO BONUS CALCULATION'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           STRING 'BONUS ROWS ' WS-BN-CNT
                  '  NONE ' WS-BN-NONE
                  '  SERVICE ' WS-BN-SERV
                  '  NO GRID ' WS-BN-NOGD
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
