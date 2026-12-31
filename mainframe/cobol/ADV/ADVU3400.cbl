      *================================================================*
      * ADVU3400 - FEE-BASED PLATFORM CHARGE                           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVPCGR STEP PC010, DAILY AFTER THE HAIRCUT.              *
      * ADV-BR-024: PLATFORM = AUM X 0.05% X DAYS/365, DEDUCTED FROM   *
      * THE FEE CREDIT BEFORE THE GRID APPLIES (ADV-BR-020).           *
      * READS EVERY GENERATION OF WCL.FEE.JFEEPROD.FEEPROD, ONE LEG    *
      * PER ADVISOR, ACCOUNT, INVOICE AND LEG. THE BILLING DETAIL      *
      * WCL.FEE.JFEEBILL.BILLDTL (ALL GENERATIONS) GIVES BILLABLE AUM, *
      * DAYS BILLED AND YEAR DAYS FOR THE ACCOUNT AND INVOICE.         *
      * THE ACCOUNT PLATFORM IS SPLIT BY THE LEG PERCENTAGES; THE      *
      * PRIMARY LEG TAKES THE ROUNDING REMAINDER.                      *
      *   PLAT  PLATFORM DEDUCTED, NET X GRID RATE;                    *
      *   NOAU  NO BILLING DETAIL;                                     *
      *   NOGD  ADVISOR OR GRID NOT FOUND.                             *
      * ADV-EX-5: 2,617.81 - 155.82 = 2,461.99 X 40% = 984.80.         *
      * ONE PC RECORD PER LEG TO PCRAW AND WCL.ADV.PCGRCUR, FRAMED.    *
      * PRODUCTION IS NOT UPDATED.                                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVU3400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL FEE-FILE ASSIGN TO FEEPROD
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-FP.
           SELECT OPTIONAL DTL-FILE ASSIGN TO BILLDTL
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-DT.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT GRID-FILE    ASSIGN TO ADVGRID
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS GRF-KEY FILE STATUS IS WS-FS-GR.
           SELECT RAW-FILE     ASSIGN TO PCRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO PCGRCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  FEE-FILE RECORDING MODE F.
       01  FEE-IN                       PIC X(200).
       FD  DTL-FILE RECORDING MODE F.
       01  DTL-IN                       PIC X(200).
       FD  ADVM-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  GRID-FILE.
       01  GRF-REC.
           05  GRF-KEY                  PIC X(10).
           05  FILLER                   PIC X(150).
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
       COPY FEECBDTL.
       COPY ADVCADVM.
       COPY ADVCGRID.
       COPY ADVCPCGR.
       01  WS-FS-FP                     PIC X(2).
       01  WS-FS-DT                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-GR                     PIC X(2).
       01  WS-FP-EOF                    PIC X(1) VALUE 'N'.
       01  WS-DT-EOF                    PIC X(1) VALUE 'N'.
       01  WS-I                         PIC 9(4).
       01  WS-J                         PIC 9(4).
       01  WS-K                         PIC 9(4).
       01  WS-FOUND                     PIC X(1).
       01  WS-PRIM                      PIC 9(4).
       01  WS-ACCT-PLAT                 PIC S9(9)V99 COMP-3.
       01  WS-ALLOC                     PIC S9(9)V99 COMP-3.
       01  WS-SHARE                     PIC S9(9)V99 COMP-3.
       01  WS-RAW                       PIC S9(13)V9(6) COMP-3.
       01  WS-GRID                      PIC S9(1)V9(4) COMP-3.
       01  WS-YEAR-DAYS                 PIC 9(3).
       01  WS-LEG.
           05  WS-LEG-N                 PIC 9(4) VALUE 0.
           05  WS-LEG-E OCCURS 2000.
               10  WL-ADV               PIC X(8).
               10  WL-ACCT              PIC X(10).
               10  WL-INV               PIC X(16).
               10  WL-LEG               PIC 9(1).
               10  WL-PERIOD            PIC X(6).
               10  WL-ROLE              PIC X(1).
               10  WL-SPLIT             PIC S9(3)V9(4) COMP-3.
               10  WL-CREDIT            PIC S9(13)V99 COMP-3.
       01  WS-DTL.
           05  WS-DTL-N                 PIC 9(4) VALUE 0.
           05  WS-DTL-E OCCURS 2000.
               10  WD-ACCT              PIC X(10).
               10  WD-INV               PIC X(16).
               10  WD-PERIOD            PIC X(6).
               10  WD-AUM               PIC S9(13)V99 COMP-3.
               10  WD-DAYS              PIC 9(3).
               10  WD-YDAYS             PIC 9(3).
       01  WS-C-OUT                     PIC 9(7) VALUE 0.
       01  WS-C-PLAT                    PIC 9(7) VALUE 0.
       01  WS-C-NOAU                    PIC 9(7) VALUE 0.
       01  WS-C-NOGD                    PIC 9(7) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVU3400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT FEE-FILE DTL-FILE ADVM-FILE GRID-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AM NOT = '00' OR WS-FS-GR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVMAST/ADVGRID'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           IF WS-FS-FP = '00'
               PERFORM 1000-LOAD-LEGS
               CLOSE FEE-FILE
           END-IF
           IF WS-FS-DT = '00'
               PERFORM 1100-LOAD-DTL
               CLOSE DTL-FILE
           END-IF
           PERFORM 8100-HEADER
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-LEG-N
               PERFORM 2000-ONE
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'ADVU3400 PLATFORM ' RX-BUS-DATE
                   ' LEGS ' WS-C-OUT
                   ' PLAT ' WS-C-PLAT
                   ' NO AUM ' WS-C-NOAU
                   ' NO GRID ' WS-C-NOGD
           CLOSE ADVM-FILE GRID-FILE RAW-FILE CUR-FILE
                 REJECT-FILE AUDHIST-FILE
           MOVE WS-C-OUT TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LOAD-LEGS.
           PERFORM UNTIL WS-FP-EOF = 'Y'
               READ FEE-FILE INTO FEE-PROD-EXTRACT
                   AT END MOVE 'Y' TO WS-FP-EOF
               END-READ
               IF WS-FP-EOF NOT = 'Y'
                  AND FP-REC-TYPE NOT = 'HD'
                  AND FP-REC-TYPE NOT = 'TL'
                  AND (FP-RESULT = 'CRED' OR FP-RESULT = 'DFLT')
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1010-REMEMBER-LEG
               END-IF
           END-PERFORM.
       1010-REMEMBER-LEG.
           MOVE 'N' TO WS-FOUND
           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > WS-LEG-N
               IF WL-ADV(WS-J) = FP-ADVISOR-ID
                  AND WL-ACCT(WS-J) = FP-ACCOUNT-NO
                  AND WL-INV(WS-J) = FP-INVOICE-ID
                  AND WL-LEG(WS-J) = FP-LEG-NO
                   MOVE 'Y' TO WS-FOUND
               END-IF
           END-PERFORM
           IF WS-FOUND = 'N' AND WS-LEG-N < 2000
               ADD 1 TO WS-LEG-N
               MOVE FP-ADVISOR-ID TO WL-ADV(WS-LEG-N)
               MOVE FP-ACCOUNT-NO TO WL-ACCT(WS-LEG-N)
               MOVE FP-INVOICE-ID TO WL-INV(WS-LEG-N)
               MOVE FP-LEG-NO TO WL-LEG(WS-LEG-N)
               MOVE FP-PERIOD TO WL-PERIOD(WS-LEG-N)
               MOVE FP-ROLE TO WL-ROLE(WS-LEG-N)
               MOVE FP-SPLIT-PCT TO WL-SPLIT(WS-LEG-N)
               MOVE FP-CREDIT TO WL-CREDIT(WS-LEG-N)
           END-IF.
       1100-LOAD-DTL.
           PERFORM UNTIL WS-DT-EOF = 'Y'
               READ DTL-FILE INTO FEE-BILL-DETAIL
                   AT END MOVE 'Y' TO WS-DT-EOF
               END-READ
               IF WS-DT-EOF NOT = 'Y'
                  AND FD-ACCOUNT-NO NOT = SPACES
                  AND FD-ACCOUNT-NO(1:2) NOT = 'HD'
                  AND FD-ACCOUNT-NO(1:2) NOT = 'TL'
                  AND WS-DTL-N < 2000
                   ADD 1 TO WS-DTL-N
                   MOVE FD-ACCOUNT-NO TO WD-ACCT(WS-DTL-N)
                   MOVE FD-INVOICE-ID TO WD-INV(WS-DTL-N)
                   MOVE FD-PERIOD TO WD-PERIOD(WS-DTL-N)
                   MOVE FD-BILLABLE-AUM TO WD-AUM(WS-DTL-N)
                   MOVE FD-DAYS TO WD-DAYS(WS-DTL-N)
                   MOVE FD-YEAR-DAYS TO WD-YDAYS(WS-DTL-N)
               END-IF
           END-PERFORM.
       2000-ONE.
           INITIALIZE ADV-PLATFORM-REC
           MOVE 'PC' TO PC-REC-TYPE
           MOVE WL-ADV(WS-I) TO PC-ADVISOR-ID
           MOVE WL-ACCT(WS-I) TO PC-ACCOUNT-NO
           MOVE WL-INV(WS-I) TO PC-INVOICE-ID
           MOVE WL-LEG(WS-I) TO PC-LEG-NO
           MOVE WL-PERIOD(WS-I) TO PC-PERIOD
           MOVE WL-ROLE(WS-I) TO PC-ROLE
           MOVE WL-SPLIT(WS-I) TO PC-SPLIT-PCT
           MOVE WL-CREDIT(WS-I) TO PC-CREDIT
           MOVE RX-BUS-DATE TO PC-BUS-DATE
           MOVE RX-RUN-ID TO PC-RUN-ID
           MOVE 0 TO WS-K
           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > WS-DTL-N
               IF WD-ACCT(WS-J) = WL-ACCT(WS-I)
                  AND WD-INV(WS-J) = WL-INV(WS-I)
                   MOVE WS-J TO WS-K
               END-IF
           END-PERFORM
           IF WS-K = 0
               MOVE 'NOAU' TO PC-RESULT
               MOVE '2' TO PC-SORT-SEQ
               ADD 1 TO WS-C-NOAU
           ELSE
               PERFORM 2100-PLATFORM
           END-IF
           WRITE RAW-OUT FROM ADV-PLATFORM-REC
           WRITE CUR-OUT FROM ADV-PLATFORM-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-OUT.
       2100-PLATFORM.
           MOVE WD-AUM(WS-K) TO PC-AUM
           MOVE WD-DAYS(WS-K) TO PC-DAYS
           MOVE WD-YDAYS(WS-K) TO WS-YEAR-DAYS
           IF WS-YEAR-DAYS = 0
               MOVE 365 TO WS-YEAR-DAYS
           END-IF
           COMPUTE WS-ACCT-PLAT ROUNDED =
               WD-AUM(WS-K) * 0.0005
               * WD-DAYS(WS-K) / WS-YEAR-DAYS
           PERFORM 2200-LEG-SHARE
           MOVE WS-SHARE TO PC-PLATFORM
           COMPUTE PC-NET = WL-CREDIT(WS-I) - WS-SHARE
           MOVE 'N' TO WS-FOUND
           MOVE WL-ADV(WS-I) TO AMF-KEY
           READ ADVM-FILE INTO ADV-ADVISOR-REC
               INVALID KEY
                   CONTINUE
               NOT INVALID KEY
                   MOVE AM-GRID-ID TO GRF-KEY
                   READ GRID-FILE INTO ADV-GRID-REC
                       INVALID KEY
                           CONTINUE
                       NOT INVALID KEY
                           MOVE 'Y' TO WS-FOUND
                   END-READ
           END-READ
           IF WS-FOUND = 'N'
               MOVE 'NOGD' TO PC-RESULT
               MOVE '3' TO PC-SORT-SEQ
               ADD 1 TO WS-C-NOGD
           ELSE
               MOVE GR-TIER-RATE(1) TO WS-GRID
               PERFORM VARYING WS-J FROM 1 BY 1
                       UNTIL WS-J > GR-TIER-CNT
                   IF AM-T12-PROD >= GR-TIER-FLOOR(WS-J)
                       MOVE GR-TIER-RATE(WS-J) TO WS-GRID
                   END-IF
               END-PERFORM
               MOVE WS-GRID TO PC-RATE
               COMPUTE PC-PAYOUT ROUNDED = PC-NET * WS-GRID
               MOVE 'PLAT' TO PC-RESULT
               MOVE '1' TO PC-SORT-SEQ
               ADD 1 TO WS-C-PLAT
           END-IF.
       2200-LEG-SHARE.
           MOVE 0 TO WS-PRIM WS-ALLOC
           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > WS-LEG-N
               IF WL-ACCT(WS-J) = WL-ACCT(WS-I)
                  AND WL-INV(WS-J) = WL-INV(WS-I)
                   IF WL-ROLE(WS-J) = 'P'
                       MOVE WS-J TO WS-PRIM
                   END-IF
               END-IF
           END-PERFORM
           IF WS-PRIM = 0
               MOVE WS-I TO WS-PRIM
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > WS-LEG-N
               IF WL-ACCT(WS-J) = WL-ACCT(WS-I)
                  AND WL-INV(WS-J) = WL-INV(WS-I)
                  AND WS-J NOT = WS-PRIM
                   COMPUTE WS-SHARE ROUNDED =
                       WS-ACCT-PLAT * WL-SPLIT(WS-J) / 100
                   ADD WS-SHARE TO WS-ALLOC
               END-IF
           END-PERFORM
           IF WS-I = WS-PRIM
               COMPUTE WS-SHARE = WS-ACCT-PLAT - WS-ALLOC
           ELSE
               COMPUTE WS-SHARE ROUNDED =
                   WS-ACCT-PLAT * WL-SPLIT(WS-I) / 100
           END-IF.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'PLATFORM'    TO FH-CTL-FILE-ID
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
           MOVE 'PLATFORM'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-OUT      TO FH-CTL-COUNT
           MOVE 0             TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:149)
           MOVE '4' TO RAW-OUT(150:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
