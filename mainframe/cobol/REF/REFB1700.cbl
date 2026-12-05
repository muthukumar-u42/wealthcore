      *================================================================*
      * REFB1700 - CORPORATE-ACTION CALENDAR LOAD AND EFFECTIVE EVENTS *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JREFCACL STEP RC020 (16:00 ET DAILY, BEFORE THE PRICE LOAD).*
      * PASS 1 LOADS THE ANNOUNCEMENT FEED (WCFILHDR FRAMED) INTO      *
      *   WCx.REF.CACAL.KSDS: ADD / CHANGE / CANCEL, WITH EDITS ON THE *
      *   SECURITY, EVENT TYPE, SPLIT RATIO DIRECTION, DATES AND THE   *
      *   EX-DATE BEING AN NYSE BUSINESS DAY.                          *
      * PASS 2 WALKS THE CALENDAR: EVENTS GOING EX TODAY THAT CHANGE   *
      *   REFERENCE DATA ARE APPLIED TO THE SECURITY MASTER (DLST ->   *
      *   STATUS DELISTED, NAME -> NEW SYMBOL); SPLITS ARE PICKED UP BY*
      *   REFB2200 (REF-BR-024). EVENTS IN THE NEXT 5 BUSINESS DAYS    *
      *   ARE LISTED FOR THE PRICING AND CPA DESKS.                    *
      * CPA OWNS ENTITLEMENTS; REF ONLY KEEPS THE DATES AND RATIOS.    *
      * I-O: CACAL, REFSEC   READ: CORPIN, REFCAL                       *
      * RULES : REF-BR-004, REF-BR-010, REF-BR-024, WC-TRC-001          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFB1700.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CORP-FILE    ASSIGN TO CORPIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT CAC-FILE     ASSIGN TO CACAL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS CCF-KEY FILE STATUS IS WS-FS-CC.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CORP-FILE RECORDING MODE F.
       01  CORP-REC                     PIC X(150).
       FD  CAC-FILE.
       01  CCF-REC.
           05  CCF-KEY                  PIC X(24).
           05  FILLER                   PIC X(126).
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
       01  WS-FS-CC                     PIC X(2).
       01  WS-FS-SM                     PIC X(2).
       01  WS-OK                        PIC X(1).
           88  EVENT-OK                     VALUE 'Y'.
       01  WS-RULE                      PIC X(12).
       01  WS-MSG                       PIC X(120).
       01  WS-HORIZON                   PIC 9(8).
       01  WS-ACTION                    PIC X(1).
       01  WS-FEED-IMAGE                PIC X(150).
       01  WS-EFF-CNT                   PIC 9(5) VALUE 0.
       01  WS-ED-RATE                   PIC -(5)9.9(6).
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCCACL.
       COPY WCCALLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'REFB1700' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT CORP-FILE
           OPEN I-O CAC-FILE SEC-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-CC NOT = '00' OR WS-FS-SM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CACAL OR REFSEC' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1100-READ-HEADER
           IF WS-EOF = 'Y'
               DISPLAY 'REFB1700 NO ANNOUNCEMENT FEED TODAY - CALENDAR'
                       ' WALK ONLY'
           ELSE
               PERFORM 1200-READ-NEXT
           END-IF
           PERFORM UNTIL WS-EOF = 'Y'
               PERFORM 2000-ONE-EVENT
               PERFORM 1200-READ-NEXT
           END-PERFORM
           MOVE 'ADD '      TO CL-FUNCTION
           MOVE 'NYSE '     TO CL-CALENDAR-ID
           MOVE RX-BUS-DATE TO CL-DATE-IN
           MOVE 5           TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-DATE-OUT TO WS-HORIZON
           PERFORM 5000-WALK-CALENDAR
           DISPLAY 'REFB1700 EVENTS APPLIED TO THE MASTER ' WS-EFF-CNT
           CLOSE CORP-FILE CAC-FILE SEC-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE WC-TRC-001 FEED MUST CARRY A VALID HEADER/TRAILER
      *    PARM=OPTIONAL LANDING: NO FEED -> EMPTY FILE, NO HEADER
       1100-READ-HEADER.
           READ CORP-FILE
               AT END MOVE 'Y' TO WS-EOF
           END-READ
           IF WS-EOF = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE CORP-REC(1:150) TO WC-FILHDR-REC
           MOVE 'CHKH'      TO FH-CTL-FUNCTION
           MOVE 'CORPACT'   TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE TO FH-CTL-BUS-DATE
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           IF FH-CTL-RESULT NOT = '00'
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       1200-READ-NEXT.
           READ CORP-FILE
               AT END
                   MOVE 'U0103' TO RX-ABEND-CODE
                   MOVE 'CORPIN ENDED WITHOUT A TRAILER'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           IF CORP-REC(1:10) = 'TLCORPACT '
               MOVE CORP-REC(1:150) TO WC-FILHDR-REC
               MOVE 'CHKT' TO FH-CTL-FUNCTION
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
               IF FH-CTL-RESULT NOT = '00'
                   MOVE 'U0104' TO RX-ABEND-CODE
                   MOVE FH-CTL-MESSAGE TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               MOVE 'Y' TO WS-EOF
           ELSE
               MOVE CORP-REC TO REF-CACAL-REC WS-FEED-IMAGE
               ADD 1 TO WS-READ-CNT
               MOVE 'ACC '         TO FH-CTL-FUNCTION
               MOVE CC-RATIO-NEW   TO FH-CTL-AMOUNT
               MOVE CC-EVENT-ID    TO FH-CTL-KEY
               CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           END-IF.
      *----------------------------------------------------------------*
       2000-ONE-EVENT.
           MOVE 'Y' TO WS-OK
           MOVE CC-ACTION TO WS-ACTION
           PERFORM 2100-EDITS
           IF EVENT-OK
               PERFORM 3000-APPLY
           END-IF
           IF NOT EVENT-OK
               MOVE WS-RULE        TO ER-RULE-ID
               MOVE 4              TO ER-SEVERITY
               MOVE CC-EVENT-ID    TO ER-RECORD-KEY
               MOVE CC-SECURITY-ID TO ER-FIELD-VALUE
               MOVE WS-MSG         TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       2100-EDITS.
           MOVE CC-SECURITY-ID TO SMF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY
                   MOVE 'REF-BR-004' TO WS-RULE
                   MOVE 'EVENT FOR A SECURITY NOT ON THE MASTER'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
           END-READ
           IF SM-STATUS = 'INACTIVE'
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'EVENT FOR AN INACTIVE SECURITY' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF WS-ACTION = 'X'
               EXIT PARAGRAPH
           END-IF
           IF WS-ACTION NOT = 'A' AND NOT = 'C'
               MOVE 'REF-BR-004' TO WS-RULE
               MOVE 'ACTION MUST BE A, C OR X' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
           IF CC-EX-DATE < RX-BUS-DATE
               MOVE 'REF-BR-024' TO WS-RULE
               MOVE 'EX-DATE ALREADY PASSED' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
      *> RULE REF-BR-010 EX-DATE MUST BE AN NYSE BUSINESS DAY
           MOVE 'ISBD'     TO CL-FUNCTION
           MOVE 'NYSE '    TO CL-CALENDAR-ID
           MOVE CC-EX-DATE TO CL-DATE-IN
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF CL-IS-BUS-DAY NOT = 'Y'
               MOVE 'REF-BR-010' TO WS-RULE
               MOVE 'EX-DATE IS NOT AN NYSE BUSINESS DAY' TO WS-MSG
               MOVE 'N' TO WS-OK
               EXIT PARAGRAPH
           END-IF
      *> RULE REF-BR-024 SPLIT RATIO DIRECTION (NEW:OLD)
           EVALUATE CC-EVENT-TYPE
               WHEN 'SPLT'
               WHEN 'SDIV'
                   IF CC-RATIO-OLD = 0 OR CC-RATIO-NEW NOT >
                      CC-RATIO-OLD
                       MOVE 'REF-BR-024' TO WS-RULE
                       MOVE 'FORWARD SPLIT NEEDS NEW > OLD > 0'
                         TO WS-MSG
                       MOVE 'N' TO WS-OK
                   END-IF
               WHEN 'RSPL'
                   IF CC-RATIO-NEW = 0 OR CC-RATIO-NEW NOT <
                      CC-RATIO-OLD
                       MOVE 'REF-BR-024' TO WS-RULE
                       MOVE 'REVERSE SPLIT NEEDS 0 < NEW < OLD'
                         TO WS-MSG
                       MOVE 'N' TO WS-OK
                   END-IF
               WHEN 'CDIV'
                   IF CC-CASH-RATE NOT > 0 OR
                      CC-PAY-DATE < CC-RECORD-DATE
                       MOVE 'REF-BR-024' TO WS-RULE
                       MOVE 'CASH DIVIDEND NEEDS RATE > 0, PAY >= REC'
                         TO WS-MSG
                       MOVE 'N' TO WS-OK
                   END-IF
               WHEN 'NAME'
                   IF CC-NEW-SYMBOL = SPACES
                       MOVE 'REF-BR-003' TO WS-RULE
                       MOVE 'NAME CHANGE WITHOUT A NEW SYMBOL' TO WS-MSG
                       MOVE 'N' TO WS-OK
                   END-IF
               WHEN 'DLST'
                   CONTINUE
               WHEN OTHER
                   MOVE 'REF-BR-024' TO WS-RULE
                   MOVE 'UNKNOWN EVENT TYPE' TO WS-MSG
                   MOVE 'N' TO WS-OK
           END-EVALUATE.
       3000-APPLY.
           MOVE CC-KEY TO CCF-KEY
           READ CAC-FILE
               INVALID KEY MOVE '23' TO WS-FS-CC
           END-READ
           EVALUATE TRUE
               WHEN WS-ACTION = 'A' AND WS-FS-CC = '23'
                   MOVE RX-BUS-DATE TO CC-LOAD-DATE
                   MOVE SPACE TO CC-ACTION
                   IF CC-STATUS = SPACES
                       MOVE 'ANN' TO CC-STATUS
                   END-IF
                   MOVE REF-CACAL-REC TO CCF-REC
                   WRITE CCF-REC
               WHEN WS-FS-CC = '23'
                   MOVE 'REF-BR-024' TO WS-RULE
                   MOVE 'CHANGE/CANCEL FOR AN EVENT NOT ON THE CALENDAR'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
               WHEN WS-ACTION = 'A'
                   MOVE 'REF-BR-024' TO WS-RULE
                   MOVE 'EVENT ALREADY ON THE CALENDAR - SEND A CHANGE'
                     TO WS-MSG
                   MOVE 'N' TO WS-OK
                   EXIT PARAGRAPH
               WHEN WS-ACTION = 'X'
                   MOVE CCF-REC TO REF-CACAL-REC
                   MOVE 'CXL' TO CC-STATUS
                   MOVE REF-CACAL-REC TO CCF-REC
                   REWRITE CCF-REC
               WHEN OTHER
                   MOVE RX-BUS-DATE TO CC-LOAD-DATE
                   MOVE SPACE TO CC-ACTION
                   MOVE REF-CACAL-REC TO CCF-REC
                   REWRITE CCF-REC
           END-EVALUATE
           ADD 1 TO WS-WRITE-CNT WS-CTL-COUNT
           DISPLAY 'REFB1700 ' WS-ACTION ' ' CC-SECURITY-ID ' '
                   CC-EX-DATE ' ' CC-EVENT-TYPE ' ' CC-STATUS.
      *----------------------------------------------------------------*
       5000-WALK-CALENDAR.
           MOVE LOW-VALUES TO CCF-KEY
           MOVE 'N' TO WS-EOF
           START CAC-FILE KEY IS NOT LESS THAN CCF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL WS-EOF = 'Y'
               READ CAC-FILE NEXT INTO REF-CACAL-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y' AND NOT CC-CANCELLED
                   IF CC-EX-DATE = RX-BUS-DATE
                       PERFORM 5100-EFFECTIVE-TODAY
                   END-IF
                   IF CC-EX-DATE >= RX-BUS-DATE AND
                      CC-EX-DATE <= WS-HORIZON
                       MOVE CC-CASH-RATE TO WS-ED-RATE
                       DISPLAY 'REFB1700 UPCOMING ' CC-EX-DATE ' '
                               CC-SECURITY-ID ' ' CC-EVENT-TYPE ' '
                               CC-RATIO-NEW ':' CC-RATIO-OLD ' '
                               WS-ED-RATE ' ' CC-STATUS
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE REF-BR-004 DELISTING / NAME CHANGE EFFECTIVE ON THE EX-DATE
       5100-EFFECTIVE-TODAY.
           IF CC-EVENT-TYPE NOT = 'DLST' AND NOT = 'NAME'
               EXIT PARAGRAPH
           END-IF
           MOVE CC-SECURITY-ID TO SMF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF CC-EVENT-TYPE = 'DLST'
               IF SM-STATUS = 'ACTIVE' OR SM-STATUS = 'HALTED'
                   MOVE 'DELISTED' TO SM-STATUS
               ELSE
                   EXIT PARAGRAPH
               END-IF
           ELSE
               IF SM-SYMBOL = CC-NEW-SYMBOL
                   EXIT PARAGRAPH
               END-IF
               MOVE CC-NEW-SYMBOL TO SM-SYMBOL
           END-IF
           MOVE RX-BUS-DATE TO SM-LAST-MAINT-DATE
           MOVE REF-SECMAST-REC TO SMF-REC
           REWRITE SMF-REC
           ADD 1 TO WS-EFF-CNT
           DISPLAY 'WC.EVT.REF.SECURITY.CHANGED ' SM-SECURITY-ID ' '
                   CC-EVENT-TYPE ' ' SM-STATUS ' ' SM-SYMBOL.
       COPY WCPSTD.
