      *================================================================*
      * FEEB7100 - FEE-BASED PRODUCTION CREDIT TO ADV                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEPROD STEP FP010, DAILY AFTER THE FEE COLLECTION RUNS.  *
      * ADV-BR-011: FEE-BASED CREDIT = COLLECTED ADVISORY FEE, ON      *
      * COLLECTION (NOT ON BILLING), ALLOCATED BY THE ACCOUNT'S SPLIT  *
      * AGREEMENT.                                                     *
      * INPUTS, THE CURRENT COPIES OF THE COLLECTION RESULTS:          *
      *   WCL.FEE.COLLCUR (FEEB3100): CL-RESULT PAID, COLLECTED FROM   *
      *     THE BILLED ACCOUNT;                                        *
      *   WCL.FEE.PAYRCUR (FEEB3200): PR-RESULT PPAY, COLLECTED FROM   *
      *     THE DESIGNATED PAYING ACCOUNT.                             *
      * ONLY RECORDS OF THE BUSINESS DATE (CL-BUS-DATE / PR-BUS-DATE)  *
      * ARE TAKEN, SO A STALE CURRENT COPY IS NOT EXTRACTED AGAIN.     *
      * SPLIT AGREEMENT: WCL.ADV.SPLIT.KSDS BY THE BILLED ACCOUNT'S    *
      * REP CODE, ACTIVE AND IN FORCE ON THE BUSINESS DATE (LATEST     *
      * EFFECTIVE FROM), LIKE TRD-BR-040. NO AGREEMENT: 100% TO THE    *
      * ACCOUNT'S PRIMARY ADVISOR (FP-RESULT DFLT).                    *
      * ALLOCATION (TRD-BR-041): NON-PRIMARY LEGS ROUNDED HALF-UP,     *
      * THE PRIMARY LEG TAKES THE RESIDUAL CENT.                       *
      * ONE FP RECORD (FEECPROD) PER LEG TO FPRAW AND WCL.FEE.PRODCUR  *
      * (FEE DECISION REPORT), FRAMED HD/TL (COUNT AND CREDIT HASH).   *
      * REJECTS: COLLECTED INVOICE OF AN UNKNOWN ACCOUNT (SEV 4),      *
      *   SPLIT LEGS NOT SUMMING TO 100% (SEV 4), COLLECTED AMOUNT     *
      *   NOT POSITIVE (SEV 4).                                        *
      * REFUNDS (FEEB3300) ARE NOT CREDITED HERE: THE REFUND CLAWBACK  *
      *   IS ADV-BR-042 (ADVB CLAWBACK RUN).                           *
      * RULES : ADV-BR-011, TRD-BR-040, TRD-BR-041                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB7100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT COLL-FILE    ASSIGN TO COLLIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-CL.
           SELECT PAYR-FILE    ASSIGN TO PAYRIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-PR.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT SPLIT-FILE   ASSIGN TO ADVSPLT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS SPF-KEY FILE STATUS IS WS-FS-SP.
           SELECT RAW-FILE     ASSIGN TO FPRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO PRODCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  COLL-FILE RECORDING MODE F.
       01  COLL-IN                      PIC X(150).
       FD  PAYR-FILE RECORDING MODE F.
       01  PAYR-IN                      PIC X(150).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  SPLIT-FILE.
       01  SPF-REC.
           05  SPF-KEY                  PIC X(16).
           05  FILLER                   PIC X(184).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(200).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY FEECCOLL.
       COPY FEECPAYR.
       COPY ADVCSPLT.
       COPY FEECPROD.
       01  WS-FS-CL                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-SP                     PIC X(2).
       01  WS-IN-EOF                       PIC X(1) VALUE 'N'.
       01  WS-FOUND                     PIC X(1) VALUE 'N'.
       01  WS-BEST-SPLIT                PIC X(200).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-PRIMARY                   PIC S9(4) COMP.
       01  WS-LEG-CNT                   PIC S9(4) COMP.
       01  WS-PCT-SUM                   PIC S9(5)V9(4) COMP-3.
       01  WS-OTHERS                    PIC S9(13)V99 COMP-3.
       01  WS-LEG-AMT                   PIC S9(13)V99 COMP-3.
       01  WS-LEG-PROD                  PIC S9(13)V99 COMP-3.
       01  WS-LEG-ADV                   PIC X(8).
       01  WS-LEG-ROLE                  PIC X(1).
       01  WS-LEG-PCT                   PIC S9(3)V9(4) COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
      *    COLLECTION BEING ALLOCATED
       01  WS-IN.
           05  WI-ACCOUNT-NO            PIC X(10).
           05  WI-PERIOD                PIC X(6).
           05  WI-BILL-TYPE             PIC X(1).
           05  WI-INVOICE-ID            PIC X(16).
           05  WI-HOUSEHOLD-ID          PIC X(10).
           05  WI-AMOUNT                PIC S9(13)V99 COMP-3.
           05  WI-SOURCE                PIC X(4).
       01  WS-CNT.
           05  WS-C-COLL                PIC 9(7) VALUE 0.
           05  WS-C-PAYR                PIC 9(7) VALUE 0.
           05  WS-C-LEGS                PIC 9(7) VALUE 0.
           05  WS-C-DFLT                PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-COLL                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-PAYR                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-CREDIT              PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB7100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT COLL-FILE PAYR-FILE ACCT-FILE SPLIT-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00' OR WS-FS-SP NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT/ADVSPLT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           IF WS-FS-CL = '00' OR WS-FS-CL = '97'
               MOVE 'N' TO WS-IN-EOF
               PERFORM UNTIL WS-IN-EOF = 'Y'
                   READ COLL-FILE INTO COLL-IN
                       AT END MOVE 'Y' TO WS-IN-EOF
                   END-READ
                   IF WS-IN-EOF NOT = 'Y'
                      AND COLL-IN(1:2) NOT = 'HD'
                      AND COLL-IN(1:2) NOT = 'TL'
                       ADD 1 TO WS-READ-CNT
                       MOVE COLL-IN TO FEE-COLLECT-REC
                       IF CL-RESULT = 'PAID'
                          AND CL-BUS-DATE = RX-BUS-DATE
                           INITIALIZE WS-IN
                           MOVE CL-ACCOUNT-NO   TO WI-ACCOUNT-NO
                           MOVE CL-PERIOD       TO WI-PERIOD
                           MOVE CL-BILL-TYPE    TO WI-BILL-TYPE
                           MOVE CL-INVOICE-ID   TO WI-INVOICE-ID
                           MOVE CL-HOUSEHOLD-ID TO WI-HOUSEHOLD-ID
                           MOVE CL-AMOUNT       TO WI-AMOUNT
                           MOVE 'COLL'          TO WI-SOURCE
                           ADD 1 TO WS-C-COLL
                           ADD CL-AMOUNT TO WS-T-COLL
                           PERFORM 2000-ALLOCATE
                       END-IF
                   END-IF
               END-PERFORM
           END-IF
           IF WS-FS-PR = '00' OR WS-FS-PR = '97'
               MOVE 'N' TO WS-IN-EOF
               PERFORM UNTIL WS-IN-EOF = 'Y'
                   READ PAYR-FILE INTO PAYR-IN
                       AT END MOVE 'Y' TO WS-IN-EOF
                   END-READ
                   IF WS-IN-EOF NOT = 'Y'
                      AND PAYR-IN(1:2) NOT = 'HD'
                      AND PAYR-IN(1:2) NOT = 'TL'
                       ADD 1 TO WS-READ-CNT
                       MOVE PAYR-IN TO FEE-PAYRES-REC
                       IF PR-RESULT = 'PPAY'
                          AND PR-BUS-DATE = RX-BUS-DATE
                           INITIALIZE WS-IN
                           MOVE PR-ACCOUNT-NO   TO WI-ACCOUNT-NO
                           MOVE PR-PERIOD       TO WI-PERIOD
                           MOVE PR-BILL-TYPE    TO WI-BILL-TYPE
                           MOVE PR-INVOICE-ID   TO WI-INVOICE-ID
                           MOVE PR-AMOUNT       TO WI-AMOUNT
                           MOVE 'PAYR'          TO WI-SOURCE
                           ADD 1 TO WS-C-PAYR
                           ADD PR-AMOUNT TO WS-T-PAYR
                           PERFORM 2000-ALLOCATE
                       END-IF
                   END-IF
               END-PERFORM
           END-IF
           PERFORM 8200-TRAILER
           MOVE WS-T-CREDIT TO WS-ED-AMT
           DISPLAY 'FEEB7100 FEE PRODUCTION ' RX-BUS-DATE
                   ' COLLECTED BY ACCOUNT ' WS-C-COLL
                   ' BY PAYING ACCOUNT ' WS-C-PAYR
           DISPLAY 'FEEB7100 CREDIT LEGS ' WS-C-LEGS
                   ' DEFAULT TO PRIMARY ADVISOR ' WS-C-DFLT
                   ' REJECTED ' WS-C-REJ
           DISPLAY 'FEEB7100 FEE-BASED CREDIT ' WS-ED-AMT
           CLOSE COLL-FILE PAYR-FILE ACCT-FILE SPLIT-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-CREDIT TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE ADV-BR-011 COLLECTED FEE ALLOCATED BY THE SPLIT AGREEMENT
       2000-ALLOCATE.
           IF WI-AMOUNT NOT > 0
               ADD 1 TO WS-C-REJ
               MOVE 'ADV-BR-011' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE WI-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'AMOUNT' TO ER-FIELD-NAME
               MOVE 'COLLECTED FEE NOT POSITIVE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE WI-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   ADD 1 TO WS-C-REJ
                   MOVE 'ADV-BR-011' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE WI-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'COLLECTED FEE OF AN UNKNOWN ACCOUNT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           IF WI-HOUSEHOLD-ID = SPACES
               MOVE AC-HOUSEHOLD-ID TO WI-HOUSEHOLD-ID
           END-IF
           PERFORM 3000-FIND-SPLIT
           IF WS-FOUND = 'Y'
               MOVE WS-BEST-SPLIT TO ADV-SPLIT-REC
               MOVE SA-LEG-CNT TO WS-LEG-CNT
               MOVE 0 TO WS-PCT-SUM
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-LEG-CNT OR WS-I > 4
                   ADD SA-LEG-PCT(WS-I) TO WS-PCT-SUM
               END-PERFORM
               IF WS-PCT-SUM NOT = 100
                   ADD 1 TO WS-C-REJ
                   MOVE 'TRD-BR-041' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE WI-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'SA-LEG-PCT' TO ER-FIELD-NAME
                   MOVE 'SPLIT LEGS DO NOT SUM TO 100.0000%'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
               MOVE 1 TO WS-PRIMARY
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-LEG-CNT OR WS-I > 4
                   IF SA-LEG-ROLE(WS-I) = 'P'
                       MOVE WS-I TO WS-PRIMARY
                   END-IF
               END-PERFORM
               MOVE 0 TO WS-OTHERS
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-LEG-CNT OR WS-I > 4
                   IF WS-I NOT = WS-PRIMARY
                       COMPUTE WS-LEG-PROD ROUNDED =
                           WI-AMOUNT * SA-LEG-PCT(WS-I) / 100
                       MOVE WS-LEG-PROD TO WS-LEG-AMT
                       ADD WS-LEG-AMT TO WS-OTHERS
                       MOVE SA-LEG-ADV(WS-I)  TO WS-LEG-ADV
                       MOVE SA-LEG-ROLE(WS-I) TO WS-LEG-ROLE
                       MOVE SA-LEG-PCT(WS-I)  TO WS-LEG-PCT
                       PERFORM 4000-WRITE-LEG
                   END-IF
               END-PERFORM
               COMPUTE WS-LEG-AMT = WI-AMOUNT - WS-OTHERS
               MOVE SA-LEG-ADV(WS-PRIMARY)  TO WS-LEG-ADV
               MOVE SA-LEG-ROLE(WS-PRIMARY) TO WS-LEG-ROLE
               MOVE SA-LEG-PCT(WS-PRIMARY)  TO WS-LEG-PCT
               MOVE WS-PRIMARY TO WS-I
               PERFORM 4000-WRITE-LEG
           ELSE
               ADD 1 TO WS-C-DFLT
               MOVE 1 TO WS-I
               MOVE AC-PRIMARY-ADV TO WS-LEG-ADV
               MOVE 'P' TO WS-LEG-ROLE
               MOVE 100 TO WS-LEG-PCT
               MOVE WI-AMOUNT TO WS-LEG-AMT
               PERFORM 4000-WRITE-LEG
           END-IF.
      *> RULE TRD-BR-040 SPLIT AGREEMENT BY (REP CODE, BUSINESS DATE)
       3000-FIND-SPLIT.
           MOVE 'N' TO WS-FOUND
           MOVE AC-REP-CODE TO SPF-KEY(1:8)
           MOVE ZEROS       TO SPF-KEY(9:8)
           START SPLIT-FILE KEY IS NOT LESS THAN SPF-KEY
               INVALID KEY MOVE '10' TO WS-FS-SP
               NOT INVALID KEY MOVE '00' TO WS-FS-SP
           END-START
           PERFORM UNTIL WS-FS-SP NOT = '00'
               READ SPLIT-FILE NEXT RECORD INTO ADV-SPLIT-REC
                   AT END MOVE '10' TO WS-FS-SP
               END-READ
               IF WS-FS-SP = '00'
                   IF SA-REP-CODE NOT = AC-REP-CODE
                       MOVE '10' TO WS-FS-SP
                   ELSE
                       IF SA-EFF-FROM <= RX-BUS-DATE AND
                          SA-EFF-TO >= RX-BUS-DATE AND
                          SA-STATUS = 'ACTIVE' AND
                          SA-LEG-CNT > 0
                           MOVE 'Y' TO WS-FOUND
                           MOVE ADV-SPLIT-REC TO WS-BEST-SPLIT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       4000-WRITE-LEG.
           INITIALIZE FEE-PROD-EXTRACT
           MOVE 'FP' TO FP-REC-TYPE
           MOVE WS-LEG-ADV TO FP-ADVISOR-ID
           MOVE WI-ACCOUNT-NO TO FP-ACCOUNT-NO
           MOVE AC-REP-CODE TO FP-REP-CODE
           MOVE WI-INVOICE-ID TO FP-INVOICE-ID
           MOVE WI-PERIOD TO FP-PERIOD
           MOVE WI-BILL-TYPE TO FP-BILL-TYPE
           MOVE WI-SOURCE TO FP-SOURCE
           MOVE WS-I TO FP-LEG-NO
           MOVE WS-LEG-ROLE TO FP-ROLE
           MOVE WS-LEG-PCT TO FP-SPLIT-PCT
           MOVE WI-AMOUNT TO FP-COLLECTED
           MOVE WS-LEG-AMT TO FP-CREDIT
           MOVE WI-HOUSEHOLD-ID TO FP-HOUSEHOLD-ID
           MOVE AC-CLIENT-ID TO FP-CLIENT-ID
           MOVE RX-BUS-DATE TO FP-BUS-DATE
           MOVE RX-RUN-ID TO FP-RUN-ID
           IF WS-FOUND = 'Y'
               MOVE 'CRED' TO FP-RESULT
               MOVE '1' TO FP-SORT-SEQ
           ELSE
               MOVE 'DFLT' TO FP-RESULT
               MOVE '2' TO FP-SORT-SEQ
           END-IF
           WRITE RAW-OUT FROM FEE-PROD-EXTRACT
           WRITE CUR-OUT FROM FEE-PROD-EXTRACT
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-LEGS
           ADD WS-LEG-AMT TO WS-T-CREDIT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'FEEPROD'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:199)
           MOVE '0' TO RAW-OUT(200:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'FEEPROD'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-LEGS     TO FH-CTL-COUNT
           MOVE WS-T-CREDIT   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:199)
           MOVE '4' TO RAW-OUT(200:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
