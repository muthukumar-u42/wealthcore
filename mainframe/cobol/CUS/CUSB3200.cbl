      *================================================================*
      * CUSB3200 - SEGREGATION REQUIREMENT                             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSSEGC STEP SG010.                                       *
      * CUS-BR-010 FULLY PAID (CASH, IRA, ADVISORY, AND MARGIN WITH    *
      * NO DEBIT): REQUIRED = 100% OF THE SETTLED LONG.                *
      * CUS-BR-011/012 MARGIN WITH A DEBIT: ALLOCATE THE EXCESS       *
      * MARGIN AMOUNT TO SECURITIES BY DESCENDING MARKET VALUE,       *
      * WHOLE SHARES ROUNDED UP.                                       *
      * EXCESS COMES FROM THE LATEST JCUSEXMG.EXCMRGN GENERATION.     *
      * IF THAT FILE IS ABSENT, EXCESS IS COMPUTED FROM THE LATEST    *
      * ACCOUNT VALUATION ON OR BEFORE THE BUSINESS DATE.             *
      * SEGREGATED = GOOD-CONTROL LOCATIONS DTC FED VLT SEG SEGR,     *
      * NOT RESTRICTED. DEFICIT = MAX(0, REQUIRED - SEGREGATED).      *
      * RESULT IS REPLACED ON WCL.CUS.SEGREQ.KSDS.                    *
      * HOUSE ACCOUNTS ARE NOT CUSTOMER SECURITIES AND ARE SKIPPED.   *
      * NOT ADDED TO THE DAILY STREAM.                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB3200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT POS-FILE ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT ACCT-FILE ASSIGN TO ACCOUNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT AVAL-FILE ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT LOC-FILE ASSIGN TO CUSLOCN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LCF-KEY FILE STATUS IS WS-FS-LC.
           SELECT PRICE-FILE ASSIGN TO PRICEDLY
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT OPTIONAL EXMG-FILE ASSIGN TO EXCMRGN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-EX.
           SELECT SEG-FILE ASSIGN TO SEGREQ
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS SQF-KEY FILE STATUS IS WS-FS-SQ.
           SELECT REJECT-FILE ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  LOC-FILE.
       01  LCF-REC.
           05  LCF-KEY                  PIC X(26).
           05  FILLER                   PIC X(94).
       FD  PRICE-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  EXMG-FILE RECORDING MODE F.
       01  EXMG-REC                     PIC X(120).
       FD  SEG-FILE.
       01  SQF-REC.
           05  SQF-KEY                  PIC X(22).
           05  FILLER                   PIC X(98).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY POSCPOSM.
       COPY CLICACCT.
       COPY PRTCAVAL.
       COPY CUSCLOCN.
       COPY REFCPRIC.
       COPY CUSCEXMG.
       COPY CUSCSEGR.
       COPY WCTRDREC.
       01  WS-FS-PM                     PIC XX.
       01  WS-FS-AC                     PIC XX.
       01  WS-FS-AV                     PIC XX.
       01  WS-FS-LC                     PIC XX.
       01  WS-FS-PR                     PIC XX.
       01  WS-FS-EX                     PIC XX.
       01  WS-FS-SQ                     PIC XX.
       01  WS-PM-EOF                    PIC X VALUE 'N'.
       01  WS-EX-EOF                    PIC X VALUE 'N'.
       01  WS-AV-EOF                    PIC X VALUE 'N'.
       01  WS-PR-EOF                    PIC X VALUE 'N'.
       01  WS-LC-EOF                    PIC X VALUE 'N'.
       01  WS-SQ-EOF                    PIC X VALUE 'N'.
       01  WS-EX-PRESENT                PIC X VALUE 'N'.
       01  WS-FOUND                     PIC X VALUE 'N'.
       01  WS-BEST-DATE                 PIC 9(8) VALUE 0.
       01  WS-ACCT                      PIC X(10).
       01  WS-TYPE                      PIC X(2).
       01  WS-DEBIT                     PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-EXCESS                    PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-BASIS                     PIC X(4).
       01  WS-N                         PIC S9(4) COMP VALUE 0.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-K                         PIC S9(4) COMP.
       01  WS-EX-N                      PIC S9(4) COMP VALUE 0.
       01  WS-DEL-N                     PIC S9(4) COMP VALUE 0.
       01  WS-WRITTEN                   PIC 9(7) VALUE 0.
       01  WS-DEFICITS                  PIC 9(7) VALUE 0.
       01  WS-PRICE                     PIC S9(9)V9(6) COMP-3.
       01  WS-MV                        PIC S9(13)V99 COMP-3.
       01  WS-REMAIN                    PIC S9(13)V99 COMP-3.
       01  WS-NEED                      PIC S9(13)V9(6) COMP-3.
       01  WS-WHOLE                     PIC S9(13) COMP-3.
       01  WS-REQ                       PIC S9(13)V9(4) COMP-3.
       01  WS-SEG                       PIC S9(13)V9(4) COMP-3.
       01  WS-DEF                       PIC S9(13)V9(4) COMP-3.
       01  WS-SWAP-SEC                  PIC X(12).
       01  WS-SWAP-QTY                  PIC S9(13)V9(4) COMP-3.
       01  WS-SWAP-MV                   PIC S9(13)V99 COMP-3.
       01  WS-SWAP-PX                   PIC S9(9)V9(6) COMP-3.
       01  WS-POS.
           05  WS-POS-ROW OCCURS 200 TIMES.
               10  WS-P-SEC             PIC X(12).
               10  WS-P-QTY             PIC S9(13)V9(4) COMP-3.
               10  WS-P-MV              PIC S9(13)V99 COMP-3.
               10  WS-P-PX              PIC S9(9)V9(6) COMP-3.
               10  WS-P-REQ             PIC S9(13)V9(4) COMP-3.
       01  WS-EX.
           05  WS-EX-ROW OCCURS 500 TIMES.
               10  WS-E-ACCT            PIC X(10).
               10  WS-E-DEBIT           PIC S9(13)V99 COMP-3.
               10  WS-E-EXCESS          PIC S9(13)V99 COMP-3.
       01  WS-DEL-TAB.
           05  WS-DEL-KEY OCCURS 2000 TIMES PIC X(22).
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB3200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT POS-FILE ACCT-FILE AVAL-FILE LOC-FILE
           OPEN INPUT PRICE-FILE
           OPEN I-O SEG-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-SQ NOT = '00' AND WS-FS-SQ NOT = '05'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON SEGREQ' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 0400-LOAD-EXCESS
           PERFORM 0500-CLEAR-SEG
           MOVE SPACES TO WS-ACCT
           PERFORM UNTIL WS-PM-EOF = 'Y'
               READ POS-FILE NEXT INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-PM-EOF
               END-READ
               IF WS-PM-EOF NOT = 'Y'
                   IF WS-ACCT = SPACES
                       MOVE PM-ACCOUNT-NO TO WS-ACCT
                   END-IF
                   IF PM-ACCOUNT-NO NOT = WS-ACCT
                       PERFORM 1000-ACCOUNT
                       MOVE PM-ACCOUNT-NO TO WS-ACCT
                       MOVE 0 TO WS-N
                   END-IF
                   IF PM-SD-QTY > 0
                       IF WS-N < 200
                           ADD 1 TO WS-N
                           MOVE PM-SECURITY-ID TO WS-P-SEC(WS-N)
                           MOVE PM-SD-QTY TO WS-P-QTY(WS-N)
                           MOVE 0 TO WS-P-MV(WS-N)
                           MOVE 0 TO WS-P-PX(WS-N)
                           MOVE 0 TO WS-P-REQ(WS-N)
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-ACCT NOT = SPACES
               PERFORM 1000-ACCOUNT
           END-IF
           DISPLAY 'CUSB3200 WRITTEN ' WS-WRITTEN
                   ' DEFICITS ' WS-DEFICITS
           CLOSE POS-FILE ACCT-FILE AVAL-FILE LOC-FILE PRICE-FILE
           CLOSE SEG-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       0400-LOAD-EXCESS.
           OPEN INPUT EXMG-FILE
           IF WS-FS-EX = '00'
               MOVE 'Y' TO WS-EX-PRESENT
               PERFORM UNTIL WS-EX-EOF = 'Y'
                   READ EXMG-FILE INTO CUS-EXMG-REC
                       AT END MOVE 'Y' TO WS-EX-EOF
                   END-READ
                   IF WS-EX-EOF NOT = 'Y'
                       IF EX-REC-TYPE = 'EM'
                           IF WS-EX-N < 500
                               ADD 1 TO WS-EX-N
                               MOVE EX-ACCOUNT-NO
                                 TO WS-E-ACCT(WS-EX-N)
                               MOVE EX-DEBIT TO WS-E-DEBIT(WS-EX-N)
                               MOVE EX-EXCESS
                                 TO WS-E-EXCESS(WS-EX-N)
                           END-IF
                       END-IF
                   END-IF
               END-PERFORM
               CLOSE EXMG-FILE
           ELSE
               DISPLAY 'CUSB3200 NO EXCESS MARGIN FILE'
           END-IF.
       0500-CLEAR-SEG.
           MOVE 'N' TO WS-SQ-EOF
           MOVE 0 TO WS-DEL-N
           MOVE LOW-VALUES TO SQF-KEY
           START SEG-FILE KEY NOT < SQF-KEY
               INVALID KEY MOVE 'Y' TO WS-SQ-EOF
           END-START
           PERFORM UNTIL WS-SQ-EOF = 'Y'
               READ SEG-FILE NEXT
                   AT END MOVE 'Y' TO WS-SQ-EOF
               END-READ
               IF WS-SQ-EOF NOT = 'Y'
                   IF WS-DEL-N < 2000
                       ADD 1 TO WS-DEL-N
                       MOVE SQF-KEY TO WS-DEL-KEY(WS-DEL-N)
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-DEL-N
               MOVE WS-DEL-KEY(WS-I) TO SQF-KEY
               DELETE SEG-FILE
           END-PERFORM.
       1000-ACCOUNT.
           IF WS-N = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WS-ACCT TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   EXIT PARAGRAPH
           END-READ
           IF AC-ACCT-TYPE = 'HO'
               EXIT PARAGRAPH
           END-IF
           PERFORM 2000-DEBIT
           IF AC-ACCT-TYPE = 'MG' AND WS-DEBIT > 0
               MOVE 'EXCS' TO WS-BASIS
               PERFORM 3000-PRICE
               PERFORM 3100-SORT
               PERFORM 3200-ALLOCATE
           ELSE
               MOVE 'FULL' TO WS-BASIS
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-N
                   MOVE WS-P-QTY(WS-I) TO WS-P-REQ(WS-I)
               END-PERFORM
               PERFORM 3000-PRICE
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-N
               PERFORM 4000-WRITE
           END-PERFORM.
       2000-DEBIT.
           MOVE 0 TO WS-DEBIT
           MOVE 0 TO WS-EXCESS
           MOVE 'N' TO WS-FOUND
           IF WS-EX-PRESENT = 'Y'
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-EX-N
                   IF WS-E-ACCT(WS-I) = WS-ACCT
                       MOVE 'Y' TO WS-FOUND
                       MOVE WS-E-DEBIT(WS-I) TO WS-DEBIT
                       MOVE WS-E-EXCESS(WS-I) TO WS-EXCESS
                   END-IF
               END-PERFORM
           END-IF
           IF WS-FOUND = 'Y'
               EXIT PARAGRAPH
           END-IF
           PERFORM 2100-FIND-AVAL
           IF WS-FOUND = 'Y'
               MOVE AV-MARGIN-DEBIT TO WS-DEBIT
               COMPUTE WS-EXCESS = AV-MV-TD - (AV-MARGIN-DEBIT * 1.40)
               IF WS-EXCESS < 0
                   MOVE 0 TO WS-EXCESS
               END-IF
           ELSE
               IF AC-ACCT-TYPE = 'MG'
                   MOVE 'NO VALUATION FOR MARGIN ACCOUNT'
                     TO ER-MESSAGE
                   MOVE 'CUS-BR-011' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE WS-ACCT TO ER-RECORD-KEY
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-IF.
       2100-FIND-AVAL.
           MOVE 'N' TO WS-FOUND
           MOVE 'N' TO WS-AV-EOF
           MOVE 0 TO WS-BEST-DATE
           MOVE LOW-VALUES TO AVF-KEY
           START AVAL-FILE KEY NOT < AVF-KEY
               INVALID KEY MOVE 'Y' TO WS-AV-EOF
           END-START
           PERFORM UNTIL WS-AV-EOF = 'Y'
               READ AVAL-FILE NEXT
                   AT END MOVE 'Y' TO WS-AV-EOF
               END-READ
               IF WS-AV-EOF NOT = 'Y'
                   MOVE AVF-REC TO PRT-ACCTVAL-REC
                   IF AV-ACCOUNT-NO = WS-ACCT
                      AND AV-VAL-DATE <= RX-BUS-DATE
                      AND AV-VAL-DATE >= WS-BEST-DATE
                       MOVE 'Y' TO WS-FOUND
                       MOVE AV-VAL-DATE TO WS-BEST-DATE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-FOUND = 'Y'
               MOVE WS-ACCT TO AV-ACCOUNT-NO
               MOVE WS-BEST-DATE TO AV-VAL-DATE
               MOVE AV-KEY TO AVF-KEY
               READ AVAL-FILE INTO PRT-ACCTVAL-REC
                   INVALID KEY MOVE 'N' TO WS-FOUND
               END-READ
           END-IF.
       3000-PRICE.
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-N
               PERFORM 3050-FIND-PRICE
               MOVE WS-PRICE TO WS-P-PX(WS-I)
               COMPUTE WS-MV = WS-P-QTY(WS-I) * WS-PRICE
               MOVE WS-MV TO WS-P-MV(WS-I)
           END-PERFORM.
       3050-FIND-PRICE.
           MOVE 0 TO WS-PRICE
           MOVE 'N' TO WS-FOUND
           MOVE 'N' TO WS-PR-EOF
           MOVE 0 TO WS-BEST-DATE
           MOVE WS-P-SEC(WS-I) TO PR-SECURITY-ID
           MOVE 0 TO PR-PRICE-DATE
           MOVE PR-KEY TO PRF-KEY
           START PRICE-FILE KEY NOT < PRF-KEY
               INVALID KEY MOVE 'Y' TO WS-PR-EOF
           END-START
           PERFORM UNTIL WS-PR-EOF = 'Y'
               READ PRICE-FILE NEXT
                   AT END MOVE 'Y' TO WS-PR-EOF
               END-READ
               IF WS-PR-EOF NOT = 'Y'
                   MOVE PRF-REC TO REF-PRICE-REC
                   IF PR-SECURITY-ID NOT = WS-P-SEC(WS-I)
                       MOVE 'Y' TO WS-PR-EOF
                   ELSE
                       IF PR-PRICE-DATE <= RX-BUS-DATE
                          AND PR-PRICE-DATE >= WS-BEST-DATE
                           MOVE 'Y' TO WS-FOUND
                           MOVE PR-PRICE-DATE TO WS-BEST-DATE
                           MOVE PR-PRICE TO WS-PRICE
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       3100-SORT.
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-N
               COMPUTE WS-K = WS-I + 1
               PERFORM VARYING WS-J FROM WS-K BY 1
                   UNTIL WS-J > WS-N
                   IF WS-P-MV(WS-J) > WS-P-MV(WS-I)
                      OR (WS-P-MV(WS-J) = WS-P-MV(WS-I)
                      AND WS-P-SEC(WS-J) < WS-P-SEC(WS-I))
                       MOVE WS-P-SEC(WS-I) TO WS-SWAP-SEC
                       MOVE WS-P-QTY(WS-I) TO WS-SWAP-QTY
                       MOVE WS-P-MV(WS-I) TO WS-SWAP-MV
                       MOVE WS-P-PX(WS-I) TO WS-SWAP-PX
                       MOVE WS-P-SEC(WS-J) TO WS-P-SEC(WS-I)
                       MOVE WS-P-QTY(WS-J) TO WS-P-QTY(WS-I)
                       MOVE WS-P-MV(WS-J) TO WS-P-MV(WS-I)
                       MOVE WS-P-PX(WS-J) TO WS-P-PX(WS-I)
                       MOVE WS-SWAP-SEC TO WS-P-SEC(WS-J)
                       MOVE WS-SWAP-QTY TO WS-P-QTY(WS-J)
                       MOVE WS-SWAP-MV TO WS-P-MV(WS-J)
                       MOVE WS-SWAP-PX TO WS-P-PX(WS-J)
                   END-IF
               END-PERFORM
           END-PERFORM.
       3200-ALLOCATE.
           MOVE WS-EXCESS TO WS-REMAIN
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-N
               MOVE 0 TO WS-P-REQ(WS-I)
               IF WS-REMAIN > 0
                   IF WS-P-PX(WS-I) <= 0
                       MOVE WS-P-QTY(WS-I) TO WS-P-REQ(WS-I)
                       MOVE 'NO PRICE FOR SEGREGATION'
                         TO ER-MESSAGE
                       MOVE 'CUS-BR-012' TO ER-RULE-ID
                       MOVE 4 TO ER-SEVERITY
                       MOVE WS-P-SEC(WS-I) TO ER-RECORD-KEY
                       PERFORM 9200-WRITE-REJECT
                   ELSE
                       COMPUTE WS-NEED = WS-REMAIN / WS-P-PX(WS-I)
                       COMPUTE WS-WHOLE = FUNCTION INTEGER(WS-NEED)
                       IF WS-NEED > WS-WHOLE
                           ADD 1 TO WS-WHOLE
                       END-IF
                       MOVE WS-WHOLE TO WS-REQ
                       IF WS-REQ > WS-P-QTY(WS-I)
                           MOVE WS-P-QTY(WS-I) TO WS-REQ
                       END-IF
                       MOVE WS-REQ TO WS-P-REQ(WS-I)
                       COMPUTE WS-MV = WS-REQ * WS-P-PX(WS-I)
                       SUBTRACT WS-MV FROM WS-REMAIN
                   END-IF
               END-IF
           END-PERFORM.
       4000-WRITE.
           PERFORM 4100-SUM-SEG
           MOVE WS-P-REQ(WS-I) TO WS-REQ
           COMPUTE WS-DEF = WS-REQ - WS-SEG
           IF WS-DEF < 0
               MOVE 0 TO WS-DEF
           END-IF
           INITIALIZE CUS-SEGREQ-REC
           MOVE WS-ACCT TO SQ-ACCOUNT-NO
           MOVE WS-P-SEC(WS-I) TO SQ-SECURITY-ID
           MOVE RX-BUS-DATE TO SQ-BUS-DATE
           MOVE WS-REQ TO SQ-QTY-REQUIRED
           MOVE WS-SEG TO SQ-QTY-SEGREGATED
           MOVE WS-DEF TO SQ-DEFICIT
           MOVE WS-P-MV(WS-I) TO SQ-MV
           MOVE WS-BASIS TO SQ-BASIS
           MOVE SQ-KEY TO SQF-KEY
           MOVE CUS-SEGREQ-REC TO SQF-REC
           WRITE SQF-REC
               INVALID KEY REWRITE SQF-REC
           END-WRITE
           ADD 1 TO WS-WRITTEN
           ADD 1 TO WS-WRITE-CNT
           IF WS-DEF > 0
               ADD 1 TO WS-DEFICITS
           END-IF.
       4100-SUM-SEG.
           MOVE 0 TO WS-SEG
           MOVE 'N' TO WS-LC-EOF
           MOVE LOW-VALUES TO LCF-KEY
           START LOC-FILE KEY NOT < LCF-KEY
               INVALID KEY MOVE 'Y' TO WS-LC-EOF
           END-START
           PERFORM UNTIL WS-LC-EOF = 'Y'
               READ LOC-FILE NEXT INTO CUS-LOCATION-REC
                   AT END MOVE 'Y' TO WS-LC-EOF
               END-READ
               IF WS-LC-EOF NOT = 'Y'
                   IF CL-ACCOUNT-NO = WS-ACCT
                      AND CL-SECURITY-ID = WS-P-SEC(WS-I)
                      AND CL-RESTRICTED NOT = 'Y'
                       IF CL-LOCATION = 'DTC '
                          OR CL-LOCATION = 'FED '
                          OR CL-LOCATION = 'VLT '
                          OR CL-LOCATION = 'SEG '
                          OR CL-LOCATION = 'SEGR'
                           ADD CL-QTY TO WS-SEG
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       COPY WCPSTD.
