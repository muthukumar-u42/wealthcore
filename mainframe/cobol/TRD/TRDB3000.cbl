      *================================================================*
      * TRDB3000 - MULTI-ASSET TRADE ENRICHMENT + CANCEL/REBILL ENGINE *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JTRDENRC STEP TR010.  TWO FUNCTIONS IN ONE PROGRAM:        *
      *                                                                *
      * ENRICHMENT (MODE ENRICH, BOTH): EVERY TRADE ON TRDMAST THAT    *
      * REACHED BOOKING IS RE-DERIVED FROM ITS SOURCES AND COMPARED    *
      * WITH THE BOOKED VALUES:                                        *
      *   ASSET PROFILE   EQ ET PF MF OP CB TS BY ASSET CLASS          *
      *   AVERAGE PRICE   VWAP OF THE EXECUTIONS, 6 DP (TRD-BR-010)    *
      *   PRINCIPAL       QTY X AVG X MULTIPLIER (TRD-BR-011)          *
      *   ACCRUED INT     BONDS: COUPON SCHEDULE + DAY COUNT           *
      *   COMMISSION      FEEU1300 SCHEDULE, WRAP = 0 (TRD-BR-030..032)*
      *   DISCOUNTS       APPLIED FEE WAIVERS / DISCOUNTS              *
      *   SEC / TAF       SELLS OF COVERED SECURITIES (TRD-BR-033/034) *
      *   HANDLING        NO E-DELIVERY, AUM < WAIVE (TRD-BR-036)      *
      *   MARKUP          PRINCIPAL CAPACITY VS PMP (TRD-BR-035)       *
      *   NET             BUY / SELL FORMULA (TRD-BR-037)              *
      *   SETTLE DATE     T+1 ON THE SECURITY SETTLEMENT CALENDAR      *
      *   YIELD           LOWER OF YTM / YTC FOR DEBT (TRD-BR-050)     *
      *   SPLITS          REP CODE AGREEMENT (TRD-BR-040..043)         *
      *   CHECKS          LIMIT, ACCOUNT, SECURITY, RESTRICTIONS,      *
      *                   POSITION, DUPLICATES, REVERSAL LINKS         *
      * RESULTS GO TO THE ENRICHMENT IMAGE (FULL TRADE RECORD) AND    *
      * THE CONTROL REPORT; DIFFERENCES ARE REJECTS (SEV 4).           *
      *                                                                *
      * CANCEL / REBILL (MODE CXL, BOTH): APPROVED REQUESTS            *
      *   MAKER-CHECKER TRD-OPS / TRD-SUP, DIFFERENT USERS (020)       *
      *   CANCEL  : ORIGINAL -> CX, CANCEL RECORD REVERSAL 'C',        *
      *             MIRROR GL OR ERROR-ACCOUNT POSTING (021, 023)      *
      *   REBILL  : CANCEL + NEW TRADE REVERSAL 'R' WITH THE           *
      *             CORRECTED QTY / PRICE / ACCOUNT, RE-ENRICHED AND   *
      *             RE-SPLIT; BOTH LINKED TO THE ORIGINAL (022)        *
      *   REBILL CORRECTIONS ARE CARRIED IN THE REQUEST FILLER:        *
      *     QTY S9(13)V9(4) COMP-3 (9), PRICE S9(9)V9(6) COMP-3 (8),   *
      *     ACCOUNT X(10), SIDE X(2), FLAGS X(4)                       *
      * PARM: [ENRICH|CXL|BOTH][,ACCT=ACnn][,DATE=YYYYMMDD][,REPORT]   *
      *   REPORT = ENRICHMENT ONLY REPORTS, NEVER WRITES TRDMAST       *
      * RC 0 OK; RC 4 EXCEPTIONS; RC 8 CONTROL FAILURE; RC 12 PARM.    *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDB3000.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRD-FILE     ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TRF-KEY FILE STATUS IS WS-FS-TR.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT CLNT-FILE    ASSIGN TO CLIMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CCF-KEY FILE STATUS IS WS-FS-CC.
           SELECT SEC-FILE     ASSIGN TO REFSECM
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT BOND-FILE    ASSIGN TO REFBOND
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BTF-KEY FILE STATUS IS WS-FS-BT.
           SELECT PRICE-FILE   ASSIGN TO REFPRIC
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT SCHED-FILE   ASSIGN TO FEESCHD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS FSF-KEY FILE STATUS IS WS-FS-FS.
           SELECT WAIV-FILE    ASSIGN TO FEEWAIV
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS FWF-KEY FILE STATUS IS WS-FS-FW.
           SELECT SPLT-FILE    ASSIGN TO ADVSPLT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SAF-KEY FILE STATUS IS WS-FS-SA.
           SELECT ADV-FILE     ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT OPTIONAL CXL-FILE ASSIGN TO CXLREQ
               ORGANIZATION IS SEQUENTIAL FILE STATUS IS WS-FS-CX.
           SELECT ENR-FILE     ASSIGN TO ENRICH
               ORGANIZATION IS SEQUENTIAL.
           SELECT CTRL-FILE    ASSIGN TO ENRCTL
               ORGANIZATION IS SEQUENTIAL.
           SELECT CXO-FILE     ASSIGN TO CXLOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRD-FILE.
       01  TRF-REC.
           05  FILLER                   PIC X(5).
           05  TRF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  CLNT-FILE.
       01  CCF-REC.
           05  CCF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  BOND-FILE.
       01  BTF-REC.
           05  BTF-KEY                  PIC X(12).
           05  FILLER                   PIC X(188).
       FD  PRICE-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(20).
           05  FILLER                   PIC X(180).
       FD  SCHED-FILE.
       01  FSF-REC.
           05  FSF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  WAIV-FILE.
       01  FWF-REC.
           05  FWF-KEY                  PIC X(16).
           05  FILLER                   PIC X(116).
       FD  SPLT-FILE.
       01  SAF-REC.
           05  SAF-KEY                  PIC X(16).
           05  FILLER                   PIC X(184).
       FD  ADV-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  CXL-FILE RECORDING MODE F.
       01  CXL-IN                       PIC X(200).
       FD  ENR-FILE RECORDING MODE F.
       01  ENR-REC                      PIC X(3000).
       FD  CTRL-FILE RECORDING MODE F.
       01  CTRL-REC.
           05  CT-CC                    PIC X(1).
           05  CT-TEXT                  PIC X(132).
       FD  CXO-FILE RECORDING MODE F.
       01  CXO-REC                      PIC X(3000).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY CLICCLNT.
       COPY REFCSECM.
       COPY REFCBOND.
       COPY REFCPRIC.
       COPY FEECSCHD.
       COPY FEECWAIV.
       COPY ADVCSPLT.
       COPY ADVCADVM.
       COPY POSCPOSM.
       COPY TRDCCXLR.
       01  CX-CORR REDEFINES TRD-CANCEL-REQ-REC.
           05  FILLER                   PIC X(143).
           05  CX-NEW-QTY               PIC S9(13)V9(4) COMP-3.
           05  CX-NEW-PRICE             PIC S9(9)V9(6) COMP-3.
           05  CX-NEW-ACCOUNT           PIC X(10).
           05  CX-NEW-SIDE              PIC X(2).
           05  CX-FLAGS                 PIC X(4).
           05  FILLER                   PIC X(24).
       COPY WCSEQLNK.
       COPY GLXCPOST.
       COPY WCCALLNK.
       COPY REFCCPLK.
       COPY REFCDCNT.
       COPY REFCYLD.
       COPY FEECCLNK.
       COPY REFCPLNK.
       01  SEC-FEE-PARMS.
           05  SF-SIDE                  PIC X(2).
           05  SF-COVERED               PIC X(1).
           05  SF-TRADE-DATE            PIC 9(8).
           05  SF-PRINCIPAL             PIC S9(13)V99 COMP-3.
           05  SF-FEE                   PIC S9(7)V99 COMP-3.
           05  SF-RESULT                PIC X(2).
       01  TAF-PARMS.
           05  TF-SIDE                  PIC X(2).
           05  TF-COVERED               PIC X(1).
           05  TF-ASSET-CLASS           PIC X(2).
           05  TF-TRADE-DATE            PIC 9(8).
           05  TF-QTY                   PIC S9(13)V9(4) COMP-3.
           05  TF-FEE                   PIC S9(7)V99 COMP-3.
           05  TF-RESULT                PIC X(2).
       01  WS-FS.
           05  WS-FS-TR                 PIC X(2).
           05  WS-FS-AC                 PIC X(2).
           05  WS-FS-CC                 PIC X(2).
           05  WS-FS-SM                 PIC X(2).
           05  WS-FS-BT                 PIC X(2).
           05  WS-FS-PR                 PIC X(2).
           05  WS-FS-FS                 PIC X(2).
           05  WS-FS-FW                 PIC X(2).
           05  WS-FS-SA                 PIC X(2).
           05  WS-FS-AM                 PIC X(2).
           05  WS-FS-PM                 PIC X(2).
           05  WS-FS-CX                 PIC X(2).
       01  WS-LD-EOF                       PIC X(1) VALUE 'N'.
       01  WS-CXL-EOF                   PIC X(1) VALUE 'N'.
       01  WS-PARM.
           05  WS-PARM-TEXT             PIC X(80).
           05  WS-TOK                   PIC X(20).
           05  WS-TOK-LEN               PIC S9(4) COMP.
           05  WS-P                     PIC S9(4) COMP.
           05  WS-Q                     PIC S9(4) COMP.
           05  WS-PARM-OK               PIC X(1) VALUE 'Y'.
           05  WS-MODE                  PIC X(6) VALUE 'BOTH'.
           05  WS-SEL-ACCT              PIC X(10) VALUE SPACES.
           05  WS-SEL-DATE              PIC 9(8) VALUE 0.
           05  WS-REPORT-ONLY           PIC X(1) VALUE 'N'.
       01  WS-IDX.
           05  WS-I                     PIC S9(5) COMP.
           05  WS-J                     PIC S9(5) COMP.
           05  WS-K                     PIC S9(5) COMP.
           05  WS-IX                    PIC S9(5) COMP.
           05  WS-TI                    PIC S9(5) COMP.
           05  WS-AI                    PIC S9(5) COMP.
           05  WS-SI                    PIC S9(5) COMP.
           05  WS-BI                    PIC S9(5) COMP.
           05  WS-CI                    PIC S9(5) COMP.
           05  WS-PI                    PIC S9(5) COMP.
           05  WS-LI                    PIC S9(5) COMP.
       01  WS-FLAGS.
           05  WS-BOOKED                PIC X(1).
           05  WS-SKIP                  PIC X(1).
           05  WS-DIFF                  PIC X(1).
           05  WS-OK                    PIC X(1).
           05  WS-STREET-DONE           PIC X(1).
           05  WS-FOUND                 PIC X(1).
       01  WS-SAVE.
           05  WS-ORIG-REC              PIC X(3000).
           05  WS-CANC-REC              PIC X(3000).
           05  WS-WORK-REC              PIC X(3000).
           05  WS-CX-ID                 PIC X(20).
           05  WS-RB-ID                 PIC X(20).
           05  WS-REQ-ID                PIC X(16).
       01  WS-CNT.
           05  WS-N-TRD                 PIC S9(7) COMP VALUE 0.
           05  WS-N-ENRICHED            PIC S9(7) COMP VALUE 0.
           05  WS-N-MATCHED             PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF                PIC S9(7) COMP VALUE 0.
           05  WS-N-NOTBOOKED           PIC S9(7) COMP VALUE 0.
           05  WS-N-CANCELLED           PIC S9(7) COMP VALUE 0.
           05  WS-N-REVERSAL            PIC S9(7) COMP VALUE 0.
           05  WS-N-OUTSCOPE            PIC S9(7) COMP VALUE 0.
           05  WS-N-REVIEW              PIC S9(7) COMP VALUE 0.
           05  WS-N-WARN                PIC S9(7) COMP VALUE 0.
           05  WS-N-ODDLOT              PIC S9(7) COMP VALUE 0.
           05  WS-N-REQ                 PIC S9(7) COMP VALUE 0.
           05  WS-N-CXL                 PIC S9(7) COMP VALUE 0.
           05  WS-N-REBILL              PIC S9(7) COMP VALUE 0.
           05  WS-N-REQREJ              PIC S9(7) COMP VALUE 0.
           05  WS-N-ERRACCT             PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF-PX             PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF-PRIN           PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF-AI             PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF-COMM           PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF-FEES           PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF-NET            PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF-STL            PIC S9(7) COMP VALUE 0.
           05  WS-N-DIFF-SPLIT          PIC S9(7) COMP VALUE 0.
           05  WS-CTL-LINES             PIC S9(5) COMP VALUE 0.
           05  WS-CTL-PAGE              PIC S9(5) COMP VALUE 0.
       01  WS-TOT.
           05  WS-T-PRIN                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-NET                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-COMM                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-FEES                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-AI                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-BOOKED-NET          PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-CXL-NET             PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-RB-NET              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CXO-CNT               PIC 9(9) VALUE 0.
           05  WS-CXO-HASH              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-ENR-CNT               PIC 9(9) VALUE 0.
           05  WS-ENR-HASH              PIC S9(15)V99 COMP-3 VALUE 0.
      *----------------------------------------------------------------*
      * IN-MEMORY REFERENCE TABLES                                     *
      *----------------------------------------------------------------*
       01  WS-ACCT-TAB.
           05  WS-ACCT-N                PIC S9(5) COMP VALUE 0.
           05  WS-ACCT-E OCCURS 2000.
               10  WA-ACCT              PIC X(10).
               10  WA-CLIENT            PIC X(10).
               10  WA-HH                PIC X(10).
               10  WA-TYPE              PIC X(2).
               10  WA-STATUS            PIC X(8).
               10  WA-REP               PIC X(8).
               10  WA-ADV               PIC X(8).
               10  WA-BRANCH            PIC X(6).
               10  WA-EDELIV            PIC X(1).
               10  WA-IN-LIEU           PIC X(1).
               10  WA-HH-AUM            PIC S9(13)V99 COMP-3.
               10  WA-SCHED-EQ          PIC X(8).
               10  WA-SCHED-FI          PIC X(8).
               10  WA-NRA               PIC X(1).
               10  WA-TIN-STATUS        PIC X(1).
               10  WA-EMPLOYEE          PIC X(1).
               10  WA-MARGIN-AGR        PIC X(1).
               10  WA-WATCH             PIC X(1).
               10  WA-OPEN-DATE         PIC 9(8).
               10  WA-RST OCCURS 5.
                   15  WA-RST-CODE      PIC X(8).
                   15  WA-RST-EXPIRY    PIC 9(8).
       01  WS-CLNT-TAB.
           05  WS-CLNT-N                PIC S9(5) COMP VALUE 0.
           05  WS-CLNT-E OCCURS 2000.
               10  WC-CLIENT            PIC X(10).
               10  WC-STATUS            PIC X(8).
               10  WC-RISK              PIC X(4).
               10  WC-WATCH             PIC X(2).
               10  WC-W9                PIC X(4).
               10  WC-RESIDENCE         PIC X(2).
               10  WC-PEP               PIC X(1).
       01  WS-SEC-TAB.
           05  WS-SEC-N                 PIC S9(5) COMP VALUE 0.
           05  WS-SEC-E OCCURS 3000.
               10  WS-SEC-ID            PIC X(12).
               10  WS-SEC-CUSIP         PIC X(9).
               10  WS-SEC-SYMBOL        PIC X(10).
               10  WS-SEC-DESC          PIC X(60).
               10  WS-SEC-CLASS         PIC X(2).
               10  WS-SEC-SUBTYPE       PIC X(12).
               10  WS-SEC-STATUS        PIC X(8).
               10  WS-SEC-MULT          PIC S9(5)V9(4) COMP-3.
               10  WS-SEC-LOT           PIC 9(5).
               10  WS-SEC-SEC31         PIC X(1).
               10  WS-SEC-TAF           PIC X(1).
               10  WS-SEC-LAST          PIC S9(9)V9(6) COMP-3.
               10  WS-SEC-PREV          PIC S9(9)V9(6) COMP-3.
               10  WS-SEC-CAL           PIC X(5).
               10  WS-SEC-RESTRICTED    PIC X(1).
               10  WS-SEC-MATURITY      PIC 9(8).
               10  WS-SEC-CURRENCY      PIC X(3).
               10  WS-SEC-MARGINABLE    PIC X(1).
               10  WS-SEC-FRACT         PIC X(1).
               10  WS-SEC-RISK          PIC 9(1).
               10  WS-SEC-CNS           PIC X(1).
       01  WS-BOND-TAB.
           05  WS-BOND-N                PIC S9(5) COMP VALUE 0.
           05  WS-BOND-E OCCURS 1000.
               10  WB-SEC               PIC X(12).
               10  WB-COUPON            PIC S9(3)V9(8) COMP-3.
               10  WB-FREQ              PIC 9(2).
               10  WB-DAYCOUNT          PIC X(4).
               10  WB-EOM               PIC X(1).
               10  WB-DATED             PIC 9(8).
               10  WB-FIRST-CPN         PIC 9(8).
               10  WB-MATURITY          PIC 9(8).
               10  WB-CALL              PIC X(1).
               10  WB-PAR               PIC S9(7)V99 COMP-3.
               10  WB-MIN-PIECE         PIC 9(9).
               10  WB-FLAT              PIC X(1).
               10  WB-RATING            PIC X(4).
               10  WB-CALL-DATE         PIC 9(8).
               10  WB-CALL-PRICE        PIC S9(5)V9(4) COMP-3.
       01  WS-PRICE-TAB.
           05  WS-PRICE-N               PIC S9(5) COMP VALUE 0.
           05  WS-PRICE-E OCCURS 20000.
               10  WP-SEC               PIC X(12).
               10  WP-DATE              PIC 9(8).
               10  WP-PRICE             PIC S9(9)V9(6) COMP-3.
               10  WP-STATUS            PIC X(2).
       01  WS-SCHED-TAB.
           05  WS-SCHED-N               PIC S9(5) COMP VALUE 0.
           05  WS-SCHED-E OCCURS 200.
               10  WF-ID                PIC X(8).
               10  WF-METHOD            PIC X(4).
               10  WF-MIN               PIC S9(7)V99 COMP-3.
               10  WF-MAX               PIC S9(7)V99 COMP-3.
               10  WF-PER-1000          PIC S9(5)V99 COMP-3.
       01  WS-WAIV-TAB.
           05  WS-WAIV-N                PIC S9(5) COMP VALUE 0.
           05  WS-WAIV-E OCCURS 2000.
               10  WW-ORDER             PIC X(16).
               10  WW-TRADE             PIC X(20).
               10  WW-TYPE              PIC X(1).
               10  WW-PCT               PIC 9(3)V99.
               10  WW-STATUS            PIC X(1).
               10  WW-DISCOUNT          PIC S9(9)V99 COMP-3.
               10  WW-SCHED-COMM        PIC S9(9)V99 COMP-3.
       01  WS-SPLT-TAB.
           05  WS-SPLT-N                PIC S9(5) COMP VALUE 0.
           05  WS-SPLT-E OCCURS 1000.
               10  WS-SA-REP            PIC X(8).
               10  WS-SA-FROM           PIC 9(8).
               10  WS-SA-TO             PIC 9(8).
               10  WS-SA-STATUS         PIC X(8).
               10  WS-SA-ID             PIC X(12).
               10  WS-SA-CNT            PIC 9(1).
               10  WS-SA-LEG OCCURS 4.
                   15  WS-SA-ADV        PIC X(8).
                   15  WS-SA-ROLE       PIC X(1).
                   15  WS-SA-PCT        PIC S9(3)V9(4) COMP-3.
       01  WS-ADV-TAB.
           05  WS-ADV-N                 PIC S9(5) COMP VALUE 0.
           05  WS-ADV-E OCCURS 1000.
               10  WD-ADV               PIC X(8).
               10  WD-STATUS            PIC X(8).
               10  WD-BRANCH            PIC X(6).
               10  WD-POOL              PIC X(8).
               10  WD-TERM-DATE         PIC 9(8).
       01  WS-POS-TAB.
           05  WS-POS-N                 PIC S9(5) COMP VALUE 0.
           05  WS-POS-E OCCURS 20000.
               10  WQ-ACCT              PIC X(10).
               10  WQ-SEC               PIC X(12).
               10  WQ-TD-QTY            PIC S9(13)V9(4) COMP-3.
               10  WQ-SD-QTY            PIC S9(13)V9(4) COMP-3.
               10  WQ-SHORT             PIC S9(13)V9(4) COMP-3.
       01  WS-TRD-TAB.
           05  WS-TRD-N                 PIC S9(5) COMP VALUE 0.
           05  WS-TRD-E OCCURS 5000.
               10  WT-ID                PIC X(20).
               10  WT-ORIG              PIC X(20).
               10  WT-REV               PIC X(1).
               10  WT-STATUS            PIC X(2).
               10  WT-ACCT              PIC X(10).
               10  WT-SEC               PIC X(12).
               10  WT-SIDE              PIC X(2).
               10  WT-DATE              PIC 9(8).
               10  WT-NET               PIC S9(13)V99 COMP-3.
               10  WT-ORDER             PIC X(16).
      *----------------------------------------------------------------*
      * ENRICHMENT RESULT FOR THE CURRENT TRADE                        *
      *----------------------------------------------------------------*
       01  WS-ENR.
           05  WS-E-CLASS               PIC X(2).
           05  WS-E-FAMILY              PIC X(4).
           05  WS-E-MULT                PIC S9(5)V9(4) COMP-3.
           05  WS-E-EXEC-QTY            PIC S9(13)V9(4) COMP-3.
           05  WS-E-EXEC-VAL            PIC S9(15)V9(6) COMP-3.
           05  WS-E-AVG                 PIC S9(9)V9(6) COMP-3.
           05  WS-E-QTY                 PIC S9(13)V9(4) COMP-3.
           05  WS-E-PRIN                PIC S9(13)V99 COMP-3.
           05  WS-E-AI                  PIC S9(11)V99 COMP-3.
           05  WS-E-AI-DAYS             PIC S9(7) COMP-3.
           05  WS-E-SETTLE              PIC 9(8).
           05  WS-E-SCHED               PIC X(8).
           05  WS-E-COMM-SCHED          PIC S9(9)V99 COMP-3.
           05  WS-E-COMM                PIC S9(9)V99 COMP-3.
           05  WS-E-WAIVER              PIC X(2).
           05  WS-E-DISCOUNT            PIC S9(9)V99 COMP-3.
           05  WS-E-SEC                 PIC S9(7)V99 COMP-3.
           05  WS-E-TAF                 PIC S9(7)V99 COMP-3.
           05  WS-E-OTHER               PIC S9(7)V99 COMP-3.
           05  WS-E-NET                 PIC S9(13)V99 COMP-3.
           05  WS-E-PMP                 PIC S9(9)V9(6) COMP-3.
           05  WS-E-MARKUP              PIC S9(11)V99 COMP-3.
           05  WS-E-MARKUP-PCT          PIC S9(5)V9(4) COMP-3.
           05  WS-E-YTM                 PIC S9(3)V9(4) COMP-3.
           05  WS-E-YTC                 PIC S9(3)V9(4) COMP-3.
           05  WS-E-YIELD               PIC S9(3)V9(4) COMP-3.
           05  WS-E-YLD-BASIS           PIC X(3).
           05  WS-E-SPLIT-ID            PIC X(12).
           05  WS-E-SPLIT-N             PIC S9(4) COMP.
           05  WS-E-SPLIT OCCURS 4.
               10  WS-E-SP-ADV          PIC X(8).
               10  WS-E-SP-ROLE         PIC X(1).
               10  WS-E-SP-PCT          PIC S9(3)V9(4) COMP-3.
               10  WS-E-SP-CREDIT       PIC S9(9)V99 COMP-3.
               10  WS-E-SP-POOL         PIC X(1).
           05  WS-E-STATUS              PIC X(4).
           05  WS-E-DIFF-CNT            PIC S9(4) COMP.
           05  WS-E-REVIEW              PIC X(1).
           05  WS-E-LIMIT-BREACH        PIC S9(9)V9(6) COMP-3.
           05  WS-E-POS-QTY             PIC S9(13)V9(4) COMP-3.
       01  WS-BOOKED-VALS.
           05  WS-B-AVG                 PIC S9(9)V9(6) COMP-3.
           05  WS-B-PRIN                PIC S9(13)V99 COMP-3.
           05  WS-B-AI                  PIC S9(11)V99 COMP-3.
           05  WS-B-COMM                PIC S9(9)V99 COMP-3.
           05  WS-B-SEC                 PIC S9(7)V99 COMP-3.
           05  WS-B-TAF                 PIC S9(7)V99 COMP-3.
           05  WS-B-OTHER               PIC S9(7)V99 COMP-3.
           05  WS-B-NET                 PIC S9(13)V99 COMP-3.
           05  WS-B-SETTLE              PIC 9(8).
       01  WS-CALC.
           05  WS-WORK-AMT              PIC S9(15)V99 COMP-3.
           05  WS-WORK-QTY              PIC S9(13)V9(4) COMP-3.
           05  WS-WORK-PCT              PIC S9(5)V9(4) COMP-3.
           05  WS-CREDIT-SUM            PIC S9(11)V99 COMP-3.
           05  WS-PCT-SUM               PIC S9(5)V9(4) COMP-3.
           05  WS-PRIM                  PIC S9(4) COMP.
           05  WS-HANDLING              PIC S9(7)V99 COMP-3 VALUE 5.95.
           05  WS-WAIVE-AUM             PIC S9(13)V99 COMP-3
               VALUE 250000.
           05  WS-PMP-DATE              PIC 9(8).
           05  WS-NEW-QTY               PIC S9(13)V9(4) COMP-3.
           05  WS-NEW-PRICE             PIC S9(9)V9(6) COMP-3.
           05  WS-LOTS                  PIC S9(13) COMP-3.
           05  WS-ODD-QTY               PIC S9(13)V9(4) COMP-3.
       01  WS-CLASS-TAB.
           05  WS-CL-N                  PIC S9(4) COMP VALUE 0.
           05  WS-CL-E OCCURS 20.
               10  WS-CL-CLASS          PIC X(2).
               10  WS-CL-TRADES         PIC S9(7) COMP.
               10  WS-CL-BUYS           PIC S9(7) COMP.
               10  WS-CL-SELLS          PIC S9(7) COMP.
               10  WS-CL-DIFF           PIC S9(7) COMP.
               10  WS-CL-PRIN           PIC S9(15)V99 COMP-3.
               10  WS-CL-COMM           PIC S9(15)V99 COMP-3.
               10  WS-CL-FEES           PIC S9(15)V99 COMP-3.
               10  WS-CL-NET-BUY        PIC S9(15)V99 COMP-3.
               10  WS-CL-NET-SELL       PIC S9(15)V99 COMP-3.
           05  WS-CL-FOUND              PIC S9(4) COMP.
       01  WS-EDIT.
           05  WS-E-AMT                 PIC ---,---,---,--9.99.
           05  WS-E-AMT2                PIC ---,---,---,--9.99.
           05  WS-E-QTYX                PIC ---,---,--9.9999.
           05  WS-E-PRICEX              PIC ---,--9.999999.
           05  WS-E-CNT                 PIC Z,ZZZ,ZZ9.
           05  WS-E-CNT6                PIC ZZZZZ9.
           05  WS-E-CNT4                PIC ZZZ9.
           05  WS-E-AMT6                PIC ---,---,--9.99.
           05  WS-E-AMT7                PIC ---,---,--9.99.
           05  WS-E-PCT                 PIC ---9.9999.
           05  WS-E-DATE                PIC X(10).
           05  WS-D8                    PIC 9(8).
       01  WS-CTL-WORK.
           05  WS-LBL                   PIC X(40).
           05  WS-LBL-CNT               PIC S9(7) COMP.
           05  WS-LBL-AMT               PIC S9(15)V99 COMP-3.
       01  WS-DETAIL.
           05  WS-DL-N                  PIC S9(5) COMP VALUE 0.
           05  WS-DL-E OCCURS 5000.
               10  WS-DL-ID             PIC X(20).
               10  WS-DL-ACCT           PIC X(10).
               10  WS-DL-CLASS          PIC X(2).
               10  WS-DL-SIDE           PIC X(2).
               10  WS-DL-QTY            PIC S9(13)V9(4) COMP-3.
               10  WS-DL-AVG            PIC S9(9)V9(6) COMP-3.
               10  WS-DL-BNET           PIC S9(13)V99 COMP-3.
               10  WS-DL-ENET           PIC S9(13)V99 COMP-3.
               10  WS-DL-STATUS         PIC X(4).
               10  WS-DL-REV            PIC X(1).
       01  WS-ACCT-SUM.
           05  WS-AC-N                  PIC S9(5) COMP VALUE 0.
           05  WS-AC-FOUND              PIC S9(5) COMP VALUE 0.
           05  WS-AC-E OCCURS 2000.
               10  WS-AC-ACCT           PIC X(10).
               10  WS-AC-TYPE           PIC X(2).
               10  WS-AC-HH             PIC X(10).
               10  WS-AC-REP            PIC X(8).
               10  WS-AC-TRADES         PIC S9(7) COMP.
               10  WS-AC-BUYS           PIC S9(7) COMP.
               10  WS-AC-SELLS          PIC S9(7) COMP.
               10  WS-AC-DIFF           PIC S9(7) COMP.
               10  WS-AC-CXL            PIC S9(7) COMP.
               10  WS-AC-PRIN           PIC S9(15)V99 COMP-3.
               10  WS-AC-COMM           PIC S9(15)V99 COMP-3.
               10  WS-AC-FEES           PIC S9(15)V99 COMP-3.
               10  WS-AC-CASH           PIC S9(15)V99 COMP-3.
       01  WS-ADV-SUM.
           05  WS-AD-N                  PIC S9(5) COMP VALUE 0.
           05  WS-AD-FOUND              PIC S9(5) COMP VALUE 0.
           05  WS-AD-E OCCURS 1000.
               10  WS-AD-ADV            PIC X(8).
               10  WS-AD-LEGS           PIC S9(7) COMP.
               10  WS-AD-PRIMARY        PIC S9(7) COMP.
               10  WS-AD-POOL           PIC S9(7) COMP.
               10  WS-AD-CREDIT         PIC S9(15)V99 COMP-3.
               10  WS-AD-COMM           PIC S9(15)V99 COMP-3.
               10  WS-AD-CLAW           PIC S9(15)V99 COMP-3.
           05  WS-AD-TOTAL              PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-STATUS-SUM.
           05  WS-ST-N                  PIC S9(4) COMP VALUE 0.
           05  WS-ST-FOUND              PIC S9(4) COMP VALUE 0.
           05  WS-ST-E OCCURS 30.
               10  WS-ST-CODE           PIC X(2).
               10  WS-ST-CNT            PIC S9(7) COMP.
               10  WS-ST-NET            PIC S9(15)V99 COMP-3.
       01  WS-SETTLE-SUM.
           05  WS-E-METHOD              PIC X(4).
           05  WS-N-METHOD              PIC S9(7) COMP VALUE 0.
           05  WS-N-SETTLED             PIC S9(7) COMP VALUE 0.
           05  WS-N-FAILED              PIC S9(7) COMP VALUE 0.
           05  WS-N-BUYIN               PIC S9(7) COMP VALUE 0.
           05  WS-N-PENDING             PIC S9(7) COMP VALUE 0.
       01  WS-SUM-TOT.
           05  WS-AC-CASH-TOT           PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-PROFILE-CNT.
           05  WS-N-PEP                 PIC S9(7) COMP VALUE 0.
           05  WS-N-HIGHRISK            PIC S9(7) COMP VALUE 0.
           05  WS-N-AGENT               PIC S9(7) COMP VALUE 0.
           05  WS-N-PRINCIPAL           PIC S9(7) COMP VALUE 0.
           05  WS-N-RISKLESS            PIC S9(7) COMP VALUE 0.
           05  WS-N-SOLUNK              PIC S9(7) COMP VALUE 0.
           05  WS-N-UNSOL               PIC S9(7) COMP VALUE 0.
           05  WS-N-PARTIAL             PIC S9(7) COMP VALUE 0.
           05  WS-N-ASOF                PIC S9(7) COMP VALUE 0.
           05  WS-N-LATE                PIC S9(7) COMP VALUE 0.
           05  WS-N-MULTIDAY            PIC S9(7) COMP VALUE 0.
       01  WS-EXEC-WORK.
           05  WS-EX-MIN                PIC S9(9)V9(6) COMP-3.
           05  WS-EX-MAX                PIC S9(9)V9(6) COMP-3.
           05  WS-EX-N                  PIC S9(4) COMP.
           05  WS-EX-RANGE              PIC S9(5)V9(4) COMP-3.
           05  WS-N-MULTIEXEC           PIC S9(7) COMP VALUE 0.
           05  WS-N-SPLITDIFF           PIC S9(7) COMP VALUE 0.
           05  WS-N-XPERIOD             PIC S9(7) COMP VALUE 0.
       01  WS-REQ-LOG.
           05  WS-RQ-N                  PIC S9(5) COMP VALUE 0.
           05  WS-RQ-RESULT             PIC X(4) VALUE SPACES.
           05  WS-RQ-E OCCURS 2000.
               10  WS-RQ-ID             PIC X(16).
               10  WS-RQ-TRADE          PIC X(20).
               10  WS-RQ-TYPE           PIC X(1).
               10  WS-RQ-MAKER          PIC X(8).
               10  WS-RQ-CHECKER        PIC X(8).
               10  WS-RQ-REASON         PIC X(4).
               10  WS-RQ-STATUS         PIC X(4).
               10  WS-RQ-CXID           PIC X(20).
               10  WS-RQ-RBID           PIC X(20).
               10  WS-RQ-QTY            PIC S9(13)V9(4) COMP-3.
               10  WS-RQ-PRICE          PIC S9(9)V9(6) COMP-3.
               10  WS-RQ-ACCT           PIC X(10).
       01  WS-RB-DELTA.
           05  WS-RD-N                  PIC S9(5) COMP VALUE 0.
           05  WS-RD-SAVE               PIC X(3000).
           05  WS-RD-TOTAL              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-RD-E OCCURS 2000.
               10  WS-RD-ORIG           PIC X(20).
               10  WS-RD-NEW            PIC X(20).
               10  WS-RD-OACCT          PIC X(10).
               10  WS-RD-NACCT          PIC X(10).
               10  WS-RD-OQTY           PIC S9(13)V9(4) COMP-3.
               10  WS-RD-NQTY           PIC S9(13)V9(4) COMP-3.
               10  WS-RD-OPX            PIC S9(9)V9(6) COMP-3.
               10  WS-RD-NPX            PIC S9(9)V9(6) COMP-3.
               10  WS-RD-ONET           PIC S9(13)V99 COMP-3.
               10  WS-RD-NNET           PIC S9(13)V99 COMP-3.
               10  WS-RD-OCOMM          PIC S9(9)V99 COMP-3.
               10  WS-RD-NCOMM          PIC S9(9)V99 COMP-3.
               10  WS-RD-DNET           PIC S9(13)V99 COMP-3.
       01  WS-CANC-SAVE.
           05  WS-CANC-ID               PIC X(20) VALUE SPACES.
       01  WS-CHARGE-DETAIL.
           05  WS-CG-N                  PIC S9(5) COMP VALUE 0.
           05  WS-CG-T-SCHED            PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CG-T-DISC             PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CG-T-COMM             PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CG-T-SEC              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CG-T-TAF              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CG-T-OTHER            PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CG-T-MARKUP           PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CG-N-WAIVED           PIC S9(7) COMP VALUE 0.
           05  WS-CG-N-REVIEW           PIC S9(7) COMP VALUE 0.
           05  WS-CG-E OCCURS 5000.
               10  WS-CG-ID             PIC X(20).
               10  WS-CG-SEC            PIC X(12).
               10  WS-CG-CLASS          PIC X(2).
               10  WS-CG-SIDE           PIC X(2).
               10  WS-CG-CAP            PIC X(1).
               10  WS-CG-SOL            PIC X(1).
               10  WS-CG-EXECS          PIC S9(4) COMP.
               10  WS-CG-SCHED          PIC X(8).
               10  WS-CG-COMM-SCHED     PIC S9(9)V99 COMP-3.
               10  WS-CG-WAIVER         PIC X(2).
               10  WS-CG-DISCOUNT       PIC S9(9)V99 COMP-3.
               10  WS-CG-COMM           PIC S9(9)V99 COMP-3.
               10  WS-CG-SEC-FEE        PIC S9(7)V99 COMP-3.
               10  WS-CG-TAF            PIC S9(7)V99 COMP-3.
               10  WS-CG-OTHER          PIC S9(7)V99 COMP-3.
               10  WS-CG-PMP            PIC S9(9)V9(6) COMP-3.
               10  WS-CG-AVG            PIC S9(9)V9(6) COMP-3.
               10  WS-CG-MARKUP         PIC S9(11)V99 COMP-3.
               10  WS-CG-MARKUP-PCT     PIC S9(5)V9(4) COMP-3.
               10  WS-CG-REVIEW         PIC X(1).
               10  WS-CG-AI             PIC S9(11)V99 COMP-3.
               10  WS-CG-AI-DAYS        PIC S9(7) COMP-3.
               10  WS-CG-YTM            PIC S9(3)V9(4) COMP-3.
               10  WS-CG-YTC            PIC S9(3)V9(4) COMP-3.
               10  WS-CG-YIELD          PIC S9(3)V9(4) COMP-3.
               10  WS-CG-YLD-BASIS      PIC X(3).
               10  WS-CG-PRIN           PIC S9(13)V99 COMP-3.
       01  WS-EXEC-PROFILE.
           05  WS-XP-N                  PIC S9(5) COMP VALUE 0.
           05  WS-XP-SEEN               PIC X(1) VALUE 'N'.
           05  WS-XP-E OCCURS 5000.
               10  WS-XP-ID             PIC X(20).
               10  WS-XP-SYM            PIC X(10).
               10  WS-XP-CNT            PIC S9(4) COMP.
               10  WS-XP-QTY            PIC S9(13)V9(4) COMP-3.
               10  WS-XP-LOW            PIC S9(9)V9(6) COMP-3.
               10  WS-XP-HIGH           PIC S9(9)V9(6) COMP-3.
               10  WS-XP-FIRST          PIC 9(9).
               10  WS-XP-LAST           PIC 9(9).
               10  WS-XP-LATE           PIC S9(4) COMP.
               10  WS-XP-SPREAD         PIC S9(5)V9(4) COMP-3.
               10  WS-XP-VEN-N          PIC S9(4) COMP.
               10  WS-XP-VEN            PIC X(4) OCCURS 5.
       01  WS-TIME-EDIT.
           05  WS-T-HMS                 PIC 9(9).
           05  WS-T-TEXT                PIC X(8).
       01  WS-BOND-WORK.
           05  WS-BD-N                  PIC S9(5) COMP VALUE 0.
           05  WS-XP-VEN-TEXT           PIC X(30) VALUE SPACES.
       01  WS-EDIT-8.
           05  WS-E-AMT8                PIC --,---,--9.99.
       01  WS-EDIT-9.
           05  WS-E-AMT9                PIC ---,---,--9.99.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'TRDB3000' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 0100-PARSE-PARM
           IF WS-PARM-OK NOT = 'Y'
               DISPLAY 'TRDB3000 INVALID PARM ' WS-PARM-TEXT
               MOVE 12 TO RETURN-CODE
               GOBACK
           END-IF
           DISPLAY 'TRDB3000 MODE ' WS-MODE ' ACCOUNT ' WS-SEL-ACCT
                   ' DATE ' WS-SEL-DATE ' REPORT ONLY ' WS-REPORT-ONLY
           PERFORM 0300-OPEN-FILES
           PERFORM 0400-LOAD-PARAMS
           PERFORM 1000-LOAD-ALL
           IF WS-MODE = 'ENRICH' OR WS-MODE = 'BOTH'
               PERFORM 2000-ENRICH-ALL
           END-IF
           IF WS-MODE = 'CXL' OR WS-MODE = 'BOTH'
               PERFORM 6000-CANCEL-REBILL
           END-IF
           PERFORM 8000-CONTROL-REPORT
           PERFORM 0900-CLOSE-FILES
           MOVE WS-N-ENRICHED TO WS-CTL-COUNT
           MOVE WS-T-NET TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
      * PARM TOKENS SEPARATED BY COMMA, SLASH, SEMICOLON OR SPACE      *
      *----------------------------------------------------------------*
       0100-PARSE-PARM.
           MOVE RX-PARM TO WS-PARM-TEXT
           IF WS-PARM-TEXT(1:1) = '&'
               MOVE SPACES TO WS-PARM-TEXT
           END-IF
           MOVE 1 TO WS-P
           PERFORM UNTIL WS-P > 80
               IF WS-PARM-TEXT(WS-P:1) = ',' OR
                  WS-PARM-TEXT(WS-P:1) = '/' OR
                  WS-PARM-TEXT(WS-P:1) = ';' OR
                  WS-PARM-TEXT(WS-P:1) = ' '
                   ADD 1 TO WS-P
               ELSE
                   MOVE SPACES TO WS-TOK
                   MOVE 0 TO WS-TOK-LEN
                   PERFORM UNTIL WS-P > 80
                       OR WS-PARM-TEXT(WS-P:1) = ','
                       OR WS-PARM-TEXT(WS-P:1) = '/'
                       OR WS-PARM-TEXT(WS-P:1) = ';'
                       OR WS-PARM-TEXT(WS-P:1) = ' '
                       IF WS-TOK-LEN < 20
                           ADD 1 TO WS-TOK-LEN
                           MOVE WS-PARM-TEXT(WS-P:1)
                             TO WS-TOK(WS-TOK-LEN:1)
                       END-IF
                       ADD 1 TO WS-P
                   END-PERFORM
                   IF WS-TOK-LEN > 0
                       PERFORM 0110-TOKEN
                   END-IF
               END-IF
           END-PERFORM.
       0110-TOKEN.
           EVALUATE TRUE
               WHEN WS-TOK = 'ENRICH'
                   MOVE 'ENRICH' TO WS-MODE
               WHEN WS-TOK = 'CXL'
                   MOVE 'CXL' TO WS-MODE
               WHEN WS-TOK = 'BOTH'
                   MOVE 'BOTH' TO WS-MODE
               WHEN WS-TOK = 'REPORT'
                   MOVE 'Y' TO WS-REPORT-ONLY
               WHEN WS-TOK(1:5) = 'ACCT='
                   MOVE WS-TOK(6:10) TO WS-SEL-ACCT
               WHEN WS-TOK(1:5) = 'DATE='
                   IF WS-TOK(6:8) IS NUMERIC
                       MOVE WS-TOK(6:8) TO WS-SEL-DATE
                   ELSE
                       MOVE 'N' TO WS-PARM-OK
                   END-IF
               WHEN OTHER
                   MOVE 'N' TO WS-PARM-OK
           END-EVALUATE.
      *----------------------------------------------------------------*
       0300-OPEN-FILES.
           OPEN I-O TRD-FILE
           OPEN INPUT ACCT-FILE CLNT-FILE SEC-FILE BOND-FILE
                      PRICE-FILE SCHED-FILE WAIV-FILE SPLT-FILE
                      ADV-FILE POS-FILE
           OPEN INPUT CXL-FILE
           OPEN OUTPUT ENR-FILE CTRL-FILE CXO-FILE GLPOST-FILE
                       REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TR NOT = '00' AND WS-FS-TR NOT = '97'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           IF WS-FS-CX NOT = '00' AND WS-FS-CX NOT = '05'
              AND WS-FS-CX NOT = '35'
               DISPLAY 'TRDB3000 CXLREQ FILE STATUS ' WS-FS-CX
           END-IF.
       0900-CLOSE-FILES.
           CLOSE TRD-FILE ACCT-FILE CLNT-FILE SEC-FILE BOND-FILE
                 PRICE-FILE SCHED-FILE WAIV-FILE SPLT-FILE ADV-FILE
                 POS-FILE ENR-FILE CTRL-FILE CXO-FILE GLPOST-FILE
                 REJECT-FILE AUDHIST-FILE
           IF WS-FS-CX = '00' OR WS-FS-CX = '10'
               CLOSE CXL-FILE
           END-IF.
      *> RULE TRD-BR-036 HANDLING FEE AND HOUSEHOLD WAIVER THRESHOLD
       0400-LOAD-PARAMS.
           INITIALIZE REF-PARM-PARMS
           MOVE 'HANDLING_FEE' TO PP-PARAM-ID
           MOVE RX-BUS-DATE TO PP-AS-OF-DATE
           CALL 'REFU0400' USING REF-PARM-PARMS
           IF PP-OK
               MOVE PP-VALUE TO WS-HANDLING
           END-IF
           MOVE 'HANDLING_WAIVE' TO PP-PARAM-ID
           CALL 'REFU0400' USING REF-PARM-PARMS
           IF PP-OK
               MOVE PP-VALUE TO WS-WAIVE-AUM
           END-IF
           DISPLAY 'TRDB3000 PARAMS HANDLING ' WS-HANDLING
                   ' WAIVE AUM ' WS-WAIVE-AUM.
      *----------------------------------------------------------------*
      * LOAD REFERENCE DATA INTO MEMORY                                *
      *----------------------------------------------------------------*
       1000-LOAD-ALL.
           PERFORM 1010-LOAD-ACCOUNTS
           PERFORM 1020-LOAD-CLIENTS
           PERFORM 1030-LOAD-SECURITIES
           PERFORM 1040-LOAD-BONDS
           PERFORM 1050-LOAD-PRICES
           PERFORM 1060-LOAD-SCHEDULES
           PERFORM 1070-LOAD-WAIVERS
           PERFORM 1080-LOAD-SPLITS
           PERFORM 1090-LOAD-ADVISORS
           PERFORM 1100-LOAD-POSITIONS
           PERFORM 1110-LOAD-TRADES
           DISPLAY 'TRDB3000 LOADED ACCTS ' WS-ACCT-N ' CLIENTS '
                   WS-CLNT-N ' SECS ' WS-SEC-N ' BONDS ' WS-BOND-N
                   ' PRICES ' WS-PRICE-N
           DISPLAY 'TRDB3000 LOADED SCHEDS ' WS-SCHED-N ' WAIVERS '
                   WS-WAIV-N ' SPLITS ' WS-SPLT-N ' ADVISORS '
                   WS-ADV-N ' POSITIONS ' WS-POS-N ' TRADES ' WS-TRD-N.
       1900-TABLE-FULL.
           MOVE 'U0201' TO RX-ABEND-CODE
           MOVE 'IN-MEMORY TABLE CAPACITY EXCEEDED' TO RX-ABEND-REASON
           PERFORM 9900-ABEND.
       1010-LOAD-ACCOUNTS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ ACCT-FILE INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-ACCT-N >= 2000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-ACCT-N WS-READ-CNT
                       MOVE WS-ACCT-N TO WS-I
                       INITIALIZE WS-ACCT-E(WS-I)
                       MOVE AC-ACCOUNT-NO   TO WA-ACCT(WS-I)
                       MOVE AC-CLIENT-ID    TO WA-CLIENT(WS-I)
                       MOVE AC-HOUSEHOLD-ID TO WA-HH(WS-I)
                       MOVE AC-ACCT-TYPE    TO WA-TYPE(WS-I)
                       MOVE AC-STATUS       TO WA-STATUS(WS-I)
                       MOVE AC-REP-CODE     TO WA-REP(WS-I)
                       MOVE AC-PRIMARY-ADV  TO WA-ADV(WS-I)
                       MOVE AC-BRANCH       TO WA-BRANCH(WS-I)
                       MOVE AC-EDELIVERY    TO WA-EDELIV(WS-I)
                       MOVE AC-STMT-IN-LIEU TO WA-IN-LIEU(WS-I)
                       MOVE AC-HH-AUM       TO WA-HH-AUM(WS-I)
                       MOVE AC-COMM-SCHED-EQ TO WA-SCHED-EQ(WS-I)
                       MOVE AC-COMM-SCHED-FI TO WA-SCHED-FI(WS-I)
                       MOVE AC-NRA-FLAG     TO WA-NRA(WS-I)
                       MOVE AC-TIN-STATUS   TO WA-TIN-STATUS(WS-I)
                       MOVE AC-EMPLOYEE-FLAG TO WA-EMPLOYEE(WS-I)
                       MOVE AC-MARGIN-AGREEMENT TO WA-MARGIN-AGR(WS-I)
                       MOVE AC-WATCH-HIT    TO WA-WATCH(WS-I)
                       MOVE AC-OPEN-DATE    TO WA-OPEN-DATE(WS-I)
                       PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > 5
                           MOVE AC-RST-CODE(WS-J)
                             TO WA-RST-CODE(WS-I, WS-J)
                           MOVE AC-RST-EXPIRY(WS-J)
                             TO WA-RST-EXPIRY(WS-I, WS-J)
                       END-PERFORM
               END-READ
           END-PERFORM.
       1020-LOAD-CLIENTS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ CLNT-FILE INTO CLI-CLIENT-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-CLNT-N >= 2000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-CLNT-N WS-READ-CNT
                       MOVE WS-CLNT-N TO WS-I
                       INITIALIZE WS-CLNT-E(WS-I)
                       MOVE CC-CLIENT-ID    TO WC-CLIENT(WS-I)
                       MOVE CC-STATUS       TO WC-STATUS(WS-I)
                       MOVE CC-RISK-RATING  TO WC-RISK(WS-I)
                       MOVE CC-WATCH-STATUS TO WC-WATCH(WS-I)
                       MOVE CC-W9-STATUS    TO WC-W9(WS-I)
                       MOVE CC-RESIDENCE    TO WC-RESIDENCE(WS-I)
                       MOVE CC-PEP-FLAG     TO WC-PEP(WS-I)
               END-READ
           END-PERFORM.
       1030-LOAD-SECURITIES.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ SEC-FILE INTO REF-SECMAST-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-SEC-N >= 3000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-SEC-N WS-READ-CNT
                       MOVE WS-SEC-N TO WS-I
                       INITIALIZE WS-SEC-E(WS-I)
                       MOVE SM-SECURITY-ID   TO WS-SEC-ID(WS-I)
                       MOVE SM-CUSIP         TO WS-SEC-CUSIP(WS-I)
                       MOVE SM-SYMBOL        TO WS-SEC-SYMBOL(WS-I)
                       MOVE SM-DESCRIPTION   TO WS-SEC-DESC(WS-I)
                       MOVE SM-ASSET-CLASS   TO WS-SEC-CLASS(WS-I)
                       MOVE SM-SUB-TYPE      TO WS-SEC-SUBTYPE(WS-I)
                       MOVE SM-STATUS        TO WS-SEC-STATUS(WS-I)
                       MOVE SM-PRICE-MULT    TO WS-SEC-MULT(WS-I)
                       MOVE SM-LOT-SIZE      TO WS-SEC-LOT(WS-I)
                       MOVE SM-SEC31-COVERED TO WS-SEC-SEC31(WS-I)
                       MOVE SM-TAF-COVERED   TO WS-SEC-TAF(WS-I)
                       MOVE SM-LAST-PRICE    TO WS-SEC-LAST(WS-I)
                       MOVE SM-PREV-PRICE    TO WS-SEC-PREV(WS-I)
                       MOVE SM-SETTLE-CAL    TO WS-SEC-CAL(WS-I)
                       MOVE SM-RESTRICTED    TO WS-SEC-RESTRICTED(WS-I)
                       MOVE SM-MATURITY-DATE TO WS-SEC-MATURITY(WS-I)
                       MOVE SM-CURRENCY      TO WS-SEC-CURRENCY(WS-I)
                       MOVE SM-MARGINABLE    TO WS-SEC-MARGINABLE(WS-I)
                       MOVE SM-FRACTIONAL-OK TO WS-SEC-FRACT(WS-I)
                       MOVE SM-RISK-CLASS    TO WS-SEC-RISK(WS-I)
                       MOVE SM-CNS-ELIGIBLE  TO WS-SEC-CNS(WS-I)
               END-READ
           END-PERFORM.
       1040-LOAD-BONDS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ BOND-FILE INTO REF-BONDTERM-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-BOND-N >= 1000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-BOND-N WS-READ-CNT
                       MOVE WS-BOND-N TO WS-I
                       INITIALIZE WS-BOND-E(WS-I)
                       MOVE BT-SECURITY-ID     TO WB-SEC(WS-I)
                       MOVE BT-COUPON-RATE     TO WB-COUPON(WS-I)
                       MOVE BT-COUPON-FREQ     TO WB-FREQ(WS-I)
                       MOVE BT-DAY-COUNT       TO WB-DAYCOUNT(WS-I)
                       MOVE BT-EOM-FLAG        TO WB-EOM(WS-I)
                       MOVE BT-DATED-DATE      TO WB-DATED(WS-I)
                       MOVE BT-FIRST-CPN-DATE  TO WB-FIRST-CPN(WS-I)
                       MOVE BT-MATURITY-DATE   TO WB-MATURITY(WS-I)
                       MOVE BT-CALL-FLAG       TO WB-CALL(WS-I)
                       MOVE BT-PAR             TO WB-PAR(WS-I)
                       MOVE BT-MIN-PIECE       TO WB-MIN-PIECE(WS-I)
                       MOVE BT-FLAT-FLAG       TO WB-FLAT(WS-I)
                       MOVE BT-RATING-BUCKET   TO WB-RATING(WS-I)
                       MOVE BT-FIRST-CALL-DATE TO WB-CALL-DATE(WS-I)
                       MOVE BT-FIRST-CALL-PRICE TO WB-CALL-PRICE(WS-I)
               END-READ
           END-PERFORM.
       1050-LOAD-PRICES.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ PRICE-FILE INTO REF-PRICE-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-PRICE-N >= 20000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-PRICE-N WS-READ-CNT
                       MOVE WS-PRICE-N TO WS-I
                       INITIALIZE WS-PRICE-E(WS-I)
                       MOVE PR-SECURITY-ID TO WP-SEC(WS-I)
                       MOVE PR-PRICE-DATE  TO WP-DATE(WS-I)
                       MOVE PR-PRICE       TO WP-PRICE(WS-I)
                       MOVE PR-STATUS      TO WP-STATUS(WS-I)
               END-READ
           END-PERFORM.
       1060-LOAD-SCHEDULES.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ SCHED-FILE INTO FEE-SCHEDULE-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-SCHED-N >= 200
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-SCHED-N WS-READ-CNT
                       MOVE WS-SCHED-N TO WS-I
                       INITIALIZE WS-SCHED-E(WS-I)
                       MOVE FS-SCHED-ID TO WF-ID(WS-I)
                       MOVE FS-METHOD   TO WF-METHOD(WS-I)
                       MOVE FS-MIN      TO WF-MIN(WS-I)
                       MOVE FS-MAX      TO WF-MAX(WS-I)
                       MOVE FS-PER-1000 TO WF-PER-1000(WS-I)
               END-READ
           END-PERFORM.
       1070-LOAD-WAIVERS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ WAIV-FILE INTO FEE-WAIVER-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-WAIV-N >= 2000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-WAIV-N WS-READ-CNT
                       MOVE WS-WAIV-N TO WS-I
                       INITIALIZE WS-WAIV-E(WS-I)
                       MOVE FW-ORDER-ID     TO WW-ORDER(WS-I)
                       MOVE FW-TRADE-ID     TO WW-TRADE(WS-I)
                       MOVE FW-TYPE         TO WW-TYPE(WS-I)
                       MOVE FW-DISC-PCT     TO WW-PCT(WS-I)
                       MOVE FW-STATUS       TO WW-STATUS(WS-I)
                       MOVE FW-DISCOUNT-AMT TO WW-DISCOUNT(WS-I)
                       MOVE FW-SCHED-COMM   TO WW-SCHED-COMM(WS-I)
               END-READ
           END-PERFORM.
       1080-LOAD-SPLITS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ SPLT-FILE INTO ADV-SPLIT-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-SPLT-N >= 1000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-SPLT-N WS-READ-CNT
                       MOVE WS-SPLT-N TO WS-I
                       INITIALIZE WS-SPLT-E(WS-I)
                       MOVE SA-REP-CODE     TO WS-SA-REP(WS-I)
                       MOVE SA-EFF-FROM     TO WS-SA-FROM(WS-I)
                       MOVE SA-EFF-TO       TO WS-SA-TO(WS-I)
                       MOVE SA-STATUS       TO WS-SA-STATUS(WS-I)
                       MOVE SA-AGREEMENT-ID TO WS-SA-ID(WS-I)
                       MOVE SA-LEG-CNT      TO WS-SA-CNT(WS-I)
                       PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > 4
                           MOVE SA-LEG-ADV(WS-J)
                             TO WS-SA-ADV(WS-I, WS-J)
                           MOVE SA-LEG-ROLE(WS-J)
                             TO WS-SA-ROLE(WS-I, WS-J)
                           MOVE SA-LEG-PCT(WS-J)
                             TO WS-SA-PCT(WS-I, WS-J)
                       END-PERFORM
               END-READ
           END-PERFORM.
       1090-LOAD-ADVISORS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ ADV-FILE INTO ADV-ADVISOR-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-ADV-N >= 1000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-ADV-N WS-READ-CNT
                       MOVE WS-ADV-N TO WS-I
                       INITIALIZE WS-ADV-E(WS-I)
                       MOVE AM-ADVISOR-ID   TO WD-ADV(WS-I)
                       MOVE AM-STATUS       TO WD-STATUS(WS-I)
                       MOVE AM-BRANCH       TO WD-BRANCH(WS-I)
                       MOVE AM-TEAM-POOL-ID TO WD-POOL(WS-I)
                       MOVE AM-TERM-DATE    TO WD-TERM-DATE(WS-I)
               END-READ
           END-PERFORM.
       1100-LOAD-POSITIONS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ POS-FILE INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-POS-N >= 20000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-POS-N WS-READ-CNT
                       MOVE WS-POS-N TO WS-I
                       INITIALIZE WS-POS-E(WS-I)
                       MOVE PM-ACCOUNT-NO  TO WQ-ACCT(WS-I)
                       MOVE PM-SECURITY-ID TO WQ-SEC(WS-I)
                       MOVE PM-TD-QTY      TO WQ-TD-QTY(WS-I)
                       MOVE PM-SD-QTY      TO WQ-SD-QTY(WS-I)
                       MOVE PM-SHORT-QTY   TO WQ-SHORT(WS-I)
               END-READ
           END-PERFORM.
      *    TRADE INDEX FOR REVERSAL LINKS AND DUPLICATE DETECTION
       1110-LOAD-TRADES.
           MOVE 'N' TO WS-LD-EOF
           MOVE LOW-VALUES TO TRF-KEY
           START TRD-FILE KEY IS NOT LESS THAN TRF-KEY
               INVALID KEY MOVE 'Y' TO WS-LD-EOF
           END-START
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ TRD-FILE NEXT INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       IF WS-TRD-N >= 5000
                           PERFORM 1900-TABLE-FULL
                       END-IF
                       ADD 1 TO WS-TRD-N WS-READ-CNT
                       MOVE WS-TRD-N TO WS-I
                       INITIALIZE WS-TRD-E(WS-I)
                       MOVE TR-TRADE-ID      TO WT-ID(WS-I)
                       MOVE TR-ORIG-TRADE-ID TO WT-ORIG(WS-I)
                       MOVE TR-REVERSAL-IND  TO WT-REV(WS-I)
                       MOVE TR-CURR-STATUS   TO WT-STATUS(WS-I)
                       MOVE TR-ACCOUNT-NO    TO WT-ACCT(WS-I)
                       MOVE TR-SECURITY-ID   TO WT-SEC(WS-I)
                       MOVE TR-SIDE          TO WT-SIDE(WS-I)
                       MOVE TR-TRADE-DATE    TO WT-DATE(WS-I)
                       MOVE TR-NET-AMOUNT    TO WT-NET(WS-I)
                       MOVE TR-ORDER-ID      TO WT-ORDER(WS-I)
               END-READ
           END-PERFORM.
      *----------------------------------------------------------------*
      * ENRICHMENT PASS OVER TRDMAST                                   *
      *----------------------------------------------------------------*
       2000-ENRICH-ALL.
           PERFORM 8100-ENR-HEADER
           PERFORM VARYING WS-TI FROM 1 BY 1 UNTIL WS-TI > WS-TRD-N
               MOVE WT-ID(WS-TI) TO TRF-KEY
               READ TRD-FILE INTO WC-TRADE-RECORD
                   INVALID KEY
                       CONTINUE
                   NOT INVALID KEY
                       PERFORM 2100-SELECT-TRADE
                       IF WS-SKIP NOT = 'Y'
                           PERFORM 2200-ENRICH-ONE
                       END-IF
               END-READ
           END-PERFORM
           PERFORM 8200-ENR-TRAILER
           DISPLAY 'TRDB3000 ENRICHED ' WS-N-ENRICHED ' MATCHED '
                   WS-N-MATCHED ' DIFFER ' WS-N-DIFF ' NOT BOOKED '
                   WS-N-NOTBOOKED.
      *----------------------------------------------------------------*
      * SELECTION: ACCOUNT / DATE FILTERS, BOOKED TRADES ONLY          *
      *----------------------------------------------------------------*
       2100-SELECT-TRADE.
           MOVE 'N' TO WS-SKIP
           ADD 1 TO WS-N-TRD
           IF WS-SEL-ACCT NOT = SPACES
              AND TR-ACCOUNT-NO NOT = WS-SEL-ACCT
               MOVE 'Y' TO WS-SKIP
               ADD 1 TO WS-N-OUTSCOPE
               EXIT PARAGRAPH
           END-IF
           IF WS-SEL-DATE NOT = 0 AND TR-TRADE-DATE NOT = WS-SEL-DATE
               MOVE 'Y' TO WS-SKIP
               ADD 1 TO WS-N-OUTSCOPE
               EXIT PARAGRAPH
           END-IF
           PERFORM 2110-BOOKED-STATUS
           IF WS-BOOKED NOT = 'Y'
               MOVE 'Y' TO WS-SKIP
               ADD 1 TO WS-N-NOTBOOKED
               EXIT PARAGRAPH
           END-IF
           IF TR-REVERSAL-IND = 'C'
               ADD 1 TO WS-N-REVERSAL
           END-IF
           IF TR-CURR-STATUS = 'CX'
               ADD 1 TO WS-N-CANCELLED
           END-IF.
       2110-BOOKED-STATUS.
           MOVE 'N' TO WS-BOOKED
           EVALUATE TR-CURR-STATUS
               WHEN 'BK'
               WHEN 'CF'
               WHEN 'IS'
               WHEN 'ST'
               WHEN 'FD'
               WHEN 'BI'
               WHEN 'LO'
               WHEN 'LR'
               WHEN 'LI'
               WHEN 'CM'
               WHEN 'JP'
               WHEN 'FA'
               WHEN 'PA'
               WHEN 'MT'
               WHEN 'BR'
               WHEN 'CL'
               WHEN 'CX'
                   MOVE 'Y' TO WS-BOOKED
               WHEN OTHER
                   MOVE 'N' TO WS-BOOKED
           END-EVALUATE
           IF TR-FILLED-QTY = 0 OR TR-AVG-PRICE = 0
               MOVE 'N' TO WS-BOOKED
           END-IF.
      *----------------------------------------------------------------*
      * ONE TRADE: RE-DERIVE EVERY ENRICHED VALUE, COMPARE, REPORT     *
      *----------------------------------------------------------------*
       2200-ENRICH-ONE.
           ADD 1 TO WS-N-ENRICHED
           INITIALIZE WS-ENR
           MOVE TR-AVG-PRICE    TO WS-B-AVG
           MOVE TR-PRINCIPAL    TO WS-B-PRIN
           MOVE TR-ACCRUED-INT  TO WS-B-AI
           MOVE TR-COMMISSION   TO WS-B-COMM
           MOVE TR-SEC-FEE      TO WS-B-SEC
           MOVE TR-TAF-FEE      TO WS-B-TAF
           MOVE TR-OTHER-FEE    TO WS-B-OTHER
           MOVE TR-NET-AMOUNT   TO WS-B-NET
           MOVE TR-SETTLE-DATE  TO WS-B-SETTLE
           MOVE 'N' TO WS-DIFF
           MOVE 0 TO WS-AI WS-SI WS-BI WS-CI WS-PI
           PERFORM 2300-FIND-REFERENCES
           PERFORM 2400-ASSET-PROFILE
           PERFORM 2500-AVERAGE-PRICE
           PERFORM 2700-SETTLE-DATE
           PERFORM 2600-PRINCIPAL
           PERFORM 2800-ACCRUED-INTEREST
           PERFORM 3000-COMMISSION
           PERFORM 3100-DISCOUNTS
           PERFORM 3200-REG-FEES
           PERFORM 3300-HANDLING
           PERFORM 3400-MARKUP
           PERFORM 3500-NET-AMOUNT
           PERFORM 3600-YIELD
           PERFORM 3700-SPLITS
           PERFORM 4000-TRADE-CHECKS
           PERFORM 5000-COMPARE
           PERFORM 5200-CLASS-TOTALS
           PERFORM 5300-DETAIL-ADD
           PERFORM 5800-CHARGE-ADD
           PERFORM 5810-EXEC-PROFILE-ADD
           PERFORM 5400-ACCOUNT-ADD
           PERFORM 5500-ADVISOR-ADD
           PERFORM 5600-SETTLEMENT-PROFILE
           PERFORM 5700-STATUS-ADD
           PERFORM 8300-ENR-WRITE.
      *----------------------------------------------------------------*
      * LOCATE ACCOUNT, CLIENT, SECURITY, BOND, POSITION               *
      *----------------------------------------------------------------*
       2300-FIND-REFERENCES.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ACCT-N
               IF WA-ACCT(WS-I) = TR-ACCOUNT-NO
                   MOVE WS-I TO WS-AI
               END-IF
           END-PERFORM
           IF WS-AI > 0
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-CLNT-N
                   IF WC-CLIENT(WS-I) = WA-CLIENT(WS-AI)
                       MOVE WS-I TO WS-CI
                   END-IF
               END-PERFORM
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SEC-N
               IF WS-SEC-ID(WS-I) = TR-SECURITY-ID
                   MOVE WS-I TO WS-SI
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-BOND-N
               IF WB-SEC(WS-I) = TR-SECURITY-ID
                   MOVE WS-I TO WS-BI
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-POS-N
               IF WQ-ACCT(WS-I) = TR-ACCOUNT-NO
                  AND WQ-SEC(WS-I) = TR-SECURITY-ID
                   MOVE WS-I TO WS-PI
               END-IF
           END-PERFORM
           IF WS-AI = 0
               PERFORM 9100-WARN-ACCOUNT
           END-IF
           IF WS-SI = 0
               PERFORM 9110-WARN-SECURITY
           END-IF.
       9100-WARN-ACCOUNT.
           MOVE 'TRD-BR-001' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-ACCOUNT-NO' TO ER-FIELD-NAME
           MOVE TR-ACCOUNT-NO TO ER-FIELD-VALUE
           MOVE 'ACCOUNT NOT ON ACCOUNT MASTER' TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT
           ADD 1 TO WS-N-WARN.
       9110-WARN-SECURITY.
           MOVE 'REF-BR-001' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-SECURITY-ID' TO ER-FIELD-NAME
           MOVE TR-SECURITY-ID TO ER-FIELD-VALUE
           MOVE 'SECURITY NOT ON SECURITY MASTER' TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT
           ADD 1 TO WS-N-WARN.
      *----------------------------------------------------------------*
      * ASSET PROFILE: FAMILY AND PRICE MULTIPLIER BY ASSET CLASS      *
      *   EQ EQUITY, ET ETF, PF PREFERRED, MF MUTUAL FUND              *
      *   OP OPTION (MULTIPLIER 100), CB CORPORATE, TS TREASURY        *
      *----------------------------------------------------------------*
       2400-ASSET-PROFILE.
           MOVE TR-ASSET-CLASS TO WS-E-CLASS
           IF WS-SI > 0 AND WS-SEC-CLASS(WS-SI) NOT = TR-ASSET-CLASS
               MOVE 'REF-BR-002' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-ASSET-CLASS' TO ER-FIELD-NAME
               MOVE TR-ASSET-CLASS TO ER-FIELD-VALUE
               MOVE 'ASSET CLASS DIFFERS FROM SECURITY MASTER'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
               MOVE WS-SEC-CLASS(WS-SI) TO WS-E-CLASS
           END-IF
           EVALUATE WS-E-CLASS
               WHEN 'EQ'
                   MOVE 'EQTY' TO WS-E-FAMILY
               WHEN 'ET'
                   MOVE 'EQTY' TO WS-E-FAMILY
               WHEN 'PF'
                   MOVE 'EQTY' TO WS-E-FAMILY
               WHEN 'MF'
                   MOVE 'FUND' TO WS-E-FAMILY
               WHEN 'OP'
                   MOVE 'OPTN' TO WS-E-FAMILY
               WHEN 'CB'
                   MOVE 'DEBT' TO WS-E-FAMILY
               WHEN 'TS'
                   MOVE 'DEBT' TO WS-E-FAMILY
               WHEN OTHER
                   MOVE 'UNKN' TO WS-E-FAMILY
                   MOVE 'REF-BR-002' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'TR-ASSET-CLASS' TO ER-FIELD-NAME
                   MOVE WS-E-CLASS TO ER-FIELD-VALUE
                   MOVE 'UNKNOWN ASSET CLASS - EQUITY RULES APPLIED'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-N-WARN
           END-EVALUATE
           IF WS-SI > 0 AND WS-SEC-MULT(WS-SI) NOT = 0
               MOVE WS-SEC-MULT(WS-SI) TO WS-E-MULT
           ELSE
               EVALUATE WS-E-FAMILY
                   WHEN 'DEBT'
                       MOVE 0.01 TO WS-E-MULT
                   WHEN 'OPTN'
                       MOVE 100 TO WS-E-MULT
                   WHEN OTHER
                       MOVE 1 TO WS-E-MULT
               END-EVALUATE
           END-IF
           IF TR-PRICE-MULT NOT = 0
              AND TR-PRICE-MULT NOT = WS-E-MULT
               MOVE 'TRD-BR-011' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-PRICE-MULT' TO ER-FIELD-NAME
               MOVE TR-PRICE-MULT TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO ER-FIELD-VALUE
               MOVE 'PRICE MULTIPLIER DIFFERS FROM SECURITY MASTER'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF.
      *> RULE TRD-BR-010 AVG = SUM(QTY X PX) / SUM(QTY), 6 DP HALF-UP
       2500-AVERAGE-PRICE.
           MOVE 0 TO WS-E-EXEC-QTY WS-E-EXEC-VAL
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > TR-EXEC-CNT OR WS-I > 10
               ADD TR-EXEC-QTY(WS-I) TO WS-E-EXEC-QTY
               COMPUTE WS-E-EXEC-VAL = WS-E-EXEC-VAL
                   + TR-EXEC-QTY(WS-I) * TR-EXEC-PRICE(WS-I)
           END-PERFORM
           IF WS-E-EXEC-QTY > 0
               COMPUTE WS-E-AVG ROUNDED =
                   WS-E-EXEC-VAL / WS-E-EXEC-QTY
           ELSE
               MOVE TR-AVG-PRICE TO WS-E-AVG
           END-IF
           MOVE TR-FILLED-QTY TO WS-E-QTY
           IF WS-E-EXEC-QTY > 0
              AND WS-E-EXEC-QTY NOT = TR-FILLED-QTY
               MOVE 'TRD-BR-001' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-FILLED-QTY' TO ER-FIELD-NAME
               MOVE TR-FILLED-QTY TO WS-E-QTYX
               MOVE WS-E-QTYX TO ER-FIELD-VALUE
               MOVE 'FILLED QUANTITY DIFFERS FROM SUM OF EXECUTIONS'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF.
      *> RULE TRD-BR-011 PRINCIPAL = ROUND(QTY X AVG X MULT, 2)
       2600-PRINCIPAL.
           COMPUTE WS-E-PRIN ROUNDED =
               WS-E-QTY * WS-E-AVG * WS-E-MULT.
      *----------------------------------------------------------------*
      * SETTLEMENT DATE: T+1 ON THE SECURITY SETTLEMENT CALENDAR       *
      *----------------------------------------------------------------*
       2700-SETTLE-DATE.
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD ' TO CL-FUNCTION
           IF WS-SI > 0
               MOVE WS-SEC-CAL(WS-SI) TO CL-CALENDAR-ID
           END-IF
           IF CL-CALENDAR-ID = SPACES
               IF WS-E-FAMILY = 'DEBT'
                   MOVE 'SIFMA' TO CL-CALENDAR-ID
               ELSE
                   MOVE 'NYSE' TO CL-CALENDAR-ID
               END-IF
           END-IF
           MOVE TR-TRADE-DATE TO CL-DATE-IN
           MOVE 1 TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF CL-RESULT = '00'
               MOVE CL-DATE-OUT TO WS-E-SETTLE
           ELSE
               MOVE TR-SETTLE-DATE TO WS-E-SETTLE
           END-IF.
      *----------------------------------------------------------------*
      * ACCRUED INTEREST FOR DEBT, SETTLED ON THE DERIVED SETTLE DATE  *
      *----------------------------------------------------------------*
       2800-ACCRUED-INTEREST.
           MOVE 0 TO WS-E-AI WS-E-AI-DAYS
           IF WS-E-FAMILY NOT = 'DEBT'
               EXIT PARAGRAPH
           END-IF
           IF WS-BI = 0
               MOVE 'REF-BR-030' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'BOND TERMS MISSING - NO ACCRUED INTEREST'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           IF WB-FLAT(WS-BI) = 'Y'
               EXIT PARAGRAPH
           END-IF
           INITIALIZE REF-COUPON-PARMS
           MOVE WB-MATURITY(WS-BI) TO CP-MATURITY-DATE
           MOVE WB-FREQ(WS-BI)     TO CP-COUPON-FREQ
           MOVE WB-EOM(WS-BI)      TO CP-EOM-FLAG
           MOVE WS-E-SETTLE        TO CP-AS-OF-DATE
           CALL 'REFU0310' USING REF-COUPON-PARMS
           INITIALIZE REF-DAYCOUNT-PARMS
           MOVE WB-DAYCOUNT(WS-BI) TO DC-CONVENTION
           MOVE WB-EOM(WS-BI)      TO DC-EOM-FLAG
           MOVE WB-FLAT(WS-BI)     TO DC-FLAT-FLAG
           MOVE CP-PREV-COUPON     TO DC-START-DATE
           MOVE WS-E-SETTLE        TO DC-END-DATE
           MOVE CP-NEXT-COUPON     TO DC-PERIOD-END-DATE
           MOVE WS-E-QTY           TO DC-FACE
           MOVE WB-COUPON(WS-BI)   TO DC-COUPON-RATE
           MOVE WB-FREQ(WS-BI)     TO DC-COUPON-FREQ
           CALL 'REFU0300' USING REF-DAYCOUNT-PARMS
           IF DC-RESULT = '00'
               MOVE DC-ACCRUED TO WS-E-AI
               MOVE DC-DAYS TO WS-E-AI-DAYS
           ELSE
               MOVE 'REF-BR-031' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE DC-RESULT TO ER-FIELD-VALUE
               MOVE 'DAY COUNT FAILED FOR ACCRUED INTEREST'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF.
      *> RULE TRD-BR-030..032 COMMISSION BY SCHEDULE; WRAP ACCOUNTS 0
       3000-COMMISSION.
           MOVE 0 TO WS-E-COMM WS-E-COMM-SCHED
           MOVE SPACES TO WS-E-WAIVER WS-E-SCHED
           IF WS-AI = 0
               EXIT PARAGRAPH
           END-IF
           INITIALIZE FEE-COMM-PARMS
           IF WS-E-FAMILY = 'DEBT'
               MOVE WA-SCHED-FI(WS-AI) TO FC-SCHED-ID
           ELSE
               MOVE WA-SCHED-EQ(WS-AI) TO FC-SCHED-ID
           END-IF
           MOVE FC-SCHED-ID TO WS-E-SCHED
           MOVE WA-TYPE(WS-AI) TO FC-ACCT-TYPE
           MOVE WS-E-CLASS TO FC-ASSET-CLASS
           MOVE WS-E-PRIN TO FC-PRINCIPAL
           MOVE WS-E-QTY TO FC-FACE-QTY
           CALL 'FEEU1300' USING FEE-COMM-PARMS
           IF NOT FC-OK
               MOVE 'TRD-BR-030' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'FC-SCHED-ID' TO ER-FIELD-NAME
               MOVE FC-SCHED-ID TO ER-FIELD-VALUE
               MOVE 'COMMISSION SCHEDULE NOT FOUND' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           MOVE FC-COMMISSION TO WS-E-COMM-SCHED
           MOVE FC-WAIVER-CD TO WS-E-WAIVER
           IF WA-TYPE(WS-AI) = 'AD'
               MOVE 0 TO WS-E-COMM-SCHED
               MOVE 'WR' TO WS-E-WAIVER
           END-IF
           IF WA-TYPE(WS-AI) = 'HO'
               MOVE 0 TO WS-E-COMM-SCHED
           END-IF
           MOVE WS-E-COMM-SCHED TO WS-E-COMM.
      *----------------------------------------------------------------*
      * APPROVED COMMISSION DISCOUNTS AND WAIVERS ON THE ORDER         *
      *----------------------------------------------------------------*
       3100-DISCOUNTS.
           MOVE 0 TO WS-E-DISCOUNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-WAIV-N
               IF (WW-TRADE(WS-I) = TR-TRADE-ID
                   OR (WW-TRADE(WS-I) = SPACES
                       AND WW-ORDER(WS-I) = TR-ORDER-ID))
                  AND WW-STATUS(WS-I) = 'A'
                   IF WW-TYPE(WS-I) = 'W'
                       MOVE WS-E-COMM-SCHED TO WS-E-DISCOUNT
                   ELSE
                       IF WW-DISCOUNT(WS-I) > 0
                           ADD WW-DISCOUNT(WS-I) TO WS-E-DISCOUNT
                       ELSE
                           COMPUTE WS-WORK-AMT ROUNDED =
                               WS-E-COMM-SCHED * WW-PCT(WS-I) / 100
                           ADD WS-WORK-AMT TO WS-E-DISCOUNT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-E-DISCOUNT > WS-E-COMM-SCHED
               MOVE WS-E-COMM-SCHED TO WS-E-DISCOUNT
           END-IF
           IF WS-E-DISCOUNT > 0
               SUBTRACT WS-E-DISCOUNT FROM WS-E-COMM
               IF WS-E-WAIVER = SPACES
                   MOVE 'DS' TO WS-E-WAIVER
               END-IF
           END-IF.
      *> RULE TRD-BR-033/034 SEC SECTION 31 AND FINRA TAF ON SELLS
       3200-REG-FEES.
           MOVE 0 TO WS-E-SEC WS-E-TAF
           INITIALIZE SEC-FEE-PARMS TAF-PARMS
           MOVE TR-SIDE TO SF-SIDE TF-SIDE
           MOVE 'N' TO SF-COVERED TF-COVERED
           IF WS-SI > 0
               MOVE WS-SEC-SEC31(WS-SI) TO SF-COVERED
               MOVE WS-SEC-TAF(WS-SI) TO TF-COVERED
           END-IF
           IF WS-E-FAMILY = 'DEBT'
               MOVE 'N' TO SF-COVERED
           END-IF
           IF WS-E-CLASS = 'TS'
               MOVE 'N' TO TF-COVERED
           END-IF
           MOVE TR-TRADE-DATE TO SF-TRADE-DATE TF-TRADE-DATE
           MOVE WS-E-PRIN TO SF-PRINCIPAL
           CALL 'TRDU2310' USING SEC-FEE-PARMS
                   ' ' SF-PRINCIPAL ' ' SF-FEE ' ' SF-RESULT
           MOVE SF-FEE TO WS-E-SEC
           MOVE WS-E-CLASS TO TF-ASSET-CLASS
           MOVE WS-E-QTY TO TF-QTY
           CALL 'TRDU2320' USING TAF-PARMS
           MOVE TF-FEE TO WS-E-TAF
           IF TR-REVERSAL-IND = 'C'
               MOVE TR-SEC-FEE TO WS-E-SEC
               MOVE TR-TAF-FEE TO WS-E-TAF
           END-IF.
      *> RULE TRD-BR-036 HANDLING FEE PER CONFIRM WITHOUT E-DELIVERY
       3300-HANDLING.
           MOVE 0 TO WS-E-OTHER
           IF WS-AI = 0
               EXIT PARAGRAPH
           END-IF
           IF WA-EDELIV(WS-AI) NOT = 'Y'
              AND WA-HH-AUM(WS-AI) < WS-WAIVE-AUM
              AND WA-TYPE(WS-AI) NOT = 'AD'
              AND WA-TYPE(WS-AI) NOT = 'HO'
               MOVE WS-HANDLING TO WS-E-OTHER
           END-IF.
      *> RULE TRD-BR-035 MARKUP / MARKDOWN VS PREVAILING MARKET PRICE
      *  PMP = CLOSING PRICE OF THE SECURITY ON THE TRADE DATE, ELSE
      *  THE PREVIOUS CLOSE ON THE SECURITY MASTER. > 5% OF PMP IS
      *  FLAGGED FOR SUPERVISOR REVIEW (FINRA 2121).
       3400-MARKUP.
           MOVE 0 TO WS-E-PMP WS-E-MARKUP WS-E-MARKUP-PCT
           MOVE 'N' TO WS-E-REVIEW
           IF TR-CAPACITY NOT = 'P' AND TR-CAPACITY NOT = 'R'
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-PMP-DATE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PRICE-N
               IF WP-SEC(WS-I) = TR-SECURITY-ID
                  AND WP-DATE(WS-I) <= TR-TRADE-DATE
                  AND WP-DATE(WS-I) > WS-PMP-DATE
                  AND WP-PRICE(WS-I) > 0
                   MOVE WP-DATE(WS-I) TO WS-PMP-DATE
                   MOVE WP-PRICE(WS-I) TO WS-E-PMP
               END-IF
           END-PERFORM
           IF WS-E-PMP = 0 AND WS-SI > 0
               MOVE WS-SEC-PREV(WS-SI) TO WS-E-PMP
           END-IF
           IF WS-E-PMP = 0
               EXIT PARAGRAPH
           END-IF
           IF TR-SIDE = 'B' OR TR-SIDE = 'BC'
               COMPUTE WS-WORK-AMT ROUNDED =
                   (WS-E-AVG - WS-E-PMP) * WS-E-QTY * WS-E-MULT
           ELSE
               COMPUTE WS-WORK-AMT ROUNDED =
                   (WS-E-PMP - WS-E-AVG) * WS-E-QTY * WS-E-MULT
           END-IF
           MOVE WS-WORK-AMT TO WS-E-MARKUP
           COMPUTE WS-E-MARKUP-PCT ROUNDED =
               WS-E-MARKUP / (WS-E-PMP * WS-E-QTY * WS-E-MULT) * 100
           IF WS-E-MARKUP-PCT > 5
               MOVE 'Y' TO WS-E-REVIEW
               ADD 1 TO WS-N-REVIEW
               MOVE 'TRD-BR-035' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'MARKUP PCT' TO ER-FIELD-NAME
               MOVE WS-E-MARKUP-PCT TO WS-E-PCT
               MOVE WS-E-PCT TO ER-FIELD-VALUE
               MOVE 'MARKUP OVER 5 PERCENT OF PMP - SUPERVISOR REVIEW'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
      *> RULE TRD-BR-037 NET: BUY = P + AI + COMM + HANDLING
      *                     SELL = P + AI - COMM - SEC - TAF - HANDLING
       3500-NET-AMOUNT.
           IF TR-SIDE = 'B' OR TR-SIDE = 'BC'
               COMPUTE WS-E-NET = WS-E-PRIN + WS-E-AI + WS-E-COMM
                   + WS-E-OTHER
           ELSE
               COMPUTE WS-E-NET = WS-E-PRIN + WS-E-AI - WS-E-COMM
                   - WS-E-SEC - WS-E-TAF - WS-E-OTHER
           END-IF.
      *> RULE TRD-BR-050 YIELD = LOWER OF YTM AND YIELD TO FIRST CALL
       3600-YIELD.
           MOVE 0 TO WS-E-YTM WS-E-YTC WS-E-YIELD
           MOVE SPACES TO WS-E-YLD-BASIS
           IF WS-E-FAMILY NOT = 'DEBT' OR WS-BI = 0
               EXIT PARAGRAPH
           END-IF
           INITIALIZE REF-YIELD-PARMS
           MOVE WS-E-SETTLE        TO YL-SETTLE-DATE
           MOVE WB-MATURITY(WS-BI) TO YL-REDEMP-DATE
           MOVE 100                TO YL-REDEMP-VALUE
           MOVE WB-COUPON(WS-BI)   TO YL-COUPON-RATE
           MOVE WB-FREQ(WS-BI)     TO YL-COUPON-FREQ
           MOVE WB-DAYCOUNT(WS-BI) TO YL-DAY-COUNT
           MOVE WB-EOM(WS-BI)      TO YL-EOM-FLAG
           MOVE WS-E-AVG           TO YL-CLEAN-PRICE
           CALL 'REFU0320' USING REF-YIELD-PARMS
           IF YL-RESULT = '00'
               MOVE YL-YIELD-PCT TO WS-E-YTM WS-E-YIELD
               MOVE 'YTM' TO WS-E-YLD-BASIS
           END-IF
           IF WB-CALL(WS-BI) = 'Y'
              AND WB-CALL-DATE(WS-BI) > WS-E-SETTLE
               MOVE WB-CALL-DATE(WS-BI)  TO YL-REDEMP-DATE
               MOVE WB-CALL-PRICE(WS-BI) TO YL-REDEMP-VALUE
               CALL 'REFU0320' USING REF-YIELD-PARMS
               IF YL-RESULT = '00'
                   MOVE YL-YIELD-PCT TO WS-E-YTC
                   IF WS-E-YLD-BASIS = SPACES
                      OR WS-E-YTC < WS-E-YTM
                       MOVE WS-E-YTC TO WS-E-YIELD
                       MOVE 'YTC' TO WS-E-YLD-BASIS
                   END-IF
               END-IF
           END-IF.
      *> RULE TRD-BR-040 SPLIT AGREEMENT BY (REP CODE, TRADE DATE);
      *  NONE -> 100% TO THE ACCOUNT'S PRIMARY ADVISOR
      *> RULE TRD-BR-041 NON-PRIMARY LEGS ROUNDED, PRIMARY ABSORBS
      *> RULE TRD-BR-042 ZERO COMMISSION -> ZERO CREDIT LEGS
      *> RULE TRD-BR-043 INACTIVE ADVISOR -> BRANCH TEAM POOL
       3700-SPLITS.
           MOVE 0 TO WS-E-SPLIT-N WS-LI WS-PCT-SUM WS-CREDIT-SUM
           MOVE SPACES TO WS-E-SPLIT-ID
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 4
               INITIALIZE WS-E-SPLIT(WS-J)
           END-PERFORM
           IF WS-AI = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 3710-FIND-AGREEMENT
           IF WS-LI > 0
               PERFORM 3720-AGREEMENT-LEGS
           ELSE
               MOVE 1 TO WS-E-SPLIT-N
               MOVE WA-ADV(WS-AI) TO WS-E-SP-ADV(1)
               MOVE 'P' TO WS-E-SP-ROLE(1)
               MOVE 100 TO WS-E-SP-PCT(1)
           END-IF
           PERFORM 3730-INACTIVE-LEGS
           PERFORM 3740-CREDITS.
       3710-FIND-AGREEMENT.
           MOVE 0 TO WS-LI
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SPLT-N
               IF WS-SA-REP(WS-I) = WA-REP(WS-AI)
                  AND WS-SA-FROM(WS-I) <= TR-TRADE-DATE
                  AND (WS-SA-TO(WS-I) = 0
                       OR WS-SA-TO(WS-I) >= TR-TRADE-DATE)
                  AND WS-SA-STATUS(WS-I) = 'ACTIVE'
                   IF WS-LI = 0
                       MOVE WS-I TO WS-LI
                   ELSE
                       IF WS-SA-FROM(WS-I) > WS-SA-FROM(WS-LI)
                           MOVE WS-I TO WS-LI
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       3720-AGREEMENT-LEGS.
           MOVE WS-SA-ID(WS-LI) TO WS-E-SPLIT-ID
           MOVE 0 TO WS-PRIM
           PERFORM VARYING WS-J FROM 1 BY 1
               UNTIL WS-J > WS-SA-CNT(WS-LI) OR WS-J > 4
               ADD 1 TO WS-E-SPLIT-N
               MOVE WS-SA-ADV(WS-LI, WS-J)
                 TO WS-E-SP-ADV(WS-E-SPLIT-N)
               MOVE WS-SA-ROLE(WS-LI, WS-J)
                 TO WS-E-SP-ROLE(WS-E-SPLIT-N)
               MOVE WS-SA-PCT(WS-LI, WS-J)
                 TO WS-E-SP-PCT(WS-E-SPLIT-N)
               ADD WS-SA-PCT(WS-LI, WS-J) TO WS-PCT-SUM
               IF WS-SA-ROLE(WS-LI, WS-J) = 'P'
                   MOVE WS-E-SPLIT-N TO WS-PRIM
               END-IF
           END-PERFORM
           IF WS-PRIM = 0
               MOVE 1 TO WS-PRIM
           END-IF
           IF WS-PCT-SUM NOT = 100
               MOVE 'TRD-BR-041' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'SPLIT PCT SUM' TO ER-FIELD-NAME
               MOVE WS-PCT-SUM TO WS-E-PCT
               MOVE WS-E-PCT TO ER-FIELD-VALUE
               MOVE 'SPLIT AGREEMENT LEGS DO NOT SUM TO 100 PERCENT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF.
       3730-INACTIVE-LEGS.
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-E-SPLIT-N
               MOVE 'N' TO WS-FOUND
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-ADV-N
                   IF WD-ADV(WS-I) = WS-E-SP-ADV(WS-J)
                       MOVE 'Y' TO WS-FOUND
                       IF WD-STATUS(WS-I) NOT = 'ACTIVE'
                          OR (WD-TERM-DATE(WS-I) > 0
                              AND WD-TERM-DATE(WS-I) <= TR-TRADE-DATE)
                           PERFORM 3735-POOL-LEG
                       END-IF
                   END-IF
               END-PERFORM
               IF WS-FOUND = 'N' AND WS-E-SP-ADV(WS-J) NOT = SPACES
                   PERFORM 3735-POOL-LEG
               END-IF
           END-PERFORM.
       3735-POOL-LEG.
           MOVE 'Y' TO WS-E-SP-POOL(WS-J)
           MOVE 'TRD-BR-043' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-ADV-ID' TO ER-FIELD-NAME
           MOVE WS-E-SP-ADV(WS-J) TO ER-FIELD-VALUE
           MOVE 'INACTIVE ADVISOR ON SPLIT LEG - TEAM POOL REVIEW'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT
           ADD 1 TO WS-N-WARN.
       3740-CREDITS.
           IF WS-PRIM = 0
               MOVE 1 TO WS-PRIM
           END-IF
           IF WS-E-COMM = 0
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-CREDIT-SUM
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-E-SPLIT-N
               IF WS-J NOT = WS-PRIM
                   COMPUTE WS-E-SP-CREDIT(WS-J) ROUNDED =
                       WS-E-COMM * WS-E-SP-PCT(WS-J) / 100
                   ADD WS-E-SP-CREDIT(WS-J) TO WS-CREDIT-SUM
               END-IF
           END-PERFORM
           COMPUTE WS-E-SP-CREDIT(WS-PRIM) =
               WS-E-COMM - WS-CREDIT-SUM.
      *----------------------------------------------------------------*
      * TRADE CHECKS BEYOND THE MONEY FIELDS                           *
      *----------------------------------------------------------------*
       4000-TRADE-CHECKS.
           PERFORM 4010-LIMIT-CHECK
           PERFORM 4020-ACCOUNT-CHECK
           PERFORM 4030-SECURITY-CHECK
           PERFORM 4040-POSITION-CHECK
           PERFORM 4050-DUPLICATE-CHECK
           PERFORM 4060-REVERSAL-LINK
           PERFORM 4070-SETTLEMENT-CHECK
           PERFORM 4080-CONFIRM-CHECK
           PERFORM 4100-PROFILE-CHECKS.
      *> RULE TRD-BR-002 FILL PRICE MUST RESPECT THE LIMIT
       4010-LIMIT-CHECK.
           MOVE 0 TO WS-E-LIMIT-BREACH
           IF TR-ORDER-TYPE NOT = 'LM' OR TR-LIMIT-PRICE = 0
               EXIT PARAGRAPH
           END-IF
           IF (TR-SIDE = 'B' OR TR-SIDE = 'BC')
              AND WS-E-AVG > TR-LIMIT-PRICE
               COMPUTE WS-E-LIMIT-BREACH = WS-E-AVG - TR-LIMIT-PRICE
           END-IF
           IF (TR-SIDE = 'S' OR TR-SIDE = 'SS')
              AND WS-E-AVG < TR-LIMIT-PRICE
               COMPUTE WS-E-LIMIT-BREACH = TR-LIMIT-PRICE - WS-E-AVG
           END-IF
           IF WS-E-LIMIT-BREACH > 0 AND TR-REVERSAL-IND NOT = 'C'
               MOVE 'TRD-BR-002' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'LIMIT BREACH' TO ER-FIELD-NAME
               MOVE WS-E-LIMIT-BREACH TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO ER-FIELD-VALUE
               MOVE 'AVERAGE PRICE OUTSIDE LIMIT - VENUE ERROR REVIEW'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF.
       4020-ACCOUNT-CHECK.
           IF WS-AI = 0
               EXIT PARAGRAPH
           END-IF
           IF WA-STATUS(WS-AI) = 'CLOSED'
               PERFORM 4025-ACCT-WARN
               MOVE 'TRADE ON A CLOSED ACCOUNT' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WA-TYPE(WS-AI) NOT = TR-ACCT-TYPE
               PERFORM 4025-ACCT-WARN
               MOVE 'ACCOUNT TYPE DIFFERS FROM ACCOUNT MASTER'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WA-CLIENT(WS-AI) NOT = TR-CLIENT-ID
              AND TR-CLIENT-ID NOT = SPACES
               PERFORM 4025-ACCT-WARN
               MOVE 'CLIENT DIFFERS FROM ACCOUNT MASTER' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF TR-TRADE-DATE < WA-OPEN-DATE(WS-AI)
               PERFORM 4025-ACCT-WARN
               MOVE 'TRADE DATE BEFORE ACCOUNT OPEN DATE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 5
               IF WA-RST-CODE(WS-AI, WS-J) NOT = SPACES
                  AND (WA-RST-EXPIRY(WS-AI, WS-J) = 0
                       OR WA-RST-EXPIRY(WS-AI, WS-J) >= TR-TRADE-DATE)
                  AND TR-REVERSAL-IND = 'N'
                  AND TR-CURR-STATUS NOT = 'CX'
                   PERFORM 4025-ACCT-WARN
                   MOVE WA-RST-CODE(WS-AI, WS-J) TO ER-FIELD-VALUE
                   MOVE 'TRADE ON A RESTRICTED ACCOUNT - REVIEW'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-PERFORM
           IF WA-WATCH(WS-AI) = 'T' AND TR-REVERSAL-IND = 'N'
               PERFORM 4025-ACCT-WARN
               MOVE 'ACCOUNT HAS A CONFIRMED WATCH LIST HIT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF TR-SIDE = 'SS' AND WA-MARGIN-AGR(WS-AI) NOT = 'Y'
              AND WA-TYPE(WS-AI) NOT = 'MG'
               PERFORM 4025-ACCT-WARN
               MOVE 'SHORT SALE WITHOUT A MARGIN AGREEMENT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       4025-ACCT-WARN.
           MOVE 'CLI-BR-020' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-ACCOUNT-NO' TO ER-FIELD-NAME
           MOVE TR-ACCOUNT-NO TO ER-FIELD-VALUE
           ADD 1 TO WS-N-WARN.
       4030-SECURITY-CHECK.
           IF WS-SI = 0
               EXIT PARAGRAPH
           END-IF
           IF WS-SEC-STATUS(WS-SI) = 'INACTIVE'
              OR WS-SEC-STATUS(WS-SI) = 'DELISTED'
               MOVE 'REF-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'SM-STATUS' TO ER-FIELD-NAME
               MOVE WS-SEC-STATUS(WS-SI) TO ER-FIELD-VALUE
               MOVE 'TRADE IN AN INACTIVE SECURITY' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF WS-SEC-RESTRICTED(WS-SI) = 'Y'
               MOVE 'REF-BR-004' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE TR-SECURITY-ID TO ER-FIELD-VALUE
               MOVE 'TRADE IN A RESTRICTED SECURITY - REVIEW'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF TR-CUSIP NOT = SPACES
              AND TR-CUSIP NOT = WS-SEC-CUSIP(WS-SI)
               MOVE 'REF-BR-005' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-CUSIP' TO ER-FIELD-NAME
               MOVE TR-CUSIP TO ER-FIELD-VALUE
               MOVE 'CUSIP DIFFERS FROM SECURITY MASTER' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF WS-E-FAMILY = 'DEBT' AND WS-BI > 0
               IF WB-MATURITY(WS-BI) > 0
                  AND TR-TRADE-DATE >= WB-MATURITY(WS-BI)
                   MOVE 'REF-BR-032' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'TRADE ON OR AFTER BOND MATURITY'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-N-WARN
               END-IF
               IF WB-MIN-PIECE(WS-BI) > 0
                  AND WS-E-QTY < WB-MIN-PIECE(WS-BI)
                   MOVE 'REF-BR-033' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE WS-E-QTY TO WS-E-QTYX
                   MOVE WS-E-QTYX TO ER-FIELD-VALUE
                   MOVE 'FACE BELOW MINIMUM PIECE' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-N-WARN
               END-IF
           END-IF
           IF WS-E-FAMILY = 'EQTY' AND WS-SEC-LOT(WS-SI) > 1
              AND WS-SEC-FRACT(WS-SI) NOT = 'Y'
               DIVIDE WS-E-QTY BY WS-SEC-LOT(WS-SI)
                   GIVING WS-LOTS REMAINDER WS-ODD-QTY
               IF WS-ODD-QTY NOT = 0
                   ADD 1 TO WS-N-ODDLOT
               END-IF
           END-IF.
      *----------------------------------------------------------------*
      * POSITION CHECK: A SALE LARGER THAN THE TRADE-DATE POSITION IS  *
      * A SHORT SALE UNLESS THE SIDE IS SS.                            *
      *----------------------------------------------------------------*
       4040-POSITION-CHECK.
           MOVE 0 TO WS-E-POS-QTY
           IF WS-PI > 0
               MOVE WQ-TD-QTY(WS-PI) TO WS-E-POS-QTY
           END-IF
           IF TR-SIDE = 'S' AND TR-REVERSAL-IND = 'N'
              AND TR-CURR-STATUS NOT = 'CX'
               IF WS-PI = 0 OR WQ-TD-QTY(WS-PI) < 0
                   MOVE 'POS-BR-010' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'POSITION' TO ER-FIELD-NAME
                   MOVE WS-E-POS-QTY TO WS-E-QTYX
                   MOVE WS-E-QTYX TO ER-FIELD-VALUE
                   MOVE 'SALE LEAVES A SHORT POSITION - REVIEW'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-N-WARN
               END-IF
           END-IF.
      *----------------------------------------------------------------*
      * DUPLICATE: SAME ORDER, ACCOUNT, SECURITY, SIDE AND DATE ON A   *
      * SECOND NORMAL TRADE.                                           *
      *----------------------------------------------------------------*
       4050-DUPLICATE-CHECK.
           IF TR-REVERSAL-IND NOT = 'N' OR TR-ORDER-ID = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TRD-N
               IF WT-ID(WS-I) NOT = TR-TRADE-ID
                  AND WT-ORDER(WS-I) = TR-ORDER-ID
                  AND WT-ACCT(WS-I) = TR-ACCOUNT-NO
                  AND WT-SEC(WS-I) = TR-SECURITY-ID
                  AND WT-SIDE(WS-I) = TR-SIDE
                  AND WT-DATE(WS-I) = TR-TRADE-DATE
                  AND WT-REV(WS-I) = 'N'
                   MOVE 'TRD-BR-005' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'DUPLICATE OF' TO ER-FIELD-NAME
                   MOVE WT-ID(WS-I) TO ER-FIELD-VALUE
                   MOVE 'POSSIBLE DUPLICATE TRADE FOR THE SAME ORDER'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-N-WARN
               END-IF
           END-PERFORM.
      *> RULE CTR-BR-021/022 REVERSAL AND REBILL RECORDS LINK TO AN
      *  ORIGINAL THAT EXISTS AND IS CANCELLED
       4060-REVERSAL-LINK.
           IF TR-REVERSAL-IND NOT = 'C' AND TR-REVERSAL-IND NOT = 'R'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TRD-N
               IF WT-ID(WS-I) = TR-ORIG-TRADE-ID
                   MOVE 'Y' TO WS-FOUND
                   IF WT-STATUS(WS-I) NOT = 'CX'
                       PERFORM 4065-LINK-REJECT
                       MOVE 'ORIGINAL OF REVERSAL IS NOT CANCELLED'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
                   END-IF
                   IF WT-NET(WS-I) NOT = TR-NET-AMOUNT
                      AND TR-REVERSAL-IND = 'C'
                       PERFORM 4065-LINK-REJECT
                       MOVE 'CANCEL NET DIFFERS FROM ORIGINAL NET'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
                   END-IF
               END-IF
           END-PERFORM
           IF WS-FOUND = 'N'
               PERFORM 4065-LINK-REJECT
               MOVE 'ORIGINAL TRADE OF REVERSAL NOT FOUND'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       4065-LINK-REJECT.
           MOVE 'CTR-BR-022' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-ORIG-TRADE-ID' TO ER-FIELD-NAME
           MOVE TR-ORIG-TRADE-ID TO ER-FIELD-VALUE
           ADD 1 TO WS-N-WARN.
       4070-SETTLEMENT-CHECK.
           IF TR-ACT-SETTLE-DATE > 0
              AND TR-SETTLE-DATE > 0
              AND TR-ACT-SETTLE-DATE < TR-TRADE-DATE
               MOVE 'STL-BR-001' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'ACTUAL SETTLEMENT BEFORE TRADE DATE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF TR-STL-STATUS = 'FD' AND TR-FAIL-AGE > 30
               MOVE 'STL-BR-020' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE TR-FAIL-AGE TO ER-FIELD-VALUE
               MOVE 'FAIL OLDER THAN 30 DAYS' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF.
      *> RULE TRD-BR-050/051 CONFIRMS, STATEMENT IN LIEU FOR WRAP
       4080-CONFIRM-CHECK.
           IF TR-CONFIRM-NO = SPACES
              AND TR-CURR-STATUS NOT = 'CX'
              AND TR-REVERSAL-IND NOT = 'C'
               IF WS-AI > 0 AND WA-IN-LIEU(WS-AI) = 'Y'
                   CONTINUE
               ELSE
                   MOVE 'TRD-BR-050' TO ER-RULE-ID
                   MOVE 2 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'NO CONFIRM NUMBER ON A BOOKED TRADE'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-IF.
      *----------------------------------------------------------------*
      * COMPARE DERIVED VALUES WITH THE BOOKED VALUES                  *
      *----------------------------------------------------------------*
       5000-COMPARE.
           MOVE 0 TO WS-E-DIFF-CNT
           MOVE 'OK' TO WS-E-STATUS
           IF WS-E-AVG NOT = WS-B-AVG
               ADD 1 TO WS-E-DIFF-CNT WS-N-DIFF-PX
               PERFORM 5010-DIFF-PRICE
           END-IF
           IF WS-E-PRIN NOT = WS-B-PRIN
               ADD 1 TO WS-E-DIFF-CNT WS-N-DIFF-PRIN
               PERFORM 5020-DIFF-PRINCIPAL
           END-IF
           IF WS-E-AI NOT = WS-B-AI
               ADD 1 TO WS-E-DIFF-CNT WS-N-DIFF-AI
               PERFORM 5030-DIFF-AI
           END-IF
           IF WS-E-COMM NOT = WS-B-COMM
               ADD 1 TO WS-E-DIFF-CNT WS-N-DIFF-COMM
               PERFORM 5040-DIFF-COMM
           END-IF
           IF WS-E-SEC NOT = WS-B-SEC OR WS-E-TAF NOT = WS-B-TAF
              OR WS-E-OTHER NOT = WS-B-OTHER
               ADD 1 TO WS-E-DIFF-CNT WS-N-DIFF-FEES
               PERFORM 5050-DIFF-FEES
           END-IF
           IF WS-E-NET NOT = WS-B-NET
               ADD 1 TO WS-E-DIFF-CNT WS-N-DIFF-NET
               PERFORM 5060-DIFF-NET
           END-IF
           IF WS-B-SETTLE NOT = 0 AND WS-E-SETTLE NOT = WS-B-SETTLE
               ADD 1 TO WS-E-DIFF-CNT WS-N-DIFF-STL
               PERFORM 5070-DIFF-SETTLE
           END-IF
           PERFORM 5100-COMPARE-SPLITS
           IF WS-E-DIFF-CNT > 0
               MOVE 'DIFF' TO WS-E-STATUS
               ADD 1 TO WS-N-DIFF
           ELSE
               ADD 1 TO WS-N-MATCHED
           END-IF
           IF TR-CURR-STATUS = 'CX'
               MOVE 'CXLD' TO WS-E-STATUS
           END-IF
           IF TR-REVERSAL-IND = 'C'
               MOVE 'CANC' TO WS-E-STATUS
           END-IF.
       5010-DIFF-PRICE.
           MOVE 'TRD-BR-010' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-AVG-PRICE' TO ER-FIELD-NAME
           MOVE WS-E-AVG TO WS-E-PRICEX
           MOVE WS-E-PRICEX TO ER-FIELD-VALUE
           MOVE 'BOOKED AVERAGE PRICE DIFFERS FROM EXECUTION VWAP'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       5020-DIFF-PRINCIPAL.
           MOVE 'TRD-BR-011' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-PRINCIPAL' TO ER-FIELD-NAME
           COMPUTE WS-WORK-AMT = WS-E-PRIN - WS-B-PRIN
           MOVE WS-WORK-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO ER-FIELD-VALUE
           MOVE 'BOOKED PRINCIPAL DIFFERS FROM RECOMPUTED PRINCIPAL'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       5030-DIFF-AI.
           MOVE 'REF-BR-030' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-ACCRUED-INT' TO ER-FIELD-NAME
           COMPUTE WS-WORK-AMT = WS-E-AI - WS-B-AI
           MOVE WS-WORK-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO ER-FIELD-VALUE
           MOVE 'BOOKED ACCRUED INTEREST DIFFERS FROM RECOMPUTED'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       5040-DIFF-COMM.
           MOVE 'TRD-BR-030' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-COMMISSION' TO ER-FIELD-NAME
           COMPUTE WS-WORK-AMT = WS-E-COMM - WS-B-COMM
           MOVE WS-WORK-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO ER-FIELD-VALUE
           MOVE 'BOOKED COMMISSION DIFFERS FROM SCHEDULE'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       5050-DIFF-FEES.
           MOVE 'TRD-BR-033' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'SEC/TAF/HANDLING' TO ER-FIELD-NAME
           COMPUTE WS-WORK-AMT = (WS-E-SEC + WS-E-TAF + WS-E-OTHER)
               - (WS-B-SEC + WS-B-TAF + WS-B-OTHER)
           MOVE WS-WORK-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO ER-FIELD-VALUE
           MOVE 'BOOKED REGULATORY OR HANDLING FEES DIFFER'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       5060-DIFF-NET.
           MOVE 'TRD-BR-037' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-NET-AMOUNT' TO ER-FIELD-NAME
           COMPUTE WS-WORK-AMT = WS-E-NET - WS-B-NET
           MOVE WS-WORK-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO ER-FIELD-VALUE
           MOVE 'BOOKED NET AMOUNT DIFFERS FROM RECOMPUTED NET'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       5070-DIFF-SETTLE.
           MOVE 'STL-BR-001' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-SETTLE-DATE' TO ER-FIELD-NAME
           MOVE WS-B-SETTLE TO ER-FIELD-VALUE
           MOVE 'BOOKED SETTLE DATE IS NOT T+1 ON THE CALENDAR'
             TO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
       5100-COMPARE-SPLITS.
           MOVE 'N' TO WS-FOUND
           IF TR-ADV-SPLIT-CNT NOT = WS-E-SPLIT-N
               MOVE 'Y' TO WS-FOUND
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1
               UNTIL WS-J > WS-E-SPLIT-N OR WS-J > 4
               MOVE 'N' TO WS-OK
               PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > TR-ADV-SPLIT-CNT OR WS-K > 4
                   IF TR-ADV-ID(WS-K) = WS-E-SP-ADV(WS-J)
                      AND TR-ADV-SPLIT-PCT(WS-K) = WS-E-SP-PCT(WS-J)
                      AND TR-ADV-CREDIT-AMT(WS-K) =
                          WS-E-SP-CREDIT(WS-J)
                       MOVE 'Y' TO WS-OK
                   END-IF
               END-PERFORM
               IF WS-OK = 'N'
                   MOVE 'Y' TO WS-FOUND
               END-IF
           END-PERFORM
           IF WS-FOUND = 'Y'
               ADD 1 TO WS-E-DIFF-CNT WS-N-DIFF-SPLIT
               MOVE 'TRD-BR-041' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-ADV-SPLIT' TO ER-FIELD-NAME
               MOVE WS-E-SPLIT-ID TO ER-FIELD-VALUE
               MOVE 'BOOKED ADVISOR SPLIT DIFFERS FROM AGREEMENT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       5200-CLASS-TOTALS.
           MOVE 0 TO WS-CL-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-CL-N
               IF WS-CL-CLASS(WS-K) = WS-E-CLASS
                   MOVE WS-K TO WS-CL-FOUND
               END-IF
           END-PERFORM
           IF WS-CL-FOUND = 0 AND WS-CL-N < 20
               ADD 1 TO WS-CL-N
               MOVE WS-CL-N TO WS-CL-FOUND
               INITIALIZE WS-CL-E(WS-CL-FOUND)
               MOVE WS-E-CLASS TO WS-CL-CLASS(WS-CL-FOUND)
           END-IF
           IF WS-CL-FOUND = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WS-CL-FOUND TO WS-K
           ADD 1 TO WS-CL-TRADES(WS-K)
           IF TR-SIDE = 'B' OR TR-SIDE = 'BC'
               ADD 1 TO WS-CL-BUYS(WS-K)
               ADD WS-E-NET TO WS-CL-NET-BUY(WS-K)
           ELSE
               ADD 1 TO WS-CL-SELLS(WS-K)
               ADD WS-E-NET TO WS-CL-NET-SELL(WS-K)
           END-IF
           IF WS-E-STATUS = 'DIFF'
               ADD 1 TO WS-CL-DIFF(WS-K)
           END-IF
           ADD WS-E-PRIN TO WS-CL-PRIN(WS-K)
           ADD WS-E-COMM TO WS-CL-COMM(WS-K)
           ADD WS-E-SEC WS-E-TAF WS-E-OTHER TO WS-CL-FEES(WS-K)
           ADD WS-E-PRIN TO WS-T-PRIN
           ADD WS-E-NET TO WS-T-NET
           ADD WS-E-COMM TO WS-T-COMM
           ADD WS-E-SEC WS-E-TAF WS-E-OTHER TO WS-T-FEES
           ADD WS-E-AI TO WS-T-AI
           ADD WS-B-NET TO WS-T-BOOKED-NET.
      *----------------------------------------------------------------*
      * ENRICHMENT IMAGE: THE TRADE RECORD WITH THE DERIVED TRD VALUES *
      *----------------------------------------------------------------*
       8100-ENR-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'ENRICH'      TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO ENR-REC
           WRITE ENR-REC.
       8200-ENR-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'ENRICH'      TO FH-CTL-FILE-ID
           MOVE WS-ENR-CNT    TO FH-CTL-COUNT
           MOVE WS-ENR-HASH   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO ENR-REC
           WRITE ENR-REC.
       8300-ENR-WRITE.
           MOVE WC-TRADE-RECORD TO WS-WORK-REC
           MOVE WS-E-AVG    TO TR-AVG-PRICE
           MOVE WS-E-PRIN   TO TR-PRINCIPAL
           MOVE WS-E-AI     TO TR-ACCRUED-INT
           MOVE WS-E-COMM   TO TR-COMMISSION
           MOVE WS-E-SEC    TO TR-SEC-FEE
           MOVE WS-E-TAF    TO TR-TAF-FEE
           MOVE WS-E-OTHER  TO TR-OTHER-FEE
           MOVE WS-E-NET    TO TR-NET-AMOUNT
           MOVE WS-E-MULT   TO TR-PRICE-MULT
           IF WS-E-SCHED NOT = SPACES
               MOVE WS-E-SCHED TO TR-FEE-SCHED-ID
           END-IF
           IF WS-E-WAIVER NOT = SPACES
               MOVE WS-E-WAIVER TO TR-FEE-WAIVER-CD
           END-IF
           MOVE WS-E-DISCOUNT TO TR-FEE-DISCOUNT-AMT
           MOVE WS-E-SPLIT-N TO TR-ADV-SPLIT-CNT
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 4
               MOVE WS-E-SP-ADV(WS-J)    TO TR-ADV-ID(WS-J)
               MOVE WS-E-SP-ROLE(WS-J)   TO TR-ADV-ROLE(WS-J)
               MOVE WS-E-SP-PCT(WS-J)    TO TR-ADV-SPLIT-PCT(WS-J)
               MOVE WS-E-SP-CREDIT(WS-J) TO TR-ADV-CREDIT-AMT(WS-J)
           END-PERFORM
           WRITE ENR-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-ENR-CNT WS-WRITE-CNT
           ADD WS-E-NET TO WS-ENR-HASH
           MOVE WS-WORK-REC TO WC-TRADE-RECORD.
       8400-CXO-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'CXLOUT'      TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO CXO-REC
           WRITE CXO-REC
           PERFORM 9520-POST-HEADER.
       8500-CXO-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'CXLOUT'      TO FH-CTL-FILE-ID
           MOVE WS-CXO-CNT    TO FH-CTL-COUNT
           MOVE WS-CXO-HASH   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO CXO-REC
           WRITE CXO-REC
           PERFORM 9530-POST-TRAILER.
       8600-PUT-CTL.
           WRITE CTRL-REC
           ADD 1 TO WS-CTL-LINES.
       8610-CTL-PAGE.
           ADD 1 TO WS-CTL-PAGE
           MOVE 3 TO WS-CTL-LINES
           MOVE '1' TO CT-CC
           MOVE SPACES TO CT-TEXT
           STRING 'TERRAFORTUNA WEALTHCORE   TRD MULTI-ASSET '
                  'ENRICHMENT AND CANCEL/REBILL CONTROL'
                  DELIMITED BY SIZE INTO CT-TEXT
           MOVE WS-CTL-PAGE TO WS-E-CNT
           STRING 'PAGE ' WS-E-CNT(6:4)
               DELIMITED BY SIZE INTO CT-TEXT(110:10)
           PERFORM 8600-PUT-CTL
           MOVE ' ' TO CT-CC
           MOVE SPACES TO CT-TEXT
           STRING 'BUSINESS DATE ' RX-BUS-DATE '  RUN ' RX-RUN-ID
                  '  MODE ' WS-MODE
               DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE ALL '-' TO CT-TEXT
           PERFORM 8600-PUT-CTL.
      *----------------------------------------------------------------*
      * CONTROL REPORT                                                 *
      *----------------------------------------------------------------*
       8000-CONTROL-REPORT.
           PERFORM 8610-CTL-PAGE
           MOVE SPACES TO CT-TEXT
           STRING 'ENRICHMENT SUMMARY' DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'TRADES READ' TO WS-LBL
           MOVE WS-N-TRD TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'TRADES ENRICHED' TO WS-LBL
           MOVE WS-N-ENRICHED TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'MATCHED BOOKED VALUES' TO WS-LBL
           MOVE WS-N-MATCHED TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'DIFFER FROM BOOKED VALUES' TO WS-LBL
           MOVE WS-N-DIFF TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'NOT BOOKED (SKIPPED)' TO WS-LBL
           MOVE WS-N-NOTBOOKED TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'OUTSIDE ACCOUNT / DATE SELECTION' TO WS-LBL
           MOVE WS-N-OUTSCOPE TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'CANCELLED ORIGINALS' TO WS-LBL
           MOVE WS-N-CANCELLED TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'CANCEL RECORDS' TO WS-LBL
           MOVE WS-N-REVERSAL TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'MARKUP REVIEW FLAGS' TO WS-LBL
           MOVE WS-N-REVIEW TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'OTHER WARNINGS' TO WS-LBL
           MOVE WS-N-WARN TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'ODD LOT QUANTITIES (INFO)' TO WS-LBL
           MOVE WS-N-ODDLOT TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE SPACES TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'DIFFERENCES BY FIELD' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'AVERAGE PRICE' TO WS-LBL
           MOVE WS-N-DIFF-PX TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'PRINCIPAL' TO WS-LBL
           MOVE WS-N-DIFF-PRIN TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'ACCRUED INTEREST' TO WS-LBL
           MOVE WS-N-DIFF-AI TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'COMMISSION' TO WS-LBL
           MOVE WS-N-DIFF-COMM TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'REGULATORY / HANDLING FEES' TO WS-LBL
           MOVE WS-N-DIFF-FEES TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'NET AMOUNT' TO WS-LBL
           MOVE WS-N-DIFF-NET TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'SETTLE DATE' TO WS-LBL
           MOVE WS-N-DIFF-STL TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'ADVISOR SPLIT' TO WS-LBL
           MOVE WS-N-DIFF-SPLIT TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           PERFORM 8050-CTL-DETAIL
           PERFORM 8020-CTL-CLASS
           PERFORM 8030-CTL-TOTALS
           PERFORM 8040-CTL-CANCELS
           PERFORM 8060-CTL-ACCOUNTS
           PERFORM 8070-CTL-ADVISORS
           PERFORM 8080-CTL-SETTLEMENT
           PERFORM 8090-CTL-REQUESTS
           PERFORM 8100-CTL-CHARGES.
       8010-CTL-COUNT-LINE.
           MOVE SPACES TO CT-TEXT
           MOVE WS-LBL TO CT-TEXT(3:40)
           MOVE WS-LBL-CNT TO WS-E-CNT
           MOVE WS-E-CNT TO CT-TEXT(45:9)
           PERFORM 8600-PUT-CTL.
       8020-CTL-CLASS.
           MOVE SPACES TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'BY ASSET CLASS' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  CL  TRADES  BUYS SELLS DIFF'
                  '        PRINCIPAL        COMMISSION'
                  '             FEES'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-CL-N
               MOVE SPACES TO CT-TEXT
               MOVE WS-CL-CLASS(WS-K) TO CT-TEXT(3:2)
               MOVE WS-CL-TRADES(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO CT-TEXT(7:6)
               MOVE WS-CL-BUYS(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO CT-TEXT(14:6)
               MOVE WS-CL-SELLS(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO CT-TEXT(21:6)
               MOVE WS-CL-DIFF(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6(2:5) TO CT-TEXT(27:5)
               MOVE WS-CL-PRIN(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(33:19)
               MOVE WS-CL-COMM(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(53:19)
               MOVE WS-CL-FEES(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(73:19)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8030-CTL-TOTALS.
           MOVE SPACES TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'TOTALS (DERIVED)' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'PRINCIPAL' TO WS-LBL
           MOVE WS-T-PRIN TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE
           MOVE 'ACCRUED INTEREST' TO WS-LBL
           MOVE WS-T-AI TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE
           MOVE 'COMMISSION' TO WS-LBL
           MOVE WS-T-COMM TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE
           MOVE 'FEES' TO WS-LBL
           MOVE WS-T-FEES TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE
           MOVE 'NET AMOUNT DERIVED' TO WS-LBL
           MOVE WS-T-NET TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE
           MOVE 'NET AMOUNT BOOKED' TO WS-LBL
           MOVE WS-T-BOOKED-NET TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE
           COMPUTE WS-WORK-AMT = WS-T-NET - WS-T-BOOKED-NET
           MOVE 'NET DIFFERENCE' TO WS-LBL
           MOVE WS-WORK-AMT TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE
           IF WS-WORK-AMT NOT = 0 AND WS-N-DIFF = 0
               MOVE 'TRD-BR-037' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE 'CONTROL TOTALS' TO ER-RECORD-KEY
               MOVE WS-WORK-AMT TO WS-E-AMT
               MOVE WS-E-AMT TO ER-FIELD-VALUE
               MOVE 'NET TOTALS DIFFER WITHOUT TRADE DIFFERENCES'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       8035-CTL-AMT-LINE.
           MOVE SPACES TO CT-TEXT
           MOVE WS-LBL TO CT-TEXT(3:40)
           MOVE WS-LBL-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO CT-TEXT(45:19)
           PERFORM 8600-PUT-CTL.
       8040-CTL-CANCELS.
           MOVE SPACES TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'CANCEL / REBILL REQUESTS' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'REQUESTS READ' TO WS-LBL
           MOVE WS-N-REQ TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'CANCELS APPLIED' TO WS-LBL
           MOVE WS-N-CXL TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'REBILLS APPLIED' TO WS-LBL
           MOVE WS-N-REBILL TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'REQUESTS REJECTED' TO WS-LBL
           MOVE WS-N-REQREJ TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'STREET LEG TO ERROR ACCOUNT' TO WS-LBL
           MOVE WS-N-ERRACCT TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'NET OF CANCEL RECORDS' TO WS-LBL
           MOVE WS-T-CXL-NET TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE
           MOVE 'NET OF REBILL TRADES' TO WS-LBL
           MOVE WS-T-RB-NET TO WS-LBL-AMT
           PERFORM 8035-CTL-AMT-LINE.
      *----------------------------------------------------------------*
      * ONE LINE PER ENRICHED TRADE: BOOKED VS DERIVED NET, STATUS     *
      *----------------------------------------------------------------*
       8050-CTL-DETAIL.
           MOVE SPACES TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'ENRICHED TRADES' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  TRADE ID             ACCOUNT    CL S  '
                  '      QUANTITY       AVG PRICE'
                  '        NET BOOKED      NET DERIVED ST'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-DL-N
               IF WS-CTL-LINES > 55
                   PERFORM 8610-CTL-PAGE
               END-IF
               MOVE SPACES TO CT-TEXT
               MOVE WS-DL-ID(WS-K) TO CT-TEXT(3:20)
               MOVE WS-DL-ACCT(WS-K) TO CT-TEXT(24:10)
               MOVE WS-DL-CLASS(WS-K) TO CT-TEXT(35:2)
               MOVE WS-DL-SIDE(WS-K) TO CT-TEXT(38:2)
               MOVE WS-DL-QTY(WS-K) TO WS-E-QTYX
               MOVE WS-E-QTYX TO CT-TEXT(41:16)
               MOVE WS-DL-AVG(WS-K) TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO CT-TEXT(58:14)
               MOVE WS-DL-BNET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(73:18)
               MOVE WS-DL-ENET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(92:18)
               MOVE WS-DL-STATUS(WS-K) TO CT-TEXT(112:4)
               IF WS-DL-REV(WS-K) = 'C'
                   IF WS-DL-STATUS(WS-K) NOT = 'CANC'
                       MOVE 'CANC' TO CT-TEXT(117:4)
                   END-IF
               END-IF
               IF WS-DL-REV(WS-K) = 'R'
                   MOVE 'RBIL' TO CT-TEXT(117:4)
               END-IF
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       5300-DETAIL-ADD.
           IF WS-DL-N >= 5000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-DL-N
           MOVE WS-DL-N TO WS-K
           MOVE TR-TRADE-ID     TO WS-DL-ID(WS-K)
           MOVE TR-ACCOUNT-NO   TO WS-DL-ACCT(WS-K)
           MOVE WS-E-CLASS      TO WS-DL-CLASS(WS-K)
           MOVE TR-SIDE         TO WS-DL-SIDE(WS-K)
           MOVE WS-E-QTY        TO WS-DL-QTY(WS-K)
           MOVE WS-E-AVG        TO WS-DL-AVG(WS-K)
           MOVE WS-B-NET        TO WS-DL-BNET(WS-K)
           MOVE WS-E-NET        TO WS-DL-ENET(WS-K)
           MOVE WS-E-STATUS     TO WS-DL-STATUS(WS-K)
           MOVE TR-REVERSAL-IND TO WS-DL-REV(WS-K).
      *----------------------------------------------------------------*
      * CANCEL / REBILL REQUESTS                                       *
      *----------------------------------------------------------------*
       6000-CANCEL-REBILL.
           PERFORM 8400-CXO-HEADER
           IF WS-FS-CX = '00'
               PERFORM 6100-READ-REQUEST
               PERFORM UNTIL WS-CXL-EOF = 'Y'
                   PERFORM 6200-PROCESS-REQUEST
                   PERFORM 6100-READ-REQUEST
               END-PERFORM
           END-IF
           PERFORM 8500-CXO-TRAILER
           DISPLAY 'TRDB3000 REQUESTS ' WS-N-REQ ' CANCELS ' WS-N-CXL
                   ' REBILLS ' WS-N-REBILL ' REJECTED ' WS-N-REQREJ.
       6100-READ-REQUEST.
           READ CXL-FILE
               AT END MOVE 'Y' TO WS-CXL-EOF
               NOT AT END
                   IF CXL-IN(1:2) = 'HD' OR CXL-IN(1:2) = 'TL'
                       GO TO 6100-READ-REQUEST
                   END-IF
                   MOVE CXL-IN TO TRD-CANCEL-REQ-REC
                   ADD 1 TO WS-N-REQ WS-READ-CNT
           END-READ.
      *> RULE CTR-BR-020 MAKER TRD-OPS, CHECKER TRD-SUP, DIFFERENT USERS
       6200-PROCESS-REQUEST.
           MOVE 'Y' TO WS-OK
           MOVE SPACES TO WS-CX-ID WS-RB-ID
           MOVE 'REJ ' TO WS-RQ-RESULT
           MOVE CX-REQUEST-ID TO WS-REQ-ID
           IF CX-TYPE NOT = 'C' AND CX-TYPE NOT = 'R'
               MOVE 'CTR-BR-022' TO ER-RULE-ID
               MOVE 'UNKNOWN REQUEST TYPE' TO ER-MESSAGE
               PERFORM 6900-REJECT
           END-IF
           IF WS-OK = 'Y' AND
              (CX-MAKER-ROLE NOT = 'TRD-OPS' OR
               CX-CHECKER-ROLE NOT = 'TRD-SUP' OR
               CX-MAKER = CX-CHECKER OR CX-CHECKER = SPACES)
               MOVE 'CTR-BR-020' TO ER-RULE-ID
               MOVE 'MAKER-CHECKER VIOLATION - REQUEST NOT APPLIED'
                 TO ER-MESSAGE
               PERFORM 6900-REJECT
           END-IF
           IF WS-OK = 'Y' AND CX-REQUEST-DATE > RX-BUS-DATE
              AND CX-REQUEST-DATE NOT = 0
               MOVE 'CTR-BR-020' TO ER-RULE-ID
               MOVE 'REQUEST DATE AFTER BUSINESS DATE' TO ER-MESSAGE
               PERFORM 6900-REJECT
           END-IF
           IF WS-OK = 'Y'
               MOVE CX-TRADE-ID TO TRF-KEY
               READ TRD-FILE INTO WC-TRADE-RECORD
                   INVALID KEY
                       MOVE 'CTR-BR-021' TO ER-RULE-ID
                       MOVE 'TRADE TO CANCEL NOT FOUND' TO ER-MESSAGE
                       PERFORM 6900-REJECT
               END-READ
           END-IF
           IF WS-OK = 'Y'
               PERFORM 2110-BOOKED-STATUS
               IF WS-BOOKED NOT = 'Y' OR TR-CURR-STATUS = 'CX'
                  OR TR-REVERSAL-IND = 'C'
                   MOVE 'CTR-BR-021' TO ER-RULE-ID
                   MOVE 'TRADE NOT BOOKED OR ALREADY CANCELLED'
                     TO ER-MESSAGE
                   PERFORM 6900-REJECT
               END-IF
           END-IF
           IF WS-OK = 'Y' AND CX-TYPE = 'R'
               PERFORM 6600-VALIDATE-REBILL
           END-IF
           IF WS-OK = 'Y'
               PERFORM 6300-CANCEL-ORIGINAL
           END-IF
           IF WS-OK = 'Y' AND CX-TYPE = 'R'
               PERFORM 6700-REBILL
           END-IF
           IF WS-OK = 'Y'
               IF CX-TYPE = 'R'
                   MOVE 'RBIL' TO WS-RQ-RESULT
               ELSE
                   MOVE 'CANC' TO WS-RQ-RESULT
               END-IF
           END-IF
           PERFORM 6950-REQ-LOG.
       6900-REJECT.
           MOVE 'N' TO WS-OK
           MOVE 4 TO ER-SEVERITY
           MOVE WS-REQ-ID TO ER-RECORD-KEY
           DISPLAY 'TRDB3000 REQUEST ' WS-REQ-ID ' ' CX-TRADE-ID
                   ' REJECTED ' ER-RULE-ID
           PERFORM 9200-WRITE-REJECT
           ADD 1 TO WS-N-REQREJ.
      *----------------------------------------------------------------*
      * CANCEL THE ORIGINAL AND WRITE THE CANCEL RECORD                *
      *----------------------------------------------------------------*
       6300-CANCEL-ORIGINAL.
           MOVE WC-TRADE-RECORD TO WS-ORIG-REC
           MOVE 'N' TO WS-STREET-DONE
           IF TR-STL-STATUS = 'FL' OR TR-STL-STATUS = 'ST'
               MOVE 'Y' TO WS-STREET-DONE
           END-IF
           MOVE 'TRD' TO SP-STAGE
           MOVE 'CX'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 'CANCEL REJECTED BY STATE TABLE' TO ER-MESSAGE
               PERFORM 6900-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE TR-TRADE-ID TO TRF-KEY
           REWRITE TRF-REC FROM WC-TRADE-RECORD
           PERFORM 6400-NEXT-ID
           MOVE SPACES TO WS-RB-ID
           MOVE WS-ORIG-REC TO WC-TRADE-RECORD
           MOVE WS-CX-ID        TO TR-TRADE-ID
           MOVE CX-TRADE-ID     TO TR-ORIG-TRADE-ID
           MOVE 'C'             TO TR-REVERSAL-IND
           MOVE RX-BUS-DATE     TO TR-BUS-DATE
           MOVE RX-RUN-ID       TO TR-ORIGIN-RUN-ID
           MOVE SPACES          TO TR-CURR-STAGE TR-CURR-STATUS
           MOVE 0               TO TR-UPD-SEQ
           MOVE SPACES          TO TR-CONFIRM-NO TR-CONFIRM-STATUS
           INITIALIZE TR-STL-SECTION TR-POS-SECTION TR-CSH-SECTION
                      TR-GLX-SECTION TR-REC-SECTION
           MOVE 0 TO TR-PAYOUT-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
               INITIALIZE TR-PAYOUT(WS-I)
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
               INITIALIZE TR-AUDIT-TRAIL(WS-I)
           END-PERFORM
           MOVE 'TRD' TO SP-STAGE
           MOVE 'BK'  TO SP-NEW-STATUS
           PERFORM 9100-STAMP-RECORD
           MOVE TR-TRADE-ID TO TRF-KEY
           WRITE TRF-REC FROM WC-TRADE-RECORD
               INVALID KEY
                   MOVE 'CTR-BR-021' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE 'CANCEL TRADE ID ALREADY ON FILE'
                     TO ER-MESSAGE
                   PERFORM 6900-REJECT
                   EXIT PARAGRAPH
           END-WRITE
           WRITE CXO-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-CXO-CNT WS-WRITE-CNT WS-N-CXL
           ADD TR-NET-AMOUNT TO WS-CXO-HASH WS-T-CXL-NET
           MOVE WS-CX-ID TO WS-CANC-ID
           MOVE WC-TRADE-RECORD TO WS-CANC-REC
           PERFORM 6500-CANCEL-GL
           DISPLAY 'TRDB3000 ' CX-TRADE-ID ' CANCELLED BY ' WS-CX-ID
                   ' REQUEST ' WS-REQ-ID ' TYPE ' CX-TYPE
                   ' REASON ' CX-REASON-CD.
       6400-NEXT-ID.
           MOVE 'TRD'       TO SQP-APP
           MOVE 'CXLSEQ'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           MOVE SPACES TO WS-CX-ID
           STRING 'WC' RX-BUS-DATE 'TRD' SQP-VALUE(3:7)
               DELIMITED BY SIZE INTO WS-CX-ID.
      *> RULE CTR-BR-021 MIRROR JOURNAL / CTR-BR-023 ERROR ACCOUNT
       6500-CANCEL-GL.
           PERFORM 9500-INIT-POST
           MOVE 'TD'          TO GP-REC-TYPE
           MOVE TR-CAPACITY   TO GP-CAPACITY
           MOVE TR-ORIG-TRADE-ID TO GP-SOURCE-REF
           IF WS-STREET-DONE = 'Y'
               MOVE 'TRDCXLER' TO GP-EVENT
               ADD 1 TO WS-N-ERRACCT
           ELSE
               IF TR-SIDE = 'B' OR TR-SIDE = 'BC'
                   MOVE 'TRDBUY'  TO GP-EVENT
               ELSE
                   MOVE 'TRDSELL' TO GP-EVENT
               END-IF
               MOVE 'Y' TO GP-REVERSAL-IND
           END-IF
           PERFORM 9510-WRITE-POST.
      *----------------------------------------------------------------*
      * REBILL VALIDATION: AT LEAST ONE CORRECTION, CORRECTED ACCOUNT  *
      * EXISTS, QUANTITY AND PRICE POSITIVE, SIDE VALID                *
      *----------------------------------------------------------------*
       6600-VALIDATE-REBILL.
           IF CX-NEW-QTY = 0 AND CX-NEW-PRICE = 0
              AND CX-NEW-ACCOUNT = SPACES AND CX-NEW-SIDE = SPACES
               MOVE 'CTR-BR-022' TO ER-RULE-ID
               MOVE 'REBILL WITHOUT ANY CORRECTION' TO ER-MESSAGE
               PERFORM 6900-REJECT
               EXIT PARAGRAPH
           END-IF
           IF CX-NEW-QTY < 0 OR CX-NEW-PRICE < 0
               MOVE 'CTR-BR-022' TO ER-RULE-ID
               MOVE 'NEGATIVE CORRECTED QUANTITY OR PRICE'
                 TO ER-MESSAGE
               PERFORM 6900-REJECT
           END-IF
           IF CX-NEW-SIDE NOT = SPACES
              AND CX-NEW-SIDE NOT = 'B' AND CX-NEW-SIDE NOT = 'S'
              AND CX-NEW-SIDE NOT = 'SS' AND CX-NEW-SIDE NOT = 'BC'
               MOVE 'CTR-BR-022' TO ER-RULE-ID
               MOVE 'INVALID CORRECTED SIDE' TO ER-MESSAGE
               PERFORM 6900-REJECT
           END-IF
           IF CX-NEW-ACCOUNT NOT = SPACES
               MOVE 'N' TO WS-FOUND
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-ACCT-N
                   IF WA-ACCT(WS-I) = CX-NEW-ACCOUNT
                       MOVE 'Y' TO WS-FOUND
                       IF WA-STATUS(WS-I) = 'CLOSED'
                           MOVE 'N' TO WS-FOUND
                       END-IF
                   END-IF
               END-PERFORM
               IF WS-FOUND = 'N'
                   MOVE 'CTR-BR-022' TO ER-RULE-ID
                   MOVE CX-NEW-ACCOUNT TO ER-FIELD-VALUE
                   MOVE 'CORRECTED ACCOUNT NOT FOUND OR CLOSED'
                     TO ER-MESSAGE
                   PERFORM 6900-REJECT
               END-IF
           END-IF
           IF CX-NEW-QTY = TR-FILLED-QTY
              AND CX-NEW-PRICE = TR-AVG-PRICE
              AND (CX-NEW-ACCOUNT = SPACES
                   OR CX-NEW-ACCOUNT = TR-ACCOUNT-NO)
              AND (CX-NEW-SIDE = SPACES OR CX-NEW-SIDE = TR-SIDE)
               MOVE 'CTR-BR-022' TO ER-RULE-ID
               MOVE 'REBILL DOES NOT CHANGE THE TRADE' TO ER-MESSAGE
               PERFORM 6900-REJECT
           END-IF.
      *> RULE CTR-BR-022 REBILL = CANCEL + NEW TRADE, REVERSAL 'R',
      *  LINKED TO THE ORIGINAL, RE-ENRICHED AND RE-SPLIT
       6700-REBILL.
           PERFORM 6400-NEXT-ID
           MOVE WS-ORIG-REC TO WC-TRADE-RECORD
           MOVE WS-CX-ID    TO WS-RB-ID
           MOVE WS-RB-ID    TO TR-TRADE-ID
           MOVE CX-TRADE-ID TO TR-ORIG-TRADE-ID
           MOVE 'R'         TO TR-REVERSAL-IND
           MOVE RX-BUS-DATE TO TR-BUS-DATE
           MOVE RX-RUN-ID   TO TR-ORIGIN-RUN-ID
           MOVE SPACES      TO TR-CURR-STAGE TR-CURR-STATUS
           MOVE 0           TO TR-UPD-SEQ
           MOVE SPACES      TO TR-CONFIRM-NO TR-CONFIRM-STATUS
           INITIALIZE TR-STL-SECTION TR-POS-SECTION TR-CSH-SECTION
                      TR-GLX-SECTION TR-REC-SECTION
           MOVE 0 TO TR-PAYOUT-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
               INITIALIZE TR-PAYOUT(WS-I)
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
               INITIALIZE TR-AUDIT-TRAIL(WS-I)
           END-PERFORM
           PERFORM 6710-APPLY-CORRECTIONS
           PERFORM 6720-REENRICH-REBILL
           MOVE 'TRD' TO SP-STAGE
           MOVE 'BK'  TO SP-NEW-STATUS
           PERFORM 9100-STAMP-RECORD
           MOVE TR-TRADE-ID TO TRF-KEY
           WRITE TRF-REC FROM WC-TRADE-RECORD
               INVALID KEY
                   MOVE 'CTR-BR-022' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE 'REBILL TRADE ID ALREADY ON FILE'
                     TO ER-MESSAGE
                   PERFORM 6900-REJECT
                   EXIT PARAGRAPH
           END-WRITE
           WRITE CXO-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-CXO-CNT WS-WRITE-CNT WS-N-REBILL
           ADD TR-NET-AMOUNT TO WS-CXO-HASH WS-T-RB-NET
           PERFORM 6800-REBILL-GL
           PERFORM 6960-REBILL-DELTA
           DISPLAY 'TRDB3000 ' CX-TRADE-ID ' REBILLED AS ' WS-RB-ID
                   ' QTY ' TR-FILLED-QTY ' PRICE ' TR-AVG-PRICE
                   ' NET ' TR-NET-AMOUNT.
       6710-APPLY-CORRECTIONS.
           IF CX-NEW-QTY > 0
               MOVE CX-NEW-QTY TO TR-FILLED-QTY TR-ORDER-QTY
           END-IF
           IF CX-NEW-PRICE > 0
               MOVE CX-NEW-PRICE TO TR-AVG-PRICE
           END-IF
           IF CX-NEW-QTY > 0 OR CX-NEW-PRICE > 0
      *        THE CORRECTED TRADE IS TREATED AS ONE EXECUTION
               MOVE 1 TO TR-EXEC-CNT
               MOVE TR-FILLED-QTY TO TR-EXEC-QTY(1)
               MOVE TR-AVG-PRICE  TO TR-EXEC-PRICE(1)
               PERFORM VARYING WS-I FROM 2 BY 1 UNTIL WS-I > 10
                   MOVE 0 TO TR-EXEC-QTY(WS-I) TR-EXEC-PRICE(WS-I)
               END-PERFORM
           END-IF
           IF CX-NEW-SIDE NOT = SPACES
               MOVE CX-NEW-SIDE TO TR-SIDE
           END-IF
           IF CX-NEW-ACCOUNT NOT = SPACES
              AND CX-NEW-ACCOUNT NOT = TR-ACCOUNT-NO
               MOVE CX-NEW-ACCOUNT TO TR-ACCOUNT-NO
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-ACCT-N
                   IF WA-ACCT(WS-I) = TR-ACCOUNT-NO
                       MOVE WA-CLIENT(WS-I) TO TR-CLIENT-ID
                       MOVE WA-HH(WS-I)     TO TR-HOUSEHOLD-ID
                       MOVE WA-TYPE(WS-I)   TO TR-ACCT-TYPE
                   END-IF
               END-PERFORM
           END-IF.
       6720-REENRICH-REBILL.
           INITIALIZE WS-ENR
           MOVE 0 TO WS-AI WS-SI WS-BI WS-CI WS-PI
           PERFORM 2300-FIND-REFERENCES
           PERFORM 2400-ASSET-PROFILE
           PERFORM 2500-AVERAGE-PRICE
           PERFORM 2700-SETTLE-DATE
           PERFORM 2600-PRINCIPAL
           PERFORM 2800-ACCRUED-INTEREST
           PERFORM 3000-COMMISSION
           PERFORM 3100-DISCOUNTS
           PERFORM 3200-REG-FEES
           PERFORM 3300-HANDLING
           PERFORM 3400-MARKUP
           PERFORM 3500-NET-AMOUNT
           PERFORM 3700-SPLITS
           MOVE WS-E-AVG    TO TR-AVG-PRICE
           MOVE WS-E-PRIN   TO TR-PRINCIPAL
           MOVE WS-E-AI     TO TR-ACCRUED-INT
           MOVE WS-E-COMM   TO TR-COMMISSION
           MOVE WS-E-SEC    TO TR-SEC-FEE
           MOVE WS-E-TAF    TO TR-TAF-FEE
           MOVE WS-E-OTHER  TO TR-OTHER-FEE
           MOVE WS-E-NET    TO TR-NET-AMOUNT
           MOVE WS-E-MULT   TO TR-PRICE-MULT
           MOVE WS-E-SETTLE TO TR-SETTLE-DATE
           MOVE WS-E-DISCOUNT TO TR-FEE-DISCOUNT-AMT
           MOVE WS-E-SPLIT-N TO TR-ADV-SPLIT-CNT
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 4
               MOVE WS-E-SP-ADV(WS-J)    TO TR-ADV-ID(WS-J)
               MOVE WS-E-SP-ROLE(WS-J)   TO TR-ADV-ROLE(WS-J)
               MOVE WS-E-SP-PCT(WS-J)    TO TR-ADV-SPLIT-PCT(WS-J)
               MOVE WS-E-SP-CREDIT(WS-J) TO TR-ADV-CREDIT-AMT(WS-J)
           END-PERFORM.
      *----------------------------------------------------------------*
      * REBILL GL: THE NEW TRADE POSTS AS A NORMAL TRADE-DATE JOURNAL  *
      *----------------------------------------------------------------*
       6800-REBILL-GL.
           PERFORM 9500-INIT-POST
           MOVE 'TD'        TO GP-REC-TYPE
           MOVE TR-CAPACITY TO GP-CAPACITY
           MOVE CX-TRADE-ID TO GP-SOURCE-REF
           IF TR-SIDE = 'B' OR TR-SIDE = 'BC'
               MOVE 'TRDBUY'  TO GP-EVENT
           ELSE
               MOVE 'TRDSELL' TO GP-EVENT
           END-IF
           PERFORM 9510-WRITE-POST.
      *----------------------------------------------------------------*
      * ACCOUNT SUMMARY: ENRICHED TRADES, BUYS, SELLS, NET CASH EFFECT *
      * PER ACCOUNT (BUYS ARE CASH OUT, SELLS CASH IN).                *
      *----------------------------------------------------------------*
       5400-ACCOUNT-ADD.
           MOVE 0 TO WS-AC-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-AC-N
               IF WS-AC-ACCT(WS-K) = TR-ACCOUNT-NO
                   MOVE WS-K TO WS-AC-FOUND
               END-IF
           END-PERFORM
           IF WS-AC-FOUND = 0 AND WS-AC-N < 2000
               ADD 1 TO WS-AC-N
               MOVE WS-AC-N TO WS-AC-FOUND
               INITIALIZE WS-AC-E(WS-AC-FOUND)
               MOVE TR-ACCOUNT-NO TO WS-AC-ACCT(WS-AC-FOUND)
               MOVE TR-ACCT-TYPE  TO WS-AC-TYPE(WS-AC-FOUND)
               IF WS-AI > 0
                   MOVE WA-HH(WS-AI)  TO WS-AC-HH(WS-AC-FOUND)
                   MOVE WA-REP(WS-AI) TO WS-AC-REP(WS-AC-FOUND)
               END-IF
           END-IF
           IF WS-AC-FOUND = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WS-AC-FOUND TO WS-K
           ADD 1 TO WS-AC-TRADES(WS-K)
           IF TR-CURR-STATUS = 'CX' OR TR-REVERSAL-IND = 'C'
               ADD 1 TO WS-AC-CXL(WS-K)
               EXIT PARAGRAPH
           END-IF
           IF TR-SIDE = 'B' OR TR-SIDE = 'BC'
               ADD 1 TO WS-AC-BUYS(WS-K)
               SUBTRACT WS-E-NET FROM WS-AC-CASH(WS-K)
           ELSE
               ADD 1 TO WS-AC-SELLS(WS-K)
               ADD WS-E-NET TO WS-AC-CASH(WS-K)
           END-IF
           ADD WS-E-PRIN TO WS-AC-PRIN(WS-K)
           ADD WS-E-COMM TO WS-AC-COMM(WS-K)
           ADD WS-E-SEC WS-E-TAF WS-E-OTHER TO WS-AC-FEES(WS-K)
           IF WS-E-STATUS = 'DIFF'
               ADD 1 TO WS-AC-DIFF(WS-K)
           END-IF.
       5500-ADVISOR-ADD.
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-E-SPLIT-N
               IF WS-E-SP-ADV(WS-J) NOT = SPACES
                   PERFORM 5510-ADVISOR-LEG
               END-IF
           END-PERFORM.
       5510-ADVISOR-LEG.
           MOVE 0 TO WS-AD-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-AD-N
               IF WS-AD-ADV(WS-K) = WS-E-SP-ADV(WS-J)
                   MOVE WS-K TO WS-AD-FOUND
               END-IF
           END-PERFORM
           IF WS-AD-FOUND = 0 AND WS-AD-N < 1000
               ADD 1 TO WS-AD-N
               MOVE WS-AD-N TO WS-AD-FOUND
               INITIALIZE WS-AD-E(WS-AD-FOUND)
               MOVE WS-E-SP-ADV(WS-J) TO WS-AD-ADV(WS-AD-FOUND)
           END-IF
           IF WS-AD-FOUND = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WS-AD-FOUND TO WS-K
           ADD 1 TO WS-AD-LEGS(WS-K)
           ADD WS-E-SP-CREDIT(WS-J) TO WS-AD-CREDIT(WS-K)
           ADD WS-E-COMM TO WS-AD-COMM(WS-K)
           IF WS-E-SP-ROLE(WS-J) = 'P'
               ADD 1 TO WS-AD-PRIMARY(WS-K)
           END-IF
           IF WS-E-SP-POOL(WS-J) = 'Y'
               ADD 1 TO WS-AD-POOL(WS-K)
           END-IF
           IF TR-REVERSAL-IND = 'C'
               SUBTRACT WS-E-SP-CREDIT(WS-J) FROM WS-AD-CLAW(WS-K)
           END-IF.
      *----------------------------------------------------------------*
      * SETTLEMENT PROFILE: METHOD EXPECTED BY ASSET FAMILY AND THE    *
      * SETTLEMENT CALENDAR, PLUS FAIL AND BUY-IN STATE.               *
      *----------------------------------------------------------------*
       5600-SETTLEMENT-PROFILE.
           MOVE SPACES TO WS-E-METHOD
           EVALUATE WS-E-FAMILY
               WHEN 'DEBT'
                   IF WS-E-CLASS = 'TS'
                       MOVE 'FED' TO WS-E-METHOD
                   ELSE
                       MOVE 'DVP' TO WS-E-METHOD
                   END-IF
               WHEN 'FUND'
                   MOVE 'FUND' TO WS-E-METHOD
               WHEN 'OPTN'
                   MOVE 'OCC' TO WS-E-METHOD
               WHEN OTHER
                   MOVE 'CNS' TO WS-E-METHOD
                   IF WS-SI > 0 AND WS-SEC-CNS(WS-SI) = 'N'
                       MOVE 'TFT' TO WS-E-METHOD
                   END-IF
           END-EVALUATE
           IF TR-SETTLE-METHOD NOT = SPACES
              AND TR-SETTLE-METHOD NOT = WS-E-METHOD
              AND TR-REVERSAL-IND NOT = 'C'
               ADD 1 TO WS-N-METHOD
           END-IF
           EVALUATE TR-STL-STATUS
               WHEN 'ST'
                   ADD 1 TO WS-N-SETTLED
               WHEN 'FD'
                   ADD 1 TO WS-N-FAILED
               WHEN 'BI'
                   ADD 1 TO WS-N-BUYIN
               WHEN OTHER
                   ADD 1 TO WS-N-PENDING
           END-EVALUATE.
      *----------------------------------------------------------------*
      * LIFECYCLE STATUS COUNTS OF THE ENRICHED TRADES                 *
      *----------------------------------------------------------------*
       5700-STATUS-ADD.
           MOVE 0 TO WS-ST-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-ST-N
               IF WS-ST-CODE(WS-K) = TR-CURR-STATUS
                   MOVE WS-K TO WS-ST-FOUND
               END-IF
           END-PERFORM
           IF WS-ST-FOUND = 0 AND WS-ST-N < 30
               ADD 1 TO WS-ST-N
               INITIALIZE WS-ST-E(WS-ST-N)
               MOVE TR-CURR-STATUS TO WS-ST-CODE(WS-ST-N)
               MOVE WS-ST-N TO WS-ST-FOUND
           END-IF
           IF WS-ST-FOUND > 0
               ADD 1 TO WS-ST-CNT(WS-ST-FOUND)
               ADD WS-E-NET TO WS-ST-NET(WS-ST-FOUND)
           END-IF.
      *----------------------------------------------------------------*
      * ACCOUNT SUMMARY ON THE CONTROL REPORT                          *
      *----------------------------------------------------------------*
       8060-CTL-ACCOUNTS.
           PERFORM 8620-CTL-SPACE
           IF WS-CTL-LINES > 50
               PERFORM 8610-CTL-PAGE
           END-IF
           MOVE 'BY ACCOUNT' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  ACCOUNT    TY HOUSEHOLD  REP      TRD BUY SEL '
                  'DIFF CXL     PRINCIPAL       COMMISSION'
                  '      NET CASH'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 0 TO WS-AC-CASH-TOT
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-AC-N
               PERFORM 8630-CTL-PAGE-CHECK
               MOVE SPACES TO CT-TEXT
               MOVE WS-AC-ACCT(WS-K) TO CT-TEXT(3:10)
               MOVE WS-AC-TYPE(WS-K) TO CT-TEXT(14:2)
               MOVE WS-AC-HH(WS-K) TO CT-TEXT(17:10)
               MOVE WS-AC-REP(WS-K) TO CT-TEXT(28:8)
               MOVE WS-AC-TRADES(WS-K) TO WS-E-CNT4
               MOVE WS-E-CNT4 TO CT-TEXT(36:4)
               MOVE WS-AC-BUYS(WS-K) TO WS-E-CNT4
               MOVE WS-E-CNT4 TO CT-TEXT(40:4)
               MOVE WS-AC-SELLS(WS-K) TO WS-E-CNT4
               MOVE WS-E-CNT4 TO CT-TEXT(44:4)
               MOVE WS-AC-DIFF(WS-K) TO WS-E-CNT4
               MOVE WS-E-CNT4 TO CT-TEXT(49:4)
               MOVE WS-AC-CXL(WS-K) TO WS-E-CNT4
               MOVE WS-E-CNT4 TO CT-TEXT(53:4)
               MOVE WS-AC-PRIN(WS-K) TO WS-E-AMT7
               MOVE WS-E-AMT7 TO CT-TEXT(57:16)
               MOVE WS-AC-COMM(WS-K) TO WS-E-AMT6
               MOVE WS-E-AMT6 TO CT-TEXT(74:14)
               MOVE WS-AC-CASH(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(89:19)
               PERFORM 8600-PUT-CTL
               ADD WS-AC-CASH(WS-K) TO WS-AC-CASH-TOT
           END-PERFORM
           MOVE SPACES TO CT-TEXT
           MOVE 'ACCOUNTS' TO CT-TEXT(3:10)
           MOVE WS-AC-N TO WS-E-CNT
           MOVE WS-E-CNT TO CT-TEXT(14:9)
           MOVE 'NET CASH EFFECT' TO CT-TEXT(60:16)
           MOVE WS-AC-CASH-TOT TO WS-E-AMT
           MOVE WS-E-AMT TO CT-TEXT(89:19)
           PERFORM 8600-PUT-CTL.
      *----------------------------------------------------------------*
      * ADVISOR CREDIT SUMMARY                                         *
      *----------------------------------------------------------------*
       8070-CTL-ADVISORS.
           PERFORM 8620-CTL-SPACE
           MOVE 'ADVISOR SPLIT CREDITS (DERIVED)' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  ADVISOR   LEGS PRIMARY POOL'
                  '          CREDIT      CLAWBACK ON CANCELS'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 0 TO WS-AD-TOTAL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-AD-N
               MOVE SPACES TO CT-TEXT
               MOVE WS-AD-ADV(WS-K) TO CT-TEXT(3:8)
               MOVE WS-AD-LEGS(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO CT-TEXT(12:6)
               MOVE WS-AD-PRIMARY(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO CT-TEXT(20:6)
               MOVE WS-AD-POOL(WS-K) TO WS-E-CNT4
               MOVE WS-E-CNT4 TO CT-TEXT(27:4)
               MOVE WS-AD-CREDIT(WS-K) TO WS-E-AMT6
               MOVE WS-E-AMT6 TO CT-TEXT(35:14)
               MOVE WS-AD-CLAW(WS-K) TO WS-E-AMT6
               MOVE WS-E-AMT6 TO CT-TEXT(52:14)
               PERFORM 8600-PUT-CTL
               ADD WS-AD-CREDIT(WS-K) TO WS-AD-TOTAL
           END-PERFORM
           MOVE SPACES TO CT-TEXT
           MOVE 'TOTAL CREDITS' TO CT-TEXT(3:14)
           MOVE WS-AD-TOTAL TO WS-E-AMT6
           MOVE WS-E-AMT6 TO CT-TEXT(35:14)
           MOVE 'COMMISSION DERIVED' TO CT-TEXT(52:18)
           MOVE WS-T-COMM TO WS-E-AMT6
           MOVE WS-E-AMT6 TO CT-TEXT(71:14)
           PERFORM 8600-PUT-CTL
           COMPUTE WS-WORK-AMT = WS-AD-TOTAL - WS-T-COMM
           IF WS-WORK-AMT NOT = 0
               MOVE 'TRD-BR-041' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE 'ADVISOR CREDITS' TO ER-RECORD-KEY
               MOVE WS-WORK-AMT TO WS-E-AMT
               MOVE WS-E-AMT TO ER-FIELD-VALUE
               MOVE 'SPLIT CREDITS DO NOT SUM TO COMMISSION'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
      *----------------------------------------------------------------*
      * SETTLEMENT AND LIFECYCLE STATUS                                *
      *----------------------------------------------------------------*
       8080-CTL-SETTLEMENT.
           PERFORM 8620-CTL-SPACE
           MOVE 'SETTLEMENT STATE OF ENRICHED TRADES' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'SETTLED' TO WS-LBL
           MOVE WS-N-SETTLED TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'FAILED' TO WS-LBL
           MOVE WS-N-FAILED TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'BOUGHT IN / SOLD OUT' TO WS-LBL
           MOVE WS-N-BUYIN TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'PENDING SETTLEMENT' TO WS-LBL
           MOVE WS-N-PENDING TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'SETTLE METHOD DIFFERS FROM ASSET PROFILE' TO WS-LBL
           MOVE WS-N-METHOD TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           PERFORM 8620-CTL-SPACE
           MOVE 'LIFECYCLE STATUS' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-ST-N
               MOVE SPACES TO CT-TEXT
               MOVE WS-ST-CODE(WS-K) TO CT-TEXT(3:2)
               PERFORM 8085-STATUS-TEXT
               MOVE WS-ST-CNT(WS-K) TO WS-E-CNT
               MOVE WS-E-CNT TO CT-TEXT(45:9)
               MOVE WS-ST-NET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(56:19)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8085-STATUS-TEXT.
           EVALUATE WS-ST-CODE(WS-K)
               WHEN 'BK'
                   MOVE 'BOOKED' TO CT-TEXT(7:30)
               WHEN 'CF'
                   MOVE 'CONFIRM GENERATED' TO CT-TEXT(7:30)
               WHEN 'IS'
                   MOVE 'SETTLEMENT INSTRUCTED' TO CT-TEXT(7:30)
               WHEN 'ST'
                   MOVE 'SETTLED' TO CT-TEXT(7:30)
               WHEN 'FD'
                   MOVE 'FAILED' TO CT-TEXT(7:30)
               WHEN 'BI'
                   MOVE 'BOUGHT IN / SOLD OUT' TO CT-TEXT(7:30)
               WHEN 'LO'
                   MOVE 'LOT OPENED' TO CT-TEXT(7:30)
               WHEN 'LR'
                   MOVE 'LOT RELIEVED' TO CT-TEXT(7:30)
               WHEN 'LI'
                   MOVE 'LOT REINSTATED' TO CT-TEXT(7:30)
               WHEN 'CM'
                   MOVE 'CASH MOVED' TO CT-TEXT(7:30)
               WHEN 'JP'
                   MOVE 'JOURNAL POSTED' TO CT-TEXT(7:30)
               WHEN 'FA'
                   MOVE 'FEE APPLIED' TO CT-TEXT(7:30)
               WHEN 'PA'
                   MOVE 'PAYOUT ACCRUED' TO CT-TEXT(7:30)
               WHEN 'MT'
                   MOVE 'RECONCILED MATCHED' TO CT-TEXT(7:30)
               WHEN 'BR'
                   MOVE 'RECONCILIATION BREAK' TO CT-TEXT(7:30)
               WHEN 'CL'
                   MOVE 'LIFECYCLE CLOSED' TO CT-TEXT(7:30)
               WHEN 'CX'
                   MOVE 'CANCELLED' TO CT-TEXT(7:30)
               WHEN OTHER
                   MOVE 'OTHER' TO CT-TEXT(7:30)
           END-EVALUATE.
       8620-CTL-SPACE.
           MOVE SPACES TO CT-TEXT
           PERFORM 8600-PUT-CTL.
       8630-CTL-PAGE-CHECK.
           IF WS-CTL-LINES > 55
               PERFORM 8610-CTL-PAGE
           END-IF.
      *----------------------------------------------------------------*
      * CLIENT AND ACCOUNT PROFILE CHECKS                              *
      *----------------------------------------------------------------*
       4100-PROFILE-CHECKS.
           PERFORM 4110-CLIENT-CHECK
           PERFORM 4120-CAPACITY-CHECK
           PERFORM 4130-ORDER-CHECK
           PERFORM 4140-EXECUTION-CHECK
           PERFORM 4150-CURRENCY-CHECK
           PERFORM 4160-ADVISOR-CHECK
           PERFORM 4170-DATE-CHECK.
       4110-CLIENT-CHECK.
           IF WS-CI = 0
               IF WS-AI > 0 AND WA-TYPE(WS-AI) NOT = 'HO'
                   PERFORM 4115-CLIENT-WARN
                   MOVE 'CLIENT OF THE ACCOUNT NOT ON CLIENT MASTER'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
               EXIT PARAGRAPH
           END-IF
           IF WC-STATUS(WS-CI) = 'CLOSED'
               PERFORM 4115-CLIENT-WARN
               MOVE 'TRADE FOR A CLOSED CLIENT' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WC-WATCH(WS-CI) = 'TM' OR WC-WATCH(WS-CI) = 'TR'
               PERFORM 4115-CLIENT-WARN
               MOVE WC-WATCH(WS-CI) TO ER-FIELD-VALUE
               MOVE 'CLIENT HAS A WATCH LIST MATCH - REVIEW'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WS-AI > 0 AND WA-NRA(WS-AI) = 'Y'
              AND WC-RESIDENCE(WS-CI) = 'US'
               PERFORM 4115-CLIENT-WARN
               MOVE 'NRA FLAG WITH US RESIDENCE - REVIEW'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WC-PEP(WS-CI) = 'Y'
               ADD 1 TO WS-N-PEP
           END-IF
           IF WC-RISK(WS-CI) = 'HIGH'
               ADD 1 TO WS-N-HIGHRISK
           END-IF.
       4115-CLIENT-WARN.
           MOVE 'CLI-BR-030' TO ER-RULE-ID
           MOVE 4 TO ER-SEVERITY
           MOVE TR-TRADE-ID TO ER-RECORD-KEY
           MOVE 'TR-CLIENT-ID' TO ER-FIELD-NAME
           MOVE TR-CLIENT-ID TO ER-FIELD-VALUE
           ADD 1 TO WS-N-WARN.
      *----------------------------------------------------------------*
      * CAPACITY: A PRINCIPAL TRADE (P/R) IN AN AGENCY-ONLY PRODUCT OR *
      * AN UNKNOWN CAPACITY CODE.                                      *
      *----------------------------------------------------------------*
       4120-CAPACITY-CHECK.
           EVALUATE TR-CAPACITY
               WHEN 'A'
                   ADD 1 TO WS-N-AGENT
               WHEN 'P'
                   ADD 1 TO WS-N-PRINCIPAL
               WHEN 'R'
                   ADD 1 TO WS-N-RISKLESS
               WHEN OTHER
                   MOVE 'TRD-BR-050' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'TR-CAPACITY' TO ER-FIELD-NAME
                   MOVE TR-CAPACITY TO ER-FIELD-VALUE
                   MOVE 'UNKNOWN CAPACITY CODE' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-N-WARN
           END-EVALUATE
           IF (TR-CAPACITY = 'P' OR TR-CAPACITY = 'R')
              AND WS-E-FAMILY = 'FUND'
               MOVE 'TRD-BR-035' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'MUTUAL FUND TRADED AS PRINCIPAL - REVIEW'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF TR-SOLICITED-IND NOT = 'Y' AND TR-SOLICITED-IND NOT = 'N'
               ADD 1 TO WS-N-SOLUNK
           END-IF
           IF TR-SOLICITED-IND = 'N'
               ADD 1 TO WS-N-UNSOL
           END-IF.
      *----------------------------------------------------------------*
      * ORDER CONSISTENCY: FILLED QUANTITY NOT ABOVE ORDER QUANTITY,   *
      * ORDER DATE NOT AFTER TRADE DATE, SUITABILITY NOT FAILED.       *
      *----------------------------------------------------------------*
       4130-ORDER-CHECK.
           IF TR-ORDER-QTY > 0 AND TR-FILLED-QTY > TR-ORDER-QTY
              AND TR-REVERSAL-IND = 'N'
               MOVE 'TRD-BR-001' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'TR-FILLED-QTY' TO ER-FIELD-NAME
               MOVE TR-FILLED-QTY TO WS-E-QTYX
               MOVE WS-E-QTYX TO ER-FIELD-VALUE
               MOVE 'FILLED QUANTITY EXCEEDS ORDER QUANTITY'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF TR-ORDER-QTY > TR-FILLED-QTY AND TR-FILLED-QTY > 0
               ADD 1 TO WS-N-PARTIAL
           END-IF
           IF TR-ORDER-DATE > 0 AND TR-TRADE-DATE > 0
              AND TR-ORDER-DATE > TR-TRADE-DATE
              AND TR-REVERSAL-IND = 'N'
               MOVE 'TRD-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'ORDER DATE AFTER TRADE DATE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF TR-SUIT-RESULT = 'FA'
               MOVE 'ORD-BR-010' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'BOOKED TRADE WITH FAILED SUITABILITY'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF TR-AML-RESULT = 'RJ' OR TR-AML-RESULT = 'HD'
               MOVE 'CLI-BR-040' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE TR-AML-RESULT TO ER-FIELD-VALUE
               MOVE 'BOOKED TRADE WITH AML HOLD OR REJECT'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF.
      *----------------------------------------------------------------*
      * EXECUTION CHECKS: COUNT, PRICES POSITIVE, VENUE PRESENT,       *
      * EXECUTION TIMES WITHIN THE TRADING DAY, PRICE RANGE.           *
      *----------------------------------------------------------------*
       4140-EXECUTION-CHECK.
           MOVE 0 TO WS-EX-MIN WS-EX-MAX WS-EX-N
           IF TR-EXEC-CNT = 0
               MOVE 'TRD-BR-010' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'BOOKED TRADE WITHOUT EXECUTIONS' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
               EXIT PARAGRAPH
           END-IF
           IF TR-EXEC-CNT > 10
               MOVE 'TRD-BR-010' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE TR-EXEC-CNT TO ER-FIELD-VALUE
               MOVE 'EXECUTION COUNT ABOVE 10 - ONLY 10 STORED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > TR-EXEC-CNT OR WS-I > 10
               ADD 1 TO WS-EX-N
               IF TR-EXEC-PRICE(WS-I) <= 0 OR TR-EXEC-QTY(WS-I) <= 0
                   MOVE 'TRD-BR-010' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'EXECUTION WITH ZERO QUANTITY OR PRICE'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-N-WARN
               END-IF
               IF TR-EXEC-PRICE(WS-I) > 0
                   IF WS-EX-MIN = 0 OR TR-EXEC-PRICE(WS-I) < WS-EX-MIN
                       MOVE TR-EXEC-PRICE(WS-I) TO WS-EX-MIN
                   END-IF
                   IF TR-EXEC-PRICE(WS-I) > WS-EX-MAX
                       MOVE TR-EXEC-PRICE(WS-I) TO WS-EX-MAX
                   END-IF
               END-IF
      *> RULE TRD-BR-003 EXECUTIONS AFTER 16:00 ARE LATE / AS-OF
               IF TR-EXEC-TIME(WS-I) > 160000000
                   ADD 1 TO WS-N-LATE
               END-IF
           END-PERFORM
           IF WS-EX-MIN > 0
               COMPUTE WS-EX-RANGE ROUNDED =
                   (WS-EX-MAX - WS-EX-MIN) / WS-EX-MIN * 100
               IF WS-EX-RANGE > 5
                   MOVE 'TRD-BR-010' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE WS-EX-RANGE TO WS-E-PCT
                   MOVE WS-E-PCT TO ER-FIELD-VALUE
                   MOVE 'EXECUTION PRICES SPAN MORE THAN 5 PERCENT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   ADD 1 TO WS-N-WARN
               END-IF
           END-IF
           IF TR-EXEC-CNT > 1
               ADD 1 TO WS-N-MULTIEXEC
           END-IF.
       4150-CURRENCY-CHECK.
           IF WS-SI > 0
              AND WS-SEC-CURRENCY(WS-SI) NOT = 'USD'
              AND WS-SEC-CURRENCY(WS-SI) NOT = SPACES
               MOVE 'REF-BR-006' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE WS-SEC-CURRENCY(WS-SI) TO ER-FIELD-VALUE
               MOVE 'NON USD SECURITY - FX CONVERSION REQUIRED'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF.
       4160-ADVISOR-CHECK.
           IF WS-AI = 0
               EXIT PARAGRAPH
           END-IF
           IF WA-ADV(WS-AI) = SPACES AND WA-TYPE(WS-AI) NOT = 'HO'
               MOVE 'ADV-BR-001' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'ACCOUNT WITHOUT A PRIMARY ADVISOR' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF WS-E-SPLIT-N > 0
              AND WS-E-SP-ADV(WS-PRIM) NOT = WA-ADV(WS-AI)
              AND WS-LI > 0
               ADD 1 TO WS-N-SPLITDIFF
           END-IF.
      *----------------------------------------------------------------*
      * DATES: TRADE DATE NOT AFTER BUSINESS DATE; AS-OF TRADES;       *
      * CROSS-PERIOD CANCELS (CTR-BR-024).                             *
      *----------------------------------------------------------------*
       4170-DATE-CHECK.
           IF TR-TRADE-DATE > RX-BUS-DATE
               MOVE 'TRD-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE TR-TRADE-DATE TO ER-FIELD-VALUE
               MOVE 'TRADE DATE AFTER BUSINESS DATE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               ADD 1 TO WS-N-WARN
           END-IF
           IF TR-BUS-DATE > TR-TRADE-DATE AND TR-REVERSAL-IND = 'N'
               ADD 1 TO WS-N-ASOF
           END-IF
           IF TR-REVERSAL-IND = 'C'
              AND TR-TRADE-DATE(1:6) NOT = RX-BUS-DATE(1:6)
               ADD 1 TO WS-N-XPERIOD
           END-IF
           IF TR-ORDER-DATE > 0 AND TR-ORDER-DATE < TR-TRADE-DATE
               ADD 1 TO WS-N-MULTIDAY
           END-IF.
      *----------------------------------------------------------------*
      * REQUEST LOG: EVERY CANCEL / REBILL REQUEST WITH ITS OUTCOME    *
      *----------------------------------------------------------------*
       6950-REQ-LOG.
           IF WS-RQ-N >= 2000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-RQ-N
           MOVE WS-RQ-N TO WS-K
           INITIALIZE WS-RQ-E(WS-K)
           MOVE CX-REQUEST-ID TO WS-RQ-ID(WS-K)
           MOVE CX-TRADE-ID   TO WS-RQ-TRADE(WS-K)
           MOVE CX-TYPE       TO WS-RQ-TYPE(WS-K)
           MOVE CX-MAKER      TO WS-RQ-MAKER(WS-K)
           MOVE CX-CHECKER    TO WS-RQ-CHECKER(WS-K)
           MOVE CX-REASON-CD  TO WS-RQ-REASON(WS-K)
           MOVE WS-RQ-RESULT  TO WS-RQ-STATUS(WS-K)
           MOVE WS-CANC-ID    TO WS-RQ-CXID(WS-K)
           MOVE WS-RB-ID      TO WS-RQ-RBID(WS-K)
           IF CX-TYPE = 'R'
               MOVE CX-NEW-QTY     TO WS-RQ-QTY(WS-K)
               MOVE CX-NEW-PRICE   TO WS-RQ-PRICE(WS-K)
               MOVE CX-NEW-ACCOUNT TO WS-RQ-ACCT(WS-K)
           END-IF.
      *----------------------------------------------------------------*
      * REBILL ECONOMICS: DIFFERENCE BETWEEN THE ORIGINAL AND THE      *
      * REBILLED TRADE, BY COMPONENT, FOR THE CONTROL REPORT.          *
      *----------------------------------------------------------------*
       6960-REBILL-DELTA.
           IF WS-RD-N >= 2000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-RD-N
           MOVE WS-RD-N TO WS-K
           INITIALIZE WS-RD-E(WS-K)
           MOVE CX-TRADE-ID TO WS-RD-ORIG(WS-K)
           MOVE TR-TRADE-ID TO WS-RD-NEW(WS-K)
           MOVE WS-ORIG-REC TO WS-WORK-REC
           MOVE WC-TRADE-RECORD TO WS-RD-SAVE
           MOVE WS-WORK-REC TO WC-TRADE-RECORD
           MOVE TR-FILLED-QTY TO WS-RD-OQTY(WS-K)
           MOVE TR-AVG-PRICE  TO WS-RD-OPX(WS-K)
           MOVE TR-NET-AMOUNT TO WS-RD-ONET(WS-K)
           MOVE TR-COMMISSION TO WS-RD-OCOMM(WS-K)
           MOVE TR-ACCOUNT-NO TO WS-RD-OACCT(WS-K)
           MOVE WS-RD-SAVE TO WC-TRADE-RECORD
           MOVE TR-FILLED-QTY TO WS-RD-NQTY(WS-K)
           MOVE TR-AVG-PRICE  TO WS-RD-NPX(WS-K)
           MOVE TR-NET-AMOUNT TO WS-RD-NNET(WS-K)
           MOVE TR-COMMISSION TO WS-RD-NCOMM(WS-K)
           MOVE TR-ACCOUNT-NO TO WS-RD-NACCT(WS-K)
           COMPUTE WS-RD-DNET(WS-K) =
               WS-RD-NNET(WS-K) - WS-RD-ONET(WS-K)
           ADD WS-RD-DNET(WS-K) TO WS-RD-TOTAL.
      *----------------------------------------------------------------*
      * REQUEST LOG AND REBILL DELTA ON THE CONTROL REPORT             *
      *----------------------------------------------------------------*
       8090-CTL-REQUESTS.
           IF WS-RQ-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'REQUEST LOG' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  REQUEST ID       T TRADE ID             '
                  'MAKER    CHECKER  RSN  RESULT CANCEL ID'
                  '            REBILL ID'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RQ-N
               PERFORM 8630-CTL-PAGE-CHECK
               MOVE SPACES TO CT-TEXT
               MOVE WS-RQ-ID(WS-K) TO CT-TEXT(3:16)
               MOVE WS-RQ-TYPE(WS-K) TO CT-TEXT(20:1)
               MOVE WS-RQ-TRADE(WS-K) TO CT-TEXT(22:20)
               MOVE WS-RQ-MAKER(WS-K) TO CT-TEXT(43:8)
               MOVE WS-RQ-CHECKER(WS-K) TO CT-TEXT(52:8)
               MOVE WS-RQ-REASON(WS-K) TO CT-TEXT(61:4)
               MOVE WS-RQ-STATUS(WS-K) TO CT-TEXT(66:4)
               IF WS-RQ-STATUS(WS-K) NOT = 'REJ'
                   MOVE WS-RQ-CXID(WS-K) TO CT-TEXT(73:20)
               END-IF
               IF WS-RQ-STATUS(WS-K) = 'RBIL'
                   MOVE WS-RQ-RBID(WS-K) TO CT-TEXT(94:20)
               END-IF
               PERFORM 8600-PUT-CTL
               IF WS-RQ-TYPE(WS-K) = 'R'
                  AND WS-RQ-STATUS(WS-K) = 'RBIL'
                   PERFORM 8091-CTL-CORRECTION
               END-IF
           END-PERFORM
           PERFORM 8092-CTL-DELTAS.
       8091-CTL-CORRECTION.
           MOVE SPACES TO CT-TEXT
           MOVE 'CORRECTION: QTY' TO CT-TEXT(7:15)
           MOVE WS-RQ-QTY(WS-K) TO WS-E-QTYX
           MOVE WS-E-QTYX TO CT-TEXT(23:16)
           MOVE 'PRICE' TO CT-TEXT(41:5)
           MOVE WS-RQ-PRICE(WS-K) TO WS-E-PRICEX
           MOVE WS-E-PRICEX TO CT-TEXT(47:14)
           MOVE 'ACCOUNT' TO CT-TEXT(63:7)
           MOVE WS-RQ-ACCT(WS-K) TO CT-TEXT(71:10)
           PERFORM 8600-PUT-CTL.
       8092-CTL-DELTAS.
           IF WS-RD-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'REBILL ECONOMICS (ORIGINAL VS REBILLED)' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  ORIGINAL TRADE       REBILL TRADE        '
                  '   ORIGINAL NET     REBILLED NET'
                  '     DIFFERENCE  ACCOUNT'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RD-N
               PERFORM 8630-CTL-PAGE-CHECK
               MOVE SPACES TO CT-TEXT
               MOVE WS-RD-ORIG(WS-K) TO CT-TEXT(3:20)
               MOVE WS-RD-NEW(WS-K) TO CT-TEXT(24:20)
               MOVE WS-RD-ONET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(44:18)
               MOVE WS-RD-NNET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(62:18)
               MOVE WS-RD-DNET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(80:18)
               MOVE WS-RD-OACCT(WS-K) TO CT-TEXT(100:10)
               IF WS-RD-NACCT(WS-K) NOT = WS-RD-OACCT(WS-K)
                   MOVE '>' TO CT-TEXT(111:1)
                   MOVE WS-RD-NACCT(WS-K) TO CT-TEXT(113:10)
               END-IF
               PERFORM 8600-PUT-CTL
               MOVE SPACES TO CT-TEXT
               MOVE 'QTY' TO CT-TEXT(7:3)
               MOVE WS-RD-OQTY(WS-K) TO WS-E-QTYX
               MOVE WS-E-QTYX TO CT-TEXT(11:16)
               MOVE '->' TO CT-TEXT(28:2)
               MOVE WS-RD-NQTY(WS-K) TO WS-E-QTYX
               MOVE WS-E-QTYX TO CT-TEXT(31:16)
               MOVE 'PRICE' TO CT-TEXT(49:5)
               MOVE WS-RD-OPX(WS-K) TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO CT-TEXT(55:14)
               MOVE '->' TO CT-TEXT(70:2)
               MOVE WS-RD-NPX(WS-K) TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO CT-TEXT(73:14)
               MOVE 'COMM' TO CT-TEXT(89:4)
               MOVE WS-RD-OCOMM(WS-K) TO WS-E-AMT6
               MOVE WS-E-AMT6 TO CT-TEXT(94:14)
               MOVE '->' TO CT-TEXT(109:2)
               MOVE WS-RD-NCOMM(WS-K) TO WS-E-AMT6
               MOVE WS-E-AMT6 TO CT-TEXT(112:14)
               PERFORM 8600-PUT-CTL
           END-PERFORM
           MOVE SPACES TO CT-TEXT
           MOVE 'NET CHANGE FROM REBILLS' TO CT-TEXT(3:24)
           MOVE WS-RD-TOTAL TO WS-E-AMT
           MOVE WS-E-AMT TO CT-TEXT(80:18)
           PERFORM 8600-PUT-CTL.
      *----------------------------------------------------------------*
      * CHARGE AND BOND DETAIL: ONE ENTRY PER ENRICHED TRADE WITH THE  *
      * COMMISSION BUILD-UP, REGULATORY FEES, MARKUP AND BOND YIELD.   *
      *----------------------------------------------------------------*
       5800-CHARGE-ADD.
           IF WS-CG-N >= 5000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-CG-N
           MOVE WS-CG-N TO WS-K
           INITIALIZE WS-CG-E(WS-K)
           MOVE TR-TRADE-ID      TO WS-CG-ID(WS-K)
           MOVE TR-SECURITY-ID   TO WS-CG-SEC(WS-K)
           MOVE WS-E-CLASS       TO WS-CG-CLASS(WS-K)
           MOVE TR-SIDE          TO WS-CG-SIDE(WS-K)
           MOVE TR-CAPACITY      TO WS-CG-CAP(WS-K)
           MOVE TR-SOLICITED-IND TO WS-CG-SOL(WS-K)
           MOVE TR-EXEC-CNT      TO WS-CG-EXECS(WS-K)
           MOVE WS-E-SCHED       TO WS-CG-SCHED(WS-K)
           MOVE WS-E-COMM-SCHED  TO WS-CG-COMM-SCHED(WS-K)
           MOVE WS-E-WAIVER      TO WS-CG-WAIVER(WS-K)
           MOVE WS-E-DISCOUNT    TO WS-CG-DISCOUNT(WS-K)
           MOVE WS-E-COMM        TO WS-CG-COMM(WS-K)
           MOVE WS-E-SEC         TO WS-CG-SEC-FEE(WS-K)
           MOVE WS-E-TAF         TO WS-CG-TAF(WS-K)
           MOVE WS-E-OTHER       TO WS-CG-OTHER(WS-K)
           MOVE WS-E-PMP         TO WS-CG-PMP(WS-K)
           MOVE WS-E-AVG         TO WS-CG-AVG(WS-K)
           MOVE WS-E-MARKUP      TO WS-CG-MARKUP(WS-K)
           MOVE WS-E-MARKUP-PCT  TO WS-CG-MARKUP-PCT(WS-K)
           MOVE WS-E-REVIEW      TO WS-CG-REVIEW(WS-K)
           MOVE WS-E-AI          TO WS-CG-AI(WS-K)
           MOVE WS-E-AI-DAYS     TO WS-CG-AI-DAYS(WS-K)
           MOVE WS-E-YTM         TO WS-CG-YTM(WS-K)
           MOVE WS-E-YTC         TO WS-CG-YTC(WS-K)
           MOVE WS-E-YIELD       TO WS-CG-YIELD(WS-K)
           MOVE WS-E-YLD-BASIS   TO WS-CG-YLD-BASIS(WS-K)
           MOVE WS-E-PRIN        TO WS-CG-PRIN(WS-K)
           ADD WS-E-COMM-SCHED TO WS-CG-T-SCHED
           ADD WS-E-DISCOUNT   TO WS-CG-T-DISC
           ADD WS-E-COMM       TO WS-CG-T-COMM
           ADD WS-E-SEC        TO WS-CG-T-SEC
           ADD WS-E-TAF        TO WS-CG-T-TAF
           ADD WS-E-OTHER      TO WS-CG-T-OTHER
           ADD WS-E-MARKUP     TO WS-CG-T-MARKUP
           IF WS-E-WAIVER NOT = SPACES
               ADD 1 TO WS-CG-N-WAIVED
           END-IF
           IF WS-E-REVIEW = 'Y'
               ADD 1 TO WS-CG-N-REVIEW
           END-IF.
      *----------------------------------------------------------------*
      * EXECUTION PROFILE: EXECUTIONS, VENUES AND LATE PRINTS PER      *
      * TRADE. EXECUTION TIME IS HHMMSSmmm; AFTER 160000000 IS LATE.   *
      *----------------------------------------------------------------*
       5810-EXEC-PROFILE-ADD.
           IF WS-XP-N >= 5000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-XP-N
           MOVE WS-XP-N TO WS-K
           INITIALIZE WS-XP-E(WS-K)
           MOVE TR-TRADE-ID TO WS-XP-ID(WS-K)
           MOVE TR-SYMBOL   TO WS-XP-SYM(WS-K)
           MOVE TR-EXEC-CNT TO WS-XP-CNT(WS-K)
           MOVE ZERO TO WS-XP-LOW(WS-K)
           MOVE ZERO TO WS-XP-HIGH(WS-K)
           PERFORM VARYING WS-J FROM 1 BY 1
               UNTIL WS-J > TR-EXEC-CNT OR WS-J > 10
               ADD TR-EXEC-QTY(WS-J) TO WS-XP-QTY(WS-K)
               IF WS-XP-LOW(WS-K) = 0
                  OR TR-EXEC-PRICE(WS-J) < WS-XP-LOW(WS-K)
                   MOVE TR-EXEC-PRICE(WS-J) TO WS-XP-LOW(WS-K)
               END-IF
               IF TR-EXEC-PRICE(WS-J) > WS-XP-HIGH(WS-K)
                   MOVE TR-EXEC-PRICE(WS-J) TO WS-XP-HIGH(WS-K)
               END-IF
               IF TR-EXEC-TIME(WS-J) > WS-XP-LAST(WS-K)
                   MOVE TR-EXEC-TIME(WS-J) TO WS-XP-LAST(WS-K)
               END-IF
               IF TR-EXEC-TIME(WS-J) < WS-XP-FIRST(WS-K)
                  OR WS-XP-FIRST(WS-K) = 0
                   MOVE TR-EXEC-TIME(WS-J) TO WS-XP-FIRST(WS-K)
               END-IF
               IF TR-EXEC-TIME(WS-J) > 160000000
                   ADD 1 TO WS-XP-LATE(WS-K)
               END-IF
               MOVE 'N' TO WS-XP-SEEN
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-XP-VEN-N(WS-K)
                   IF WS-XP-VEN(WS-K, WS-I) = TR-EXEC-MIC(WS-J)
                       MOVE 'Y' TO WS-XP-SEEN
                   END-IF
               END-PERFORM
               IF WS-XP-SEEN = 'N' AND WS-XP-VEN-N(WS-K) < 5
                   ADD 1 TO WS-XP-VEN-N(WS-K)
                   MOVE TR-EXEC-MIC(WS-J)
                     TO WS-XP-VEN(WS-K, WS-XP-VEN-N(WS-K))
               END-IF
           END-PERFORM
           IF WS-XP-LOW(WS-K) > 0
               COMPUTE WS-XP-SPREAD(WS-K) ROUNDED =
                   (WS-XP-HIGH(WS-K) - WS-XP-LOW(WS-K)) * 100
                   / WS-XP-LOW(WS-K)
           END-IF.
      *----------------------------------------------------------------*
      * CHARGE DETAIL, BOND DETAIL, EXECUTION PROFILE AND REVIEW       *
      * STATISTICS ON THE CONTROL REPORT                               *
      *----------------------------------------------------------------*
       8100-CTL-CHARGES.
           IF WS-CG-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'CHARGE DETAIL (DERIVED)' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  TRADE ID             CL SD C S SCHEDULE '
                  ' SCHED COMM   DISCOUNT WA COMMISSIO'
                  'N    SEC FEE       TAF  HANDLING'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-CG-N
               PERFORM 8630-CTL-PAGE-CHECK
               MOVE SPACES TO CT-TEXT
               MOVE WS-CG-ID(WS-K) TO CT-TEXT(3:20)
               MOVE WS-CG-CLASS(WS-K) TO CT-TEXT(24:2)
               MOVE WS-CG-SIDE(WS-K) TO CT-TEXT(27:2)
               MOVE WS-CG-CAP(WS-K) TO CT-TEXT(30:1)
               MOVE WS-CG-SOL(WS-K) TO CT-TEXT(32:1)
               MOVE WS-CG-SCHED(WS-K) TO CT-TEXT(34:8)
               MOVE WS-CG-COMM-SCHED(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO CT-TEXT(43:14)
               MOVE WS-CG-DISCOUNT(WS-K) TO WS-E-AMT8
               MOVE WS-E-AMT8 TO CT-TEXT(57:13)
               MOVE WS-CG-WAIVER(WS-K) TO CT-TEXT(70:2)
               MOVE WS-CG-COMM(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO CT-TEXT(72:14)
               MOVE WS-CG-SEC-FEE(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO CT-TEXT(87:14)
               MOVE WS-CG-TAF(WS-K) TO WS-E-AMT8
               MOVE WS-E-AMT8 TO CT-TEXT(101:13)
               MOVE WS-CG-OTHER(WS-K) TO WS-E-AMT8
               MOVE WS-E-AMT8 TO CT-TEXT(115:13)
               PERFORM 8600-PUT-CTL
           END-PERFORM
           MOVE SPACES TO CT-TEXT
           MOVE 'TOTALS' TO CT-TEXT(3:6)
           MOVE WS-CG-T-SCHED TO WS-E-AMT9
           MOVE WS-E-AMT9 TO CT-TEXT(43:14)
           MOVE WS-CG-T-DISC TO WS-E-AMT8
           MOVE WS-E-AMT8 TO CT-TEXT(57:13)
           MOVE WS-CG-T-COMM TO WS-E-AMT9
           MOVE WS-E-AMT9 TO CT-TEXT(72:14)
           MOVE WS-CG-T-SEC TO WS-E-AMT9
           MOVE WS-E-AMT9 TO CT-TEXT(87:14)
           MOVE WS-CG-T-TAF TO WS-E-AMT8
           MOVE WS-E-AMT8 TO CT-TEXT(101:13)
           MOVE WS-CG-T-OTHER TO WS-E-AMT8
           MOVE WS-E-AMT8 TO CT-TEXT(115:13)
           PERFORM 8600-PUT-CTL
           MOVE 'TRADES WITH AN APPROVED WAIVER OR DISCOUNT' TO WS-LBL
           MOVE WS-CG-N-WAIVED TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'TRADES FLAGGED FOR MARKUP REVIEW' TO WS-LBL
           MOVE WS-CG-N-REVIEW TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           PERFORM 8110-CTL-MARKUP
           PERFORM 8120-CTL-BONDS
           PERFORM 8130-CTL-EXECS
           PERFORM 8140-CTL-REVIEW-STATS.
      *----------------------------------------------------------------*
      * MARKUP / MARKDOWN AGAINST THE PREVAILING MARKET PRICE          *
      *----------------------------------------------------------------*
       8110-CTL-MARKUP.
           PERFORM 8620-CTL-SPACE
           MOVE 'MARKUP / MARKDOWN AGAINST PREVAILING MARKET PRICE'
             TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  TRADE ID             SECURITY     CAP '
                  '      AVG PRICE         PMP     MARKUP AMOUNT'
                  '   MARKUP PCT REVIEW'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-CG-N
               PERFORM 8630-CTL-PAGE-CHECK
               MOVE SPACES TO CT-TEXT
               MOVE WS-CG-ID(WS-K) TO CT-TEXT(3:20)
               MOVE WS-CG-SEC(WS-K) TO CT-TEXT(24:12)
               MOVE WS-CG-CAP(WS-K) TO CT-TEXT(38:1)
               MOVE WS-CG-AVG(WS-K) TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO CT-TEXT(41:14)
               MOVE WS-CG-PMP(WS-K) TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO CT-TEXT(56:14)
               MOVE WS-CG-MARKUP(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO CT-TEXT(71:18)
               MOVE WS-CG-MARKUP-PCT(WS-K) TO WS-E-PCT
               MOVE WS-E-PCT TO CT-TEXT(92:9)
               MOVE WS-CG-REVIEW(WS-K) TO CT-TEXT(106:1)
               PERFORM 8600-PUT-CTL
           END-PERFORM
           MOVE SPACES TO CT-TEXT
           MOVE 'TOTAL MARKUP / MARKDOWN' TO CT-TEXT(3:24)
           MOVE WS-CG-T-MARKUP TO WS-E-AMT
           MOVE WS-E-AMT TO CT-TEXT(71:18)
           PERFORM 8600-PUT-CTL.
      *----------------------------------------------------------------*
      * BOND DETAIL: ACCRUED INTEREST, DAYS AND YIELD TO WORST         *
      *----------------------------------------------------------------*
       8120-CTL-BONDS.
           MOVE 0 TO WS-BD-N
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-CG-N
               IF WS-CG-AI(WS-K) NOT = 0
                  OR WS-CG-YIELD(WS-K) NOT = 0
                   ADD 1 TO WS-BD-N
               END-IF
           END-PERFORM
           IF WS-BD-N = 0
               EXIT PARAGRAPH
           END-IF
           IF WS-CTL-LINES > 48
               PERFORM 8610-CTL-PAGE
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'BOND DETAIL - ACCRUED INTEREST AND YIELD TO WORST'
             TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  TRADE ID             SECURITY         PRINCIPAL'
                  '   AI DAYS   ACCRUED INTEREST       YTM'
                  '       YTC     YIELD BASIS'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-CG-N
               IF WS-CG-AI(WS-K) NOT = 0
                  OR WS-CG-YIELD(WS-K) NOT = 0
                   PERFORM 8630-CTL-PAGE-CHECK
                   MOVE SPACES TO CT-TEXT
                   MOVE WS-CG-ID(WS-K) TO CT-TEXT(3:20)
                   MOVE WS-CG-SEC(WS-K) TO CT-TEXT(24:12)
                   MOVE WS-CG-PRIN(WS-K) TO WS-E-AMT
                   MOVE WS-E-AMT TO CT-TEXT(36:18)
                   MOVE WS-CG-AI-DAYS(WS-K) TO WS-E-CNT6
                   MOVE WS-E-CNT6 TO CT-TEXT(56:6)
                   MOVE WS-CG-AI(WS-K) TO WS-E-AMT
                   MOVE WS-E-AMT TO CT-TEXT(63:18)
                   MOVE WS-CG-YTM(WS-K) TO WS-E-PCT
                   MOVE WS-E-PCT TO CT-TEXT(84:9)
                   MOVE WS-CG-YTC(WS-K) TO WS-E-PCT
                   MOVE WS-E-PCT TO CT-TEXT(94:9)
                   MOVE WS-CG-YIELD(WS-K) TO WS-E-PCT
                   MOVE WS-E-PCT TO CT-TEXT(104:9)
                   MOVE WS-CG-YLD-BASIS(WS-K) TO CT-TEXT(116:3)
                   PERFORM 8600-PUT-CTL
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * EXECUTION PROFILE                                              *
      *----------------------------------------------------------------*
       8130-CTL-EXECS.
           IF WS-XP-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'EXECUTION PROFILE' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO CT-TEXT
           STRING '  TRADE ID             SYMBOL      EXECS'
                  '   EXECUTED QTY      LOW PRICE     HIGH PRICE'
                  '  SPREAD%  FIRST     LAST      LATE VENUES'
                  DELIMITED BY SIZE INTO CT-TEXT
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-XP-N
               PERFORM 8630-CTL-PAGE-CHECK
               MOVE SPACES TO CT-TEXT
               MOVE WS-XP-ID(WS-K) TO CT-TEXT(3:20)
               MOVE WS-XP-SYM(WS-K) TO CT-TEXT(24:10)
               MOVE WS-XP-CNT(WS-K) TO WS-E-CNT4
               MOVE WS-E-CNT4 TO CT-TEXT(37:4)
               MOVE WS-XP-QTY(WS-K) TO WS-E-QTYX
               MOVE WS-E-QTYX TO CT-TEXT(43:16)
               MOVE WS-XP-LOW(WS-K) TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO CT-TEXT(61:14)
               MOVE WS-XP-HIGH(WS-K) TO WS-E-PRICEX
               MOVE WS-E-PRICEX TO CT-TEXT(76:14)
               MOVE WS-XP-SPREAD(WS-K) TO WS-E-PCT
               MOVE WS-E-PCT TO CT-TEXT(91:9)
               MOVE WS-XP-FIRST(WS-K) TO WS-T-HMS
               PERFORM 8135-TIME-TEXT
               MOVE WS-T-TEXT TO CT-TEXT(101:8)
               MOVE WS-XP-LAST(WS-K) TO WS-T-HMS
               PERFORM 8135-TIME-TEXT
               MOVE WS-T-TEXT TO CT-TEXT(110:8)
               MOVE WS-XP-LATE(WS-K) TO WS-E-CNT4
               MOVE WS-E-CNT4 TO CT-TEXT(120:4)
               MOVE SPACES TO WS-XP-VEN-TEXT
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-XP-VEN-N(WS-K)
                   IF WS-I = 1
                       MOVE WS-XP-VEN(WS-K, WS-I) TO WS-XP-VEN-TEXT
                   ELSE
                       STRING WS-XP-VEN-TEXT DELIMITED BY SPACE
                              ',' WS-XP-VEN(WS-K, WS-I)
                              DELIMITED BY SIZE
                              INTO WS-XP-VEN-TEXT
                   END-IF
               END-PERFORM
               PERFORM 8600-PUT-CTL
               IF WS-XP-VEN-N(WS-K) > 0
                   MOVE SPACES TO CT-TEXT
                   MOVE 'VENUES' TO CT-TEXT(7:6)
                   MOVE WS-XP-VEN-TEXT TO CT-TEXT(14:30)
                   PERFORM 8600-PUT-CTL
               END-IF
           END-PERFORM.
       8135-TIME-TEXT.
           MOVE SPACES TO WS-T-TEXT
           STRING WS-T-HMS(1:2) ':' WS-T-HMS(3:2) ':' WS-T-HMS(5:2)
               DELIMITED BY SIZE INTO WS-T-TEXT.
      *----------------------------------------------------------------*
      * REVIEW STATISTICS FROM THE CLIENT, CAPACITY, EXECUTION,        *
      * CURRENCY, ADVISOR AND DATE CHECKS                              *
      *----------------------------------------------------------------*
       8140-CTL-REVIEW-STATS.
           PERFORM 8620-CTL-SPACE
           MOVE 'REVIEW AND EXCEPTION STATISTICS' TO CT-TEXT
           PERFORM 8600-PUT-CTL
           MOVE 'INFORMATIONAL WARNINGS RAISED' TO WS-LBL
           MOVE WS-N-WARN TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'AGENCY CAPACITY' TO WS-LBL
           MOVE WS-N-AGENT TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'PRINCIPAL CAPACITY' TO WS-LBL
           MOVE WS-N-PRINCIPAL TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'RISKLESS PRINCIPAL CAPACITY' TO WS-LBL
           MOVE WS-N-RISKLESS TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'UNSOLICITED ORDERS' TO WS-LBL
           MOVE WS-N-UNSOL TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'SOLICITED INDICATOR MISSING' TO WS-LBL
           MOVE WS-N-SOLUNK TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'PARTIAL FILLS' TO WS-LBL
           MOVE WS-N-PARTIAL TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'ODD LOTS (UNDER 100 SHARES)' TO WS-LBL
           MOVE WS-N-ODDLOT TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'POLITICALLY EXPOSED CLIENTS' TO WS-LBL
           MOVE WS-N-PEP TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'HIGH RISK CLIENTS' TO WS-LBL
           MOVE WS-N-HIGHRISK TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'EXECUTIONS AFTER 16:00' TO WS-LBL
           MOVE WS-N-LATE TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'MULTI EXECUTION TRADES' TO WS-LBL
           MOVE WS-N-MULTIEXEC TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'AS OF TRADES' TO WS-LBL
           MOVE WS-N-ASOF TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'MULTI DAY ORDERS' TO WS-LBL
           MOVE WS-N-MULTIDAY TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'SPLIT PRIMARY DIFFERS FROM ACCOUNT ADVISOR' TO WS-LBL
           MOVE WS-N-SPLITDIFF TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE
           MOVE 'CROSS PERIOD CANCELS' TO WS-LBL
           MOVE WS-N-XPERIOD TO WS-LBL-CNT
           PERFORM 8010-CTL-COUNT-LINE.
       COPY WCPOSTP.
       COPY WCPSTD.
