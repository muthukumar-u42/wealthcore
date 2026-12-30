      *================================================================*
      * ADVB1200 - FEE-BASED PRODUCTION CREDIT LOAD (FEE)              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVFEEB STEP AF010, DAILY IN THE ADV STREAM AFTER THE     *
      * COMMISSION PRODUCTION LOAD (ADVB1100) AND JFEEPROD.            *
      * ADV-BR-011: FEE-BASED CREDIT = COLLECTED ADVISORY FEE, ON      *
      * COLLECTION, ALLOCATED BY THE ACCOUNT'S SPLIT AGREEMENT.        *
      * FEEB7100 (JFEEPROD) WRITES ONE LEG PER ADVISOR TO                *
      * WCL.FEE.JFEEPROD.FEEPROD(+1). THIS PROGRAM LOADS THE LEGS OF   *
      * THE BUSINESS DATE INTO WCL.ADV.PROD.KSDS, ONE PRODUCTION ROW   *
      * PER LEG, KEYED ADVISOR + COMP PERIOD (YYYYMM OF THE BUSINESS   *
      * DATE) + INVOICE ID + LEG, SOURCE 'FEE ', STATUS L.             *
      * A KEY ALREADY PRESENT IS NOT WRITTEN AGAIN (RERUN SAFE, DUP).  *
      * LEGS OF ANOTHER BUSINESS DATE (STALE GENERATION) ARE NOT       *
      * LOADED (STALE, SEV 2).                                         *
      * ONE FL RECORD (ADVCFLDC) PER LEG TO FLRAW AND WCL.ADV.FEELCUR  *
      * (ADV DECISION REPORT), FRAMED HD/TL (COUNT AND CREDIT HASH).   *
      * REJECTS: STALE LEG (SEV 2), CREDIT NOT POSITIVE (SEV 4).        *
      * RULES : ADV-BR-011                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB1200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL FEE-FILE ASSIGN TO FEEPROD
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-FP.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT RAW-FILE     ASSIGN TO FLRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO FEELCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  FEE-FILE RECORDING MODE F.
       01  FEE-IN                       PIC X(200).
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(150).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(150).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY FEECPROD.
       COPY ADVCPROD.
       COPY ADVCFLDC.
       01  WS-FS-FP                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PERIOD                    PIC 9(6).
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-LEGS                PIC 9(7) VALUE 0.
           05  WS-C-LOAD                PIC 9(7) VALUE 0.
           05  WS-C-DUP                 PIC 9(7) VALUE 0.
           05  WS-C-STALE               PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-LOAD                PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB1200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT FEE-FILE
           OPEN I-O PROD-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVPROD' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           PERFORM 8100-HEADER
           IF WS-FS-FP = '00' OR WS-FS-FP = '97'
               PERFORM UNTIL WS-IN-EOF = 'Y'
                   READ FEE-FILE INTO FEE-IN
                       AT END MOVE 'Y' TO WS-IN-EOF
                   END-READ
                   IF WS-IN-EOF NOT = 'Y'
                      AND FEE-IN(1:2) NOT = 'HD'
                      AND FEE-IN(1:2) NOT = 'TL'
                       ADD 1 TO WS-READ-CNT
                       MOVE FEE-IN TO FEE-PROD-EXTRACT
                       ADD 1 TO WS-C-LEGS
                       PERFORM 2000-ONE-LEG
                   END-IF
               END-PERFORM
           END-IF
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB1200 FEE CREDIT LOAD ' RX-BUS-DATE
                   ' LEGS ' WS-C-LEGS
                   ' LOADED ' WS-C-LOAD
                   ' ALREADY LOADED ' WS-C-DUP
                   ' STALE ' WS-C-STALE
                   ' REJECTED ' WS-C-REJ
           MOVE WS-T-LOAD TO WS-ED-AMT
           DISPLAY 'ADVB1200 FEE-BASED CREDIT LOADED ' WS-ED-AMT
           CLOSE FEE-FILE PROD-FILE RAW-FILE CUR-FILE REJECT-FILE
                 AUDHIST-FILE
           MOVE WS-T-LOAD TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE ADV-BR-011 FEE-BASED CREDIT ON COLLECTION
       2000-ONE-LEG.
           INITIALIZE ADV-FEELOAD-REC
           MOVE 'FL' TO FL-REC-TYPE
           MOVE FP-ADVISOR-ID TO FL-ADVISOR-ID
           MOVE WS-PERIOD TO FL-PERIOD
           MOVE FP-INVOICE-ID TO FL-INVOICE-ID
           MOVE FP-LEG-NO TO FL-LEG-NO
           MOVE FP-ACCOUNT-NO TO FL-ACCOUNT-NO
           MOVE FP-ROLE TO FL-ROLE
           MOVE FP-SPLIT-PCT TO FL-SPLIT-PCT
           MOVE FP-COLLECTED TO FL-COLLECTED
           MOVE FP-CREDIT TO FL-CREDIT
           MOVE FP-SOURCE TO FL-FEE-SOURCE
           MOVE FP-BUS-DATE TO FL-LEG-BUS-DATE
           MOVE RX-BUS-DATE TO FL-BUS-DATE
           MOVE RX-RUN-ID TO FL-RUN-ID
           IF FP-BUS-DATE NOT = RX-BUS-DATE
               MOVE 'STALE' TO FL-RESULT
               MOVE '3' TO FL-SORT-SEQ
               ADD 1 TO WS-C-STALE
               ADD 1 TO WS-C-REJ
               MOVE 'ADV-BR-011' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE FP-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'FP-BUS-DATE' TO ER-FIELD-NAME
               MOVE 'FEE PRODUCTION LEG OF ANOTHER BUSINESS DATE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           ELSE
               IF FP-CREDIT NOT > 0
                   ADD 1 TO WS-C-REJ
                   MOVE 'ADV-BR-011' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE FP-INVOICE-ID TO ER-RECORD-KEY
                   MOVE 'FP-CREDIT' TO ER-FIELD-NAME
                   MOVE 'FEE-BASED CREDIT NOT POSITIVE' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   MOVE 'REJ ' TO FL-RESULT
                   MOVE '3' TO FL-SORT-SEQ
               ELSE
                   PERFORM 3000-LOAD-LEG
               END-IF
           END-IF
           WRITE RAW-OUT FROM ADV-FEELOAD-REC
           WRITE CUR-OUT FROM ADV-FEELOAD-REC
           ADD 1 TO WS-WRITE-CNT.
       3000-LOAD-LEG.
           INITIALIZE ADV-PROD-REC
           MOVE FP-ADVISOR-ID TO PD-ADVISOR-ID
           MOVE WS-PERIOD TO PD-PERIOD
           MOVE FP-INVOICE-ID TO PD-TRADE-ID
           MOVE FP-LEG-NO TO PD-LEG-NO
           MOVE PD-KEY TO PRF-KEY
           READ PROD-FILE
               INVALID KEY PERFORM 3100-WRITE-PROD
               NOT INVALID KEY
                   MOVE 'DUP' TO FL-RESULT
                   MOVE '2' TO FL-SORT-SEQ
                   ADD 1 TO WS-C-DUP
           END-READ.
       3100-WRITE-PROD.
           MOVE RX-BUS-DATE TO PD-BUS-DATE
           MOVE 'FEE ' TO PD-SOURCE
           MOVE FP-ROLE TO PD-ROLE
           MOVE FP-SPLIT-PCT TO PD-SPLIT-PCT
           MOVE FP-CREDIT TO PD-CREDIT
           MOVE FP-COLLECTED TO PD-TRADE-COMMISSION
           MOVE 0 TO PD-DISCOUNT-AMT
           MOVE 'L' TO PD-STATUS
           MOVE RX-RUN-ID TO PD-RUN-ID
           MOVE ADV-PROD-REC TO PRF-REC
           WRITE PRF-REC
           ADD 1 TO WS-WRITE-CNT
           MOVE 'LOAD' TO FL-RESULT
           MOVE '1' TO FL-SORT-SEQ
           ADD 1 TO WS-C-LOAD
           ADD FP-CREDIT TO WS-T-LOAD.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'FEELOAD'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '0' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'FEELOAD'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-LOAD     TO FH-CTL-COUNT
           MOVE WS-T-LOAD     TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
