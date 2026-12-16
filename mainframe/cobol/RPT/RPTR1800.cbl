      *================================================================*
      * RPTR1800 - MONTHLY / QUARTERLY CLIENT STATEMENT COMPOSER       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRPTSTMP STEP RP010 (STATEMENT PRINT STREAM) AFTER THE     *
      * STATEMENT DATA STEPS RPTB1100-RPTB1700, WHICH THIS PROGRAM     *
      * PERFORMS IN ONE PASS:                                          *
      *   RPTB1100 DATA ASSEMBLY      1000-LOAD-ALL, 2000-SELECT       *
      *   RPTB1200 VALUE-CHANGE       3000-VALUE-CHANGE, 3100-FOOTING  *
      *   RPTB1300 ACTIVITY DETAIL    4000-ACTIVITY                    *
      *   RPTB1400 HOLDINGS / BASIS   5000-HOLDINGS                    *
      *   RPTB1500 INCOME SUMMARY     6000-INCOME                      *
      *   RPTB1600 PERFORMANCE PAGE   7000-PERFORMANCE                 *
      *   RPTB1700 FEE DISCLOSURE     7500-FEES                        *
      *   RPTR1800 PRINT COMPOSER     8000-COMPOSE, 8900-INDEX         *
      * PARM: [M|Q][YYYYMM][,ACCOUNTnn][,REPRINT]                      *
      *   M MONTHLY CYCLE, Q QUARTERLY CYCLE (QUARTER ENDING YYYYMM)   *
      *   DEFAULT: CYCLE FROM THE BUSINESS DATE (QUARTER END = Q)      *
      *   ACCOUNT: ONE ACCOUNT ONLY (REPRINT / TEST)                   *
      *   REPRINT: PRODUCE A STATEMENT ALREADY INDEXED                 *
      * RC 0 ALL SELECTED STATEMENTS PRODUCED; RC 4 WARNINGS (HELD     *
      * DELIVERY, SUPPRESSED IN-LIEU); RC 8 STATEMENT SUPPRESSED       *
      * (OUT OF BALANCE, RPT-BR-002) OR CONTROL FAILURE; RC 12 PARM.   *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RPTR1800.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT CLNT-FILE    ASSIGN TO CLIMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CCF-KEY FILE STATUS IS WS-FS-CC.
           SELECT AVAL-FILE    ASSIGN TO PRTACCV
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT VDLY-FILE    ASSIGN TO PRTVALD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS VDF-KEY FILE STATUS IS WS-FS-VD.
           SELECT LOT-FILE     ASSIGN TO POSLOTS
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LMF-KEY FILE STATUS IS WS-FS-LM.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT TRD-FILE     ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TRF-KEY FILE STATUS IS WS-FS-TR.
           SELECT SEC-FILE     ASSIGN TO REFSECM
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SMF-KEY FILE STATUS IS WS-FS-SM.
           SELECT BOND-FILE    ASSIGN TO REFBOND
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BTF-KEY FILE STATUS IS WS-FS-BT.
           SELECT RET-FILE     ASSIGN TO PRTRETN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PFF-KEY FILE STATUS IS WS-FS-PF.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT ACCR-FILE    ASSIGN TO CSHACCR
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CAF-KEY FILE STATUS IS WS-FS-CA.
           SELECT ENTL-FILE    ASSIGN TO CPAENTL
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ENF-KEY FILE STATUS IS WS-FS-EN.
           SELECT INV-FILE     ASSIGN TO FEEINVC
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS FIF-KEY FILE STATUS IS WS-FS-FI.
           SELECT BANK-FILE    ASSIGN TO CSHBANK
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PBF-KEY FILE STATUS IS WS-FS-PB.
           SELECT ADV-FILE     ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT RELF-FILE    ASSIGN TO POSRELF
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS RLF-KEY FILE STATUS IS WS-FS-RL.
           SELECT DIDX-FILE    ASSIGN TO RPTDIDX
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS DXF-KEY FILE STATUS IS WS-FS-DX.
           SELECT STMT-FILE    ASSIGN TO STMTPRT
               ORGANIZATION IS SEQUENTIAL.
           SELECT CTRL-FILE    ASSIGN TO STMTRPT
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
       FD  CLNT-FILE.
       01  CCF-REC.
           05  CCF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  VDLY-FILE.
       01  VDF-REC.
           05  VDF-KEY                  PIC X(30).
           05  FILLER                   PIC X(170).
       FD  LOT-FILE.
       01  LMF-REC.
           05  LMF-KEY                  PIC X(46).
           05  FILLER                   PIC X(204).
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  TRD-FILE.
       01  TRF-REC.
           05  FILLER                   PIC X(5).
           05  TRF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  SEC-FILE.
       01  SMF-REC.
           05  SMF-KEY                  PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  BOND-FILE.
       01  BTF-REC.
           05  BTF-KEY                  PIC X(12).
           05  FILLER                   PIC X(188).
       FD  RET-FILE.
       01  PFF-REC.
           05  PFF-KEY                  PIC X(19).
           05  FILLER                   PIC X(181).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  ACCR-FILE.
       01  CAF-REC.
           05  CAF-KEY                  PIC X(18).
           05  FILLER                   PIC X(132).
       FD  ENTL-FILE.
       01  ENF-REC.
           05  ENF-KEY                  PIC X(26).
           05  FILLER                   PIC X(174).
       FD  INV-FILE.
       01  FIF-REC.
           05  FIF-KEY                  PIC X(17).
           05  FILLER                   PIC X(133).
       FD  BANK-FILE.
       01  PBF-REC.
           05  PBF-KEY                  PIC X(2).
           05  FILLER                   PIC X(78).
       FD  ADV-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  RELF-FILE.
       01  RLF-REC.
           05  RLF-KEY                  PIC X(23).
           05  FILLER                   PIC X(177).
       FD  DIDX-FILE.
       01  DXF-REC.
           05  DXF-KEY                  PIC X(25).
           05  FILLER                   PIC X(175).
       FD  STMT-FILE RECORDING MODE F.
       01  STMT-REC                     PIC X(133).
       FD  CTRL-FILE RECORDING MODE F.
       01  CTRL-REC                     PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CLICACCT.
       COPY CLICCLNT.
       COPY PRTCAVAL.
       COPY PRTCVALD.
       COPY POSCLOTM.
       COPY POSCPOSM.
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY REFCBOND.
       COPY PRTCRETN.
       COPY CSHCBALM.
       COPY CSHCACCR.
       COPY CPACENTL.
       COPY FEECINVC.
       COPY CSHCBANK.
       COPY ADVCADVM.
       COPY RPTCDIDX.
       COPY POSCRELF.
      *----------------------------------------------------------------*
      * FILE STATUS CODES                                              *
      *----------------------------------------------------------------*
       01  WS-FILE-STATUS.
           05  WS-FS-AC                 PIC X(2) VALUE '00'.
           05  WS-FS-CC                 PIC X(2) VALUE '00'.
           05  WS-FS-AV                 PIC X(2) VALUE '00'.
           05  WS-FS-VD                 PIC X(2) VALUE '00'.
           05  WS-FS-LM                 PIC X(2) VALUE '00'.
           05  WS-FS-PM                 PIC X(2) VALUE '00'.
           05  WS-FS-TR                 PIC X(2) VALUE '00'.
           05  WS-FS-SM                 PIC X(2) VALUE '00'.
           05  WS-FS-BT                 PIC X(2) VALUE '00'.
           05  WS-FS-PF                 PIC X(2) VALUE '00'.
           05  WS-FS-CB                 PIC X(2) VALUE '00'.
           05  WS-FS-CA                 PIC X(2) VALUE '00'.
           05  WS-FS-EN                 PIC X(2) VALUE '00'.
           05  WS-FS-FI                 PIC X(2) VALUE '00'.
           05  WS-FS-PB                 PIC X(2) VALUE '00'.
           05  WS-FS-AM                 PIC X(2) VALUE '00'.
           05  WS-FS-DX                 PIC X(2) VALUE '00'.
           05  WS-FS-RL                 PIC X(2) VALUE '00'.
       01  WS-EOF-FLAGS.
           05  WS-EOF-AC                PIC X(1) VALUE 'N'.
           05  WS-EOF-CC                PIC X(1) VALUE 'N'.
           05  WS-EOF-AV                PIC X(1) VALUE 'N'.
           05  WS-EOF-VD                PIC X(1) VALUE 'N'.
           05  WS-EOF-LM                PIC X(1) VALUE 'N'.
           05  WS-EOF-PM                PIC X(1) VALUE 'N'.
           05  WS-EOF-TR                PIC X(1) VALUE 'N'.
           05  WS-EOF-SM                PIC X(1) VALUE 'N'.
           05  WS-EOF-BT                PIC X(1) VALUE 'N'.
           05  WS-EOF-PF                PIC X(1) VALUE 'N'.
           05  WS-EOF-CB                PIC X(1) VALUE 'N'.
           05  WS-EOF-CA                PIC X(1) VALUE 'N'.
           05  WS-EOF-EN                PIC X(1) VALUE 'N'.
           05  WS-EOF-FI                PIC X(1) VALUE 'N'.
           05  WS-EOF-PB                PIC X(1) VALUE 'N'.
           05  WS-EOF-AM                PIC X(1) VALUE 'N'.
           05  WS-EOF-RL                PIC X(1) VALUE 'N'.
      *----------------------------------------------------------------*
      * RUN PARAMETERS AND STATEMENT PERIOD                            *
      *----------------------------------------------------------------*
       01  WS-PARM.
           05  WS-PARM-TEXT             PIC X(100).
           05  WS-P-TOKENS.
               10  WS-P-TOK             PIC X(20) OCCURS 4.
           05  WS-P-NTOK                PIC S9(4) COMP VALUE 0.
           05  WS-P-I                   PIC S9(4) COMP VALUE 0.
           05  WS-P-J                   PIC S9(4) COMP VALUE 0.
           05  WS-P-K                   PIC S9(4) COMP VALUE 0.
           05  WS-P-LEN                 PIC S9(4) COMP VALUE 0.
           05  WS-P-BAD                 PIC X(1) VALUE 'N'.
           05  WS-P-WHY                 PIC X(60) VALUE SPACES.
       01  WS-RUN-OPTS.
           05  WS-CYCLE                 PIC X(1) VALUE 'M'.
               88  WS-CYCLE-MONTHLY         VALUE 'M'.
               88  WS-CYCLE-QUARTER         VALUE 'Q'.
           05  WS-CYCLE-GIVEN           PIC X(1) VALUE 'N'.
           05  WS-PERIOD-GIVEN          PIC X(1) VALUE 'N'.
           05  WS-ONE-ACCT              PIC X(10) VALUE SPACES.
           05  WS-REPRINT               PIC X(1) VALUE 'N'.
       01  WS-PERIOD.
           05  WS-PER-YYYYMM            PIC 9(6).
           05  WS-PER-X REDEFINES WS-PER-YYYYMM.
               10  WS-PER-YYYY          PIC 9(4).
               10  WS-PER-MM            PIC 9(2).
           05  WS-PER-START             PIC 9(8).
           05  WS-PER-END               PIC 9(8).
           05  WS-PER-KEY               PIC 9(8).
           05  WS-QTR-START             PIC 9(8).
           05  WS-QTR-NO                PIC 9(1).
           05  WS-QTR-END-MONTH         PIC X(1) VALUE 'N'.
           05  WS-YTD-START             PIC 9(8).
           05  WS-DAYS-IN-MONTH         PIC 9(2).
           05  WS-BD8                   PIC 9(8).
           05  WS-BD8X REDEFINES WS-BD8.
               10  WS-BD-YYYY           PIC 9(4).
               10  WS-BD-MM             PIC 9(2).
               10  WS-BD-DD             PIC 9(2).
           05  WS-LEAP                  PIC X(1).
           05  WS-REM4                  PIC 9(4).
           05  WS-REM100                PIC 9(4).
           05  WS-REM400                PIC 9(4).
           05  WS-QUOT                  PIC 9(4).
       01  WS-MONTH-NAMES.
           05  FILLER PIC X(9) VALUE 'JANUARY  '.
           05  FILLER PIC X(9) VALUE 'FEBRUARY '.
           05  FILLER PIC X(9) VALUE 'MARCH    '.
           05  FILLER PIC X(9) VALUE 'APRIL    '.
           05  FILLER PIC X(9) VALUE 'MAY      '.
           05  FILLER PIC X(9) VALUE 'JUNE     '.
           05  FILLER PIC X(9) VALUE 'JULY     '.
           05  FILLER PIC X(9) VALUE 'AUGUST   '.
           05  FILLER PIC X(9) VALUE 'SEPTEMBER'.
           05  FILLER PIC X(9) VALUE 'OCTOBER  '.
           05  FILLER PIC X(9) VALUE 'NOVEMBER '.
           05  FILLER PIC X(9) VALUE 'DECEMBER '.
       01  WS-MONTH-NAME-TAB REDEFINES WS-MONTH-NAMES.
           05  WS-MONTH-NAME            PIC X(9) OCCURS 12.
       01  WS-MONTH-LENGTHS             PIC X(24)
           VALUE '312831303130313130313031'.
       01  WS-MONTH-LEN-TAB REDEFINES WS-MONTH-LENGTHS.
           05  WS-MONTH-LEN             PIC 9(2) OCCURS 12.
      *----------------------------------------------------------------*
      * IN-MEMORY EXTRACTS                                             *
      *----------------------------------------------------------------*
       01  WS-ACCT-TAB.
           05  WS-ACCT-N                PIC S9(5) COMP VALUE 0.
           05  WS-ACCT-E OCCURS 300.
               10  WA-ACCT              PIC X(10).
               10  WA-CLIENT            PIC X(10).
               10  WA-HH                PIC X(10).
               10  WA-TYPE              PIC X(2).
               10  WA-STATUS            PIC X(8).
               10  WA-OPEN-DATE         PIC 9(8).
               10  WA-STATUS-DATE       PIC 9(8).
               10  WA-ADV               PIC X(8).
               10  WA-BRANCH            PIC X(6).
               10  WA-LOT-METHOD        PIC X(4).
               10  WA-EDELIV            PIC X(1).
               10  WA-IN-LIEU           PIC X(1).
               10  WA-FEE-SCHED         PIC X(8).
               10  WA-REG               PIC X(6).
               10  WA-SWEEP-FLAG        PIC X(1).
               10  WA-MARGIN-AGR        PIC X(1).
               10  WA-NRA               PIC X(1).
               10  WA-TIN-STATUS        PIC X(1).
               10  WA-CLIENT-AGE        PIC 9(3).
               10  WA-RST OCCURS 5.
                   15  WA-RST-CODE      PIC X(8).
                   15  WA-RST-EXPIRY    PIC 9(8).
               10  WA-KYC-NEXT          PIC 9(8).
       01  WS-CLNT-TAB.
           05  WS-CLNT-N                PIC S9(5) COMP VALUE 0.
           05  WS-CLNT-E OCCURS 300.
               10  WC-CLIENT            PIC X(10).
               10  WC-TYPE              PIC X(4).
               10  WC-FIRST             PIC X(30).
               10  WC-LAST              PIC X(30).
               10  WC-ADDR1             PIC X(40).
               10  WC-CITY              PIC X(20).
               10  WC-STATE             PIC X(2).
               10  WC-ZIP               PIC X(10).
               10  WC-STATUS            PIC X(8).
               10  WC-W9                PIC X(4).
               10  WC-NEXT-REVIEW       PIC 9(8).
               10  WC-TYPE-SAVE         PIC X(4).
       01  WS-AVAL-TAB.
           05  WS-AVAL-N                PIC S9(5) COMP VALUE 0.
           05  WS-AVAL-E OCCURS 4000.
               10  WV-ACCT              PIC X(10).
               10  WV-DATE              PIC 9(8).
               10  WV-POS-CNT           PIC 9(5).
               10  WV-MV-TD             PIC S9(13)V99 COMP-3.
               10  WV-MV-SD             PIC S9(13)V99 COMP-3.
               10  WV-SHORT-MV          PIC S9(13)V99 COMP-3.
               10  WV-AI                PIC S9(11)V99 COMP-3.
               10  WV-EQ-MV             PIC S9(13)V99 COMP-3.
               10  WV-FI-MV             PIC S9(13)V99 COMP-3.
               10  WV-CASH              PIC S9(13)V99 COMP-3.
               10  WV-SWEEP             PIC S9(13)V99 COMP-3.
               10  WV-MARGIN            PIC S9(13)V99 COMP-3.
               10  WV-PEND-FLOW         PIC S9(13)V99 COMP-3.
               10  WV-PEND-TRADE        PIC S9(13)V99 COMP-3.
               10  WV-VALUE             PIC S9(13)V99 COMP-3.
               10  WV-VALUE-SD          PIC S9(13)V99 COMP-3.
               10  WV-UNREAL            PIC S9(13)V99 COMP-3.
               10  WV-FLOW-IN           PIC S9(13)V99 COMP-3.
               10  WV-FLOW-OUT          PIC S9(13)V99 COMP-3.
               10  WV-FEES              PIC S9(13)V99 COMP-3.
               10  WV-INCOME            PIC S9(13)V99 COMP-3.
               10  WV-PRIOR-DATE        PIC 9(8).
               10  WV-BMV               PIC S9(13)V99 COMP-3.
               10  WV-RET-NET           PIC S9(3)V9(10) COMP-3.
               10  WV-RET-GROSS         PIC S9(3)V9(10) COMP-3.
               10  WV-MTD-NET           PIC S9(3)V9(10) COMP-3.
               10  WV-YTD-NET           PIC S9(3)V9(10) COMP-3.
               10  WV-PERF-STATUS       PIC X(4).
       01  WS-VDLY-TAB.
           05  WS-VDLY-N                PIC S9(5) COMP VALUE 0.
           05  WS-VDLY-E OCCURS 6000.
               10  WD-ACCT              PIC X(10).
               10  WD-DATE              PIC 9(8).
               10  WD-SEC               PIC X(12).
               10  WD-CLASS             PIC X(2).
               10  WD-BUCKET            PIC X(2).
               10  WD-TD-QTY            PIC S9(13)V9(4) COMP-3.
               10  WD-SD-QTY            PIC S9(13)V9(4) COMP-3.
               10  WD-SHORT-QTY         PIC S9(13)V9(4) COMP-3.
               10  WD-PRICE             PIC S9(9)V9(6) COMP-3.
               10  WD-PRICE-DATE        PIC 9(8).
               10  WD-MULT              PIC S9(5)V9(4) COMP-3.
               10  WD-MV-TD             PIC S9(13)V99 COMP-3.
               10  WD-MV-SD             PIC S9(13)V99 COMP-3.
               10  WD-AI                PIC S9(11)V99 COMP-3.
               10  WD-DIRTY             PIC S9(13)V99 COMP-3.
               10  WD-BASIS             PIC S9(13)V99 COMP-3.
               10  WD-UNREAL            PIC S9(13)V99 COMP-3.
               10  WD-FLAG              PIC X(8).
               10  WD-STALE             PIC 9(3).
       01  WS-LOT-TAB.
           05  WS-LOT-N                 PIC S9(5) COMP VALUE 0.
           05  WS-LOT-E OCCURS 3000.
               10  WL-ACCT              PIC X(10).
               10  WL-SEC               PIC X(12).
               10  WL-ACQ-DATE          PIC 9(8).
               10  WL-LOT-ID            PIC X(16).
               10  WL-HOLD-START        PIC 9(8).
               10  WL-QTY-OPEN          PIC S9(13)V9(4) COMP-3.
               10  WL-QTY-ORIG          PIC S9(13)V9(4) COMP-3.
               10  WL-BASIS             PIC S9(13)V99 COMP-3.
               10  WL-BASIS-PS          PIC S9(9)V9(6) COMP-3.
               10  WL-COVERED           PIC X(1).
               10  WL-WASH              PIC S9(11)V99 COMP-3.
               10  WL-STATUS            PIC X(6).
               10  WL-CLOSE-DATE        PIC 9(8).
       01  WS-POS-TAB.
           05  WS-POS-N                 PIC S9(5) COMP VALUE 0.
           05  WS-POS-E OCCURS 2000.
               10  WP-ACCT              PIC X(10).
               10  WP-SEC               PIC X(12).
               10  WP-TD-QTY            PIC S9(13)V9(4) COMP-3.
               10  WP-SD-QTY            PIC S9(13)V9(4) COMP-3.
               10  WP-SHORT-QTY         PIC S9(13)V9(4) COMP-3.
               10  WP-BASIS             PIC S9(13)V99 COMP-3.
               10  WP-LOT-CNT           PIC 9(5).
       01  WS-TRD-TAB.
           05  WS-TRD-N                 PIC S9(5) COMP VALUE 0.
           05  WS-TRD-E OCCURS 3000.
               10  WT-TRADE-ID          PIC X(20).
               10  WT-ORIG-ID           PIC X(20).
               10  WT-REVERSAL          PIC X(1).
               10  WT-STATUS            PIC X(2).
               10  WT-ACCT              PIC X(10).
               10  WT-SIDE              PIC X(2).
               10  WT-SEC               PIC X(12).
               10  WT-SYMBOL            PIC X(10).
               10  WT-CLASS             PIC X(2).
               10  WT-TRADE-DATE        PIC 9(8).
               10  WT-SETTLE-DATE       PIC 9(8).
               10  WT-QTY               PIC S9(13)V9(4) COMP-3.
               10  WT-PRICE             PIC S9(9)V9(6) COMP-3.
               10  WT-PRINCIPAL         PIC S9(13)V99 COMP-3.
               10  WT-COMM              PIC S9(9)V99 COMP-3.
               10  WT-SEC-FEE           PIC S9(7)V99 COMP-3.
               10  WT-TAF-FEE           PIC S9(7)V99 COMP-3.
               10  WT-AI                PIC S9(11)V99 COMP-3.
               10  WT-NET               PIC S9(13)V99 COMP-3.
               10  WT-CONFIRM           PIC X(1).
               10  WT-STL-STATUS        PIC X(2).
               10  WT-SOLICITED         PIC X(1).
               10  WT-CAPACITY          PIC X(1).
               10  WT-ACCR-INT          PIC S9(11)V99 COMP-3.
               10  WT-DISCOUNT          PIC S9(9)V99 COMP-3.
               10  WT-ACT-SETTLE        PIC 9(8).
       01  WS-SEC-TAB.
           05  WS-SEC-N                 PIC S9(5) COMP VALUE 0.
           05  WS-SEC-E OCCURS 1000.
               10  WS-SM-SEC            PIC X(12).
               10  WS-SM-CUSIP          PIC X(9).
               10  WS-SM-SYMBOL         PIC X(10).
               10  WS-SM-DESC           PIC X(60).
               10  WS-SM-CLASS          PIC X(2).
               10  WS-SM-SUBTYPE        PIC X(12).
               10  WS-SM-MULT           PIC S9(5)V9(4) COMP-3.
               10  WS-SM-STATUS         PIC X(8).
               10  WS-SM-MATURITY       PIC 9(8).
       01  WS-BOND-TAB.
           05  WS-BOND-N                PIC S9(5) COMP VALUE 0.
           05  WS-BOND-E OCCURS 500.
               10  WB-SEC               PIC X(12).
               10  WB-COUPON            PIC S9(3)V9(8) COMP-3.
               10  WB-FREQ              PIC 9(2).
               10  WB-PAR               PIC S9(7)V99 COMP-3.
               10  WB-MATURITY          PIC 9(8).
       01  WS-RET-TAB.
           05  WS-RET-N                 PIC S9(5) COMP VALUE 0.
           05  WS-RET-E OCCURS 2000.
               10  WR-ACCT              PIC X(10).
               10  WR-TYPE              PIC X(1).
               10  WR-PERIOD            PIC 9(8).
               10  WR-START             PIC 9(8).
               10  WR-LAST              PIC 9(8).
               10  WR-BMV               PIC S9(13)V99 COMP-3.
               10  WR-EMV               PIC S9(13)V99 COMP-3.
               10  WR-FLOWS             PIC S9(13)V99 COMP-3.
               10  WR-FEES              PIC S9(13)V99 COMP-3.
               10  WR-DAYS              PIC 9(4).
               10  WR-TWR-NET           PIC S9(5)V9(10) COMP-3.
               10  WR-TWR-GROSS         PIC S9(5)V9(10) COMP-3.
       01  WS-BAL-TAB.
           05  WS-BAL-N                 PIC S9(5) COMP VALUE 0.
           05  WS-BAL-E OCCURS 300.
               10  WBL-ACCT             PIC X(10).
               10  WBL-CASH             PIC S9(13)V99 COMP-3.
               10  WBL-SWEEP            PIC S9(13)V99 COMP-3.
               10  WBL-MARGIN           PIC S9(13)V99 COMP-3.
               10  WBL-SHORT            PIC S9(13)V99 COMP-3.
               10  WBL-PEND-CR          PIC S9(13)V99 COMP-3.
               10  WBL-PEND-DR          PIC S9(13)V99 COMP-3.
               10  WBL-LAST-MOVE        PIC 9(8).
       01  WS-ACCR-TAB.
           05  WS-ACCR-N                PIC S9(5) COMP VALUE 0.
           05  WS-ACCR-E OCCURS 600.
               10  WCA-ACCT             PIC X(10).
               10  WCA-TYPE             PIC X(2).
               10  WCA-PERIOD           PIC 9(6).
               10  WCA-STATUS           PIC X(1).
               10  WCA-RATE             PIC S9(3)V9(6) COMP-3.
               10  WCA-MTD              PIC S9(11)V9(6) COMP-3.
               10  WCA-CLOSED           PIC S9(11)V9(6) COMP-3.
               10  WCA-LAST-BAL         PIC S9(13)V99 COMP-3.
       01  WS-ENTL-TAB.
           05  WS-ENTL-N                PIC S9(5) COMP VALUE 0.
           05  WS-ENTL-E OCCURS 2000.
               10  WE-EVENT             PIC X(16).
               10  WE-ACCT              PIC X(10).
               10  WE-SEC               PIC X(12).
               10  WE-TYPE              PIC X(4).
               10  WE-QTY               PIC S9(13)V9(4) COMP-3.
               10  WE-GROSS             PIC S9(13)V99 COMP-3.
               10  WE-WHT-CODE          PIC X(4).
               10  WE-WHT               PIC S9(13)V99 COMP-3.
               10  WE-NET               PIC S9(13)V99 COMP-3.
               10  WE-PAY-DATE          PIC 9(8).
               10  WE-STATUS            PIC X(4).
       01  WS-INV-TAB.
           05  WS-INV-N                 PIC S9(5) COMP VALUE 0.
           05  WS-INV-E OCCURS 1000.
               10  WI-ACCT              PIC X(10).
               10  WI-PERIOD            PIC X(6).
               10  WI-BILL-TYPE         PIC X(1).
               10  WI-INVOICE           PIC X(16).
               10  WI-AMOUNT            PIC S9(13)V99 COMP-3.
               10  WI-STATUS            PIC X(2).
               10  WI-ISSUE-DATE        PIC 9(8).
       01  WS-BANK-TAB.
           05  WS-BANK-N                PIC S9(5) COMP VALUE 0.
           05  WS-BANK-E OCCURS 20.
               10  WK-SEQ               PIC 9(2).
               10  WK-BANK              PIC X(8).
               10  WK-NAME              PIC X(40).
               10  WK-CAP               PIC S9(13)V99 COMP-3.
               10  WK-STATUS            PIC X(1).
       01  WS-RELF-TAB.
           05  WS-RELF-N                PIC S9(5) COMP VALUE 0.
           05  WS-RELF-E OCCURS 3000.
               10  WL-RL-TRADE          PIC X(20).
               10  WL-RL-SEQ            PIC 9(3).
               10  WL-RL-ACCT           PIC X(10).
               10  WL-RL-SEC            PIC X(12).
               10  WL-RL-ACQ            PIC 9(8).
               10  WL-RL-LOT            PIC X(16).
               10  WL-RL-QTY            PIC S9(13)V9(4) COMP-3.
               10  WL-RL-BASIS          PIC S9(13)V99 COMP-3.
               10  WL-RL-PROCEEDS       PIC S9(13)V99 COMP-3.
               10  WL-RL-GAIN-ST        PIC S9(13)V99 COMP-3.
               10  WL-RL-GAIN-LT        PIC S9(13)V99 COMP-3.
               10  WL-RL-WASH           PIC S9(11)V99 COMP-3.
               10  WL-RL-TERM           PIC X(1).
               10  WL-RL-METHOD         PIC X(4).
               10  WL-RL-STATUS         PIC X(1).
               10  WL-RL-BUS-DATE       PIC 9(8).
       01  WS-ADV-TAB.
           05  WS-ADV-N                 PIC S9(5) COMP VALUE 0.
           05  WS-ADV-E OCCURS 100.
               10  WM-ADV               PIC X(8).
               10  WM-NAME              PIC X(40).
               10  WM-BRANCH            PIC X(6).
               10  WM-STATUS            PIC X(8).
      *----------------------------------------------------------------*
      * STATEMENT WORK AREA (ONE ACCOUNT AT A TIME)
      *----------------------------------------------------------------*
       01  WS-STMT.
           05  WS-S-ACCT                PIC X(10).
           05  WS-S-CLIENT              PIC X(10).
           05  WS-S-REASON              PIC X(4).
           05  WS-S-ACTIVITY            PIC X(1) VALUE 'N'.
           05  WS-S-POSITION            PIC X(1) VALUE 'N'.
           05  WS-S-ADVISORY            PIC X(1) VALUE 'N'.
           05  WS-S-SUPPRESS            PIC X(1) VALUE 'N'.
           05  WS-S-SUP-WHY             PIC X(60).
           05  WS-S-DELIVERY            PIC X(4).
           05  WS-S-HOLD-WHY            PIC X(40).
           05  WS-S-DUP                 PIC X(1) VALUE 'N'.
           05  WS-S-NAME                PIC X(62).
           05  WS-S-ADV-NAME            PIC X(40).
           05  WS-S-TYPE-DESC           PIC X(24).
           05  WS-AI                    PIC S9(5) COMP.
           05  WS-CI                    PIC S9(5) COMP.
           05  WS-FOUND                 PIC X(1).
           05  WS-I                     PIC S9(5) COMP.
           05  WS-J                     PIC S9(5) COMP.
           05  WS-K                     PIC S9(5) COMP.
           05  WS-IX                    PIC S9(5) COMP.
      * VALUE-CHANGE SUMMARY (RPTB1200, RPT-BR-002)
       01  WS-VC.
           05  WS-VC-BEG                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-BEG-DATE           PIC 9(8) VALUE 0.
           05  WS-VC-BEG-SRC            PIC X(4) VALUE SPACES.
           05  WS-VC-END                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-END-DATE           PIC 9(8) VALUE 0.
           05  WS-VC-END-SRC            PIC X(4) VALUE SPACES.
           05  WS-VC-DEP                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-WD                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-INC                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-FEE                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-CHG                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-CALC               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-DIFF               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-COMP               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-COMP-DIFF          PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-MV-END             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-CASH-END           PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-SWEEP-END          PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-MARGIN-END         PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-SHORT-END          PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-PEND-END           PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-AI-END             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-YTD-DEP            PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-YTD-WD             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-YTD-INC            PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-YTD-FEE            PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-VC-DAYS               PIC S9(5) COMP VALUE 0.
           05  WS-BEG-IX                PIC S9(5) COMP VALUE 0.
           05  WS-END-IX                PIC S9(5) COMP VALUE 0.
           05  WS-FIRST-IX              PIC S9(5) COMP VALUE 0.
      * ACTIVITY LINES (RPTB1300)
       01  WS-ACT-TAB.
           05  WS-ACT-N                 PIC S9(5) COMP VALUE 0.
           05  WS-ACT-E OCCURS 400.
               10  WX-DATE              PIC 9(8).
               10  WX-SEQ               PIC 9(2).
               10  WX-KIND              PIC X(4).
               10  WX-DESC              PIC X(40).
               10  WX-SEC               PIC X(12).
               10  WX-QTY               PIC S9(13)V9(4) COMP-3.
               10  WX-PRICE             PIC S9(9)V9(6) COMP-3.
               10  WX-AMOUNT            PIC S9(13)V99 COMP-3.
               10  WX-REF               PIC X(20).
               10  WX-CLASS             PIC X(1).
           05  WS-ACT-BUY               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-ACT-SELL              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-ACT-COMM              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-ACT-FEES              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-ACT-TRADES            PIC S9(5) COMP VALUE 0.
           05  WS-ACT-CANCELLED         PIC S9(5) COMP VALUE 0.
      * HOLDINGS LINES (RPTB1400)
       01  WS-HLD-TAB.
           05  WS-HLD-N                 PIC S9(5) COMP VALUE 0.
           05  WS-HLD-E OCCURS 200.
               10  WH-SEC               PIC X(12).
               10  WH-DESC              PIC X(40).
               10  WH-CLASS             PIC X(2).
               10  WH-QTY               PIC S9(13)V9(4) COMP-3.
               10  WH-PRICE             PIC S9(9)V9(6) COMP-3.
               10  WH-PRICE-DATE        PIC 9(8).
               10  WH-MV                PIC S9(13)V99 COMP-3.
               10  WH-AI                PIC S9(11)V99 COMP-3.
               10  WH-BASIS             PIC S9(13)V99 COMP-3.
               10  WH-BASIS-COV         PIC S9(13)V99 COMP-3.
               10  WH-BASIS-NCV         PIC S9(13)V99 COMP-3.
               10  WH-UNREAL            PIC S9(13)V99 COMP-3.
               10  WH-EST-INC           PIC S9(13)V99 COMP-3.
               10  WH-YIELD             PIC S9(3)V9(4) COMP-3.
               10  WH-FLAG              PIC X(8).
               10  WH-LOTS              PIC 9(4).
               10  WH-COVER             PIC X(1).
               10  WH-PCT               PIC S9(3)V99 COMP-3.
           05  WS-HLD-MV                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-HLD-BASIS             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-HLD-UNREAL            PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-HLD-INC               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-HLD-AI                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-HLD-FOOTNOTE          PIC X(1) VALUE 'N'.
           05  WS-HLD-FVNOTE            PIC X(1) VALUE 'N'.
      * INCOME SUMMARY (RPTB1500)
       01  WS-INC.
           05  WS-INC-DIV               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-INT               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-SWEEP             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-OTHER             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-WHT               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-TOTAL             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-ACCR              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-N                 PIC S9(5) COMP VALUE 0.
           05  WS-INC-YTD               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-YTD-DIV           PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-YTD-INT           PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-YTD-WHT           PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-INC-QTD               PIC S9(13)V99 COMP-3 VALUE 0.
      * PERFORMANCE (RPTB1600)
       01  WS-PERF.
           05  WS-PF-HAVE-M             PIC X(1) VALUE 'N'.
           05  WS-PF-HAVE-Y             PIC X(1) VALUE 'N'.
           05  WS-PF-M-NET              PIC S9(5)V9(10) COMP-3 VALUE 0.
           05  WS-PF-M-GROSS            PIC S9(5)V9(10) COMP-3 VALUE 0.
           05  WS-PF-Y-NET              PIC S9(5)V9(10) COMP-3 VALUE 0.
           05  WS-PF-Y-GROSS            PIC S9(5)V9(10) COMP-3 VALUE 0.
           05  WS-PF-Q-NET              PIC S9(5)V9(10) COMP-3 VALUE 0.
           05  WS-PF-Q-GROSS            PIC S9(5)V9(10) COMP-3 VALUE 0.
           05  WS-PF-SI-NET             PIC S9(5)V9(10) COMP-3 VALUE 0.
           05  WS-PF-ANN                PIC X(1) VALUE 'N'.
      * FEES (RPTB1700)
       01  WS-FEE.
           05  WS-FEE-ADV               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-FEE-OTHER             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-FEE-TOTAL             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-FEE-N                 PIC S9(5) COMP VALUE 0.
      * REALISED GAINS (LOT RELIEF), ALLOCATION, LOT DETAIL
       01  WS-RG.
           05  WS-RG-N                  PIC S9(5) COMP VALUE 0.
           05  WS-RG-REVERSED           PIC S9(5) COMP VALUE 0.
           05  WS-RG-PROCEEDS           PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RG-BASIS              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RG-ST                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RG-LT                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RG-WASH               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RG-YTD-ST             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RG-YTD-LT             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RG-YTD-N              PIC S9(5) COMP VALUE 0.
           05  WS-RG-DATE               PIC 9(8).
           05  WS-RG-FOUND              PIC X(1).
           05  WS-RG-MISMATCH           PIC S9(5) COMP VALUE 0.
       01  WS-ALLOC.
           05  WS-AL-N                  PIC S9(4) COMP VALUE 0.
           05  WS-AL-E OCCURS 12.
               10  WS-AL-CLASS          PIC X(2).
               10  WS-AL-MV             PIC S9(13)V99 COMP-3.
               10  WS-AL-BASIS          PIC S9(13)V99 COMP-3.
               10  WS-AL-CNT            PIC 9(4).
           05  WS-AL-CASH               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-AL-TOTAL              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-AL-PCT                PIC S9(3)V99 COMP-3 VALUE 0.
           05  WS-AL-FOUND              PIC X(1).
       01  WS-LOTD.
           05  WS-LD-N                  PIC S9(5) COMP VALUE 0.
           05  WS-LD-QTY                PIC S9(13)V9(4) COMP-3 VALUE 0.
           05  WS-LD-BASIS              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-LD-MV                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-LD-DAYS               PIC S9(7) COMP VALUE 0.
           05  WS-LD-TERM               PIC X(1).
       01  WS-NOTE.
           05  WS-NT-N                  PIC S9(4) COMP VALUE 0.
           05  WS-NT-RST                PIC S9(4) COMP VALUE 0.
           05  WS-NT-DAYS               PIC S9(7) COMP VALUE 0.
       01  WS-HH.
           05  WS-HH-N                  PIC S9(4) COMP VALUE 0.
           05  WS-HH-E OCCURS 300.
               10  WS-HH-ID             PIC X(10).
               10  WS-HH-STMTS          PIC 9(4).
               10  WS-HH-ACCTS          PIC 9(4).
               10  WS-HH-BEG            PIC S9(15)V99 COMP-3.
               10  WS-HH-END            PIC S9(15)V99 COMP-3.
               10  WS-HH-INC            PIC S9(15)V99 COMP-3.
               10  WS-HH-CHG            PIC S9(15)V99 COMP-3.
           05  WS-HH-SAVE.
               10  FILLER               PIC X(10).
               10  FILLER               PIC 9(4).
               10  FILLER               PIC 9(4).
               10  FILLER               PIC S9(15)V99 COMP-3.
               10  FILLER               PIC S9(15)V99 COMP-3.
               10  FILLER               PIC S9(15)V99 COMP-3.
               10  FILLER               PIC S9(15)V99 COMP-3.
           05  WS-HH-FOUND              PIC S9(4) COMP VALUE 0.
           05  WS-HH-TOTAL              PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-CONF.
           05  WS-CF-N                  PIC S9(5) COMP VALUE 0.
           05  WS-CF-PRINC              PIC S9(5) COMP VALUE 0.
           05  WS-CF-AGENT              PIC S9(5) COMP VALUE 0.
           05  WS-CF-UNSOL              PIC S9(5) COMP VALUE 0.
           05  WS-CF-LATE               PIC S9(5) COMP VALUE 0.
           05  WS-CF-AI                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-CF-DISC               PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-PEND.
           05  WS-PD-N                  PIC S9(5) COMP VALUE 0.
           05  WS-PD-BUY                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-PD-SELL               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-PD-NET                PIC S9(13)V99 COMP-3 VALUE 0.
      * PAGE CONTROL AND PRINT LINE
       01  WS-PAGE.
           05  WS-PAGE-NO               PIC 9(3) VALUE 0.
           05  WS-LINE-NO               PIC 9(3) VALUE 0.
           05  WS-PAGE-MAX              PIC 9(3) VALUE 58.
           05  WS-STMT-LINES            PIC 9(4) VALUE 0.
           05  WS-STMT-PAGES            PIC 9(3) VALUE 0.
       01  WS-L.
           05  WS-L-CC                  PIC X(1) VALUE ' '.
           05  WS-L-TEXT                PIC X(132) VALUE SPACES.
       01  WS-C.
           05  WS-C-CC                  PIC X(1) VALUE ' '.
           05  WS-C-TEXT                PIC X(132) VALUE SPACES.
      * EDIT FIELDS
       01  WS-D-ACCT-N                    PIC Z(4)9.
       01  WS-D-CLNT-N                    PIC Z(4)9.
       01  WS-D-AVAL-N                    PIC Z(4)9.
       01  WS-D-VDLY-N                    PIC Z(4)9.
       01  WS-D-LOT-N                     PIC Z(4)9.
       01  WS-D-POS-N                     PIC Z(4)9.
       01  WS-D-TRD-N                     PIC Z(4)9.
       01  WS-D-SEC-N                     PIC Z(4)9.
       01  WS-D-BOND-N                    PIC Z(4)9.
       01  WS-D-RET-N                     PIC Z(4)9.
       01  WS-D-BAL-N                     PIC Z(4)9.
       01  WS-D-ACCR-N                    PIC Z(4)9.
       01  WS-D-ENTL-N                    PIC Z(4)9.
       01  WS-D-INV-N                     PIC Z(4)9.
       01  WS-D-BANK-N                    PIC Z(4)9.
       01  WS-D-ADV-N                     PIC Z(4)9.
       01  WS-CLASS-NAME                PIC X(24) VALUE SPACES.
       01  WS-SORT-SAVE                 PIC X(200).
       01  WS-CHAIN-NET                 PIC S9(5)V9(10) COMP-3 VALUE 1.
       01  WS-CHAIN-GROSS               PIC S9(5)V9(10) COMP-3 VALUE 1.
       01  WS-OPEN-YEAR                 PIC 9(4) VALUE 0.
       01  WS-LOT-QTY                   PIC S9(13)V9(4) COMP-3 VALUE 0.
       01  WS-EDIT.
           05  WS-E-AMT                 PIC ---,---,---,--9.99.
           05  WS-E-AMT6                PIC ---,---,--9.99.
           05  WS-E-AMTS                PIC ----,--9.99.
           05  WS-E-AMT2                PIC ---,---,---,--9.99.
           05  WS-E-AMT3                PIC ---,---,---,--9.99.
           05  WS-E-AMT4                PIC ---,---,---,--9.99.
           05  WS-E-AMT5                PIC --,---,---,--9.99.
           05  WS-E-QTY                 PIC ---,---,--9.9999.
           05  WS-E-PRICE               PIC ---,--9.999999.
           05  WS-E-PCT                 PIC ---9.99.
           05  WS-E-RET                 PIC ---9.9999.
           05  WS-E-DATE                PIC X(10).
           05  WS-E-DATE2               PIC X(10).
           05  WS-E-DATE3               PIC X(10).
           05  WS-E-CNT                 PIC Z,ZZZ,ZZ9.
           05  WS-E-CNT2                PIC Z,ZZZ,ZZ9.
           05  WS-E-PAGE                PIC ZZ9.
           05  WS-D8                    PIC 9(8).
           05  WS-D8X REDEFINES WS-D8.
               10  WS-D8-YYYY           PIC 9(4).
               10  WS-D8-MM             PIC 9(2).
               10  WS-D8-DD             PIC 9(2).
           05  WS-YEARS                 PIC 9(2).
           05  WS-PLUS                  PIC 9(8).
           05  WS-WORK-AMT              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-WORK-QTY              PIC S9(13)V9(4) COMP-3 VALUE 0.
           05  WS-WORK-PCT              PIC S9(5)V9(6) COMP-3 VALUE 0.
      * RUN COUNTERS AND CONTROL TOTALS
       01  WS-CNT.
           05  WS-N-ACCTS               PIC 9(7) VALUE 0.
           05  WS-N-SELECTED            PIC 9(7) VALUE 0.
           05  WS-N-ACTIVITY            PIC 9(7) VALUE 0.
           05  WS-N-QUARTER             PIC 9(7) VALUE 0.
           05  WS-N-NOT-DUE             PIC 9(7) VALUE 0.
           05  WS-N-HOUSE               PIC 9(7) VALUE 0.
           05  WS-N-INLIEU              PIC 9(7) VALUE 0.
           05  WS-N-PRODUCED            PIC 9(7) VALUE 0.
           05  WS-N-SUPPRESSED          PIC 9(7) VALUE 0.
           05  WS-N-DUP                 PIC 9(7) VALUE 0.
           05  WS-N-HELD                PIC 9(7) VALUE 0.
           05  WS-N-EDEL                PIC 9(7) VALUE 0.
           05  WS-N-MAIL                PIC 9(7) VALUE 0.
           05  WS-N-PAGES               PIC 9(7) VALUE 0.
           05  WS-N-REPRINT             PIC 9(7) VALUE 0.
       01  WS-TOT.
           05  WS-T-BEG                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-END                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-DEP                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-WD                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-INC                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-CHG                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-FEE                 PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-SUP-END             PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RPTR1800' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 0100-PARSE-PARM
           IF WS-P-BAD = 'Y'
               DISPLAY 'RPTR1800 INVALID PARM ' WS-P-WHY
               MOVE 12 TO RETURN-CODE
               GOBACK
           END-IF
           PERFORM 0200-SET-PERIOD
           IF WS-P-BAD = 'Y'
               DISPLAY 'RPTR1800 INVALID PERIOD ' WS-P-WHY
               MOVE 12 TO RETURN-CODE
               GOBACK
           END-IF
           PERFORM 0300-OPEN-FILES
           PERFORM 1000-LOAD-ALL
           PERFORM 0400-STREAM-HEADER
           PERFORM 0500-CONTROL-HEADER
           PERFORM VARYING WS-AI FROM 1 BY 1
                     UNTIL WS-AI > WS-ACCT-N
               PERFORM 2000-SELECT-ACCOUNT
               IF WS-S-REASON = 'ACTV' OR WS-S-REASON = 'QPOS'
                   PERFORM 2500-ONE-STATEMENT
               END-IF
           END-PERFORM
           PERFORM 0600-STREAM-TRAILER
           PERFORM 0700-CONTROL-REPORT
           PERFORM 0800-DISPLAY-TOTALS
           PERFORM 0900-CLOSE-FILES
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
      * PARM: TOKENS SEPARATED BY /. A TOKEN M OR Q IS THE CYCLE, *
      * MYYYYMM / QYYYYMM OR YYYYMM THE CYCLE AND PERIOD, REPRINT A    *
      * REPRINT REQUEST, AC... A SINGLE ACCOUNT.                       *
      *----------------------------------------------------------------*
       0100-PARSE-PARM.
           MOVE RX-PARM TO WS-PARM-TEXT
      * AN UNRESOLVED PROC SYMBOLIC MEANS NO PARM WAS SUPPLIED
           IF WS-PARM-TEXT(1:1) = '&'
               MOVE SPACES TO WS-PARM-TEXT
           END-IF
           MOVE SPACES TO WS-P-TOKENS
           MOVE 0 TO WS-P-NTOK WS-P-LEN
           MOVE 1 TO WS-P-J
           PERFORM VARYING WS-P-I FROM 1 BY 1 UNTIL WS-P-I > 100
               IF WS-PARM-TEXT(WS-P-I:1) = ','
                  OR WS-PARM-TEXT(WS-P-I:1) = '/'
                  OR WS-PARM-TEXT(WS-P-I:1) = ';'
                  OR WS-P-I = 100
                   IF WS-P-LEN > 0 AND WS-P-NTOK < 4
                       ADD 1 TO WS-P-NTOK
                   END-IF
                   MOVE 0 TO WS-P-LEN
                   MOVE 1 TO WS-P-J
               ELSE
                   IF WS-PARM-TEXT(WS-P-I:1) NOT = ' '
                       IF WS-P-LEN = 0 AND WS-P-NTOK = 4
                           MOVE 'Y' TO WS-P-BAD
                           MOVE 'TOO MANY PARM TOKENS' TO WS-P-WHY
                       END-IF
                       ADD 1 TO WS-P-LEN
                       IF WS-P-NTOK < 4 AND WS-P-J <= 20
                           MOVE WS-PARM-TEXT(WS-P-I:1)
                             TO WS-P-TOK(WS-P-NTOK + 1)(WS-P-J:1)
                           ADD 1 TO WS-P-J
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-P-K FROM 1 BY 1 UNTIL WS-P-K > WS-P-NTOK
               EVALUATE TRUE
                   WHEN WS-P-TOK(WS-P-K) = 'M' OR WS-P-TOK(WS-P-K) = 'Q'
                       MOVE WS-P-TOK(WS-P-K)(1:1) TO WS-CYCLE
                       MOVE 'Y' TO WS-CYCLE-GIVEN
                   WHEN WS-P-TOK(WS-P-K) = 'REPRINT'
                       MOVE 'Y' TO WS-REPRINT
                   WHEN WS-P-TOK(WS-P-K)(1:2) = 'AC'
                       MOVE WS-P-TOK(WS-P-K)(1:10) TO WS-ONE-ACCT
                   WHEN WS-P-TOK(WS-P-K)(1:6) IS NUMERIC
                       MOVE WS-P-TOK(WS-P-K)(1:6) TO WS-PER-YYYYMM
                       MOVE 'Y' TO WS-PERIOD-GIVEN
                   WHEN (WS-P-TOK(WS-P-K)(1:1) = 'M'
                         OR WS-P-TOK(WS-P-K)(1:1) = 'Q')
                        AND WS-P-TOK(WS-P-K)(2:6) IS NUMERIC
                       MOVE WS-P-TOK(WS-P-K)(1:1) TO WS-CYCLE
                       MOVE 'Y' TO WS-CYCLE-GIVEN
                       MOVE WS-P-TOK(WS-P-K)(2:6) TO WS-PER-YYYYMM
                       MOVE 'Y' TO WS-PERIOD-GIVEN
                   WHEN OTHER
                       MOVE 'Y' TO WS-P-BAD
                       STRING 'UNKNOWN TOKEN ' WS-P-TOK(WS-P-K)
                           DELIMITED BY SIZE INTO WS-P-WHY
               END-EVALUATE
           END-PERFORM.
      *----------------------------------------------------------------*
      * PERIOD: THE MONTH NAMED, ELSE THE MONTH BEFORE THE BUSINESS    *
      * DATE. A QUARTERLY CYCLE NEEDS A QUARTER-END MONTH.             *
      *----------------------------------------------------------------*
       0200-SET-PERIOD.
           MOVE RX-BUS-DATE TO WS-BD8
           IF WS-PERIOD-GIVEN NOT = 'Y'
               MOVE WS-BD-YYYY TO WS-PER-YYYY
               MOVE WS-BD-MM TO WS-PER-MM
               IF WS-PER-MM = 1
                   MOVE 12 TO WS-PER-MM
                   SUBTRACT 1 FROM WS-PER-YYYY
               ELSE
                   SUBTRACT 1 FROM WS-PER-MM
               END-IF
           END-IF
           IF WS-PER-MM < 1 OR WS-PER-MM > 12
               MOVE 'Y' TO WS-P-BAD
               MOVE 'PERIOD MONTH NOT 01-12' TO WS-P-WHY
               EXIT PARAGRAPH
           END-IF
           IF WS-PER-YYYY < 2000 OR WS-PER-YYYY > 2099
               MOVE 'Y' TO WS-P-BAD
               MOVE 'PERIOD YEAR OUT OF RANGE' TO WS-P-WHY
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-QTR-END-MONTH
           EVALUATE WS-PER-MM
               WHEN 3
               WHEN 6
               WHEN 9
               WHEN 12
                   MOVE 'Y' TO WS-QTR-END-MONTH
           END-EVALUATE
           IF WS-CYCLE-GIVEN NOT = 'Y'
               IF WS-QTR-END-MONTH = 'Y'
                   MOVE 'Q' TO WS-CYCLE
               ELSE
                   MOVE 'M' TO WS-CYCLE
               END-IF
           END-IF
           IF WS-CYCLE-QUARTER AND WS-QTR-END-MONTH NOT = 'Y'
               MOVE 'Y' TO WS-P-BAD
               MOVE 'QUARTERLY CYCLE NEEDS A QUARTER END MONTH'
                 TO WS-P-WHY
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-QTR-NO = (WS-PER-MM + 2) / 3
           PERFORM 0210-MONTH-LENGTH
           COMPUTE WS-PER-START = WS-PER-YYYYMM * 100 + 1
           COMPUTE WS-PER-END = WS-PER-YYYYMM * 100 + WS-DAYS-IN-MONTH
           COMPUTE WS-PER-KEY = WS-PER-YYYYMM * 100
           COMPUTE WS-QTR-START =
               WS-PER-YYYY * 10000 + (WS-QTR-NO - 1) * 300 + 100 + 1
           COMPUTE WS-YTD-START = WS-PER-YYYY * 10000 + 101
           DISPLAY 'RPTR1800 CYCLE ' WS-CYCLE ' PERIOD ' WS-PER-START
                   '-' WS-PER-END ' QUARTER ' WS-QTR-NO
                   ' ACCOUNT ' WS-ONE-ACCT ' REPRINT ' WS-REPRINT.
       0210-MONTH-LENGTH.
           MOVE WS-MONTH-LEN(WS-PER-MM) TO WS-DAYS-IN-MONTH
           IF WS-PER-MM = 2
               PERFORM 0220-LEAP-YEAR
               IF WS-LEAP = 'Y'
                   MOVE 29 TO WS-DAYS-IN-MONTH
               END-IF
           END-IF.
       0220-LEAP-YEAR.
           MOVE 'N' TO WS-LEAP
           DIVIDE WS-PER-YYYY BY 4 GIVING WS-QUOT
               REMAINDER WS-REM4
           DIVIDE WS-PER-YYYY BY 100 GIVING WS-QUOT
               REMAINDER WS-REM100
           DIVIDE WS-PER-YYYY BY 400 GIVING WS-QUOT
               REMAINDER WS-REM400
           IF WS-REM400 = 0
               MOVE 'Y' TO WS-LEAP
           ELSE
               IF WS-REM4 = 0 AND WS-REM100 NOT = 0
                   MOVE 'Y' TO WS-LEAP
               END-IF
           END-IF.
       0300-OPEN-FILES.
           OPEN INPUT RELF-FILE
           OPEN INPUT ACCT-FILE CLNT-FILE AVAL-FILE VDLY-FILE
                      LOT-FILE POS-FILE TRD-FILE SEC-FILE BOND-FILE
                      RET-FILE BAL-FILE ACCR-FILE ENTL-FILE INV-FILE
                      BANK-FILE ADV-FILE
           OPEN I-O DIDX-FILE
           OPEN OUTPUT STMT-FILE CTRL-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-AC NOT = '00' AND WS-FS-AC NOT = '97'
               PERFORM 0310-OPEN-ABEND
           END-IF
           IF WS-FS-CC NOT = '00' AND WS-FS-CC NOT = '97'
               PERFORM 0310-OPEN-ABEND
           END-IF
           IF WS-FS-AV NOT = '00' AND WS-FS-AV NOT = '97'
               PERFORM 0310-OPEN-ABEND
           END-IF
           IF WS-FS-VD NOT = '00' AND WS-FS-VD NOT = '97'
               PERFORM 0310-OPEN-ABEND
           END-IF
           IF WS-FS-LM NOT = '00' AND WS-FS-LM NOT = '97'
               PERFORM 0310-OPEN-ABEND
           END-IF
           IF WS-FS-TR NOT = '00' AND WS-FS-TR NOT = '97'
               PERFORM 0310-OPEN-ABEND
           END-IF
           IF WS-FS-DX NOT = '00' AND WS-FS-DX NOT = '97'
               PERFORM 0310-OPEN-ABEND
           END-IF.
       0310-OPEN-ABEND.
           MOVE 'U0101' TO RX-ABEND-CODE
           STRING 'OPEN FAILED AC ' WS-FS-AC ' CC ' WS-FS-CC
                  ' AV ' WS-FS-AV ' VD ' WS-FS-VD ' LM ' WS-FS-LM
                  ' TR ' WS-FS-TR ' DX ' WS-FS-DX
                  DELIMITED BY SIZE INTO RX-ABEND-REASON
           PERFORM 9900-ABEND.
       0900-CLOSE-FILES.
           CLOSE RELF-FILE
           CLOSE ACCT-FILE CLNT-FILE AVAL-FILE VDLY-FILE
                 LOT-FILE POS-FILE TRD-FILE SEC-FILE BOND-FILE
                 RET-FILE BAL-FILE ACCR-FILE ENTL-FILE INV-FILE
                 BANK-FILE ADV-FILE DIDX-FILE
                 STMT-FILE CTRL-FILE REJECT-FILE AUDHIST-FILE.
      *----------------------------------------------------------------*
      * RPTB1100 DATA ASSEMBLY: LOAD EVERY SOURCE INTO TABLES          *
      *----------------------------------------------------------------*
       1000-LOAD-ALL.
           PERFORM 1010-LOAD-ACCOUNTS
           PERFORM 1020-LOAD-CLIENTS
           PERFORM 1030-LOAD-ACCTVAL
           PERFORM 1040-LOAD-VALDLY
           PERFORM 1050-LOAD-LOTS
           PERFORM 1060-LOAD-POSITIONS
           PERFORM 1070-LOAD-TRADES
           PERFORM 1080-LOAD-SECURITIES
           PERFORM 1090-LOAD-BONDS
           PERFORM 1100-LOAD-RETURNS
           PERFORM 1110-LOAD-BALANCES
           PERFORM 1120-LOAD-ACCRUALS
           PERFORM 1130-LOAD-ENTITLEMENTS
           PERFORM 1140-LOAD-INVOICES
           PERFORM 1150-LOAD-BANKS
           PERFORM 1160-LOAD-ADVISORS
           PERFORM 1170-LOAD-RELIEF
           MOVE WS-ACCT-N TO WS-D-ACCT-N
           MOVE WS-CLNT-N TO WS-D-CLNT-N
           MOVE WS-AVAL-N TO WS-D-AVAL-N
           MOVE WS-VDLY-N TO WS-D-VDLY-N
           MOVE WS-LOT-N TO WS-D-LOT-N
           MOVE WS-POS-N TO WS-D-POS-N
           MOVE WS-TRD-N TO WS-D-TRD-N
           MOVE WS-SEC-N TO WS-D-SEC-N
           MOVE WS-BOND-N TO WS-D-BOND-N
           MOVE WS-RET-N TO WS-D-RET-N
           MOVE WS-BAL-N TO WS-D-BAL-N
           MOVE WS-ACCR-N TO WS-D-ACCR-N
           MOVE WS-ENTL-N TO WS-D-ENTL-N
           MOVE WS-INV-N TO WS-D-INV-N
           MOVE WS-BANK-N TO WS-D-BANK-N
           MOVE WS-ADV-N TO WS-D-ADV-N
           DISPLAY 'RPTR1800 LOADED ACCTS ' WS-D-ACCT-N ' CLIENTS '
                   WS-D-CLNT-N ' VALUES ' WS-D-AVAL-N ' VALDLY '
                   WS-D-VDLY-N
                   ' LOTS ' WS-D-LOT-N ' POS ' WS-D-POS-N ' TRADES '
                   WS-D-TRD-N.
           DISPLAY 'RPTR1800 LOADED SECS ' WS-D-SEC-N ' BONDS '
                   WS-D-BOND-N
                   ' RETURNS ' WS-D-RET-N ' BALANCES ' WS-D-BAL-N
                   ' ACCRUALS ' WS-D-ACCR-N ' ENTL ' WS-D-ENTL-N
                   ' INVOICES ' WS-D-INV-N ' BANKS ' WS-D-BANK-N
                   ' ADVISORS ' WS-D-ADV-N.
       1010-LOAD-ACCOUNTS.
           PERFORM UNTIL WS-EOF-AC = 'Y'
               READ ACCT-FILE INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-EOF-AC
               END-READ
               IF WS-EOF-AC NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-ACCT-N >= 300
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-ACCT-N
                   MOVE WS-ACCT-N TO WS-I
                   INITIALIZE WS-ACCT-E(WS-I)
                   MOVE AC-ACCOUNT-NO    TO WA-ACCT(WS-I)
                   MOVE AC-CLIENT-ID     TO WA-CLIENT(WS-I)
                   MOVE AC-HOUSEHOLD-ID  TO WA-HH(WS-I)
                   MOVE AC-ACCT-TYPE     TO WA-TYPE(WS-I)
                   MOVE AC-STATUS        TO WA-STATUS(WS-I)
                   MOVE AC-OPEN-DATE     TO WA-OPEN-DATE(WS-I)
                   MOVE AC-STATUS-DATE   TO WA-STATUS-DATE(WS-I)
                   MOVE AC-PRIMARY-ADV   TO WA-ADV(WS-I)
                   MOVE AC-BRANCH        TO WA-BRANCH(WS-I)
                   MOVE AC-LOT-METHOD    TO WA-LOT-METHOD(WS-I)
                   MOVE AC-EDELIVERY     TO WA-EDELIV(WS-I)
                   MOVE AC-STMT-IN-LIEU  TO WA-IN-LIEU(WS-I)
                   MOVE AC-ADV-FEE-SCHED TO WA-FEE-SCHED(WS-I)
                   MOVE AC-REGISTRATION  TO WA-REG(WS-I)
                   MOVE AC-SWEEP-FLAG    TO WA-SWEEP-FLAG(WS-I)
                   MOVE AC-MARGIN-AGREEMENT TO WA-MARGIN-AGR(WS-I)
                   MOVE AC-NRA-FLAG      TO WA-NRA(WS-I)
                   MOVE AC-TIN-STATUS    TO WA-TIN-STATUS(WS-I)
                   MOVE AC-CLIENT-AGE    TO WA-CLIENT-AGE(WS-I)
                   MOVE AC-KYC-NEXT-REVIEW TO WA-KYC-NEXT(WS-I)
                   PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 5
                       MOVE AC-RST-CODE(WS-J) TO WA-RST-CODE(WS-I, WS-J)
                       MOVE AC-RST-EXPIRY(WS-J)
                         TO WA-RST-EXPIRY(WS-I, WS-J)
                   END-PERFORM
               END-IF
           END-PERFORM.
       1020-LOAD-CLIENTS.
           PERFORM UNTIL WS-EOF-CC = 'Y'
               READ CLNT-FILE INTO CLI-CLIENT-REC
                   AT END MOVE 'Y' TO WS-EOF-CC
               END-READ
               IF WS-EOF-CC NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-CLNT-N >= 300
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-CLNT-N
                   MOVE WS-CLNT-N TO WS-I
                   INITIALIZE WS-CLNT-E(WS-I)
                   MOVE CC-CLIENT-ID   TO WC-CLIENT(WS-I)
                   MOVE CC-CLIENT-TYPE TO WC-TYPE(WS-I)
                   MOVE CC-FIRST-NAME  TO WC-FIRST(WS-I)
                   MOVE CC-LAST-NAME   TO WC-LAST(WS-I)
                   MOVE CC-ADDR-LINE1  TO WC-ADDR1(WS-I)
                   MOVE CC-ADDR-CITY   TO WC-CITY(WS-I)
                   MOVE CC-ADDR-STATE  TO WC-STATE(WS-I)
                   MOVE CC-ADDR-ZIP    TO WC-ZIP(WS-I)
                   MOVE CC-STATUS      TO WC-STATUS(WS-I)
                   MOVE CC-W9-STATUS   TO WC-W9(WS-I)
                   MOVE CC-NEXT-REVIEW-DATE TO WC-NEXT-REVIEW(WS-I)
               END-IF
           END-PERFORM.
       1030-LOAD-ACCTVAL.
           PERFORM UNTIL WS-EOF-AV = 'Y'
               READ AVAL-FILE INTO PRT-ACCTVAL-REC
                   AT END MOVE 'Y' TO WS-EOF-AV
               END-READ
               IF WS-EOF-AV NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-AVAL-N >= 4000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-AVAL-N
                   MOVE WS-AVAL-N TO WS-I
                   INITIALIZE WS-AVAL-E(WS-I)
                   MOVE AV-ACCOUNT-NO    TO WV-ACCT(WS-I)
                   MOVE AV-VAL-DATE      TO WV-DATE(WS-I)
                   MOVE AV-POS-CNT       TO WV-POS-CNT(WS-I)
                   MOVE AV-MV-TD         TO WV-MV-TD(WS-I)
                   MOVE AV-MV-SD         TO WV-MV-SD(WS-I)
                   MOVE AV-SHORT-MV      TO WV-SHORT-MV(WS-I)
                   MOVE AV-AI            TO WV-AI(WS-I)
                   MOVE AV-EQ-MV         TO WV-EQ-MV(WS-I)
                   MOVE AV-FI-MV         TO WV-FI-MV(WS-I)
                   MOVE AV-CASH          TO WV-CASH(WS-I)
                   MOVE AV-SWEEP         TO WV-SWEEP(WS-I)
                   MOVE AV-MARGIN-DEBIT  TO WV-MARGIN(WS-I)
                   MOVE AV-PENDING-FLOW  TO WV-PEND-FLOW(WS-I)
                   MOVE AV-PENDING-TRADE TO WV-PEND-TRADE(WS-I)
                   MOVE AV-ACCT-VALUE    TO WV-VALUE(WS-I)
                   MOVE AV-ACCT-VALUE-SD TO WV-VALUE-SD(WS-I)
                   MOVE AV-UNREAL        TO WV-UNREAL(WS-I)
                   MOVE AV-FLOW-IN       TO WV-FLOW-IN(WS-I)
                   MOVE AV-FLOW-OUT      TO WV-FLOW-OUT(WS-I)
                   MOVE AV-FEES          TO WV-FEES(WS-I)
                   MOVE AV-INCOME        TO WV-INCOME(WS-I)
                   MOVE AV-PRIOR-DATE    TO WV-PRIOR-DATE(WS-I)
                   MOVE AV-BMV           TO WV-BMV(WS-I)
                   MOVE AV-RET-NET       TO WV-RET-NET(WS-I)
                   MOVE AV-RET-GROSS     TO WV-RET-GROSS(WS-I)
                   MOVE AV-MTD-NET       TO WV-MTD-NET(WS-I)
                   MOVE AV-YTD-NET       TO WV-YTD-NET(WS-I)
                   MOVE AV-PERF-STATUS   TO WV-PERF-STATUS(WS-I)
               END-IF
           END-PERFORM.
       1040-LOAD-VALDLY.
           PERFORM UNTIL WS-EOF-VD = 'Y'
               READ VDLY-FILE INTO PRT-VALDLY-REC
                   AT END MOVE 'Y' TO WS-EOF-VD
               END-READ
               IF WS-EOF-VD NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-VDLY-N >= 6000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-VDLY-N
                   MOVE WS-VDLY-N TO WS-I
                   INITIALIZE WS-VDLY-E(WS-I)
                   MOVE VD-ACCOUNT-NO  TO WD-ACCT(WS-I)
                   MOVE VD-VAL-DATE    TO WD-DATE(WS-I)
                   MOVE VD-SECURITY-ID TO WD-SEC(WS-I)
                   MOVE VD-ASSET-CLASS TO WD-CLASS(WS-I)
                   MOVE VD-BUCKET      TO WD-BUCKET(WS-I)
                   MOVE VD-TD-QTY      TO WD-TD-QTY(WS-I)
                   MOVE VD-SD-QTY      TO WD-SD-QTY(WS-I)
                   MOVE VD-SHORT-QTY   TO WD-SHORT-QTY(WS-I)
                   MOVE VD-PRICE       TO WD-PRICE(WS-I)
                   MOVE VD-PRICE-DATE  TO WD-PRICE-DATE(WS-I)
                   MOVE VD-PRICE-MULT  TO WD-MULT(WS-I)
                   MOVE VD-MV-TD       TO WD-MV-TD(WS-I)
                   MOVE VD-MV-SD       TO WD-MV-SD(WS-I)
                   MOVE VD-AI          TO WD-AI(WS-I)
                   MOVE VD-MV-DIRTY    TO WD-DIRTY(WS-I)
                   MOVE VD-BASIS       TO WD-BASIS(WS-I)
                   MOVE VD-UNREAL      TO WD-UNREAL(WS-I)
                   MOVE VD-PRICE-FLAG  TO WD-FLAG(WS-I)
                   MOVE VD-STALE-DAYS  TO WD-STALE(WS-I)
               END-IF
           END-PERFORM.
       1050-LOAD-LOTS.
           PERFORM UNTIL WS-EOF-LM = 'Y'
               READ LOT-FILE INTO POS-LOT-REC
                   AT END MOVE 'Y' TO WS-EOF-LM
               END-READ
               IF WS-EOF-LM NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-LOT-N >= 3000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-LOT-N
                   MOVE WS-LOT-N TO WS-I
                   INITIALIZE WS-LOT-E(WS-I)
                   MOVE LM-ACCOUNT-NO    TO WL-ACCT(WS-I)
                   MOVE LM-SECURITY-ID   TO WL-SEC(WS-I)
                   MOVE LM-ACQUIRED-DATE TO WL-ACQ-DATE(WS-I)
                   MOVE LM-LOT-ID        TO WL-LOT-ID(WS-I)
                   MOVE LM-HOLDING-START TO WL-HOLD-START(WS-I)
                   MOVE LM-QTY-OPEN      TO WL-QTY-OPEN(WS-I)
                   MOVE LM-QTY-ORIG      TO WL-QTY-ORIG(WS-I)
                   MOVE LM-BASIS-TOTAL   TO WL-BASIS(WS-I)
                   MOVE LM-BASIS-PS      TO WL-BASIS-PS(WS-I)
                   MOVE LM-COVERED       TO WL-COVERED(WS-I)
                   MOVE LM-WASH-ADJ      TO WL-WASH(WS-I)
                   MOVE LM-STATUS        TO WL-STATUS(WS-I)
                   MOVE LM-CLOSE-DATE    TO WL-CLOSE-DATE(WS-I)
               END-IF
           END-PERFORM.
       1060-LOAD-POSITIONS.
           PERFORM UNTIL WS-EOF-PM = 'Y'
               READ POS-FILE INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-EOF-PM
               END-READ
               IF WS-EOF-PM NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-POS-N >= 2000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-POS-N
                   MOVE WS-POS-N TO WS-I
                   INITIALIZE WS-POS-E(WS-I)
                   MOVE PM-ACCOUNT-NO   TO WP-ACCT(WS-I)
                   MOVE PM-SECURITY-ID  TO WP-SEC(WS-I)
                   MOVE PM-TD-QTY       TO WP-TD-QTY(WS-I)
                   MOVE PM-SD-QTY       TO WP-SD-QTY(WS-I)
                   MOVE PM-SHORT-QTY    TO WP-SHORT-QTY(WS-I)
                   MOVE PM-TOTAL-BASIS  TO WP-BASIS(WS-I)
                   MOVE PM-OPEN-LOT-CNT TO WP-LOT-CNT(WS-I)
               END-IF
           END-PERFORM.
       1070-LOAD-TRADES.
           PERFORM UNTIL WS-EOF-TR = 'Y'
               READ TRD-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-EOF-TR
               END-READ
               IF WS-EOF-TR NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-TRD-N >= 3000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-TRD-N
                   MOVE WS-TRD-N TO WS-I
                   INITIALIZE WS-TRD-E(WS-I)
                   MOVE TR-TRADE-ID      TO WT-TRADE-ID(WS-I)
                   MOVE TR-ORIG-TRADE-ID TO WT-ORIG-ID(WS-I)
                   MOVE TR-REVERSAL-IND  TO WT-REVERSAL(WS-I)
                   MOVE TR-CURR-STATUS   TO WT-STATUS(WS-I)
                   MOVE TR-ACCOUNT-NO    TO WT-ACCT(WS-I)
                   MOVE TR-SIDE          TO WT-SIDE(WS-I)
                   MOVE TR-SECURITY-ID   TO WT-SEC(WS-I)
                   MOVE TR-SYMBOL        TO WT-SYMBOL(WS-I)
                   MOVE TR-ASSET-CLASS   TO WT-CLASS(WS-I)
                   MOVE TR-TRADE-DATE    TO WT-TRADE-DATE(WS-I)
                   MOVE TR-SETTLE-DATE   TO WT-SETTLE-DATE(WS-I)
                   MOVE TR-FILLED-QTY    TO WT-QTY(WS-I)
                   MOVE TR-AVG-PRICE     TO WT-PRICE(WS-I)
                   MOVE TR-PRINCIPAL     TO WT-PRINCIPAL(WS-I)
                   MOVE TR-COMMISSION    TO WT-COMM(WS-I)
                   MOVE TR-SEC-FEE       TO WT-SEC-FEE(WS-I)
                   MOVE TR-TAF-FEE       TO WT-TAF-FEE(WS-I)
                   MOVE TR-ACCRUED-INT   TO WT-AI(WS-I)
                   MOVE TR-NET-AMOUNT    TO WT-NET(WS-I)
                   MOVE TR-CONFIRM-STATUS TO WT-CONFIRM(WS-I)
                   MOVE TR-STL-STATUS    TO WT-STL-STATUS(WS-I)
                   MOVE TR-SOLICITED-IND TO WT-SOLICITED(WS-I)
                   MOVE TR-CAPACITY      TO WT-CAPACITY(WS-I)
                   MOVE TR-ACCRUED-INT   TO WT-ACCR-INT(WS-I)
                   MOVE TR-FEE-DISCOUNT-AMT TO WT-DISCOUNT(WS-I)
                   MOVE TR-ACT-SETTLE-DATE TO WT-ACT-SETTLE(WS-I)
               END-IF
           END-PERFORM.
      * LOT RELIEF: RL-LOT-KEY = ACCOUNT (10) + SECURITY (12) +
      * ACQUIRED DATE (8) + LOT ID (16)
       1170-LOAD-RELIEF.
           PERFORM UNTIL WS-EOF-RL = 'Y'
               READ RELF-FILE INTO POS-RELIEF-REC
                   AT END MOVE 'Y' TO WS-EOF-RL
               END-READ
               IF WS-EOF-RL NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-RELF-N >= 3000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-RELF-N
                   MOVE WS-RELF-N TO WS-I
                   INITIALIZE WS-RELF-E(WS-I)
                   MOVE RL-SELL-TRADE-ID  TO WL-RL-TRADE(WS-I)
                   MOVE RL-SEQ            TO WL-RL-SEQ(WS-I)
                   MOVE RL-LOT-KEY(1:10)  TO WL-RL-ACCT(WS-I)
                   MOVE RL-LOT-KEY(11:12) TO WL-RL-SEC(WS-I)
                   MOVE RL-LOT-KEY(23:8)  TO WL-RL-ACQ(WS-I)
                   MOVE RL-LOT-KEY(31:16) TO WL-RL-LOT(WS-I)
                   MOVE RL-QTY            TO WL-RL-QTY(WS-I)
                   MOVE RL-BASIS          TO WL-RL-BASIS(WS-I)
                   MOVE RL-PROCEEDS       TO WL-RL-PROCEEDS(WS-I)
                   MOVE RL-GAIN-ST        TO WL-RL-GAIN-ST(WS-I)
                   MOVE RL-GAIN-LT        TO WL-RL-GAIN-LT(WS-I)
                   MOVE RL-WASH-DISALLOWED TO WL-RL-WASH(WS-I)
                   MOVE RL-TERM           TO WL-RL-TERM(WS-I)
                   MOVE RL-METHOD         TO WL-RL-METHOD(WS-I)
                   MOVE RL-STATUS         TO WL-RL-STATUS(WS-I)
                   MOVE RL-BUS-DATE       TO WL-RL-BUS-DATE(WS-I)
               END-IF
           END-PERFORM.
       1900-TABLE-FULL.
           MOVE 'U0102' TO RX-ABEND-CODE
           MOVE 'IN-MEMORY TABLE CAPACITY EXCEEDED' TO RX-ABEND-REASON
           PERFORM 9900-ABEND.
       1080-LOAD-SECURITIES.
           PERFORM UNTIL WS-EOF-SM = 'Y'
               READ SEC-FILE INTO REF-SECMAST-REC
                   AT END MOVE 'Y' TO WS-EOF-SM
               END-READ
               IF WS-EOF-SM NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-SEC-N >= 1000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-SEC-N
                   MOVE WS-SEC-N TO WS-I
                   INITIALIZE WS-SEC-E(WS-I)
                   MOVE SM-SECURITY-ID  TO WS-SM-SEC(WS-I)
                   MOVE SM-CUSIP        TO WS-SM-CUSIP(WS-I)
                   MOVE SM-SYMBOL       TO WS-SM-SYMBOL(WS-I)
                   MOVE SM-DESCRIPTION  TO WS-SM-DESC(WS-I)
                   MOVE SM-ASSET-CLASS  TO WS-SM-CLASS(WS-I)
                   MOVE SM-SUB-TYPE     TO WS-SM-SUBTYPE(WS-I)
                   MOVE SM-PRICE-MULT   TO WS-SM-MULT(WS-I)
                   MOVE SM-STATUS       TO WS-SM-STATUS(WS-I)
                   MOVE SM-MATURITY-DATE TO WS-SM-MATURITY(WS-I)
               END-IF
           END-PERFORM.
       1090-LOAD-BONDS.
           PERFORM UNTIL WS-EOF-BT = 'Y'
               READ BOND-FILE INTO REF-BONDTERM-REC
                   AT END MOVE 'Y' TO WS-EOF-BT
               END-READ
               IF WS-EOF-BT NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-BOND-N >= 500
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-BOND-N
                   MOVE WS-BOND-N TO WS-I
                   INITIALIZE WS-BOND-E(WS-I)
                   MOVE BT-SECURITY-ID   TO WB-SEC(WS-I)
                   MOVE BT-COUPON-RATE   TO WB-COUPON(WS-I)
                   MOVE BT-COUPON-FREQ   TO WB-FREQ(WS-I)
                   MOVE BT-PAR           TO WB-PAR(WS-I)
                   MOVE BT-MATURITY-DATE TO WB-MATURITY(WS-I)
               END-IF
           END-PERFORM.
       1100-LOAD-RETURNS.
           PERFORM UNTIL WS-EOF-PF = 'Y'
               READ RET-FILE INTO PRT-RETURN-REC
                   AT END MOVE 'Y' TO WS-EOF-PF
               END-READ
               IF WS-EOF-PF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-RET-N >= 2000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-RET-N
                   MOVE WS-RET-N TO WS-I
                   INITIALIZE WS-RET-E(WS-I)
                   MOVE PF-ACCOUNT-NO  TO WR-ACCT(WS-I)
                   MOVE PF-PERIOD-TYPE TO WR-TYPE(WS-I)
                   MOVE PF-PERIOD      TO WR-PERIOD(WS-I)
                   MOVE PF-START-DATE  TO WR-START(WS-I)
                   MOVE PF-LAST-DATE   TO WR-LAST(WS-I)
                   MOVE PF-BMV         TO WR-BMV(WS-I)
                   MOVE PF-EMV         TO WR-EMV(WS-I)
                   MOVE PF-FLOWS       TO WR-FLOWS(WS-I)
                   MOVE PF-FEES        TO WR-FEES(WS-I)
                   MOVE PF-DAYS        TO WR-DAYS(WS-I)
                   MOVE PF-TWR-NET     TO WR-TWR-NET(WS-I)
                   MOVE PF-TWR-GROSS   TO WR-TWR-GROSS(WS-I)
               END-IF
           END-PERFORM.
       1110-LOAD-BALANCES.
           PERFORM UNTIL WS-EOF-CB = 'Y'
               READ BAL-FILE INTO CSH-BALANCE-REC
                   AT END MOVE 'Y' TO WS-EOF-CB
               END-READ
               IF WS-EOF-CB NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-BAL-N >= 300
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-BAL-N
                   MOVE WS-BAL-N TO WS-I
                   INITIALIZE WS-BAL-E(WS-I)
                   MOVE CB-ACCOUNT-NO     TO WBL-ACCT(WS-I)
                   MOVE CB-CASH-BAL       TO WBL-CASH(WS-I)
                   MOVE CB-SWEEP-BAL      TO WBL-SWEEP(WS-I)
                   MOVE CB-MARGIN-DEBIT   TO WBL-MARGIN(WS-I)
                   MOVE CB-SHORT-BAL      TO WBL-SHORT(WS-I)
                   MOVE CB-PENDING-CREDIT TO WBL-PEND-CR(WS-I)
                   MOVE CB-PENDING-DEBIT  TO WBL-PEND-DR(WS-I)
                   MOVE CB-LAST-MOVE-DATE TO WBL-LAST-MOVE(WS-I)
               END-IF
           END-PERFORM.
       1120-LOAD-ACCRUALS.
           PERFORM UNTIL WS-EOF-CA = 'Y'
               READ ACCR-FILE INTO CSH-ACCRUAL-REC
                   AT END MOVE 'Y' TO WS-EOF-CA
               END-READ
               IF WS-EOF-CA NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-ACCR-N >= 600
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-ACCR-N
                   MOVE WS-ACCR-N TO WS-I
                   INITIALIZE WS-ACCR-E(WS-I)
                   MOVE CA-ACCOUNT-NO  TO WCA-ACCT(WS-I)
                   MOVE CA-TYPE        TO WCA-TYPE(WS-I)
                   MOVE CA-PERIOD      TO WCA-PERIOD(WS-I)
                   MOVE CA-STATUS      TO WCA-STATUS(WS-I)
                   MOVE CA-SEG-RATE    TO WCA-RATE(WS-I)
                   MOVE CA-MTD-ACCR    TO WCA-MTD(WS-I)
                   MOVE CA-CLOSED-ACCR TO WCA-CLOSED(WS-I)
                   MOVE CA-LAST-BAL    TO WCA-LAST-BAL(WS-I)
               END-IF
           END-PERFORM.
       1130-LOAD-ENTITLEMENTS.
           PERFORM UNTIL WS-EOF-EN = 'Y'
               READ ENTL-FILE INTO CPA-ENTL-REC
                   AT END MOVE 'Y' TO WS-EOF-EN
               END-READ
               IF WS-EOF-EN NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-ENTL-N >= 2000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-ENTL-N
                   MOVE WS-ENTL-N TO WS-I
                   INITIALIZE WS-ENTL-E(WS-I)
                   MOVE EN-EVENT-ID     TO WE-EVENT(WS-I)
                   MOVE EN-ACCOUNT-NO   TO WE-ACCT(WS-I)
                   MOVE EN-SECURITY-ID  TO WE-SEC(WS-I)
                   MOVE EN-EVENT-TYPE   TO WE-TYPE(WS-I)
                   MOVE EN-ENTITLED-QTY TO WE-QTY(WS-I)
                   MOVE EN-GROSS-CASH   TO WE-GROSS(WS-I)
                   MOVE EN-WHT-CODE     TO WE-WHT-CODE(WS-I)
                   MOVE EN-WHT-AMOUNT   TO WE-WHT(WS-I)
                   MOVE EN-NET-CASH     TO WE-NET(WS-I)
                   MOVE EN-PAY-DATE     TO WE-PAY-DATE(WS-I)
                   MOVE EN-STATUS       TO WE-STATUS(WS-I)
               END-IF
           END-PERFORM.
       1140-LOAD-INVOICES.
           PERFORM UNTIL WS-EOF-FI = 'Y'
               READ INV-FILE INTO FEE-INVOICE-REC
                   AT END MOVE 'Y' TO WS-EOF-FI
               END-READ
               IF WS-EOF-FI NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-INV-N >= 1000
                       PERFORM 1900-TABLE-FULL
                   END-IF
                   ADD 1 TO WS-INV-N
                   MOVE WS-INV-N TO WS-I
                   INITIALIZE WS-INV-E(WS-I)
                   MOVE FI-ACCOUNT-NO TO WI-ACCT(WS-I)
                   MOVE FI-PERIOD     TO WI-PERIOD(WS-I)
                   MOVE FI-BILL-TYPE  TO WI-BILL-TYPE(WS-I)
                   MOVE FI-INVOICE-ID TO WI-INVOICE(WS-I)
                   MOVE FI-AMOUNT     TO WI-AMOUNT(WS-I)
                   MOVE FI-STATUS     TO WI-STATUS(WS-I)
                   MOVE FI-ISSUE-DATE TO WI-ISSUE-DATE(WS-I)
               END-IF
           END-PERFORM.
       1150-LOAD-BANKS.
           PERFORM UNTIL WS-EOF-PB = 'Y'
               READ BANK-FILE INTO CSH-PGM-BANK-REC
                   AT END MOVE 'Y' TO WS-EOF-PB
               END-READ
               IF WS-EOF-PB NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-BANK-N < 20
                       ADD 1 TO WS-BANK-N
                       MOVE WS-BANK-N TO WS-I
                       INITIALIZE WS-BANK-E(WS-I)
                       MOVE PB-SEQ     TO WK-SEQ(WS-I)
                       MOVE PB-BANK-ID TO WK-BANK(WS-I)
                       MOVE PB-NAME    TO WK-NAME(WS-I)
                       MOVE PB-CAP     TO WK-CAP(WS-I)
                       MOVE PB-STATUS  TO WK-STATUS(WS-I)
                   END-IF
               END-IF
           END-PERFORM.
       1160-LOAD-ADVISORS.
           PERFORM UNTIL WS-EOF-AM = 'Y'
               READ ADV-FILE INTO ADV-ADVISOR-REC
                   AT END MOVE 'Y' TO WS-EOF-AM
               END-READ
               IF WS-EOF-AM NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF WS-ADV-N < 100
                       ADD 1 TO WS-ADV-N
                       MOVE WS-ADV-N TO WS-I
                       INITIALIZE WS-ADV-E(WS-I)
                       MOVE AM-ADVISOR-ID TO WM-ADV(WS-I)
                       MOVE AM-NAME       TO WM-NAME(WS-I)
                       MOVE AM-BRANCH     TO WM-BRANCH(WS-I)
                       MOVE AM-STATUS     TO WM-STATUS(WS-I)
                   END-IF
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-001 MONTHLY FOR ACCOUNTS WITH ACTIVITY IN THE
      *> MONTH; QUARTERLY AT MINIMUM FOR EVERY ACCOUNT WITH A POSITION
      *> OR BALANCE (FINRA 2231). HOUSE / ERROR ACCOUNTS GET NONE.
      *----------------------------------------------------------------*
       2000-SELECT-ACCOUNT.
           MOVE SPACES TO WS-S-REASON
           MOVE 'N' TO WS-S-ACTIVITY WS-S-POSITION
           ADD 1 TO WS-N-ACCTS
           IF WS-ONE-ACCT NOT = SPACES
              AND WA-ACCT(WS-AI) NOT = WS-ONE-ACCT
               MOVE 'SKIP' TO WS-S-REASON
               EXIT PARAGRAPH
           END-IF
           IF WA-TYPE(WS-AI) = 'HO'
               ADD 1 TO WS-N-HOUSE
               MOVE 'HOUS' TO WS-S-REASON
               EXIT PARAGRAPH
           END-IF
           IF WA-OPEN-DATE(WS-AI) > WS-PER-END
               MOVE 'SKIP' TO WS-S-REASON
               EXIT PARAGRAPH
           END-IF
           PERFORM 2100-DETECT-ACTIVITY
           PERFORM 2200-DETECT-POSITION
           IF WS-S-ACTIVITY = 'Y'
               MOVE 'ACTV' TO WS-S-REASON
               ADD 1 TO WS-N-ACTIVITY
               ADD 1 TO WS-N-SELECTED
           ELSE
               IF WS-CYCLE-QUARTER AND WS-S-POSITION = 'Y'
                   MOVE 'QPOS' TO WS-S-REASON
                   ADD 1 TO WS-N-QUARTER
                   ADD 1 TO WS-N-SELECTED
               ELSE
                   MOVE 'NONE' TO WS-S-REASON
                   ADD 1 TO WS-N-NOT-DUE
               END-IF
           END-IF
           .
       2100-DETECT-ACTIVITY.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TRD-N
               IF WT-ACCT(WS-I) = WA-ACCT(WS-AI)
                  AND WT-TRADE-DATE(WS-I) >= WS-PER-START
                  AND WT-TRADE-DATE(WS-I) <= WS-PER-END
                  AND WT-QTY(WS-I) NOT = 0
                  AND WT-STATUS(WS-I) NOT = 'CX'
                   MOVE 'Y' TO WS-S-ACTIVITY
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-AVAL-N
               IF WV-ACCT(WS-I) = WA-ACCT(WS-AI)
                  AND WV-DATE(WS-I) >= WS-PER-START
                  AND WV-DATE(WS-I) <= WS-PER-END
                   IF WV-FLOW-IN(WS-I) NOT = 0
                      OR WV-FLOW-OUT(WS-I) NOT = 0
                      OR WV-FEES(WS-I) NOT = 0
                      OR WV-INCOME(WS-I) NOT = 0
                       MOVE 'Y' TO WS-S-ACTIVITY
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ENTL-N
               IF WE-ACCT(WS-I) = WA-ACCT(WS-AI)
                  AND WE-PAY-DATE(WS-I) >= WS-PER-START
                  AND WE-PAY-DATE(WS-I) <= WS-PER-END
                  AND WE-STATUS(WS-I) = 'PAID'
                   MOVE 'Y' TO WS-S-ACTIVITY
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-INV-N
               IF WI-ACCT(WS-I) = WA-ACCT(WS-AI)
                  AND WI-ISSUE-DATE(WS-I) >= WS-PER-START
                  AND WI-ISSUE-DATE(WS-I) <= WS-PER-END
                   MOVE 'Y' TO WS-S-ACTIVITY
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-BAL-N
               IF WBL-ACCT(WS-I) = WA-ACCT(WS-AI)
                  AND WBL-LAST-MOVE(WS-I) >= WS-PER-START
                  AND WBL-LAST-MOVE(WS-I) <= WS-PER-END
                   MOVE 'Y' TO WS-S-ACTIVITY
               END-IF
           END-PERFORM.
       2200-DETECT-POSITION.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-POS-N
               IF WP-ACCT(WS-I) = WA-ACCT(WS-AI)
                  AND (WP-TD-QTY(WS-I) NOT = 0
                       OR WP-SHORT-QTY(WS-I) NOT = 0)
                   MOVE 'Y' TO WS-S-POSITION
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-BAL-N
               IF WBL-ACCT(WS-I) = WA-ACCT(WS-AI)
                  AND (WBL-CASH(WS-I) NOT = 0
                       OR WBL-SWEEP(WS-I) NOT = 0
                       OR WBL-MARGIN(WS-I) NOT = 0
                       OR WBL-SHORT(WS-I) NOT = 0)
                   MOVE 'Y' TO WS-S-POSITION
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-AVAL-N
               IF WV-ACCT(WS-I) = WA-ACCT(WS-AI)
                  AND WV-DATE(WS-I) <= WS-PER-END
                  AND WV-VALUE(WS-I) NOT = 0
                   MOVE 'Y' TO WS-S-POSITION
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * ONE STATEMENT: ASSEMBLE, CHECK, COMPOSE, INDEX                 *
      *----------------------------------------------------------------*
       2500-ONE-STATEMENT.
           MOVE WA-ACCT(WS-AI) TO WS-S-ACCT
           MOVE WA-CLIENT(WS-AI) TO WS-S-CLIENT
           MOVE 'N' TO WS-S-SUPPRESS WS-S-DUP
           MOVE SPACES TO WS-S-SUP-WHY WS-S-HOLD-WHY
           MOVE 0 TO WS-STMT-LINES WS-STMT-PAGES WS-PAGE-NO
           PERFORM 2600-CLIENT-DELIVERY
           PERFORM 2700-CHECK-INDEXED
           IF WS-S-DUP = 'Y' AND WS-REPRINT NOT = 'Y'
               ADD 1 TO WS-N-DUP
               PERFORM 8950-CONTROL-LINE
               EXIT PARAGRAPH
           END-IF
           PERFORM 3000-VALUE-CHANGE
           PERFORM 4000-ACTIVITY
           PERFORM 5000-HOLDINGS
           PERFORM 6000-INCOME
           PERFORM 7000-PERFORMANCE
           PERFORM 7500-FEES
           PERFORM 5400-REALISED
           PERFORM 5500-ALLOCATION
           PERFORM 5600-PENDING-SETTLEMENTS
           PERFORM 6100-INCOME-TO-DATE
           PERFORM 3100-FOOTING
           IF WS-S-SUPPRESS = 'Y'
               ADD 1 TO WS-N-SUPPRESSED
               ADD WS-VC-END TO WS-T-SUP-END
               PERFORM 3200-SUPPRESS-EXCEPTION
               PERFORM 8950-CONTROL-LINE
               EXIT PARAGRAPH
           END-IF
           PERFORM 8000-COMPOSE
           PERFORM 8900-INDEX
           PERFORM 8950-CONTROL-LINE
           PERFORM 8960-HOUSEHOLD-ADD.
      *----------------------------------------------------------------*
      * CLIENT NAME, ADDRESS AND DELIVERY CHANNEL                      *
      *----------------------------------------------------------------*
       2600-CLIENT-DELIVERY.
           MOVE 0 TO WS-CI
           MOVE SPACES TO WS-S-NAME WS-S-ADV-NAME
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CLNT-N
               IF WC-CLIENT(WS-I) = WS-S-CLIENT
                   MOVE WS-I TO WS-CI
               END-IF
           END-PERFORM
           IF WS-CI > 0
               STRING WC-FIRST(WS-CI) DELIMITED BY '  '
                      ' ' DELIMITED BY SIZE
                      WC-LAST(WS-CI) DELIMITED BY '  '
                      INTO WS-S-NAME
           ELSE
               MOVE 'CLIENT NOT ON FILE' TO WS-S-NAME
           END-IF
           EVALUATE TRUE
               WHEN WS-CI = 0
                   MOVE 'NO CLIENT RECORD' TO WS-S-HOLD-WHY
                   MOVE 'HOLD' TO WS-S-DELIVERY
               WHEN WA-EDELIV(WS-AI) = 'Y'
                   MOVE 'EDEL' TO WS-S-DELIVERY
               WHEN WC-ADDR1(WS-CI) = SPACES
                   MOVE 'NO MAILING ADDRESS' TO WS-S-HOLD-WHY
                   MOVE 'HOLD' TO WS-S-DELIVERY
               WHEN OTHER
                   MOVE 'MAIL' TO WS-S-DELIVERY
           END-EVALUATE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ADV-N
               IF WM-ADV(WS-I) = WA-ADV(WS-AI)
                   MOVE WM-NAME(WS-I) TO WS-S-ADV-NAME
               END-IF
           END-PERFORM
           MOVE 'N' TO WS-S-ADVISORY
           IF WA-TYPE(WS-AI) = 'AD' OR WA-FEE-SCHED(WS-AI) NOT = SPACES
               MOVE 'Y' TO WS-S-ADVISORY
           END-IF
           EVALUATE WA-TYPE(WS-AI)
               WHEN 'CA' MOVE 'CASH ACCOUNT' TO WS-S-TYPE-DESC
               WHEN 'MG' MOVE 'MARGIN ACCOUNT' TO WS-S-TYPE-DESC
               WHEN 'IR' MOVE 'IRA ACCOUNT' TO WS-S-TYPE-DESC
               WHEN 'AD' MOVE 'ADVISORY ACCOUNT' TO WS-S-TYPE-DESC
               WHEN OTHER MOVE 'INVESTMENT ACCOUNT' TO WS-S-TYPE-DESC
           END-EVALUATE.
      *----------------------------------------------------------------*
      * ALREADY INDEXED FOR THIS PERIOD? (RESTART / RERUN IDEMPOTENCY) *
      *----------------------------------------------------------------*
       2700-CHECK-INDEXED.
           MOVE 'N' TO WS-S-DUP
           INITIALIZE RPT-DOCINDX-REC
           IF WS-CYCLE-QUARTER
               MOVE 'STMTQ' TO DX-DOC-TYPE
           ELSE
               MOVE 'STMTM' TO DX-DOC-TYPE
           END-IF
           MOVE WS-S-ACCT TO DX-ACCOUNT-NO
           MOVE WS-PER-END TO DX-PERIOD
           MOVE 1 TO DX-SEQ
           MOVE DX-DOC-ID TO DXF-KEY
           READ DIDX-FILE
               INVALID KEY CONTINUE
           END-READ
           IF WS-FS-DX = '00'
               MOVE 'Y' TO WS-S-DUP
               IF WS-REPRINT = 'Y'
                   MOVE DXF-REC TO RPT-DOCINDX-REC
                   ADD 1 TO DX-SEQ
                   MOVE DX-DOC-ID TO DXF-KEY
                   READ DIDX-FILE
                       INVALID KEY CONTINUE
                   END-READ
               END-IF
           END-IF.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-002 VALUE-CHANGE SUMMARY
      *> BEGINNING = ACCOUNT VALUE ON THE LAST VALUATION BEFORE THE
      *>   PERIOD; IF THE ACCOUNT WAS FIRST VALUED IN THE PERIOD, THE
      *>   BMV OF ITS FIRST VALUATION (0 WHEN IT WAS OPENED THEN).
      *> ENDING = ACCOUNT VALUE ON THE LAST VALUATION IN THE PERIOD.
      *> DEPOSITS / WITHDRAWALS = EXTERNAL FLOWS, INCOME AND FEES OF
      *>   THE VALUATIONS IN THE PERIOD.
      *> CHANGE IN MV = ENDING - BEGINNING - DEPOSITS + WITHDRAWALS
      *>   - INCOME + FEES (COMMISSIONS ARE INSIDE THE CHANGE).
      *----------------------------------------------------------------*
       3000-VALUE-CHANGE.
           INITIALIZE WS-VC
           MOVE 0 TO WS-BEG-IX WS-END-IX WS-FIRST-IX
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-AVAL-N
               IF WV-ACCT(WS-I) = WS-S-ACCT
                   IF WV-DATE(WS-I) < WS-PER-START
                       IF WS-BEG-IX = 0
                           MOVE WS-I TO WS-BEG-IX
                       ELSE
                           IF WV-DATE(WS-I) > WV-DATE(WS-BEG-IX)
                               MOVE WS-I TO WS-BEG-IX
                           END-IF
                       END-IF
                   END-IF
                   IF WV-DATE(WS-I) >= WS-PER-START
                      AND WV-DATE(WS-I) <= WS-PER-END
                       IF WS-FIRST-IX = 0
                           MOVE WS-I TO WS-FIRST-IX
                       ELSE
                           IF WV-DATE(WS-I) < WV-DATE(WS-FIRST-IX)
                               MOVE WS-I TO WS-FIRST-IX
                           END-IF
                       END-IF
                       IF WS-END-IX = 0
                           MOVE WS-I TO WS-END-IX
                       ELSE
                           IF WV-DATE(WS-I) > WV-DATE(WS-END-IX)
                               MOVE WS-I TO WS-END-IX
                           END-IF
                       END-IF
                       ADD WV-FLOW-IN(WS-I) TO WS-VC-DEP
                       ADD WV-FLOW-OUT(WS-I) TO WS-VC-WD
                       ADD WV-INCOME(WS-I) TO WS-VC-INC
                       ADD WV-FEES(WS-I) TO WS-VC-FEE
                       ADD 1 TO WS-VC-DAYS
                   END-IF
                   IF WV-DATE(WS-I) >= WS-YTD-START
                      AND WV-DATE(WS-I) <= WS-PER-END
                       ADD WV-FLOW-IN(WS-I) TO WS-VC-YTD-DEP
                       ADD WV-FLOW-OUT(WS-I) TO WS-VC-YTD-WD
                       ADD WV-INCOME(WS-I) TO WS-VC-YTD-INC
                       ADD WV-FEES(WS-I) TO WS-VC-YTD-FEE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 3010-BEGINNING-VALUE
           PERFORM 3020-ENDING-VALUE
           COMPUTE WS-VC-CHG = WS-VC-END - WS-VC-BEG - WS-VC-DEP
                             + WS-VC-WD - WS-VC-INC + WS-VC-FEE.
       3010-BEGINNING-VALUE.
           EVALUATE TRUE
               WHEN WS-BEG-IX > 0
                   MOVE WV-VALUE(WS-BEG-IX) TO WS-VC-BEG
                   MOVE WV-DATE(WS-BEG-IX) TO WS-VC-BEG-DATE
                   MOVE 'AVAL' TO WS-VC-BEG-SRC
               WHEN WS-FIRST-IX > 0
                   IF WA-OPEN-DATE(WS-AI) >= WS-PER-START
      * OPENED IN THE PERIOD: NOTHING HELD AT THE START
                       MOVE 0 TO WS-VC-BEG
                       MOVE 'OPEN' TO WS-VC-BEG-SRC
                   ELSE
      * EXISTING ACCOUNT, NO VALUATION BEFORE THE PERIOD (HISTORY
      * STARTS INSIDE IT): CARRY THE FIRST VALUATION AS BEGINNING
                       MOVE WV-VALUE(WS-FIRST-IX) TO WS-VC-BEG
                       MOVE 'FRST' TO WS-VC-BEG-SRC
                   END-IF
                   MOVE WV-DATE(WS-FIRST-IX) TO WS-VC-BEG-DATE
               WHEN OTHER
                   MOVE 0 TO WS-VC-BEG
                   MOVE 'NONE' TO WS-VC-BEG-SRC
           END-EVALUATE.
       3020-ENDING-VALUE.
           IF WS-END-IX > 0
               MOVE WV-VALUE(WS-END-IX) TO WS-VC-END
               MOVE WV-DATE(WS-END-IX) TO WS-VC-END-DATE
               MOVE 'AVAL' TO WS-VC-END-SRC
               MOVE WV-MV-TD(WS-END-IX) TO WS-VC-MV-END
               MOVE WV-CASH(WS-END-IX) TO WS-VC-CASH-END
               MOVE WV-SWEEP(WS-END-IX) TO WS-VC-SWEEP-END
               MOVE WV-MARGIN(WS-END-IX) TO WS-VC-MARGIN-END
               MOVE WV-SHORT-MV(WS-END-IX) TO WS-VC-SHORT-END
               MOVE WV-PEND-TRADE(WS-END-IX) TO WS-VC-PEND-END
               MOVE WV-AI(WS-END-IX) TO WS-VC-AI-END
           ELSE
               IF WS-BEG-IX > 0
                   MOVE WV-VALUE(WS-BEG-IX) TO WS-VC-END
                   MOVE WV-DATE(WS-BEG-IX) TO WS-VC-END-DATE
                   MOVE 'CARR' TO WS-VC-END-SRC
                   MOVE WV-MV-TD(WS-BEG-IX) TO WS-VC-MV-END
                   MOVE WV-CASH(WS-BEG-IX) TO WS-VC-CASH-END
                   MOVE WV-SWEEP(WS-BEG-IX) TO WS-VC-SWEEP-END
                   MOVE WV-MARGIN(WS-BEG-IX) TO WS-VC-MARGIN-END
                   MOVE WV-SHORT-MV(WS-BEG-IX) TO WS-VC-SHORT-END
                   MOVE WV-PEND-TRADE(WS-BEG-IX) TO WS-VC-PEND-END
                   MOVE WV-AI(WS-BEG-IX) TO WS-VC-AI-END
               ELSE
                   PERFORM 3030-ENDING-FROM-BALANCE
               END-IF
           END-IF.
      * NO VALUATION AT ALL: CASH + SWEEP - MARGIN DEBIT - SHORT VALUE
       3030-ENDING-FROM-BALANCE.
           MOVE 'BAL ' TO WS-VC-END-SRC
           MOVE WS-PER-END TO WS-VC-END-DATE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-BAL-N
               IF WBL-ACCT(WS-I) = WS-S-ACCT
                   MOVE WBL-CASH(WS-I) TO WS-VC-CASH-END
                   MOVE WBL-SWEEP(WS-I) TO WS-VC-SWEEP-END
                   MOVE WBL-MARGIN(WS-I) TO WS-VC-MARGIN-END
                   MOVE WBL-SHORT(WS-I) TO WS-VC-SHORT-END
               END-IF
           END-PERFORM
           COMPUTE WS-VC-END = WS-VC-CASH-END + WS-VC-SWEEP-END
                             - WS-VC-MARGIN-END - WS-VC-SHORT-END.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-002 THE ENDING VALUE MUST EQUAL ITS COMPONENTS:
      *>   MV (TD) + CASH + SWEEP - MARGIN DEBIT - SHORT MV
      *>   + PENDING TRADE CASH (ACCRUED BOND INTEREST IS SHOWN
      *>   ON THE HOLDINGS PAGE BUT IS NOT PART OF THE VALUE)
      *> AND THE HOLDINGS PAGE MUST ADD UP TO THE MV. AN OUT-OF-BALANCE
      *> STATEMENT IS SUPPRESSED AND A SEVERITY-8 EXCEPTION IS RAISED.
      *----------------------------------------------------------------*
       3100-FOOTING.
           COMPUTE WS-VC-CALC = WS-VC-BEG + WS-VC-DEP - WS-VC-WD
                              + WS-VC-INC + WS-VC-CHG - WS-VC-FEE
           COMPUTE WS-VC-DIFF = WS-VC-CALC - WS-VC-END
           IF WS-VC-END-SRC = 'BAL '
               COMPUTE WS-VC-COMP = WS-VC-CASH-END + WS-VC-SWEEP-END
                                  - WS-VC-MARGIN-END - WS-VC-SHORT-END
           ELSE
               COMPUTE WS-VC-COMP = WS-VC-MV-END + WS-VC-CASH-END
                                  + WS-VC-SWEEP-END - WS-VC-MARGIN-END
                                  - WS-VC-SHORT-END + WS-VC-PEND-END
           END-IF
           COMPUTE WS-VC-COMP-DIFF = WS-VC-COMP - WS-VC-END
           EVALUATE TRUE
               WHEN WS-VC-DIFF > 0.005 OR WS-VC-DIFF < -0.005
                   MOVE 'Y' TO WS-S-SUPPRESS
                   MOVE 'VALUE CHANGE SUMMARY DOES NOT FOOT'
                     TO WS-S-SUP-WHY
               WHEN WS-VC-COMP-DIFF > 0.01 OR WS-VC-COMP-DIFF < -0.01
                   MOVE 'Y' TO WS-S-SUPPRESS
                   MOVE 'ENDING VALUE DIFFERS FROM ITS COMPONENTS'
                     TO WS-S-SUP-WHY
               WHEN WS-END-IX > 0 OR WS-BEG-IX > 0
                   COMPUTE WS-WORK-AMT = WS-HLD-MV - WS-VC-MV-END
                   IF WS-VC-END-SRC = 'AVAL'
                      AND (WS-WORK-AMT > 0.01 OR WS-WORK-AMT < -0.01)
                       MOVE 'Y' TO WS-S-SUPPRESS
                       MOVE 'HOLDINGS DO NOT ADD UP TO THE MARKET VALUE'
                         TO WS-S-SUP-WHY
                   END-IF
               WHEN WS-S-POSITION = 'Y' AND WS-VC-END-SRC = 'BAL '
                   PERFORM VARYING WS-I FROM 1 BY 1
                             UNTIL WS-I > WS-POS-N
                       IF WP-ACCT(WS-I) = WS-S-ACCT
                          AND WP-TD-QTY(WS-I) NOT = 0
                           MOVE 'Y' TO WS-S-SUPPRESS
                           MOVE 'POSITIONS WITHOUT A VALUATION'
                             TO WS-S-SUP-WHY
                       END-IF
                   END-PERFORM
               WHEN OTHER
                   CONTINUE
           END-EVALUATE.
       3200-SUPPRESS-EXCEPTION.
           MOVE 'RPT-BR-002' TO ER-RULE-ID
           MOVE 8 TO ER-SEVERITY
           STRING WS-S-ACCT ' ' WS-PER-END
               DELIMITED BY SIZE INTO ER-RECORD-KEY
           MOVE 'STMT-VALUE' TO ER-FIELD-NAME
           MOVE WS-VC-DIFF TO WS-E-AMT
           MOVE WS-E-AMT TO ER-FIELD-VALUE
           STRING 'STATEMENT SUPPRESSED: ' WS-S-SUP-WHY
               DELIMITED BY SIZE INTO ER-MESSAGE
           PERFORM 9200-WRITE-REJECT.
      *----------------------------------------------------------------*
      * RPTB1300 ACTIVITY DETAIL: TRADES TRADED IN THE PERIOD, WITH    *
      * CANCELLED TRADES SHOWN AS CANCELLED AND LEFT OUT OF TOTALS.    *
      *----------------------------------------------------------------*
       4000-ACTIVITY.
           INITIALIZE WS-ACT-TAB
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TRD-N
               IF WT-ACCT(WS-I) = WS-S-ACCT
                  AND WT-TRADE-DATE(WS-I) >= WS-PER-START
                  AND WT-TRADE-DATE(WS-I) <= WS-PER-END
                  AND WT-QTY(WS-I) NOT = 0
                   PERFORM 4100-ADD-TRADE-LINE
               END-IF
           END-PERFORM
           PERFORM 4200-SORT-ACTIVITY.
       4100-ADD-TRADE-LINE.
           IF WS-ACT-N >= 400
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-ACT-N
           MOVE WS-ACT-N TO WS-J
           INITIALIZE WS-ACT-E(WS-J)
           MOVE WT-TRADE-DATE(WS-I) TO WX-DATE(WS-J)
           MOVE WT-SEC(WS-I) TO WX-SEC(WS-J)
           MOVE WT-QTY(WS-I) TO WX-QTY(WS-J)
           MOVE WT-PRICE(WS-I) TO WX-PRICE(WS-J)
           MOVE WT-TRADE-ID(WS-I) TO WX-REF(WS-J)
           MOVE 'T' TO WX-CLASS(WS-J)
           IF WT-STATUS(WS-I) = 'CX'
               MOVE 'CANC' TO WX-KIND(WS-J)
               ADD 1 TO WS-ACT-CANCELLED
               MOVE 0 TO WX-AMOUNT(WS-J)
               STRING 'CANCELLED ' DELIMITED BY SIZE
                          WT-SIDE(WS-I) DELIMITED BY ' '
                          ' ' DELIMITED BY SIZE
                          WT-SYMBOL(WS-I) DELIMITED BY ' '
                          INTO WX-DESC(WS-J)
           ELSE
               ADD 1 TO WS-ACT-TRADES
               IF WT-ORIG-ID(WS-I) NOT = SPACES
                   MOVE 90 TO WX-SEQ(WS-J)
               END-IF
               EVALUATE WT-SIDE(WS-I)
                   WHEN 'B'
                       MOVE 'BUY ' TO WX-KIND(WS-J)
                       COMPUTE WX-AMOUNT(WS-J) = 0 - WT-NET(WS-I)
                       SUBTRACT WT-NET(WS-I) FROM WS-ACT-BUY
                   WHEN 'BC'
                       MOVE 'BUYC' TO WX-KIND(WS-J)
                       COMPUTE WX-AMOUNT(WS-J) = 0 - WT-NET(WS-I)
                       SUBTRACT WT-NET(WS-I) FROM WS-ACT-BUY
                   WHEN OTHER
                       MOVE 'SELL' TO WX-KIND(WS-J)
                       MOVE WT-NET(WS-I) TO WX-AMOUNT(WS-J)
                       ADD WT-NET(WS-I) TO WS-ACT-SELL
               END-EVALUATE
               ADD WT-COMM(WS-I) TO WS-ACT-COMM
               ADD WT-SEC-FEE(WS-I) TO WS-ACT-FEES
               ADD WT-TAF-FEE(WS-I) TO WS-ACT-FEES
               PERFORM 4110-TRADE-DESCRIPTION
           END-IF.
       4110-TRADE-DESCRIPTION.
           MOVE SPACES TO WX-DESC(WS-J)
           EVALUATE WX-KIND(WS-J)
               WHEN 'BUY '
                   STRING 'BOUGHT ' WT-SYMBOL(WS-I)
                       DELIMITED BY SIZE INTO WX-DESC(WS-J)
               WHEN 'BUYC'
                   STRING 'BOUGHT TO COVER ' WT-SYMBOL(WS-I)
                       DELIMITED BY SIZE INTO WX-DESC(WS-J)
               WHEN OTHER
                   IF WT-SIDE(WS-I) = 'SS'
                       STRING 'SOLD SHORT ' WT-SYMBOL(WS-I)
                           DELIMITED BY SIZE INTO WX-DESC(WS-J)
                   ELSE
                       STRING 'SOLD ' WT-SYMBOL(WS-I)
                           DELIMITED BY SIZE INTO WX-DESC(WS-J)
                   END-IF
           END-EVALUATE
           IF WT-ORIG-ID(WS-I) NOT = SPACES
               MOVE SPACES TO WX-DESC(WS-J)
               STRING 'REBOOKED ' DELIMITED BY SIZE
                   WT-SIDE(WS-I) DELIMITED BY ' '
                   ' ' DELIMITED BY SIZE
                   WT-SYMBOL(WS-I) DELIMITED BY ' '
                   INTO WX-DESC(WS-J)
           END-IF.
       4200-SORT-ACTIVITY.
           IF WS-ACT-N < 2
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J >= WS-ACT-N
               PERFORM VARYING WS-K FROM 1 BY 1
                         UNTIL WS-K > WS-ACT-N - WS-J
                   IF WX-DATE(WS-K) > WX-DATE(WS-K + 1)
                      OR (WX-DATE(WS-K) = WX-DATE(WS-K + 1)
                          AND WX-REF(WS-K) > WX-REF(WS-K + 1))
                       MOVE WS-ACT-E(WS-K) TO WS-SORT-SAVE
                       MOVE WS-ACT-E(WS-K + 1) TO WS-ACT-E(WS-K)
                       MOVE WS-SORT-SAVE TO WS-ACT-E(WS-K + 1)
                   END-IF
               END-PERFORM
           END-PERFORM.
      *----------------------------------------------------------------*
      * RPTB1400 HOLDINGS WITH COST BASIS AT THE ENDING VALUATION DATE *
      *----------------------------------------------------------------*
       5000-HOLDINGS.
           INITIALIZE WS-HLD-TAB
           MOVE 'N' TO WS-HLD-FOOTNOTE WS-HLD-FVNOTE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-VDLY-N
               IF WD-ACCT(WS-I) = WS-S-ACCT
                  AND WD-DATE(WS-I) = WS-VC-END-DATE
                  AND WS-VC-END-SRC NOT = 'BAL '
                   PERFORM 5100-ADD-HOLDING
               END-IF
           END-PERFORM
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-HLD-N
               PERFORM 5200-HOLDING-LOTS
               PERFORM 5300-HOLDING-INCOME
               IF WS-VC-END NOT = 0
                   COMPUTE WH-PCT(WS-J) ROUNDED =
                       WH-MV(WS-J) * 100 / WS-VC-END
               END-IF
               ADD WH-MV(WS-J) TO WS-HLD-MV
               ADD WH-BASIS(WS-J) TO WS-HLD-BASIS
               ADD WH-UNREAL(WS-J) TO WS-HLD-UNREAL
               ADD WH-EST-INC(WS-J) TO WS-HLD-INC
               ADD WH-AI(WS-J) TO WS-HLD-AI
           END-PERFORM.
       5100-ADD-HOLDING.
           IF WS-HLD-N >= 200
               EXIT PARAGRAPH
           END-IF
           IF WD-TD-QTY(WS-I) = 0 AND WD-SHORT-QTY(WS-I) = 0
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-HLD-N
           MOVE WS-HLD-N TO WS-J
           INITIALIZE WS-HLD-E(WS-J)
           MOVE WD-SEC(WS-I) TO WH-SEC(WS-J)
           MOVE WD-CLASS(WS-I) TO WH-CLASS(WS-J)
           IF WD-SHORT-QTY(WS-I) NOT = 0
               COMPUTE WH-QTY(WS-J) = 0 - WD-SHORT-QTY(WS-I)
           ELSE
               MOVE WD-TD-QTY(WS-I) TO WH-QTY(WS-J)
           END-IF
           MOVE WD-PRICE(WS-I) TO WH-PRICE(WS-J)
           MOVE WD-PRICE-DATE(WS-I) TO WH-PRICE-DATE(WS-J)
           MOVE WD-MV-TD(WS-I) TO WH-MV(WS-J)
           MOVE WD-AI(WS-I) TO WH-AI(WS-J)
           MOVE WD-FLAG(WS-I) TO WH-FLAG(WS-J)
           IF WD-FLAG(WS-I)(1:8) = 'PRC-HELD'
               MOVE 'Y' TO WS-HLD-FOOTNOTE
           END-IF
           IF WD-FLAG(WS-I)(1:7) = 'FV-REVW'
               MOVE 'Y' TO WS-HLD-FVNOTE
           END-IF
           MOVE WD-SEC(WS-I) TO WH-DESC(WS-J)
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-SEC-N
               IF WS-SM-SEC(WS-K) = WD-SEC(WS-I)
                   MOVE WS-SM-DESC(WS-K) TO WH-DESC(WS-J)
               END-IF
           END-PERFORM.
      *> RULE RPT-BR-003 COST BASIS COVERED / NONCOVERED FROM OPEN LOTS
       5200-HOLDING-LOTS.
           MOVE 0 TO WH-BASIS(WS-J) WH-BASIS-COV(WS-J)
                     WH-BASIS-NCV(WS-J) WH-LOTS(WS-J)
           MOVE 0 TO WS-LOT-QTY
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-LOT-N
               IF WL-ACCT(WS-K) = WS-S-ACCT
                  AND WL-SEC(WS-K) = WH-SEC(WS-J)
                  AND WL-STATUS(WS-K) = 'OPEN'
                   ADD 1 TO WH-LOTS(WS-J)
                   ADD WL-QTY-OPEN(WS-K) TO WS-LOT-QTY
                   ADD WL-BASIS(WS-K) TO WH-BASIS(WS-J)
                   ADD WL-WASH(WS-K) TO WH-BASIS(WS-J)
                   IF WL-COVERED(WS-K) = 'C'
                       ADD WL-BASIS(WS-K) TO WH-BASIS-COV(WS-J)
                       ADD WL-WASH(WS-K) TO WH-BASIS-COV(WS-J)
                   ELSE
                       ADD WL-BASIS(WS-K) TO WH-BASIS-NCV(WS-J)
                       ADD WL-WASH(WS-K) TO WH-BASIS-NCV(WS-J)
                   END-IF
               END-IF
           END-PERFORM
           EVALUATE TRUE
               WHEN WH-LOTS(WS-J) = 0
                   MOVE '-' TO WH-COVER(WS-J)
               WHEN WH-BASIS-NCV(WS-J) = 0
                   MOVE 'C' TO WH-COVER(WS-J)
               WHEN WH-BASIS-COV(WS-J) = 0
                   MOVE 'N' TO WH-COVER(WS-J)
               WHEN OTHER
                   MOVE 'M' TO WH-COVER(WS-J)
           END-EVALUATE
           COMPUTE WH-UNREAL(WS-J) = WH-MV(WS-J) - WH-BASIS(WS-J).
      *> ESTIMATED ANNUAL INCOME: BONDS = FACE X COUPON; OTHERS FROM
      *> PAID DIVIDENDS OF THE LAST 12 MONTHS ANNUALISED BY COUNT
      * LOTS WHOSE OPEN QUANTITY DIFFERS FROM THE VALUED QUANTITY
      * MEAN THE LOT FILE AND THE VALUATION DISAGREE: WARNING ONLY
           COMPUTE WS-WORK-QTY = WS-LOT-QTY - WH-QTY(WS-J)
           IF WH-LOTS(WS-J) > 0
              AND (WS-WORK-QTY > 0.0001 OR WS-WORK-QTY < -0.0001)
               MOVE 'RPT-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               STRING WS-S-ACCT ' ' WH-SEC(WS-J)
                   DELIMITED BY SIZE INTO ER-RECORD-KEY
               MOVE 'LM-QTY-OPEN' TO ER-FIELD-NAME
               MOVE WS-LOT-QTY TO WS-E-QTY
               MOVE WS-E-QTY TO ER-FIELD-VALUE
               MOVE 'OPEN LOT QUANTITY DIFFERS FROM VALUED QUANTITY'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       5300-HOLDING-INCOME.
           MOVE 0 TO WH-EST-INC(WS-J) WH-YIELD(WS-J)
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-BOND-N
               IF WB-SEC(WS-K) = WH-SEC(WS-J)
                   COMPUTE WH-EST-INC(WS-J) ROUNDED =
                       WH-QTY(WS-J) * WB-COUPON(WS-K)
               END-IF
           END-PERFORM
           IF WH-MV(WS-J) NOT = 0
               COMPUTE WH-YIELD(WS-J) ROUNDED =
                   WH-EST-INC(WS-J) / WH-MV(WS-J)
           END-IF.
      *----------------------------------------------------------------*
      * RPTB1500 INCOME SUMMARY: PAID ENTITLEMENTS (DIVIDENDS, BOND    *
      * INTEREST) WITH WITHHOLDING, SWEEP INTEREST CREDITED.           *
      *----------------------------------------------------------------*
       6000-INCOME.
           INITIALIZE WS-INC
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ENTL-N
               IF WE-ACCT(WS-I) = WS-S-ACCT
                  AND WE-PAY-DATE(WS-I) >= WS-PER-START
                  AND WE-PAY-DATE(WS-I) <= WS-PER-END
                  AND WE-STATUS(WS-I) = 'PAID'
                   ADD 1 TO WS-INC-N
                   ADD WE-WHT(WS-I) TO WS-INC-WHT
                   EVALUATE WE-TYPE(WS-I)
                       WHEN 'CDIV'
                       WHEN 'SDIV'
                       WHEN 'DIV '
                           ADD WE-GROSS(WS-I) TO WS-INC-DIV
                       WHEN 'CPN '
                       WHEN 'INT '
                       WHEN 'INTR'
                           ADD WE-GROSS(WS-I) TO WS-INC-INT
                       WHEN OTHER
                           ADD WE-GROSS(WS-I) TO WS-INC-OTHER
                   END-EVALUATE
               END-IF
           END-PERFORM
           COMPUTE WS-INC-SWEEP = WS-VC-INC - WS-INC-DIV - WS-INC-INT
                                - WS-INC-OTHER + WS-INC-WHT
           IF WS-INC-SWEEP < 0
               ADD WS-INC-SWEEP TO WS-INC-OTHER
               MOVE 0 TO WS-INC-SWEEP
           END-IF
           COMPUTE WS-INC-TOTAL = WS-INC-DIV + WS-INC-INT + WS-INC-SWEEP
                                + WS-INC-OTHER - WS-INC-WHT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ACCR-N
               IF WCA-ACCT(WS-I) = WS-S-ACCT
                  AND WCA-PERIOD(WS-I) = WS-PER-YYYYMM
                  AND WCA-TYPE(WS-I) = 'SW'
                   COMPUTE WS-INC-ACCR ROUNDED = WCA-MTD(WS-I)
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-005 PERFORMANCE PAGE FOR ADVISORY ACCOUNTS
      *----------------------------------------------------------------*
       7000-PERFORMANCE.
           MOVE 'N' TO WS-PF-HAVE-M WS-PF-HAVE-Y WS-PF-ANN
           MOVE 0 TO WS-PF-M-NET WS-PF-M-GROSS WS-PF-Y-NET
                     WS-PF-Y-GROSS WS-PF-Q-NET WS-PF-Q-GROSS
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RET-N
               IF WR-ACCT(WS-I) = WS-S-ACCT
                   IF WR-TYPE(WS-I) = 'M'
                      AND WR-PERIOD(WS-I) = WS-PER-KEY
                       MOVE 'Y' TO WS-PF-HAVE-M
                       MOVE WR-TWR-NET(WS-I) TO WS-PF-M-NET
                       MOVE WR-TWR-GROSS(WS-I) TO WS-PF-M-GROSS
                   END-IF
                   IF WR-TYPE(WS-I) = 'Y'
                      AND WR-PERIOD(WS-I) = WS-PER-YYYY * 10000
                       MOVE 'Y' TO WS-PF-HAVE-Y
                       MOVE WR-TWR-NET(WS-I) TO WS-PF-Y-NET
                       MOVE WR-TWR-GROSS(WS-I) TO WS-PF-Y-GROSS
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 7100-QUARTER-RETURN
           IF WA-OPEN-DATE(WS-AI) > 0
               DIVIDE WA-OPEN-DATE(WS-AI) BY 10000
                   GIVING WS-OPEN-YEAR
               IF WS-PER-YYYY - WS-OPEN-YEAR > 1
                   MOVE 'Y' TO WS-PF-ANN
               END-IF
           END-IF.
      * QUARTER TO DATE: CHAIN THE MONTHLY TWR FACTORS OF THE QUARTER
       7100-QUARTER-RETURN.
           MOVE 1 TO WS-CHAIN-NET WS-CHAIN-GROSS
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RET-N
               IF WR-ACCT(WS-I) = WS-S-ACCT
                  AND WR-TYPE(WS-I) = 'M'
                  AND WR-PERIOD(WS-I) >= WS-QTR-START
                  AND WR-PERIOD(WS-I) <= WS-PER-KEY
                   COMPUTE WS-CHAIN-NET = WS-CHAIN-NET
                       * (1 + WR-TWR-NET(WS-I))
                   COMPUTE WS-CHAIN-GROSS = WS-CHAIN-GROSS
                       * (1 + WR-TWR-GROSS(WS-I))
               END-IF
           END-PERFORM
           COMPUTE WS-PF-Q-NET = WS-CHAIN-NET - 1
           COMPUTE WS-PF-Q-GROSS = WS-CHAIN-GROSS - 1.
      *----------------------------------------------------------------*
      * RPTB1700 FEE DISCLOSURE: ADVISORY FEE INVOICES OF THE PERIOD   *
      *----------------------------------------------------------------*
       7500-FEES.
           INITIALIZE WS-FEE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-INV-N
               IF WI-ACCT(WS-I) = WS-S-ACCT
                  AND WI-ISSUE-DATE(WS-I) >= WS-PER-START
                  AND WI-ISSUE-DATE(WS-I) <= WS-PER-END
                   ADD 1 TO WS-FEE-N
                   IF WI-BILL-TYPE(WS-I) = 'A'
                       ADD WI-AMOUNT(WS-I) TO WS-FEE-ADV
                   ELSE
                       ADD WI-AMOUNT(WS-I) TO WS-FEE-OTHER
                   END-IF
               END-IF
           END-PERFORM
           COMPUTE WS-FEE-TOTAL = WS-FEE-ADV + WS-FEE-OTHER
           IF WS-FEE-TOTAL = 0 AND WS-VC-FEE NOT = 0
               MOVE WS-VC-FEE TO WS-FEE-TOTAL
               MOVE WS-VC-FEE TO WS-FEE-ADV
           END-IF.
      *----------------------------------------------------------------*
      * RPTR1800 PRINT STREAM COMPOSER                                 *
      *----------------------------------------------------------------*
       8000-COMPOSE.
           MOVE 0 TO WS-PAGE-NO WS-STMT-LINES WS-STMT-PAGES
           PERFORM 8100-PAGE-COVER
           PERFORM 8200-PAGE-VALUE
           PERFORM 8300-PAGE-HOLDINGS
           PERFORM 8400-PAGE-ACTIVITY
           PERFORM 8420-PAGE-REALISED
           PERFORM 8500-PAGE-INCOME
           IF WS-S-ADVISORY = 'Y'
               PERFORM 8600-PAGE-PERFORMANCE
           END-IF
           PERFORM 8700-PAGE-DISCLOSURES
           ADD WS-STMT-PAGES TO WS-N-PAGES
           ADD 1 TO WS-N-PRODUCED
           ADD WS-VC-BEG TO WS-T-BEG
           ADD WS-VC-END TO WS-T-END
           ADD WS-VC-DEP TO WS-T-DEP
           ADD WS-VC-WD TO WS-T-WD
           ADD WS-VC-INC TO WS-T-INC
           ADD WS-VC-CHG TO WS-T-CHG
           ADD WS-VC-FEE TO WS-T-FEE
           MOVE WS-VC-END TO WS-E-AMT
           DISPLAY 'RPTR1800 STATEMENT ' WS-S-ACCT ' ' WS-S-REASON
                   ' ' WS-S-DELIVERY ' PAGES ' WS-STMT-PAGES
                   ' ENDING ' WS-E-AMT.
      *----------------------------------------------------------------*
      * PAGE AND LINE CONTROL (ASA CARRIAGE CONTROL IN COLUMN 1)       *
      *----------------------------------------------------------------*
       8010-NEW-PAGE.
           ADD 1 TO WS-PAGE-NO
           ADD 1 TO WS-STMT-PAGES
           MOVE 0 TO WS-LINE-NO
           MOVE '1' TO WS-L-CC
           MOVE SPACES TO WS-L-TEXT
           MOVE WS-PAGE-NO TO WS-E-PAGE
           STRING 'TERRAFORTUNA WEALTHCORE' DELIMITED BY SIZE
                  '   CLIENT ACCOUNT STATEMENT' DELIMITED BY SIZE
                  INTO WS-L-TEXT
           MOVE WS-E-PAGE TO WS-L-TEXT(124:3)
           MOVE 'PAGE' TO WS-L-TEXT(119:4)
           PERFORM 8090-WRITE-LINE
           MOVE SPACES TO WS-L-TEXT
           STRING 'ACCOUNT ' WS-S-ACCT '  ' WS-S-TYPE-DESC
                  DELIMITED BY SIZE INTO WS-L-TEXT
           IF WS-CYCLE-QUARTER
               STRING 'QUARTERLY STATEMENT ' DELIMITED BY SIZE
                   INTO WS-L-TEXT(80:20)
           ELSE
               STRING 'MONTHLY STATEMENT   ' DELIMITED BY SIZE
                   INTO WS-L-TEXT(80:20)
           END-IF
           PERFORM 8020-PUT-PERIOD
           PERFORM 8090-WRITE-LINE
           MOVE ALL '-' TO WS-L-TEXT
           PERFORM 8090-WRITE-LINE.
       8020-PUT-PERIOD.
           MOVE WS-PER-START TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-E-DATE TO WS-E-DATE2
           MOVE WS-PER-END TO WS-D8
           PERFORM 8080-FMT-DATE
           STRING WS-E-DATE2 ' TO ' WS-E-DATE
               DELIMITED BY SIZE INTO WS-L-TEXT(101:24).
       8030-LINE.
           IF WS-LINE-NO >= WS-PAGE-MAX
               PERFORM 8010-NEW-PAGE
           END-IF
           PERFORM 8090-WRITE-LINE.
       8040-BLANK.
           MOVE SPACES TO WS-L-TEXT
           PERFORM 8030-LINE.
       8090-WRITE-LINE.
           WRITE STMT-REC FROM WS-L
           ADD 1 TO WS-LINE-NO
           ADD 1 TO WS-STMT-LINES
           MOVE ' ' TO WS-L-CC
           MOVE SPACES TO WS-L-TEXT.
       8080-FMT-DATE.
           IF WS-D8 = 0
               MOVE '          ' TO WS-E-DATE
           ELSE
               STRING WS-D8-YYYY '-' WS-D8-MM '-' WS-D8-DD
                   DELIMITED BY SIZE INTO WS-E-DATE
           END-IF.
      *----------------------------------------------------------------*
      * COVER: ADDRESSEE, ACCOUNT DETAILS, ADVISOR                     *
      *----------------------------------------------------------------*
       8100-PAGE-COVER.
           PERFORM 8010-NEW-PAGE
           PERFORM 8040-BLANK
           PERFORM 8040-BLANK
           MOVE WS-S-NAME TO WS-L-TEXT(6:62)
           PERFORM 8030-LINE
           IF WS-CI > 0
               MOVE WC-ADDR1(WS-CI) TO WS-L-TEXT(6:40)
               PERFORM 8030-LINE
               STRING WC-CITY(WS-CI) DELIMITED BY '  '
                      ' ' WC-STATE(WS-CI) ' ' WC-ZIP(WS-CI)
                      DELIMITED BY SIZE INTO WS-L-TEXT(6:60)
               PERFORM 8030-LINE
           END-IF
           PERFORM 8040-BLANK
           STRING 'DELIVERY: ' WS-S-DELIVERY
               DELIMITED BY SIZE INTO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           IF WS-S-DELIVERY = 'HOLD'
               STRING 'HELD AT BRANCH - ' WS-S-HOLD-WHY
                   DELIMITED BY SIZE INTO WS-L-TEXT(6:60)
               PERFORM 8030-LINE
           END-IF
           PERFORM 8040-BLANK
           STRING 'ACCOUNT NUMBER   ' WS-S-ACCT
               DELIMITED BY SIZE INTO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           STRING 'ACCOUNT TYPE     ' WS-S-TYPE-DESC
               DELIMITED BY SIZE INTO WS-L-TEXT(6:50)
           PERFORM 8030-LINE
           STRING 'HOUSEHOLD        ' WA-HH(WS-AI)
               DELIMITED BY SIZE INTO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           STRING 'YOUR ADVISOR     ' WA-ADV(WS-AI) ' ' WS-S-ADV-NAME
               DELIMITED BY SIZE INTO WS-L-TEXT(6:70)
           PERFORM 8030-LINE
           STRING 'BRANCH           ' WA-BRANCH(WS-AI)
               DELIMITED BY SIZE INTO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           MOVE WA-OPEN-DATE(WS-AI) TO WS-D8
           PERFORM 8080-FMT-DATE
           STRING 'OPENED           ' WS-E-DATE
               DELIMITED BY SIZE INTO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           STRING 'ACCOUNT STATUS   ' WA-STATUS(WS-AI)
               DELIMITED BY SIZE INTO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           STRING 'COST BASIS METHOD ' WA-LOT-METHOD(WS-AI)
               DELIMITED BY SIZE INTO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           IF WA-IN-LIEU(WS-AI) = 'Y'
               MOVE 'TRADE CONFIRMATIONS ARE PROVIDED IN THIS STATEMENT'
                 TO WS-L-TEXT(6:60)
               PERFORM 8030-LINE
           END-IF
           IF WS-REPRINT = 'Y' AND WS-S-DUP = 'Y'
               MOVE '*** REPRINT ***' TO WS-L-TEXT(6:20)
               PERFORM 8030-LINE
               ADD 1 TO WS-N-REPRINT
           END-IF
           PERFORM 8040-BLANK
           MOVE 'CONTENTS' TO WS-L-TEXT(6:10)
           PERFORM 8030-LINE
           MOVE '  ACCOUNT VALUE SUMMARY' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE '  HOLDINGS' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE '  ACCOUNT ACTIVITY' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE '  INCOME SUMMARY' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           IF WS-S-ADVISORY = 'Y'
               MOVE '  PERFORMANCE' TO WS-L-TEXT(6:30)
               PERFORM 8030-LINE
           END-IF
           MOVE '  DISCLOSURES' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           PERFORM 8120-ACCOUNT-NOTICES.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-002 VALUE-CHANGE SUMMARY PAGE
      *----------------------------------------------------------------*
       8200-PAGE-VALUE.
           PERFORM 8010-NEW-PAGE
           PERFORM 8040-BLANK
           MOVE 'ACCOUNT VALUE SUMMARY' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE ALL '-' TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE
           MOVE WS-VC-BEG-DATE TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-VC-BEG TO WS-E-AMT
           STRING 'BEGINNING VALUE ' WS-E-DATE
               DELIMITED BY SIZE INTO WS-L-TEXT(6:40)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           IF WS-VC-BEG-SRC = 'OPEN'
               MOVE '(ACCOUNT OPENED IN THIS PERIOD)'
                 TO WS-L-TEXT(8:40)
               PERFORM 8030-LINE
           END-IF
           IF WS-VC-BEG-SRC = 'FRST'
               MOVE '(FIRST VALUATION IN THIS PERIOD)'
                 TO WS-L-TEXT(8:40)
               PERFORM 8030-LINE
           END-IF
           MOVE WS-VC-DEP TO WS-E-AMT
           MOVE 'DEPOSITS AND TRANSFERS IN' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           COMPUTE WS-WORK-AMT = 0 - WS-VC-WD
           MOVE WS-WORK-AMT TO WS-E-AMT
           MOVE 'WITHDRAWALS AND TRANSFERS OUT' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE WS-VC-INC TO WS-E-AMT
           MOVE 'DIVIDENDS AND INTEREST' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE WS-VC-CHG TO WS-E-AMT
           MOVE 'CHANGE IN MARKET VALUE' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           COMPUTE WS-WORK-AMT = 0 - WS-VC-FEE
           MOVE WS-WORK-AMT TO WS-E-AMT
           MOVE 'FEES' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE ALL '-' TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE WS-VC-END-DATE TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-VC-END TO WS-E-AMT
           STRING 'ENDING VALUE ' WS-E-DATE
               DELIMITED BY SIZE INTO WS-L-TEXT(6:40)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE ALL '=' TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           PERFORM 8040-BLANK
           MOVE 'ENDING VALUE BY COMPONENT' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE WS-VC-MV-END TO WS-E-AMT
           MOVE 'SECURITIES MARKET VALUE' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE WS-VC-CASH-END TO WS-E-AMT
           MOVE 'CASH BALANCE' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE WS-VC-SWEEP-END TO WS-E-AMT
           MOVE 'SWEEP / FREE CREDIT BALANCE' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           IF WS-VC-PEND-END NOT = 0
               MOVE WS-VC-PEND-END TO WS-E-AMT
               MOVE 'PENDING TRADE SETTLEMENTS' TO WS-L-TEXT(6:30)
               MOVE WS-E-AMT TO WS-L-TEXT(50:19)
               PERFORM 8030-LINE
           END-IF
           IF WS-VC-MARGIN-END NOT = 0
               COMPUTE WS-WORK-AMT = 0 - WS-VC-MARGIN-END
               MOVE WS-WORK-AMT TO WS-E-AMT
               MOVE 'MARGIN DEBIT' TO WS-L-TEXT(6:30)
               MOVE WS-E-AMT TO WS-L-TEXT(50:19)
               PERFORM 8030-LINE
           END-IF
           IF WS-VC-SHORT-END NOT = 0
               COMPUTE WS-WORK-AMT = 0 - WS-VC-SHORT-END
               MOVE WS-WORK-AMT TO WS-E-AMT
               MOVE 'SHORT MARKET VALUE' TO WS-L-TEXT(6:30)
               MOVE WS-E-AMT TO WS-L-TEXT(50:19)
               PERFORM 8030-LINE
           END-IF
           IF WS-VC-AI-END NOT = 0
               MOVE WS-VC-AI-END TO WS-E-AMT
               MOVE 'ACCRUED BOND INTEREST (NOT IN VALUE)'
                 TO WS-L-TEXT(6:40)
               MOVE WS-E-AMT TO WS-L-TEXT(50:19)
               PERFORM 8030-LINE
           END-IF
           PERFORM 8040-BLANK
           MOVE 'YEAR TO DATE' TO WS-L-TEXT(6:20)
           PERFORM 8030-LINE
           MOVE WS-VC-YTD-DEP TO WS-E-AMT
           MOVE 'DEPOSITS' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE WS-VC-YTD-WD TO WS-E-AMT
           MOVE 'WITHDRAWALS' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE WS-VC-YTD-INC TO WS-E-AMT
           MOVE 'INCOME' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE WS-VC-YTD-FEE TO WS-E-AMT
           MOVE 'FEES' TO WS-L-TEXT(6:30)
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           PERFORM 8040-BLANK
           MOVE 'COMMISSIONS AND TRANSACTION FEES ARE INCLUDED IN THE'
             TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE
           MOVE 'CHANGE IN MARKET VALUE.' TO WS-L-TEXT(6:40)
           PERFORM 8030-LINE.
           PERFORM 8230-ALLOCATION-BLOCK
           PERFORM 8250-PENDING-BLOCK.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-003 HOLDINGS PAGE
      *----------------------------------------------------------------*
       8300-PAGE-HOLDINGS.
           PERFORM 8010-NEW-PAGE
           PERFORM 8040-BLANK
           MOVE 'HOLDINGS' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           STRING 'SECURITY  DESCRIPTION              QUANTITY'
                  '       PRICE     MARKET VALUE        COST BASIS'
                  ' C      UNREAL G/L'
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE ALL '-' TO WS-L-TEXT
           PERFORM 8030-LINE
           IF WS-HLD-N = 0
               MOVE 'NO SECURITIES HELD' TO WS-L-TEXT(6:30)
               PERFORM 8030-LINE
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-HLD-N
               PERFORM 8310-HOLDING-LINE
           END-PERFORM
           MOVE ALL '-' TO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE 'TOTAL SECURITIES' TO WS-L-TEXT(1:20)
           MOVE WS-HLD-MV TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(64:17)
           MOVE WS-HLD-BASIS TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(82:17)
           MOVE WS-HLD-UNREAL TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(102:17)
           PERFORM 8030-LINE
           IF WS-HLD-AI NOT = 0
               MOVE 'ACCRUED INTEREST ON BONDS' TO WS-L-TEXT(1:30)
               MOVE WS-HLD-AI TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(58:19)
               PERFORM 8030-LINE
           END-IF
           MOVE WS-VC-CASH-END TO WS-E-AMT5
           MOVE 'CASH' TO WS-L-TEXT(1:20)
           MOVE WS-E-AMT5 TO WS-L-TEXT(64:17)
           PERFORM 8030-LINE
           MOVE WS-VC-SWEEP-END TO WS-E-AMT5
           MOVE 'SWEEP BALANCE' TO WS-L-TEXT(1:20)
           MOVE WS-E-AMT5 TO WS-L-TEXT(64:17)
           PERFORM 8030-LINE
           PERFORM 8040-BLANK
           MOVE SPACES TO WS-L-TEXT
           STRING 'ESTIMATED ANNUAL INCOME AND YIELD'
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 8030-LINE
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-HLD-N
               MOVE WH-SEC(WS-J) TO WS-L-TEXT(1:12)
               MOVE WH-EST-INC(WS-J) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(20:19)
               COMPUTE WS-WORK-PCT = WH-YIELD(WS-J) * 100
               MOVE WS-WORK-PCT TO WS-E-RET
               MOVE WS-E-RET TO WS-L-TEXT(42:9)
               MOVE '%' TO WS-L-TEXT(51:1)
               MOVE WH-PCT(WS-J) TO WS-E-PCT
               MOVE 'PCT OF ACCOUNT' TO WS-L-TEXT(56:14)
               MOVE WS-E-PCT TO WS-L-TEXT(71:7)
               PERFORM 8030-LINE
           END-PERFORM
           PERFORM 8040-BLANK
           MOVE 'C = COVERED LOTS, N = NONCOVERED LOTS, M = BOTH'
             TO WS-L-TEXT(1:60)
           PERFORM 8030-LINE
           IF WS-HLD-FOOTNOTE = 'Y'
               MOVE '* PRICE HELD: LAST AVAILABLE PRICE USED'
                 TO WS-L-TEXT(1:60)
               PERFORM 8030-LINE
           END-IF
           IF WS-HLD-FVNOTE = 'Y'
               MOVE '* FAIR VALUE UNDER REVIEW' TO WS-L-TEXT(1:60)
               PERFORM 8030-LINE
           END-IF.
           IF WS-HLD-N > 0
               PERFORM 8330-LOT-DETAIL
           END-IF.
       8310-HOLDING-LINE.
           MOVE SPACES TO WS-L-TEXT
           MOVE WH-SEC(WS-J) TO WS-L-TEXT(1:10)
           MOVE WH-DESC(WS-J) TO WS-L-TEXT(11:24)
           MOVE WH-QTY(WS-J) TO WS-E-QTY
           MOVE WS-E-QTY TO WS-L-TEXT(35:16)
           MOVE WH-PRICE(WS-J) TO WS-E-PRICE
           MOVE WS-E-PRICE TO WS-L-TEXT(51:12)
           MOVE WH-MV(WS-J) TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(64:17)
           MOVE WH-BASIS(WS-J) TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(82:17)
           MOVE WH-COVER(WS-J) TO WS-L-TEXT(100:1)
           MOVE WH-UNREAL(WS-J) TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(102:17)
           IF WH-FLAG(WS-J)(1:8) = 'PRC-HELD'
              OR WH-FLAG(WS-J)(1:7) = 'FV-REVW'
               MOVE '*' TO WS-L-TEXT(120:1)
           END-IF
           PERFORM 8030-LINE.
      *----------------------------------------------------------------*
      * ACTIVITY PAGE                                                  *
      *----------------------------------------------------------------*
       8400-PAGE-ACTIVITY.
           PERFORM 8010-NEW-PAGE
           PERFORM 8040-BLANK
           MOVE 'ACCOUNT ACTIVITY' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           STRING 'DATE        DESCRIPTION                        '
                  'QUANTITY        PRICE            AMOUNT  REFERENCE'
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE ALL '-' TO WS-L-TEXT
           PERFORM 8030-LINE
           IF WS-ACT-N = 0
               MOVE 'NO ACTIVITY IN THIS PERIOD' TO WS-L-TEXT(6:30)
               PERFORM 8030-LINE
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-ACT-N
               MOVE SPACES TO WS-L-TEXT
               MOVE WX-DATE(WS-J) TO WS-D8
               PERFORM 8080-FMT-DATE
               MOVE WS-E-DATE TO WS-L-TEXT(1:10)
               MOVE WX-DESC(WS-J) TO WS-L-TEXT(12:32)
               MOVE WX-QTY(WS-J) TO WS-E-QTY
               MOVE WS-E-QTY TO WS-L-TEXT(43:16)
               MOVE WX-PRICE(WS-J) TO WS-E-PRICE
               MOVE WS-E-PRICE TO WS-L-TEXT(60:12)
               MOVE WX-AMOUNT(WS-J) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(73:19)
               MOVE WX-REF(WS-J) TO WS-L-TEXT(94:20)
               PERFORM 8030-LINE
           END-PERFORM
           MOVE ALL '-' TO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE 'PURCHASES (NET)' TO WS-L-TEXT(1:20)
           MOVE WS-ACT-BUY TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(73:19)
           PERFORM 8030-LINE
           MOVE 'SALES (NET)' TO WS-L-TEXT(1:20)
           MOVE WS-ACT-SELL TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(73:19)
           PERFORM 8030-LINE
           MOVE 'COMMISSIONS' TO WS-L-TEXT(1:20)
           MOVE WS-ACT-COMM TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(73:19)
           PERFORM 8030-LINE
           MOVE 'SEC AND TAF FEES' TO WS-L-TEXT(1:20)
           MOVE WS-ACT-FEES TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(73:19)
           PERFORM 8030-LINE
           IF WS-ACT-CANCELLED > 0
               MOVE WS-ACT-CANCELLED TO WS-E-CNT
               STRING 'CANCELLED TRADES SHOWN FOR INFORMATION: '
                      WS-E-CNT DELIMITED BY SIZE INTO WS-L-TEXT
               PERFORM 8030-LINE
           END-IF
           PERFORM 8450-CONFIRM-DETAILS.
      *----------------------------------------------------------------*
      * INCOME PAGE                                                    *
      *----------------------------------------------------------------*
       8500-PAGE-INCOME.
           PERFORM 8010-NEW-PAGE
           PERFORM 8040-BLANK
           MOVE 'INCOME SUMMARY' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE ALL '-' TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE
           MOVE 'DIVIDENDS' TO WS-L-TEXT(6:30)
           MOVE WS-INC-DIV TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'BOND INTEREST' TO WS-L-TEXT(6:30)
           MOVE WS-INC-INT TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'SWEEP INTEREST CREDITED' TO WS-L-TEXT(6:30)
           MOVE WS-INC-SWEEP TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'OTHER INCOME' TO WS-L-TEXT(6:30)
           MOVE WS-INC-OTHER TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           IF WS-INC-WHT NOT = 0
               COMPUTE WS-WORK-AMT = 0 - WS-INC-WHT
               MOVE WS-WORK-AMT TO WS-E-AMT
               MOVE 'TAX WITHHELD' TO WS-L-TEXT(6:30)
               MOVE WS-E-AMT TO WS-L-TEXT(50:19)
               PERFORM 8030-LINE
           END-IF
           MOVE ALL '-' TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'TOTAL INCOME THIS PERIOD' TO WS-L-TEXT(6:30)
           MOVE WS-INC-TOTAL TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           PERFORM 8040-BLANK
           MOVE 'SWEEP INTEREST ACCRUED, NOT YET CREDITED'
             TO WS-L-TEXT(6:45)
           MOVE WS-INC-ACCR TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           PERFORM 8040-BLANK
           MOVE 'PAID DIVIDENDS AND INTEREST' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE 0 TO WS-K
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ENTL-N
               IF WE-ACCT(WS-I) = WS-S-ACCT
                  AND WE-PAY-DATE(WS-I) >= WS-PER-START
                  AND WE-PAY-DATE(WS-I) <= WS-PER-END
                  AND WE-STATUS(WS-I) = 'PAID'
                   ADD 1 TO WS-K
                   MOVE SPACES TO WS-L-TEXT
                   MOVE WE-PAY-DATE(WS-I) TO WS-D8
                   PERFORM 8080-FMT-DATE
                   MOVE WS-E-DATE TO WS-L-TEXT(6:10)
                   MOVE WE-TYPE(WS-I) TO WS-L-TEXT(18:4)
                   MOVE WE-SEC(WS-I) TO WS-L-TEXT(24:12)
                   MOVE WE-QTY(WS-I) TO WS-E-QTY
                   MOVE WS-E-QTY TO WS-L-TEXT(37:16)
                   MOVE WE-GROSS(WS-I) TO WS-E-AMT
                   MOVE WS-E-AMT TO WS-L-TEXT(54:19)
                   MOVE WE-NET(WS-I) TO WS-E-AMT
                   MOVE WS-E-AMT TO WS-L-TEXT(75:19)
                   PERFORM 8030-LINE
               END-IF
           END-PERFORM
           IF WS-K = 0
               MOVE 'NONE PAID IN THIS PERIOD' TO WS-L-TEXT(8:30)
               PERFORM 8030-LINE
               END-IF
           PERFORM 8510-INCOME-TO-DATE-BLOCK.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-005 PERFORMANCE PAGE (ADVISORY ACCOUNTS)
      *----------------------------------------------------------------*
       8600-PAGE-PERFORMANCE.
           PERFORM 8010-NEW-PAGE
           PERFORM 8040-BLANK
           MOVE 'PERFORMANCE (TIME-WEIGHTED RETURN)' TO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           MOVE 'PERIOD                 NET OF FEES    GROSS OF FEES'
             TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE
           MOVE ALL '-' TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE
           MOVE 'THIS MONTH' TO WS-L-TEXT(6:20)
           PERFORM 8610-PERF-VALUES-M
           MOVE 'QUARTER TO DATE' TO WS-L-TEXT(6:20)
           COMPUTE WS-WORK-PCT = WS-PF-Q-NET * 100
           MOVE WS-WORK-PCT TO WS-E-RET
           MOVE WS-E-RET TO WS-L-TEXT(30:9)
           COMPUTE WS-WORK-PCT = WS-PF-Q-GROSS * 100
           MOVE WS-WORK-PCT TO WS-E-RET
           MOVE WS-E-RET TO WS-L-TEXT(46:9)
           PERFORM 8030-LINE
           MOVE 'YEAR TO DATE' TO WS-L-TEXT(6:20)
           IF WS-PF-HAVE-Y = 'Y'
               COMPUTE WS-WORK-PCT = WS-PF-Y-NET * 100
               MOVE WS-WORK-PCT TO WS-E-RET
               MOVE WS-E-RET TO WS-L-TEXT(30:9)
               COMPUTE WS-WORK-PCT = WS-PF-Y-GROSS * 100
               MOVE WS-WORK-PCT TO WS-E-RET
               MOVE WS-E-RET TO WS-L-TEXT(46:9)
           ELSE
               MOVE 'N/A' TO WS-L-TEXT(34:3)
           END-IF
           PERFORM 8030-LINE
           PERFORM 8040-BLANK
           IF WS-PF-ANN = 'Y'
               MOVE 'PERIODS OVER ONE YEAR MAY BE SHOWN ANNUALISED'
                 TO WS-L-TEXT(6:60)
           ELSE
               MOVE 'RETURNS ARE CUMULATIVE AND NOT ANNUALISED'
                 TO WS-L-TEXT(6:60)
           END-IF
           PERFORM 8030-LINE
           MOVE 'PAST PERFORMANCE DOES NOT GUARANTEE FUTURE RESULTS'
             TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE.
       8610-PERF-VALUES-M.
           IF WS-PF-HAVE-M = 'Y'
               COMPUTE WS-WORK-PCT = WS-PF-M-NET * 100
               MOVE WS-WORK-PCT TO WS-E-RET
               MOVE WS-E-RET TO WS-L-TEXT(30:9)
               COMPUTE WS-WORK-PCT = WS-PF-M-GROSS * 100
               MOVE WS-WORK-PCT TO WS-E-RET
               MOVE WS-E-RET TO WS-L-TEXT(46:9)
           ELSE
               MOVE 'N/A' TO WS-L-TEXT(34:3)
           END-IF
           PERFORM 8030-LINE.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-004 DISCLOSURES: SIPC, FREE-CREDIT BALANCE NOTICE,
      *> SWEEP BANK LIST, ADVISORY FEE DISCLOSURE, COST-BASIS METHOD
      *----------------------------------------------------------------*
       8700-PAGE-DISCLOSURES.
           PERFORM 8010-NEW-PAGE
           PERFORM 8040-BLANK
           MOVE 'DISCLOSURES' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE ALL '-' TO WS-L-TEXT(6:100)
           PERFORM 8030-LINE
           MOVE 'SIPC PROTECTION' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           PERFORM 8710-DISC-SIPC
           PERFORM 8040-BLANK
           MOVE 'FREE CREDIT BALANCES (RULE 15C3-2)' TO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           PERFORM 8720-DISC-FREE-CREDIT
           PERFORM 8040-BLANK
           MOVE 'SWEEP PROGRAM BANKS' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           PERFORM 8730-DISC-BANKS
           PERFORM 8040-BLANK
           MOVE 'COST BASIS METHOD' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           PERFORM 8740-DISC-BASIS
           IF WS-S-ADVISORY = 'Y' OR WS-FEE-TOTAL NOT = 0
               PERFORM 8040-BLANK
               MOVE 'ADVISORY FEE DISCLOSURE' TO WS-L-TEXT(6:30)
               PERFORM 8030-LINE
               PERFORM 8750-DISC-FEES
           END-IF
           PERFORM 8040-BLANK
           MOVE 'PLEASE REVIEW THIS STATEMENT; REPORT ANY DISCREPANCY'
             TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE
           MOVE 'WITHIN TEN BUSINESS DAYS. SYNTHETIC SAMPLE DOCUMENT.'
             TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE.
       8710-DISC-SIPC.
           MOVE 'TERRAFORTUNA WEALTHCORE IS A MEMBER OF SIPC, WHICH'
             TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE
           MOVE 'PROTECTS SECURITIES CUSTOMERS OF ITS MEMBERS UP TO'
             TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE
           MOVE '$500,000 (INCLUDING $250,000 FOR CASH). SIPC DOES NOT'
             TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE
           MOVE 'PROTECT AGAINST MARKET LOSSES.' TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE.
       8720-DISC-FREE-CREDIT.
           MOVE 'FREE CREDIT BALANCES ARE PAYABLE TO YOU ON DEMAND.'
             TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE
           MOVE WS-VC-SWEEP-END TO WS-E-AMT
           STRING 'YOUR FREE CREDIT (SWEEP) BALANCE AT PERIOD END: '
                  WS-E-AMT DELIMITED BY SIZE INTO WS-L-TEXT(8:80)
           PERFORM 8030-LINE
           IF WA-SWEEP-FLAG(WS-AI) = 'Y'
               MOVE 'BALANCES ARE SWEPT TO PROGRAM BANKS LISTED BELOW.'
                 TO WS-L-TEXT(8:70)
           ELSE
               MOVE 'THIS ACCOUNT DOES NOT USE THE SWEEP PROGRAM.'
                 TO WS-L-TEXT(8:70)
           END-IF
           PERFORM 8030-LINE.
       8730-DISC-BANKS.
           MOVE 0 TO WS-K
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-BANK-N
               IF WK-STATUS(WS-I) = 'A'
                   ADD 1 TO WS-K
                   MOVE SPACES TO WS-L-TEXT
                   MOVE WK-SEQ(WS-I) TO WS-L-TEXT(8:2)
                   MOVE WK-NAME(WS-I) TO WS-L-TEXT(11:40)
                   MOVE 'DEPOSIT LIMIT' TO WS-L-TEXT(53:13)
                   MOVE WK-CAP(WS-I) TO WS-E-AMT
                   MOVE WS-E-AMT TO WS-L-TEXT(67:19)
                   PERFORM 8030-LINE
               END-IF
           END-PERFORM
           IF WS-K = 0
               MOVE 'NO PROGRAM BANK ACTIVE' TO WS-L-TEXT(8:30)
               PERFORM 8030-LINE
           END-IF
           MOVE 'BANK DEPOSITS ARE INSURED BY THE FDIC, NOT SIPC.'
             TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE.
       8740-DISC-BASIS.
           EVALUATE WA-LOT-METHOD(WS-AI)
               WHEN 'FIFO'
                   MOVE 'FIRST IN, FIRST OUT (FIFO)' TO WS-L-TEXT(8:40)
               WHEN 'LIFO'
                   MOVE 'LAST IN, FIRST OUT (LIFO)' TO WS-L-TEXT(8:40)
               WHEN 'HIFO'
                   MOVE 'HIGHEST COST FIRST (HIFO)' TO WS-L-TEXT(8:40)
               WHEN 'SPEC'
                   MOVE 'SPECIFIC LOT IDENTIFICATION' TO WS-L-TEXT(8:40)
               WHEN 'AVG '
               WHEN 'AVGC'
                   MOVE 'AVERAGE COST' TO WS-L-TEXT(8:40)
               WHEN OTHER
                   STRING 'METHOD ' WA-LOT-METHOD(WS-AI)
                       DELIMITED BY SIZE INTO WS-L-TEXT(8:40)
           END-EVALUATE
           PERFORM 8030-LINE
           MOVE 'COST BASIS ON COVERED LOTS IS REPORTED TO THE IRS.'
             TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE
           MOVE 'NONCOVERED LOT BASIS IS SHOWN FOR INFORMATION ONLY.'
             TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE.
       8750-DISC-FEES.
           STRING 'FEE SCHEDULE ' WA-FEE-SCHED(WS-AI)
               DELIMITED BY SIZE INTO WS-L-TEXT(8:40)
           PERFORM 8030-LINE
           MOVE 'ADVISORY FEES THIS PERIOD' TO WS-L-TEXT(8:30)
           MOVE WS-FEE-ADV TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'OTHER FEES THIS PERIOD' TO WS-L-TEXT(8:30)
           MOVE WS-FEE-OTHER TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'TOTAL FEES THIS PERIOD' TO WS-L-TEXT(8:30)
           MOVE WS-FEE-TOTAL TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'FEES ARE CHARGED AS SET OUT IN THE ADVISORY AGREEMENT'
             TO WS-L-TEXT(8:70)
           PERFORM 8030-LINE.
      *----------------------------------------------------------------*
      *> RULE RPT-BR-061 STATEMENTS ARE INDEXED, RETENTION CLASS 17A4B,
      *> HOT TIER 2 YEARS, RETAINED 6 YEARS. HELD DELIVERY -> HELD.
      *----------------------------------------------------------------*
       8900-INDEX.
           IF WS-REPRINT = 'Y' AND WS-S-DUP = 'Y'
               PERFORM 8910-NEXT-SEQ
           END-IF
           MOVE RX-BUS-DATE TO DX-CREATE-DATE
           MOVE RX-RUN-ID TO DX-RUN-ID
           MOVE RX-JOB-NAME TO DX-SOURCE-JOB
           MOVE WS-S-CLIENT TO DX-CLIENT-ID
           MOVE WS-S-DELIVERY TO DX-DELIVERY
           STRING 'STATEMENTS/' DX-DOC-TYPE '/' DX-ACCOUNT-NO '/'
                  DX-PERIOD '-' DX-SEQ
                  DELIMITED BY SIZE INTO DX-OBJECT-KEY
           MOVE '17A4B' TO DX-RET-CLASS
           MOVE 2 TO WS-YEARS
           PERFORM 8920-ADD-YEARS
           MOVE WS-PLUS TO DX-HOT-UNTIL
           MOVE 6 TO WS-YEARS
           PERFORM 8920-ADD-YEARS
           MOVE WS-PLUS TO DX-RETAIN-UNTIL
           MOVE 'N' TO DX-LEGAL-HOLD
           MOVE WS-VC-END TO DX-AMOUNT
           MOVE WS-STMT-LINES TO DX-LINES
           IF WS-S-DELIVERY = 'HOLD'
               MOVE 'HELD' TO DX-STATUS
               ADD 1 TO WS-N-HELD
               MOVE 'RPT-BR-063' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE DX-DOC-ID TO ER-RECORD-KEY
               MOVE 'DX-DELIVERY' TO ER-FIELD-NAME
               MOVE WS-S-HOLD-WHY TO ER-FIELD-VALUE
               MOVE 'STATEMENT HELD - NO DELIVERY ADDRESS, TO BRANCH'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           ELSE
               MOVE 'PUBL' TO DX-STATUS
               IF WS-S-DELIVERY = 'EDEL'
                   ADD 1 TO WS-N-EDEL
               ELSE
                   ADD 1 TO WS-N-MAIL
               END-IF
           END-IF
           MOVE RPT-DOCINDX-REC TO DXF-REC
           WRITE DXF-REC
           IF WS-FS-DX = '22'
               REWRITE DXF-REC
           END-IF
           IF WS-FS-DX NOT = '00'
               MOVE 'U0105' TO RX-ABEND-CODE
               MOVE 'WRITE FAILED ON RPTDIDX' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT.
       8910-NEXT-SEQ.
           PERFORM VARYING DX-SEQ FROM 2 BY 1 UNTIL DX-SEQ >= 99
               MOVE DX-DOC-ID TO DXF-KEY
               READ DIDX-FILE
                   INVALID KEY CONTINUE
               END-READ
               IF WS-FS-DX NOT = '00'
                   EXIT PERFORM
               END-IF
           END-PERFORM.
       8920-ADD-YEARS.
           MOVE RX-BUS-DATE TO WS-D8
           ADD WS-YEARS TO WS-D8-YYYY
           IF WS-D8-MM = 2 AND WS-D8-DD = 29
               MOVE 28 TO WS-D8-DD
           END-IF
           MOVE WS-D8 TO WS-PLUS.
      *----------------------------------------------------------------*
      * PRINT VENDOR STREAM HEADER / TRAILER AND CONTROL REPORT        *
      *----------------------------------------------------------------*
       0400-STREAM-HEADER.
           MOVE '1' TO WS-L-CC
           MOVE SPACES TO WS-L-TEXT
           STRING 'HDR WCL.RPT.STATEMENTS BDATE ' RX-BUS-DATE
                  ' RUN ' RX-RUN-ID ' PGM RPTR1800 CYCLE ' WS-CYCLE
                  ' PERIOD ' WS-PER-START '-' WS-PER-END
                  DELIMITED BY SIZE INTO WS-L-TEXT
           WRITE STMT-REC FROM WS-L.
       0600-STREAM-TRAILER.
           MOVE '1' TO WS-L-CC
           MOVE SPACES TO WS-L-TEXT
           MOVE WS-N-PRODUCED TO WS-E-CNT
           MOVE WS-N-PAGES TO WS-E-CNT2
           MOVE WS-T-END TO WS-E-AMT
           STRING 'TRL STATEMENTS ' WS-E-CNT ' PAGES ' WS-E-CNT2
                  ' ENDING VALUE ' WS-E-AMT
                  DELIMITED BY SIZE INTO WS-L-TEXT
           WRITE STMT-REC FROM WS-L
           MOVE WS-N-PRODUCED TO WS-CTL-COUNT
           MOVE WS-T-END TO WS-CTL-AMOUNT.
       0500-CONTROL-HEADER.
           MOVE '1' TO WS-C-CC
           MOVE SPACES TO WS-C-TEXT
           STRING 'RPTR1800 STATEMENT PRODUCTION CONTROL BUSINESS DATE '
                  RX-BUS-DATE '  RUN ' RX-RUN-ID
                  DELIMITED BY SIZE INTO WS-C-TEXT
           WRITE CTRL-REC FROM WS-C
           MOVE ' ' TO WS-C-CC
           MOVE SPACES TO WS-C-TEXT
           STRING 'CYCLE ' WS-CYCLE '  PERIOD ' WS-PER-START '-'
                  WS-PER-END '  QUARTER START ' WS-QTR-START
                  DELIMITED BY SIZE INTO WS-C-TEXT
           WRITE CTRL-REC FROM WS-C
           MOVE ALL '-' TO WS-C-TEXT
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           STRING 'ACCOUNT     REASON  DELV  PAGES  BEGINNING VALUE'
                  '      ENDING VALUE   CHANGE IN MV'
                  DELIMITED BY SIZE INTO WS-C-TEXT
           WRITE CTRL-REC FROM WS-C.
       8950-CONTROL-LINE.
           MOVE SPACES TO WS-C-TEXT
           MOVE WS-S-ACCT TO WS-C-TEXT(1:10)
           MOVE WS-S-REASON TO WS-C-TEXT(13:4)
           MOVE WS-S-DELIVERY TO WS-C-TEXT(21:4)
           MOVE WS-STMT-PAGES TO WS-E-PAGE
           MOVE WS-E-PAGE TO WS-C-TEXT(28:3)
           MOVE WS-VC-BEG TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(33:19)
           MOVE WS-VC-END TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(53:19)
           MOVE WS-VC-CHG TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(73:19)
           IF WS-S-SUPPRESS = 'Y'
               MOVE 'SUPPRESSED' TO WS-C-TEXT(94:10)
           END-IF
           IF WS-S-DUP = 'Y' AND WS-REPRINT NOT = 'Y'
               MOVE 'ALREADY INDEXED' TO WS-C-TEXT(94:15)
           END-IF
           WRITE CTRL-REC FROM WS-C.
       0700-CONTROL-REPORT.
           MOVE SPACES TO WS-C-TEXT
           MOVE ALL '-' TO WS-C-TEXT
           WRITE CTRL-REC FROM WS-C
           PERFORM 0710-CTL-COUNTS
           PERFORM 0720-CTL-TOTALS
           PERFORM 0730-HOUSEHOLD-REPORT.
       0710-CTL-COUNTS.
           MOVE SPACES TO WS-C-TEXT
           MOVE 'ACCOUNTS ON MASTER' TO WS-C-TEXT(1:30)
           MOVE WS-N-ACCTS TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'SELECTED - ACTIVITY' TO WS-C-TEXT(1:30)
           MOVE WS-N-ACTIVITY TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'SELECTED - QUARTERLY POSITION' TO WS-C-TEXT(1:30)
           MOVE WS-N-QUARTER TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'NOT DUE THIS CYCLE' TO WS-C-TEXT(1:30)
           MOVE WS-N-NOT-DUE TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'HOUSE ACCOUNTS EXCLUDED' TO WS-C-TEXT(1:30)
           MOVE WS-N-HOUSE TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'STATEMENTS PRODUCED' TO WS-C-TEXT(1:30)
           MOVE WS-N-PRODUCED TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'SUPPRESSED OUT OF BALANCE' TO WS-C-TEXT(1:30)
           MOVE WS-N-SUPPRESSED TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'ALREADY INDEXED (RERUN)' TO WS-C-TEXT(1:30)
           MOVE WS-N-DUP TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'DELIVERY E-DELIVERY / MAIL / HELD' TO WS-C-TEXT(1:34)
           MOVE WS-N-EDEL TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           MOVE WS-N-MAIL TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(50:9)
           MOVE WS-N-HELD TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(60:9)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'PAGES' TO WS-C-TEXT(1:30)
           MOVE WS-N-PAGES TO WS-E-CNT
           MOVE WS-E-CNT TO WS-C-TEXT(40:9)
           WRITE CTRL-REC FROM WS-C.
       0720-CTL-TOTALS.
           MOVE SPACES TO WS-C-TEXT
           MOVE 'TOTAL BEGINNING VALUE' TO WS-C-TEXT(1:30)
           MOVE WS-T-BEG TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(36:19)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'TOTAL DEPOSITS' TO WS-C-TEXT(1:30)
           MOVE WS-T-DEP TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(36:19)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'TOTAL WITHDRAWALS' TO WS-C-TEXT(1:30)
           MOVE WS-T-WD TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(36:19)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'TOTAL INCOME' TO WS-C-TEXT(1:30)
           MOVE WS-T-INC TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(36:19)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'TOTAL CHANGE IN MARKET VALUE' TO WS-C-TEXT(1:30)
           MOVE WS-T-CHG TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(36:19)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'TOTAL FEES' TO WS-C-TEXT(1:30)
           MOVE WS-T-FEE TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(36:19)
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           MOVE 'TOTAL ENDING VALUE' TO WS-C-TEXT(1:30)
           MOVE WS-T-END TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(36:19)
           WRITE CTRL-REC FROM WS-C
           COMPUTE WS-WORK-AMT = WS-T-BEG + WS-T-DEP - WS-T-WD
                               + WS-T-INC + WS-T-CHG - WS-T-FEE
                               - WS-T-END
           MOVE SPACES TO WS-C-TEXT
           MOVE 'CONTROL FOOTING DIFFERENCE' TO WS-C-TEXT(1:30)
           MOVE WS-WORK-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(36:19)
           WRITE CTRL-REC FROM WS-C
           IF WS-WORK-AMT NOT = 0
               MOVE 'RPT-BR-002' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE 'CONTROL TOTALS' TO ER-RECORD-KEY
               MOVE 'CONTROL TOTALS DO NOT FOOT' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           MOVE SPACES TO WS-C-TEXT
           MOVE 'ENDING VALUE OF SUPPRESSED STATEMENTS'
             TO WS-C-TEXT(1:38)
           MOVE WS-T-SUP-END TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(40:19)
           WRITE CTRL-REC FROM WS-C.
       0800-DISPLAY-TOTALS.
           MOVE WS-N-SELECTED TO WS-E-CNT
           DISPLAY 'RPTR1800 SELECTED ' WS-E-CNT ' PRODUCED '
                   WS-N-PRODUCED ' SUPPRESSED ' WS-N-SUPPRESSED
                   ' ALREADY INDEXED ' WS-N-DUP ' HELD ' WS-N-HELD
           MOVE WS-T-END TO WS-E-AMT
           DISPLAY 'RPTR1800 TOTAL ENDING VALUE ' WS-E-AMT.
      *----------------------------------------------------------------*
      * REALISED GAINS AND LOSSES FROM LOT RELIEF.                     *
      * A RELIEF BELONGS TO THE PERIOD OF ITS SELL TRADE'S TRADE DATE  *
      * (BUSINESS DATE WHEN THE TRADE IS NOT ON THE MASTER). REVERSED  *
      * RELIEFS (STATUS R, E.G. A CANCELLED SALE) ARE COUNTED BUT NOT  *
      * INCLUDED IN THE TOTALS. YEAR TO DATE USES THE SAME RULES.      *
      *----------------------------------------------------------------*
       5400-REALISED.
           INITIALIZE WS-RG
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RELF-N
               IF WL-RL-ACCT(WS-I) = WS-S-ACCT
                   PERFORM 5410-RELIEF-DATE
                   IF WL-RL-STATUS(WS-I) = 'R'
                       IF WS-RG-DATE >= WS-PER-START
                          AND WS-RG-DATE <= WS-PER-END
                           ADD 1 TO WS-RG-REVERSED
                       END-IF
                   ELSE
                       IF WS-RG-DATE >= WS-PER-START
                          AND WS-RG-DATE <= WS-PER-END
                           ADD 1 TO WS-RG-N
                           ADD WL-RL-PROCEEDS(WS-I) TO WS-RG-PROCEEDS
                           ADD WL-RL-BASIS(WS-I) TO WS-RG-BASIS
                           ADD WL-RL-GAIN-ST(WS-I) TO WS-RG-ST
                           ADD WL-RL-GAIN-LT(WS-I) TO WS-RG-LT
                           ADD WL-RL-WASH(WS-I) TO WS-RG-WASH
                           PERFORM 5420-RELIEF-CONSISTENCY
                       END-IF
                       IF WS-RG-DATE >= WS-YTD-START
                          AND WS-RG-DATE <= WS-PER-END
                           ADD 1 TO WS-RG-YTD-N
                           ADD WL-RL-GAIN-ST(WS-I) TO WS-RG-YTD-ST
                           ADD WL-RL-GAIN-LT(WS-I) TO WS-RG-YTD-LT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.
       5410-RELIEF-DATE.
           MOVE 'N' TO WS-RG-FOUND
           MOVE WL-RL-BUS-DATE(WS-I) TO WS-RG-DATE
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-TRD-N
               IF WT-TRADE-ID(WS-K) = WL-RL-TRADE(WS-I)
                   MOVE WT-TRADE-DATE(WS-K) TO WS-RG-DATE
                   MOVE 'Y' TO WS-RG-FOUND
               END-IF
           END-PERFORM.
      * PROCEEDS - BASIS SHOULD EQUAL SHORT + LONG TERM GAIN, EXCEPT
      * WHERE A WASH SALE DISALLOWS PART OF A LOSS
       5420-RELIEF-CONSISTENCY.
           COMPUTE WS-WORK-AMT = WL-RL-PROCEEDS(WS-I)
                               - WL-RL-BASIS(WS-I)
                               - WL-RL-GAIN-ST(WS-I)
                               - WL-RL-GAIN-LT(WS-I)
                               - WL-RL-WASH(WS-I)
           IF (WS-WORK-AMT > 0.01 OR WS-WORK-AMT < -0.01)
              AND WL-RL-WASH(WS-I) = 0
               ADD 1 TO WS-RG-MISMATCH
               MOVE 'RPT-BR-003' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               STRING WL-RL-TRADE(WS-I) ' ' WL-RL-SEQ(WS-I)
                   DELIMITED BY SIZE INTO ER-RECORD-KEY
               MOVE 'RL-GAIN' TO ER-FIELD-NAME
               MOVE WS-WORK-AMT TO WS-E-AMT
               MOVE WS-E-AMT TO ER-FIELD-VALUE
               MOVE 'LOT RELIEF GAIN DIFFERS FROM PROCEEDS LESS BASIS'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
      *----------------------------------------------------------------*
      * ASSET ALLOCATION AT PERIOD END: SECURITIES BY ASSET CLASS PLUS *
      * CASH AND SWEEP, AS A PERCENTAGE OF THE ENDING VALUE.           *
      *----------------------------------------------------------------*
       5500-ALLOCATION.
           INITIALIZE WS-ALLOC
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-HLD-N
               MOVE 'N' TO WS-AL-FOUND
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-AL-N
                   IF WS-AL-CLASS(WS-K) = WH-CLASS(WS-J)
                       MOVE 'Y' TO WS-AL-FOUND
                       ADD WH-MV(WS-J) TO WS-AL-MV(WS-K)
                       ADD WH-BASIS(WS-J) TO WS-AL-BASIS(WS-K)
                       ADD 1 TO WS-AL-CNT(WS-K)
                   END-IF
               END-PERFORM
               IF WS-AL-FOUND = 'N' AND WS-AL-N < 12
                   ADD 1 TO WS-AL-N
                   MOVE WS-AL-N TO WS-K
                   MOVE WH-CLASS(WS-J) TO WS-AL-CLASS(WS-K)
                   MOVE WH-MV(WS-J) TO WS-AL-MV(WS-K)
                   MOVE WH-BASIS(WS-J) TO WS-AL-BASIS(WS-K)
                   MOVE 1 TO WS-AL-CNT(WS-K)
               END-IF
           END-PERFORM
           COMPUTE WS-AL-CASH = WS-VC-CASH-END + WS-VC-SWEEP-END
           COMPUTE WS-AL-TOTAL = WS-HLD-MV + WS-AL-CASH.
       5510-CLASS-NAME.
           EVALUATE WS-AL-CLASS(WS-K)
               WHEN 'EQ' MOVE 'EQUITIES' TO WS-CLASS-NAME
               WHEN 'CB' MOVE 'CORPORATE BONDS' TO WS-CLASS-NAME
               WHEN 'GB' MOVE 'GOVERNMENT BONDS' TO WS-CLASS-NAME
               WHEN 'MB' MOVE 'MUNICIPAL BONDS' TO WS-CLASS-NAME
               WHEN 'MF' MOVE 'MUTUAL FUNDS' TO WS-CLASS-NAME
               WHEN 'EF' MOVE 'EXCHANGE TRADED FUNDS' TO WS-CLASS-NAME
               WHEN 'OP' MOVE 'OPTIONS' TO WS-CLASS-NAME
               WHEN 'PF' MOVE 'PREFERRED STOCK' TO WS-CLASS-NAME
               WHEN OTHER
                   STRING 'ASSET CLASS ' WS-AL-CLASS(WS-K)
                       DELIMITED BY SIZE INTO WS-CLASS-NAME
           END-EVALUATE.
      *----------------------------------------------------------------*
      * TRADES TRADED IN THE PERIOD OR EARLIER WHOSE SETTLEMENT DATE   *
      * IS AFTER THE PERIOD END (PENDING SETTLEMENTS).                 *
      *----------------------------------------------------------------*
       5600-PENDING-SETTLEMENTS.
           INITIALIZE WS-PEND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TRD-N
               IF WT-ACCT(WS-I) = WS-S-ACCT
                  AND WT-TRADE-DATE(WS-I) <= WS-PER-END
                  AND WT-SETTLE-DATE(WS-I) > WS-PER-END
                  AND WT-QTY(WS-I) NOT = 0
                  AND WT-STATUS(WS-I) NOT = 'CX'
                   ADD 1 TO WS-PD-N
                   IF WT-SIDE(WS-I) = 'B' OR WT-SIDE(WS-I) = 'BC'
                       ADD WT-NET(WS-I) TO WS-PD-BUY
                   ELSE
                       ADD WT-NET(WS-I) TO WS-PD-SELL
                   END-IF
               END-IF
           END-PERFORM
           COMPUTE WS-PD-NET = WS-PD-SELL - WS-PD-BUY.
      *----------------------------------------------------------------*
      * REALISED GAINS AND LOSSES PAGE                                 *
      *----------------------------------------------------------------*
       8420-PAGE-REALISED.
           PERFORM 8010-NEW-PAGE
           PERFORM 8040-BLANK
           MOVE 'REALISED GAINS AND LOSSES' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           STRING 'SOLD        SECURITY     ACQUIRED    TERM'
                  '       QUANTITY         PROCEEDS'
                  '      COST BASIS      GAIN/LOSS'
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE ALL '-' TO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE 0 TO WS-LD-N
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RELF-N
               IF WL-RL-ACCT(WS-I) = WS-S-ACCT
                   PERFORM 5410-RELIEF-DATE
                   IF WS-RG-DATE >= WS-PER-START
                      AND WS-RG-DATE <= WS-PER-END
                       PERFORM 8430-REALISED-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-LD-N = 0
               MOVE 'NO SECURITIES SOLD IN THIS PERIOD'
                 TO WS-L-TEXT(6:40)
               PERFORM 8030-LINE
           END-IF
           MOVE ALL '-' TO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE 'TOTAL (EXCLUDING REVERSED)' TO WS-L-TEXT(1:30)
           MOVE WS-RG-PROCEEDS TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(63:17)
           MOVE WS-RG-BASIS TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(81:17)
           COMPUTE WS-WORK-AMT = WS-RG-ST + WS-RG-LT
           MOVE WS-WORK-AMT TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(99:17)
           PERFORM 8030-LINE
           PERFORM 8040-BLANK
           MOVE 'SHORT-TERM GAIN/LOSS THIS PERIOD' TO WS-L-TEXT(6:40)
           MOVE WS-RG-ST TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'LONG-TERM GAIN/LOSS THIS PERIOD' TO WS-L-TEXT(6:40)
           MOVE WS-RG-LT TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           IF WS-RG-WASH NOT = 0
               MOVE 'WASH SALE LOSSES DISALLOWED' TO WS-L-TEXT(6:40)
               MOVE WS-RG-WASH TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(50:19)
               PERFORM 8030-LINE
           END-IF
           MOVE 'SHORT-TERM GAIN/LOSS YEAR TO DATE' TO WS-L-TEXT(6:40)
           MOVE WS-RG-YTD-ST TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE 'LONG-TERM GAIN/LOSS YEAR TO DATE' TO WS-L-TEXT(6:40)
           MOVE WS-RG-YTD-LT TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           IF WS-RG-REVERSED > 0
               PERFORM 8040-BLANK
               MOVE WS-RG-REVERSED TO WS-E-CNT
               STRING 'REVERSED LOT RELIEFS (CANCELLED SALES): '
                      WS-E-CNT DELIMITED BY SIZE INTO WS-L-TEXT(6:70)
               PERFORM 8030-LINE
           END-IF
           PERFORM 8040-BLANK
           MOVE 'S = SHORT TERM (HELD ONE YEAR OR LESS), L = LONG TERM'
             TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE
           MOVE 'REALISED AMOUNTS ARE INFORMATIONAL; SEE FORM 1099-B.'
             TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE.
       8430-REALISED-LINE.
           ADD 1 TO WS-LD-N
           MOVE SPACES TO WS-L-TEXT
           MOVE WS-RG-DATE TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-E-DATE TO WS-L-TEXT(1:10)
           MOVE WL-RL-SEC(WS-I) TO WS-L-TEXT(12:12)
           MOVE WL-RL-ACQ(WS-I) TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-E-DATE TO WS-L-TEXT(25:10)
           MOVE WL-RL-TERM(WS-I) TO WS-L-TEXT(38:1)
           MOVE WL-RL-QTY(WS-I) TO WS-E-QTY
           MOVE WS-E-QTY TO WS-L-TEXT(41:16)
           MOVE WL-RL-PROCEEDS(WS-I) TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(63:17)
           MOVE WL-RL-BASIS(WS-I) TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(81:17)
           COMPUTE WS-WORK-AMT = WL-RL-GAIN-ST(WS-I)
                               + WL-RL-GAIN-LT(WS-I)
           MOVE WS-WORK-AMT TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(99:17)
           IF WL-RL-STATUS(WS-I) = 'R'
               MOVE 'REVERSED' TO WS-L-TEXT(118:8)
           ELSE
               MOVE WL-RL-METHOD(WS-I) TO WS-L-TEXT(118:4)
           END-IF
           IF WL-RL-WASH(WS-I) NOT = 0
               MOVE 'W' TO WS-L-TEXT(124:1)
           END-IF
           PERFORM 8030-LINE.
      *----------------------------------------------------------------*
      * ASSET ALLOCATION AND PENDING SETTLEMENTS (END OF VALUE PAGE)   *
      *----------------------------------------------------------------*
       8230-ALLOCATION-BLOCK.
           PERFORM 8040-BLANK
           MOVE 'ASSET ALLOCATION AT PERIOD END' TO WS-L-TEXT(6:40)
           PERFORM 8030-LINE
           MOVE 'ASSET CLASS                         MARKET VALUE'
             TO WS-L-TEXT(6:60)
           MOVE 'PERCENT' TO WS-L-TEXT(60:7)
           PERFORM 8030-LINE
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-AL-N
               PERFORM 5510-CLASS-NAME
               MOVE WS-CLASS-NAME TO WS-L-TEXT(6:30)
               MOVE WS-AL-MV(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(38:19)
               PERFORM 8240-ALLOC-PCT
               MOVE WS-AL-PCT TO WS-E-PCT
               MOVE WS-E-PCT TO WS-L-TEXT(60:7)
               PERFORM 8030-LINE
           END-PERFORM
           MOVE 'CASH AND SWEEP' TO WS-L-TEXT(6:30)
           MOVE WS-AL-CASH TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(38:19)
           IF WS-VC-END NOT = 0
               COMPUTE WS-AL-PCT ROUNDED = WS-AL-CASH * 100 / WS-VC-END
           ELSE
               MOVE 0 TO WS-AL-PCT
           END-IF
           MOVE WS-AL-PCT TO WS-E-PCT
           MOVE WS-E-PCT TO WS-L-TEXT(60:7)
           PERFORM 8030-LINE
           IF WS-VC-MARGIN-END NOT = 0
               MOVE 'MARGIN DEBIT' TO WS-L-TEXT(6:30)
               COMPUTE WS-WORK-AMT = 0 - WS-VC-MARGIN-END
               MOVE WS-WORK-AMT TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(38:19)
               PERFORM 8030-LINE
           END-IF
           MOVE 'TOTAL ACCOUNT VALUE' TO WS-L-TEXT(6:30)
           MOVE WS-VC-END TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(38:19)
           PERFORM 8030-LINE.
       8240-ALLOC-PCT.
           IF WS-VC-END NOT = 0
               COMPUTE WS-AL-PCT ROUNDED =
                   WS-AL-MV(WS-K) * 100 / WS-VC-END
           ELSE
               MOVE 0 TO WS-AL-PCT
           END-IF.
       8250-PENDING-BLOCK.
           IF WS-PD-N = 0 AND WS-VC-PEND-END = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8040-BLANK
           MOVE 'PENDING SETTLEMENTS' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           STRING 'TRADE DATE  SETTLE      SIDE  SECURITY'
                  '            QUANTITY            AMOUNT  REFERENCE'
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 8030-LINE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TRD-N
               IF WT-ACCT(WS-I) = WS-S-ACCT
                  AND WT-TRADE-DATE(WS-I) <= WS-PER-END
                  AND WT-SETTLE-DATE(WS-I) > WS-PER-END
                  AND WT-QTY(WS-I) NOT = 0
                  AND WT-STATUS(WS-I) NOT = 'CX'
                   PERFORM 8260-PENDING-LINE
               END-IF
           END-PERFORM
           IF WS-VC-PEND-END NOT = 0
               MOVE 'PENDING TRADE CASH IN ACCOUNT VALUE'
                 TO WS-L-TEXT(6:40)
               MOVE WS-VC-PEND-END TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(50:19)
               PERFORM 8030-LINE
           END-IF.
       8260-PENDING-LINE.
           MOVE SPACES TO WS-L-TEXT
           MOVE WT-TRADE-DATE(WS-I) TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-E-DATE TO WS-L-TEXT(1:10)
           MOVE WT-SETTLE-DATE(WS-I) TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-E-DATE TO WS-L-TEXT(12:10)
           MOVE WT-SIDE(WS-I) TO WS-L-TEXT(25:2)
           MOVE WT-SEC(WS-I) TO WS-L-TEXT(31:12)
           MOVE WT-QTY(WS-I) TO WS-E-QTY
           MOVE WS-E-QTY TO WS-L-TEXT(44:16)
           MOVE WT-NET(WS-I) TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(62:19)
           MOVE WT-TRADE-ID(WS-I) TO WS-L-TEXT(83:20)
           PERFORM 8030-LINE.
      *----------------------------------------------------------------*
      * TAX LOT DETAIL FOR EACH HOLDING                                *
      *----------------------------------------------------------------*
       8330-LOT-DETAIL.
           PERFORM 8040-BLANK
           MOVE 'TAX LOT DETAIL' TO WS-L-TEXT(1:20)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           STRING 'SECURITY     ACQUIRED    TERM C'
                  '       QUANTITY      COST BASIS'
                  '   UNIT COST    MARKET VALUE      UNREAL G/L'
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE 0 TO WS-LD-N WS-LD-QTY WS-LD-BASIS WS-LD-MV
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-HLD-N
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-LOT-N
                   IF WL-ACCT(WS-K) = WS-S-ACCT
                      AND WL-SEC(WS-K) = WH-SEC(WS-J)
                      AND WL-STATUS(WS-K) = 'OPEN'
                       PERFORM 8340-LOT-LINE
                   END-IF
               END-PERFORM
           END-PERFORM
           IF WS-LD-N = 0
               MOVE 'NO OPEN TAX LOTS' TO WS-L-TEXT(1:20)
               PERFORM 8030-LINE
           ELSE
               MOVE 'TOTAL OPEN LOTS' TO WS-L-TEXT(1:20)
               MOVE WS-LD-BASIS TO WS-E-AMT5
               MOVE WS-E-AMT5 TO WS-L-TEXT(46:17)
               MOVE WS-LD-MV TO WS-E-AMT5
               MOVE WS-E-AMT5 TO WS-L-TEXT(76:17)
               COMPUTE WS-WORK-AMT = WS-LD-MV - WS-LD-BASIS
               MOVE WS-WORK-AMT TO WS-E-AMT5
               MOVE WS-E-AMT5 TO WS-L-TEXT(94:17)
               PERFORM 8030-LINE
           END-IF.
       8340-LOT-LINE.
           ADD 1 TO WS-LD-N
           MOVE SPACES TO WS-L-TEXT
           MOVE WL-SEC(WS-K) TO WS-L-TEXT(1:12)
           MOVE WL-ACQ-DATE(WS-K) TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-E-DATE TO WS-L-TEXT(13:10)
           PERFORM 8350-LOT-TERM
           MOVE WS-LD-TERM TO WS-L-TEXT(25:1)
           MOVE WL-COVERED(WS-K) TO WS-L-TEXT(29:1)
           MOVE WL-QTY-OPEN(WS-K) TO WS-E-QTY
           MOVE WS-E-QTY TO WS-L-TEXT(30:16)
           COMPUTE WS-WORK-AMT = WL-BASIS(WS-K) + WL-WASH(WS-K)
           MOVE WS-WORK-AMT TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(46:17)
           MOVE WL-BASIS-PS(WS-K) TO WS-E-PRICE
           MOVE WS-E-PRICE TO WS-L-TEXT(64:12)
           IF WH-QTY(WS-J) NOT = 0
               COMPUTE WS-WORK-AMT ROUNDED = WH-MV(WS-J)
                   * WL-QTY-OPEN(WS-K) / WH-QTY(WS-J)
           ELSE
               MOVE 0 TO WS-WORK-AMT
           END-IF
           MOVE WS-WORK-AMT TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(76:17)
           COMPUTE WS-WORK-AMT = WS-WORK-AMT - WL-BASIS(WS-K)
                               - WL-WASH(WS-K)
           MOVE WS-WORK-AMT TO WS-E-AMT5
           MOVE WS-E-AMT5 TO WS-L-TEXT(94:17)
           ADD WL-QTY-OPEN(WS-K) TO WS-LD-QTY
           COMPUTE WS-LD-BASIS = WS-LD-BASIS + WL-BASIS(WS-K)
                               + WL-WASH(WS-K)
           IF WH-QTY(WS-J) NOT = 0
               COMPUTE WS-LD-MV ROUNDED = WS-LD-MV + WH-MV(WS-J)
                   * WL-QTY-OPEN(WS-K) / WH-QTY(WS-J)
           END-IF
           PERFORM 8030-LINE.
      * LONG TERM WHEN THE HOLDING PERIOD START IS MORE THAN ONE YEAR
      * BEFORE THE PERIOD END
       8350-LOT-TERM.
           MOVE 'S' TO WS-LD-TERM
           IF WL-HOLD-START(WS-K) > 0
               COMPUTE WS-LD-DAYS =
                   FUNCTION INTEGER-OF-DATE (WS-PER-END)
                 - FUNCTION INTEGER-OF-DATE (WL-HOLD-START(WS-K))
               IF WS-LD-DAYS > 365
                   MOVE 'L' TO WS-LD-TERM
               END-IF
           END-IF.
      *----------------------------------------------------------------*
      * INCOME YEAR TO DATE AND QUARTER TO DATE: VALUATION INCOME PLUS *
      * PAID ENTITLEMENTS NET OF WITHHOLDING BY PAY DATE.              *
      *----------------------------------------------------------------*
       6100-INCOME-TO-DATE.
           MOVE 0 TO WS-INC-YTD WS-INC-YTD-DIV WS-INC-YTD-INT
                     WS-INC-YTD-WHT WS-INC-QTD
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-AVAL-N
               IF WV-ACCT(WS-I) = WS-S-ACCT
                  AND WV-DATE(WS-I) >= WS-YTD-START
                  AND WV-DATE(WS-I) <= WS-PER-END
                   ADD WV-INCOME(WS-I) TO WS-INC-YTD
                   IF WV-DATE(WS-I) >= WS-QTR-START
                       ADD WV-INCOME(WS-I) TO WS-INC-QTD
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-ENTL-N
               IF WE-ACCT(WS-I) = WS-S-ACCT
                  AND WE-PAY-DATE(WS-I) >= WS-YTD-START
                  AND WE-PAY-DATE(WS-I) <= WS-PER-END
                  AND WE-STATUS(WS-I) = 'PAID'
                   ADD WE-WHT(WS-I) TO WS-INC-YTD-WHT
                   EVALUATE WE-TYPE(WS-I)
                       WHEN 'CDIV'
                       WHEN 'SDIV'
                       WHEN 'DIV '
                           ADD WE-GROSS(WS-I) TO WS-INC-YTD-DIV
                       WHEN OTHER
                           ADD WE-GROSS(WS-I) TO WS-INC-YTD-INT
                   END-EVALUATE
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * HOUSEHOLD ROLL-UP ON THE CONTROL REPORT: ONE LINE PER          *
      * HOUSEHOLD WITH THE STATEMENTS PRODUCED AND ITS VALUES.         *
      *----------------------------------------------------------------*
       8960-HOUSEHOLD-ADD.
           MOVE 0 TO WS-HH-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-HH-N
               IF WS-HH-ID(WS-K) = WA-HH(WS-AI)
                   MOVE WS-K TO WS-HH-FOUND
               END-IF
           END-PERFORM
           IF WS-HH-FOUND = 0 AND WS-HH-N < 300
               ADD 1 TO WS-HH-N
               MOVE WS-HH-N TO WS-HH-FOUND
               INITIALIZE WS-HH-E(WS-HH-FOUND)
               MOVE WA-HH(WS-AI) TO WS-HH-ID(WS-HH-FOUND)
           END-IF
           IF WS-HH-FOUND > 0
               MOVE WS-HH-FOUND TO WS-K
               ADD 1 TO WS-HH-ACCTS(WS-K)
               IF WS-S-SUPPRESS NOT = 'Y'
                  AND NOT (WS-S-DUP = 'Y' AND WS-REPRINT NOT = 'Y')
                   ADD 1 TO WS-HH-STMTS(WS-K)
                   ADD WS-VC-BEG TO WS-HH-BEG(WS-K)
                   ADD WS-VC-END TO WS-HH-END(WS-K)
                   ADD WS-VC-INC TO WS-HH-INC(WS-K)
                   ADD WS-VC-CHG TO WS-HH-CHG(WS-K)
               END-IF
           END-IF.
       0730-HOUSEHOLD-REPORT.
           MOVE SPACES TO WS-C-TEXT
           MOVE ALL '-' TO WS-C-TEXT
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           STRING 'HOUSEHOLD SUMMARY (STATEMENTS PRODUCED)'
                  DELIMITED BY SIZE INTO WS-C-TEXT
           WRITE CTRL-REC FROM WS-C
           MOVE SPACES TO WS-C-TEXT
           STRING 'HOUSEHOLD      ACCTS STMTS  BEGINNING VALUE'
                  '      ENDING VALUE          INCOME'
                  DELIMITED BY SIZE INTO WS-C-TEXT
           WRITE CTRL-REC FROM WS-C
           MOVE 0 TO WS-HH-TOTAL
      *    ORDER HOUSEHOLDS BY ID BEFORE PRINTING
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K >= WS-HH-N
              PERFORM VARYING WS-IX FROM WS-K BY 1 UNTIL WS-IX > WS-HH-N
                   IF WS-HH-ID(WS-IX) < WS-HH-ID(WS-K)
                       MOVE WS-HH-E(WS-K) TO WS-HH-SAVE
                       MOVE WS-HH-E(WS-IX) TO WS-HH-E(WS-K)
                       MOVE WS-HH-SAVE TO WS-HH-E(WS-IX)
                   END-IF
               END-PERFORM
           END-PERFORM
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-HH-N
               IF WS-HH-STMTS(WS-K) > 0
                   MOVE SPACES TO WS-C-TEXT
                   MOVE WS-HH-ID(WS-K) TO WS-C-TEXT(1:10)
                   MOVE WS-HH-ACCTS(WS-K) TO WS-E-CNT
                   MOVE WS-E-CNT TO WS-C-TEXT(15:9)
                   MOVE WS-HH-STMTS(WS-K) TO WS-E-CNT
                   MOVE WS-E-CNT TO WS-C-TEXT(25:4)
                   MOVE WS-HH-BEG(WS-K) TO WS-E-AMT
                   MOVE WS-E-AMT TO WS-C-TEXT(25:19)
                   MOVE WS-HH-END(WS-K) TO WS-E-AMT
                   MOVE WS-E-AMT TO WS-C-TEXT(45:19)
                   MOVE WS-HH-INC(WS-K) TO WS-E-AMT
                   MOVE WS-E-AMT TO WS-C-TEXT(65:19)
                   WRITE CTRL-REC FROM WS-C
                   ADD WS-HH-END(WS-K) TO WS-HH-TOTAL
               END-IF
           END-PERFORM
           MOVE SPACES TO WS-C-TEXT
           MOVE 'HOUSEHOLD ENDING VALUE TOTAL' TO WS-C-TEXT(1:30)
           MOVE WS-HH-TOTAL TO WS-E-AMT
           MOVE WS-E-AMT TO WS-C-TEXT(45:19)
           WRITE CTRL-REC FROM WS-C
           COMPUTE WS-WORK-AMT = WS-HH-TOTAL - WS-T-END
           IF WS-WORK-AMT NOT = 0
               MOVE 'RPT-BR-002' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE 'HOUSEHOLD TOTALS' TO ER-RECORD-KEY
               MOVE WS-WORK-AMT TO WS-E-AMT
               MOVE WS-E-AMT TO ER-FIELD-VALUE
               MOVE 'HOUSEHOLD TOTAL DIFFERS FROM STATEMENT TOTAL'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
      *----------------------------------------------------------------*
      * ACCOUNT NOTICES ON THE COVER: RESTRICTIONS IN FORCE AT THE     *
      * PERIOD END, ACCOUNT STATUS, TAX CERTIFICATION, KYC REVIEW DUE. *
      *----------------------------------------------------------------*
       8120-ACCOUNT-NOTICES.
           MOVE 0 TO WS-NT-N WS-NT-RST
           PERFORM 8040-BLANK
           MOVE 'ACCOUNT NOTICES' TO WS-L-TEXT(6:20)
           PERFORM 8030-LINE
           IF WA-STATUS(WS-AI) = 'RESTRICT'
               ADD 1 TO WS-NT-N
               STRING 'ACCOUNT STATUS IS ' WA-STATUS(WS-AI)
                      ' - SOME TRANSACTIONS MAY BE LIMITED.'
                   DELIMITED BY SIZE INTO WS-L-TEXT(8:70)
               PERFORM 8030-LINE
           END-IF
           IF WA-STATUS(WS-AI) = 'CLOSING'
               ADD 1 TO WS-NT-N
               MOVE 'ACCOUNT CLOSURE IS IN PROGRESS.' TO WS-L-TEXT(8:50)
               PERFORM 8030-LINE
           END-IF
           IF WA-STATUS(WS-AI) = 'CLOSED'
               ADD 1 TO WS-NT-N
               MOVE 'ACCOUNT IS CLOSED.' TO WS-L-TEXT(8:50)
               PERFORM 8030-LINE
           END-IF
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 5
               IF WA-RST-CODE(WS-AI, WS-J) NOT = SPACES
                  AND (WA-RST-EXPIRY(WS-AI, WS-J) = 0
                       OR WA-RST-EXPIRY(WS-AI, WS-J) >= WS-PER-END)
                   ADD 1 TO WS-NT-N
                   ADD 1 TO WS-NT-RST
                   PERFORM 8130-RESTRICTION-TEXT
               END-IF
           END-PERFORM
           IF WA-NRA(WS-AI) = 'Y'
               ADD 1 TO WS-NT-N
               MOVE 'NON-RESIDENT ALIEN: TAX MAY BE WITHHELD ON INCOME.'
                 TO WS-L-TEXT(8:60)
               PERFORM 8030-LINE
           END-IF
           IF WA-TIN-STATUS(WS-AI) NOT = 'V'
              AND WA-TIN-STATUS(WS-AI) NOT = SPACES
               ADD 1 TO WS-NT-N
               STRING 'TAXPAYER IDENTIFICATION STATUS '
                      WA-TIN-STATUS(WS-AI)
                      ' - BACKUP WITHHOLDING MAY APPLY.'
                   DELIMITED BY SIZE INTO WS-L-TEXT(8:80)
               PERFORM 8030-LINE
           END-IF
           IF WS-CI > 0
               IF WC-W9(WS-CI) NOT = 'CERT'
                  AND WC-W9(WS-CI) NOT = SPACES
                  AND WA-NRA(WS-AI) NOT = 'Y'
                   ADD 1 TO WS-NT-N
                   MOVE 'PLEASE RETURN A SIGNED FORM W-9.'
                     TO WS-L-TEXT(8:50)
                   PERFORM 8030-LINE
               END-IF
           END-IF
           IF WA-KYC-NEXT(WS-AI) > 0
              AND WA-KYC-NEXT(WS-AI) <= WS-PER-END
               ADD 1 TO WS-NT-N
               MOVE WA-KYC-NEXT(WS-AI) TO WS-D8
               PERFORM 8080-FMT-DATE
               STRING 'PERIODIC ACCOUNT REVIEW WAS DUE ' WS-E-DATE
                      '. PLEASE CONTACT YOUR ADVISOR.'
                   DELIMITED BY SIZE INTO WS-L-TEXT(8:80)
               PERFORM 8030-LINE
           END-IF
           IF WS-NT-N = 0
               MOVE 'NONE' TO WS-L-TEXT(8:10)
               PERFORM 8030-LINE
           END-IF.
       8130-RESTRICTION-TEXT.
           MOVE SPACES TO WS-L-TEXT
           EVALUATE WA-RST-CODE(WS-AI, WS-J)
               WHEN 'RST-OFAC'
                   MOVE 'RESTRICTION: SANCTIONS REVIEW (OFAC).'
                     TO WS-L-TEXT(8:60)
               WHEN 'RST-LEGL'
                   MOVE 'RESTRICTION: LEGAL HOLD.' TO WS-L-TEXT(8:60)
               WHEN 'RST-FRZE'
                   MOVE 'RESTRICTION: ACCOUNT FROZEN.'
                     TO WS-L-TEXT(8:60)
               WHEN 'RST-DECD'
                   MOVE 'RESTRICTION: DECEASED HOLDER.'
                     TO WS-L-TEXT(8:60)
               WHEN 'RST-ESCH'
                   MOVE 'RESTRICTION: ESCHEATMENT REVIEW.'
                     TO WS-L-TEXT(8:60)
               WHEN 'RST-CIP'
                   MOVE 'RESTRICTION: IDENTITY VERIFICATION PENDING.'
                     TO WS-L-TEXT(8:60)
               WHEN 'RST-KYC'
                   MOVE 'RESTRICTION: ACCOUNT REVIEW PENDING.'
                     TO WS-L-TEXT(8:60)
               WHEN 'RST-90D'
                   MOVE 'RESTRICTION: 90-DAY CASH ACCOUNT FREEZE.'
                     TO WS-L-TEXT(8:60)
               WHEN 'RST-PDT'
                   MOVE 'RESTRICTION: PATTERN DAY TRADER.'
                     TO WS-L-TEXT(8:60)
               WHEN OTHER
                   STRING 'RESTRICTION: ' WA-RST-CODE(WS-AI, WS-J)
                       DELIMITED BY SIZE INTO WS-L-TEXT(8:60)
           END-EVALUATE
           IF WA-RST-EXPIRY(WS-AI, WS-J) > 0
              AND WA-RST-EXPIRY(WS-AI, WS-J) < 99991231
               MOVE WA-RST-EXPIRY(WS-AI, WS-J) TO WS-D8
               PERFORM 8080-FMT-DATE
               STRING ' EXPIRES ' WS-E-DATE
                   DELIMITED BY SIZE INTO WS-L-TEXT(62:20)
           END-IF
           PERFORM 8030-LINE.
      *----------------------------------------------------------------*
      * CONFIRMATION DETAILS: ONE LINE PER TRADE EXECUTED IN THE       *
      * PERIOD WITH CAPACITY, SOLICITED INDICATOR, ACCRUED INTEREST,   *
      * COMMISSION AND FEES, FEE DISCOUNTS AND SETTLEMENT. CANCELLED   *
      * TRADES ARE SHOWN AND NOT COUNTED. ACTING AS PRINCIPAL (P) OR   *
      * RISKLESS PRINCIPAL (R) IS DISCLOSED PER RULE 10B-10.           *
      *----------------------------------------------------------------*
       8450-CONFIRM-DETAILS.
           PERFORM 8040-BLANK
           MOVE 'TRADE CONFIRMATION DETAILS' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           STRING 'TRADE DATE  SECURITY      CAP  SOL  SETTLEMENT  '
                  '  ACCRUED INT    COMMISSION'
                  '          FEES      DISCOUNT'
                  DELIMITED BY SIZE INTO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE 0 TO WS-CF-N WS-CF-PRINC WS-CF-AGENT WS-CF-UNSOL
                     WS-CF-LATE WS-CF-AI WS-CF-DISC
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-TRD-N
               IF WT-ACCT(WS-I) = WS-S-ACCT
                  AND WT-TRADE-DATE(WS-I) >= WS-PER-START
                  AND WT-TRADE-DATE(WS-I) <= WS-PER-END
                   PERFORM 8460-CONFIRM-LINE
               END-IF
           END-PERFORM
           IF WS-CF-N = 0
               MOVE 'NO TRADES IN THIS PERIOD' TO WS-L-TEXT(6:30)
               PERFORM 8030-LINE
           ELSE
               PERFORM 8470-CONFIRM-SUMMARY
           END-IF.
       8460-CONFIRM-LINE.
           ADD 1 TO WS-CF-N
           MOVE SPACES TO WS-L-TEXT
           MOVE WT-TRADE-DATE(WS-I) TO WS-D8
           PERFORM 8080-FMT-DATE
           MOVE WS-E-DATE TO WS-L-TEXT(1:10)
           MOVE WT-SYMBOL(WS-I) TO WS-L-TEXT(13:12)
           EVALUATE WT-CAPACITY(WS-I)
               WHEN 'P'
                   MOVE 'PRI' TO WS-L-TEXT(27:3)
               WHEN 'R'
                   MOVE 'RKP' TO WS-L-TEXT(27:3)
               WHEN 'A'
                   MOVE 'AGT' TO WS-L-TEXT(27:3)
               WHEN OTHER
                   MOVE WT-CAPACITY(WS-I) TO WS-L-TEXT(27:3)
           END-EVALUATE
           IF WT-SOLICITED(WS-I) = 'Y'
               MOVE 'SOL' TO WS-L-TEXT(32:3)
           ELSE
               MOVE 'UNS' TO WS-L-TEXT(32:3)
           END-IF
           IF WT-STATUS(WS-I) = 'CX'
               MOVE 'CANCELLED' TO WS-L-TEXT(37:10)
           ELSE
               IF WT-ACT-SETTLE(WS-I) > 0
                   MOVE WT-ACT-SETTLE(WS-I) TO WS-D8
               ELSE
                   MOVE WT-SETTLE-DATE(WS-I) TO WS-D8
               END-IF
               PERFORM 8080-FMT-DATE
               MOVE WS-E-DATE TO WS-L-TEXT(37:10)
           END-IF
           MOVE WT-ACCR-INT(WS-I) TO WS-E-AMT6
           MOVE WS-E-AMT6 TO WS-L-TEXT(49:14)
           MOVE WT-COMM(WS-I) TO WS-E-AMT6
           MOVE WS-E-AMT6 TO WS-L-TEXT(64:14)
           COMPUTE WS-WORK-AMT = WT-SEC-FEE(WS-I) + WT-TAF-FEE(WS-I)
           MOVE WS-WORK-AMT TO WS-E-AMT6
           MOVE WS-E-AMT6 TO WS-L-TEXT(79:14)
           MOVE WT-DISCOUNT(WS-I) TO WS-E-AMT6
           MOVE WS-E-AMT6 TO WS-L-TEXT(94:14)
           PERFORM 8030-LINE
           IF WT-STATUS(WS-I) NOT = 'CX'
               IF WT-CAPACITY(WS-I) = 'P' OR WT-CAPACITY(WS-I) = 'R'
                   ADD 1 TO WS-CF-PRINC
               ELSE
                   ADD 1 TO WS-CF-AGENT
               END-IF
               IF WT-SOLICITED(WS-I) NOT = 'Y'
                   ADD 1 TO WS-CF-UNSOL
               END-IF
               ADD WT-ACCR-INT(WS-I) TO WS-CF-AI
               ADD WT-DISCOUNT(WS-I) TO WS-CF-DISC
               IF WT-ACT-SETTLE(WS-I) > 0
                  AND WT-SETTLE-DATE(WS-I) > 0
                  AND WT-ACT-SETTLE(WS-I) > WT-SETTLE-DATE(WS-I)
                   ADD 1 TO WS-CF-LATE
               END-IF
           END-IF.
       8470-CONFIRM-SUMMARY.
           MOVE ALL '-' TO WS-L-TEXT
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           MOVE 'TRADES EXECUTED AS AGENT' TO WS-L-TEXT(6:30)
           MOVE WS-CF-AGENT TO WS-E-CNT
           MOVE WS-E-CNT TO WS-L-TEXT(50:9)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           MOVE 'TRADES EXECUTED AS PRINCIPAL' TO WS-L-TEXT(6:30)
           MOVE WS-CF-PRINC TO WS-E-CNT
           MOVE WS-E-CNT TO WS-L-TEXT(50:9)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           MOVE 'UNSOLICITED TRADES' TO WS-L-TEXT(6:30)
           MOVE WS-CF-UNSOL TO WS-E-CNT
           MOVE WS-E-CNT TO WS-L-TEXT(50:9)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           MOVE 'ACCRUED INTEREST ON TRADES' TO WS-L-TEXT(6:30)
           MOVE WS-CF-AI TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(49:19)
           PERFORM 8030-LINE
           IF WS-CF-DISC NOT = 0
               MOVE SPACES TO WS-L-TEXT
               MOVE 'FEE DISCOUNTS APPLIED' TO WS-L-TEXT(6:30)
               MOVE WS-CF-DISC TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(49:19)
               PERFORM 8030-LINE
           END-IF
           IF WS-CF-LATE > 0
               MOVE SPACES TO WS-L-TEXT
               MOVE 'TRADES SETTLED AFTER CONTRACT DATE'
                 TO WS-L-TEXT(6:40)
               MOVE WS-CF-LATE TO WS-E-CNT
               MOVE WS-E-CNT TO WS-L-TEXT(50:9)
               PERFORM 8030-LINE
           END-IF
           MOVE 'PRI = PRINCIPAL, RKP = RISKLESS PRINCIPAL, AGT = AGENT'
             TO WS-L-TEXT(6:60)
           PERFORM 8030-LINE
           MOVE 'SOL = SOLICITED, UNS = UNSOLICITED'
             TO WS-L-TEXT(6:40)
           PERFORM 8030-LINE.
      *----------------------------------------------------------------*
      * INCOME YEAR TO DATE BLOCK ON THE INCOME PAGE                   *
      *----------------------------------------------------------------*
       8510-INCOME-TO-DATE-BLOCK.
           PERFORM 8040-BLANK
           MOVE 'INCOME YEAR TO DATE' TO WS-L-TEXT(6:30)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           MOVE 'INCOME CREDITED YEAR TO DATE' TO WS-L-TEXT(6:35)
           MOVE WS-INC-YTD TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           MOVE 'INCOME CREDITED QUARTER TO DATE' TO WS-L-TEXT(6:35)
           MOVE WS-INC-QTD TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           MOVE 'PAID DIVIDENDS YEAR TO DATE (GROSS)'
             TO WS-L-TEXT(6:40)
           MOVE WS-INC-YTD-DIV TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           MOVE SPACES TO WS-L-TEXT
           MOVE 'PAID INTEREST YEAR TO DATE (GROSS)' TO WS-L-TEXT(6:40)
           MOVE WS-INC-YTD-INT TO WS-E-AMT
           MOVE WS-E-AMT TO WS-L-TEXT(50:19)
           PERFORM 8030-LINE
           IF WS-INC-YTD-WHT NOT = 0
               MOVE SPACES TO WS-L-TEXT
               MOVE 'TAX WITHHELD YEAR TO DATE' TO WS-L-TEXT(6:40)
               MOVE WS-INC-YTD-WHT TO WS-E-AMT
               MOVE WS-E-AMT TO WS-L-TEXT(50:19)
               PERFORM 8030-LINE
           END-IF.
       COPY WCPSTD.
