      *================================================================*
      * RSKB2100 - HOUSE CALL GENERATION AND SATISFACTION              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRSKCALL STEP RC010 (22:00 ET, AFTER JRSKMRGN). FOR EVERY  *
      * MARGIN ROW OF THE DAY (NOVL ROWS SKIPPED):                     *
      *  OPEN CALLS = THE ACCOUNT'S CALLS WITH STATUS OPEN OR LIQ.     *
      *  DEFICIENCY BELOW THE OPEN TOTAL (RSK-BR-022): THE DIFFERENCE  *
      *   MEETS THE CALLS OLDEST FIRST. A CASH DEPOSIT TODAY (PRT FLOW *
      *   IN > 0) MEETS ANY CALL; A MARKET RECOVERY ONLY CALLS NOT YET *
      *   PAST DUE (A PAST-DUE CALL STAYS LIQ, RC 4). A CALL BROUGHT   *
      *   TO ZERO IS MET (DATE, CASH / MKT).                           *
      *  DEFICIENCY ABOVE THE OPEN TOTAL (RSK-BR-021): A NEW HOUSE     *
      *   CALL FOR THE DIFFERENCE (SEQUENCE 02.. WHEN ONE WAS ALREADY  *
      *   ISSUED TODAY), DUE IN 2 BUSINESS DAYS (NYSE CALENDAR,        *
      *   REFU0010), SECURITIES TO SELL = AMOUNT / EFFECTIVE HOUSE     *
      *   RATE, LIQUIDATION ALLOWED WHEN EQUITY < 25% OF MV.           *
      *  EVERY UNMET CALL CARRIES TODAY'S DEFICIENCY AND EQUITY %.     *
      * OUTPUT: WCx.RSK.CALLS.KSDS. CALL EVENTS ARE LOGGED AS SEVERITY *
      *   00 ENTRIES ON THE RSK REJECTS FILE FOR THE DECISION REPORT.  *
      * RESTART: RE-RUNNABLE (THE OPEN TOTAL ALREADY MATCHES THE DAY'S *
      *   DEFICIENCY, SO A RERUN ISSUES AND MEETS NOTHING).            *
      * READ : RSKAMGN, PRTAVAL, REFCAL      I-O: RSKCALL              *
      * RULES: RSK-BR-021, RSK-BR-022                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RSKB2100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MG-FILE      ASSIGN TO RSKAMGN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS MGF-KEY FILE STATUS IS WS-FS-MG.
           SELECT AVAL-FILE    ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT CALL-FILE    ASSIGN TO RSKCALL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS MCF-KEY FILE STATUS IS WS-FS-MC.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MG-FILE.
       01  MGF-REC.
           05  MGF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  CALL-FILE.
       01  MCF-REC.
           05  MCF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY RSKCAMGN.
       COPY RSKCCALL.
       COPY PRTCAVAL.
       COPY WCCALLNK.
       01  WS-FS-MG                     PIC X(2).
       01  WS-FS-AV                     PIC X(2).
       01  WS-FS-MC                     PIC X(2).
       01  WS-MG-EOF                    PIC X(1) VALUE 'N'.
       01  WS-MC-EOF                    PIC X(1).
       01  WS-CT-CNT                    PIC 9(2) COMP.
       01  CX                           PIC 9(2) COMP.
       01  WS-CT-TABLE.
           05  WS-CT-KEY                PIC X(20) OCCURS 20 TIMES.
       01  WS-MAX-SEQ                   PIC 9(2).
       01  WS-OPEN-TOT                  PIC S9(13)V99 COMP-3.
       01  WS-DEFIC                     PIC S9(13)V99 COMP-3.
       01  WS-REDUCE                    PIC S9(13)V99 COMP-3.
       01  WS-TAKE                      PIC S9(13)V99 COMP-3.
       01  WS-NEW-AMT                   PIC S9(13)V99 COMP-3.
       01  WS-METHOD                    PIC X(4).
       01  WS-E-AMT                     PIC -(12)9.99.
       01  WS-CNT.
           05  WS-ISSUED                PIC 9(7) VALUE 0.
           05  WS-MET-CASH              PIC 9(7) VALUE 0.
           05  WS-MET-MKT               PIC 9(7) VALUE 0.
           05  WS-REDUCED               PIC 9(7) VALUE 0.
           05  WS-BLOCKED               PIC 9(7) VALUE 0.
       01  WS-ISSUED-AMT                PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RSKB2100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT MG-FILE AVAL-FILE
           OPEN I-O CALL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-MG NOT = '00' OR WS-FS-AV NOT = '00'
              OR WS-FS-MC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RSKB2100 FILES' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM UNTIL WS-MG-EOF = 'Y'
               READ MG-FILE INTO RSK-ACCTMGN-REC
                   AT END MOVE 'Y' TO WS-MG-EOF
               END-READ
               IF WS-MG-EOF NOT = 'Y' AND MG-DATE = RX-BUS-DATE
                  AND NOT MG-NOVL
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1000-ONE-ACCOUNT
               END-IF
           END-PERFORM
           MOVE WS-ISSUED-AMT TO WS-E-AMT
           DISPLAY 'RSKB2100 CALLS ISSUED ' WS-ISSUED ' AMOUNT '
                   WS-E-AMT ' MET CASH ' WS-MET-CASH ' MET MARKET '
                   WS-MET-MKT ' REDUCED ' WS-REDUCED ' BLOCKED '
                   WS-BLOCKED
           MOVE WS-ISSUED TO WS-CTL-COUNT
           MOVE WS-ISSUED-AMT TO WS-CTL-AMOUNT
           CLOSE MG-FILE AVAL-FILE CALL-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-ONE-ACCOUNT.
           PERFORM 1100-LOAD-CALLS
           MOVE MG-DEFICIENCY TO WS-DEFIC
           IF WS-CT-CNT = 0 AND WS-DEFIC = 0
               EXIT PARAGRAPH
           END-IF
           MOVE 'MKT ' TO WS-METHOD
           MOVE MG-ACCOUNT-NO TO AVF-KEY(1:10)
           MOVE RX-BUS-DATE   TO AVF-KEY(11:8)
           READ AVAL-FILE INTO PRT-ACCTVAL-REC
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-AV = '00' AND AV-FLOW-IN > 0
               MOVE 'CASH' TO WS-METHOD
           END-IF
           EVALUATE TRUE
               WHEN WS-OPEN-TOT > WS-DEFIC
                   COMPUTE WS-REDUCE = WS-OPEN-TOT - WS-DEFIC
                   PERFORM 2000-SATISFY
               WHEN WS-DEFIC > WS-OPEN-TOT
                   COMPUTE WS-NEW-AMT = WS-DEFIC - WS-OPEN-TOT
                   PERFORM 3000-ISSUE
               WHEN OTHER
                   CONTINUE
           END-EVALUATE
           PERFORM 4000-MARK-EVALUATED.
       1100-LOAD-CALLS.
           MOVE 0 TO WS-CT-CNT WS-MAX-SEQ WS-OPEN-TOT
           MOVE 'N' TO WS-MC-EOF
           MOVE LOW-VALUES TO MCF-KEY
           MOVE MG-ACCOUNT-NO TO MCF-KEY(1:10)
           START CALL-FILE KEY IS NOT LESS THAN MCF-KEY
               INVALID KEY MOVE 'Y' TO WS-MC-EOF
           END-START
           PERFORM UNTIL WS-MC-EOF = 'Y'
               READ CALL-FILE NEXT INTO RSK-CALL-REC
                   AT END MOVE 'Y' TO WS-MC-EOF
               END-READ
               IF WS-MC-EOF NOT = 'Y'
                   IF MC-ACCOUNT-NO NOT = MG-ACCOUNT-NO
                       MOVE 'Y' TO WS-MC-EOF
                   ELSE
                       IF MC-ISSUE-DATE = RX-BUS-DATE
                          AND MC-SEQ > WS-MAX-SEQ
                           MOVE MC-SEQ TO WS-MAX-SEQ
                       END-IF
                       IF MC-UNMET AND WS-CT-CNT < 20
                           ADD 1 TO WS-CT-CNT
                           MOVE MC-KEY TO WS-CT-KEY(WS-CT-CNT)
                           ADD MC-OPEN-AMT TO WS-OPEN-TOT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE RSK-BR-022 CALL SATISFACTION, OLDEST CALL FIRST
       2000-SATISFY.
           PERFORM VARYING CX FROM 1 BY 1
                   UNTIL CX > WS-CT-CNT OR WS-REDUCE = 0
               PERFORM 8000-READ-CALL
               IF MC-LIQ AND WS-METHOD = 'MKT '
                   ADD 1 TO WS-BLOCKED
                   MOVE 'RSK-BR-022' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   PERFORM 8200-CALL-KEY
                   MOVE 'MC-OPEN-AMT' TO ER-FIELD-NAME
                   MOVE MC-OPEN-AMT TO WS-E-AMT
                   MOVE WS-E-AMT TO ER-FIELD-VALUE
                   MOVE 'RECOVERY AFTER DUE DATE DOES NOT MEET THE CALL'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               ELSE
                   IF WS-REDUCE < MC-OPEN-AMT
                       MOVE WS-REDUCE TO WS-TAKE
                   ELSE
                       MOVE MC-OPEN-AMT TO WS-TAKE
                   END-IF
                   SUBTRACT WS-TAKE FROM MC-OPEN-AMT
                   SUBTRACT WS-TAKE FROM WS-REDUCE
                   MOVE 'RSK-BR-022' TO ER-RULE-ID
                   MOVE 0 TO ER-SEVERITY
                   PERFORM 8200-CALL-KEY
                   MOVE 'MC-OPEN-AMT' TO ER-FIELD-NAME
                   MOVE MC-OPEN-AMT TO WS-E-AMT
                   MOVE WS-E-AMT TO ER-FIELD-VALUE
                   IF MC-OPEN-AMT = 0
                       MOVE 'MET ' TO MC-STATUS
                       MOVE RX-BUS-DATE TO MC-MET-DATE
                       MOVE WS-METHOD TO MC-MET-BY
                       IF WS-METHOD = 'CASH'
                           ADD 1 TO WS-MET-CASH
                           MOVE 'CALL MET BY CASH DEPOSIT' TO ER-MESSAGE
                       ELSE
                           ADD 1 TO WS-MET-MKT
                           MOVE 'CALL MET BY MARKET RECOVERY BEFORE DUE'
                             TO ER-MESSAGE
                       END-IF
                   ELSE
                       ADD 1 TO WS-REDUCED
                       MOVE 'CALL PARTLY MET - OPEN AMOUNT REDUCED'
                         TO ER-MESSAGE
                   END-IF
                   PERFORM 9200-WRITE-REJECT
                   PERFORM 8100-REWRITE-CALL
               END-IF
           END-PERFORM.
      *> RULE RSK-BR-021 HOUSE CALL FOR THE UNCOVERED DEFICIENCY
       3000-ISSUE.
           INITIALIZE RSK-CALL-REC
           MOVE MG-ACCOUNT-NO TO MC-ACCOUNT-NO
           MOVE RX-BUS-DATE   TO MC-ISSUE-DATE
           COMPUTE MC-SEQ = WS-MAX-SEQ + 1
           MOVE 'HS'          TO MC-TYPE
           MOVE 'OPEN'        TO MC-STATUS
           MOVE WS-NEW-AMT    TO MC-ORIG-AMT MC-OPEN-AMT
           IF MG-HOUSE-REQ > 0
               COMPUTE MC-SELL-AMT ROUNDED =
                   WS-NEW-AMT * MG-MV-LONG / MG-HOUSE-REQ
           END-IF
           MOVE 'N' TO MC-LIQ-ALLOWED
           IF MG-LIQD
               MOVE 'Y' TO MC-LIQ-ALLOWED
           END-IF
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD '      TO CL-FUNCTION
           MOVE 'NYSE'      TO CL-CALENDAR-ID
           MOVE RX-BUS-DATE TO CL-DATE-IN
           MOVE 2           TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF NOT CL-OK
               MOVE 'U0110' TO RX-ABEND-CODE
               MOVE 'CALENDAR LOOKUP FAILED FOR THE CALL DUE DATE'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE CL-DATE-OUT TO MC-DUE-DATE
           MOVE MC-KEY TO MCF-KEY
           MOVE RX-RUN-ID TO MC-RUN-ID
           MOVE RSK-CALL-REC TO MCF-REC
           WRITE MCF-REC
           IF WS-FS-MC NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON RSKCALL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-ISSUED WS-WRITE-CNT
           ADD WS-NEW-AMT TO WS-ISSUED-AMT
           IF WS-CT-CNT < 20
               ADD 1 TO WS-CT-CNT
               MOVE MC-KEY TO WS-CT-KEY(WS-CT-CNT)
           END-IF
           MOVE 'RSK-BR-021' TO ER-RULE-ID
           MOVE 0 TO ER-SEVERITY
           PERFORM 8200-CALL-KEY
           MOVE 'MC-DUE-DATE' TO ER-FIELD-NAME
           MOVE MC-DUE-DATE TO ER-FIELD-VALUE
           MOVE WS-NEW-AMT TO WS-E-AMT
           MOVE SPACES TO ER-MESSAGE
           STRING 'HOUSE CALL ISSUED ' WS-E-AMT
                  DELIMITED BY SIZE INTO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT
           DISPLAY 'RSKB2100 ' MC-KEY ' ISSUED ' WS-E-AMT ' DUE '
                   MC-DUE-DATE ' LIQ ' MC-LIQ-ALLOWED.
       4000-MARK-EVALUATED.
           PERFORM VARYING CX FROM 1 BY 1 UNTIL CX > WS-CT-CNT
               PERFORM 8000-READ-CALL
               IF MC-UNMET
                   MOVE WS-DEFIC TO MC-LAST-DEFIC
                   MOVE RX-BUS-DATE TO MC-LAST-EVAL-DATE
                   MOVE MG-EQUITY-PCT TO MC-EQUITY-PCT
                   PERFORM 8100-REWRITE-CALL
               END-IF
           END-PERFORM.
       8000-READ-CALL.
           MOVE WS-CT-KEY(CX) TO MCF-KEY
           READ CALL-FILE INTO RSK-CALL-REC
               INVALID KEY
                   MOVE 'U0105' TO RX-ABEND-CODE
                   MOVE 'CALL VANISHED DURING THE RUN'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ.
       8100-REWRITE-CALL.
           MOVE RX-RUN-ID TO MC-RUN-ID
           MOVE RSK-CALL-REC TO MCF-REC
           REWRITE MCF-REC
           IF WS-FS-MC NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON RSKCALL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF.
       8200-CALL-KEY.
           MOVE SPACES TO ER-RECORD-KEY
           STRING MC-ACCOUNT-NO ' ' MC-ISSUE-DATE ' ' MC-SEQ
                  DELIMITED BY SIZE INTO ER-RECORD-KEY.
       COPY WCPSTD.
