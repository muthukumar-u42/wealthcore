      *================================================================*
      * RECB1900 - TRADE-RECORD LIFECYCLE CLOSE                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRECLIFE STEP RC010, LAST JOB OF THE DAILY STREAM.         *
      * A BOOKED RECORD IS CLOSED (MT THEN CL) WHEN:                   *
      *   STL STATUS ST; POS LOT ACTION DONE; CSH MOVE DONE; GLX JOURNA*
      *   PRESENT WITH DR = CR; A COMMISSION-BEARING TRADE HAS ITS ADV *
      *   PAYOUT LEGS; AND NO OPEN BREAK EXISTS FOR THE TRADE.         *
      * A RECORD STILL OPEN MORE THAN 5 BUSINESS DAYS AFTER SETTLEMENT *
      * WITHOUT A KNOWN FAIL (STL FL/FD/BI) OPENS A LIFECYCLE BREAK.   *
      * A CANCELLED ORIGINAL (CX) AND ITS REVERSAL (IND C) CLOSE       *
      * TOGETHER: ORIGINAL STREET LEG ST (FAIL CLOSED, E.G. AFTER BI), *
      * REVERSAL POSTED WITH DR = CR, LOTS REINSTATED, CASH REVERSED   *
      * AND NO OPEN BREAK ON EITHER (02 SECTION 1.1, GT-003).          *
      * ONE CLOSE-REPORT LINE PER ACTION (WCL.REC.JRECLIFE.CLOSERPT).  *
      * RULES : REC-BR-022, REC-BR-030, CTR-BR-003                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECB1900.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT BRK-FILE     ASSIGN TO RECBRK
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS BKF-KEY FILE STATUS IS WS-FS-BK.
           SELECT RPT-FILE     ASSIGN TO CLOSERPT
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
       FD  BRK-FILE.
       01  BKF-REC.
           05  BKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(234).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-BK                     PIC X(2).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-WHY                       PIC X(30).
       01  WS-OPEN-BRK                  PIC X(16).
       01  WS-CLOSED                    PIC S9(9) COMP VALUE 0.
       01  WS-BREAKS                    PIC S9(9) COMP VALUE 0.
       01  WS-OPEN                      PIC S9(9) COMP VALUE 0.
       01  WS-AGE                       PIC S9(5) COMP-3.
       01  WS-E-AGE                     PIC ZZZZ9.
      *    OPEN BREAKS BY TRADE (LOADED ONCE)
       01  WS-OB-CNT                    PIC S9(4) COMP VALUE 0.
       01  WS-OB-TAB.
           05  WS-OB OCCURS 2000.
               10  WS-OB-TRADE          PIC X(20).
               10  WS-OB-ID             PIC X(16).
       01  RL.
           05  RL-CC                    PIC X(1) VALUE ' '.
           05  RL-TRADE                 PIC X(21).
           05  RL-ACTION                PIC X(10).
           05  RL-STATUS                PIC X(4).
           05  RL-WHY                   PIC X(31).
           05  RL-BREAK                 PIC X(17).
           05  FILLER                   PIC X(49) VALUE SPACES.
      *    CANCELLED ORIGINALS AND REVERSALS SEEN IN THE BROWSE
       01  WS-CX-CNT                    PIC S9(4) COMP VALUE 0.
       01  WS-CX-TAB.
           05  WS-CX OCCURS 500.
               10  WS-CX-TRADE          PIC X(20).
               10  WS-CX-OK             PIC X(1).
       01  WS-RV-CNT                    PIC S9(4) COMP VALUE 0.
       01  WS-RV-TAB.
           05  WS-RV OCCURS 500.
               10  WS-RV-ORIG           PIC X(20).
               10  WS-RV-TRADE          PIC X(20).
               10  WS-RV-OK             PIC X(1).
       01  WS-J                         PIC S9(4) COMP.
       01  WS-K                         PIC S9(4) COMP.
       COPY RECCBRK.
       COPY WCSEQLNK.
       COPY WCCALLNK.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RECB1900' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O TRDMAST-FILE BRK-FILE
           OPEN OUTPUT RPT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-BK NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST/RECBRK' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-LOAD-OPEN-BREAKS
           MOVE LOW-VALUES TO TMF-KEY
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL END-OF-INPUT
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF NOT END-OF-INPUT
                   ADD 1 TO WS-READ-CNT
                   IF TR-NET-AMOUNT NOT = 0
                      AND TR-CURR-STATUS NOT = 'CL'
                      AND TR-CURR-STATUS NOT = 'CX'
                      AND TR-CURR-STATUS NOT = 'FL'
                      AND TR-REVERSAL-IND NOT = 'C'
                       PERFORM 2000-LIFECYCLE
                   END-IF
                   IF TR-REC-STATUS NOT = 'CL'
                      AND TR-CURR-STATUS NOT = 'CL'
                       PERFORM 2400-NOTE-CANCEL
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 2600-CLOSE-CANCELS
           CLOSE TRDMAST-FILE BRK-FILE RPT-FILE REJECT-FILE
                 AUDHIST-FILE
           MOVE WS-CLOSED TO WS-DISP-CNT
           DISPLAY 'RECB1900 RECORDS CLOSED   ' WS-DISP-CNT
           MOVE WS-BREAKS TO WS-DISP-CNT
           DISPLAY 'RECB1900 LIFECYCLE BREAKS ' WS-DISP-CNT
           MOVE WS-OPEN TO WS-DISP-CNT
           DISPLAY 'RECB1900 STILL OPEN       ' WS-DISP-CNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LOAD-OPEN-BREAKS.
           MOVE LOW-VALUES TO BKF-KEY
           START BRK-FILE KEY IS NOT LESS THAN BKF-KEY
               INVALID KEY EXIT PARAGRAPH
           END-START
           PERFORM UNTIL WS-FS-BK NOT = '00'
               READ BRK-FILE NEXT RECORD INTO REC-BREAK-REC
                   AT END MOVE '10' TO WS-FS-BK
               END-READ
               IF WS-FS-BK = '00' AND BK-STATUS NOT = 'RS'
                  AND BK-STATUS NOT = 'CL' AND WS-OB-CNT < 2000
                   ADD 1 TO WS-OB-CNT
                   MOVE BK-ITEM-KEY(1:20) TO WS-OB-TRADE(WS-OB-CNT)
                   MOVE BK-BREAK-ID TO WS-OB-ID(WS-OB-CNT)
               END-IF
           END-PERFORM
           MOVE '00' TO WS-FS-BK.
      *> RULE REC-BR-022 CLOSE ONLY WHEN EVERY STAGE IS COMPLETE
       2000-LIFECYCLE.
           MOVE SPACES TO WS-WHY WS-OPEN-BRK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-OB-CNT
               IF WS-OB-TRADE(WS-I) = TR-TRADE-ID
                   MOVE WS-OB-ID(WS-I) TO WS-OPEN-BRK
               END-IF
           END-PERFORM
           EVALUATE TRUE
               WHEN TR-STL-STATUS NOT = 'ST'
                   MOVE 'NOT SETTLED' TO WS-WHY
               WHEN TR-LOT-ACTION = SPACES OR TR-LOT-ACTION = LOW-VALUE
                   MOVE 'POS LOT NOT DONE' TO WS-WHY
               WHEN TR-CASH-MOVE-ID = SPACES
                    OR TR-CASH-MOVE-ID = LOW-VALUES
                   MOVE 'CSH MOVE NOT DONE' TO WS-WHY
               WHEN TR-JE-CNT = 0
                   MOVE 'NO GL JOURNAL' TO WS-WHY
               WHEN TR-JE-DR-TOTAL NOT = TR-JE-CR-TOTAL
                   MOVE 'GL JOURNAL NOT PROVEN' TO WS-WHY
               WHEN TR-COMMISSION NOT = 0 AND TR-ADV-SPLIT-CNT > 0
                    AND TR-PAYOUT-CNT = 0
                   MOVE 'ADV PAYOUT NOT ACCRUED' TO WS-WHY
               WHEN WS-OPEN-BRK NOT = SPACES
                   MOVE 'OPEN BREAK' TO WS-WHY
           END-EVALUATE
           IF WS-WHY = SPACES
               PERFORM 3000-CLOSE
           ELSE
               ADD 1 TO WS-OPEN
               PERFORM 4000-AGE-CHECK
           END-IF.
      *> RULE REC-BR-022 CANCEL BRANCH: REMEMBER CX ORIGINALS/REVERSALS
       2400-NOTE-CANCEL.
           PERFORM 2410-FIND-BREAK
      *    AN ORDER CANCELLED BEFORE EXECUTION IS TERMINAL ALREADY
           IF TR-CURR-STATUS = 'CX' AND TR-REVERSAL-IND = 'N'
              AND TR-NET-AMOUNT NOT = 0 AND WS-CX-CNT < 500
               ADD 1 TO WS-CX-CNT
               MOVE TR-TRADE-ID TO WS-CX-TRADE(WS-CX-CNT)
               MOVE 'N' TO WS-CX-OK(WS-CX-CNT)
               IF (TR-STL-STATUS = 'ST' OR TR-STL-STATUS = SPACES)
                  AND WS-OPEN-BRK = SPACES
                   MOVE 'Y' TO WS-CX-OK(WS-CX-CNT)
               END-IF
           END-IF
           IF TR-REVERSAL-IND = 'C' AND WS-RV-CNT < 500
               ADD 1 TO WS-RV-CNT
               MOVE TR-ORIG-TRADE-ID TO WS-RV-ORIG(WS-RV-CNT)
               MOVE TR-TRADE-ID TO WS-RV-TRADE(WS-RV-CNT)
               MOVE 'N' TO WS-RV-OK(WS-RV-CNT)
               IF TR-JE-CNT > 0 AND TR-JE-DR-TOTAL = TR-JE-CR-TOTAL
                  AND TR-LOT-ACTION NOT = SPACES
                  AND TR-CASH-MOVE-ID NOT = SPACES
                  AND WS-OPEN-BRK = SPACES
                   MOVE 'Y' TO WS-RV-OK(WS-RV-CNT)
               END-IF
           END-IF.
       2410-FIND-BREAK.
           MOVE SPACES TO WS-OPEN-BRK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-OB-CNT
               IF WS-OB-TRADE(WS-I) = TR-TRADE-ID
                   MOVE WS-OB-ID(WS-I) TO WS-OPEN-BRK
               END-IF
           END-PERFORM.
      *> AFTER THE BROWSE: CLOSE EACH READY PAIR BY RANDOM READ
       2600-CLOSE-CANCELS.
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-CX-CNT
               MOVE 0 TO WS-K
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RV-CNT
                   IF WS-RV-ORIG(WS-I) = WS-CX-TRADE(WS-J)
                       MOVE WS-I TO WS-K
                   END-IF
               END-PERFORM
               IF WS-K > 0 AND WS-CX-OK(WS-J) = 'Y'
                  AND WS-RV-OK(WS-K) = 'Y'
                   MOVE WS-CX-TRADE(WS-J) TO TMF-KEY
                   PERFORM 2610-CLOSE-ONE
                   MOVE WS-RV-TRADE(WS-K) TO TMF-KEY
                   PERFORM 2610-CLOSE-ONE
               ELSE
                   ADD 1 TO WS-OPEN
                   DISPLAY 'RECB1900 ' WS-CX-TRADE(WS-J)
                           ' CANCEL BRANCH STILL OPEN'
               END-IF
           END-PERFORM.
       2610-CLOSE-ONE.
           READ TRDMAST-FILE INTO WC-TRADE-RECORD
               INVALID KEY EXIT PARAGRAPH
           END-READ
           MOVE 'REC' TO SP-STAGE
           MOVE 'CL'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-CURR-STATUS' TO ER-FIELD-NAME
               MOVE TR-CURR-STATUS TO ER-FIELD-VALUE
               MOVE 'CANCEL CLOSE REFUSED BY TRANSITION TABLE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE RX-RUN-ID   TO TR-REC-RUN-ID
           MOVE 'CL'        TO TR-REC-STATUS
           MOVE RX-BUS-DATE TO TR-REC-CLOSE-DATE
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-CLOSED WS-WRITE-CNT
           MOVE TR-TRADE-ID TO RL-TRADE
           MOVE 'CLOSED CX' TO RL-ACTION
           MOVE TR-CURR-STATUS TO RL-STATUS
           MOVE 'CANCEL BRANCH COMPLETE' TO RL-WHY
           MOVE SPACES TO RL-BREAK
           WRITE RPT-REC FROM RL
           DISPLAY 'RECB1900 ' TR-TRADE-ID ' CLOSED CANCEL BRANCH '
                   TR-CURR-STATUS.
       3000-CLOSE.
           IF TR-CURR-STATUS NOT = 'MT' AND TR-CURR-STATUS NOT = 'PA'
               MOVE 'REC' TO SP-STAGE
               MOVE 'MT'  TO SP-NEW-STATUS
               MOVE 1 TO WS-CTL-COUNT
               MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
               PERFORM 9100-STAMP-RECORD
           END-IF
           MOVE 'REC' TO SP-STAGE
           MOVE 'CL'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-CURR-STATUS' TO ER-FIELD-NAME
               MOVE TR-CURR-STATUS TO ER-FIELD-VALUE
               MOVE 'CLOSE REFUSED BY STATUS TRANSITION TABLE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE RX-RUN-ID   TO TR-REC-RUN-ID
           MOVE 'CL'        TO TR-REC-STATUS
           MOVE RX-BUS-DATE TO TR-REC-CLOSE-DATE
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-CLOSED WS-WRITE-CNT
           MOVE TR-TRADE-ID TO RL-TRADE
           MOVE 'CLOSED' TO RL-ACTION
           MOVE 'CL' TO RL-STATUS
           MOVE SPACES TO RL-WHY RL-BREAK
           WRITE RPT-REC FROM RL
           DISPLAY 'RECB1900 ' TR-TRADE-ID ' CLOSED CL'.
      *> RULE REC-BR-022 OPEN > S+5 BD WITHOUT A FAIL -> BREAK
       4000-AGE-CHECK.
           IF TR-SETTLE-DATE = 0 OR TR-SETTLE-DATE >= RX-BUS-DATE
              OR TR-STL-STATUS = 'FL' OR TR-STL-STATUS = 'FD'
              OR TR-STL-STATUS = 'BI' OR WS-OPEN-BRK NOT = SPACES
               EXIT PARAGRAPH
           END-IF
      *> THE PAYOUT IS ONLY DUE BY THE MONTH-END RUN OF THE TRADE MONTH
           IF WS-WHY = 'ADV PAYOUT NOT ACCRUED'
              AND TR-TRADE-DATE(1:6) >= RX-BUS-DATE(1:6)
               EXIT PARAGRAPH
           END-IF
           INITIALIZE WC-CAL-PARMS
           MOVE 'CNT '         TO CL-FUNCTION
           MOVE 'NYSE'         TO CL-CALENDAR-ID
           MOVE TR-SETTLE-DATE TO CL-DATE-IN
           MOVE RX-BUS-DATE    TO CL-DATE-IN-2
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-COUNT-OUT TO WS-AGE
           IF WS-AGE <= 5
               EXIT PARAGRAPH
           END-IF
           INITIALIZE REC-BREAK-REC
           MOVE 'REC' TO SQP-APP
           MOVE 'BREAKID' TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SPACES TO BK-BREAK-ID
           STRING 'BK' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO BK-BREAK-ID
           MOVE 'LIFECYCL' TO BK-RECON-ID
      *> RULE REC-BR-030 CATEGORY LIFECYCLE
           MOVE 'LIFECYCLE' TO BK-CATEGORY
           MOVE TR-TRADE-ID TO BK-ITEM-KEY
           MOVE TR-NET-AMOUNT TO BK-SIDE-A-VAL
           MOVE 0 TO BK-SIDE-B-VAL
           MOVE TR-NET-AMOUNT TO BK-DIFF
           MOVE RX-BUS-DATE TO BK-FIRST-SEEN
           MOVE 0 TO BK-AGE-BD
           MOVE '0-1  ' TO BK-BUCKET
           MOVE 'OPS-ANL' TO BK-OWNER-ROLE
           MOVE 'OP' TO BK-STATUS
           MOVE 'REC-BR-022' TO BK-RULE-ID
           MOVE RX-RUN-ID TO BK-RUN-ID
           MOVE REC-BREAK-REC TO BKF-REC
           WRITE BKF-REC
               INVALID KEY EXIT PARAGRAPH
           END-WRITE
           ADD 1 TO WS-BREAKS
           MOVE 'BR' TO TR-REC-STATUS
           MOVE BK-BREAK-ID TO TR-REC-BREAK-ID
           MOVE TR-NET-AMOUNT TO TR-REC-BREAK-AMT
           MOVE RX-RUN-ID TO TR-REC-RUN-ID
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           MOVE TR-TRADE-ID TO RL-TRADE
           MOVE 'BREAK' TO RL-ACTION
           MOVE 'BR' TO RL-STATUS
           MOVE WS-WHY TO RL-WHY
           MOVE BK-BREAK-ID TO RL-BREAK
           WRITE RPT-REC FROM RL
           MOVE WS-AGE TO WS-E-AGE
           DISPLAY 'RECB1900 ' TR-TRADE-ID ' LIFECYCLE BREAK '
                   BK-BREAK-ID ' ' WS-WHY ' AGE ' WS-E-AGE.
       COPY WCPSTD.
