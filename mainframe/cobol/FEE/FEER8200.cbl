      *================================================================*
      * FEER8200 - DAILY FEE DECISION REPORT                           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEERDEC STEP FD020 (AFTER SORT WCSRDECN).                 *
      *   1 DISCOUNT / WAIVER REQUESTS DECIDED TODAY (WAIVER KSDS,     *
      *     FW-APPLIED-DATE = BUSINESS DATE): APPLIED, OR REJECTED     *
      *     WITH THE RULE (FEE-BR-002 BAND, CTR-BR-020 MAKER-CHECKER); *
      *   2 REQUESTS STILL PENDING (NO BOOKED TRADE YET) WITH AGE;     *
      *   3 ADVISORY BILLING OVERRIDES IN TODAY'S RUN (BILLDTL, ALL    *
      *     GENERATIONS, RUN ID DATED TODAY): MINIMUM FEE APPLIED,     *
      *     CAP APPLIED (FEE-BR-013), NEW ACCOUNT PRORATED (FEE-BR-030)*
      *   4 SCHEDULE VALIDATION (VSCHCUR, FEEB1200): STATUS OF EVERY   *
      *     SCHEDULE OF THE BUSINESS DATE AND ITS FIRST FINDING;       *
      *   5 BILLING AUM CAPTURE (AUMCUR, FEEB2100) OF THE BUSINESS     *
      *     DATE: QUARTER-END BILLABLE AUM AND NEW-ACCOUNT FUNDING AUM *
      *     PER ADVISORY ACCOUNT;                                      *
      *   6 TERMINATION REFUNDS (PRONCUR, FEEB2400) OF THE BUSINESS    *
      *     DATE: CLOSED ADVISORY ACCOUNTS, DAYS LEFT, QUARTER FEE,    *
      *     REFUND AND RESULT;                                         *
      *   7 SIGNIFICANT FLOW ADJUSTMENTS (FLOWCUR, FEEB2500) OF THE    *
      *     BUSINESS DATE: FLOW GROUPS, NET FLOW, AUM BEFORE / AFTER,  *
      *     ADJUSTMENT AND RESULT (FEE-BR-032);                        *
      *   8 MINIMUM / CAP CHECK (MINCUR, FEEB2600) OF THE BUSINESS     *
      *     DATE: BILLING UNITS, MINIMUM AND CAP OVERRIDES, DIFFERENCES*
      *     FROM THE RECOMPUTED FEE-BR-013 AMOUNTS;                    *
      *   9 INVOICES ISSUED TODAY (INVCUR, FEEB2700) FOR RPT: BILLS,   *
      *     TERMINATION REFUNDS AND FLOW ADJUSTMENTS WITH CLIENT,      *
      *     PERIOD, AMOUNT AND STATUS;                                 *
      *  10 FEE COLLECTION (COLLCUR, FEEB3100) OF THE BUSINESS DATE:   *
      *     INVOICES DEBITED FROM CASH / SWEEP, LIQUIDATION PROPOSALS, *
      *     30-DAY ADVISOR ALERTS, 60-DAY WRITE-OFF REVIEWS, REFUNDS;  *
      *  11 PAYING ACCOUNT (PAYRCUR, FEEB3200) OF THE BUSINESS DATE:   *
      *     UNCOLLECTED FEES DEBITED FROM THE DESIGNATED PAYING        *
      *     ACCOUNT, BLOCKED IRA FEES, REJECTED DESIGNATIONS;          *
      *  12 FEE REFUNDS (RFNDCUR, FEEB3300) OF THE BUSINESS DATE:      *
      *     REFUND / CREDIT INVOICES CREDITED TO THE ACCOUNT, HELD     *
      *     REFUNDS (QUARTER BILL NOT PAID, NO BALANCE);               *
      *  13 IRA CUSTODIAL FEE (IRACCUR, FEEB4100) OF THE BUSINESS      *
      *     DATE: IRAS CHARGED 50.00, WAIVED (HOUSEHOLD AUM >=         *
      *     100,000), NOT ENOUGH CASH / SWEEP, ALREADY DECIDED;        *
      *  14 PAPER STATEMENT FEE (PAPRCUR, FEEB4300) OF THE BUSINESS    *
      *     DATE: ACCOUNTS CHARGED 2.00 WITHOUT E-DELIVERY, E-DELIVERY *
      *     (NO FEE), UNCOLLECTED FEES OF EARLIER MONTHS RETRIED,      *
      *     CLOSED ACCOUNTS NOT CHARGED, ALREADY DECIDED;              *
      *  15 INACTIVITY FEE CONTROL (INACCUR, FEEB4200) OF THE          *
      *     BUSINESS DATE: ACCOUNTS ACTIVE, INACTIVE FOR 3 YEARS OR    *
      *     NEW, AND ANY INACTIVITY FEE CHARGED (NOT ALLOWED);         *
      *  16 FEE-BASED PRODUCTION CREDIT TO ADV (PRODCUR, FEEB7100) OF  *
      *     THE BUSINESS DATE: ONE LINE PER ADVISOR LEG OF A FEE       *
      *     COLLECTED TODAY, SPLIT BY THE SPLIT AGREEMENT;             *
      *  17 BILLING EXTRACT TO RPT (BILXCUR, FEEB7200) OF THE BUSINESS *
      *     DATE: INVOICES ISSUED TODAY WITH BILLABLE AUM, GROSS FEE,  *
      *     MINIMUM / CAP ADJUSTMENTS AND NET FEE;                     *
      *  18 DEFERRED REVENUE TO GLX (DEFRCUR, FEEB7300) OF THE BUSINESS*
      *     DATE: BILLS IN ADVANCE AND TERMINATION REFUNDS IN THEIR    *
      *     SERVICE PERIOD, RECOGNISED TO DATE / TODAY / MONTH TO DATE *
      *     AND THE UNEARNED DEFERRED AMOUNT (GLX-BR-021);             *
      *  19 EVERY FEE REJECT OF THE DAY; 20 DECISION SUMMARY.          *
      * IN : FEEWAIV (KSDS), BILLDTL, DECIN (SORTED FEE REJECTS)       *
      * OUT: RPTOUT -> WCL.FEE.JFEERDEC.DECRPT(+1) (133, ASA)          *
      * RULES : FEE-BR-002, FEE-BR-013, FEE-BR-030, CTR-BR-020         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEER8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT WAIV-FILE    ASSIGN TO FEEWAIV
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS FWF-KEY FILE STATUS IS WS-FS-FW.
           SELECT DTL-FILE     ASSIGN TO BILLDTL
               ORGANIZATION IS SEQUENTIAL.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT VSCH-FILE    ASSIGN TO VSCHIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT AUM-FILE     ASSIGN TO AUMIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT PRN-FILE     ASSIGN TO PRONIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT FLW-FILE     ASSIGN TO FLOWIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT MNC-FILE     ASSIGN TO MINCIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT IVX-FILE     ASSIGN TO INVCIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT COL-FILE     ASSIGN TO COLLIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT PYR-FILE     ASSIGN TO PAYRIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RFD-FILE     ASSIGN TO RFNDIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT IRC-FILE     ASSIGN TO IRACIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT INC-FILE     ASSIGN TO INACIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT PRC-FILE     ASSIGN TO PAPRIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT PRD-FILE     ASSIGN TO PRODIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT BLX-FILE     ASSIGN TO BILXIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT DFR-FILE     ASSIGN TO DEFRIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  WAIV-FILE.
       01  FWF-REC.
           05  FILLER                   PIC X(2).
           05  FWF-KEY                  PIC X(16).
           05  FILLER                   PIC X(132).
       FD  DTL-FILE RECORDING MODE F.
       01  DTL-REC                      PIC X(200).
       FD  PRN-FILE RECORDING MODE F.
       01  PRN-IN                       PIC X(150).
       FD  FLW-FILE RECORDING MODE F.
       01  FLW-IN                       PIC X(150).
       FD  MNC-FILE RECORDING MODE F.
       01  MNC-IN                       PIC X(150).
       FD  IVX-FILE RECORDING MODE F.
       01  IVX-IN                       PIC X(200).
       FD  COL-FILE RECORDING MODE F.
       01  COL-IN                       PIC X(150).
       FD  PYR-FILE RECORDING MODE F.
       01  PYR-IN                       PIC X(150).
       FD  RFD-FILE RECORDING MODE F.
       01  RFD-IN                       PIC X(150).
       FD  IRC-FILE RECORDING MODE F.
       01  IRC-IN                       PIC X(150).
       FD  PRC-FILE RECORDING MODE F.
       01  PRC-IN                       PIC X(150).
       FD  INC-FILE RECORDING MODE F.
       01  INC-IN                       PIC X(150).
       FD  DFR-FILE RECORDING MODE F.
       01  DFR-IN                       PIC X(200).
       FD  BLX-FILE RECORDING MODE F.
       01  BLX-IN                       PIC X(250).
       FD  PRD-FILE RECORDING MODE F.
       01  PRD-IN                       PIC X(200).
       FD  AUM-FILE RECORDING MODE F.
       01  AUM-IN                       PIC X(150).
       FD  VSCH-FILE RECORDING MODE F.
       01  VSCH-IN                      PIC X(150).
       FD  DECIN-FILE RECORDING MODE F.
       01  DECIN-REC                    PIC X(400).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY WCRPTRJW.
       COPY FEECWAIV.
       COPY FEECBDTL.
       COPY FEECVSCH.
       COPY FEECBAUM.
       COPY FEECPRON.
       COPY FEECFLOW.
       COPY FEECMINC.
       COPY FEECINVR.
       COPY FEECCOLL.
       COPY FEECPAYR.
       COPY FEECRFND.
       COPY FEECACFR.
       COPY FEECINAC.
       COPY FEECPROD.
       COPY FEECBLRX.
       COPY FEECDEFR.
       01  WS-FS-FW                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-REF                       PIC X(20).
       01  WS-DECISION                  PIC X(28).
       01  WS-SHOWN                     PIC 9(7).
       01  WS-AGE                       PIC S9(5) COMP-3.
       01  WS-E-AGE                     PIC ZZ,ZZ9.
       01  WS-E-PCT                     PIC ZZ9.99.
       01  WS-E-SCH                     PIC ---,--9.99.
       01  WS-E-DSC                     PIC ---,--9.99.
       01  WS-E-AUM                     PIC ---,---,--9.99.
       01  WS-E-GRS                     PIC ---,--9.99.
       01  WS-E-MIN                     PIC ---,--9.99.
       01  WS-E-CAP                     PIC ---,--9.99.
       01  WS-E-NET                     PIC ---,--9.99.
       01  WS-CNT.
           05  WS-W-APP                 PIC 9(7) VALUE 0.
           05  WS-W-REJ                 PIC 9(7) VALUE 0.
           05  WS-W-PEND                PIC 9(7) VALUE 0.
           05  WS-T-DISC                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-B-CNT                 PIC 9(7) VALUE 0.
           05  WS-B-MIN                 PIC 9(7) VALUE 0.
           05  WS-B-CAP                 PIC 9(7) VALUE 0.
           05  WS-B-NEW                 PIC 9(7) VALUE 0.
           05  WS-T-MIN                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-CAP                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-V-CNT                 PIC 9(7) VALUE 0.
           05  WS-V-OK                  PIC 9(7) VALUE 0.
           05  WS-V-WARN                PIC 9(7) VALUE 0.
           05  WS-V-ERR                 PIC 9(7) VALUE 0.
           05  WS-V-MISS                PIC 9(7) VALUE 0.
           05  WS-A-CNT                 PIC 9(7) VALUE 0.
           05  WS-A-QE                  PIC 9(7) VALUE 0.
           05  WS-A-NEW                 PIC 9(7) VALUE 0.
           05  WS-A-DATE                PIC 9(8) VALUE 0.
           05  WS-A-T-AUM               PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-A-T-FUND              PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-A-E1                      PIC ---,---,---,--9.99.
       01  WS-A-E2                      PIC ---,---,---,--9.99.
       01  WS-A-E3                      PIC ---,---,---,--9.99.
       01  WS-P-CNT                     PIC 9(7) VALUE 0.
       01  WS-P-REF                     PIC 9(7) VALUE 0.
       01  WS-P-DUP                     PIC 9(7) VALUE 0.
       01  WS-P-NOIV                    PIC 9(7) VALUE 0.
       01  WS-P-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-P-E1                      PIC ---,---,--9.99.
       01  WS-P-E2                      PIC ---,---,--9.99.
       01  WS-F-CNT                     PIC 9(7) VALUE 0.
       01  WS-F-ADJ                     PIC 9(7) VALUE 0.
       01  WS-F-DUP                     PIC 9(7) VALUE 0.
       01  WS-F-REJ                     PIC 9(7) VALUE 0.
       01  WS-F-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-F-E1                      PIC ---,---,--9.99.
       01  WS-F-E2                      PIC ---,---,--9.99.
       01  WS-F-E3                      PIC ---,---,--9.99.
       01  WS-F-E4                      PIC ---,---,--9.99.
       01  WS-M-CNT                     PIC 9(7) VALUE 0.
       01  WS-M-MIN                     PIC 9(7) VALUE 0.
       01  WS-M-CAP                     PIC 9(7) VALUE 0.
       01  WS-M-DIFF                    PIC 9(7) VALUE 0.
       01  WS-M-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-M-E1                      PIC ---,---,--9.99.
       01  WS-M-E2                      PIC ---,---,--9.99.
       01  WS-M-E3                      PIC ---,---,--9.99.
       01  WS-M-E4                      PIC ---,---,--9.99.
       01  WS-I-CNT                     PIC 9(7) VALUE 0.
       01  WS-I-BILL                    PIC 9(7) VALUE 0.
       01  WS-I-RFND                    PIC 9(7) VALUE 0.
       01  WS-I-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-I-E1                      PIC ---,---,--9.99.
       01  WS-L-CNT                     PIC 9(7) VALUE 0.
       01  WS-L-PAID                    PIC 9(7) VALUE 0.
       01  WS-L-LIQD                    PIC 9(7) VALUE 0.
       01  WS-L-ALRT                    PIC 9(7) VALUE 0.
       01  WS-L-WOFF                    PIC 9(7) VALUE 0.
       01  WS-L-RFND                    PIC 9(7) VALUE 0.
       01  WS-L-PAIDAMT                 PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-L-OPENAMT                 PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-L-E1                      PIC ---,---,--9.99.
       01  WS-L-E2                      PIC ---,---,--9.99.
       01  WS-L-E3                      PIC ---,---,--9.99.
       01  WS-L-E4                      PIC ---,---,--9.99.
       01  WS-Y-CNT                     PIC 9(7) VALUE 0.
       01  WS-Y-PPAY                    PIC 9(7) VALUE 0.
       01  WS-Y-BLKI                    PIC 9(7) VALUE 0.
       01  WS-Y-REJ                     PIC 9(7) VALUE 0.
       01  WS-Y-LEFT                    PIC 9(7) VALUE 0.
       01  WS-Y-PPAYAMT                 PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-Y-E1                      PIC ---,---,--9.99.
       01  WS-Y-E2                      PIC ---,---,--9.99.
       01  WS-Y-E3                      PIC ---,---,--9.99.
       01  WS-Y-E4                      PIC ---,---,--9.99.
       01  WS-R-CNT                     PIC 9(7) VALUE 0.
       01  WS-R-RFND                    PIC 9(7) VALUE 0.
       01  WS-R-HOLD                    PIC 9(7) VALUE 0.
       01  WS-R-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-R-E1                      PIC ---,---,--9.99.
       01  WS-R-E2                      PIC ---,---,--9.99.
       01  WS-R-E3                      PIC ---,---,--9.99.
       01  WS-C-CNT                     PIC 9(7) VALUE 0.
       01  WS-C-CHRG                    PIC 9(7) VALUE 0.
       01  WS-C-WAIV                    PIC 9(7) VALUE 0.
       01  WS-C-INSF                    PIC 9(7) VALUE 0.
       01  WS-C-DUP                     PIC 9(7) VALUE 0.
       01  WS-C-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-C-E1                      PIC ---,---,--9.99.
       01  WS-C-E2                      PIC ---,---,---,--9.99.
       01  WS-C-E3                      PIC ---,---,--9.99.
       01  WS-C-E4                      PIC ---,---,--9.99.
       01  WS-C-E5                      PIC ---,---,--9.99.
       01  WS-N-CNT                     PIC 9(7) VALUE 0.
       01  WS-N-ACTV                    PIC 9(7) VALUE 0.
       01  WS-N-INAC                    PIC 9(7) VALUE 0.
       01  WS-N-NEWA                    PIC 9(7) VALUE 0.
       01  WS-N-VIOL                    PIC 9(7) VALUE 0.
       01  WS-N-VIOLAMT                 PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-N-E1                      PIC ZZ,ZZ9.
       01  WS-N-E2                      PIC ---,---,--9.99.
       01  WS-Q-CNT                     PIC 9(7) VALUE 0.
       01  WS-Q-CHRG                    PIC 9(7) VALUE 0.
       01  WS-Q-EDEL                    PIC 9(7) VALUE 0.
       01  WS-Q-INSF                    PIC 9(7) VALUE 0.
       01  WS-Q-CLOS                    PIC 9(7) VALUE 0.
       01  WS-Q-DUP                     PIC 9(7) VALUE 0.
       01  WS-Q-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-Q-E1                      PIC ---,---,--9.99.
       01  WS-Q-E2                      PIC ---,---,--9.99.
       01  WS-Q-E3                      PIC ---,---,--9.99.
       01  WS-G-CNT                     PIC 9(7) VALUE 0.
       01  WS-G-CRED                    PIC 9(7) VALUE 0.
       01  WS-G-DFLT                    PIC 9(7) VALUE 0.
       01  WS-G-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-G-E1                      PIC ---,---,--9.99.
       01  WS-G-E2                      PIC ---,---,--9.99.
       01  WS-G-E3                      PIC ZZ9.9999.
       01  WS-X-CNT                     PIC 9(7) VALUE 0.
       01  WS-X-BILL                    PIC 9(7) VALUE 0.
       01  WS-X-RFND                    PIC 9(7) VALUE 0.
       01  WS-X-NODT                    PIC 9(7) VALUE 0.
       01  WS-X-TOTAL                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-X-E1                      PIC ---,---,--9.99.
       01  WS-X-E2                      PIC ---,---,--9.99.
       01  WS-X-E3                      PIC ---,---,--9.99.
       01  WS-X-E4                      PIC ---,---,--9.99.
       01  WS-X-E5                      PIC ---,---,---,--9.99.
       01  WS-D-CNT                     PIC 9(7) VALUE 0.
       01  WS-D-BILL                    PIC 9(7) VALUE 0.
       01  WS-D-RFND                    PIC 9(7) VALUE 0.
       01  WS-D-TODAY                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-D-MTD                     PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-D-DEFR                    PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-D-E1                      PIC ---,---,--9.99.
       01  WS-D-E2                      PIC ---,---,--9.99.
       01  WS-D-E3                      PIC ---,---,--9.99.
       01  WS-D-E4                      PIC ---,---,--9.99.
       01  WS-D-E5                      PIC ---,---,--9.99.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEER8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT WAIV-FILE DTL-FILE VSCH-FILE AUM-FILE PRN-FILE
                      FLW-FILE MNC-FILE IVX-FILE COL-FILE PYR-FILE
                      RFD-FILE IRC-FILE PRC-FILE INC-FILE
                      PRD-FILE BLX-FILE DFR-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-FW NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON FEEWAIV' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'FEE' TO RP-APP
           MOVE 'DAILY FEE DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-WAIVERS
           PERFORM 2000-PENDING
           PERFORM 3000-BILLING
           PERFORM 3500-SCHEDULES
           PERFORM 3700-BILL-AUM
           PERFORM 3800-REFUNDS
           PERFORM 3900-FLOWS
           PERFORM 3950-MINCAP
           PERFORM 3970-INVOICES
           PERFORM 3980-COLLECT
           PERFORM 3990-PAYACCT
           PERFORM 3995-REFUNDS
           PERFORM 3997-IRACFEE
           PERFORM 3999-PAPRFEE
           PERFORM 3998-INACT
           PERFORM 3996-FEEPROD
           PERFORM 3994-BILLEXTR
           PERFORM 3993-DEFREV
           PERFORM 8500-REJ-SECTION
           PERFORM 4000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE WAIV-FILE DTL-FILE VSCH-FILE AUM-FILE PRN-FILE
                 FLW-FILE MNC-FILE IVX-FILE COL-FILE PYR-FILE
                 RFD-FILE IRC-FILE PRC-FILE INC-FILE
                 PRD-FILE BLX-FILE DFR-FILE
                 REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE FEE-BR-002 / CTR-BR-020 DISCOUNT APPROVAL OUTCOME
       1000-WAIVERS.
           MOVE 'DISCOUNT / WAIVER REQUESTS DECIDED TODAY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'REQUEST ID       TRADE / ORDER        T    PCT '
                  'MAKER    CHECKER  CHK ROLE SCHED COMM   DISCOUNT '
                  'DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 0 TO WS-SHOWN
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ WAIV-FILE INTO FEE-WAIVER-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF FW-PENDING
                       ADD 1 TO WS-W-PEND
                   END-IF
                   IF FW-APPLIED-DATE = RX-BUS-DATE
                      AND (FW-APPLIED OR FW-REJECTED)
                       PERFORM 1100-WAIVER-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-SHOWN = 0
               MOVE '   NONE - NO DISCOUNT OR WAIVER DECIDED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-WAIVER-LINE.
           ADD 1 TO WS-SHOWN
           MOVE SPACES TO WS-DECISION
           IF FW-APPLIED
               ADD 1 TO WS-W-APP
               ADD FW-DISCOUNT-AMT TO WS-T-DISC
               MOVE 'APPLIED' TO WS-DECISION
           ELSE
               ADD 1 TO WS-W-REJ
               STRING 'REJECTED ' FW-REJECT-RULE
                   DELIMITED BY SIZE INTO WS-DECISION
           END-IF
           IF FW-TRADE-ID NOT = SPACES
               MOVE FW-TRADE-ID TO WS-REF
           ELSE
               MOVE FW-ORDER-ID TO WS-REF
           END-IF
           MOVE FW-DISC-PCT     TO WS-E-PCT
           MOVE FW-SCHED-COMM   TO WS-E-SCH
           MOVE FW-DISCOUNT-AMT TO WS-E-DSC
           STRING FW-REQUEST-ID ' ' WS-REF ' ' FW-TYPE ' ' WS-E-PCT
                  ' ' FW-MAKER ' ' FW-CHECKER ' ' FW-CHECKER-ROLE
                  ' ' WS-E-SCH ' ' WS-E-DSC ' ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       2000-PENDING.
           MOVE 'REQUESTS PENDING - NO BOOKED TRADE FOR THE ORDER YET'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'REQUEST ID       ORDER ID         T    PCT '
                  'REQUESTED   AGE MAKER    CHECKER'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           IF WS-W-PEND = 0
               MOVE '   NONE - NO REQUEST WAITING' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
               EXIT PARAGRAPH
           END-IF
           CLOSE WAIV-FILE
           OPEN INPUT WAIV-FILE
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ WAIV-FILE INTO FEE-WAIVER-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND FW-PENDING
                   COMPUTE WS-AGE =
                       FUNCTION INTEGER-OF-DATE(RX-BUS-DATE)
                     - FUNCTION INTEGER-OF-DATE(FW-REQUEST-DATE)
                   MOVE WS-AGE TO WS-E-AGE
                   MOVE FW-DISC-PCT TO WS-E-PCT
                   STRING FW-REQUEST-ID ' ' FW-ORDER-ID ' ' FW-TYPE
                          ' ' WS-E-PCT ' ' FW-REQUEST-DATE ' '
                          WS-E-AGE ' ' FW-MAKER ' ' FW-CHECKER
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM.
      *> RULE FEE-BR-013 MINIMUM / CAP, FEE-BR-030 NEW ACCOUNT
       3000-BILLING.
           MOVE 'ADVISORY BILLING OVERRIDES IN TODAY''S RUN (BILLDTL)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    HOUSEHOLD  SCHEDULE T   BILLABLE AUM '
                  '     GROSS    MIN ADJ    CAP ADJ    NET FEE '
                  'DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 0 TO WS-SHOWN
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ DTL-FILE INTO FEE-BILL-DETAIL
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND FD-RUN-ID(2:6) = RX-BUS-DATE(3:6)
                   ADD 1 TO WS-B-CNT
                   PERFORM 3100-ONE-BILL
               END-IF
           END-PERFORM
           IF WS-SHOWN = 0
               MOVE '   NONE - EVERY ACCOUNT BILLED AT SCHEDULE'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3100-ONE-BILL.
           MOVE SPACES TO WS-DECISION
           EVALUATE TRUE
               WHEN FD-CAP-ADJ NOT = 0
                   ADD 1 TO WS-B-CAP
                   ADD FD-CAP-ADJ TO WS-T-CAP
                   MOVE 'CAP APPLIED FEE-BR-013' TO WS-DECISION
               WHEN FD-MIN-ADJ NOT = 0
                   ADD 1 TO WS-B-MIN
                   ADD FD-MIN-ADJ TO WS-T-MIN
                   MOVE 'MINIMUM APPLIED FEE-BR-013' TO WS-DECISION
           END-EVALUATE
           IF FD-BILL-TYPE = 'N'
               ADD 1 TO WS-B-NEW
               IF WS-DECISION = SPACES
                   MOVE 'NEW ACCT PRORATED FEE-BR-030' TO WS-DECISION
               END-IF
           END-IF
           IF WS-DECISION NOT = SPACES
               ADD 1 TO WS-SHOWN
               MOVE FD-BILLABLE-AUM TO WS-E-AUM
               MOVE FD-GROSS-FEE    TO WS-E-GRS
               MOVE FD-MIN-ADJ      TO WS-E-MIN
               MOVE FD-CAP-ADJ      TO WS-E-CAP
               MOVE FD-NET-FEE      TO WS-E-NET
               STRING FD-ACCOUNT-NO ' ' FD-HOUSEHOLD-ID ' '
                      FD-SCHED-ID ' ' FD-BILL-TYPE ' ' WS-E-AUM ' '
                      WS-E-GRS ' ' WS-E-MIN ' ' WS-E-CAP ' '
                      WS-E-NET ' ' WS-DECISION
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> SCHEDULE VALIDATION RESULTS OF THE BUSINESS DATE (FEEB1200)
       3500-SCHEDULES.
           MOVE 'SCHEDULE VALIDATION (FEEB1200)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'SCHEDULE METHOD STATUS ERR WRN'
                  '  EFF FROM  EFF TO  FIRST FINDING'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ VSCH-FILE INTO FEE-SCHED-VALID-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND VS-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-V-CNT
                   EVALUATE VS-STATUS
                       WHEN 'OK'   ADD 1 TO WS-V-OK
                       WHEN 'WARN' ADD 1 TO WS-V-WARN
                       WHEN 'ERR'  ADD 1 TO WS-V-ERR
                       WHEN 'MISS' ADD 1 TO WS-V-MISS
                   END-EVALUATE
                   STRING VS-SCHED-ID ' ' VS-METHOD '   ' VS-STATUS
                          '   ' VS-ERR-CNT ' ' VS-WARN-CNT '  '
                          VS-EFF-FROM '  ' VS-EFF-TO '  '
                          VS-FIRST-MSG(1:50)
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-V-CNT = 0
               MOVE '   NONE - NO SCHEDULE VALIDATION FOR TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           STRING 'SCHEDULES ' WS-V-CNT '  VALID ' WS-V-OK
                  '  WARNINGS ' WS-V-WARN '  ERRORS ' WS-V-ERR
                  '  REQUIRED MISSING ' WS-V-MISS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> BILLING AUM CAPTURE OF THE BUSINESS DATE (FEEB2100)
       3700-BILL-AUM.
           MOVE 'BILLING AUM CAPTURE (FEEB2100)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    KIND  VAL / FUND DATE'
                  '       BILLABLE AUM        FUNDING AUM'
                  '     EXCLUDED AUM'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ AUM-FILE INTO FEE-BILL-AUM
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND FA-REC-TYPE = 'HD'
                   MOVE AUM-IN TO WC-FILHDR-REC
                   MOVE FH-BUS-DATE TO WS-A-DATE
               END-IF
               IF WS-IN-EOF NOT = 'Y' AND FA-REC-TYPE = 'FA'
                  AND WS-A-DATE = RX-BUS-DATE
                   ADD 1 TO WS-A-CNT
                   MOVE FA-BILLABLE-AUM TO WS-A-E1
                   MOVE FA-FUNDING-AUM TO WS-A-E2
                   MOVE FA-EXCLUDED-AUM TO WS-A-E3
                   IF FA-FUNDING-DATE > 0
                       ADD 1 TO WS-A-NEW
                       ADD FA-FUNDING-AUM TO WS-A-T-FUND
                       STRING FA-ACCOUNT-NO ' ' 'NEW ' '  '
                              FA-FUNDING-DATE '        '
                              WS-A-E1 ' ' WS-A-E2 ' ' WS-A-E3
                              DELIMITED BY SIZE INTO RP-TEXT
                   ELSE
                       ADD 1 TO WS-A-QE
                       ADD FA-BILLABLE-AUM TO WS-A-T-AUM
                       STRING FA-ACCOUNT-NO ' ' 'QEND' '  '
                              FA-VALUATION-DATE '        '
                              WS-A-E1 ' ' WS-A-E2 ' ' WS-A-E3
                              DELIMITED BY SIZE INTO RP-TEXT
                   END-IF
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-A-CNT = 0
               MOVE '   NONE - NO BILLING AUM CAPTURED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-A-T-AUM TO WS-A-E1
           MOVE WS-A-T-FUND TO WS-A-E2
           STRING 'ACCOUNTS ' WS-A-CNT '  QUARTER-END ' WS-A-QE
                  '  NEW ' WS-A-NEW
                  '  BILLABLE AUM ' WS-A-E1
                  '  FUNDING AUM ' WS-A-E2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> TERMINATION REFUNDS OF THE BUSINESS DATE (FEEB2400)
       3800-REFUNDS.
           MOVE 'TERMINATION REFUNDS (FEEB2400)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    HOUSEHOLD  PERIOD CLOSE DT'
                  '  DAYS  LEFT     QUARTER FEE'
                  '       REFUND  RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PRN-FILE INTO FEE-PRORATE-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PRN-IN(1:2) NOT = 'HD'
                  AND PRN-IN(1:2) NOT = 'TL'
                  AND PN-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-P-CNT
                   EVALUATE PN-RESULT
                       WHEN 'REF'
                       WHEN 'PAID'
                           ADD 1 TO WS-P-REF
                           ADD PN-REFUND TO WS-P-TOTAL
                       WHEN 'DUP'
                           ADD 1 TO WS-P-DUP
                       WHEN OTHER
                           ADD 1 TO WS-P-NOIV
                   END-EVALUATE
                   MOVE PN-FEE-Q TO WS-P-E1
                   MOVE PN-REFUND TO WS-P-E2
                   STRING PN-ACCOUNT-NO ' ' PN-HOUSEHOLD-ID ' '
                          PN-PERIOD ' ' PN-CLOSE-DATE '  '
                          PN-Q-DAYS '   ' PN-DAYS-LEFT ' '
                          WS-P-E1 ' ' WS-P-E2 '  ' PN-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-P-CNT = 0
               MOVE '   NONE - NO ADVISORY ACCOUNT CLOSED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-P-TOTAL TO WS-P-E2
           STRING 'CLOSURES ' WS-P-CNT '  REFUNDS ' WS-P-REF
                  '  ALREADY ISSUED ' WS-P-DUP
                  '  NOT REFUNDED ' WS-P-NOIV
                  '  REFUND TOTAL ' WS-P-E2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> SIGNIFICANT FLOW ADJUSTMENTS OF THE BUSINESS DATE (FEEB2500)
       3900-FLOWS.
           MOVE 'SIGNIFICANT FLOW ADJUSTMENTS (FEEB2500)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    HOUSEHOLD  FLOW START'
                  '  FLOW END   FLOWS'
                  '     NET FLOW    AUM BEFORE'
                  '     AUM AFTER   ADJUSTMENT  RES'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ FLW-FILE INTO FEE-FLOW-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND FLW-IN(1:2) NOT = 'HD'
                  AND FLW-IN(1:2) NOT = 'TL'
                  AND FL-BUS-DATE = RX-BUS-DATE
                   MOVE FLW-IN TO FEE-FLOW-REC
                   ADD 1 TO WS-F-CNT
                   EVALUATE FL-RESULT
                       WHEN 'ADJ'
                           ADD 1 TO WS-F-ADJ
                           ADD FL-ADJUST TO WS-F-TOTAL
                       WHEN 'DUP'
                           ADD 1 TO WS-F-DUP
                       WHEN OTHER
                           ADD 1 TO WS-F-REJ
                   END-EVALUATE
                   MOVE FL-NET-FLOW TO WS-F-E1
                   MOVE FL-AUM-BEFORE TO WS-F-E2
                   MOVE FL-AUM-AFTER TO WS-F-E3
                   MOVE FL-ADJUST TO WS-F-E4
                   STRING FL-ACCOUNT-NO ' ' FL-HOUSEHOLD-ID ' '
                          FL-FLOW-START '  ' FL-FLOW-END '   '
                          FL-FLOW-CNT ' ' WS-F-E1 ' '
                          WS-F-E2 ' ' WS-F-E3 ' ' WS-F-E4 '  '
                          FL-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-F-CNT = 0
               MOVE '   NONE - NO SIGNIFICANT FLOW TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-F-TOTAL TO WS-F-E3
           STRING 'SIGNIFICANT GROUPS ' WS-F-CNT
                  '  ADJUSTMENTS ' WS-F-ADJ
                  '  ALREADY STORED ' WS-F-DUP
                  '  REJECTED ' WS-F-REJ
                  '  ADJUSTMENT TOTAL ' WS-F-E3
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> MINIMUM / CAP CHECK OF THE BUSINESS DATE (FEEB2600)
       3950-MINCAP.
           MOVE 'MINIMUM / CAP CHECK (FEEB2600)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'PERIOD HOUSEHOLD  ACCOUNT    T'
                  ' ACCTS     GROSS FEE'
                  '  MINIMUM ADJ'
                  '    CAP ADJ'
                  '      NET FEE  RESULT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ MNC-FILE INTO FEE-MINCAP-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND MNC-IN(1:2) NOT = 'HD'
                  AND MNC-IN(1:2) NOT = 'TL'
                  AND MC-BUS-DATE = RX-BUS-DATE
                   MOVE MNC-IN TO FEE-MINCAP-REC
                   ADD 1 TO WS-M-CNT
                   ADD MC-NET-FEE TO WS-M-TOTAL
                   EVALUATE MC-RESULT
                       WHEN 'MINQ'
                           ADD 1 TO WS-M-MIN
                       WHEN 'CAPQ'
                           ADD 1 TO WS-M-CAP
                       WHEN 'BOTH'
                           ADD 1 TO WS-M-MIN
                           ADD 1 TO WS-M-CAP
                       WHEN 'DIFF'
                           ADD 1 TO WS-M-DIFF
                       WHEN OTHER
                           CONTINUE
                   END-EVALUATE
                   MOVE MC-GROSS-FEE TO WS-M-E1
                   MOVE MC-MIN-ADJ TO WS-M-E2
                   MOVE MC-CAP-ADJ TO WS-M-E3
                   MOVE MC-NET-FEE TO WS-M-E4
                   STRING MC-PERIOD ' ' MC-HOUSEHOLD-ID ' '
                          MC-ACCOUNT-NO ' ' MC-BILL-TYPE ' '
                          MC-ACCT-CNT ' ' WS-M-E1 ' '
                          WS-M-E2 ' ' WS-M-E3 ' '
                          WS-M-E4 '  ' MC-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-M-CNT = 0
               MOVE '   NONE - NO BILLING DETAIL TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-M-TOTAL TO WS-M-E4
           STRING 'BILLING UNITS ' WS-M-CNT
                  '  MINIMUM APPLIED ' WS-M-MIN
                  '  CAP APPLIED ' WS-M-CAP
                  '  DIFFERENCES ' WS-M-DIFF
                  '  NET FEES ' WS-M-E4
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> INVOICES ISSUED TODAY FOR RPT (FEEB2700)
       3970-INVOICES.
           MOVE 'INVOICES ISSUED TODAY (FEEB2700)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'CLIENT     ACCOUNT    HOUSEHOLD  '
                  'INVOICE ID       PERIOD T'
                  ' KIND  ST        AMOUNT'
                  '  PERIOD START  END'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ IVX-FILE INTO FEE-INVOICE-EXTRACT
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND IVX-IN(1:2) NOT = 'HD'
                  AND IVX-IN(1:2) NOT = 'TL'
                  AND IV-BUS-DATE = RX-BUS-DATE
                   MOVE IVX-IN TO FEE-INVOICE-EXTRACT
                   ADD 1 TO WS-I-CNT
                   ADD IV-AMOUNT TO WS-I-TOTAL
                   IF IV-KIND = 'BILL'
                       ADD 1 TO WS-I-BILL
                   ELSE
                       ADD 1 TO WS-I-RFND
                   END-IF
                   MOVE IV-AMOUNT TO WS-I-E1
                   STRING IV-CLIENT-ID ' ' IV-ACCOUNT-NO ' '
                          IV-HOUSEHOLD-ID ' ' IV-INVOICE-ID ' '
                          IV-PERIOD ' ' IV-BILL-TYPE ' '
                          IV-KIND ' ' IV-STATUS ' ' WS-I-E1 '  '
                          IV-PERIOD-START ' ' IV-PERIOD-END
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-I-CNT = 0
               MOVE '   NONE - NO INVOICE ISSUED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-I-TOTAL TO WS-I-E1
           STRING 'INVOICES ' WS-I-CNT '  BILLS ' WS-I-BILL
                  '  REFUNDS / ADJUSTMENTS ' WS-I-RFND
                  '  NET AMOUNT ' WS-I-E1
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> FEE COLLECTION OF THE BUSINESS DATE (FEEB3100)
       3980-COLLECT.
           MOVE 'FEE COLLECTION (FEEB3100)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    PERIOD T INVOICE ID      '
                  ' ISSUED    AGE'
                  '       AMOUNT'
                  '    FROM CASH'
                  '   FROM SWEEP'
                  '    SHORTFALL  RES'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ COL-FILE INTO FEE-COLLECT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND COL-IN(1:2) NOT = 'HD'
                  AND COL-IN(1:2) NOT = 'TL'
                  AND CL-BUS-DATE = RX-BUS-DATE
                   MOVE COL-IN TO FEE-COLLECT-REC
                   ADD 1 TO WS-L-CNT
                   EVALUATE CL-RESULT
                       WHEN 'PAID'
                           ADD 1 TO WS-L-PAID
                           ADD CL-AMOUNT TO WS-L-PAIDAMT
                       WHEN 'LIQD'
                           ADD 1 TO WS-L-LIQD
                           ADD CL-AMOUNT TO WS-L-OPENAMT
                       WHEN 'ALRT'
                           ADD 1 TO WS-L-ALRT
                           ADD CL-AMOUNT TO WS-L-OPENAMT
                       WHEN 'WOFF'
                           ADD 1 TO WS-L-WOFF
                           ADD CL-AMOUNT TO WS-L-OPENAMT
                       WHEN OTHER
                           ADD 1 TO WS-L-RFND
                   END-EVALUATE
                   MOVE CL-AMOUNT TO WS-L-E1
                   MOVE CL-FROM-CASH TO WS-L-E2
                   MOVE CL-FROM-SWEEP TO WS-L-E3
                   MOVE CL-SHORTFALL TO WS-L-E4
                   STRING CL-ACCOUNT-NO ' ' CL-PERIOD ' '
                          CL-BILL-TYPE ' ' CL-INVOICE-ID ' '
                          CL-ISSUE-DATE ' ' CL-AGE-DAYS ' '
                          WS-L-E1 ' ' WS-L-E2 ' ' WS-L-E3 ' '
                          WS-L-E4 '  ' CL-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-L-CNT = 0
               MOVE '   NONE - NO INVOICE DUE FOR COLLECTION TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-L-PAIDAMT TO WS-L-E1
           MOVE WS-L-OPENAMT TO WS-L-E2
           STRING 'INVOICES DUE ' WS-L-CNT '  COLLECTED ' WS-L-PAID
                  ' ' WS-L-E1
                  '  LIQUIDATION ' WS-L-LIQD
                  '  ALERTS ' WS-L-ALRT
                  '  WRITE-OFF REVIEW ' WS-L-WOFF
                  '  UNCOLLECTED ' WS-L-E2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> PAYING ACCOUNT OF THE BUSINESS DATE (FEEB3200)
       3990-PAYACCT.
           MOVE 'PAYING ACCOUNT (FEEB3200)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    PERIOD T INVOICE ID      '
                  ' PAYER      AGE'
                  '       AMOUNT'
                  '    FROM CASH'
                  '   FROM SWEEP'
                  '  PAYER AVAIL  RES '
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PYR-FILE INTO FEE-PAYRES-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PYR-IN(1:2) NOT = 'HD'
                  AND PYR-IN(1:2) NOT = 'TL'
                  AND PR-BUS-DATE = RX-BUS-DATE
                   MOVE PYR-IN TO FEE-PAYRES-REC
                   ADD 1 TO WS-Y-CNT
                   EVALUATE PR-RESULT
                       WHEN 'PPAY'
                           ADD 1 TO WS-Y-PPAY
                           ADD PR-AMOUNT TO WS-Y-PPAYAMT
                       WHEN 'BLKI'
                           ADD 1 TO WS-Y-BLKI
                       WHEN 'NOCN'
                       WHEN 'DIFFH'
                       WHEN 'SELF'
                       WHEN 'NOAC'
                           ADD 1 TO WS-Y-REJ
                       WHEN OTHER
                           ADD 1 TO WS-Y-LEFT
                   END-EVALUATE
                   MOVE PR-AMOUNT TO WS-Y-E1
                   MOVE PR-FROM-CASH TO WS-Y-E2
                   MOVE PR-FROM-SWEEP TO WS-Y-E3
                   MOVE PR-PAYER-AVAIL TO WS-Y-E4
                   STRING PR-ACCOUNT-NO ' ' PR-PERIOD ' '
                          PR-BILL-TYPE ' ' PR-INVOICE-ID ' '
                          PR-PAYER-ACCT ' ' PR-AGE-DAYS ' '
                          WS-Y-E1 ' ' WS-Y-E2 ' ' WS-Y-E3 ' '
                          WS-Y-E4 '  ' PR-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-Y-CNT = 0
               MOVE '   NONE - NO UNCOLLECTED FEE FOR A PAYING ACCOUNT'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-Y-PPAYAMT TO WS-Y-E1
           STRING 'UNCOLLECTED FEES ' WS-Y-CNT
                  '  PAID BY PAYER ' WS-Y-PPAY
                  ' ' WS-Y-E1
                  '  IRA BLOCKED ' WS-Y-BLKI
                  '  DESIGNATION REJECTED ' WS-Y-REJ
                  '  STILL OPEN ' WS-Y-LEFT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> FEE REFUNDS OF THE BUSINESS DATE (FEEB3300)
       3995-REFUNDS.
           MOVE 'FEE REFUNDS (FEEB3300)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    PERIOD T INVOICE ID      '
                  ' ISSUED    STATUS'
                  '       AMOUNT'
                  '       REFUND'
                  '  SWEEP AFTER'
                  '  BILL  RES '
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ RFD-FILE INTO FEE-REFUND-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND RFD-IN(1:2) NOT = 'HD'
                  AND RFD-IN(1:2) NOT = 'TL'
                  AND RF-BUS-DATE = RX-BUS-DATE
                   MOVE RFD-IN TO FEE-REFUND-REC
                   ADD 1 TO WS-R-CNT
                   IF RF-RESULT = 'RFND'
                       ADD 1 TO WS-R-RFND
                       ADD RF-REFUND TO WS-R-TOTAL
                   ELSE
                       ADD 1 TO WS-R-HOLD
                   END-IF
                   MOVE RF-AMOUNT TO WS-R-E1
                   MOVE RF-REFUND TO WS-R-E2
                   MOVE RF-SWEEP-AFTER TO WS-R-E3
                   STRING RF-ACCOUNT-NO ' ' RF-PERIOD ' '
                          RF-BILL-TYPE ' ' RF-INVOICE-ID ' '
                          RF-ISSUE-DATE ' ' RF-ACCT-STATUS ' '
                          WS-R-E1 ' ' WS-R-E2 ' ' WS-R-E3 '   '
                          RF-ORIG-STATUS '  ' RF-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-R-CNT = 0
               MOVE '   NONE - NO REFUND DUE TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-R-TOTAL TO WS-R-E1
           STRING 'REFUNDS DUE ' WS-R-CNT
                  '  CREDITED ' WS-R-RFND
                  ' ' WS-R-E1
                  '  HELD ' WS-R-HOLD
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> IRA CUSTODIAL FEE OF THE BUSINESS DATE (FEEB4100)
       3997-IRACFEE.
           MOVE 'IRA CUSTODIAL FEE (FEEB4100)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    TYPE PERIOD HOUSEHOLD '
                  '        HH AUM'
                  '        FEE'
                  '   FROM CASH'
                  '  FROM SWEEP'
                  '   AVAILABLE  RES '
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ IRC-FILE INTO FEE-ACCTRES-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND IRC-IN(1:2) NOT = 'HD'
                  AND IRC-IN(1:2) NOT = 'TL'
                  AND AR-BUS-DATE = RX-BUS-DATE
                   MOVE IRC-IN TO FEE-ACCTRES-REC
                   ADD 1 TO WS-C-CNT
                   EVALUATE AR-RESULT
                       WHEN 'CHRG'
                           ADD 1 TO WS-C-CHRG
                           ADD AR-FEE TO WS-C-TOTAL
                       WHEN 'WAIV'
                           ADD 1 TO WS-C-WAIV
                       WHEN 'DUP'
                           ADD 1 TO WS-C-DUP
                       WHEN OTHER
                           ADD 1 TO WS-C-INSF
                   END-EVALUATE
                   MOVE AR-HH-AUM TO WS-C-E2
                   MOVE AR-FEE TO WS-C-E1
                   MOVE AR-FROM-CASH TO WS-C-E3
                   MOVE AR-FROM-CASH TO WS-C-E3
                   MOVE AR-FROM-SWEEP TO WS-C-E4
                   MOVE AR-AVAILABLE TO WS-C-E5
                   STRING AR-ACCOUNT-NO ' ' AR-FEE-TYPE ' '
                          AR-PERIOD ' ' AR-HOUSEHOLD-ID ' '
                          WS-C-E2 ' ' WS-C-E1 ' ' WS-C-E3 ' '
                          WS-C-E4 ' ' WS-C-E5 '  ' AR-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-C-CNT = 0
               MOVE '   NONE - NO IRA CUSTODIAL FEE DECISION TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-C-TOTAL TO WS-C-E1
           STRING 'IRA FEE DECISIONS ' WS-C-CNT
                  '  CHARGED ' WS-C-CHRG
                  ' ' WS-C-E1
                  '  WAIVED ' WS-C-WAIV
                  '  NOT ENOUGH ' WS-C-INSF
                  '  ALREADY DECIDED ' WS-C-DUP
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> PAPER STATEMENT FEE OF THE BUSINESS DATE (FEEB4300)
       3999-PAPRFEE.
           MOVE 'PAPER STATEMENT FEE (FEEB4300)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    TYPE PERIOD HOUSEHOLD '
                  '        FEE'
                  '   FROM CASH'
                  '  FROM SWEEP'
                  '   AVAILABLE  RES '
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PRC-FILE INTO FEE-ACCTRES-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PRC-IN(1:2) NOT = 'HD'
                  AND PRC-IN(1:2) NOT = 'TL'
                  AND AR-BUS-DATE = RX-BUS-DATE
                   MOVE PRC-IN TO FEE-ACCTRES-REC
                   ADD 1 TO WS-Q-CNT
                   EVALUATE AR-RESULT
                       WHEN 'CHRG'
                           ADD 1 TO WS-Q-CHRG
                           ADD AR-FEE TO WS-Q-TOTAL
                       WHEN 'EDEL'
                           ADD 1 TO WS-Q-EDEL
                       WHEN 'CLOS'
                           ADD 1 TO WS-Q-CLOS
                       WHEN 'DUP'
                           ADD 1 TO WS-Q-DUP
                       WHEN OTHER
                           ADD 1 TO WS-Q-INSF
                   END-EVALUATE
                   MOVE AR-FEE TO WS-Q-E1
                   MOVE AR-FROM-CASH TO WS-Q-E2
                   MOVE AR-FROM-SWEEP TO WS-Q-E3
                   MOVE AR-AVAILABLE TO WS-C-E5
                   STRING AR-ACCOUNT-NO ' ' AR-FEE-TYPE ' '
                          AR-PERIOD ' ' AR-HOUSEHOLD-ID ' '
                          WS-Q-E1 ' ' WS-Q-E2 ' '
                          WS-Q-E3 ' ' WS-C-E5 '  ' AR-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-Q-CNT = 0
               MOVE '   NONE - NO PAPER STATEMENT FEE DECISION TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-Q-TOTAL TO WS-Q-E1
           STRING 'PAPER FEE DECISIONS ' WS-Q-CNT
                  '  CHARGED ' WS-Q-CHRG
                  ' ' WS-Q-E1
                  '  E-DELIVERY ' WS-Q-EDEL
                  '  NOT ENOUGH ' WS-Q-INSF
                  '  CLOSED ' WS-Q-CLOS
                  '  ALREADY DECIDED ' WS-Q-DUP
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> INACTIVITY FEE CONTROL OF THE BUSINESS DATE (FEEB4200)
       3998-INACT.
           MOVE 'INACTIVITY FEE CONTROL (FEEB4200)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    HOUSEHOLD  TYPE STATUS  '
                  ' OPENED   LAST ACT'
                  '  DAYS'
                  '  ACTIVITY'
                  '  FEE CHARGED  RES '
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ INC-FILE INTO FEE-INACT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND INC-IN(1:2) NOT = 'HD'
                  AND INC-IN(1:2) NOT = 'TL'
                  AND IA-BUS-DATE = RX-BUS-DATE
                   MOVE INC-IN TO FEE-INACT-REC
                   ADD 1 TO WS-N-CNT
                   EVALUATE IA-ACTIVITY
                       WHEN 'INAC' ADD 1 TO WS-N-INAC
                       WHEN 'NEWA' ADD 1 TO WS-N-NEWA
                       WHEN OTHER  ADD 1 TO WS-N-ACTV
                   END-EVALUATE
                   IF IA-RESULT = 'VIOL'
                       ADD 1 TO WS-N-VIOL
                       ADD IA-FEE-CHARGED TO WS-N-VIOLAMT
                   END-IF
                   MOVE IA-INACTIVE-DAYS TO WS-N-E1
                   MOVE IA-FEE-CHARGED TO WS-N-E2
                   STRING IA-ACCOUNT-NO ' ' IA-HOUSEHOLD-ID '  '
                          IA-ACCT-TYPE '  ' IA-ACCT-STATUS ' '
                          IA-OPEN-DATE ' ' IA-LAST-ACTIVITY ' '
                          WS-N-E1 '  ' IA-ACTIVITY '    '
                          WS-N-E2 '  ' IA-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-N-CNT = 0
               MOVE '   NONE - NO ACCOUNT CHECKED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-N-VIOLAMT TO WS-N-E2
           STRING 'ACCOUNTS CHECKED ' WS-N-CNT
                  '  ACTIVE ' WS-N-ACTV
                  '  INACTIVE 3 YEARS ' WS-N-INAC
                  '  NEW ' WS-N-NEWA
                  '  INACTIVITY FEES CHARGED ' WS-N-VIOL
                  ' ' WS-N-E2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       4000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-W-APP TO RP-E-CNT
           MOVE WS-T-DISC TO RP-E-AMT
           STRING 'DISCOUNTS / WAIVERS APPLIED  ' RP-E-CNT
                  '  DISCOUNT ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-W-REJ TO RP-E-CNT
           STRING 'DISCOUNTS / WAIVERS REJECTED ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-W-PEND TO RP-E-CNT
           STRING 'REQUESTS PENDING             ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-B-CNT TO RP-E-CNT
           STRING 'ACCOUNTS BILLED TODAY        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-B-MIN TO RP-E-CNT
           MOVE WS-T-MIN TO RP-E-AMT
           STRING '  MINIMUM FEE APPLIED        ' RP-E-CNT
                  '  ADJUST   ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-B-CAP TO RP-E-CNT
           MOVE WS-T-CAP TO RP-E-AMT
           STRING '  CAP APPLIED                ' RP-E-CNT
                  '  ADJUST   ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-B-NEW TO RP-E-CNT
           STRING '  NEW ACCOUNTS PRORATED      ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-V-ERR TO RP-E-CNT
           STRING 'SCHEDULES WITH ERRORS        ' RP-E-CNT
                  '  REQUIRED MISSING ' WS-V-MISS
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-A-T-AUM TO RP-E-AMT
           STRING 'BILLING AUM CAPTURED         ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-P-TOTAL TO RP-E-AMT
           STRING 'TERMINATION REFUNDS          ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-F-TOTAL TO RP-E-AMT
           STRING 'SIGNIFICANT FLOW ADJUSTMENTS ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-M-DIFF TO RP-E-CNT
           STRING 'MIN / CAP CHECK DIFFERENCES  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-I-TOTAL TO RP-E-AMT
           STRING 'INVOICES ISSUED TODAY        ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-L-PAIDAMT TO RP-E-AMT
           STRING 'FEES COLLECTED TODAY         ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-Y-PPAYAMT TO RP-E-AMT
           STRING 'FEES PAID BY PAYING ACCOUNT  ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-R-TOTAL TO RP-E-AMT
           STRING 'FEES REFUNDED TODAY          ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-C-TOTAL TO RP-E-AMT
           STRING 'IRA CUSTODIAL FEES CHARGED   ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-Q-TOTAL TO RP-E-AMT
           STRING 'PAPER STATEMENT FEES CHARGED ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-N-VIOL TO RP-E-CNT
           STRING 'INACTIVITY FEES CHARGED      ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-G-TOTAL TO RP-E-AMT
           STRING 'FEE-BASED PRODUCTION CREDIT  ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-X-TOTAL TO RP-E-AMT
           STRING 'BILLING EXTRACT TO RPT       ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-D-DEFR TO RP-E-AMT
           STRING 'DEFERRED ADVISORY FEE REVENUE' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'FEE REJECTS / EXCEPTIONS     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-W-APP + WS-W-REJ + WS-B-CNT
                                + RJ-TODAY-CNT
           MOVE WS-T-DISC TO WS-CTL-AMOUNT.
      *> FEE-BASED PRODUCTION CREDIT OF THE BUSINESS DATE (FEEB7100)
       3996-FEEPROD.
           MOVE 'FEE-BASED PRODUCTION TO ADV (FEEB7100)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ADVISOR  ACCOUNT    REP      INVOICE         '
                  ' PERIOD T SRC  L R'
                  '  SPLIT PCT'
                  '    COLLECTED'
                  '       CREDIT  RES '
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ PRD-FILE INTO FEE-PROD-EXTRACT
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PRD-IN(1:2) NOT = 'HD'
                  AND PRD-IN(1:2) NOT = 'TL'
                  AND FP-BUS-DATE = RX-BUS-DATE
                   MOVE PRD-IN TO FEE-PROD-EXTRACT
                   ADD 1 TO WS-G-CNT
                   ADD FP-CREDIT TO WS-G-TOTAL
                   IF FP-RESULT = 'DFLT'
                       ADD 1 TO WS-G-DFLT
                   ELSE
                       ADD 1 TO WS-G-CRED
                   END-IF
                   MOVE FP-SPLIT-PCT TO WS-G-E3
                   MOVE FP-COLLECTED TO WS-G-E1
                   MOVE FP-CREDIT TO WS-G-E2
                   STRING FP-ADVISOR-ID ' ' FP-ACCOUNT-NO ' '
                          FP-REP-CODE ' ' FP-INVOICE-ID ' '
                          FP-PERIOD ' ' FP-BILL-TYPE ' '
                          FP-SOURCE ' ' FP-LEG-NO ' '
                          FP-ROLE ' ' WS-G-E3 ' '
                          WS-G-E1 ' ' WS-G-E2 '  ' FP-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-G-CNT = 0
               MOVE '   NONE - NO ADVISORY FEE COLLECTED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-G-TOTAL TO WS-G-E2
           STRING 'PRODUCTION LEGS ' WS-G-CNT
                  '  BY SPLIT AGREEMENT ' WS-G-CRED
                  '  PRIMARY ADVISOR DEFAULT ' WS-G-DFLT
                  '  CREDIT ' WS-G-E2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> BILLING EXTRACT TO RPT OF THE BUSINESS DATE (FEEB7200)
       3994-BILLEXTR.
           MOVE 'BILLING EXTRACT TO RPT (FEEB7200)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    CLIENT     PERIOD T KIND'
                  ' ST SCHEDULE'
                  '     BILLABLE AUM'
                  '    GROSS FEE'
                  '      MIN ADJ'
                  '      CAP ADJ'
                  '     NET / AMT RES '
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ BLX-FILE INTO FEE-BILLING-EXTRACT
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND BLX-IN(1:2) NOT = 'HD'
                  AND BLX-IN(1:2) NOT = 'TL'
                  AND BX-BUS-DATE = RX-BUS-DATE
                   MOVE BLX-IN TO FEE-BILLING-EXTRACT
                   ADD 1 TO WS-X-CNT
                   ADD BX-AMOUNT TO WS-X-TOTAL
                   IF BX-KIND = 'BILL'
                       ADD 1 TO WS-X-BILL
                   END-IF
                   IF BX-KIND = 'RFND'
                       ADD 1 TO WS-X-RFND
                   END-IF
                   IF BX-RESULT = 'NODT'
                       ADD 1 TO WS-X-NODT
                   END-IF
                   MOVE BX-BILLABLE-AUM TO WS-X-E5
                   MOVE BX-GROSS-FEE TO WS-X-E1
                   MOVE BX-MIN-ADJ TO WS-X-E2
                   MOVE BX-CAP-ADJ TO WS-X-E3
                   MOVE BX-AMOUNT TO WS-X-E4
                   STRING BX-ACCOUNT-NO ' ' BX-CLIENT-ID ' '
                          BX-PERIOD ' ' BX-BILL-TYPE ' '
                          BX-KIND ' ' BX-STATUS ' '
                          BX-SCHED-ID ' ' WS-X-E5 ' '
                          WS-X-E1 ' ' WS-X-E2 ' '
                          WS-X-E3 ' ' WS-X-E4 ' '
                          BX-RESULT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-X-CNT = 0
               MOVE '   NONE - NO INVOICE ISSUED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-X-TOTAL TO WS-X-E4
           STRING 'BILLING EXTRACT RECORDS ' WS-X-CNT
                  '  BILLS ' WS-X-BILL
                  '  REFUNDS ' WS-X-RFND
                  '  WITHOUT DETAIL ' WS-X-NODT
                  '  NET ' WS-X-E4
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> DEFERRED REVENUE TO GLX OF THE BUSINESS DATE (FEEB7300)
       3993-DEFREV.
           MOVE 'DEFERRED REVENUE TO GLX (FEEB7300)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    PERIOD T KIND ST'
                  '        FEE'
                  ' START    END      DAYS ELAP'
                  '  RECOG TO DT'
                  '  RECOG TODAY'
                  '    RECOG MTD'
                  '     DEFERRED'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ DFR-FILE INTO FEE-DEFREV-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND DFR-IN(1:2) NOT = 'HD'
                  AND DFR-IN(1:2) NOT = 'TL'
                  AND DR-BUS-DATE = RX-BUS-DATE
                   MOVE DFR-IN TO FEE-DEFREV-REC
                   ADD 1 TO WS-D-CNT
                   ADD DR-RECOG-TODAY TO WS-D-TODAY
                   ADD DR-RECOG-MTD TO WS-D-MTD
                   ADD DR-DEFERRED TO WS-D-DEFR
                   IF DR-KIND = 'RFND'
                       ADD 1 TO WS-D-RFND
                   ELSE
                       ADD 1 TO WS-D-BILL
                   END-IF
                   MOVE DR-FEE TO WS-D-E1
                   MOVE DR-RECOG-TO-DATE TO WS-D-E2
                   MOVE DR-RECOG-TODAY TO WS-D-E3
                   MOVE DR-RECOG-MTD TO WS-D-E4
                   MOVE DR-DEFERRED TO WS-D-E5
                   STRING DR-ACCOUNT-NO ' ' DR-PERIOD ' '
                          DR-BILL-TYPE ' ' DR-KIND ' '
                          DR-STATUS ' ' WS-D-E1 ' '
                          DR-PERIOD-START ' ' DR-PERIOD-END '  '
                          DR-PERIOD-DAYS '  ' DR-DAYS-ELAPSED ' '
                          WS-D-E2 ' ' WS-D-E3 ' '
                          WS-D-E4 ' ' WS-D-E5
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-D-CNT = 0
               MOVE '   NONE - NO ADVISORY FEE IN DEFERRAL TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE WS-D-TODAY TO WS-D-E3
           MOVE WS-D-MTD TO WS-D-E4
           MOVE WS-D-DEFR TO WS-D-E5
           STRING 'DEFERRALS ' WS-D-CNT
                  '  BILLS ' WS-D-BILL
                  '  REFUNDS ' WS-D-RFND
                  '  TODAY ' WS-D-E3
                  '  MTD ' WS-D-E4
                  '  DEFERRED ' WS-D-E5
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
