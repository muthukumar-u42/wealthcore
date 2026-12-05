      *================================================================*
      * REFB1150 - SECURITY MASTER DELTA APPLY                         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFSECL STEP RS040. APPLIES THE VALIDATED, SORTED DELTA   *
      * (REFB1100 -> SORT REFSSECV) TO WCx.REF.SECMAST.KSDS:            *
      *  A  WRITE A NEW MASTER RECORD (NO PRICE UNTIL THE FIRST LOAD)  *
      *  C  REPLACE THE DESCRIPTIVE FIELDS; PRICE, STATUS AND PRICE    *
      *     QUALITY FIELDS ARE OWNED BY THE PRICE LOAD AND STAY        *
      *  S/I SET THE STATUS (INACTIVE ALSO STAMPS SM-INACTIVE-DATE,    *
      *     WHICH REF-BR-003 USES FOR SYMBOL REUSE)                    *
      * EVERY APPLIED CHANGE IS ANNOUNCED AS WC.EVT.REF.SECURITY.      *
      * CHANGED (SYSOUT LINE PICKED UP BY THE ARTEMIS BRIDGE).         *
      * RESTART: RE-RUNNABLE - AN ADD THAT FINDS THE RECORD (STATUS 22)*
      * IS APPLIED AS A CHANGE.                                        *
      * RULES : REF-BR-003, REF-BR-004                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB1150.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DELTA-FILE   ASSIGN TO SECDLTA
               ORGANIZATION IS SEQUENTIAL.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  DELTA-FILE RECORDING MODE F.
       01  DELTA-REC                    PIC X(800).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-SM                     PIC X(2).
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCSECV.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFB1150' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT DELTA-FILE
           OPEN I-O SEC-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-SM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON REFSEC' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL WS-EOF = 'Y'
               READ DELTA-FILE INTO REF-SECVEND-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-APPLY
               END-IF
           END-PERFORM
           CLOSE DELTA-FILE SEC-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-APPLY.
           MOVE VS-SECURITY-ID TO SMF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY MOVE '23' TO WS-FS-SM
           END-READ
           EVALUATE TRUE
               WHEN VS-ADD AND WS-FS-SM = '23'
                   INITIALIZE REF-SECMAST-REC
                   PERFORM 3000-DESCRIPTIVE
                   MOVE VS-STATUS TO SM-STATUS
                   MOVE 'N' TO SM-RESTRICTED SM-REG201-FLAG
                               SM-FRACTIONAL-OK
                   MOVE 'Y' TO SM-SEC31-COVERED SM-TAF-COVERED
                               SM-EASY-TO-BORROW
                   IF SM-IS-DEBT
                       MOVE 'N' TO SM-SEC31-COVERED
                   END-IF
                   MOVE REF-SECMAST-REC TO SMF-REC
                   WRITE SMF-REC
               WHEN WS-FS-SM = '23'
                   MOVE 'REF-BR-004'   TO ER-RULE-ID
                   MOVE 8              TO ER-SEVERITY
                   MOVE VS-SECURITY-ID TO ER-RECORD-KEY
                   MOVE 'DELTA FOR A SECURITY NOT ON THE MASTER'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
               WHEN VS-ADD OR VS-CHANGE
                   PERFORM 3000-DESCRIPTIVE
                   MOVE REF-SECMAST-REC TO SMF-REC
                   REWRITE SMF-REC
               WHEN OTHER
                   MOVE VS-STATUS TO SM-STATUS
                   IF VS-STATUS = 'INACTIVE'
                       MOVE RX-BUS-DATE TO SM-INACTIVE-DATE
                   END-IF
                   MOVE RX-BUS-DATE TO SM-LAST-MAINT-DATE
                   MOVE REF-SECMAST-REC TO SMF-REC
                   REWRITE SMF-REC
           END-EVALUATE
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT
           DISPLAY 'WC.EVT.REF.SECURITY.CHANGED ' SM-SECURITY-ID ' '
                   VS-ACTION ' ' SM-STATUS ' ' SM-SYMBOL.
       3000-DESCRIPTIVE.
           MOVE VS-SECURITY-ID   TO SM-SECURITY-ID
           MOVE VS-CUSIP         TO SM-CUSIP
           MOVE VS-ISIN          TO SM-ISIN
           MOVE VS-SYMBOL        TO SM-SYMBOL
           MOVE VS-DESCRIPTION   TO SM-DESCRIPTION
           MOVE VS-ASSET-CLASS   TO SM-ASSET-CLASS
           MOVE VS-SUB-TYPE      TO SM-SUB-TYPE
           MOVE VS-ISSUER-ID     TO SM-ISSUER-ID
           MOVE VS-EXCHANGE-MIC  TO SM-EXCHANGE-MIC
           MOVE VS-COUNTRY       TO SM-COUNTRY
           MOVE VS-CURRENCY      TO SM-CURRENCY
           MOVE VS-PRICE-MULT    TO SM-PRICE-MULT
           MOVE VS-LOT-SIZE      TO SM-LOT-SIZE
           MOVE VS-RISK-CLASS    TO SM-RISK-CLASS
           MOVE VS-MARGINABLE    TO SM-MARGINABLE
           MOVE VS-DTC-ELIGIBLE  TO SM-DTC-ELIGIBLE
           MOVE VS-CNS-ELIGIBLE  TO SM-CNS-ELIGIBLE
           MOVE VS-SETTLE-CAL    TO SM-SETTLE-CAL
           MOVE VS-MATURITY-DATE TO SM-MATURITY-DATE
           MOVE RX-BUS-DATE      TO SM-LAST-MAINT-DATE.
       COPY WCPSTD.
