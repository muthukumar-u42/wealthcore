      *================================================================*
      * TRDB2500 - ADVISOR SPLITS, BOOKING AND TRADE-DATE POSTINGS     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDAVGP STEP TR040.                                       *
      * PASS 1 (RESTARTABLE, COMMIT EVERY RX-COMMIT-FREQ): EVERY FILLED *
      * AND CHARGED TRADE GETS ITS COMMISSION SPLIT LEGS AND IS STAMPED *
      * TRD BK (BOOKED).                                                *
      * PASS 2 (FULL SCAN, IDEMPOTENT): EVERY TRADE BOOKED BY THIS STEP *
      * ON THE BUSINESS DATE IS WRITTEN TO TRDOUT(+1) FOR STL/POS AND A *
      * TRADE-DATE POSTING REQUEST (TD) TO GLPOSTIN(+1) FOR GLX. PASS 2 *
      * IS DRIVEN BY THE AUDIT STAMP SO A RESTARTED RUN PRODUCES THE    *
      * SAME OUTPUT AS AN UNINTERRUPTED ONE (GS-30).                    *
      * I-O: TRDMAST  READ: ACCTMAST, ADVSPLT, ADVMAST                 *
      * OUT: TRDOUT, GLPOSTIN, REJECTS, AUDHIST                        *
      * RULES : TRD-BR-040..043, CTR-BR-001/002                        *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDB2500.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT SPLIT-FILE   ASSIGN TO ADVSPLT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS SPF-KEY FILE STATUS IS WS-FS-SP.
           SELECT ADV-FILE     ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT TRDOUT-FILE  ASSIGN TO TRDOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  SPLIT-FILE.
       01  SPF-REC.
           05  SPF-KEY                  PIC X(16).
           05  FILLER                   PIC X(184).
       FD  ADV-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  TRDOUT-FILE RECORDING MODE F.
       01  TRDOUT-REC                   PIC X(3000).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-SP                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-SINCE-COMMIT              PIC 9(5) VALUE 0.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-PRIMARY                   PIC S9(4) COMP.
       01  WS-FOUND                     PIC X(1).
       01  WS-OTHERS                    PIC S9(9)V99 COMP-3.
       01  WS-PCT-SUM                   PIC S9(5)V9(4) COMP-3.
       01  WS-BOOKED-TODAY              PIC X(1).
       01  WS-TO-CNT                    PIC 9(9) VALUE 0.
       01  WS-TO-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-GP-CNT                    PIC 9(9) VALUE 0.
       01  WS-GP-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-BEST-SPLIT                PIC X(200).
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY ADVCSPLT.
       COPY ADVCADVM.
       COPY GLXCPOST.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDB2500' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACCT-FILE SPLIT-FILE ADV-FILE
           OPEN I-O TRDMAST-FILE
           OPEN OUTPUT TRDOUT-FILE GLPOST-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-AC NOT = '00'
              OR WS-FS-SP NOT = '00' OR WS-FS-AM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST/ACCTMAST/ADVSPLT/ADVMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-PASS1-BOOK
           PERFORM 2000-PASS2-OUTPUT
           CLOSE TRDMAST-FILE ACCT-FILE SPLIT-FILE ADV-FILE
                 TRDOUT-FILE GLPOST-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-PASS1-BOOK.
           MOVE 'N' TO WS-SCAN-END
           IF RX-RESTART-MODE = 'R' AND RX-RESTART-KEY NOT = SPACES
               MOVE RX-RESTART-KEY(1:20) TO TMF-KEY
               DISPLAY 'TRDB2500 RESTART AFTER ' TMF-KEY
               START TRDMAST-FILE KEY IS GREATER THAN TMF-KEY
                   INVALID KEY MOVE 'Y' TO WS-SCAN-END
               END-START
           ELSE
               MOVE LOW-VALUES TO TMF-KEY
               START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
                   INVALID KEY MOVE 'Y' TO WS-SCAN-END
               END-START
           END-IF
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   ADD 1 TO WS-READ-CNT
                   IF TR-CURR-STATUS = 'FL' AND TR-NET-AMOUNT NOT = 0
                       PERFORM 1100-BOOK-ONE
                   END-IF
               END-IF
           END-PERFORM.
       1100-BOOK-ONE.
           MOVE TR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY INITIALIZE CLI-ACCOUNT-REC
           END-READ
           PERFORM 3000-SPLITS
           MOVE 'TRD' TO SP-STAGE
           MOVE 'BK'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'BOOKING REJECTED BY STATE TABLE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-SINCE-COMMIT
           IF WS-SINCE-COMMIT >= RX-COMMIT-FREQ
               MOVE TR-TRADE-ID TO RX-RESTART-KEY
               MOVE WS-WRITE-CNT TO WS-CTL-COUNT
               PERFORM 9300-CHECKPOINT
               MOVE 0 TO WS-SINCE-COMMIT
           END-IF.
      *----------------------------------------------------------------*
      *> RULE TRD-BR-040 SPLIT AGREEMENT BY (REP CODE, TRADE DATE);
      *> NONE -> 100% TO THE ACCOUNT'S PRIMARY ADVISOR
      *----------------------------------------------------------------*
       3000-SPLITS.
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
                       IF SA-EFF-FROM <= TR-TRADE-DATE AND
                          SA-EFF-TO >= TR-TRADE-DATE AND
                          SA-STATUS = 'ACTIVE'
                           MOVE 'Y' TO WS-FOUND
                           MOVE ADV-SPLIT-REC TO WS-BEST-SPLIT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           MOVE 0 TO TR-ADV-SPLIT-CNT
           IF WS-FOUND = 'Y'
               MOVE WS-BEST-SPLIT TO ADV-SPLIT-REC
               MOVE SA-LEG-CNT TO TR-ADV-SPLIT-CNT
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > SA-LEG-CNT
                   MOVE SA-LEG-ADV(WS-I)  TO TR-ADV-ID(WS-I)
                   MOVE SA-LEG-ROLE(WS-I) TO TR-ADV-ROLE(WS-I)
                   MOVE SA-LEG-PCT(WS-I)  TO TR-ADV-SPLIT-PCT(WS-I)
               END-PERFORM
           ELSE
               MOVE 1              TO TR-ADV-SPLIT-CNT
               MOVE AC-PRIMARY-ADV TO TR-ADV-ID(1)
               MOVE 'P'            TO TR-ADV-ROLE(1)
               MOVE 100            TO TR-ADV-SPLIT-PCT(1)
           END-IF
           PERFORM 3100-CREDITS
           PERFORM 3200-INACTIVE.
      *> RULE TRD-BR-041 OTHERS ROUNDED HALF-UP, PRIMARY ABSORBS RESIDUAL
      *> RULE TRD-BR-042 ZERO COMMISSION -> ZERO CREDIT LEGS
       3100-CREDITS.
           MOVE 0 TO WS-OTHERS WS-PCT-SUM
           MOVE 1 TO WS-PRIMARY
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > TR-ADV-SPLIT-CNT
               ADD TR-ADV-SPLIT-PCT(WS-I) TO WS-PCT-SUM
               IF TR-ADV-ROLE(WS-I) = 'P'
                   MOVE WS-I TO WS-PRIMARY
               END-IF
           END-PERFORM
           IF WS-PCT-SUM NOT = 100
               MOVE 'TRD-BR-041' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'SPLIT LEGS DO NOT SUM TO 100.0000%' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > TR-ADV-SPLIT-CNT
               IF WS-I NOT = WS-PRIMARY
                   COMPUTE TR-ADV-CREDIT-AMT(WS-I) ROUNDED =
                       TR-COMMISSION * TR-ADV-SPLIT-PCT(WS-I) / 100
                   ADD TR-ADV-CREDIT-AMT(WS-I) TO WS-OTHERS
               END-IF
           END-PERFORM
           COMPUTE TR-ADV-CREDIT-AMT(WS-PRIMARY) =
               TR-COMMISSION - WS-OTHERS.
      *> RULE TRD-BR-043 INACTIVE ADVISOR -> TEAM POOL 'T', FLAG REVIEW
       3200-INACTIVE.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > TR-ADV-SPLIT-CNT
               MOVE TR-ADV-ID(WS-I) TO AMF-KEY
               READ ADV-FILE INTO ADV-ADVISOR-REC
                   INVALID KEY INITIALIZE ADV-ADVISOR-REC
               END-READ
               IF NOT AM-ACTIVE AND TR-ADV-ID(WS-I) NOT = 'HOUSE001'
                   MOVE 'TRD-BR-043' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'ADVISOR' TO ER-FIELD-NAME
                   MOVE TR-ADV-ID(WS-I) TO ER-FIELD-VALUE
                   MOVE 'INACTIVE ADVISOR LEG CREDITED TO TEAM POOL'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   IF AM-TEAM-POOL-ID NOT = SPACES
                       MOVE AM-TEAM-POOL-ID TO TR-ADV-ID(WS-I)
                   END-IF
                   MOVE 'T' TO TR-ADV-ROLE(WS-I)
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
       2000-PASS2-OUTPUT.
           PERFORM 2900-HEADERS
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO TMF-KEY
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   PERFORM 2100-BOOKED-TODAY
                   IF WS-BOOKED-TODAY = 'Y'
                       PERFORM 2200-EMIT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 2950-TRAILERS.
       2100-BOOKED-TODAY.
           MOVE 'N' TO WS-BOOKED-TODAY
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 12
               IF TR-AUD-STAGE(WS-J) = 'TRD' AND
                  TR-AUD-STATUS(WS-J) = 'BK' AND
                  TR-AUD-PGM(WS-J) = 'TRDB2500' AND
                  TR-AUD-BUS-DATE(WS-J) = RX-BUS-DATE
                   MOVE 'Y' TO WS-BOOKED-TODAY
               END-IF
           END-PERFORM.
       2200-EMIT.
           WRITE TRDOUT-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-TO-CNT
           ADD TR-NET-AMOUNT TO WS-TO-HASH
           MOVE TR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY INITIALIZE CLI-ACCOUNT-REC
           END-READ
           MOVE SPACES TO GLX-POST-REQ
           INITIALIZE GP-AMOUNTS
           MOVE 'TD'  TO GP-REC-TYPE
           MOVE 'TRD' TO GP-SOURCE-APP
           IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
               MOVE 'TRDBUY'  TO GP-EVENT
           ELSE
               MOVE 'TRDSELL' TO GP-EVENT
           END-IF
           IF TR-ASSET-CLASS = 'CB' OR TR-ASSET-CLASS = 'TS'
               MOVE 'FI' TO GP-PRODUCT
           ELSE
               MOVE 'EQ' TO GP-PRODUCT
           END-IF
           MOVE TR-CAPACITY    TO GP-CAPACITY
           MOVE TR-ACCT-TYPE   TO GP-ACCT-TYPE
           MOVE AC-BRANCH      TO GP-COST-CTR
           MOVE TR-TRADE-ID    TO GP-TRADE-ID
           MOVE TR-ORDER-ID    TO GP-SOURCE-REF
           MOVE RX-BUS-DATE    TO GP-BUS-DATE
           MOVE TR-TRADE-DATE  TO GP-ORIG-DATE
           MOVE RX-RUN-ID      TO GP-RUN-ID
           MOVE TR-REVERSAL-IND TO GP-REVERSAL-IND
           IF GP-REVERSAL-IND = SPACE
               MOVE 'N' TO GP-REVERSAL-IND
           END-IF
           MOVE TR-PRINCIPAL   TO GP-AMT-PRINCIPAL
           MOVE TR-ACCRUED-INT TO GP-AMT-AI
           MOVE TR-COMMISSION  TO GP-AMT-COMM
           MOVE TR-SEC-FEE     TO GP-AMT-SEC
           MOVE TR-TAF-FEE     TO GP-AMT-TAF
           MOVE TR-NET-AMOUNT  TO GP-AMT-NET
           MOVE TR-OTHER-FEE   TO GP-AMT-OTHER
           WRITE GLPOST-REC FROM GLX-POST-REQ
           ADD 1 TO WS-GP-CNT
           ADD TR-NET-AMOUNT TO WS-GP-HASH.
       2900-HEADERS.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE 'TRDOUT'      TO FH-CTL-FILE-ID
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO TRDOUT-REC
           WRITE TRDOUT-REC
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'GLPOSTIN'    TO FH-CTL-FILE-ID
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO GLPOST-REC
           WRITE GLPOST-REC.
       2950-TRAILERS.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'TRDOUT'      TO FH-CTL-FILE-ID
           MOVE WS-TO-CNT     TO FH-CTL-COUNT
           MOVE WS-TO-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO TRDOUT-REC
           WRITE TRDOUT-REC
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'GLPOSTIN'    TO FH-CTL-FILE-ID
           MOVE WS-GP-CNT     TO FH-CTL-COUNT
           MOVE WS-GP-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO GLPOST-REC
           WRITE GLPOST-REC
           MOVE WS-TO-CNT  TO WS-CTL-COUNT
           MOVE WS-TO-HASH TO WS-CTL-AMOUNT.
       COPY WCPSTD.
