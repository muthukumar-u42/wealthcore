      *================================================================*
      * PRTB3200 - MODEL DRIFT AND REBALANCE QUEUE                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPRTDRFT STEP PD010 (21:34 ET, AFTER JPRTPERF). FOR EVERY  *
      * ACTIVE ACCOUNT-MODEL ASSIGNMENT:                               *
      *  ACCOUNT MUST BE ADVISORY (AD) AND THE MODEL ACTIVE, ELSE      *
      *   PRT-BR-021 RC 4 AND NO DRIFT ROW.                            *
      *  TODAY'S ACCTVAL ROW GIVES THE BUCKET VALUES: EQ (EQ/ET/MF),   *
      *   FI (CB/TS) CLEAN MV, CA = CASH + SWEEP - MARGIN DEBIT. NO    *
      *   ROW OR AV <= 0 -> NO-VALUE (RC 8).                           *
      *  PRT-BR-020 DRIFT = ACTUAL WEIGHT - TARGET (POINTS); OUT OF    *
      *   BAND WHEN |DRIFT| > BAND-ABS OR |DRIFT| / TARGET > BAND-REL. *
      *  PRT-BR-030 TARGET TRADE = TARGET X AV - ACTUAL (BEFORE THE    *
      *   CASH RESERVE AND MINIMUM TRADE OF THE PROPOSAL STEP).        *
      *  PRT-BR-021 ANY BUCKET OUT OF BAND: AV >= MODEL MINIMUM ->     *
      *   QUEUED, ELSE BELOWMIN; A PENDING CASH FLOW (ACH NOT YET      *
      *   POSTED) DEFERS THE ACCOUNT TO THE DAY AFTER IT SETTLES.      *
      * OUTPUT: WCx.PRT.DRIFT.KSDS (ONE ROW PER ACCOUNT AND DATE) AND  *
      *   THE DRIFT FILE TO ORD (QUEUED ACCOUNTS, HDR/TRL FRAMED, FILE *
      *   ID PRTDRIFT) WCx.PRT.JPRTDRFT.DRIFT(+1).                     *
      * RESTART: RE-RUNNABLE (TODAY'S DRIFT ROWS REWRITTEN, NEW FILE). *
      * READ : PRTAMDL, PRTMODL, PRTAVAL, ACCOUNT   I-O: PRTDRFT       *
      * RULES: PRT-BR-020, PRT-BR-021, PRT-BR-030                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. PRTB3200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT AMDL-FILE    ASSIGN TO PRTAMDL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS MAF-KEY FILE STATUS IS WS-FS-MA.
           SELECT MODL-FILE    ASSIGN TO PRTMODL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS MDF-KEY FILE STATUS IS WS-FS-MD.
           SELECT AVAL-FILE    ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT ACCT-FILE    ASSIGN TO ACCOUNT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT DRFT-FILE    ASSIGN TO PRTDRFT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS DRF-KEY FILE STATUS IS WS-FS-DR.
           SELECT DRIFT-OUT    ASSIGN TO DRIFTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  AMDL-FILE.
       01  MAF-REC.
           05  MAF-KEY                  PIC X(10).
           05  FILLER                   PIC X(70).
       FD  MODL-FILE.
       01  MDF-REC.
           05  MDF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  DRFT-FILE.
       01  DRF-REC.
           05  DRF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  DRIFT-OUT RECORDING MODE F.
       01  DRIFT-OUT-REC                PIC X(300).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY PRTCAMDL.
       COPY PRTCMODL.
       COPY PRTCAVAL.
       COPY CLICACCT.
       COPY PRTCDRFT.
       01  WS-FS-MA                     PIC X(2).
       01  WS-FS-MD                     PIC X(2).
       01  WS-FS-AV                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-DR                     PIC X(2).
       01  WS-MA-EOF                    PIC X(1) VALUE 'N'.
       01  BX                           PIC 9(1) COMP.
       01  TX                           PIC 9(1) COMP.
       01  WS-ABS-DRIFT                 PIC S9(3)V9(4) COMP-3.
       01  WS-BAND-ABS                  PIC S9(3)V99 COMP-3.
       01  WS-BAND-REL                  PIC S9(3)V99 COMP-3.
       01  WS-MIN-VALUE                 PIC S9(11)V99 COMP-3.
       01  WS-BKT-NAMES                 PIC X(6) VALUE 'EQFICA'.
       01  WS-DF-CNT                    PIC 9(9) VALUE 0.
       01  WS-DF-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-E-PCT                     PIC -(3)9.9999.
       01  WS-E-AMT                     PIC -(12)9.99.
       01  WS-CNT.
           05  WS-ASSIGNED              PIC 9(7) VALUE 0.
           05  WS-INBAND                PIC 9(7) VALUE 0.
           05  WS-QUEUED                PIC 9(7) VALUE 0.
           05  WS-BELOW                 PIC 9(7) VALUE 0.
           05  WS-DEFER                 PIC 9(7) VALUE 0.
           05  WS-NOVAL                 PIC 9(7) VALUE 0.
           05  WS-SKIP                  PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'PRTB3200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT AMDL-FILE MODL-FILE AVAL-FILE ACCT-FILE
           OPEN I-O DRFT-FILE
           OPEN OUTPUT DRIFT-OUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MA NOT = '00' OR WS-FS-MD NOT = '00'
              OR WS-FS-AV NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-DR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PRTB3200 FILES' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-MA-EOF = 'Y'
               READ AMDL-FILE INTO PRT-ACCTMDL-REC
                   AT END MOVE 'Y' TO WS-MA-EOF
               END-READ
               IF WS-MA-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF MA-ACTIVE
                       PERFORM 1000-ONE-ACCOUNT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'PRTB3200 MODELLED ' WS-ASSIGNED ' IN BAND '
                   WS-INBAND ' QUEUED ' WS-QUEUED ' BELOW MIN '
                   WS-BELOW ' DEFERRED ' WS-DEFER ' NO VALUE '
                   WS-NOVAL ' SKIPPED ' WS-SKIP
           MOVE WS-QUEUED TO WS-CTL-COUNT
           MOVE WS-DF-HASH TO WS-CTL-AMOUNT
           CLOSE AMDL-FILE MODL-FILE AVAL-FILE ACCT-FILE DRFT-FILE
                 DRIFT-OUT REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-ONE-ACCOUNT.
           MOVE MA-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-AC NOT = '00' OR NOT AC-ADVISORY
               MOVE 'MODEL ON A NON-ADVISORY ACCOUNT - NO DRIFT'
                 TO ER-MESSAGE
               MOVE 'AC-ACCT-TYPE' TO ER-FIELD-NAME
               MOVE AC-ACCT-TYPE TO ER-FIELD-VALUE
               IF WS-FS-AC NOT = '00'
                   MOVE 'ACCOUNT NOT ON FILE - NO DRIFT' TO ER-MESSAGE
                   MOVE SPACES TO ER-FIELD-VALUE
               END-IF
               PERFORM 1900-SKIP
               EXIT PARAGRAPH
           END-IF
           MOVE MA-MODEL-ID TO MDF-KEY
           READ MODL-FILE INTO PRT-MODEL-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-MD NOT = '00' OR NOT MD-ACTIVE
               MOVE 'MODEL MISSING OR INACTIVE - NO DRIFT' TO ER-MESSAGE
               MOVE 'MA-MODEL-ID' TO ER-FIELD-NAME
               MOVE MA-MODEL-ID TO ER-FIELD-VALUE
               PERFORM 1900-SKIP
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-ASSIGNED
           INITIALIZE PRT-DRIFT-REC
           MOVE MA-ACCOUNT-NO TO DR-ACCOUNT-NO
           MOVE RX-BUS-DATE   TO DR-DATE
           MOVE MA-MODEL-ID   TO DR-MODEL-ID
           MOVE MA-ACCOUNT-NO TO AVF-KEY(1:10)
           MOVE RX-BUS-DATE   TO AVF-KEY(11:8)
           READ AVAL-FILE INTO PRT-ACCTVAL-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-AV NOT = '00' OR AV-ACCT-VALUE NOT > 0
               MOVE 'NO-VALUE' TO DR-DECISION
               ADD 1 TO WS-NOVAL
               MOVE 'PRT-BR-021' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE MA-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'AV-ACCT-VALUE' TO ER-FIELD-NAME
               MOVE SPACES TO ER-FIELD-VALUE
               MOVE 'NO POSITIVE ACCOUNT VALUE TODAY - DRIFT NOT RUN'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           ELSE
               PERFORM 2000-DRIFT
           END-IF
           PERFORM 5000-SAVE.
       1900-SKIP.
           ADD 1 TO WS-SKIP
           MOVE 'PRT-BR-021' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE MA-ACCOUNT-NO TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT.
      *> RULE PRT-BR-020 DRIFT AND BANDS PER ASSET-CLASS BUCKET
       2000-DRIFT.
           MOVE AV-ACCT-VALUE TO DR-ACCT-VALUE
           MOVE AV-PENDING-FLOW TO DR-PENDING-FLOW
           PERFORM VARYING BX FROM 1 BY 1 UNTIL BX > 3
               MOVE WS-BKT-NAMES(BX * 2 - 1:2) TO DR-BKT-ID(BX)
               EVALUATE BX
                   WHEN 1 MOVE AV-EQ-MV TO DR-BKT-MV(BX)
                   WHEN 2 MOVE AV-FI-MV TO DR-BKT-MV(BX)
                   WHEN 3 COMPUTE DR-BKT-MV(BX) = AV-CASH + AV-SWEEP
                                               - AV-MARGIN-DEBIT
               END-EVALUATE
               MOVE 0 TO DR-TGT-PCT(BX)
               MOVE 5.00 TO WS-BAND-ABS
               MOVE 25.00 TO WS-BAND-REL
               PERFORM VARYING TX FROM 1 BY 1
                       UNTIL TX > MD-TARGET-CNT OR TX > 3
                   IF MD-TGT-BUCKET(TX) = DR-BKT-ID(BX)
                       MOVE MD-TGT-PCT(TX) TO DR-TGT-PCT(BX)
                       IF MD-BAND-ABS(TX) > 0
                           MOVE MD-BAND-ABS(TX) TO WS-BAND-ABS
                       END-IF
                       IF MD-BAND-REL(TX) > 0
                           MOVE MD-BAND-REL(TX) TO WS-BAND-REL
                       END-IF
                   END-IF
               END-PERFORM
               MOVE WS-BAND-ABS TO DR-BAND-ABS(BX)
               MOVE WS-BAND-REL TO DR-BAND-REL(BX)
               COMPUTE DR-ACT-PCT(BX) ROUNDED =
                   DR-BKT-MV(BX) * 100 / AV-ACCT-VALUE
               COMPUTE DR-DRIFT-PTS(BX) =
                   DR-ACT-PCT(BX) - DR-TGT-PCT(BX)
               MOVE DR-DRIFT-PTS(BX) TO WS-ABS-DRIFT
               IF WS-ABS-DRIFT < 0
                   COMPUTE WS-ABS-DRIFT = 0 - WS-ABS-DRIFT
               END-IF
               MOVE 0 TO DR-REL-PCT(BX)
               IF DR-TGT-PCT(BX) > 0
                   COMPUTE DR-REL-PCT(BX) ROUNDED =
                       WS-ABS-DRIFT * 100 / DR-TGT-PCT(BX)
               END-IF
               MOVE 'N' TO DR-OUT-FLAG(BX)
               IF WS-ABS-DRIFT > WS-BAND-ABS
                  OR (DR-TGT-PCT(BX) > 0
                      AND DR-REL-PCT(BX) > WS-BAND-REL)
                   MOVE 'Y' TO DR-OUT-FLAG(BX)
                   ADD 1 TO DR-OUT-CNT
               END-IF
      *> RULE PRT-BR-030 TARGET TRADE = TARGET X AV - ACTUAL
               COMPUTE DR-TRADE-AMT(BX) ROUNDED =
                   DR-TGT-PCT(BX) * AV-ACCT-VALUE / 100
                   - DR-BKT-MV(BX)
           END-PERFORM
           PERFORM 3000-DECIDE.
      *> RULE PRT-BR-021 REBALANCE QUEUE
       3000-DECIDE.
           MOVE MD-MIN-VALUE TO WS-MIN-VALUE
           IF WS-MIN-VALUE NOT > 0
               MOVE 25000.00 TO WS-MIN-VALUE
           END-IF
           EVALUATE TRUE
               WHEN DR-OUT-CNT = 0
                   MOVE 'IN-BAND ' TO DR-DECISION
                   ADD 1 TO WS-INBAND
               WHEN DR-ACCT-VALUE < WS-MIN-VALUE
                   MOVE 'BELOWMIN' TO DR-DECISION
                   ADD 1 TO WS-BELOW
               WHEN DR-PENDING-FLOW NOT = 0
                   MOVE 'DEFERRED' TO DR-DECISION
                   ADD 1 TO WS-DEFER
               WHEN OTHER
                   MOVE 'QUEUED  ' TO DR-DECISION
                   ADD 1 TO WS-QUEUED
           END-EVALUATE.
       5000-SAVE.
           MOVE RX-RUN-ID TO DR-RUN-ID
           MOVE DR-KEY TO DRF-KEY
           READ DRFT-FILE
               INVALID KEY CONTINUE
           END-READ
           MOVE PRT-DRIFT-REC TO DRF-REC
           IF WS-FS-DR = '00'
               REWRITE DRF-REC
           ELSE
               WRITE DRF-REC
           END-IF
           IF WS-FS-DR NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON PRTDRFT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT
           IF DR-QUEUED
               MOVE PRT-DRIFT-REC TO DRIFT-OUT-REC
               WRITE DRIFT-OUT-REC
               ADD 1 TO WS-DF-CNT
               ADD DR-ACCT-VALUE TO WS-DF-HASH
           END-IF
           MOVE DR-ACCT-VALUE TO WS-E-AMT
           DISPLAY 'PRTB3200 ' DR-ACCOUNT-NO ' ' DR-MODEL-ID ' AV '
                   WS-E-AMT ' OUT ' DR-OUT-CNT ' ' DR-DECISION.
       8100-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'PRTDRIFT'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO DRIFT-OUT-REC
           WRITE DRIFT-OUT-REC.
       8200-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'PRTDRIFT'    TO FH-CTL-FILE-ID
           MOVE WS-DF-CNT     TO FH-CTL-COUNT
           MOVE WS-DF-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO DRIFT-OUT-REC
           WRITE DRIFT-OUT-REC.
       COPY WCPSTD.
