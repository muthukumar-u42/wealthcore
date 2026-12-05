      *================================================================*
      * REFB1100 - VENDOR SECURITY MASTER LOAD AND VALIDATION          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFSECL STEP RS020 (17:30 ET). READS THE LANDED VENDOR    *
      * FILE (WCFILHDR FRAMED), VALIDATES EVERY ADD / CHANGE / STATUS  *
      * / INACTIVATE REQUEST AGAINST THE SECURITY MASTER AS IT WILL BE *
      * AFTER THE EARLIER REQUESTS OF THE SAME FEED, AND WRITES THE    *
      * ACCEPTED REQUESTS TO THE DELTA FILE THAT RS030 SORTS AND       *
      * REFB1150 APPLIES. A REJECTED REQUEST IS SEVERITY 4 (THE REST   *
      * OF THE FEED IS STILL LOADED); A BAD HEADER/TRAILER ABENDS.     *
      * READ: SECIN, REFSEC (RANDOM + SEQUENTIAL FOR THE SYMBOL TABLE) *
      * OUT : SECDLTA                                                  *
      * RULES : REF-BR-001..004, WC-TRC-001                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB1100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SECIN-FILE   ASSIGN TO SECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT DELTA-FILE   ASSIGN TO SECDLTA
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  SECIN-FILE RECORDING MODE F.
       01  SECIN-REC                    PIC X(800).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  DELTA-FILE RECORDING MODE F.
       01  DELTA-REC                    PIC X(800).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-SM                     PIC X(2).
       01  WS-OK                        PIC X(1).
           88  REQ-OK                       VALUE 'Y'.
       01  WS-FOUND                     PIC X(1).
       01  WS-CUR-STATUS                PIC X(8).
       01  WS-CUR-CLASS                 PIC X(2).
       01  WS-CUR-MATURITY              PIC 9(8).
       01  WS-RULE                      PIC X(12).
       01  WS-MSG                       PIC X(120).
       01  WS-FIELD                     PIC X(30).
       01  WS-VALUE                     PIC X(40).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-T                         PIC S9(4) COMP.
       01  WS-ADD-CNT                   PIC 9(5) VALUE 0.
       01  WS-CHG-CNT                   PIC 9(5) VALUE 0.
      *    SECURITIES AS THEY STAND AFTER THE REQUESTS ACCEPTED SO FAR
       01  WS-SYM-TABLE.
           05  WS-SYM-N                 PIC S9(4) COMP VALUE 0.
           05  WS-SYM OCCURS 2000 TIMES.
               10  ST-SECURITY-ID       PIC X(12).
               10  ST-SYMBOL            PIC X(10).
               10  ST-MIC               PIC X(4).
               10  ST-STATUS            PIC X(8).
               10  ST-CLASS             PIC X(2).
               10  ST-MATURITY          PIC 9(8).
               10  ST-INACTIVE-DATE     PIC 9(8).
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCSECV.
       COPY REFCIDLK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFB1100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT SECIN-FILE SEC-FILE
           OPEN OUTPUT DELTA-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-SM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON REFSEC' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-LOAD-TABLE
           PERFORM 1100-READ-HEADER
           PERFORM 1200-READ-NEXT
           PERFORM UNTIL WS-EOF = 'Y'
               PERFORM 2000-ONE-REQUEST
               PERFORM 1200-READ-NEXT
           END-PERFORM
           DISPLAY 'REFB1100 ADDS ' WS-ADD-CNT ' OTHER ' WS-CHG-CNT
           CLOSE SECIN-FILE SEC-FILE DELTA-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LOAD-TABLE.
           MOVE LOW-VALUES TO SMF-KEY
           START SEC-FILE KEY IS NOT LESS THAN SMF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL WS-EOF = 'Y'
               READ SEC-FILE NEXT INTO REF-SECMAST-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y' AND WS-SYM-N < 2000
                   ADD 1 TO WS-SYM-N
                   MOVE SM-SECURITY-ID   TO ST-SECURITY-ID(WS-SYM-N)
                   MOVE SM-SYMBOL        TO ST-SYMBOL(WS-SYM-N)
                   MOVE SM-EXCHANGE-MIC  TO ST-MIC(WS-SYM-N)
                   MOVE SM-STATUS        TO ST-STATUS(WS-SYM-N)
                   MOVE SM-ASSET-CLASS   TO ST-CLASS(WS-SYM-N)
                   MOVE SM-MATURITY-DATE TO ST-MATURITY(WS-SYM-N)
                   MOVE SM-INACTIVE-DATE TO ST-INACTIVE-DATE(WS-SYM-N)
               END-IF
           END-PERFORM
           MOVE 'N' TO WS-EOF.
      *> RULE WC-TRC-001 VENDOR FILE MUST CARRY A VALID HEADER/TRAILER
       1100-READ-HEADER.
           READ SECIN-FILE
               AT END MOVE 'Y' TO WS-EOF
           END-READ
           MOVE SECIN-REC(1:160) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'SECIN'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-NEXT.
           READ SECIN-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'SECIN ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF SECIN-REC(1:2) = 'TL'
               MOVE SECIN-REC(1:160) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-EOF
           ELSE
               MOVE SECIN-REC TO REF-SECVEND-REC
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '         TO FH-CTL-FUNCTION
               MOVE VS-SEQ         TO FH-CTL-AMOUNT
               MOVE VS-SECURITY-ID TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-ONE-REQUEST.
           MOVE 'Y' TO WS-OK
           PERFORM 2100-FIND
           EVALUATE TRUE
               WHEN VS-REC-TYPE NOT = 'VS'
                   MOVE 'WC-TRC-001' TO WS-RULE
                   MOVE 'VS-REC-TYPE' TO WS-FIELD
                   MOVE VS-REC-TYPE TO WS-VALUE
                   MOVE 'UNKNOWN RECORD TYPE IN VENDOR FILE' TO WS-MSG
                   MOVE 'N' TO WS-OK
               WHEN VS-ADD
                   PERFORM 3000-VALIDATE-ADD
               WHEN VS-CHANGE
                   PERFORM 4000-VALIDATE-CHANGE
               WHEN VS-STATUS-CHG
                   PERFORM 5000-VALIDATE-STATUS
               WHEN VS-INACTIVATE
                   MOVE 'INACTIVE' TO VS-STATUS
                   PERFORM 5000-VALIDATE-STATUS
               WHEN OTHER
                   MOVE 'REF-BR-004' TO WS-RULE
                   MOVE 'VS-ACTION' TO WS-FIELD
                   MOVE VS-ACTION TO WS-VALUE
                   MOVE 'ACTION MUST BE A, C, S OR I' TO WS-MSG
                   MOVE 'N' TO WS-OK
           END-EVALUATE
           IF REQ-OK
               PERFORM 6000-ACCEPT
           ELSE
               MOVE WS-RULE        TO ER-RULE-ID
               MOVE 4              TO ER-SEVERITY
               MOVE VS-SECURITY-ID TO ER-RECORD-KEY
               MOVE WS-FIELD       TO ER-FIELD-NAME
               MOVE WS-VALUE       TO ER-FIELD-VALUE
               MOVE WS-MSG         TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       2100-FIND.
           MOVE 'N' TO WS-FOUND
           MOVE 0 TO WS-T
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SYM-N
               IF ST-SECURITY-ID(WS-I) = VS-SECURITY-ID
                   MOVE 'Y' TO WS-FOUND
                   MOVE WS-I TO WS-T
                   MOVE ST-STATUS(WS-I)   TO WS-CUR-STATUS
                   MOVE ST-CLASS(WS-I)    TO WS-CUR-CLASS
                   MOVE ST-MATURITY(WS-I) TO WS-CUR-MATURITY
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
       3000-VALIDATE-ADD.
           IF WS-FOUND = 'Y'
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-SECURITY-ID' TO WS-FIELD
               MOVE VS-SECURITY-ID TO WS-VALUE
               MOVE 'ADD FOR A SECURITY ALREADY ON THE MASTER' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF VS-STATUS NOT = 'PENDING' AND VS-STATUS NOT = 'ACTIVE'
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-STATUS' TO WS-FIELD
               MOVE VS-STATUS TO WS-VALUE
               MOVE 'A NEW SECURITY STARTS PENDING OR ACTIVE' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           PERFORM 3100-COMMON-EDITS.
       3100-COMMON-EDITS.
           IF VS-ASSET-CLASS NOT = 'EQ' AND NOT = 'ET' AND NOT = 'CB'
                         AND NOT = 'TS' AND NOT = 'MF'
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-ASSET-CLASS' TO WS-FIELD
               MOVE VS-ASSET-CLASS TO WS-VALUE
               MOVE 'ASSET CLASS MUST BE EQ ET CB TS OR MF' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
      *> RULE REF-BR-001 CUSIP CHECK DIGIT
           MOVE 'CUSP'   TO ID-FUNCTION
           MOVE VS-CUSIP TO ID-VALUE
           CALL 'REFU0150' USING REF-ID-PARMS
           IF ID-VALID NOT = 'Y'
               MOVE 'REF-BR-001' TO WS-RULE
               MOVE 'VS-CUSIP' TO WS-FIELD
               MOVE VS-CUSIP TO WS-VALUE
               MOVE SPACES TO WS-MSG
               STRING 'CUSIP CHECK DIGIT INVALID - EXPECTED '
                      ID-CHECK-DIGIT DELIMITED BY SIZE INTO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
      *> RULE REF-BR-002 ISIN = US + CUSIP + LUHN CHECK DIGIT
           IF VS-ISIN NOT = SPACES
               MOVE 'ISIN'  TO ID-FUNCTION
               MOVE VS-ISIN TO ID-VALUE
               CALL 'REFU0150' USING REF-ID-PARMS
               IF ID-VALID NOT = 'Y' OR
                  (VS-COUNTRY = 'US' AND
                   (VS-ISIN(1:2) NOT = 'US' OR
                    VS-ISIN(3:9) NOT = VS-CUSIP))
                   MOVE 'REF-BR-002' TO WS-RULE
                   MOVE 'VS-ISIN' TO WS-FIELD
                   MOVE VS-ISIN TO WS-VALUE
                   MOVE 'ISIN IS NOT US + CUSIP + LUHN CHECK DIGIT'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF VS-RISK-CLASS < 1 OR VS-RISK-CLASS > 5
               MOVE 'REF-BR-021' TO WS-RULE
               MOVE 'VS-RISK-CLASS' TO WS-FIELD
               MOVE VS-RISK-CLASS TO WS-VALUE
               MOVE 'RISK CLASS MUST BE 1 TO 5 (DRIVES TOLERANCE)'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF VS-PRICE-MULT NOT > 0
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-PRICE-MULT' TO WS-FIELD
               MOVE 'NOT POSITIVE' TO WS-VALUE
               MOVE 'PRICE MULTIPLIER MUST BE POSITIVE' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF (VS-ASSET-CLASS = 'CB' OR 'TS')
              AND VS-MATURITY-DATE NOT > RX-BUS-DATE
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-MATURITY-DATE' TO WS-FIELD
               MOVE VS-MATURITY-DATE TO WS-VALUE
               MOVE 'DEBT SECURITY NEEDS A FUTURE MATURITY DATE'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           PERFORM 3200-SYMBOL-UNIQUE.
      *> RULE REF-BR-003 SYMBOL UNIQUE AMONG ACTIVE SECURITIES PER MIC;
      *> REUSE NEEDS THE OLD SECURITY INACTIVE FOR >= 1 BUSINESS DAY
       3200-SYMBOL-UNIQUE.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SYM-N
               IF ST-SECURITY-ID(WS-I) NOT = VS-SECURITY-ID AND
                  ST-SYMBOL(WS-I) = VS-SYMBOL AND
                  ST-MIC(WS-I) = VS-EXCHANGE-MIC
                   IF ST-STATUS(WS-I) NOT = 'INACTIVE' OR
                      ST-INACTIVE-DATE(WS-I) > RX-PRIOR-DATE
                       MOVE 'REF-BR-003' TO WS-RULE
                       MOVE 'VS-SYMBOL' TO WS-FIELD
                       MOVE VS-SYMBOL TO WS-VALUE
                       MOVE SPACES TO WS-MSG
                       STRING 'SYMBOL IN USE ON ' VS-EXCHANGE-MIC
                              ' BY ' ST-SECURITY-ID(WS-I)
                              ' (' ST-STATUS(WS-I) ')'
                              DELIMITED BY SIZE INTO WS-MSG
                       MOVE 'N' TO WS-OK
                       EXIT PERFORM
                   END-IF
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
       4000-VALIDATE-CHANGE.
           IF WS-FOUND NOT = 'Y'
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-SECURITY-ID' TO WS-FIELD
               MOVE VS-SECURITY-ID TO WS-VALUE
               MOVE 'CHANGE FOR A SECURITY NOT ON THE MASTER' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF WS-CUR-STATUS = 'INACTIVE'
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-ACTION' TO WS-FIELD
               MOVE 'C' TO WS-VALUE
               MOVE 'AN INACTIVE SECURITY CANNOT BE CHANGED' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE WS-CUR-STATUS TO VS-STATUS
           PERFORM 3100-COMMON-EDITS.
      *> RULE REF-BR-004 LIFECYCLE PENDING>ACTIVE>HALTED<>ACTIVE>
      *> DELISTED>INACTIVE; MATURED FOR DEBT AFTER MATURITY + 1 BD
       5000-VALIDATE-STATUS.
           IF WS-FOUND NOT = 'Y'
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-SECURITY-ID' TO WS-FIELD
               MOVE VS-SECURITY-ID TO WS-VALUE
               MOVE 'STATUS CHANGE FOR A SECURITY NOT ON THE MASTER'
                 TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-OK
           EVALUATE WS-CUR-STATUS ALSO VS-STATUS
               WHEN 'PENDING'  ALSO 'ACTIVE'
               WHEN 'PENDING'  ALSO 'INACTIVE'
               WHEN 'ACTIVE'   ALSO 'HALTED'
               WHEN 'HALTED'   ALSO 'ACTIVE'
               WHEN 'ACTIVE'   ALSO 'DELISTED'
               WHEN 'HALTED'   ALSO 'DELISTED'
               WHEN 'DELISTED' ALSO 'INACTIVE'
               WHEN 'MATURED'  ALSO 'INACTIVE'
                   MOVE 'Y' TO WS-OK
               WHEN 'ACTIVE'   ALSO 'MATURED'
                   IF (WS-CUR-CLASS = 'CB' OR 'TS') AND
                      WS-CUR-MATURITY < RX-BUS-DATE
                       MOVE 'Y' TO WS-OK
                   END-IF
               WHEN OTHER
                   CONTINUE
           END-EVALUATE
           IF NOT REQ-OK
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'VS-STATUS' TO WS-FIELD
               MOVE VS-STATUS TO WS-VALUE
               MOVE SPACES TO WS-MSG
               STRING 'TRANSITION ' WS-CUR-STATUS ' -> ' VS-STATUS
                      ' NOT ALLOWED' DELIMITED BY SIZE INTO WS-MSG
           END-IF.
      *----------------------------------------------------------------*
       6000-ACCEPT.
           IF VS-ADD
               ADD 1 TO WS-SYM-N WS-ADD-CNT
               MOVE WS-SYM-N TO WS-T
               MOVE VS-SECURITY-ID TO ST-SECURITY-ID(WS-T)
               MOVE 0 TO ST-INACTIVE-DATE(WS-T)
           ELSE
               ADD 1 TO WS-CHG-CNT
           END-IF
           IF VS-ADD OR VS-CHANGE
               MOVE VS-SYMBOL        TO ST-SYMBOL(WS-T)
               MOVE VS-EXCHANGE-MIC  TO ST-MIC(WS-T)
               MOVE VS-ASSET-CLASS   TO ST-CLASS(WS-T)
               MOVE VS-MATURITY-DATE TO ST-MATURITY(WS-T)
           END-IF
           MOVE VS-STATUS TO ST-STATUS(WS-T)
           IF VS-STATUS = 'INACTIVE'
               MOVE RX-BUS-DATE TO ST-INACTIVE-DATE(WS-T)
           END-IF
           MOVE RX-BUS-DATE TO VS-EFF-DATE
           WRITE DELTA-REC FROM REF-SECVEND-REC
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT
           DISPLAY 'REFB1100 ACCEPT ' VS-SECURITY-ID ' ' VS-ACTION
                   ' ' VS-STATUS.
       COPY WCPSTD.
