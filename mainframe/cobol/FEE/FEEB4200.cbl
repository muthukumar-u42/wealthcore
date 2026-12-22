      *================================================================*
      * FEEB4200 - INACTIVITY FEE CONTROL                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEINAC STEP FI020, DAILY AFTER THE CASH POSTINGS.        *
      * FEE-BR-050: INACTIVITY FEE NONE (AVOID DORMANCY CONFLICTS,     *
      * CLI-BR-032). THE PROGRAM IS A CONTROL: IT CHARGES NOTHING AND  *
      * PROVES THAT NO INACTIVITY FEE WAS TAKEN.                       *
      * EVERY OPEN ACCOUNT EXCEPT HOUSE ACCOUNTS (AC-ACCT-TYPE HO):    *
      *   LAST ACTIVITY = LATEST OF THE OPEN DATE, THE LAST CLIENT-    *
      *   INITIATED CASH MOVEMENT (TBUY TSEL TCXL, ACHD ACHW ACHR,     *
      *   CHKD, JNLD JNLC, WIRE; NOT REVERSED) IN THE SORTED MOVEMENT  *
      *   FILE, AND THE LAST POSITION ACTIVITY (POSMAST);              *
      *   INACTIVE (INAC) WHEN 3 YEARS HAVE PASSED SINCE THE LAST      *
      *   ACTIVITY; NEWA WHEN THE ACCOUNT WAS OPENED LESS THAN 3       *
      *   YEARS AGO AND HAS NO LATER ACTIVITY; ELSE ACTV.              *
      *   INACTIVITY FEE CHARGED: MOVEMENT TYPE IACT (NOT REVERSED)    *
      *   OR ACCOUNT FEE LEDGER (WCL.FEE.ACCTFEE.KSDS) TYPE INAC WITH  *
      *   A CHARGED AMOUNT -> VIOL, REJECT FEE-BR-050 SEV 4;           *
      *   OTHERWISE NONE.                                              *
      * ONE IA RECORD (FEECINAC) PER ACCOUNT TO IARAW AND              *
      * WCL.FEE.INACCUR (FEE DECISION REPORT), FRAMED HD/TL.           *
      * RULES : FEE-BR-050, CLI-BR-032                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB4200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT LEDG-FILE    ASSIGN TO ACCTFEE
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS AEF-KEY FILE STATUS IS WS-FS-AE.
           SELECT MOVE-FILE    ASSIGN TO MOVESRT
               ORGANIZATION IS SEQUENTIAL.
           SELECT RAW-FILE     ASSIGN TO IARAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO INACCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  LEDG-FILE.
       01  AEF-REC.
           05  AEF-KEY                  PIC X(20).
           05  FILLER                   PIC X(100).
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-IN                      PIC X(150).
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
       COPY CLICACCT.
       COPY POSCPOSM.
       COPY CSHCMOVE.
       COPY FEECACEF.
       COPY FEECINAC.
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-PM                     PIC X(2).
       01  WS-FS-AE                     PIC X(2).
       01  WS-AC-EOF                    PIC X(1) VALUE 'N'.
       01  WS-MV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PM-EOF                    PIC X(1) VALUE 'N'.
       01  WS-AE-EOF                    PIC X(1) VALUE 'N'.
       01  WS-LAST                      PIC 9(8).
       01  WS-LIMIT-DATE                PIC 9(8).
       01  WS-OPEN-LIMIT                PIC 9(8).
       01  WS-YYYY                      PIC 9(4).
       01  WS-FEE                       PIC S9(13)V99 COMP-3.
       01  WS-CNT.
           05  WS-C-ACCT                PIC 9(7) VALUE 0.
           05  WS-C-ACTV                PIC 9(7) VALUE 0.
           05  WS-C-INAC                PIC 9(7) VALUE 0.
           05  WS-C-NEWA                PIC 9(7) VALUE 0.
           05  WS-C-VIOL                PIC 9(7) VALUE 0.
           05  WS-T-VIOL                PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB4200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACCT-FILE POS-FILE LEDG-FILE MOVE-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00'
              OR (WS-FS-PM NOT = '00' AND WS-FS-PM NOT = '97')
              OR (WS-FS-AE NOT = '00' AND WS-FS-AE NOT = '97')
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CLIACCT/POSMAST/ACCTFEE'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM 1100-READ-MOVE
           PERFORM UNTIL WS-AC-EOF = 'Y'
               READ ACCT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-AC-EOF
               END-READ
               IF WS-AC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF AC-STATUS NOT = 'CLOSED'
                      AND AC-ACCT-TYPE NOT = 'HO'
                       PERFORM 2000-ONE-ACCOUNT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'FEEB4200 INACTIVITY FEE CONTROL ' RX-BUS-DATE
                   ' ACCOUNTS ' WS-C-ACCT
                   ' ACTIVE ' WS-C-ACTV
                   ' INACTIVE ' WS-C-INAC
                   ' NEW ' WS-C-NEWA
           DISPLAY 'FEEB4200 INACTIVITY FEE CHARGED (VIOLATIONS) '
                   WS-C-VIOL
           CLOSE ACCT-FILE POS-FILE LEDG-FILE MOVE-FILE RAW-FILE
                 CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-VIOL TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       1100-READ-MOVE.
           READ MOVE-FILE INTO CSH-MOVE-REC
               AT END
                   MOVE 'Y' TO WS-MV-EOF
                   MOVE HIGH-VALUES TO MV-ACCOUNT-NO
           END-READ.
       2000-ONE-ACCOUNT.
           ADD 1 TO WS-C-ACCT
           INITIALIZE FEE-INACT-REC
           MOVE AC-ACCOUNT-NO TO IA-ACCOUNT-NO
           MOVE AC-HOUSEHOLD-ID TO IA-HOUSEHOLD-ID
           MOVE AC-ACCT-TYPE TO IA-ACCT-TYPE
           MOVE AC-STATUS TO IA-ACCT-STATUS
           MOVE RX-BUS-DATE TO IA-BUS-DATE
           MOVE AC-OPEN-DATE TO IA-OPEN-DATE
           MOVE RX-RUN-ID TO IA-RUN-ID
           MOVE AC-OPEN-DATE TO WS-LAST
           PERFORM 2200-MOVEMENTS
           PERFORM 2300-POSITIONS
           MOVE WS-LAST TO IA-LAST-ACTIVITY
           COMPUTE IA-INACTIVE-DAYS =
               FUNCTION INTEGER-OF-DATE(RX-BUS-DATE)
             - FUNCTION INTEGER-OF-DATE(WS-LAST)
      *> RULE CLI-BR-032 INACTIVE AFTER 3 YEARS WITHOUT ACTIVITY
           MOVE WS-LAST(1:4) TO WS-YYYY
           ADD 3 TO WS-YYYY
           MOVE WS-LAST TO WS-LIMIT-DATE
           MOVE WS-YYYY TO WS-LIMIT-DATE(1:4)
           MOVE AC-OPEN-DATE(1:4) TO WS-YYYY
           ADD 3 TO WS-YYYY
           MOVE AC-OPEN-DATE TO WS-OPEN-LIMIT
           MOVE WS-YYYY TO WS-OPEN-LIMIT(1:4)
           IF WS-LIMIT-DATE <= RX-BUS-DATE
               MOVE 'INAC' TO IA-ACTIVITY
               ADD 1 TO WS-C-INAC
           ELSE
               IF WS-OPEN-LIMIT > RX-BUS-DATE
                  AND WS-LAST = AC-OPEN-DATE
                   MOVE 'NEWA' TO IA-ACTIVITY
                   ADD 1 TO WS-C-NEWA
               ELSE
                   MOVE 'ACTV' TO IA-ACTIVITY
                   ADD 1 TO WS-C-ACTV
               END-IF
           END-IF
           PERFORM 2400-LEDGER
      *> RULE FEE-BR-050 INACTIVITY FEE NONE
           IF IA-FEE-CNT > 0 OR IA-FEE-CHARGED NOT = 0
               MOVE 'VIOL' TO IA-RESULT
               ADD 1 TO WS-C-VIOL
               ADD IA-FEE-CHARGED TO WS-T-VIOL
               MOVE 'FEE-BR-050' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'IA-FEE-CHARGED' TO ER-FIELD-NAME
               MOVE 'INACTIVITY FEE CHARGED - NOT ALLOWED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           ELSE
               MOVE 'NONE' TO IA-RESULT
           END-IF
           PERFORM 4000-WRITE.
       2200-MOVEMENTS.
           PERFORM UNTIL WS-MV-EOF = 'Y'
                      OR MV-ACCOUNT-NO >= AC-ACCOUNT-NO
               PERFORM 1100-READ-MOVE
           END-PERFORM
           PERFORM UNTIL WS-MV-EOF = 'Y'
                      OR MV-ACCOUNT-NO > AC-ACCOUNT-NO
               IF MV-STATUS NOT = 'RV'
                   EVALUATE MV-TYPE
                       WHEN 'TBUY'
                       WHEN 'TSEL'
                       WHEN 'TCXL'
                       WHEN 'ACHD'
                       WHEN 'ACHW'
                       WHEN 'ACHR'
                       WHEN 'CHKD'
                       WHEN 'JNLD'
                       WHEN 'JNLC'
                       WHEN 'WIRE'
                           IF MV-VALUE-DATE > IA-LAST-CLIENT
                               MOVE MV-VALUE-DATE TO IA-LAST-CLIENT
                           END-IF
                           IF MV-VALUE-DATE > WS-LAST
                              AND MV-VALUE-DATE <= RX-BUS-DATE
                               MOVE MV-VALUE-DATE TO WS-LAST
                           END-IF
                       WHEN 'IACT'
                           ADD 1 TO IA-FEE-CNT
                           COMPUTE WS-FEE =
                               FUNCTION ABS(MV-AMOUNT)
                           ADD WS-FEE TO IA-FEE-CHARGED
                       WHEN OTHER
                           CONTINUE
                   END-EVALUATE
               END-IF
               PERFORM 1100-READ-MOVE
           END-PERFORM.
       2300-POSITIONS.
           MOVE 'N' TO WS-PM-EOF
           MOVE SPACES TO PMF-KEY
           MOVE AC-ACCOUNT-NO TO PMF-KEY(1:10)
           START POS-FILE KEY IS NOT LESS THAN PMF-KEY
               INVALID KEY MOVE 'Y' TO WS-PM-EOF
           END-START
           PERFORM UNTIL WS-PM-EOF = 'Y'
               READ POS-FILE NEXT INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-PM-EOF
               END-READ
               IF WS-PM-EOF NOT = 'Y'
                   IF PM-ACCOUNT-NO NOT = AC-ACCOUNT-NO
                       MOVE 'Y' TO WS-PM-EOF
                   ELSE
                       IF PM-LAST-ACTIVITY > IA-LAST-POSITION
                           MOVE PM-LAST-ACTIVITY TO IA-LAST-POSITION
                       END-IF
                       IF PM-LAST-ACTIVITY > WS-LAST
                          AND PM-LAST-ACTIVITY <= RX-BUS-DATE
                           MOVE PM-LAST-ACTIVITY TO WS-LAST
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       2400-LEDGER.
           MOVE 'N' TO WS-AE-EOF
           MOVE SPACES TO AEF-KEY
           MOVE AC-ACCOUNT-NO TO AEF-KEY(1:10)
           MOVE 'INAC' TO AEF-KEY(11:4)
           START LEDG-FILE KEY IS NOT LESS THAN AEF-KEY
               INVALID KEY MOVE 'Y' TO WS-AE-EOF
           END-START
           PERFORM UNTIL WS-AE-EOF = 'Y'
               READ LEDG-FILE NEXT INTO FEE-ACCTFEE-REC
                   AT END MOVE 'Y' TO WS-AE-EOF
               END-READ
               IF WS-AE-EOF NOT = 'Y'
                   IF AE-ACCOUNT-NO NOT = AC-ACCOUNT-NO
                      OR AE-FEE-TYPE NOT = 'INAC'
                       MOVE 'Y' TO WS-AE-EOF
                   ELSE
                       IF AE-CHARGED NOT = 0
                           ADD 1 TO IA-FEE-CNT
                           ADD AE-CHARGED TO IA-FEE-CHARGED
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       4000-WRITE.
           EVALUATE TRUE
               WHEN IA-RESULT = 'VIOL' MOVE '1' TO IA-SORT-SEQ
               WHEN IA-ACTIVITY = 'INAC' MOVE '2' TO IA-SORT-SEQ
               WHEN OTHER MOVE '3' TO IA-SORT-SEQ
           END-EVALUATE
           WRITE RAW-OUT FROM FEE-INACT-REC
           WRITE CUR-OUT FROM FEE-INACT-REC
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'INACTV'      TO FH-CTL-FILE-ID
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
           MOVE 'INACTV'      TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-ACCT     TO FH-CTL-COUNT
           MOVE WS-T-VIOL     TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
