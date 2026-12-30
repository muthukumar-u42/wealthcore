      *================================================================*
      * ADVB1300 - TRAIL CREDIT LOAD (12B-1)                           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVTRAL STEP AT010, DAILY AFTER THE FEE-BASED CREDIT LOAD *
      * (ADVB1200). THE TRAIL RECEIPT FEED trails.yaml IS LANDED BY    *
      * WCLAND (OPTIONAL) INTO WCL.ADV.IN.TRAIL(+1).                   *
      * ADV-BR-012: TRAILS (12B-1, ILLUSTRATIVE) CREDITED ON RECEIPT.  *
      * EACH RECEIPT OF THE BUSINESS DATE IS ALLOCATED BY THE          *
      * ACCOUNT'S SPLIT AGREEMENT (REP CODE, IN FORCE ON THE BUSINESS  *
      * DATE, TRD-BR-040). NO AGREEMENT: 100% TO THE PRIMARY ADVISOR.  *
      * NON-PRIMARY LEGS ROUNDED HALF-UP, PRIMARY LEG TAKES THE        *
      * RESIDUAL CENT (TRD-BR-041).                                     *
      * ONE PRODUCTION ROW PER LEG IN WCL.ADV.PROD.KSDS, KEYED ADVISOR *
      * + COMP PERIOD (YYYYMM OF THE BUSINESS DATE) + RECEIPT ID +     *
      * LEG, SOURCE 'TRAL', STATUS L. A KEY ALREADY PRESENT IS NOT     *
      * WRITTEN AGAIN (RERUN SAFE, DUP).                               *
      * A RECEIPT DATED ANOTHER DAY IS STALE (SEV 2), NOT LOADED.      *
      * ONE TL RECORD (ADVCTRLD) PER LEG TO TLRAW AND WCL.ADV.TRLLCUR  *
      * (ADV DECISION REPORT), FRAMED HD/TL (COUNT AND CREDIT HASH).   *
      * REJECTS: STALE RECEIPT (SEV 2), UNKNOWN ACCOUNT (SEV 4),       *
      *   AMOUNT NOT POSITIVE (SEV 4), SPLIT NOT 100% (SEV 4).         *
      * RULES : ADV-BR-012, TRD-BR-040, TRD-BR-041                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB1300.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL TRAIL-FILE ASSIGN TO TRAILIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-TI.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT SPLIT-FILE   ASSIGN TO ADVSPLT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS SPF-KEY FILE STATUS IS WS-FS-SP.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT RAW-FILE     ASSIGN TO TLRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO TRLLCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRAIL-FILE RECORDING MODE F.
       01  TRAIL-IN                     PIC X(150).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  SPLIT-FILE.
       01  SPF-REC.
           05  SPF-KEY                  PIC X(16).
           05  FILLER                   PIC X(184).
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
       COPY ADVCTRAI.
       COPY CLICACCT.
       COPY ADVCSPLT.
       COPY ADVCPROD.
       COPY ADVCTRLD.
       01  WS-FS-TI                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-SP                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-FOUND                     PIC X(1) VALUE 'N'.
       01  WS-BEST-SPLIT                PIC X(200).
       01  WS-PERIOD                    PIC 9(6).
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
       01  WS-SAVE-RESULT                PIC X(5).
       01  WS-CNT.
           05  WS-C-RCPT                PIC 9(7) VALUE 0.
           05  WS-C-LEGS                PIC 9(7) VALUE 0.
           05  WS-C-LOAD                PIC 9(7) VALUE 0.
           05  WS-C-DUP                 PIC 9(7) VALUE 0.
           05  WS-C-STALE               PIC 9(7) VALUE 0.
           05  WS-C-DFLT                PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-LOAD                PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB1300' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRAIL-FILE ACCT-FILE SPLIT-FILE
           OPEN I-O PROD-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-SP NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD/CLIACCT/ADVSPLT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           PERFORM 8100-HEADER
           IF WS-FS-TI = '00' OR WS-FS-TI = '97'
               PERFORM UNTIL WS-IN-EOF = 'Y'
                   READ TRAIL-FILE INTO TRAIL-IN
                       AT END MOVE 'Y' TO WS-IN-EOF
                   END-READ
                   IF WS-IN-EOF NOT = 'Y'
                      AND TRAIL-IN(1:2) NOT = 'HD'
                      AND TRAIL-IN(1:2) NOT = 'TL'
                       ADD 1 TO WS-READ-CNT
                       MOVE TRAIL-IN TO ADV-TRAIL-RECEIPT
                       ADD 1 TO WS-C-RCPT
                       PERFORM 2000-ONE-RECEIPT
                   END-IF
               END-PERFORM
           END-IF
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB1300 TRAIL CREDIT ' RX-BUS-DATE
                   ' RECEIPTS ' WS-C-RCPT
                   ' LEGS ' WS-C-LEGS
                   ' LOADED ' WS-C-LOAD
                   ' ALREADY LOADED ' WS-C-DUP
           DISPLAY 'ADVB1300 STALE ' WS-C-STALE
                   ' DEFAULT TO PRIMARY ' WS-C-DFLT
                   ' REJECTED ' WS-C-REJ
           MOVE WS-T-LOAD TO WS-ED-AMT
           DISPLAY 'ADVB1300 TRAIL CREDIT LOADED ' WS-ED-AMT
           CLOSE TRAIL-FILE ACCT-FILE SPLIT-FILE PROD-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-LOAD TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE ADV-BR-012 TRAILS CREDITED ON RECEIPT
       2000-ONE-RECEIPT.
           IF TI-RECEIPT-DATE NOT NUMERIC
               MOVE 0 TO TI-RECEIPT-DATE
           END-IF
           IF TI-RECEIPT-DATE NOT = 0
              AND TI-RECEIPT-DATE NOT = RX-BUS-DATE
               ADD 1 TO WS-C-STALE
               ADD 1 TO WS-C-REJ
               MOVE 'ADV-BR-012' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE TI-RECEIPT-ID TO ER-RECORD-KEY
               MOVE 'TI-RECEIPT-DATE' TO ER-FIELD-NAME
               MOVE 'TRAIL RECEIPT OF ANOTHER BUSINESS DATE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               MOVE 'STALE' TO TL-RESULT
               PERFORM 5000-WRITE-UNALLOC
               EXIT PARAGRAPH
           END-IF
           IF TI-AMOUNT NOT > 0
               PERFORM 2100-REJECT-AMOUNT
               EXIT PARAGRAPH
           END-IF
           MOVE TI-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   ADD 1 TO WS-C-REJ
                   MOVE 'ADV-BR-012' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TI-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'TRAIL RECEIPT OF AN UNKNOWN ACCOUNT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   MOVE 'REJ ' TO TL-RESULT
                   PERFORM 5000-WRITE-UNALLOC
                   EXIT PARAGRAPH
           END-READ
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
                   MOVE TI-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'SA-LEG-PCT' TO ER-FIELD-NAME
                   MOVE 'SPLIT LEGS DO NOT SUM TO 100.0000%'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   MOVE 'REJ ' TO TL-RESULT
                   PERFORM 5000-WRITE-UNALLOC
                   EXIT PARAGRAPH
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
                           TI-AMOUNT * SA-LEG-PCT(WS-I) / 100
                       MOVE WS-LEG-PROD TO WS-LEG-AMT
                       ADD WS-LEG-AMT TO WS-OTHERS
                       MOVE SA-LEG-ADV(WS-I)  TO WS-LEG-ADV
                       MOVE SA-LEG-ROLE(WS-I) TO WS-LEG-ROLE
                       MOVE SA-LEG-PCT(WS-I)  TO WS-LEG-PCT
                       PERFORM 4000-LOAD-LEG
                   END-IF
               END-PERFORM
               COMPUTE WS-LEG-AMT = TI-AMOUNT - WS-OTHERS
               MOVE SA-LEG-ADV(WS-PRIMARY)  TO WS-LEG-ADV
               MOVE SA-LEG-ROLE(WS-PRIMARY) TO WS-LEG-ROLE
               MOVE SA-LEG-PCT(WS-PRIMARY)  TO WS-LEG-PCT
               MOVE WS-PRIMARY TO WS-I
               PERFORM 4000-LOAD-LEG
           ELSE
               ADD 1 TO WS-C-DFLT
               MOVE 1 TO WS-I
               MOVE AC-PRIMARY-ADV TO WS-LEG-ADV
               MOVE 'P' TO WS-LEG-ROLE
               MOVE 100 TO WS-LEG-PCT
               MOVE TI-AMOUNT TO WS-LEG-AMT
               PERFORM 4000-LOAD-LEG
           END-IF.
       2100-REJECT-AMOUNT.
           ADD 1 TO WS-C-REJ
           MOVE 'ADV-BR-012' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TI-RECEIPT-ID TO ER-RECORD-KEY
           MOVE 'TI-AMOUNT' TO ER-FIELD-NAME
           MOVE 'TRAIL AMOUNT NOT POSITIVE' TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT
           MOVE 'REJ ' TO TL-RESULT
           PERFORM 5000-WRITE-UNALLOC.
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
       4000-LOAD-LEG.
           PERFORM 6000-INIT-RESULT
           MOVE WS-LEG-ADV TO TL-ADVISOR-ID
           MOVE WS-I TO TL-LEG-NO
           MOVE WS-LEG-ROLE TO TL-ROLE
           MOVE WS-LEG-PCT TO TL-SPLIT-PCT
           MOVE WS-LEG-AMT TO TL-CREDIT
           IF WS-FOUND = 'Y'
               MOVE 'CRED' TO TL-ALLOC
           ELSE
               MOVE 'DFLT' TO TL-ALLOC
           END-IF
           INITIALIZE ADV-PROD-REC
           MOVE WS-LEG-ADV TO PD-ADVISOR-ID
           MOVE WS-PERIOD TO PD-PERIOD
           MOVE TI-RECEIPT-ID TO PD-TRADE-ID
           MOVE WS-I TO PD-LEG-NO
           MOVE PD-KEY TO PRF-KEY
           READ PROD-FILE
               INVALID KEY PERFORM 4100-WRITE-PROD
               NOT INVALID KEY
                   MOVE 'DUP' TO TL-RESULT
                   MOVE '2' TO TL-SORT-SEQ
                   ADD 1 TO WS-C-DUP
           END-READ
           PERFORM 7000-WRITE-RESULT.
       4100-WRITE-PROD.
           MOVE RX-BUS-DATE TO PD-BUS-DATE
           MOVE 'TRAL' TO PD-SOURCE
           MOVE WS-LEG-ROLE TO PD-ROLE
           MOVE WS-LEG-PCT TO PD-SPLIT-PCT
           MOVE WS-LEG-AMT TO PD-CREDIT
           MOVE TI-AMOUNT TO PD-TRADE-COMMISSION
           MOVE 0 TO PD-DISCOUNT-AMT
           MOVE 'L' TO PD-STATUS
           MOVE RX-RUN-ID TO PD-RUN-ID
           MOVE ADV-PROD-REC TO PRF-REC
           WRITE PRF-REC
           ADD 1 TO WS-WRITE-CNT
           MOVE 'LOAD' TO TL-RESULT
           MOVE '1' TO TL-SORT-SEQ
           ADD 1 TO WS-C-LOAD
           ADD WS-LEG-AMT TO WS-T-LOAD.
       5000-WRITE-UNALLOC.
           MOVE TL-RESULT TO WS-SAVE-RESULT
           PERFORM 6000-INIT-RESULT
           MOVE WS-SAVE-RESULT TO TL-RESULT
           MOVE 1 TO TL-LEG-NO
           MOVE 'NONE' TO TL-ALLOC
           MOVE '3' TO TL-SORT-SEQ
           MOVE TI-AMOUNT TO TL-CREDIT
           PERFORM 7000-WRITE-RESULT.
       6000-INIT-RESULT.
           INITIALIZE ADV-TRAIL-LOAD-REC
           MOVE 'TR' TO TL-REC-TYPE
           MOVE WS-PERIOD TO TL-PERIOD
           MOVE TI-RECEIPT-ID TO TL-RECEIPT-ID
           MOVE TI-ACCOUNT-NO TO TL-ACCOUNT-NO
           MOVE TI-FUND-ID TO TL-FUND-ID
           MOVE TI-AMOUNT TO TL-RECEIVED
           MOVE TI-RECEIPT-DATE TO TL-RECEIPT-DATE
           MOVE RX-BUS-DATE TO TL-BUS-DATE
           MOVE RX-RUN-ID TO TL-RUN-ID.
       7000-WRITE-RESULT.
           WRITE RAW-OUT FROM ADV-TRAIL-LOAD-REC
           WRITE CUR-OUT FROM ADV-TRAIL-LOAD-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-LEGS.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'TRAILLD'     TO FH-CTL-FILE-ID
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
           MOVE 'TRAILLD'     TO FH-CTL-FILE-ID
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
