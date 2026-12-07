      *================================================================*
      * CPAB1200 - CORPORATE-ACTION MULTI-SOURCE SCRUB (GOLDEN COPY)   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCPAANNL STEP CA010 (CPA-EOD 19:00 ET, AFTER THE REF       *
      * CALENDAR LOAD JREFCACL). WALKS WCx.REF.CACAL.KSDS (THE LATEST  *
      * VENDOR VIEW OF EACH EVENT) AND MAINTAINS THE CPA GOLDEN COPY   *
      * WCx.CPA.EVENT.KSDS:                                            *
      *   NEW EVENT          -> ANNOUNCD, SOURCE 1 = THE VENDOR        *
      *   SECOND VENDOR, SAME TERMS -> CONFIRMD (CPA-BR-001)           *
      *   SECOND VENDOR, OTHER TERMS -> STAYS ANNOUNCD, RC 4 FOR THE   *
      *                        CA ANALYST (CPA-BR-001)                 *
      *   SAME VENDOR CORRECTS AN ANNOUNCD EVENT -> TERMS REPLACED     *
      *   TERMS CHANGE ON A CONFIRMD EVENT BEFORE THE SNAPSHOT ->      *
      *                        BACK TO ANNOUNCD, RECONFIRM (RC 4)      *
      *   ANY CHANGE OR CANCEL AFTER THE SNAPSHOT -> RC 8, REVERSAL    *
      *                        AND REPROCESSING REQUIRED (CPA-BR-002)  *
      *   VENDOR CANCEL BEFORE THE SNAPSHOT -> CANCLD                  *
      * KEY DATES (CPA-BR-010/011): A CASH DIVIDEND BELOW 25% OF THE   *
      * LAST PRICE MUST HAVE EX = RECORD; A LARGE ONE (AND STOCK       *
      * DIVIDENDS / SPLITS OF 25% OR MORE) GOES EX AFTER THE PAY DATE  *
      * (DUE-BILL PERIOD). A MISMATCH IS REPORTED (RC 4).              *
      * NAME CHANGES AND DELISTINGS STAY IN REF (NO ENTITLEMENT).      *
      * RESTART: RE-RUNNABLE (AN UNCHANGED EVENT IS LEFT AS IS).       *
      * I-O  : CPAEVNT   READ: CACAL, REFSEC                           *
      * RULES: CPA-BR-001, CPA-BR-002, CPA-BR-010, CPA-BR-011          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CPAB1200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CAC-FILE     ASSIGN TO CACAL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CCF-KEY FILE STATUS IS WS-FS-CC.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT EVT-FILE     ASSIGN TO CPAEVNT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS EVF-KEY FILE STATUS IS WS-FS-EV.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CAC-FILE.
       01  CCF-REC.
           05  CCF-KEY                  PIC X(24).
           05  FILLER                   PIC X(126).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  EVT-FILE.
       01  EVF-REC.
           05  EVF-KEY                  PIC X(16).
           05  FILLER                   PIC X(224).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY REFCCACL.
       COPY REFCSECM.
       COPY CPACEVNT.
       01  WS-FS-CC                     PIC X(2).
       01  WS-FS-SM                     PIC X(2).
       01  WS-FS-EV                     PIC X(2).
       01  WS-CC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-SAME-TERMS                PIC X(1).
       01  WS-RATE                      PIC S9(5)V9(6) COMP-3.
       01  WS-PCT                       PIC S9(5)V9(6) COMP-3.
       01  WS-ACTION                    PIC X(10).
       01  WS-E-RATE                    PIC Z(4)9.999999.
       01  WS-CNT.
           05  WS-NEW                   PIC 9(7) VALUE 0.
           05  WS-CONFIRMED             PIC 9(7) VALUE 0.
           05  WS-CHANGED               PIC 9(7) VALUE 0.
           05  WS-CANCELLED             PIC 9(7) VALUE 0.
           05  WS-UNCHANGED             PIC 9(7) VALUE 0.
           05  WS-SKIPPED               PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CPAB1200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CAC-FILE SEC-FILE
           OPEN I-O EVT-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CC NOT = '00' OR WS-FS-EV NOT = '00'
              OR WS-FS-SM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CACAL / REFSEC / CPAEVNT'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE LOW-VALUES TO CCF-KEY
           START CAC-FILE KEY IS NOT LESS THAN CCF-KEY
               INVALID KEY MOVE 'Y' TO WS-CC-EOF
           END-START
           PERFORM UNTIL WS-CC-EOF = 'Y'
               READ CAC-FILE NEXT INTO REF-CACAL-REC
                   AT END MOVE 'Y' TO WS-CC-EOF
               END-READ
               IF WS-CC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE-VENDOR-EVENT
               END-IF
           END-PERFORM
           DISPLAY 'CPAB1200 CALENDAR READ ' WS-READ-CNT ' NEW ' WS-NEW
                   ' CONFIRMED ' WS-CONFIRMED ' CHANGED ' WS-CHANGED
                   ' CANCELLED ' WS-CANCELLED
           DISPLAY 'CPAB1200 UNCHANGED ' WS-UNCHANGED
                   ' NOT A CPA EVENT ' WS-SKIPPED
           COMPUTE WS-CTL-COUNT = WS-NEW + WS-CONFIRMED + WS-CHANGED
                                + WS-CANCELLED
           CLOSE CAC-FILE SEC-FILE EVT-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-ONE-VENDOR-EVENT.
           IF CC-EVENT-TYPE NOT = 'CDIV' AND NOT = 'SDIV'
              AND NOT = 'SPLT' AND NOT = 'RSPL'
               ADD 1 TO WS-SKIPPED
               EXIT PARAGRAPH
           END-IF
           MOVE CC-EVENT-ID TO EVF-KEY
           READ EVT-FILE INTO CPA-EVENT-REC
               INVALID KEY MOVE '23' TO WS-FS-EV
           END-READ
           IF WS-FS-EV = '23'
               IF NOT CC-CANCELLED
                   PERFORM 2000-NEW-EVENT
               END-IF
               EXIT PARAGRAPH
           END-IF
           IF EV-CANCELLED
               ADD 1 TO WS-UNCHANGED
               EXIT PARAGRAPH
           END-IF
           IF CC-CANCELLED
               PERFORM 3000-CANCEL
               EXIT PARAGRAPH
           END-IF
           PERFORM 1100-COMPARE-TERMS
           EVALUATE TRUE
               WHEN WS-SAME-TERMS = 'Y' AND EV-ANNOUNCED
                    AND CC-SOURCE NOT = EV-SOURCE-1
                   PERFORM 4000-CONFIRM
               WHEN WS-SAME-TERMS = 'Y'
                   ADD 1 TO WS-UNCHANGED
               WHEN NOT EV-ANNOUNCED AND NOT EV-CONFIRMED
      *> RULE CPA-BR-002 CHANGE AFTER THE SNAPSHOT NEEDS A REVERSAL
                   MOVE 'CPA-BR-002' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE 'EV-STATUS' TO ER-FIELD-NAME
                   MOVE EV-STATUS TO ER-FIELD-VALUE
                   MOVE 'TERMS CHANGED AFTER SNAPSHOT - REPROCESS'
                     TO ER-MESSAGE
                   PERFORM 8000-REJECT
               WHEN EV-ANNOUNCED AND CC-SOURCE NOT = EV-SOURCE-1
      *> RULE CPA-BR-001 TWO VENDOR SOURCES DISAGREE
                   MOVE 'CPA-BR-001' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE 'CC-SOURCE' TO ER-FIELD-NAME
                   MOVE CC-SOURCE TO ER-FIELD-VALUE
                   MOVE 'SOURCES DISAGREE ON TERMS - CA ANALYST REVIEW'
                     TO ER-MESSAGE
                   PERFORM 8000-REJECT
               WHEN EV-ANNOUNCED
                   PERFORM 5000-REPLACE-TERMS
                   MOVE 'CORRECTED' TO WS-ACTION
                   PERFORM 7000-REWRITE
                   ADD 1 TO WS-CHANGED
               WHEN OTHER
                   PERFORM 5000-REPLACE-TERMS
                   MOVE 'ANNOUNCD' TO EV-STATUS
                   MOVE CC-SOURCE TO EV-SOURCE-1
                   MOVE SPACES TO EV-SOURCE-2
                   MOVE 1 TO EV-SOURCE-CNT
                   MOVE 'RECONFIRM' TO WS-ACTION
                   PERFORM 7000-REWRITE
                   ADD 1 TO WS-CHANGED
                   MOVE 'CPA-BR-001' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE 'CC-SOURCE' TO ER-FIELD-NAME
                   MOVE CC-SOURCE TO ER-FIELD-VALUE
                   MOVE 'CONFIRMED EVENT CHANGED - RECONFIRM'
                     TO ER-MESSAGE
                   PERFORM 8000-REJECT
           END-EVALUATE.
       1100-COMPARE-TERMS.
           MOVE 'Y' TO WS-SAME-TERMS
           MOVE CC-CASH-RATE TO WS-RATE
           IF CC-EVENT-TYPE NOT = EV-EVENT-TYPE
              OR CC-EX-DATE NOT = EV-EX-DATE
              OR CC-RECORD-DATE NOT = EV-RECORD-DATE
              OR CC-PAY-DATE NOT = EV-PAY-DATE
              OR CC-RATIO-NEW NOT = EV-RATIO-NEW
              OR CC-RATIO-OLD NOT = EV-RATIO-OLD
              OR WS-RATE NOT = EV-RATE
               MOVE 'N' TO WS-SAME-TERMS
           END-IF.
      *----------------------------------------------------------------*
       2000-NEW-EVENT.
           INITIALIZE CPA-EVENT-REC
           MOVE CC-EVENT-ID    TO EV-EVENT-ID
           MOVE CC-LOAD-DATE   TO EV-ANNOUNCE-DATE
           PERFORM 5000-REPLACE-TERMS
           MOVE 'ANNOUNCD'     TO EV-STATUS
           MOVE 'Y'            TO EV-MANDATORY
           MOVE CC-SOURCE      TO EV-SOURCE-1
           MOVE 1              TO EV-SOURCE-CNT
           MOVE 'NEW' TO WS-ACTION
           MOVE RX-BUS-DATE    TO EV-STATUS-DATE
           MOVE RX-RUN-ID      TO EV-LAST-RUN-ID
           MOVE CPA-EVENT-REC  TO EVF-REC
           WRITE EVF-REC
           IF WS-FS-EV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON CPAEVNT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-NEW WS-WRITE-CNT
           PERFORM 7100-SHOW.
       3000-CANCEL.
           IF EV-ANNOUNCED OR EV-CONFIRMED
               MOVE 'CANCLD  ' TO EV-STATUS
               MOVE 'CANCELLED' TO WS-ACTION
               PERFORM 7000-REWRITE
               ADD 1 TO WS-CANCELLED
           ELSE
               MOVE 'CPA-BR-002' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE 'EV-STATUS' TO ER-FIELD-NAME
               MOVE EV-STATUS TO ER-FIELD-VALUE
               MOVE 'CANCEL AFTER SNAPSHOT - REVERSE ENTITLEMENTS'
                 TO ER-MESSAGE
               PERFORM 8000-REJECT
           END-IF.
      *> RULE CPA-BR-001 SECOND INDEPENDENT SOURCE WITH THE SAME TERMS
       4000-CONFIRM.
           MOVE 'CONFIRMD' TO EV-STATUS
           MOVE CC-SOURCE  TO EV-SOURCE-2
           MOVE 2          TO EV-SOURCE-CNT
           MOVE 'CONFIRMED' TO WS-ACTION
           PERFORM 7000-REWRITE
           ADD 1 TO WS-CONFIRMED.
      *> RULE CPA-BR-010 / CPA-BR-011 KEY DATES UNDER T+1
       5000-REPLACE-TERMS.
           MOVE CC-EVENT-TYPE  TO EV-EVENT-TYPE
           MOVE CC-SECURITY-ID TO EV-SECURITY-ID
           MOVE CC-NEW-SYMBOL  TO EV-NEW-SECURITY-ID
           MOVE CC-EX-DATE     TO EV-EX-DATE
           MOVE CC-RECORD-DATE TO EV-RECORD-DATE
           MOVE CC-PAY-DATE    TO EV-PAY-DATE
           MOVE CC-RATIO-NEW   TO EV-RATIO-NEW
           MOVE CC-RATIO-OLD   TO EV-RATIO-OLD
           MOVE CC-CASH-RATE   TO EV-RATE
           IF EV-RECORD-DATE = 0
               MOVE EV-EX-DATE TO EV-RECORD-DATE
           END-IF
           MOVE 'N' TO EV-DUE-BILL
           MOVE 0 TO WS-PCT
           EVALUATE CC-EVENT-TYPE
               WHEN 'CDIV'
                   MOVE CC-SECURITY-ID TO SMF-KEY
                   READ SEC-FILE INTO REF-SECMAST-REC
                       INVALID KEY MOVE 0 TO SM-LAST-PRICE
                   END-READ
                   IF SM-LAST-PRICE > 0
                       COMPUTE WS-PCT ROUNDED =
                               EV-RATE / SM-LAST-PRICE * 100
                   END-IF
               WHEN 'SPLT'
               WHEN 'SDIV'
                   IF EV-RATIO-OLD > 0
                       COMPUTE WS-PCT ROUNDED =
                         (EV-RATIO-NEW - EV-RATIO-OLD) / EV-RATIO-OLD
                         * 100
                   END-IF
           END-EVALUATE
           IF WS-PCT >= 25
               MOVE 'Y' TO EV-DUE-BILL
               IF EV-EX-DATE NOT > EV-PAY-DATE
                   MOVE 'CPA-BR-011' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE 'EV-EX-DATE' TO ER-FIELD-NAME
                   MOVE EV-EX-DATE TO ER-FIELD-VALUE
                   MOVE 'LARGE DISTRIBUTION: EX MUST FOLLOW PAY DATE'
                     TO ER-MESSAGE
                   PERFORM 8000-REJECT
               END-IF
           ELSE
               IF CC-EVENT-TYPE = 'CDIV'
                  AND EV-EX-DATE NOT = EV-RECORD-DATE
                   MOVE 'CPA-BR-010' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE 'EV-EX-DATE' TO ER-FIELD-NAME
                   MOVE EV-EX-DATE TO ER-FIELD-VALUE
                   MOVE 'REGULAR DIVIDEND: EX MUST EQUAL RECORD DATE'
                     TO ER-MESSAGE
                   PERFORM 8000-REJECT
               END-IF
           END-IF.
       7000-REWRITE.
           MOVE RX-BUS-DATE   TO EV-STATUS-DATE
           MOVE RX-RUN-ID     TO EV-LAST-RUN-ID
           MOVE CPA-EVENT-REC TO EVF-REC
           REWRITE EVF-REC
           IF WS-FS-EV NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CPAEVNT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT
           PERFORM 7100-SHOW.
       7100-SHOW.
           MOVE EV-RATE TO WS-E-RATE
           DISPLAY 'CPAB1200 ' WS-ACTION ' ' EV-EVENT-ID ' '
                   EV-EVENT-TYPE ' ' EV-SECURITY-ID ' EX ' EV-EX-DATE
                   ' REC ' EV-RECORD-DATE ' PAY ' EV-PAY-DATE ' '
                   WS-E-RATE ' ' EV-RATIO-NEW ':' EV-RATIO-OLD ' '
                   EV-STATUS ' ' EV-SOURCE-1 ' ' EV-SOURCE-2.
       8000-REJECT.
           MOVE CC-EVENT-ID TO ER-RECORD-KEY
           PERFORM 9200-WRITE-REJECT
           DISPLAY 'CPAB1200 ' ER-RULE-ID ' ' CC-EVENT-ID ' '
                   ER-MESSAGE.
       COPY WCPSTD.
