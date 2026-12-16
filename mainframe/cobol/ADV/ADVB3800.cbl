      *================================================================*
      * ADVB3800 - MONTH-END ADVISOR PAYOUT ENGINE                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVPAYE STEP AE010, ON REQUEST (DEFAULT: ACTS ON BD+3 OF  *
      * THE MONTH, PARM FORCE RUNS IT ON ANY DAY).                     *
      *                                                                *
      * FOR THE COMPENSATION MONTH (PRIOR MONTH, OR PERIOD=YYYYMM):    *
      *   PRODUCTION   LEGS OF ADVPROD GROUPED BY ADVISOR AND SORTED   *
      *                BY BUSINESS DATE / TRADE / LEG                  *
      *   T12          ADVISOR MASTER T12 AT MONTH START; NEW HIRES    *
      *                ANNUALISED (ADV-BR-013), < 3 MONTHS GUARANTEE   *
      *   GRID         START RATE BY T12 (ADV-BR-020/021)              *
      *   SMALL TICKET COMMISSION < LIMIT -> FLAT RATE (ADV-BR-017)    *
      *   HAIRCUT      DISCOUNT > 30% OF SCHEDULE -> -5 PP (016)       *
      *   SERVICE      >= 10 YEARS -> +1 PP, CAPPED AT 46% (031)       *
      *   LEG PAYOUT   ROUND-HALF-UP(CREDIT X RATE, 2) (ADV-BR-023)    *
      *   TIER CROSS   INCREMENTAL UPLIFT ON PRODUCTION ABOVE EACH     *
      *                CROSSED FLOOR, IN LEG ORDER (ADV-BR-022)        *
      *   CLAWBACKS    SAME PERIOD AT THE MONTH RATE; CROSS PERIOD AT  *
      *                THE RATE ORIGINALLY PAID (ADV-BR-040)           *
      *   GUARANTEE    NEW HIRE MINIMUM RATE TOP-UP (ADV-BR-053)       *
      *   BONUS        GROWTH BONUS ON NET NEW ASSETS IN DECEMBER OR   *
      *                WHEN PARM BONUS IS GIVEN (ADV-BR-030)           *
      *   DEFERRAL     10% OF PAYOUT ABOVE 20,000 (ADV-BR-050)         *
      *   NOTES        FORGIVABLE NOTE, EQUAL MONTHLY PARTS (051)      *
      *   SUNSET       RETIRING ADVISOR SHARE 50/30/15% BY YEAR (052)  *
      *   RECEIVABLE   NEGATIVE NET -> ZERO, SHORTFALL RECEIVABLE,     *
      *                RECOVERED OVER AT MOST 3 MONTHS (ADV-BR-041)    *
      *   PAY DATE     THE 15TH OR NEXT NYSE BUSINESS DAY (060)        *
      *   STATEMENT    PER ADVISOR WITH FOOTING CHECK (ADV-BR-061)     *
      *   RECONCILE    ENGINE VS STORED PAYOUT (JADVPAYC) AND ACCRUAL  *
      *                                                                *
      * THE ENGINE IS A CONTROL AND RECONCILIATION RUN: IT NEVER       *
      * REWRITES ADVPROD, PAYOUT, NOTE OR SUNSET. GL PROPOSALS GO TO   *
      * A SEPARATE GDG, NOT TO THE GLX INPUT STREAM.                   *
      * PARM: [FORCE][/PERIOD=YYYYMM][/ADV=ADVnnnnn][/BONUS][/RECON]   *
      * RC 0 OK; RC 4 EXCEPTIONS; RC 8 CONTROL / HELD; RC 12 PARM.     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB3800.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PROD-FILE    ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT GRID-FILE    ASSIGN TO ADVGRID
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS GRF-KEY FILE STATUS IS WS-FS-GR.
           SELECT PAYO-FILE    ASSIGN TO PAYOUT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS POF-KEY FILE STATUS IS WS-FS-PO.
           SELECT NOTE-FILE    ASSIGN TO ADVNOTE
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS NTF-KEY FILE STATUS IS WS-FS-NT.
           SELECT SUNS-FILE    ASSIGN TO ADVSUNS
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SSF-KEY FILE STATUS IS WS-FS-SS.
           SELECT SPLT-FILE    ASSIGN TO ADVSPLT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS SAF-KEY FILE STATUS IS WS-FS-SA.
           SELECT TRDM-FILE    ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT STMT-FILE    ASSIGN TO PAYSTMT
               ORGANIZATION IS SEQUENTIAL.
           SELECT CTRL-FILE    ASSIGN TO PAYCTL
               ORGANIZATION IS SEQUENTIAL.
           SELECT PAYR-FILE    ASSIGN TO PAYROLL
               ORGANIZATION IS SEQUENTIAL.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  ADVM-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  GRID-FILE.
       01  GRF-REC.
           05  GRF-KEY                  PIC X(10).
           05  FILLER                   PIC X(150).
       FD  PAYO-FILE.
       01  POF-REC.
           05  POF-KEY                  PIC X(14).
           05  FILLER                   PIC X(186).
       FD  NOTE-FILE.
       01  NTF-REC.
           05  NTF-KEY                  PIC X(10).
           05  FILLER                   PIC X(150).
       FD  SUNS-FILE.
       01  SSF-REC.
           05  SSF-KEY                  PIC X(10).
           05  FILLER                   PIC X(290).
       FD  SPLT-FILE.
       01  SAF-REC.
           05  SAF-KEY                  PIC X(16).
           05  FILLER                   PIC X(184).
       FD  TRDM-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  STMT-FILE RECORDING MODE F.
       01  STMT-REC                     PIC X(133).
       FD  CTRL-FILE RECORDING MODE F.
       01  CTRL-REC                     PIC X(133).
       FD  PAYR-FILE RECORDING MODE F.
       01  PAYR-REC                     PIC X(200).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FILE-STATUS.
           05  WS-FS-PR                 PIC X(2).
           05  WS-FS-AM                 PIC X(2).
           05  WS-FS-GR                 PIC X(2).
           05  WS-FS-PO                 PIC X(2).
           05  WS-FS-NT                 PIC X(2).
           05  WS-FS-SS                 PIC X(2).
           05  WS-FS-SA                 PIC X(2).
           05  WS-FS-TM                 PIC X(2).
       01  WS-EOF-FLAGS.
           05  WS-LD-EOF                PIC X(1) VALUE 'N'.
       01  WS-PARM-AREA.
           05  WS-PARM-TEXT             PIC X(100).
           05  WS-PARM-OK               PIC X(1) VALUE 'Y'.
           05  WS-P                     PIC S9(4) COMP.
           05  WS-TOK                   PIC X(20).
           05  WS-TOK-LEN               PIC S9(4) COMP.
           05  WS-FORCE                 PIC X(1) VALUE 'N'.
           05  WS-BONUS-REQ             PIC X(1) VALUE 'N'.
           05  WS-RECON-ONLY            PIC X(1) VALUE 'N'.
           05  WS-SEL-ADV               PIC X(8) VALUE SPACES.
           05  WS-SEL-PERIOD            PIC 9(6) VALUE 0.
       01  WS-PERIOD-AREA.
           05  WS-PERIOD                PIC 9(6).
           05  WS-PERIOD-X REDEFINES WS-PERIOD.
               10  WS-PER-YYYY          PIC 9(4).
               10  WS-PER-MM            PIC 9(2).
           05  WS-BD-OF-MONTH           PIC S9(5) COMP-3.
           05  WS-INT                   PIC S9(9) COMP.
           05  WS-DATE                  PIC 9(8).
           05  WS-PAY-DATE              PIC 9(8).
           05  WS-PERIOD-END            PIC 9(8).
           05  WS-RUN-FLAG              PIC X(1) VALUE 'Y'.
           05  WS-MONTHS                PIC S9(5) COMP.
           05  WS-YEAR                  PIC S9(3) COMP.
       01  WS-INDEXES.
           05  WS-I                     PIC S9(5) COMP.
           05  WS-J                     PIC S9(5) COMP.
           05  WS-K                     PIC S9(5) COMP.
           05  WS-A                     PIC S9(5) COMP.
           05  WS-L                     PIC S9(5) COMP.
           05  WS-G                     PIC S9(5) COMP.
           05  WS-S                     PIC S9(5) COMP.
           05  WS-FOUND                 PIC S9(5) COMP.
           05  WS-LO                    PIC S9(5) COMP.
           05  WS-HI                    PIC S9(5) COMP.
           05  WS-MID                   PIC S9(5) COMP.
       01  WS-CALC.
           05  WS-RATE                  PIC S9(1)V9(6) COMP-3.
           05  WS-RATE-BASE             PIC S9(1)V9(6) COMP-3.
           05  WS-RAW                   PIC S9(13)V9(6) COMP-3.
           05  WS-AMT                   PIC S9(13)V99 COMP-3.
           05  WS-AMT2                  PIC S9(13)V99 COMP-3.
           05  WS-CUM                   PIC S9(13)V99 COMP-3.
           05  WS-BEFORE                PIC S9(13)V99 COMP-3.
           05  WS-AFTER                 PIC S9(13)V99 COMP-3.
           05  WS-ABOVE                 PIC S9(13)V99 COMP-3.
           05  WS-STEP                  PIC S9(1)V9(6) COMP-3.
           05  WS-DISC-PCT              PIC S9(5)V9(4) COMP-3.
           05  WS-ABS                   PIC S9(11)V99 COMP-3.
           05  WS-T12                   PIC S9(13)V99 COMP-3.
           05  WS-SHARE                 PIC S9(11)V99 COMP-3.
           05  WS-CALC-SS-PCT                PIC S9(1)V9(4) COMP-3.
           05  WS-CHECK                 PIC S9(13)V99 COMP-3.
           05  WS-RECV-INST             PIC S9(11)V99 COMP-3.
       01  WS-EDIT.
           05  WS-E-AMT                 PIC ---,---,---,--9.99.
           05  WS-E-AMT2                PIC ---,---,---,--9.99.
           05  WS-E-AMT9                PIC ---,---,--9.99.
           05  WS-E-AMT7                PIC -,---,--9.99.
           05  WS-E-CNT                 PIC Z,ZZZ,ZZ9.
           05  WS-E-CNT6                PIC ZZZZZ9.
           05  WS-E-RATE                PIC 9.9999.
           05  WS-E-PCT                 PIC ZZ9.9999.
           05  WS-E-DATE                PIC X(10).
       01  WS-LINE                      PIC X(133).
       01  WS-CLINE                     PIC X(133).
       01  WS-PAGE-AREA.
           05  WS-ST-PAGE               PIC S9(5) COMP VALUE 0.
           05  WS-ST-LINES              PIC S9(5) COMP VALUE 99.
           05  WS-CT-PAGE               PIC S9(5) COMP VALUE 0.
           05  WS-CT-LINES              PIC S9(5) COMP VALUE 99.
       01  WS-LBL                       PIC X(44).
       01  WS-LBL-CNT                   PIC S9(7) COMP.
      *----------------------------------------------------------------*
      * IN-MEMORY TABLES                                               *
      *----------------------------------------------------------------*
       01  WS-ADV-TAB.
           05  WS-ADV-N                 PIC S9(5) COMP VALUE 0.
           05  WS-ADV-E OCCURS 1000.
               10  WA-ID                PIC X(8).
               10  WA-NAME              PIC X(40).
               10  WA-STATUS            PIC X(8).
               10  WA-BRANCH            PIC X(6).
               10  WA-TEAM              PIC X(8).
               10  WA-HIRE              PIC 9(8).
               10  WA-TERM              PIC 9(8).
               10  WA-REG-S7            PIC X(1).
               10  WA-REG-ADV           PIC X(1).
               10  WA-T12               PIC S9(11)V99 COMP-3.
               10  WA-T12-ASOF          PIC 9(6).
               10  WA-GRID              PIC X(10).
               10  WA-SERVICE           PIC 9(2).
               10  WA-GUAR-END          PIC 9(8).
       01  WS-GRID-TAB.
           05  WS-GRID-N                PIC S9(4) COMP VALUE 0.
           05  WS-GRID-E OCCURS 50.
               10  WG-ID                PIC X(10).
               10  WG-TIER-CNT          PIC 9(1).
               10  WG-TIER OCCURS 6.
                   15  WG-FLOOR         PIC S9(11)V99 COMP-3.
                   15  WG-RATE          PIC S9(1)V9(4) COMP-3.
               10  WG-SMALL-LIMIT       PIC S9(7)V99 COMP-3.
               10  WG-SMALL-RATE        PIC S9(1)V9(4) COMP-3.
               10  WG-HAIRCUT-PCT       PIC S9(3)V9(4) COMP-3.
               10  WG-HAIRCUT           PIC S9(1)V9(4) COMP-3.
               10  WG-GUAR-RATE         PIC S9(1)V9(4) COMP-3.
               10  WG-DEFER-THOLD       PIC S9(9)V99 COMP-3.
               10  WG-DEFER-PCT         PIC S9(1)V9(4) COMP-3.
       01  WS-LEG-TAB.
           05  WS-LEG-N                 PIC S9(6) COMP VALUE 0.
           05  WS-LEG-OTHER-PER         PIC S9(7) COMP VALUE 0.
           05  WS-LEG-E OCCURS 20000.
               10  WL-ADV               PIC X(8).
               10  WL-DATE              PIC 9(8).
               10  WL-TRADE             PIC X(20).
               10  WL-LEG               PIC 9(1).
               10  WL-SOURCE            PIC X(4).
               10  WL-ROLE              PIC X(1).
               10  WL-PCT               PIC S9(3)V9(4) COMP-3.
               10  WL-CREDIT            PIC S9(9)V99 COMP-3.
               10  WL-COMM              PIC S9(9)V99 COMP-3.
               10  WL-DISC              PIC S9(9)V99 COMP-3.
               10  WL-ORIG-TRADE        PIC X(20).
               10  WL-ORIG-PERIOD       PIC 9(6).
               10  WL-ORIG-RATE         PIC S9(1)V9(4) COMP-3.
               10  WL-STORED-RATE       PIC S9(1)V9(4) COMP-3.
               10  WL-STORED-PAY        PIC S9(9)V99 COMP-3.
               10  WL-STATUS            PIC X(1).
               10  WL-RATE              PIC S9(1)V9(4) COMP-3.
               10  WL-PAYOUT            PIC S9(9)V99 COMP-3.
               10  WL-UPLIFT            PIC S9(9)V99 COMP-3.
               10  WL-TIER-BEFORE       PIC S9(1)V9(4) COMP-3.
               10  WL-TIER-AFTER        PIC S9(1)V9(4) COMP-3.
               10  WL-FLAGS             PIC X(8).
               10  WL-KIND              PIC X(2).
       01  WS-NOTE-TAB.
           05  WS-NOTE-N                PIC S9(5) COMP VALUE 0.
           05  WS-NOTE-E OCCURS 1000.
               10  WN-ID                PIC X(10).
               10  WN-ADV               PIC X(8).
               10  WN-PRINCIPAL         PIC S9(9)V99 COMP-3.
               10  WN-TERM              PIC 9(3).
               10  WN-START             PIC 9(6).
               10  WN-FORG-CNT          PIC 9(3).
               10  WN-FORG-AMT          PIC S9(9)V99 COMP-3.
               10  WN-BALANCE           PIC S9(9)V99 COMP-3.
               10  WN-LAST              PIC 9(6).
               10  WN-STATUS            PIC X(1).
               10  WN-RECEIVABLE        PIC S9(9)V99 COMP-3.
               10  WN-MONTHLY           PIC S9(9)V99 COMP-3.
               10  WN-DUE               PIC S9(9)V99 COMP-3.
       01  WS-SUNS-TAB.
           05  WS-SUNS-N                PIC S9(5) COMP VALUE 0.
           05  WS-SUNS-E OCCURS 500.
               10  WS-SS-ID             PIC X(10).
               10  WS-SS-RET            PIC X(8).
               10  WS-SS-SUC            PIC X(8).
               10  WS-SS-START          PIC 9(8).
               10  WS-SS-STATUS         PIC X(1).
               10  WS-SS-CNT            PIC 9(2).
               10  WS-SS-ACCT           PIC X(10) OCCURS 20.
               10  WS-SS-YEAR           PIC S9(3) COMP.
               10  WS-SS-PCT            PIC S9(1)V9(4) COMP-3.
               10  WS-SS-BASE           PIC S9(11)V99 COMP-3.
               10  WS-SS-SHARE          PIC S9(11)V99 COMP-3.
       01  WS-SPLT-TAB.
           05  WS-SPLT-N                PIC S9(5) COMP VALUE 0.
           05  WS-SPLT-E OCCURS 2000.
               10  WS-SA-REP            PIC X(8).
               10  WS-SA-FROM           PIC 9(8).
               10  WS-SA-TO             PIC 9(8).
               10  WS-SA-ID             PIC X(12).
               10  WS-SA-STATUS         PIC X(8).
               10  WS-SA-CNT            PIC 9(1).
               10  WS-SA-PCT-SUM        PIC S9(3)V9(4) COMP-3.
               10  WS-SA-PRIM           PIC S9(2) COMP.
       01  WS-TRD-TAB.
           05  WS-TRD-N                 PIC S9(6) COMP VALUE 0.
           05  WS-TRD-E OCCURS 20000.
               10  WT-ID                PIC X(20).
               10  WT-ACCT              PIC X(10).
               10  WT-STATUS            PIC X(2).
               10  WT-REV               PIC X(1).
       01  WS-PAY-TAB.
           05  WS-PAY-N                 PIC S9(5) COMP VALUE 0.
           05  WS-PAY-E OCCURS 5000.
               10  WP-ADV               PIC X(8).
               10  WP-PERIOD            PIC 9(6).
               10  WP-GROSS             PIC S9(9)V99 COMP-3.
               10  WP-DEFERRED          PIC S9(9)V99 COMP-3.
               10  WP-RECEIVABLE        PIC S9(9)V99 COMP-3.
               10  WP-NET               PIC S9(9)V99 COMP-3.
               10  WP-SUNSET            PIC S9(9)V99 COMP-3.
               10  WP-TIER              PIC S9(9)V99 COMP-3.
               10  WP-GUAR              PIC S9(9)V99 COMP-3.
               10  WP-LEG-PAY           PIC S9(9)V99 COMP-3.
               10  WP-CLAW-PAY          PIC S9(9)V99 COMP-3.
               10  WP-STATUS            PIC X(1).
      *----------------------------------------------------------------*
      * PAYOUT RESULT PER ADVISOR FOR THE COMPENSATION MONTH           *
      *----------------------------------------------------------------*
       01  WS-RES-TAB.
           05  WS-RES-N                 PIC S9(5) COMP VALUE 0.
           05  WS-RES-E OCCURS 1000.
               10  WR-ADV               PIC X(8).
               10  WR-AI                PIC S9(5) COMP.
               10  WR-GI                PIC S9(4) COMP.
               10  WR-FIRST-LEG         PIC S9(6) COMP.
               10  WR-LAST-LEG          PIC S9(6) COMP.
               10  WR-LEG-CNT           PIC S9(5) COMP.
               10  WR-T12-MASTER        PIC S9(11)V99 COMP-3.
               10  WR-T12               PIC S9(11)V99 COMP-3.
               10  WR-T12-MONTHS        PIC S9(3) COMP.
               10  WR-T12-ANNUAL        PIC X(1).
               10  WR-RATE-START        PIC S9(1)V9(4) COMP-3.
               10  WR-RATE-END          PIC S9(1)V9(4) COMP-3.
               10  WR-LOS-ADJ           PIC S9(1)V9(4) COMP-3.
               10  WR-GUARANTEE         PIC X(1).
               10  WR-PROD-COMM         PIC S9(11)V99 COMP-3.
               10  WR-PROD-FEE          PIC S9(11)V99 COMP-3.
               10  WR-PROD-TRAIL        PIC S9(11)V99 COMP-3.
               10  WR-PROD-CLAW         PIC S9(11)V99 COMP-3.
               10  WR-PROD-XPER         PIC S9(11)V99 COMP-3.
               10  WR-PROD-NET          PIC S9(11)V99 COMP-3.
               10  WR-PAY-COMM          PIC S9(9)V99 COMP-3.
               10  WR-PAY-FEE           PIC S9(9)V99 COMP-3.
               10  WR-PAY-TRAIL         PIC S9(9)V99 COMP-3.
               10  WR-PAY-CLAW          PIC S9(9)V99 COMP-3.
               10  WR-PAY-XPER          PIC S9(9)V99 COMP-3.
               10  WR-TIER-ADJ          PIC S9(9)V99 COMP-3.
               10  WR-CROSS-CNT         PIC S9(2) COMP.
               10  WR-GUAR-ADJ          PIC S9(9)V99 COMP-3.
               10  WR-BONUS             PIC S9(9)V99 COMP-3.
               10  WR-GROSS             PIC S9(11)V99 COMP-3.
               10  WR-DEFERRED          PIC S9(9)V99 COMP-3.
               10  WR-NOTE-FORG         PIC S9(9)V99 COMP-3.
               10  WR-NOTE-DUE          PIC S9(9)V99 COMP-3.
               10  WR-SUNSET-IN         PIC S9(9)V99 COMP-3.
               10  WR-SUNSET-OUT        PIC S9(9)V99 COMP-3.
               10  WR-RECEIVABLE        PIC S9(9)V99 COMP-3.
               10  WR-RECV-RECOVER      PIC S9(9)V99 COMP-3.
               10  WR-NET               PIC S9(11)V99 COMP-3.
               10  WR-TAXABLE           PIC S9(11)V99 COMP-3.
               10  WR-STORED-NET        PIC S9(9)V99 COMP-3.
               10  WR-STORED-FOUND      PIC X(1).
               10  WR-DIFF              PIC S9(11)V99 COMP-3.
               10  WR-ACCRUED           PIC S9(11)V99 COMP-3.
               10  WR-ACCR-DIFF         PIC S9(11)V99 COMP-3.
               10  WR-SMALL-CNT         PIC S9(5) COMP.
               10  WR-HAIRCUT-CNT       PIC S9(5) COMP.
               10  WR-UNACCR-CNT        PIC S9(5) COMP.
               10  WR-STATUS            PIC X(4).
               10  WR-FOOT-OK           PIC X(1).
               10  WR-BRANCH            PIC X(6).
       01  WS-TOTALS.
           05  WS-T-PROD                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-LEGPAY              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-TIER                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-GUAR                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-BONUS               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-GROSS               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-DEFERRED            PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-RECEIVABLE          PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-NOTE                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-SUNSET              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-NET                 PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-STORED              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-ACCRUED             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-T-CLAW                PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-COUNTS.
           05  WS-N-ADV-PROD            PIC S9(7) COMP VALUE 0.
           05  WS-N-PAID                PIC S9(7) COMP VALUE 0.
           05  WS-N-HELD                PIC S9(7) COMP VALUE 0.
           05  WS-N-ZERO                PIC S9(7) COMP VALUE 0.
           05  WS-N-RECV                PIC S9(7) COMP VALUE 0.
           05  WS-N-DEFER               PIC S9(7) COMP VALUE 0.
           05  WS-N-GUAR                PIC S9(7) COMP VALUE 0.
           05  WS-N-CROSS               PIC S9(7) COMP VALUE 0.
           05  WS-N-SMALL               PIC S9(7) COMP VALUE 0.
           05  WS-N-HAIRCUT             PIC S9(7) COMP VALUE 0.
           05  WS-N-LOS                 PIC S9(7) COMP VALUE 0.
           05  WS-N-XPER                PIC S9(7) COMP VALUE 0.
           05  WS-N-SAMECLAW            PIC S9(7) COMP VALUE 0.
           05  WS-N-NOTE                PIC S9(7) COMP VALUE 0.
           05  WS-N-SUNSET              PIC S9(7) COMP VALUE 0.
           05  WS-N-RECON-DIFF          PIC S9(7) COMP VALUE 0.
           05  WS-N-RECON-MATCH         PIC S9(7) COMP VALUE 0.
           05  WS-N-ACCR-DIFF           PIC S9(7) COMP VALUE 0.
           05  WS-N-FOOT-BAD            PIC S9(7) COMP VALUE 0.
           05  WS-N-LEGS                PIC S9(7) COMP VALUE 0.
           05  WS-N-STMT                PIC S9(7) COMP VALUE 0.
           05  WS-N-PAYROLL             PIC S9(7) COMP VALUE 0.
           05  WS-N-GL                  PIC S9(7) COMP VALUE 0.
           05  WS-N-SKIP-SEL            PIC S9(7) COMP VALUE 0.
       01  WS-BRANCH-TAB.
           05  WS-BR-N                  PIC S9(4) COMP VALUE 0.
           05  WS-BR-E OCCURS 200.
               10  WB-BRANCH            PIC X(6).
               10  WB-ADVISORS          PIC S9(5) COMP.
               10  WB-PROD              PIC S9(13)V99 COMP-3.
               10  WB-GROSS             PIC S9(13)V99 COMP-3.
               10  WB-NET               PIC S9(13)V99 COMP-3.
               10  WB-DEFERRED          PIC S9(13)V99 COMP-3.
       01  WS-SORT-WORK.
           05  WS-SW-LEG.
               10  FILLER               PIC X(200).
           05  WS-SW-ADV                PIC X(8).
           05  WS-SWAPPED               PIC X(1).
       COPY ADVCPROD.
       COPY ADVCADVM.
       COPY ADVCGRID.
       COPY ADVCPAYO.
       COPY ADVCNOTE.
       COPY ADVCSUNS.
       COPY ADVCSPLT.
       COPY WCTRDREC.
       COPY GLXCPOST.
       COPY ADVCTLNK.
       COPY WCCALLNK.
      *----------------------------------------------------------------*
      * PAYROLL EXTRACT (ADVB7100 LAYOUT, SIMULATED PAYROLL FEED)      *
      *   HEADER  PRH PAYROLL  PERIOD  PAY DATE  RUN                   *
      *   DETAIL  PRD ADVISOR  BRANCH  NET  DEFERRED  NOTE FORGIVEN    *
      *           RECEIVABLE  TAXABLE  PAY DATE                        *
      *   TRAILER PRT COUNT  NET  TAXABLE                              *
      *----------------------------------------------------------------*
       01  WS-PAYROLL-REC.
           05  PY-REC-TYPE              PIC X(3).
           05  PY-ADVISOR-ID            PIC X(8).
           05  PY-BRANCH                PIC X(6).
           05  PY-PERIOD                PIC 9(6).
           05  PY-PAY-DATE              PIC 9(8).
           05  PY-NET                   PIC S9(11)V99.
           05  PY-DEFERRED              PIC S9(11)V99.
           05  PY-NOTE-FORG             PIC S9(11)V99.
           05  PY-RECEIVABLE            PIC S9(11)V99.
           05  PY-TAXABLE               PIC S9(11)V99.
           05  PY-STATUS                PIC X(4).
           05  PY-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(84).
       01  WS-PAYR-TOTALS.
           05  WS-PR-NET                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-PR-TAX                PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-GL-WORK.
           05  WS-GL-KIND               PIC X(8).
       01  WS-RATE-BANDS.
           05  WS-RB-N                  PIC S9(3) COMP VALUE 0.
           05  WS-RB-E OCCURS 20.
               10  WRB-RATE             PIC S9(1)V9(4) COMP-3.
               10  WRB-ADVISORS         PIC S9(5) COMP.
               10  WRB-PROD             PIC S9(13)V99 COMP-3.
               10  WRB-GROSS            PIC S9(13)V99 COMP-3.
               10  WRB-NET              PIC S9(13)V99 COMP-3.
               10  WRB-T12-MIN          PIC S9(11)V99 COMP-3.
               10  WRB-T12-MAX          PIC S9(11)V99 COMP-3.
       01  WS-DAILY-TAB.
           05  WS-DY-N                  PIC S9(3) COMP VALUE 0.
           05  WS-SW-DY                 PIC X(40).
           05  WS-DY-E OCCURS 40.
               10  WDY-DATE             PIC 9(8).
               10  WDY-LEGS             PIC S9(6) COMP.
               10  WDY-CLAWS            PIC S9(6) COMP.
               10  WDY-CREDIT           PIC S9(13)V99 COMP-3.
               10  WDY-PAYOUT           PIC S9(13)V99 COMP-3.
       01  WS-SOURCE-TAB.
           05  WS-SC-E OCCURS 7.
               10  WSC-LEGS             PIC S9(6) COMP.
               10  WSC-CREDIT           PIC S9(13)V99 COMP-3.
               10  WSC-PAYOUT           PIC S9(13)V99 COMP-3.
               10  WSC-UPLIFT           PIC S9(13)V99 COMP-3.
               10  WSC-PRIMARY          PIC S9(13)V99 COMP-3.
               10  WSC-SECONDARY        PIC S9(13)V99 COMP-3.
       01  WS-LEG-AUDIT.
           05  WS-LA-N                  PIC S9(5) COMP VALUE 0.
           05  WS-LA-LEGS               PIC S9(7) COMP VALUE 0.
           05  WS-LA-MATCH              PIC S9(7) COMP VALUE 0.
           05  WS-LA-NOST               PIC S9(7) COMP VALUE 0.
           05  WS-LA-RATE-DIFF          PIC S9(7) COMP VALUE 0.
           05  WS-LA-PAY-DIFF           PIC S9(7) COMP VALUE 0.
           05  WS-LA-E OCCURS 2000.
               10  WLA-ADV              PIC X(8).
               10  WLA-TRADE            PIC X(20).
               10  WLA-LEG              PIC 9(1).
               10  WLA-KIND             PIC X(2).
               10  WLA-CREDIT           PIC S9(9)V99 COMP-3.
               10  WLA-SRATE            PIC S9(1)V9(4) COMP-3.
               10  WLA-RATE             PIC S9(1)V9(4) COMP-3.
               10  WLA-SPAY             PIC S9(9)V99 COMP-3.
               10  WLA-PAY              PIC S9(9)V99 COMP-3.
               10  WLA-FLAGS            PIC X(8).
       01  WS-EXCEPTION-TAB.
           05  WS-EX-N                  PIC S9(5) COMP VALUE 0.
           05  WS-EX-CODE               PIC X(4).
           05  WS-EX-TEXT               PIC X(44).
           05  WS-EX-E OCCURS 2000.
               10  WEX-ADV              PIC X(8).
               10  WEX-CODE             PIC X(4).
               10  WEX-TEXT             PIC X(44).
               10  WEX-NET              PIC S9(11)V99 COMP-3.
               10  WEX-RECV             PIC S9(9)V99 COMP-3.
       01  WS-TEAM-TAB.
           05  WS-TM-N                  PIC S9(4) COMP VALUE 0.
           05  WS-TM-E OCCURS 200.
               10  WTM-TEAM             PIC X(8).
               10  WTM-MEMBERS          PIC S9(5) COMP.
               10  WTM-PROD             PIC S9(13)V99 COMP-3.
               10  WTM-GROSS            PIC S9(13)V99 COMP-3.
               10  WTM-NET              PIC S9(13)V99 COMP-3.
               10  WTM-AVG              PIC S9(13)V99 COMP-3.
               10  WTM-TOP-PROD         PIC S9(13)V99 COMP-3.
               10  WTM-TOP-ADV          PIC X(8).
       01  WS-NOTE-PROJ.
           05  WS-NP-N                  PIC S9(5) COMP VALUE 0.
           05  WS-NP-BEHIND             PIC S9(5) COMP VALUE 0.
           05  WS-NP-FORGIVEN           PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-NP-BALANCE            PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-NP-E OCCURS 1000.
               10  WNP-ID               PIC X(10).
               10  WNP-ADV              PIC X(8).
               10  WNP-MONTHLY          PIC S9(9)V99 COMP-3.
               10  WNP-ELAPSED          PIC S9(5) COMP.
               10  WNP-REMAIN           PIC S9(5) COMP.
               10  WNP-SCHED            PIC S9(9)V99 COMP-3.
               10  WNP-IF-LEFT          PIC S9(9)V99 COMP-3.
               10  WNP-END              PIC S9(7) COMP.
               10  WNP-END-YYYY         PIC 9(4).
               10  WNP-END-MM           PIC 9(2).
               10  WNP-STATE            PIC X(16).
       01  WS-RECV-AGE.
           05  WS-RA-N                  PIC S9(5) COMP VALUE 0.
           05  WS-RA-TOTAL              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RA-OPEN               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RA-NEW                PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-RA-B-CNT              PIC S9(5) COMP OCCURS 3.
           05  WS-RA-B-AMT              PIC S9(13)V99 COMP-3 OCCURS 3.
           05  WS-RA-E OCCURS 2000.
               10  WRA-ADV              PIC X(8).
               10  WRA-PERIOD           PIC 9(6).
               10  WRA-AMOUNT           PIC S9(9)V99 COMP-3.
               10  WRA-AGE              PIC S9(5) COMP.
               10  WRA-BUCKET           PIC X(14).
               10  WRA-INST             PIC S9(9)V99 COMP-3.
               10  WRA-RECOV            PIC S9(9)V99 COMP-3.
               10  WRA-OPEN             PIC S9(9)V99 COMP-3.
       01  WS-RANK-TAB.
           05  WS-RK-N                  PIC S9(5) COMP VALUE 0.
           05  WS-RK-TOP5               PIC S9(3)V9(4) COMP-3 VALUE 0.
           05  WS-SW-RK.
               10  WS-SW-RK-ADV         PIC X(8).
               10  WS-SW-RK-IDX         PIC S9(5) COMP.
               10  WS-SW-RK-NET         PIC S9(11)V99 COMP-3.
               10  WS-SW-RK-PROD        PIC S9(11)V99 COMP-3.
               10  WS-SW-RK-GROSS       PIC S9(11)V99 COMP-3.
               10  WS-SW-RK-RANK        PIC S9(5) COMP.
               10  WS-SW-RK-SHARE       PIC S9(3)V9(4) COMP-3.
               10  WS-SW-RK-CUM         PIC S9(5)V9(4) COMP-3.
               10  WS-SW-RK-EFF         PIC S9(1)V9(6) COMP-3.
           05  WS-RK-E OCCURS 1000.
               10  WRK-ADV              PIC X(8).
               10  WRK-IDX              PIC S9(5) COMP.
               10  WRK-NET              PIC S9(11)V99 COMP-3.
               10  WRK-PROD             PIC S9(11)V99 COMP-3.
               10  WRK-GROSS            PIC S9(11)V99 COMP-3.
               10  WRK-RANK             PIC S9(5) COMP.
               10  WRK-SHARE            PIC S9(3)V9(4) COMP-3.
               10  WRK-CUM              PIC S9(5)V9(4) COMP-3.
               10  WRK-EFF-RATE         PIC S9(1)V9(6) COMP-3.
       01  WS-YTD-TAB.
           05  WS-YTD-GROSS             PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-YTD-NET               PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-YTD-DEFERRED          PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-YTD-E OCCURS 1000.
               10  WY-MONTHS            PIC S9(3) COMP.
               10  WY-GROSS             PIC S9(11)V99 COMP-3.
               10  WY-NET               PIC S9(11)V99 COMP-3.
               10  WY-DEFERRED          PIC S9(11)V99 COMP-3.
       01  WS-DEFERRED-TAB.
           05  WS-DF-N                  PIC S9(5) COMP VALUE 0.
           05  WS-DF-TOTAL              PIC S9(13)V99 COMP-3 VALUE 0.
           05  WS-DF-E OCCURS 1000.
               10  WDF-ADV              PIC X(8).
               10  WDF-MONTH            PIC S9(9)V99 COMP-3.
               10  WDF-YTD              PIC S9(11)V99 COMP-3.
               10  WDF-PRIOR            PIC S9(11)V99 COMP-3.
               10  WDF-BALANCE          PIC S9(11)V99 COMP-3.
               10  WDF-VEST-YEAR        PIC 9(4).
               10  WDF-NOTE             PIC X(26).
       01  WS-PREPAY-TAB.
           05  WS-PC-N                  PIC S9(5) COMP VALUE 0.
           05  WS-PC-FAIL               PIC S9(5) COMP VALUE 0.
           05  WS-PC-E OCCURS 1000.
               10  WPC-ADV              PIC X(8).
               10  WPC-REG              PIC X(8).
               10  WPC-STATUS           PIC X(8).
               10  WPC-TENURE           PIC S9(5) COMP.
               10  WPC-GRID             PIC X(10).
               10  WPC-EFF              PIC S9(3)V9(4) COMP-3.
               10  WPC-PCT-BAD          PIC S9(5) COMP.
               10  WPC-DATE-BAD         PIC S9(5) COMP.
               10  WPC-ROLE-BAD         PIC S9(5) COMP.
               10  WPC-PRIMARY          PIC S9(5) COMP.
               10  WPC-NOTE             PIC X(20).
               10  WPC-RESULT           PIC X(4).
       01  WS-SPLIT-SUM.
           05  WS-SS-TOTAL              PIC S9(5) COMP.
           05  WS-SS-ACTIVE             PIC S9(5) COMP.
           05  WS-SS-EXPIRED            PIC S9(5) COMP.
           05  WS-SS-BADSUM             PIC S9(5) COMP.
           05  WS-SS-BADCNT             PIC S9(5) COMP.
           05  WS-SS-BY-LEGS            PIC S9(5) COMP OCCURS 4.
       01  WS-PAYROLL-CHECK.
           05  WS-PY-CNT                PIC S9(7) COMP.
           05  WS-PY-NET                PIC S9(13)V99 COMP-3.
           05  WS-PY-TAX                PIC S9(13)V99 COMP-3.
           05  WS-PY-NEG                PIC S9(7) COMP.
           05  WS-PY-OK                 PIC X(1).
       01  WS-EDIT-4.
           05  WS-E-CNT4                PIC 9.
       01  WS-GRID-TIER-WORK.
           05  WS-GT-CNT                PIC S9(5) COMP VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB3800' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           PERFORM 0100-PARSE-PARM
           IF WS-PARM-OK NOT = 'Y'
               DISPLAY 'ADVB3800 INVALID PARM ' WS-PARM-TEXT
               MOVE 12 TO RETURN-CODE
               GOBACK
           END-IF
           PERFORM 0150-COMP-PERIOD
           PERFORM 0160-BUSINESS-DAY-OF-MONTH
           DISPLAY 'ADVB3800 PERIOD ' WS-PERIOD ' BD OF MONTH '
                   WS-BD-OF-MONTH ' FORCE ' WS-FORCE ' ADV '
                   WS-SEL-ADV
           IF WS-BD-OF-MONTH NOT = 3 AND WS-FORCE NOT = 'Y'
               DISPLAY 'ADVB3800 NOT BD+3 OF THE MONTH - PAYOUT ENGINE'
                       ' RUNS ON BD+3 (PARM FORCE TO RUN NOW)'
               MOVE 0 TO WS-CTL-COUNT
               PERFORM 9800-RUN-TERM
               GOBACK
           END-IF
           PERFORM 0300-OPEN-FILES
           PERFORM 1000-LOAD-ALL
           PERFORM 2000-GROUP-ADVISORS
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               PERFORM 3000-ADVISOR-PROFILE
               PERFORM 3100-LEG-PAYOUTS
               PERFORM 3400-TIER-CROSSING
               PERFORM 3500-GUARANTEE
               PERFORM 3600-GROWTH-BONUS
               PERFORM 3700-GROSS-AND-DEFERRAL
               PERFORM 3800-NOTES
           END-PERFORM
           PERFORM 4000-SUNSET
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               PERFORM 4200-NET-AND-RECEIVABLE
               PERFORM 4400-RECONCILE
               PERFORM 4600-ACCUMULATE
           END-PERFORM
           PERFORM 6000-BUILD-ANALYSIS
           PERFORM 7000-NOTE-PROJECTION
           PERFORM 7100-RECEIVABLE-AGEING
           PERFORM 7200-RANK-ADVISORS
           PERFORM 7300-YEAR-TO-DATE
           PERFORM 7400-DEFERRED-BALANCES
           PERFORM 7500-PREPAY-CHECKS
           PERFORM 0300-WRITE-OUTPUTS
           PERFORM 8000-CONTROL-REPORT
           PERFORM 0900-CLOSE-FILES
           MOVE WS-N-PAID TO WS-CTL-COUNT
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
           PERFORM UNTIL WS-P > 100
               IF WS-PARM-TEXT(WS-P:1) = ',' OR
                  WS-PARM-TEXT(WS-P:1) = '/' OR
                  WS-PARM-TEXT(WS-P:1) = ';' OR
                  WS-PARM-TEXT(WS-P:1) = ' '
                   ADD 1 TO WS-P
               ELSE
                   MOVE SPACES TO WS-TOK
                   MOVE 0 TO WS-TOK-LEN
                   PERFORM UNTIL WS-P > 100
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
               WHEN WS-TOK = 'FORCE'
                   MOVE 'Y' TO WS-FORCE
               WHEN WS-TOK = 'BONUS'
                   MOVE 'Y' TO WS-BONUS-REQ
               WHEN WS-TOK = 'RECON'
                   MOVE 'Y' TO WS-RECON-ONLY
               WHEN WS-TOK(1:4) = 'ADV='
                   MOVE WS-TOK(5:8) TO WS-SEL-ADV
               WHEN WS-TOK(1:7) = 'PERIOD='
                   IF WS-TOK(8:6) IS NUMERIC
                       MOVE WS-TOK(8:6) TO WS-SEL-PERIOD
                       IF WS-SEL-PERIOD(5:2) < '01' OR
                          WS-SEL-PERIOD(5:2) > '12'
                           MOVE 'N' TO WS-PARM-OK
                       END-IF
                   ELSE
                       MOVE 'N' TO WS-PARM-OK
                   END-IF
               WHEN OTHER
                   MOVE 'N' TO WS-PARM-OK
           END-EVALUATE.
      *----------------------------------------------------------------*
      * COMPENSATION MONTH = MONTH BEFORE THE BUSINESS MONTH           *
      *----------------------------------------------------------------*
       0150-COMP-PERIOD.
           IF WS-SEL-PERIOD NOT = 0
               MOVE WS-SEL-PERIOD TO WS-PERIOD
           ELSE
               MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
               IF WS-PER-MM = 1
                   SUBTRACT 1 FROM WS-PER-YYYY
                   MOVE 12 TO WS-PER-MM
               ELSE
                   SUBTRACT 1 FROM WS-PER-MM
               END-IF
           END-IF
           COMPUTE WS-PERIOD-END = WS-PERIOD * 100 + 28
           EVALUATE WS-PER-MM
               WHEN 1 WHEN 3 WHEN 5 WHEN 7 WHEN 8 WHEN 10 WHEN 12
                   ADD 3 TO WS-PERIOD-END
               WHEN 4 WHEN 6 WHEN 9 WHEN 11
                   ADD 2 TO WS-PERIOD-END
               WHEN OTHER
                   IF FUNCTION MOD(WS-PER-YYYY, 4) = 0
                       ADD 1 TO WS-PERIOD-END
                   END-IF
           END-EVALUATE.
      *> RULE ADV-BR-060 PAYOUT RUN ON BD+3 AFTER MONTH END
       0160-BUSINESS-DAY-OF-MONTH.
           COMPUTE WS-INT =
               FUNCTION INTEGER-OF-DATE(
               FUNCTION NUMVAL(RX-BUS-DATE(1:6)) * 100 + 1) - 1
           INITIALIZE WC-CAL-PARMS
           MOVE 'CNT '      TO CL-FUNCTION
           MOVE 'NYSE'      TO CL-CALENDAR-ID
           COMPUTE CL-DATE-IN = FUNCTION DATE-OF-INTEGER(WS-INT)
           MOVE RX-BUS-DATE TO CL-DATE-IN-2
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF NOT CL-OK
               MOVE 'U0102' TO RX-ABEND-CODE
               MOVE 'CALENDAR COUNT FAILED (REFU0010)'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE CL-COUNT-OUT TO WS-BD-OF-MONTH.
      *----------------------------------------------------------------*
       0300-OPEN-FILES.
           OPEN INPUT PROD-FILE ADVM-FILE GRID-FILE PAYO-FILE
                      NOTE-FILE SUNS-FILE SPLT-FILE TRDM-FILE
           OPEN OUTPUT STMT-FILE CTRL-FILE PAYR-FILE GLPOST-FILE
                       REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PR NOT = '00' OR WS-FS-AM NOT = '00' OR
              WS-FS-GR NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'ADVB3800 OPEN FAILED ON A REQUIRED MASTER'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           IF WS-FS-PO NOT = '00' AND WS-FS-PO NOT = '05'
               DISPLAY 'ADVB3800 PAYOUT FILE STATUS ' WS-FS-PO
           END-IF.
       0900-CLOSE-FILES.
           CLOSE PROD-FILE ADVM-FILE GRID-FILE PAYO-FILE
                 NOTE-FILE SUNS-FILE SPLT-FILE TRDM-FILE
                 STMT-FILE CTRL-FILE PAYR-FILE GLPOST-FILE
                 REJECT-FILE AUDHIST-FILE.
      *----------------------------------------------------------------*
      * LOAD MASTERS INTO MEMORY                                       *
      *----------------------------------------------------------------*
       1000-LOAD-ALL.
           PERFORM 1100-LOAD-ADVISORS
           PERFORM 1200-LOAD-GRIDS
           PERFORM 1300-LOAD-LEGS
           PERFORM 1400-SORT-LEGS
           PERFORM 1500-LOAD-PAYOUTS
           PERFORM 1600-LOAD-NOTES
           PERFORM 1700-LOAD-SUNSETS
           PERFORM 1800-LOAD-SPLITS
           PERFORM 1900-LOAD-TRADES
           DISPLAY 'ADVB3800 LOADED ADVISORS ' WS-ADV-N ' GRIDS '
                   WS-GRID-N ' LEGS ' WS-LEG-N ' PAYOUTS ' WS-PAY-N
                   ' NOTES ' WS-NOTE-N ' SUNSETS ' WS-SUNS-N
           DISPLAY 'ADVB3800 LOADED SPLITS ' WS-SPLT-N ' TRADES '
                   WS-TRD-N ' LEGS OF OTHER PERIODS '
                   WS-LEG-OTHER-PER.
       1100-LOAD-ADVISORS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ ADVM-FILE INTO ADV-ADVISOR-REC
                   AT END
                       MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       ADD 1 TO WS-READ-CNT
                       IF WS-ADV-N < 1000
                           ADD 1 TO WS-ADV-N
                           MOVE WS-ADV-N TO WS-K
                           INITIALIZE WS-ADV-E(WS-K)
                           MOVE AM-ADVISOR-ID   TO WA-ID(WS-K)
                           MOVE AM-NAME         TO WA-NAME(WS-K)
                           MOVE AM-STATUS       TO WA-STATUS(WS-K)
                           MOVE AM-BRANCH       TO WA-BRANCH(WS-K)
                           MOVE AM-TEAM-ID      TO WA-TEAM(WS-K)
                           MOVE AM-HIRE-DATE    TO WA-HIRE(WS-K)
                           MOVE AM-TERM-DATE    TO WA-TERM(WS-K)
                           MOVE AM-REG-S7       TO WA-REG-S7(WS-K)
                           IF AM-REG-S65 = 'Y' OR AM-REG-S66 = 'Y'
                               MOVE 'Y' TO WA-REG-ADV(WS-K)
                           ELSE
                               MOVE 'N' TO WA-REG-ADV(WS-K)
                           END-IF
                           MOVE AM-T12-PROD     TO WA-T12(WS-K)
                           MOVE AM-T12-ASOF-PERIOD TO WA-T12-ASOF(WS-K)
                           MOVE AM-GRID-ID      TO WA-GRID(WS-K)
                           MOVE AM-SERVICE-YEARS TO WA-SERVICE(WS-K)
                           MOVE AM-GUARANTEE-END TO WA-GUAR-END(WS-K)
                       END-IF
               END-READ
           END-PERFORM.
       1200-LOAD-GRIDS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ GRID-FILE INTO ADV-GRID-REC
                   AT END
                       MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       ADD 1 TO WS-READ-CNT
                       IF WS-GRID-N < 50
                           ADD 1 TO WS-GRID-N
                           MOVE WS-GRID-N TO WS-K
                           INITIALIZE WS-GRID-E(WS-K)
                           MOVE GR-GRID-ID   TO WG-ID(WS-K)
                           MOVE GR-TIER-CNT  TO WG-TIER-CNT(WS-K)
                           PERFORM VARYING WS-I FROM 1 BY 1
                               UNTIL WS-I > 6
                               MOVE GR-TIER-FLOOR(WS-I)
                                 TO WG-FLOOR(WS-K, WS-I)
                               MOVE GR-TIER-RATE(WS-I)
                                 TO WG-RATE(WS-K, WS-I)
                           END-PERFORM
                           MOVE GR-SMALL-TICKET-LIMIT
                             TO WG-SMALL-LIMIT(WS-K)
                           MOVE GR-SMALL-TICKET-RATE
                             TO WG-SMALL-RATE(WS-K)
                           MOVE GR-HAIRCUT-DISC-PCT
                             TO WG-HAIRCUT-PCT(WS-K)
                           MOVE GR-HAIRCUT-RATE TO WG-HAIRCUT(WS-K)
                           MOVE GR-GUARANTEE-RATE TO WG-GUAR-RATE(WS-K)
                           MOVE GR-DEFER-THRESHOLD
                             TO WG-DEFER-THOLD(WS-K)
                           MOVE GR-DEFER-PCT TO WG-DEFER-PCT(WS-K)
                           PERFORM 1210-CHECK-GRID
                       END-IF
               END-READ
           END-PERFORM.
      * GRID SANITY: TIERS IN ASCENDING FLOOR ORDER, RATES NOT FALLING
       1210-CHECK-GRID.
           IF WG-TIER-CNT(WS-K) = 0
               MOVE 'ADV-BR-020' TO ER-RULE-ID
               MOVE WG-ID(WS-K) TO ER-RECORD-KEY
               MOVE 'GRID HAS NO TIERS' TO ER-MESSAGE
               MOVE 4 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF
           PERFORM VARYING WS-I FROM 2 BY 1
               UNTIL WS-I > WG-TIER-CNT(WS-K)
               IF WG-FLOOR(WS-K, WS-I) <= WG-FLOOR(WS-K, WS-I - 1) OR
                  WG-RATE(WS-K, WS-I) < WG-RATE(WS-K, WS-I - 1)
                   MOVE 'ADV-BR-020' TO ER-RULE-ID
                   MOVE WG-ID(WS-K) TO ER-RECORD-KEY
                   MOVE 'GRID TIERS NOT IN ASCENDING ORDER'
                     TO ER-MESSAGE
                   MOVE 4 TO ER-SEVERITY
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * PRODUCTION LEGS OF THE COMPENSATION MONTH                      *
      *----------------------------------------------------------------*
       1300-LOAD-LEGS.
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ PROD-FILE INTO ADV-PROD-REC
                   AT END
                       MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       ADD 1 TO WS-READ-CNT
                       IF PD-PERIOD = WS-PERIOD
                           PERFORM 1310-STORE-LEG
                       ELSE
                           ADD 1 TO WS-LEG-OTHER-PER
                       END-IF
               END-READ
           END-PERFORM.
       1310-STORE-LEG.
           IF WS-LEG-N >= 20000
               MOVE 'U0103' TO RX-ABEND-CODE
               MOVE 'ADVB3800 PRODUCTION LEG TABLE FULL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-LEG-N
           MOVE WS-LEG-N TO WS-K
           INITIALIZE WS-LEG-E(WS-K)
           MOVE PD-ADVISOR-ID      TO WL-ADV(WS-K)
           MOVE PD-BUS-DATE        TO WL-DATE(WS-K)
           MOVE PD-TRADE-ID        TO WL-TRADE(WS-K)
           MOVE PD-LEG-NO          TO WL-LEG(WS-K)
           MOVE PD-SOURCE          TO WL-SOURCE(WS-K)
           MOVE PD-ROLE            TO WL-ROLE(WS-K)
           MOVE PD-SPLIT-PCT       TO WL-PCT(WS-K)
           MOVE PD-CREDIT          TO WL-CREDIT(WS-K)
           MOVE PD-TRADE-COMMISSION TO WL-COMM(WS-K)
           MOVE PD-DISCOUNT-AMT    TO WL-DISC(WS-K)
           MOVE PD-ORIG-TRADE-ID   TO WL-ORIG-TRADE(WS-K)
           MOVE PD-ORIG-PERIOD     TO WL-ORIG-PERIOD(WS-K)
           MOVE PD-ORIG-RATE       TO WL-ORIG-RATE(WS-K)
           MOVE PD-RATE-APPLIED    TO WL-STORED-RATE(WS-K)
           MOVE PD-PAYOUT          TO WL-STORED-PAY(WS-K)
           MOVE PD-STATUS          TO WL-STATUS(WS-K)
           EVALUATE TRUE
               WHEN PD-SOURCE = 'CLAW'
                   IF PD-ORIG-PERIOD NOT = 0 AND
                      PD-ORIG-PERIOD < WS-PERIOD
                       MOVE 'XP' TO WL-KIND(WS-K)
                   ELSE
                       MOVE 'SC' TO WL-KIND(WS-K)
                   END-IF
               WHEN PD-SOURCE = 'FEE '
                   MOVE 'FE' TO WL-KIND(WS-K)
               WHEN PD-SOURCE = 'TRAL' OR PD-SOURCE = 'TRAI'
                   MOVE 'TR' TO WL-KIND(WS-K)
               WHEN OTHER
                   MOVE 'CO' TO WL-KIND(WS-K)
           END-EVALUATE.
      *----------------------------------------------------------------*
      * SORT LEGS BY ADVISOR, BUSINESS DATE, TRADE, LEG (INSERTION)    *
      *----------------------------------------------------------------*
       1400-SORT-LEGS.
           PERFORM VARYING WS-I FROM 2 BY 1 UNTIL WS-I > WS-LEG-N
               MOVE WS-LEG-E(WS-I) TO WS-SW-LEG
               COMPUTE WS-J = WS-I - 1
               MOVE 'Y' TO WS-SWAPPED
               PERFORM UNTIL WS-J < 1 OR WS-SWAPPED = 'N'
                   IF WS-LEG-E(WS-J) > WS-SW-LEG
                       MOVE WS-LEG-E(WS-J) TO WS-LEG-E(WS-J + 1)
                       SUBTRACT 1 FROM WS-J
                   ELSE
                       MOVE 'N' TO WS-SWAPPED
                   END-IF
               END-PERFORM
               MOVE WS-SW-LEG TO WS-LEG-E(WS-J + 1)
           END-PERFORM.
       1500-LOAD-PAYOUTS.
           IF WS-FS-PO NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ PAYO-FILE INTO ADV-PAYOUT-REC
                   AT END
                       MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       ADD 1 TO WS-READ-CNT
                       IF WS-PAY-N < 5000
                           ADD 1 TO WS-PAY-N
                           MOVE WS-PAY-N TO WS-K
                           INITIALIZE WS-PAY-E(WS-K)
                           MOVE PO-ADVISOR-ID TO WP-ADV(WS-K)
                           MOVE PO-PERIOD     TO WP-PERIOD(WS-K)
                           MOVE PO-GROSS      TO WP-GROSS(WS-K)
                           MOVE PO-DEFERRED   TO WP-DEFERRED(WS-K)
                           MOVE PO-RECEIVABLE TO WP-RECEIVABLE(WS-K)
                           MOVE PO-NET        TO WP-NET(WS-K)
                           MOVE PO-SUNSET-ADJ TO WP-SUNSET(WS-K)
                           MOVE PO-TIER-ADJ   TO WP-TIER(WS-K)
                           MOVE PO-GUAR-ADJ   TO WP-GUAR(WS-K)
                           MOVE PO-LEG-PAYOUT TO WP-LEG-PAY(WS-K)
                           MOVE PO-CLAW-PAYOUT TO WP-CLAW-PAY(WS-K)
                           MOVE PO-STATUS     TO WP-STATUS(WS-K)
                       END-IF
               END-READ
           END-PERFORM.
       1600-LOAD-NOTES.
           IF WS-FS-NT NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ NOTE-FILE INTO ADV-NOTE-REC
                   AT END
                       MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       ADD 1 TO WS-READ-CNT
                       IF WS-NOTE-N < 1000
                           ADD 1 TO WS-NOTE-N
                           MOVE WS-NOTE-N TO WS-K
                           INITIALIZE WS-NOTE-E(WS-K)
                           MOVE NT-NOTE-ID     TO WN-ID(WS-K)
                           MOVE NT-ADVISOR-ID  TO WN-ADV(WS-K)
                           MOVE NT-PRINCIPAL   TO WN-PRINCIPAL(WS-K)
                           MOVE NT-TERM-MONTHS TO WN-TERM(WS-K)
                           MOVE NT-START-PERIOD TO WN-START(WS-K)
                           MOVE NT-FORGIVEN-CNT TO WN-FORG-CNT(WS-K)
                           MOVE NT-FORGIVEN-AMT TO WN-FORG-AMT(WS-K)
                           MOVE NT-BALANCE     TO WN-BALANCE(WS-K)
                           MOVE NT-LAST-PERIOD TO WN-LAST(WS-K)
                           MOVE NT-STATUS      TO WN-STATUS(WS-K)
                           MOVE NT-RECEIVABLE  TO WN-RECEIVABLE(WS-K)
                       END-IF
               END-READ
           END-PERFORM.
       1700-LOAD-SUNSETS.
           IF WS-FS-SS NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ SUNS-FILE INTO ADV-SUNSET-REC
                   AT END
                       MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       ADD 1 TO WS-READ-CNT
                       IF WS-SUNS-N < 500
                           ADD 1 TO WS-SUNS-N
                           MOVE WS-SUNS-N TO WS-K
                           INITIALIZE WS-SUNS-E(WS-K)
                           MOVE SS-AGREEMENT-ID TO WS-SS-ID(WS-K)
                           MOVE SS-RETIRING-ADV TO WS-SS-RET(WS-K)
                           MOVE SS-SUCCESSOR-ADV TO WS-SS-SUC(WS-K)
                           MOVE SS-START-DATE  TO WS-SS-START(WS-K)
                           MOVE SS-STATUS      TO WS-SS-STATUS(WS-K)
                           MOVE SS-ACCT-CNT    TO WS-SS-CNT(WS-K)
                           PERFORM VARYING WS-I FROM 1 BY 1
                               UNTIL WS-I > 20
                               MOVE SS-ACCOUNT(WS-I)
                                 TO WS-SS-ACCT(WS-K, WS-I)
                           END-PERFORM
                       END-IF
               END-READ
           END-PERFORM.
      *----------------------------------------------------------------*
      * SPLIT AGREEMENTS: CHECK LEG COUNT, SUM 100%, ONE PRIMARY       *
      * (ADV-BR-002) - INFORMATIVE CONTROL FOR THE PAYOUT RUN          *
      *----------------------------------------------------------------*
       1800-LOAD-SPLITS.
           IF WS-FS-SA NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ SPLT-FILE INTO ADV-SPLIT-REC
                   AT END
                       MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       ADD 1 TO WS-READ-CNT
                       IF WS-SPLT-N < 2000
                           ADD 1 TO WS-SPLT-N
                           MOVE WS-SPLT-N TO WS-K
                           INITIALIZE WS-SPLT-E(WS-K)
                           MOVE SA-REP-CODE     TO WS-SA-REP(WS-K)
                           MOVE SA-EFF-FROM     TO WS-SA-FROM(WS-K)
                           MOVE SA-EFF-TO       TO WS-SA-TO(WS-K)
                           MOVE SA-AGREEMENT-ID TO WS-SA-ID(WS-K)
                           MOVE SA-STATUS       TO WS-SA-STATUS(WS-K)
                           MOVE SA-LEG-CNT      TO WS-SA-CNT(WS-K)
                           PERFORM VARYING WS-I FROM 1 BY 1
                               UNTIL WS-I > SA-LEG-CNT OR WS-I > 4
                               ADD SA-LEG-PCT(WS-I)
                                 TO WS-SA-PCT-SUM(WS-K)
                               IF SA-LEG-ROLE(WS-I) = 'P'
                                   ADD 1 TO WS-SA-PRIM(WS-K)
                               END-IF
                           END-PERFORM
                           PERFORM 1810-CHECK-SPLIT
                       END-IF
               END-READ
           END-PERFORM.
       1810-CHECK-SPLIT.
           IF WS-SA-STATUS(WS-K) NOT = 'ACTIVE' AND
              WS-SA-STATUS(WS-K) NOT = 'APPR' AND
              WS-SA-STATUS(WS-K) NOT = 'APPROVED'
               EXIT PARAGRAPH
           END-IF
           IF WS-SA-TO(WS-K) NOT = 0 AND
              WS-SA-TO(WS-K) < WS-PERIOD * 100 + 1
               EXIT PARAGRAPH
           END-IF
           IF WS-SA-CNT(WS-K) > 1 AND WS-SA-PCT-SUM(WS-K) NOT = 100
               MOVE 'ADV-BR-002' TO ER-RULE-ID
               MOVE WS-SA-ID(WS-K) TO ER-RECORD-KEY
               MOVE 'SPLIT AGREEMENT LEGS DO NOT SUM TO 100%'
                 TO ER-MESSAGE
               MOVE 4 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WS-SA-CNT(WS-K) > 1 AND WS-SA-PRIM(WS-K) NOT = 1
               MOVE 'ADV-BR-002' TO ER-RULE-ID
               MOVE WS-SA-ID(WS-K) TO ER-RECORD-KEY
               MOVE 'SPLIT AGREEMENT WITHOUT EXACTLY ONE PRIMARY'
                 TO ER-MESSAGE
               MOVE 2 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF.
       1900-LOAD-TRADES.
           IF WS-FS-TM NOT = '00' AND WS-FS-TM NOT = '97'
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-LD-EOF
           PERFORM UNTIL WS-LD-EOF = 'Y'
               READ TRDM-FILE INTO WC-TRADE-RECORD
                   AT END
                       MOVE 'Y' TO WS-LD-EOF
                   NOT AT END
                       ADD 1 TO WS-READ-CNT
                       IF WS-TRD-N < 20000
                           ADD 1 TO WS-TRD-N
                           MOVE WS-TRD-N TO WS-K
                           MOVE TR-TRADE-ID     TO WT-ID(WS-K)
                           MOVE TR-ACCOUNT-NO   TO WT-ACCT(WS-K)
                           MOVE TR-CURR-STATUS  TO WT-STATUS(WS-K)
                           MOVE TR-REVERSAL-IND TO WT-REV(WS-K)
                       END-IF
               END-READ
           END-PERFORM.
      *----------------------------------------------------------------*
      * GROUP SORTED LEGS INTO ONE RESULT PER ADVISOR                  *
      *----------------------------------------------------------------*
       2000-GROUP-ADVISORS.
           MOVE SPACES TO WS-SW-ADV
           PERFORM VARYING WS-L FROM 1 BY 1 UNTIL WS-L > WS-LEG-N
               IF WS-SEL-ADV NOT = SPACES AND
                  WL-ADV(WS-L) NOT = WS-SEL-ADV
                   ADD 1 TO WS-N-SKIP-SEL
               ELSE
                   IF WL-ADV(WS-L) NOT = WS-SW-ADV
                       PERFORM 2010-NEW-RESULT
                       MOVE WL-ADV(WS-L) TO WS-SW-ADV
                   END-IF
                   MOVE WS-L TO WR-LAST-LEG(WS-RES-N)
                   ADD 1 TO WR-LEG-CNT(WS-RES-N)
               END-IF
           END-PERFORM
      * ADVISORS WITHOUT PRODUCTION BUT WITH A NOTE, SUNSET OR A
      * STORED PAYOUT STILL GET A RESULT SO THE STATEMENT IS COMPLETE
           PERFORM 2100-ADD-NONPROD-ADVISORS
           MOVE WS-RES-N TO WS-N-ADV-PROD.
       2010-NEW-RESULT.
           IF WS-RES-N >= 1000
               MOVE 'U0104' TO RX-ABEND-CODE
               MOVE 'ADVB3800 ADVISOR RESULT TABLE FULL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-RES-N
           INITIALIZE WS-RES-E(WS-RES-N)
           MOVE WL-ADV(WS-L) TO WR-ADV(WS-RES-N)
           MOVE WS-L TO WR-FIRST-LEG(WS-RES-N)
           MOVE 'CALC' TO WR-STATUS(WS-RES-N)
           PERFORM 2020-FIND-ADVISOR
           MOVE WS-FOUND TO WR-AI(WS-RES-N).
       2020-FIND-ADVISOR.
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-ADV-N
               IF WA-ID(WS-K) = WL-ADV(WS-L)
                   MOVE WS-K TO WS-FOUND
               END-IF
           END-PERFORM.
       2030-FIND-RESULT.
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RES-N
               IF WR-ADV(WS-K) = WS-SW-ADV
                   MOVE WS-K TO WS-FOUND
               END-IF
           END-PERFORM.
       2100-ADD-NONPROD-ADVISORS.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NOTE-N
               MOVE WN-ADV(WS-I) TO WS-SW-ADV
               PERFORM 2110-ENSURE-RESULT
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SUNS-N
               IF WS-SS-STATUS(WS-I) = 'A'
                   MOVE WS-SS-RET(WS-I) TO WS-SW-ADV
                   PERFORM 2110-ENSURE-RESULT
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PAY-N
               IF WP-PERIOD(WS-I) = WS-PERIOD
                   MOVE WP-ADV(WS-I) TO WS-SW-ADV
                   PERFORM 2110-ENSURE-RESULT
               END-IF
           END-PERFORM.
       2110-ENSURE-RESULT.
           IF WS-SW-ADV = SPACES
               EXIT PARAGRAPH
           END-IF
           IF WS-SEL-ADV NOT = SPACES AND WS-SW-ADV NOT = WS-SEL-ADV
               EXIT PARAGRAPH
           END-IF
           PERFORM 2030-FIND-RESULT
           IF WS-FOUND NOT = 0 OR WS-RES-N >= 1000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-RES-N
           INITIALIZE WS-RES-E(WS-RES-N)
           MOVE WS-SW-ADV TO WR-ADV(WS-RES-N)
           MOVE 0 TO WR-FIRST-LEG(WS-RES-N)
           MOVE 0 TO WR-LAST-LEG(WS-RES-N)
           MOVE 'CALC' TO WR-STATUS(WS-RES-N)
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-ADV-N
               IF WA-ID(WS-K) = WS-SW-ADV
                   MOVE WS-K TO WS-FOUND
               END-IF
           END-PERFORM
           MOVE WS-FOUND TO WR-AI(WS-RES-N).
      *----------------------------------------------------------------*
      * ADVISOR PROFILE: MASTER, GRID, T12 AT MONTH START, START RATE, *
      * LENGTH-OF-SERVICE ADJUSTMENT, GUARANTEE ELIGIBILITY            *
      *----------------------------------------------------------------*
       3000-ADVISOR-PROFILE.
           MOVE WR-AI(WS-A) TO WS-K
           IF WS-K = 0
               MOVE 'ADV-BR-001' TO ER-RULE-ID
               MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
               MOVE 'PRODUCTION FOR AN ADVISOR NOT ON ADVMAST'
                 TO ER-MESSAGE
               MOVE 8 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
               MOVE 'HELD' TO WR-STATUS(WS-A)
               EXIT PARAGRAPH
           END-IF
           MOVE WA-BRANCH(WS-K) TO WR-BRANCH(WS-A)
           MOVE WA-T12(WS-K) TO WR-T12-MASTER(WS-A)
           MOVE WA-T12(WS-K) TO WR-T12(WS-A)
           PERFORM 3010-FIND-GRID
           PERFORM 3020-T12-ANNUALISED
           PERFORM 3030-START-RATE
           PERFORM 3040-SERVICE-ADJUSTMENT
           PERFORM 3050-GUARANTEE-FLAG
           PERFORM 3060-ADVISOR-STATUS.
       3010-FIND-GRID.
           MOVE 0 TO WR-GI(WS-A)
           PERFORM VARYING WS-G FROM 1 BY 1 UNTIL WS-G > WS-GRID-N
               IF WG-ID(WS-G) = WA-GRID(WS-K)
                   MOVE WS-G TO WR-GI(WS-A)
               END-IF
           END-PERFORM
           IF WR-GI(WS-A) = 0 AND WS-GRID-N > 0
               MOVE 1 TO WR-GI(WS-A)
               MOVE 'ADV-BR-020' TO ER-RULE-ID
               MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
               MOVE 'ADVISOR GRID NOT FOUND - STANDARD GRID USED'
                 TO ER-MESSAGE
               MOVE 2 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WR-GI(WS-A) = 0
               MOVE 'ADV-BR-020' TO ER-RULE-ID
               MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
               MOVE 'NO PAYOUT GRID LOADED' TO ER-MESSAGE
               MOVE 8 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
               MOVE 'HELD' TO WR-STATUS(WS-A)
           END-IF.
      *> RULE ADV-BR-013 NEW ADVISOR T12 ANNUALISED, MIN 3 MONTHS
       3020-T12-ANNUALISED.
           MOVE 'N' TO WR-T12-ANNUAL(WS-A)
           IF WA-HIRE(WS-K) = 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WR-T12-MONTHS(WS-A) =
               (WS-PER-YYYY * 12 + WS-PER-MM)
             - (FUNCTION NUMVAL(WA-HIRE(WS-K)(1:4)) * 12
                + FUNCTION NUMVAL(WA-HIRE(WS-K)(5:2)))
           IF WR-T12-MONTHS(WS-A) >= 12 OR WR-T12-MONTHS(WS-A) < 3
               EXIT PARAGRAPH
           END-IF
           COMPUTE WR-T12(WS-A) ROUNDED =
               WA-T12(WS-K) * 12 / WR-T12-MONTHS(WS-A)
           MOVE 'Y' TO WR-T12-ANNUAL(WS-A).
      *> RULE ADV-BR-021 RATE = GRID RATE FOR T12 AT MONTH START
       3030-START-RATE.
           MOVE WR-GI(WS-A) TO WS-G
           IF WS-G = 0
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WR-RATE-START(WS-A)
           IF WG-TIER-CNT(WS-G) > 0
               MOVE WG-RATE(WS-G, 1) TO WR-RATE-START(WS-A)
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WG-TIER-CNT(WS-G)
               IF WR-T12(WS-A) >= WG-FLOOR(WS-G, WS-I)
                   MOVE WG-RATE(WS-G, WS-I) TO WR-RATE-START(WS-A)
               END-IF
           END-PERFORM
           MOVE WR-RATE-START(WS-A) TO WR-RATE-END(WS-A).
      *> RULE ADV-BR-031 >= 10 YEARS SERVICE +1 PP, CAPPED AT 46%
       3040-SERVICE-ADJUSTMENT.
           MOVE 0 TO WR-LOS-ADJ(WS-A)
           IF WA-SERVICE(WS-K) >= 10
               IF WR-RATE-START(WS-A) + 0.01 > 0.46
                   COMPUTE WR-LOS-ADJ(WS-A) =
                       0.46 - WR-RATE-START(WS-A)
               ELSE
                   MOVE 0.01 TO WR-LOS-ADJ(WS-A)
               END-IF
               IF WR-LOS-ADJ(WS-A) < 0
                   MOVE 0 TO WR-LOS-ADJ(WS-A)
               END-IF
               ADD WR-LOS-ADJ(WS-A) TO WR-RATE-START(WS-A)
               ADD 1 TO WS-N-LOS
           END-IF.
      *> RULE ADV-BR-053 GUARANTEE GRID FOR THE FIRST 12 MONTHS
       3050-GUARANTEE-FLAG.
           MOVE 'N' TO WR-GUARANTEE(WS-A)
           IF WA-GUAR-END(WS-K) NOT = 0 AND
              WA-GUAR-END(WS-K) >= WS-PERIOD-END
               MOVE 'Y' TO WR-GUARANTEE(WS-A)
           END-IF
           IF WR-T12-MONTHS(WS-A) < 3 AND WA-HIRE(WS-K) NOT = 0 AND
              WR-T12-MONTHS(WS-A) >= 0
               MOVE 'Y' TO WR-GUARANTEE(WS-A)
           END-IF.
      *----------------------------------------------------------------*
      * STATUS CHECKS: TERMINATED ADVISOR, MISSING REGISTRATION,       *
      * LEGS NOT ACCRUED, STALE T12                                    *
      *----------------------------------------------------------------*
       3060-ADVISOR-STATUS.
           IF WA-STATUS(WS-K) NOT = 'ACTIVE'
               IF WA-TERM(WS-K) NOT = 0 AND
                  WA-TERM(WS-K)(1:6) < WS-PERIOD
                   MOVE 'ADV-BR-001' TO ER-RULE-ID
                   MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
                   MOVE 'PRODUCTION AFTER TERMINATION - HELD'
                     TO ER-MESSAGE
                   MOVE 8 TO ER-SEVERITY
                   PERFORM 9200-WRITE-REJECT
                   MOVE 'HELD' TO WR-STATUS(WS-A)
               ELSE
                   MOVE 'TERM' TO WR-STATUS(WS-A)
               END-IF
           END-IF
           IF WA-REG-S7(WS-K) NOT = 'Y' AND WA-REG-ADV(WS-K) NOT = 'Y'
               MOVE 'ADV-BR-001' TO ER-RULE-ID
               MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
               MOVE 'ADVISOR WITHOUT S7/S65/S66 REGISTRATION'
                 TO ER-MESSAGE
               MOVE 4 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WA-T12-ASOF(WS-K) NOT = 0
               COMPUTE WS-MONTHS = (WS-PER-YYYY * 12 + WS-PER-MM)
                 - (FUNCTION NUMVAL(WA-T12-ASOF(WS-K)(1:4)) * 12
                    + FUNCTION NUMVAL(WA-T12-ASOF(WS-K)(5:2)))
               IF WS-MONTHS > 1
                   MOVE 'ADV-BR-013' TO ER-RULE-ID
                   MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
                   MOVE 'T12 NOT ROLLED TO THE PRIOR MONTH'
                     TO ER-MESSAGE
                   MOVE 2 TO ER-SEVERITY
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-IF.
      *----------------------------------------------------------------*
      * LEG PAYOUTS FOR ONE ADVISOR                                    *
      *----------------------------------------------------------------*
       3100-LEG-PAYOUTS.
           IF WR-STATUS(WS-A) = 'HELD' OR WR-LEG-CNT(WS-A) = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WR-GI(WS-A) TO WS-G
           PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
               UNTIL WS-L > WR-LAST-LEG(WS-A)
               ADD 1 TO WS-N-LEGS
               PERFORM 3110-LEG-RATE
               PERFORM 3120-LEG-PAYOUT
               PERFORM 3130-LEG-PRODUCTION
               PERFORM 3140-LEG-CHECKS
           END-PERFORM.
       3110-LEG-RATE.
           MOVE SPACES TO WL-FLAGS(WS-L)
           MOVE WR-RATE-START(WS-A) TO WS-RATE
           EVALUATE WL-KIND(WS-L)
               WHEN 'XP'
      *> RULE ADV-BR-040 CROSS-PERIOD CLAWBACK AT THE RATE PAID
                   IF WL-ORIG-RATE(WS-L) > 0
                       MOVE WL-ORIG-RATE(WS-L) TO WS-RATE
                   END-IF
                   MOVE 'X' TO WL-FLAGS(WS-L)(1:1)
                   ADD 1 TO WS-N-XPER
               WHEN 'SC'
                   ADD 1 TO WS-N-SAMECLAW
               WHEN OTHER
                   PERFORM 3115-SMALL-AND-HAIRCUT
           END-EVALUATE
           MOVE WS-RATE TO WL-RATE(WS-L).
      *> RULES ADV-BR-016 DEEP DISCOUNT, ADV-BR-017 SMALL TICKET
       3115-SMALL-AND-HAIRCUT.
           MOVE WL-COMM(WS-L) TO WS-ABS
           IF WS-ABS < 0
               COMPUTE WS-ABS = WS-ABS * -1
           END-IF
           IF WL-KIND(WS-L) = 'CO' AND
              WS-ABS < WG-SMALL-LIMIT(WS-G) AND WS-ABS > 0
               MOVE WG-SMALL-RATE(WS-G) TO WS-RATE
               MOVE 'S' TO WL-FLAGS(WS-L)(2:1)
               ADD 1 TO WR-SMALL-CNT(WS-A)
               ADD 1 TO WS-N-SMALL
               EXIT PARAGRAPH
           END-IF
           MOVE WL-DISC(WS-L) TO WS-ABS
           IF WS-ABS < 0
               COMPUTE WS-ABS = WS-ABS * -1
           END-IF
           IF WS-ABS > 0
               COMPUTE WS-AMT = WL-COMM(WS-L) + WL-DISC(WS-L)
               IF WS-AMT < 0
                   COMPUTE WS-AMT = WS-AMT * -1
               END-IF
               IF WS-AMT > 0
                   COMPUTE WS-DISC-PCT ROUNDED = WS-ABS * 100 / WS-AMT
                   IF WS-DISC-PCT > WG-HAIRCUT-PCT(WS-G)
                       SUBTRACT WG-HAIRCUT(WS-G) FROM WS-RATE
                       MOVE 'H' TO WL-FLAGS(WS-L)(3:1)
                       ADD 1 TO WR-HAIRCUT-CNT(WS-A)
                       ADD 1 TO WS-N-HAIRCUT
                   END-IF
               END-IF
           END-IF.
      *> RULE ADV-BR-023 ROUND-HALF-UP PER LEG
       3120-LEG-PAYOUT.
           COMPUTE WL-PAYOUT(WS-L) ROUNDED =
               WL-CREDIT(WS-L) * WL-RATE(WS-L)
           EVALUATE WL-KIND(WS-L)
               WHEN 'FE'
                   ADD WL-PAYOUT(WS-L) TO WR-PAY-FEE(WS-A)
               WHEN 'TR'
                   ADD WL-PAYOUT(WS-L) TO WR-PAY-TRAIL(WS-A)
               WHEN 'SC'
                   ADD WL-PAYOUT(WS-L) TO WR-PAY-CLAW(WS-A)
               WHEN 'XP'
                   ADD WL-PAYOUT(WS-L) TO WR-PAY-XPER(WS-A)
               WHEN OTHER
                   ADD WL-PAYOUT(WS-L) TO WR-PAY-COMM(WS-A)
           END-EVALUATE.
       3130-LEG-PRODUCTION.
           EVALUATE WL-KIND(WS-L)
               WHEN 'FE'
                   ADD WL-CREDIT(WS-L) TO WR-PROD-FEE(WS-A)
               WHEN 'TR'
                   ADD WL-CREDIT(WS-L) TO WR-PROD-TRAIL(WS-A)
               WHEN 'SC'
                   ADD WL-CREDIT(WS-L) TO WR-PROD-CLAW(WS-A)
               WHEN 'XP'
                   ADD WL-CREDIT(WS-L) TO WR-PROD-XPER(WS-A)
               WHEN OTHER
                   ADD WL-CREDIT(WS-L) TO WR-PROD-COMM(WS-A)
           END-EVALUATE.
       3140-LEG-CHECKS.
           IF WL-STATUS(WS-L) = 'L'
               ADD 1 TO WR-UNACCR-CNT(WS-A)
               MOVE 'HELD' TO WR-STATUS(WS-A)
           END-IF
           IF WL-PCT(WS-L) <= 0 OR WL-PCT(WS-L) > 100
               MOVE 'ADV-BR-002' TO ER-RULE-ID
               MOVE WL-TRADE(WS-L) TO ER-RECORD-KEY
               MOVE 'LEG SPLIT PERCENT OUTSIDE 0-100' TO ER-MESSAGE
               MOVE 4 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WL-KIND(WS-L) = 'CO' AND WL-CREDIT(WS-L) < 0
               MOVE 'ADV-BR-010' TO ER-RULE-ID
               MOVE WL-TRADE(WS-L) TO ER-RECORD-KEY
               MOVE 'NEGATIVE COMMISSION CREDIT NOT A CLAWBACK'
                 TO ER-MESSAGE
               MOVE 4 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WL-KIND(WS-L) = 'XP' AND WL-ORIG-TRADE(WS-L) = SPACES
               MOVE 'ADV-BR-040' TO ER-RULE-ID
               MOVE WL-TRADE(WS-L) TO ER-RECORD-KEY
               MOVE 'CROSS-PERIOD CLAWBACK WITHOUT ORIGINAL TRADE'
                 TO ER-MESSAGE
               MOVE 4 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF WL-STORED-PAY(WS-L) NOT = 0
               ADD WL-STORED-PAY(WS-L) TO WR-ACCRUED(WS-A)
           END-IF.
      *----------------------------------------------------------------*
      * TIER CROSSING WITHIN THE MONTH (ADV-BR-022), INCREMENTAL AND   *
      * NON-RETROACTIVE. LEGS ARE IN DATE ORDER. THE CUMULATIVE MONTH  *
      * PRODUCTION (COMMISSION, FEE, TRAIL AND SAME-PERIOD CLAWBACKS;  *
      * SMALL-TICKET LEGS COUNT TO PRODUCTION) IS TRACKED BEFORE AND   *
      * AFTER EACH LEG. WHEN T12 + CUMULATIVE CROSSES A FLOOR, THE     *
      * PART OF THE LEG ABOVE THE FLOOR EARNS THE RATE STEP BETWEEN    *
      * THE TIERS, UNLESS THE LEG IS PAID AT THE SMALL-TICKET FLAT     *
      * RATE. A CLAWBACK THAT PULLS THE CUMULATIVE BACK BELOW A FLOOR  *
      * REVERSES THE UPLIFT ON THE PART THAT FELL BACK.                *
      *----------------------------------------------------------------*
       3400-TIER-CROSSING.
           IF WR-STATUS(WS-A) = 'HELD' OR WR-LEG-CNT(WS-A) = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WR-GI(WS-A) TO WS-G
           MOVE 0 TO WS-CUM
           PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
               UNTIL WS-L > WR-LAST-LEG(WS-A)
               IF WL-KIND(WS-L) NOT = 'XP'
                   MOVE WS-CUM TO WS-BEFORE
                   ADD WL-CREDIT(WS-L) TO WS-CUM
                   MOVE WS-CUM TO WS-AFTER
                   PERFORM 3410-LEG-UPLIFT
               END-IF
           END-PERFORM
           PERFORM 3430-TIER-END-RATE
           IF WR-TIER-ADJ(WS-A) NOT = 0
               ADD 1 TO WS-N-CROSS
           END-IF.
       3410-LEG-UPLIFT.
           COMPUTE WS-BEFORE = WR-T12(WS-A) + WS-BEFORE
           COMPUTE WS-AFTER  = WR-T12(WS-A) + WS-AFTER
           MOVE WR-RATE-START(WS-A) TO WL-TIER-BEFORE(WS-L)
           MOVE WR-RATE-START(WS-A) TO WL-TIER-AFTER(WS-L)
           MOVE 0 TO WL-UPLIFT(WS-L)
           IF WL-FLAGS(WS-L)(2:1) = 'S'
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 2 BY 1
               UNTIL WS-I > WG-TIER-CNT(WS-G)
               COMPUTE WS-STEP =
                   WG-RATE(WS-G, WS-I) - WG-RATE(WS-G, WS-I - 1)
               IF WR-LOS-ADJ(WS-A) > 0 AND
                  WG-RATE(WS-G, WS-I) + WR-LOS-ADJ(WS-A) > 0.46
                   COMPUTE WS-STEP = 0.46 - WG-RATE(WS-G, WS-I - 1)
                       - WR-LOS-ADJ(WS-A)
                   IF WS-STEP < 0
                       MOVE 0 TO WS-STEP
                   END-IF
               END-IF
      *        FLOORS AT OR BELOW T12 AT MONTH START ARE ALREADY IN
      *        THE START RATE; ONLY HIGHER FLOORS CAN BE CROSSED
               IF WG-FLOOR(WS-G, WS-I) > WR-T12(WS-A)
                 IF WS-AFTER > WS-BEFORE
                   PERFORM 3415-UPWARD-CROSS
               ELSE
                   PERFORM 3416-DOWNWARD-CROSS
                 END-IF
               END-IF
           END-PERFORM
           IF WL-UPLIFT(WS-L) NOT = 0
               MOVE 'T' TO WL-FLAGS(WS-L)(4:1)
           END-IF
           ADD WL-UPLIFT(WS-L) TO WR-TIER-ADJ(WS-A).
       3415-UPWARD-CROSS.
           IF WS-AFTER > WG-FLOOR(WS-G, WS-I)
               IF WS-BEFORE >= WG-FLOOR(WS-G, WS-I)
                   COMPUTE WS-ABOVE = WS-AFTER - WS-BEFORE
               ELSE
                   COMPUTE WS-ABOVE = WS-AFTER - WG-FLOOR(WS-G, WS-I)
                   ADD 1 TO WR-CROSS-CNT(WS-A)
               END-IF
               IF WS-BEFORE >= WG-FLOOR(WS-G, WS-I) AND
                  WS-I = WG-TIER-CNT(WS-G)
                   CONTINUE
               END-IF
               COMPUTE WS-RAW ROUNDED = WS-ABOVE * WS-STEP
               ADD WS-RAW TO WL-UPLIFT(WS-L)
               MOVE WG-RATE(WS-G, WS-I) TO WL-TIER-AFTER(WS-L)
           END-IF
           IF WS-BEFORE >= WG-FLOOR(WS-G, WS-I)
               MOVE WG-RATE(WS-G, WS-I) TO WL-TIER-BEFORE(WS-L)
           END-IF.
       3416-DOWNWARD-CROSS.
           IF WS-BEFORE > WG-FLOOR(WS-G, WS-I)
               IF WS-AFTER >= WG-FLOOR(WS-G, WS-I)
                   COMPUTE WS-ABOVE = WS-BEFORE - WS-AFTER
               ELSE
                   COMPUTE WS-ABOVE = WS-BEFORE - WG-FLOOR(WS-G, WS-I)
               END-IF
               COMPUTE WS-RAW ROUNDED = WS-ABOVE * WS-STEP
               SUBTRACT WS-RAW FROM WL-UPLIFT(WS-L)
           END-IF.
       3430-TIER-END-RATE.
           COMPUTE WS-AFTER = WR-T12(WS-A) + WS-CUM
           MOVE WR-RATE-START(WS-A) TO WR-RATE-END(WS-A)
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WG-TIER-CNT(WS-G)
               IF WS-AFTER >= WG-FLOOR(WS-G, WS-I)
                   COMPUTE WR-RATE-END(WS-A) =
                       WG-RATE(WS-G, WS-I) + WR-LOS-ADJ(WS-A)
               END-IF
           END-PERFORM
           IF WR-RATE-END(WS-A) > 0.46
               MOVE 0.46 TO WR-RATE-END(WS-A)
           END-IF.
      *> RULE ADV-BR-053 GUARANTEE: GRID-RATED PRODUCTION PAID AT NOT
      *  LESS THAN THE GUARANTEE RATE. SMALL-TICKET LEGS KEEP THEIR
      *  FLAT RATE. THE TOP-UP IS THE DIFFERENCE, NEVER NEGATIVE.
       3500-GUARANTEE.
           IF WR-STATUS(WS-A) = 'HELD' OR WR-GUARANTEE(WS-A) NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE WR-GI(WS-A) TO WS-G
           IF WR-RATE-START(WS-A) >= WG-GUAR-RATE(WS-G)
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-AMT
           PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
               UNTIL WS-L > WR-LAST-LEG(WS-A)
               IF WL-FLAGS(WS-L)(2:1) NOT = 'S' AND
                  WL-KIND(WS-L) NOT = 'XP'
                   COMPUTE WS-RAW ROUNDED = WL-CREDIT(WS-L)
                       * (WG-GUAR-RATE(WS-G) - WL-RATE(WS-L))
                   ADD WS-RAW TO WS-AMT
               END-IF
           END-PERFORM
           IF WS-AMT > 0
               MOVE WS-AMT TO WR-GUAR-ADJ(WS-A)
               ADD 1 TO WS-N-GUAR
           END-IF.
      *> RULE ADV-BR-030 GROWTH BONUS AT YEAR END (DECEMBER COMP
      *  MONTH OR PARM BONUS). NET NEW ASSETS ARE CARRIED IN THE
      *  ADVISOR MASTER MONTH-TO-DATE FIELD ONLY WHEN SUPPLIED BY
      *  THE GROWTH FEED; WITHOUT IT NO BONUS IS COMPUTED.
       3600-GROWTH-BONUS.
           MOVE 0 TO WR-BONUS(WS-A).
       3700-GROSS-AND-DEFERRAL.
           IF WR-STATUS(WS-A) = 'HELD'
               EXIT PARAGRAPH
           END-IF
           COMPUTE WR-PROD-NET(WS-A) = WR-PROD-COMM(WS-A)
               + WR-PROD-FEE(WS-A) + WR-PROD-TRAIL(WS-A)
               + WR-PROD-CLAW(WS-A)
           COMPUTE WR-GROSS(WS-A) = WR-PAY-COMM(WS-A)
               + WR-PAY-FEE(WS-A) + WR-PAY-TRAIL(WS-A)
               + WR-PAY-CLAW(WS-A) + WR-PAY-XPER(WS-A)
               + WR-TIER-ADJ(WS-A) + WR-GUAR-ADJ(WS-A)
               + WR-BONUS(WS-A)
           MOVE WR-GI(WS-A) TO WS-G
      *> RULE ADV-BR-050 10% OF THE PAYOUT ABOVE THE THRESHOLD
           MOVE 0 TO WR-DEFERRED(WS-A)
           IF WR-GROSS(WS-A) > WG-DEFER-THOLD(WS-G)
               COMPUTE WR-DEFERRED(WS-A) ROUNDED =
                   (WR-GROSS(WS-A) - WG-DEFER-THOLD(WS-G))
                   * WG-DEFER-PCT(WS-G)
               ADD 1 TO WS-N-DEFER
           END-IF.
      *> RULE ADV-BR-051 FORGIVABLE NOTE: EQUAL MONTHLY PARTS; THE
      *  LAST PART TAKES THE ROUNDING RESIDUAL. A TERMINATED ADVISOR
      *  OWES THE UNFORGIVEN BALANCE.
       3800-NOTES.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NOTE-N
               IF WN-ADV(WS-I) = WR-ADV(WS-A)
                   PERFORM 3810-NOTE-ONE
               END-IF
           END-PERFORM.
       3810-NOTE-ONE.
           IF WN-TERM(WS-I) = 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WN-MONTHLY(WS-I) ROUNDED =
               WN-PRINCIPAL(WS-I) / WN-TERM(WS-I)
           IF WN-STATUS(WS-I) = 'T'
               COMPUTE WN-DUE(WS-I) =
                   WN-PRINCIPAL(WS-I) - WN-FORG-AMT(WS-I)
               ADD WN-DUE(WS-I) TO WR-NOTE-DUE(WS-A)
               EXIT PARAGRAPH
           END-IF
           IF WN-STATUS(WS-I) NOT = 'A'
               EXIT PARAGRAPH
           END-IF
           IF WN-START(WS-I) > WS-PERIOD
               EXIT PARAGRAPH
           END-IF
           IF WN-FORG-CNT(WS-I) >= WN-TERM(WS-I)
               EXIT PARAGRAPH
           END-IF
           IF WR-AI(WS-A) > 0
               IF WA-TERM(WR-AI(WS-A)) NOT = 0 AND
                  WA-TERM(WR-AI(WS-A))(1:6) <= WS-PERIOD
                   COMPUTE WN-DUE(WS-I) =
                       WN-PRINCIPAL(WS-I) - WN-FORG-AMT(WS-I)
                   ADD WN-DUE(WS-I) TO WR-NOTE-DUE(WS-A)
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF WN-FORG-CNT(WS-I) + 1 = WN-TERM(WS-I)
               COMPUTE WS-AMT =
                   WN-PRINCIPAL(WS-I) - WN-FORG-AMT(WS-I)
           ELSE
               MOVE WN-MONTHLY(WS-I) TO WS-AMT
               IF WS-AMT > WN-BALANCE(WS-I) AND WN-BALANCE(WS-I) > 0
                   MOVE WN-BALANCE(WS-I) TO WS-AMT
               END-IF
           END-IF
           ADD WS-AMT TO WR-NOTE-FORG(WS-A)
           ADD 1 TO WS-N-NOTE.
      *----------------------------------------------------------------*
      * SUNSET AGREEMENTS (ADV-BR-052): THE RETIRING ADVISOR RECEIVES  *
      * 50% / 30% / 15% OF THE SUCCESSOR'S PAYOUT ON THE TRANSITIONED  *
      * ACCOUNTS IN AGREEMENT YEARS 1 / 2 / 3. BASE = SUCCESSOR LEG    *
      * PAYOUTS + LEG UPLIFTS ON TRADES OF THOSE ACCOUNTS.             *
      *----------------------------------------------------------------*
       4000-SUNSET.
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-SUNS-N
               IF WS-SS-STATUS(WS-S) = 'A'
                   PERFORM 4010-SUNSET-ONE
               END-IF
           END-PERFORM.
       4010-SUNSET-ONE.
           COMPUTE WS-MONTHS =
               (WS-PER-YYYY * 12 + WS-PER-MM)
             - (FUNCTION NUMVAL(WS-SS-START(WS-S)(1:4)) * 12
                + FUNCTION NUMVAL(WS-SS-START(WS-S)(5:2)))
           IF WS-MONTHS < 0
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-YEAR = WS-MONTHS / 12 + 1
           MOVE WS-YEAR TO WS-SS-YEAR(WS-S)
           EVALUATE WS-YEAR
               WHEN 1
                   MOVE 0.50 TO WS-CALC-SS-PCT
               WHEN 2
                   MOVE 0.30 TO WS-CALC-SS-PCT
               WHEN 3
                   MOVE 0.15 TO WS-CALC-SS-PCT
               WHEN OTHER
                   MOVE 0 TO WS-CALC-SS-PCT
           END-EVALUATE
           MOVE WS-CALC-SS-PCT TO WS-SS-PCT(WS-S)
           IF WS-CALC-SS-PCT = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WS-SS-SUC(WS-S) TO WS-SW-ADV
           PERFORM 2030-FIND-RESULT
           IF WS-FOUND = 0
               EXIT PARAGRAPH
           END-IF
           MOVE WS-FOUND TO WS-A
           IF WR-STATUS(WS-A) = 'HELD'
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-SS-BASE(WS-S)
           IF WR-LEG-CNT(WS-A) > 0
               PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
                   UNTIL WS-L > WR-LAST-LEG(WS-A)
                   PERFORM 4020-LEG-IN-SUNSET
                   IF WS-SWAPPED = 'Y'
                       ADD WL-PAYOUT(WS-L) WL-UPLIFT(WS-L)
                         TO WS-SS-BASE(WS-S)
                   END-IF
               END-PERFORM
           END-IF
           COMPUTE WS-SS-SHARE(WS-S) ROUNDED =
               WS-SS-BASE(WS-S) * WS-CALC-SS-PCT
           IF WS-SS-SHARE(WS-S) = 0
               EXIT PARAGRAPH
           END-IF
           ADD WS-SS-SHARE(WS-S) TO WR-SUNSET-OUT(WS-A)
           MOVE WS-SS-RET(WS-S) TO WS-SW-ADV
           PERFORM 2030-FIND-RESULT
           IF WS-FOUND = 0
               PERFORM 2110-ENSURE-RESULT
               PERFORM 2030-FIND-RESULT
               IF WS-FOUND > 0
                   MOVE WS-FOUND TO WS-K
                   PERFORM 4030-RETIRING-PROFILE
               END-IF
           END-IF
           IF WS-FOUND > 0
               ADD WS-SS-SHARE(WS-S) TO WR-SUNSET-IN(WS-FOUND)
           END-IF
           ADD 1 TO WS-N-SUNSET.
       4020-LEG-IN-SUNSET.
           MOVE 'N' TO WS-SWAPPED
           MOVE SPACES TO WS-SW-LEG
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-TRD-N
               IF WT-ID(WS-K) = WL-TRADE(WS-L) OR
                  (WL-ORIG-TRADE(WS-L) NOT = SPACES AND
                   WT-ID(WS-K) = WL-ORIG-TRADE(WS-L))
                   MOVE WT-ACCT(WS-K) TO WS-SW-LEG(1:10)
               END-IF
           END-PERFORM
           IF WS-SW-LEG(1:10) = SPACES
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-SS-CNT(WS-S) OR WS-I > 20
               IF WS-SS-ACCT(WS-S, WS-I) = WS-SW-LEG(1:10)
                   MOVE 'Y' TO WS-SWAPPED
               END-IF
           END-PERFORM.
       4030-RETIRING-PROFILE.
           IF WR-AI(WS-K) > 0
               MOVE WA-BRANCH(WR-AI(WS-K)) TO WR-BRANCH(WS-K)
           END-IF.
      *----------------------------------------------------------------*
      * NET PAY: GROSS - DEFERRAL + SUNSET IN - SUNSET OUT             *
      *          - NOTE BALANCE DUE ON TERMINATION                     *
      *          - RECOVERY OF AN EARLIER RECEIVABLE (1/3 PER MONTH)   *
      * NEGATIVE -> ZERO AND THE SHORTFALL IS A RECEIVABLE (041).      *
      *----------------------------------------------------------------*
       4200-NET-AND-RECEIVABLE.
           IF WR-STATUS(WS-A) = 'HELD'
               ADD 1 TO WS-N-HELD
               EXIT PARAGRAPH
           END-IF
           PERFORM 4210-PRIOR-RECEIVABLE
           COMPUTE WS-AMT = WR-GROSS(WS-A) - WR-DEFERRED(WS-A)
               + WR-SUNSET-IN(WS-A) - WR-SUNSET-OUT(WS-A)
               - WR-NOTE-DUE(WS-A) - WR-RECV-RECOVER(WS-A)
           IF WS-AMT < 0
               MOVE 0 TO WR-NET(WS-A)
               COMPUTE WR-RECEIVABLE(WS-A) = WS-AMT * -1
               ADD 1 TO WS-N-RECV
           ELSE
               MOVE WS-AMT TO WR-NET(WS-A)
               MOVE 0 TO WR-RECEIVABLE(WS-A)
           END-IF
           COMPUTE WR-TAXABLE(WS-A) = WR-NET(WS-A) + WR-DEFERRED(WS-A)
               + WR-NOTE-FORG(WS-A)
           IF WR-NET(WS-A) = 0 AND WR-RECEIVABLE(WS-A) = 0
               ADD 1 TO WS-N-ZERO
           END-IF
           ADD 1 TO WS-N-PAID
           PERFORM 4230-FOOTING.
      * PRIOR MONTHS' RECEIVABLES ON THE STORED PAYOUT ARE RECOVERED
      * IN UP TO THREE EQUAL INSTALMENTS
       4210-PRIOR-RECEIVABLE.
           MOVE 0 TO WR-RECV-RECOVER(WS-A)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PAY-N
               IF WP-ADV(WS-I) = WR-ADV(WS-A) AND
                  WP-PERIOD(WS-I) < WS-PERIOD AND
                  WP-RECEIVABLE(WS-I) > 0
                   COMPUTE WS-MONTHS =
                       (WS-PER-YYYY * 12 + WS-PER-MM)
                     - (FUNCTION NUMVAL(
                          WP-PERIOD(WS-I)(1:4)) * 12
                        + FUNCTION NUMVAL(WP-PERIOD(WS-I)(5:2)))
                   IF WS-MONTHS >= 1 AND WS-MONTHS <= 3
                       COMPUTE WS-RECV-INST ROUNDED =
                           WP-RECEIVABLE(WS-I) / 3
                       IF WS-MONTHS = 3
                           COMPUTE WS-RECV-INST = WP-RECEIVABLE(WS-I)
                               - 2 * WS-RECV-INST
                       END-IF
                       ADD WS-RECV-INST TO WR-RECV-RECOVER(WS-A)
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE ADV-BR-061 FOOTING CHECK
       4230-FOOTING.
           COMPUTE WS-CHECK = WR-PAY-COMM(WS-A) + WR-PAY-FEE(WS-A)
               + WR-PAY-TRAIL(WS-A) + WR-PAY-CLAW(WS-A)
               + WR-PAY-XPER(WS-A) + WR-TIER-ADJ(WS-A)
               + WR-GUAR-ADJ(WS-A) + WR-BONUS(WS-A)
           IF WS-CHECK NOT = WR-GROSS(WS-A)
               MOVE 'N' TO WR-FOOT-OK(WS-A)
           ELSE
               COMPUTE WS-CHECK = WR-GROSS(WS-A) - WR-DEFERRED(WS-A)
                   + WR-SUNSET-IN(WS-A) - WR-SUNSET-OUT(WS-A)
                   - WR-NOTE-DUE(WS-A) - WR-RECV-RECOVER(WS-A)
                   + WR-RECEIVABLE(WS-A)
               IF WS-CHECK = WR-NET(WS-A)
                   MOVE 'Y' TO WR-FOOT-OK(WS-A)
               ELSE
                   MOVE 'N' TO WR-FOOT-OK(WS-A)
               END-IF
           END-IF
           IF WR-FOOT-OK(WS-A) = 'N'
               ADD 1 TO WS-N-FOOT-BAD
               MOVE 'ADV-BR-061' TO ER-RULE-ID
               MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
               MOVE 'PAYOUT STATEMENT DOES NOT FOOT' TO ER-MESSAGE
               MOVE 8 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF.
      *----------------------------------------------------------------*
      * RECONCILIATION WITH THE STORED PAYOUT (JADVPAYC) AND WITH THE  *
      * ACCRUED LEG PAYOUTS (JADVACCR)                                 *
      *----------------------------------------------------------------*
       4400-RECONCILE.
           MOVE 'N' TO WR-STORED-FOUND(WS-A)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PAY-N
               IF WP-ADV(WS-I) = WR-ADV(WS-A) AND
                  WP-PERIOD(WS-I) = WS-PERIOD
                   MOVE 'Y' TO WR-STORED-FOUND(WS-A)
                   COMPUTE WR-STORED-NET(WS-A) =
                       WP-NET(WS-I) + WP-SUNSET(WS-I)
               END-IF
           END-PERFORM
           IF WR-STATUS(WS-A) = 'HELD'
               EXIT PARAGRAPH
           END-IF
           IF WR-STORED-FOUND(WS-A) = 'Y'
               COMPUTE WR-DIFF(WS-A) =
                   WR-NET(WS-A) - WR-STORED-NET(WS-A)
               IF WR-DIFF(WS-A) = 0
                   ADD 1 TO WS-N-RECON-MATCH
               ELSE
                   ADD 1 TO WS-N-RECON-DIFF
                   MOVE 'ADV-BR-061' TO ER-RULE-ID
                   MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
                   MOVE 'ENGINE NET DIFFERS FROM STORED PAYOUT'
                     TO ER-MESSAGE
                   MOVE 4 TO ER-SEVERITY
                   PERFORM 9200-WRITE-REJECT
               END-IF
           END-IF
           IF WR-UNACCR-CNT(WS-A) > 0
               MOVE 'ADV-BR-060' TO ER-RULE-ID
               MOVE WR-ADV(WS-A) TO ER-RECORD-KEY
               MOVE 'LEGS NOT ACCRUED BY JADVACCR - ADVISOR HELD'
                 TO ER-MESSAGE
               MOVE 8 TO ER-SEVERITY
               PERFORM 9200-WRITE-REJECT
           END-IF
           COMPUTE WR-ACCR-DIFF(WS-A) = WR-PAY-COMM(WS-A)
               + WR-PAY-FEE(WS-A) + WR-PAY-TRAIL(WS-A)
               + WR-PAY-CLAW(WS-A) + WR-PAY-XPER(WS-A)
               - WR-ACCRUED(WS-A)
           IF WR-ACCR-DIFF(WS-A) NOT = 0 AND WR-ACCRUED(WS-A) NOT = 0
               ADD 1 TO WS-N-ACCR-DIFF
           END-IF.
       4600-ACCUMULATE.
           IF WR-STATUS(WS-A) = 'HELD'
               EXIT PARAGRAPH
           END-IF
           ADD WR-PROD-NET(WS-A) TO WS-T-PROD
           COMPUTE WS-T-LEGPAY = WS-T-LEGPAY + WR-PAY-COMM(WS-A)
               + WR-PAY-FEE(WS-A) + WR-PAY-TRAIL(WS-A)
           ADD WR-PAY-CLAW(WS-A) WR-PAY-XPER(WS-A) TO WS-T-CLAW
           ADD WR-TIER-ADJ(WS-A) TO WS-T-TIER
           ADD WR-GUAR-ADJ(WS-A) TO WS-T-GUAR
           ADD WR-BONUS(WS-A) TO WS-T-BONUS
           ADD WR-GROSS(WS-A) TO WS-T-GROSS
           ADD WR-DEFERRED(WS-A) TO WS-T-DEFERRED
           ADD WR-RECEIVABLE(WS-A) TO WS-T-RECEIVABLE
           ADD WR-NOTE-FORG(WS-A) TO WS-T-NOTE
           COMPUTE WS-T-SUNSET = WS-T-SUNSET + WR-SUNSET-IN(WS-A)
               - WR-SUNSET-OUT(WS-A)
           ADD WR-NET(WS-A) TO WS-T-NET
           ADD WR-STORED-NET(WS-A) TO WS-T-STORED
           ADD WR-ACCRUED(WS-A) TO WS-T-ACCRUED
           PERFORM 4610-BRANCH-ADD.
       4610-BRANCH-ADD.
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-BR-N
               IF WB-BRANCH(WS-K) = WR-BRANCH(WS-A)
                   MOVE WS-K TO WS-FOUND
               END-IF
           END-PERFORM
           IF WS-FOUND = 0 AND WS-BR-N < 200
               ADD 1 TO WS-BR-N
               MOVE WS-BR-N TO WS-FOUND
               INITIALIZE WS-BR-E(WS-FOUND)
               MOVE WR-BRANCH(WS-A) TO WB-BRANCH(WS-FOUND)
           END-IF
           IF WS-FOUND = 0
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WB-ADVISORS(WS-FOUND)
           ADD WR-PROD-NET(WS-A) TO WB-PROD(WS-FOUND)
           ADD WR-GROSS(WS-A) TO WB-GROSS(WS-FOUND)
           ADD WR-NET(WS-A) TO WB-NET(WS-FOUND)
           ADD WR-DEFERRED(WS-A) TO WB-DEFERRED(WS-FOUND).
      *----------------------------------------------------------------*
      * OUTPUTS: PAY DATE, STATEMENTS, PAYROLL EXTRACT, GL PROPOSALS   *
      *----------------------------------------------------------------*
       0300-WRITE-OUTPUTS.
           PERFORM 5000-PAY-DATE
           PERFORM 9520-POST-HEADER
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               IF WS-RECON-ONLY NOT = 'Y'
                   PERFORM 5100-STATEMENT
               END-IF
               PERFORM 5500-PAYROLL-RECORD
               PERFORM 5700-GL-PROPOSALS
           END-PERFORM
           PERFORM 9530-POST-TRAILER
           PERFORM 5600-PAYROLL-TRAILER
           PERFORM 7700-PAYROLL-CHECK
           DISPLAY 'ADVB3800 ADVISORS ' WS-RES-N ' PAID ' WS-N-PAID
                   ' HELD ' WS-N-HELD ' STATEMENTS ' WS-N-STMT
           DISPLAY 'ADVB3800 NET ' WS-T-NET ' GROSS ' WS-T-GROSS
                   ' DEFERRED ' WS-T-DEFERRED ' RECEIVABLE '
                   WS-T-RECEIVABLE
           DISPLAY 'ADVB3800 RECON MATCH ' WS-N-RECON-MATCH
                   ' DIFF ' WS-N-RECON-DIFF ' ACCRUAL DIFF '
                   WS-N-ACCR-DIFF ' FOOTING BAD ' WS-N-FOOT-BAD.
      *> RULE ADV-BR-060 PAYMENT ON THE 15TH OR NEXT BUSINESS DAY
       5000-PAY-DATE.
           COMPUTE WS-DATE =
               FUNCTION NUMVAL(RX-BUS-DATE(1:6)) * 100 + 14
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD '  TO CL-FUNCTION
           MOVE 'NYSE'  TO CL-CALENDAR-ID
           MOVE WS-DATE TO CL-DATE-IN
           MOVE 1       TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           IF CL-OK
               MOVE CL-DATE-OUT TO WS-PAY-DATE
           ELSE
               MOVE WS-DATE TO WS-PAY-DATE
           END-IF.
      *----------------------------------------------------------------*
      * PAYOUT STATEMENT PER ADVISOR (ADV-BR-061)                      *
      *----------------------------------------------------------------*
       5100-STATEMENT.
           PERFORM 5110-STMT-PAGE
           MOVE SPACES TO WS-LINE
           MOVE WR-ADV(WS-A) TO WS-LINE(2:8)
           IF WR-AI(WS-A) > 0
               MOVE WA-NAME(WR-AI(WS-A)) TO WS-LINE(11:40)
           ELSE
               MOVE 'ADVISOR NOT ON MASTER' TO WS-LINE(11:40)
           END-IF
           MOVE 'BRANCH' TO WS-LINE(53:6)
           MOVE WR-BRANCH(WS-A) TO WS-LINE(60:6)
           MOVE 'STATUS' TO WS-LINE(68:6)
           MOVE WR-STATUS(WS-A) TO WS-LINE(75:4)
           MOVE 'COMP MONTH' TO WS-LINE(82:10)
           MOVE WS-PERIOD TO WS-LINE(93:6)
           MOVE 'PAY DATE' TO WS-LINE(101:8)
           MOVE WS-PAY-DATE TO WS-LINE(110:8)
           PERFORM 5120-PUT-STMT
           IF WR-STATUS(WS-A) = 'HELD'
               MOVE ' ADVISOR HELD - NO PAYOUT CALCULATED (SEE REJECTS)'
                 TO WS-LINE
               PERFORM 5120-PUT-STMT
               ADD 1 TO WS-N-STMT
               EXIT PARAGRAPH
           END-IF
           PERFORM 5130-STMT-RATES
           PERFORM 5200-STMT-LEGS
           PERFORM 5300-STMT-SUMMARY
           ADD 1 TO WS-N-STMT.
       5110-STMT-PAGE.
           ADD 1 TO WS-ST-PAGE
           MOVE SPACES TO WS-LINE
           MOVE '1' TO WS-LINE(1:1)
           MOVE 'TERRAFORTUNA WEALTHCORE' TO WS-LINE(2:23)
           MOVE 'ADV MONTH-END ADVISOR PAYOUT STATEMENT'
             TO WS-LINE(30:38)
           MOVE 'PAGE' TO WS-LINE(118:4)
           MOVE WS-ST-PAGE TO WS-E-CNT6
           MOVE WS-E-CNT6 TO WS-LINE(123:6)
           WRITE STMT-REC FROM WS-LINE
           MOVE SPACES TO WS-LINE
           STRING ' BUSINESS DATE ' RX-BUS-DATE '  RUN ' RX-RUN-ID
               DELIMITED BY SIZE INTO WS-LINE
           WRITE STMT-REC FROM WS-LINE
           MOVE ALL '-' TO WS-LINE(2:131)
           WRITE STMT-REC FROM WS-LINE
           MOVE 3 TO WS-ST-LINES.
       5120-PUT-STMT.
           IF WS-ST-LINES > 58
               PERFORM 5110-STMT-PAGE
           END-IF
           WRITE STMT-REC FROM WS-LINE
           ADD 1 TO WS-ST-LINES.
       5130-STMT-RATES.
           MOVE SPACES TO WS-LINE
           MOVE 'T12 AT MONTH START' TO WS-LINE(4:18)
           MOVE WR-T12-MASTER(WS-A) TO WS-E-AMT
           MOVE WS-E-AMT TO WS-LINE(30:18)
           IF WR-T12-ANNUAL(WS-A) = 'Y'
               MOVE 'ANNUALISED T12' TO WS-LINE(52:14)
               MOVE WR-T12(WS-A) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-LINE(68:18)
               MOVE 'MONTHS' TO WS-LINE(88:6)
               MOVE WR-T12-MONTHS(WS-A) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-LINE(95:6)
           END-IF
           PERFORM 5120-PUT-STMT
           MOVE SPACES TO WS-LINE
           MOVE 'GRID' TO WS-LINE(4:4)
           IF WR-GI(WS-A) > 0
               MOVE WG-ID(WR-GI(WS-A)) TO WS-LINE(10:10)
           END-IF
           MOVE 'START RATE' TO WS-LINE(22:10)
           MOVE WR-RATE-START(WS-A) TO WS-E-RATE
           MOVE WS-E-RATE TO WS-LINE(33:6)
           MOVE 'END RATE' TO WS-LINE(42:8)
           MOVE WR-RATE-END(WS-A) TO WS-E-RATE
           MOVE WS-E-RATE TO WS-LINE(51:6)
           IF WR-LOS-ADJ(WS-A) > 0
               MOVE 'SERVICE +' TO WS-LINE(60:9)
               MOVE WR-LOS-ADJ(WS-A) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-LINE(69:6)
           END-IF
           IF WR-GUARANTEE(WS-A) = 'Y'
               MOVE 'GUARANTEE GRID' TO WS-LINE(78:14)
           END-IF
           PERFORM 5120-PUT-STMT.
       5200-STMT-LEGS.
           IF WR-LEG-CNT(WS-A) = 0
               MOVE ' NO PRODUCTION LEGS IN THE COMPENSATION MONTH'
                 TO WS-LINE
               PERFORM 5120-PUT-STMT
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-LINE
           PERFORM 5120-PUT-STMT
           MOVE SPACES TO WS-LINE
           STRING '  DATE     TRADE ID             K  RL'
                  '  SPLIT%        CREDIT    RATE'
                  '        PAYOUT      UPLIFT FLAGS ST'
                  DELIMITED BY SIZE INTO WS-LINE
           PERFORM 5120-PUT-STMT
           PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
               UNTIL WS-L > WR-LAST-LEG(WS-A)
               MOVE SPACES TO WS-LINE
               MOVE WL-DATE(WS-L) TO WS-LINE(3:8)
               MOVE WL-TRADE(WS-L) TO WS-LINE(12:20)
               MOVE WL-KIND(WS-L) TO WS-LINE(33:2)
               MOVE WL-ROLE(WS-L) TO WS-LINE(37:1)
               MOVE WL-PCT(WS-L) TO WS-E-PCT
               MOVE WS-E-PCT TO WS-LINE(39:8)
               MOVE WL-CREDIT(WS-L) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-LINE(48:14)
               MOVE WL-RATE(WS-L) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-LINE(64:6)
               MOVE WL-PAYOUT(WS-L) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-LINE(71:14)
               MOVE WL-UPLIFT(WS-L) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-LINE(86:14)
               MOVE WL-FLAGS(WS-L) TO WS-LINE(102:6)
               MOVE WL-STATUS(WS-L) TO WS-LINE(110:1)
               PERFORM 5120-PUT-STMT
           END-PERFORM
           MOVE ' FLAGS: X CROSS-PERIOD CLAWBACK  S SMALL TICKET'
             TO WS-LINE
           PERFORM 5120-PUT-STMT
           MOVE '        H DEEP-DISCOUNT HAIRCUT  T TIER CROSSING'
             TO WS-LINE
           PERFORM 5120-PUT-STMT.
       5300-STMT-SUMMARY.
           MOVE SPACES TO WS-LINE
           PERFORM 5120-PUT-STMT
           MOVE 'PRODUCTION BY SOURCE' TO WS-LBL
           PERFORM 5310-SUM-HEAD
           MOVE 'COMMISSION PRODUCTION' TO WS-LBL
           MOVE WR-PROD-COMM(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'FEE-BASED PRODUCTION' TO WS-LBL
           MOVE WR-PROD-FEE(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'TRAIL PRODUCTION' TO WS-LBL
           MOVE WR-PROD-TRAIL(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'SAME-PERIOD CLAWBACKS' TO WS-LBL
           MOVE WR-PROD-CLAW(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'NET PRODUCTION' TO WS-LBL
           MOVE WR-PROD-NET(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'CROSS-PERIOD CLAWBACK PRODUCTION' TO WS-LBL
           MOVE WR-PROD-XPER(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE SPACES TO WS-LINE
           PERFORM 5120-PUT-STMT
           MOVE 'PAYOUT' TO WS-LBL
           PERFORM 5310-SUM-HEAD
           MOVE 'COMMISSION LEG PAYOUT' TO WS-LBL
           MOVE WR-PAY-COMM(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'FEE-BASED LEG PAYOUT' TO WS-LBL
           MOVE WR-PAY-FEE(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'TRAIL LEG PAYOUT' TO WS-LBL
           MOVE WR-PAY-TRAIL(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'SAME-PERIOD CLAWBACK PAYOUT' TO WS-LBL
           MOVE WR-PAY-CLAW(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'CROSS-PERIOD CLAWBACK AT ORIGINAL RATE' TO WS-LBL
           MOVE WR-PAY-XPER(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'TIER CROSSING UPLIFT' TO WS-LBL
           MOVE WR-TIER-ADJ(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'GUARANTEE TOP-UP' TO WS-LBL
           MOVE WR-GUAR-ADJ(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'GROWTH BONUS' TO WS-LBL
           MOVE WR-BONUS(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'GROSS PAYOUT' TO WS-LBL
           MOVE WR-GROSS(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'DEFERRED COMPENSATION' TO WS-LBL
           COMPUTE WS-AMT = WR-DEFERRED(WS-A) * -1
           PERFORM 5320-SUM-LINE
           MOVE 'SUNSET SHARE RECEIVED' TO WS-LBL
           MOVE WR-SUNSET-IN(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'SUNSET SHARE PAID TO RETIRING ADVISOR' TO WS-LBL
           COMPUTE WS-AMT = WR-SUNSET-OUT(WS-A) * -1
           PERFORM 5320-SUM-LINE
           MOVE 'NOTE BALANCE DUE ON TERMINATION' TO WS-LBL
           COMPUTE WS-AMT = WR-NOTE-DUE(WS-A) * -1
           PERFORM 5320-SUM-LINE
           MOVE 'RECOVERY OF PRIOR RECEIVABLE' TO WS-LBL
           COMPUTE WS-AMT = WR-RECV-RECOVER(WS-A) * -1
           PERFORM 5320-SUM-LINE
           MOVE 'ADVISOR RECEIVABLE CARRIED FORWARD' TO WS-LBL
           MOVE WR-RECEIVABLE(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'NET PAY' TO WS-LBL
           MOVE WR-NET(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'NOTE FORGIVENESS (TAXABLE, NOT PAID)' TO WS-LBL
           MOVE WR-NOTE-FORG(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE 'TAXABLE COMPENSATION' TO WS-LBL
           MOVE WR-TAXABLE(WS-A) TO WS-AMT
           PERFORM 5320-SUM-LINE
           MOVE SPACES TO WS-LINE
           IF WR-FOOT-OK(WS-A) = 'Y'
               MOVE ' FOOTING OK' TO WS-LINE
           ELSE
               MOVE ' FOOTING ERROR' TO WS-LINE
           END-IF
           IF WR-STORED-FOUND(WS-A) = 'Y'
               MOVE 'STORED PAYOUT NET' TO WS-LINE(20:17)
               MOVE WR-STORED-NET(WS-A) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-LINE(40:18)
               MOVE 'DIFFERENCE' TO WS-LINE(62:10)
               MOVE WR-DIFF(WS-A) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-LINE(74:18)
           ELSE
               MOVE 'NO STORED PAYOUT FOR THE MONTH' TO WS-LINE(20:30)
           END-IF
           PERFORM 5120-PUT-STMT.
       5310-SUM-HEAD.
           MOVE SPACES TO WS-LINE
           MOVE WS-LBL TO WS-LINE(4:44)
           PERFORM 5120-PUT-STMT.
       5320-SUM-LINE.
           MOVE SPACES TO WS-LINE
           MOVE WS-LBL TO WS-LINE(6:44)
           MOVE WS-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO WS-LINE(52:18)
           PERFORM 5120-PUT-STMT.
       5500-PAYROLL-RECORD.
           IF WS-A = 1
               INITIALIZE WS-PAYROLL-REC
               MOVE 'PRH' TO PY-REC-TYPE
               MOVE WS-PERIOD TO PY-PERIOD
               MOVE WS-PAY-DATE TO PY-PAY-DATE
               MOVE RX-RUN-ID TO PY-RUN-ID
               WRITE PAYR-REC FROM WS-PAYROLL-REC
           END-IF
           IF WR-STATUS(WS-A) = 'HELD'
               EXIT PARAGRAPH
           END-IF
           INITIALIZE WS-PAYROLL-REC
           MOVE 'PRD' TO PY-REC-TYPE
           MOVE WR-ADV(WS-A) TO PY-ADVISOR-ID
           MOVE WR-BRANCH(WS-A) TO PY-BRANCH
           MOVE WS-PERIOD TO PY-PERIOD
           MOVE WS-PAY-DATE TO PY-PAY-DATE
           MOVE WR-NET(WS-A) TO PY-NET
           MOVE WR-DEFERRED(WS-A) TO PY-DEFERRED
           MOVE WR-NOTE-FORG(WS-A) TO PY-NOTE-FORG
           MOVE WR-RECEIVABLE(WS-A) TO PY-RECEIVABLE
           MOVE WR-TAXABLE(WS-A) TO PY-TAXABLE
           MOVE WR-STATUS(WS-A) TO PY-STATUS
           MOVE RX-RUN-ID TO PY-RUN-ID
           WRITE PAYR-REC FROM WS-PAYROLL-REC
           ADD 1 TO WS-N-PAYROLL
           ADD WR-NET(WS-A) TO WS-PR-NET
           ADD WR-TAXABLE(WS-A) TO WS-PR-TAX.
       5600-PAYROLL-TRAILER.
           IF WS-RES-N = 0
               INITIALIZE WS-PAYROLL-REC
               MOVE 'PRH' TO PY-REC-TYPE
               MOVE WS-PERIOD TO PY-PERIOD
               MOVE WS-PAY-DATE TO PY-PAY-DATE
               MOVE RX-RUN-ID TO PY-RUN-ID
               WRITE PAYR-REC FROM WS-PAYROLL-REC
           END-IF
           INITIALIZE WS-PAYROLL-REC
           MOVE 'PRT' TO PY-REC-TYPE
           MOVE WS-PERIOD TO PY-PERIOD
           MOVE WS-PAY-DATE TO PY-PAY-DATE
           MOVE WS-PR-NET TO PY-NET
           MOVE WS-PR-TAX TO PY-TAXABLE
           MOVE WS-N-PAYROLL TO PY-BRANCH
           MOVE RX-RUN-ID TO PY-RUN-ID
           WRITE PAYR-REC FROM WS-PAYROLL-REC.
      *----------------------------------------------------------------*
      * GL PROPOSALS (SEPARATE GDG, NOT THE GLX INPUT):                *
      *   NET PAY        DR 2400-00 ACCRUED COMP / CR PAYROLL          *
      *   DEFERRAL       RECLASS TO DEFERRED COMP LIABILITY            *
      *   RECEIVABLE     DR 1270-00 ADVISOR RECEIVABLE                 *
      * AMOUNTS ARE CARRIED IN GP-AMT-NET; THE PROPOSAL KIND IS IN     *
      * GP-SOURCE-REF.                                                 *
      *----------------------------------------------------------------*
       5700-GL-PROPOSALS.
           IF WR-STATUS(WS-A) = 'HELD'
               EXIT PARAGRAPH
           END-IF
           IF WR-NET(WS-A) NOT = 0
               MOVE 'ADVPAY  ' TO WS-GL-KIND
               MOVE WR-NET(WS-A) TO WS-AMT
               PERFORM 5710-GL-ONE
           END-IF
           IF WR-DEFERRED(WS-A) NOT = 0
               MOVE 'ADVDEFR ' TO WS-GL-KIND
               MOVE WR-DEFERRED(WS-A) TO WS-AMT
               PERFORM 5710-GL-ONE
           END-IF
           IF WR-RECEIVABLE(WS-A) NOT = 0
               MOVE 'ADVRECV ' TO WS-GL-KIND
               MOVE WR-RECEIVABLE(WS-A) TO WS-AMT
               PERFORM 5710-GL-ONE
           END-IF.
       5710-GL-ONE.
           MOVE SPACES TO GLX-POST-REQ
           INITIALIZE GP-AMOUNTS
           MOVE 'PR'           TO GP-REC-TYPE
           MOVE 'ADV'          TO GP-SOURCE-APP
           MOVE 'ADVACCR'      TO GP-EVENT
           MOVE 'AD'           TO GP-PRODUCT
           MOVE ' '            TO GP-CAPACITY
           MOVE WR-BRANCH(WS-A) TO GP-COST-CTR
           MOVE WR-ADV(WS-A)   TO GP-TRADE-ID
           MOVE WS-GL-KIND     TO GP-SOURCE-REF
           MOVE RX-BUS-DATE    TO GP-BUS-DATE
           MOVE WS-PERIOD-END  TO GP-ORIG-DATE
           MOVE RX-RUN-ID      TO GP-RUN-ID
           MOVE 'N'            TO GP-REVERSAL-IND
           MOVE WS-AMT         TO GP-AMT-NET
           WRITE GLPOST-REC FROM GLX-POST-REQ
           ADD 1 TO WS-N-GL WS-GP-CNT
           ADD WS-AMT TO WS-GP-HASH.
      *----------------------------------------------------------------*
      * CONTROL REPORT                                                 *
      *----------------------------------------------------------------*
       8000-CONTROL-REPORT.
           PERFORM 8610-CTL-PAGE
           PERFORM 8010-CTL-SUMMARY
           PERFORM 8100-CTL-ADVISORS
           PERFORM 8200-CTL-BRANCHES
           PERFORM 8300-CTL-RECON
           PERFORM 8400-CTL-NOTES
           PERFORM 8500-CTL-SUNSETS
           PERFORM 8050-CTL-TOTALS
           PERFORM 8700-CTL-ANALYSIS
           PERFORM 8800-CTL-PROJECTIONS
           PERFORM 8900-CTL-CHECKS
           PERFORM 8940-CTL-GRIDS.
       8610-CTL-PAGE.
           ADD 1 TO WS-CT-PAGE
           MOVE SPACES TO WS-CLINE
           MOVE '1' TO WS-CLINE(1:1)
           MOVE 'TERRAFORTUNA WEALTHCORE' TO WS-CLINE(2:23)
           MOVE 'ADV MONTH-END ADVISOR PAYOUT ENGINE - CONTROL REPORT'
             TO WS-CLINE(28:52)
           MOVE 'PAGE' TO WS-CLINE(118:4)
           MOVE WS-CT-PAGE TO WS-E-CNT6
           MOVE WS-E-CNT6 TO WS-CLINE(123:6)
           WRITE CTRL-REC FROM WS-CLINE
           MOVE SPACES TO WS-CLINE
           STRING ' BUSINESS DATE ' RX-BUS-DATE '  RUN ' RX-RUN-ID
                  '  COMP MONTH ' WS-PERIOD '  PAY DATE ' WS-PAY-DATE
               DELIMITED BY SIZE INTO WS-CLINE
           WRITE CTRL-REC FROM WS-CLINE
           MOVE ALL '-' TO WS-CLINE(2:131)
           WRITE CTRL-REC FROM WS-CLINE
           MOVE 3 TO WS-CT-LINES.
       8600-PUT-CTL.
           IF WS-CT-LINES > 56
               PERFORM 8610-CTL-PAGE
           END-IF
           WRITE CTRL-REC FROM WS-CLINE
           ADD 1 TO WS-CT-LINES.
       8620-CTL-SPACE.
           MOVE SPACES TO WS-CLINE
           PERFORM 8600-PUT-CTL.
       8015-CTL-COUNT.
           MOVE SPACES TO WS-CLINE
           MOVE WS-LBL TO WS-CLINE(4:44)
           MOVE WS-LBL-CNT TO WS-E-CNT
           MOVE WS-E-CNT TO WS-CLINE(50:9)
           PERFORM 8600-PUT-CTL.
       8016-CTL-AMOUNT.
           MOVE SPACES TO WS-CLINE
           MOVE WS-LBL TO WS-CLINE(4:44)
           MOVE WS-AMT TO WS-E-AMT
           MOVE WS-E-AMT TO WS-CLINE(62:18)
           PERFORM 8600-PUT-CTL.
       8010-CTL-SUMMARY.
           MOVE 'RUN SUMMARY' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE 'ADVISORS IN THE PAYOUT' TO WS-LBL
           MOVE WS-RES-N TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ADVISORS CALCULATED' TO WS-LBL
           MOVE WS-N-PAID TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ADVISORS HELD' TO WS-LBL
           MOVE WS-N-HELD TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ZERO NET PAY' TO WS-LBL
           MOVE WS-N-ZERO TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'PRODUCTION LEGS PROCESSED' TO WS-LBL
           MOVE WS-N-LEGS TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'LEGS OF OTHER PERIODS (NOT PAID)' TO WS-LBL
           MOVE WS-LEG-OTHER-PER TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'SMALL-TICKET LEGS (FLAT RATE)' TO WS-LBL
           MOVE WS-N-SMALL TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'DEEP-DISCOUNT HAIRCUT LEGS' TO WS-LBL
           MOVE WS-N-HAIRCUT TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'SAME-PERIOD CLAWBACK LEGS' TO WS-LBL
           MOVE WS-N-SAMECLAW TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'CROSS-PERIOD CLAWBACK LEGS' TO WS-LBL
           MOVE WS-N-XPER TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ADVISORS WITH TIER CROSSING UPLIFT' TO WS-LBL
           MOVE WS-N-CROSS TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ADVISORS WITH GUARANTEE TOP-UP' TO WS-LBL
           MOVE WS-N-GUAR TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ADVISORS WITH SERVICE ADJUSTMENT' TO WS-LBL
           MOVE WS-N-LOS TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ADVISORS WITH DEFERRAL' TO WS-LBL
           MOVE WS-N-DEFER TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ADVISORS WITH A RECEIVABLE' TO WS-LBL
           MOVE WS-N-RECV TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'NOTES FORGIVEN THIS MONTH' TO WS-LBL
           MOVE WS-N-NOTE TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'SUNSET AGREEMENTS APPLIED' TO WS-LBL
           MOVE WS-N-SUNSET TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'STATEMENTS WRITTEN' TO WS-LBL
           MOVE WS-N-STMT TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'PAYROLL RECORDS WRITTEN' TO WS-LBL
           MOVE WS-N-PAYROLL TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'GL PROPOSALS WRITTEN' TO WS-LBL
           MOVE WS-N-GL TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT.
       8100-CTL-ADVISORS.
           PERFORM 8620-CTL-SPACE
           MOVE 'ADVISOR PAYOUT REGISTER' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  ADVISOR  BRANCH  ST    T12 START'
                  '  RATE    PRODUCTION        GROSS'
                  '     DEFERRED          NET'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               MOVE SPACES TO WS-CLINE
               MOVE WR-ADV(WS-A) TO WS-CLINE(3:8)
               MOVE WR-BRANCH(WS-A) TO WS-CLINE(12:6)
               MOVE WR-STATUS(WS-A) TO WS-CLINE(19:4)
               MOVE WR-T12(WS-A) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(24:14)
               MOVE WR-RATE-START(WS-A) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(39:6)
               MOVE WR-PROD-NET(WS-A) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(46:14)
               MOVE WR-GROSS(WS-A) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(61:14)
               MOVE WR-DEFERRED(WS-A) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(76:14)
               MOVE WR-NET(WS-A) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(91:14)
               IF WR-FOOT-OK(WS-A) = 'N'
                   MOVE 'FOOT' TO WS-CLINE(107:4)
               END-IF
               IF WR-STORED-FOUND(WS-A) = 'Y' AND
                  WR-DIFF(WS-A) NOT = 0
                   MOVE 'DIFF' TO WS-CLINE(112:4)
               END-IF
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8200-CTL-BRANCHES.
           IF WS-BR-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'BY BRANCH' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  BRANCH  ADVISORS      PRODUCTION'
                  '           GROSS             NET'
                  '        DEFERRED'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-BR-N
               MOVE SPACES TO WS-CLINE
               MOVE WB-BRANCH(WS-K) TO WS-CLINE(3:6)
               MOVE WB-ADVISORS(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(11:6)
               MOVE WB-PROD(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(18:18)
               MOVE WB-GROSS(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(37:18)
               MOVE WB-NET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(56:18)
               MOVE WB-DEFERRED(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(75:18)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8300-CTL-RECON.
           PERFORM 8620-CTL-SPACE
           MOVE 'RECONCILIATION' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE 'MATCHED STORED PAYOUT' TO WS-LBL
           MOVE WS-N-RECON-MATCH TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'DIFFERENT FROM STORED PAYOUT' TO WS-LBL
           MOVE WS-N-RECON-DIFF TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'LEG PAYOUT DIFFERS FROM ACCRUAL' TO WS-LBL
           MOVE WS-N-ACCR-DIFF TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'STATEMENTS NOT FOOTING' TO WS-LBL
           MOVE WS-N-FOOT-BAD TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE SPACES TO WS-CLINE
           STRING '  ADVISOR   STORED         ENGINE NET'
                  '     DIFFERENCE   ACCRUED LEGS'
                  '    ACCRUAL DIFF'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               MOVE SPACES TO WS-CLINE
               MOVE WR-ADV(WS-A) TO WS-CLINE(3:8)
               IF WR-STORED-FOUND(WS-A) = 'Y'
                   MOVE WR-STORED-NET(WS-A) TO WS-E-AMT9
                   MOVE WS-E-AMT9 TO WS-CLINE(12:14)
                   MOVE WR-DIFF(WS-A) TO WS-E-AMT9
                   MOVE WS-E-AMT9 TO WS-CLINE(41:14)
               ELSE
                   MOVE 'NOT STORED' TO WS-CLINE(14:10)
               END-IF
               MOVE WR-NET(WS-A) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(26:14)
               MOVE WR-ACCRUED(WS-A) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(56:14)
               MOVE WR-ACCR-DIFF(WS-A) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(71:14)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8400-CTL-NOTES.
           IF WS-NOTE-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'FORGIVABLE NOTES' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  NOTE       ADVISOR   ST  TERM  START'
                  '  FORGIVEN        PRINCIPAL'
                  '        BALANCE   MONTHLY PART'
                  '      DUE ON TERM'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NOTE-N
               MOVE SPACES TO WS-CLINE
               MOVE WN-ID(WS-I) TO WS-CLINE(3:10)
               MOVE WN-ADV(WS-I) TO WS-CLINE(14:8)
               MOVE WN-STATUS(WS-I) TO WS-CLINE(24:1)
               MOVE WN-TERM(WS-I) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(27:6)
               MOVE WN-START(WS-I) TO WS-CLINE(34:6)
               MOVE WN-FORG-CNT(WS-I) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(41:6)
               MOVE WN-PRINCIPAL(WS-I) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(48:14)
               MOVE WN-BALANCE(WS-I) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(63:14)
               MOVE WN-MONTHLY(WS-I) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(78:14)
               MOVE WN-DUE(WS-I) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(93:14)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8500-CTL-SUNSETS.
           IF WS-SUNS-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'SUNSET AGREEMENTS' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  AGREEMENT  RETIRING  SUCCESSOR  START'
                  '     ST YEAR  PCT   ACCOUNTS'
                  '   SUCCESSOR BASE        SHARE'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > WS-SUNS-N
               MOVE SPACES TO WS-CLINE
               MOVE WS-SS-ID(WS-S) TO WS-CLINE(3:10)
               MOVE WS-SS-RET(WS-S) TO WS-CLINE(14:8)
               MOVE WS-SS-SUC(WS-S) TO WS-CLINE(24:8)
               MOVE WS-SS-START(WS-S) TO WS-CLINE(34:8)
               MOVE WS-SS-STATUS(WS-S) TO WS-CLINE(46:1)
               MOVE WS-SS-YEAR(WS-S) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(48:6)
               MOVE WS-SS-PCT(WS-S) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(55:6)
               MOVE WS-SS-CNT(WS-S) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(64:6)
               MOVE WS-SS-BASE(WS-S) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(71:14)
               MOVE WS-SS-SHARE(WS-S) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(86:14)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8050-CTL-TOTALS.
           PERFORM 8620-CTL-SPACE
           MOVE 'TOTALS' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE 'NET PRODUCTION' TO WS-LBL
           MOVE WS-T-PROD TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'LEG PAYOUT' TO WS-LBL
           MOVE WS-T-LEGPAY TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'CLAWBACK PAYOUT' TO WS-LBL
           MOVE WS-T-CLAW TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'TIER CROSSING UPLIFT' TO WS-LBL
           MOVE WS-T-TIER TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'GUARANTEE TOP-UP' TO WS-LBL
           MOVE WS-T-GUAR TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'GROWTH BONUS' TO WS-LBL
           MOVE WS-T-BONUS TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'GROSS PAYOUT' TO WS-LBL
           MOVE WS-T-GROSS TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'DEFERRED' TO WS-LBL
           MOVE WS-T-DEFERRED TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'RECEIVABLES' TO WS-LBL
           MOVE WS-T-RECEIVABLE TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'NOTE FORGIVENESS' TO WS-LBL
           MOVE WS-T-NOTE TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'SUNSET NET (IN - OUT)' TO WS-LBL
           MOVE WS-T-SUNSET TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'NET PAY' TO WS-LBL
           MOVE WS-T-NET TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'STORED PAYOUT NET' TO WS-LBL
           MOVE WS-T-STORED TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'ACCRUED LEG PAYOUT' TO WS-LBL
           MOVE WS-T-ACCRUED TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           IF WS-CT-LINES > 40
               PERFORM 8610-CTL-PAGE
           END-IF
           MOVE SPACES TO WS-CLINE
           COMPUTE WS-CHECK = WS-T-LEGPAY + WS-T-CLAW + WS-T-TIER
               + WS-T-GUAR + WS-T-BONUS
           IF WS-CHECK = WS-T-GROSS
               MOVE ' GROSS FOOTING OK' TO WS-CLINE
           ELSE
               MOVE ' GROSS FOOTING ERROR' TO WS-CLINE
           END-IF
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           COMPUTE WS-CHECK = WS-PR-NET
           IF WS-CHECK = WS-T-NET
               MOVE ' PAYROLL EXTRACT FOOTS TO NET PAY' TO WS-CLINE
           ELSE
               MOVE ' PAYROLL EXTRACT DOES NOT FOOT' TO WS-CLINE
           END-IF
           PERFORM 8600-PUT-CTL.
      *----------------------------------------------------------------*
      * ANALYSIS TABLES BUILT AFTER THE CALCULATION                    *
      *----------------------------------------------------------------*
       6000-BUILD-ANALYSIS.
           INITIALIZE WS-SOURCE-TAB.
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               IF WR-STATUS(WS-A) NOT = 'HELD'
                   PERFORM 6100-RATE-BAND-ADD
                   PERFORM 6200-DAILY-ADD
                   PERFORM 6300-SOURCE-ADD
                   PERFORM 6400-LEG-AUDIT
               END-IF
               PERFORM 6500-EXCEPTION-ADD
           END-PERFORM
           PERFORM 6600-TEAM-ADD
           PERFORM 6700-SORT-DAILY.
      *----------------------------------------------------------------*
      * RATE BAND DISTRIBUTION: ADVISORS AND AMOUNTS BY START RATE     *
      *----------------------------------------------------------------*
       6100-RATE-BAND-ADD.
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RB-N
               IF WRB-RATE(WS-K) = WR-RATE-START(WS-A)
                   MOVE WS-K TO WS-FOUND
               END-IF
           END-PERFORM
           IF WS-FOUND = 0 AND WS-RB-N < 20
               ADD 1 TO WS-RB-N
               MOVE WS-RB-N TO WS-FOUND
               INITIALIZE WS-RB-E(WS-FOUND)
               MOVE WR-RATE-START(WS-A) TO WRB-RATE(WS-FOUND)
           END-IF
           IF WS-FOUND = 0
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WRB-ADVISORS(WS-FOUND)
           ADD WR-PROD-NET(WS-A) TO WRB-PROD(WS-FOUND)
           ADD WR-GROSS(WS-A) TO WRB-GROSS(WS-FOUND)
           ADD WR-NET(WS-A) TO WRB-NET(WS-FOUND)
           IF WR-T12(WS-A) > WRB-T12-MAX(WS-FOUND)
               MOVE WR-T12(WS-A) TO WRB-T12-MAX(WS-FOUND)
           END-IF
           IF WRB-T12-MIN(WS-FOUND) = 0 OR
              WR-T12(WS-A) < WRB-T12-MIN(WS-FOUND)
               MOVE WR-T12(WS-A) TO WRB-T12-MIN(WS-FOUND)
           END-IF.
      *----------------------------------------------------------------*
      * PRODUCTION BY BUSINESS DATE                                    *
      *----------------------------------------------------------------*
       6200-DAILY-ADD.
           IF WR-LEG-CNT(WS-A) = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
               UNTIL WS-L > WR-LAST-LEG(WS-A)
               MOVE 0 TO WS-FOUND
               PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > WS-DY-N
                   IF WDY-DATE(WS-K) = WL-DATE(WS-L)
                       MOVE WS-K TO WS-FOUND
                   END-IF
               END-PERFORM
               IF WS-FOUND = 0 AND WS-DY-N < 40
                   ADD 1 TO WS-DY-N
                   MOVE WS-DY-N TO WS-FOUND
                   INITIALIZE WS-DY-E(WS-FOUND)
                   MOVE WL-DATE(WS-L) TO WDY-DATE(WS-FOUND)
               END-IF
               IF WS-FOUND > 0
                   ADD 1 TO WDY-LEGS(WS-FOUND)
                   ADD WL-CREDIT(WS-L) TO WDY-CREDIT(WS-FOUND)
                   ADD WL-PAYOUT(WS-L) WL-UPLIFT(WS-L)
                     TO WDY-PAYOUT(WS-FOUND)
                   IF WL-KIND(WS-L) = 'SC' OR WL-KIND(WS-L) = 'XP'
                       ADD 1 TO WDY-CLAWS(WS-FOUND)
                   END-IF
               END-IF
           END-PERFORM.
       6700-SORT-DAILY.
           PERFORM VARYING WS-I FROM 2 BY 1 UNTIL WS-I > WS-DY-N
               MOVE WS-DY-E(WS-I) TO WS-SW-DY
               COMPUTE WS-J = WS-I - 1
               MOVE 'Y' TO WS-SWAPPED
               PERFORM UNTIL WS-J < 1 OR WS-SWAPPED = 'N'
                   IF WDY-DATE(WS-J) > WS-SW-DY(1:8)
                       MOVE WS-DY-E(WS-J) TO WS-DY-E(WS-J + 1)
                       SUBTRACT 1 FROM WS-J
                   ELSE
                       MOVE 'N' TO WS-SWAPPED
                   END-IF
               END-PERFORM
               MOVE WS-SW-DY TO WS-DY-E(WS-J + 1)
           END-PERFORM.
      *----------------------------------------------------------------*
      * PRODUCTION AND PAYOUT BY SOURCE                                *
      *----------------------------------------------------------------*
       6300-SOURCE-ADD.
           IF WR-LEG-CNT(WS-A) = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
               UNTIL WS-L > WR-LAST-LEG(WS-A)
               EVALUATE WL-KIND(WS-L)
                   WHEN 'FE'
                       MOVE 2 TO WS-K
                   WHEN 'TR'
                       MOVE 3 TO WS-K
                   WHEN 'SC'
                       MOVE 4 TO WS-K
                   WHEN 'XP'
                       MOVE 5 TO WS-K
                   WHEN OTHER
                       MOVE 1 TO WS-K
               END-EVALUATE
               IF WL-FLAGS(WS-L)(2:1) = 'S'
                   ADD 1 TO WSC-LEGS(6)
                   ADD WL-CREDIT(WS-L) TO WSC-CREDIT(6)
                   ADD WL-PAYOUT(WS-L) TO WSC-PAYOUT(6)
               END-IF
               IF WL-FLAGS(WS-L)(3:1) = 'H'
                   ADD 1 TO WSC-LEGS(7)
                   ADD WL-CREDIT(WS-L) TO WSC-CREDIT(7)
                   ADD WL-PAYOUT(WS-L) TO WSC-PAYOUT(7)
               END-IF
               ADD 1 TO WSC-LEGS(WS-K)
               ADD WL-CREDIT(WS-L) TO WSC-CREDIT(WS-K)
               ADD WL-PAYOUT(WS-L) TO WSC-PAYOUT(WS-K)
               ADD WL-UPLIFT(WS-L) TO WSC-UPLIFT(WS-K)
               IF WL-ROLE(WS-L) = 'P'
                   ADD WL-CREDIT(WS-L) TO WSC-PRIMARY(WS-K)
               ELSE
                   ADD WL-CREDIT(WS-L) TO WSC-SECONDARY(WS-K)
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * LEG AUDIT: RECOMPUTED RATE AND PAYOUT AGAINST THE VALUES       *
      * STORED ON THE LEG BY THE ACCRUAL (JADVACCR)*
      *----------------------------------------------------------------*
       6400-LEG-AUDIT.
           IF WR-LEG-CNT(WS-A) = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
               UNTIL WS-L > WR-LAST-LEG(WS-A)
               ADD 1 TO WS-LA-LEGS
               IF WL-STORED-RATE(WS-L) = 0 AND
                  WL-STORED-PAY(WS-L) = 0
                   ADD 1 TO WS-LA-NOST
               ELSE
                   IF WL-STORED-RATE(WS-L) NOT = WL-RATE(WS-L)
                       ADD 1 TO WS-LA-RATE-DIFF
                       PERFORM 6410-AUDIT-ADD
                   END-IF
                   IF WL-STORED-PAY(WS-L) NOT = WL-PAYOUT(WS-L)
                       ADD 1 TO WS-LA-PAY-DIFF
                       IF WL-STORED-RATE(WS-L) = WL-RATE(WS-L)
                           PERFORM 6410-AUDIT-ADD
                       END-IF
                   END-IF
                   IF WL-STORED-RATE(WS-L) = WL-RATE(WS-L) AND
                      WL-STORED-PAY(WS-L) = WL-PAYOUT(WS-L)
                       ADD 1 TO WS-LA-MATCH
                   END-IF
               END-IF
           END-PERFORM.
       6410-AUDIT-ADD.
           IF WS-LA-N >= 2000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-LA-N
           MOVE WS-LA-N TO WS-K
           INITIALIZE WS-LA-E(WS-K)
           MOVE WL-ADV(WS-L) TO WLA-ADV(WS-K)
           MOVE WL-TRADE(WS-L) TO WLA-TRADE(WS-K)
           MOVE WL-LEG(WS-L) TO WLA-LEG(WS-K)
           MOVE WL-KIND(WS-L) TO WLA-KIND(WS-K)
           MOVE WL-CREDIT(WS-L) TO WLA-CREDIT(WS-K)
           MOVE WL-STORED-RATE(WS-L) TO WLA-SRATE(WS-K)
           MOVE WL-RATE(WS-L) TO WLA-RATE(WS-K)
           MOVE WL-STORED-PAY(WS-L) TO WLA-SPAY(WS-K)
           MOVE WL-PAYOUT(WS-L) TO WLA-PAY(WS-K)
           MOVE WL-FLAGS(WS-L) TO WLA-FLAGS(WS-K).
      *----------------------------------------------------------------*
      * EXCEPTIONS: HELD ADVISORS, RECEIVABLES, RECONCILIATION         *
      * DIFFERENCES, TERMINATED ADVISORS PAID, UNACCRUED LEGS          *
      *----------------------------------------------------------------*
       6500-EXCEPTION-ADD.
           IF WR-STATUS(WS-A) = 'HELD'
               MOVE 'HELD' TO WS-EX-CODE
               MOVE 'ADVISOR HELD - NO PAYOUT' TO WS-EX-TEXT
               PERFORM 6510-EXC-STORE
           END-IF
           IF WR-RECEIVABLE(WS-A) > 0
               MOVE 'RECV' TO WS-EX-CODE
               MOVE 'NET NEGATIVE - ADVISOR RECEIVABLE' TO WS-EX-TEXT
               PERFORM 6510-EXC-STORE
           END-IF
           IF WR-STORED-FOUND(WS-A) = 'Y' AND WR-DIFF(WS-A) NOT = 0
               MOVE 'RDIF' TO WS-EX-CODE
               MOVE 'ENGINE NET DIFFERS FROM STORED PAYOUT'
                 TO WS-EX-TEXT
               PERFORM 6510-EXC-STORE
           END-IF
           IF WR-STORED-FOUND(WS-A) = 'N' AND
              WR-STATUS(WS-A) NOT = 'HELD' AND WS-PAY-N > 0
               MOVE 'NOST' TO WS-EX-CODE
               MOVE 'NO STORED PAYOUT FOR A CALCULATED ADVISOR'
                 TO WS-EX-TEXT
               PERFORM 6510-EXC-STORE
           END-IF
           IF WR-STATUS(WS-A) = 'TERM'
               MOVE 'TERM' TO WS-EX-CODE
               MOVE 'ADVISOR TERMINATED IN THE COMP MONTH'
                 TO WS-EX-TEXT
               PERFORM 6510-EXC-STORE
           END-IF
           IF WR-NOTE-DUE(WS-A) > 0
               MOVE 'NOTE' TO WS-EX-CODE
               MOVE 'NOTE BALANCE DUE ON TERMINATION' TO WS-EX-TEXT
               PERFORM 6510-EXC-STORE
           END-IF
           IF WR-FOOT-OK(WS-A) = 'N'
               MOVE 'FOOT' TO WS-EX-CODE
               MOVE 'STATEMENT DOES NOT FOOT' TO WS-EX-TEXT
               PERFORM 6510-EXC-STORE
           END-IF.
       6510-EXC-STORE.
           IF WS-EX-N >= 2000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-EX-N
           MOVE WS-EX-N TO WS-K
           MOVE WR-ADV(WS-A) TO WEX-ADV(WS-K)
           MOVE WS-EX-CODE TO WEX-CODE(WS-K)
           MOVE WS-EX-TEXT TO WEX-TEXT(WS-K)
           MOVE WR-NET(WS-A) TO WEX-NET(WS-K)
           MOVE WR-RECEIVABLE(WS-A) TO WEX-RECV(WS-K).
      *----------------------------------------------------------------*
      * TEAMS (ADV-BR-004): PRODUCTION AND PAYOUT BY TEAM              *
      *----------------------------------------------------------------*
       6600-TEAM-ADD.
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               IF WR-AI(WS-A) > 0 AND WR-STATUS(WS-A) NOT = 'HELD'
                   MOVE WA-TEAM(WR-AI(WS-A)) TO WS-SW-ADV
                   MOVE 0 TO WS-FOUND
                   PERFORM VARYING WS-K FROM 1 BY 1
                       UNTIL WS-K > WS-TM-N
                       IF WTM-TEAM(WS-K) = WS-SW-ADV
                           MOVE WS-K TO WS-FOUND
                       END-IF
                   END-PERFORM
                   IF WS-FOUND = 0 AND WS-TM-N < 200
                       ADD 1 TO WS-TM-N
                       MOVE WS-TM-N TO WS-FOUND
                       INITIALIZE WS-TM-E(WS-FOUND)
                       MOVE WS-SW-ADV TO WTM-TEAM(WS-FOUND)
                   END-IF
                   IF WS-FOUND > 0
                       ADD 1 TO WTM-MEMBERS(WS-FOUND)
                       ADD WR-PROD-NET(WS-A) TO WTM-PROD(WS-FOUND)
                       ADD WR-GROSS(WS-A) TO WTM-GROSS(WS-FOUND)
                       ADD WR-NET(WS-A) TO WTM-NET(WS-FOUND)
                       IF WR-PROD-NET(WS-A) >
                          WTM-TOP-PROD(WS-FOUND)
                           MOVE WR-PROD-NET(WS-A)
                             TO WTM-TOP-PROD(WS-FOUND)
                           MOVE WR-ADV(WS-A) TO WTM-TOP-ADV(WS-FOUND)
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-TM-N
               IF WTM-MEMBERS(WS-K) > 0
                   COMPUTE WTM-AVG(WS-K) ROUNDED =
                       WTM-PROD(WS-K) / WTM-MEMBERS(WS-K)
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * ANALYSIS SECTIONS OF THE CONTROL REPORT                        *
      *----------------------------------------------------------------*
       8700-CTL-ANALYSIS.
           PERFORM 8710-CTL-RATE-BANDS
           PERFORM 8720-CTL-SOURCES
           PERFORM 8730-CTL-DAILY
           PERFORM 8740-CTL-TEAMS
           PERFORM 8750-CTL-LEG-AUDIT
           PERFORM 8760-CTL-EXCEPTIONS.
       8710-CTL-RATE-BANDS.
           IF WS-RB-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'PAYOUT DISTRIBUTION BY START RATE' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  RATE   ADVISORS      T12 LOWEST'
                  '      T12 HIGHEST      PRODUCTION'
                  '           GROSS             NET'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RB-N
               MOVE SPACES TO WS-CLINE
               MOVE WRB-RATE(WS-K) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(3:6)
               MOVE WRB-ADVISORS(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(12:6)
               MOVE WRB-T12-MIN(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(19:18)
               MOVE WRB-T12-MAX(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(38:18)
               MOVE WRB-PROD(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(57:18)
               MOVE WRB-GROSS(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(76:18)
               MOVE WRB-NET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(95:18)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8720-CTL-SOURCES.
           PERFORM 8620-CTL-SPACE
           MOVE 'PRODUCTION AND PAYOUT BY SOURCE' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  SOURCE                       LEGS'
                  '        CREDIT        PAYOUT        UPLIFT'
                  '       PRIMARY     SECONDARY'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 7
               MOVE SPACES TO WS-CLINE
               EVALUATE WS-K
                   WHEN 1
                       MOVE 'COMMISSION' TO WS-CLINE(3:24)
                   WHEN 2
                       MOVE 'FEE-BASED' TO WS-CLINE(3:24)
                   WHEN 3
                       MOVE 'TRAILS' TO WS-CLINE(3:24)
                   WHEN 4
                       MOVE 'SAME-PERIOD CLAWBACK' TO WS-CLINE(3:24)
                   WHEN 5
                       MOVE 'CROSS-PERIOD CLAWBACK' TO WS-CLINE(3:24)
                   WHEN 6
                       MOVE '  OF WHICH SMALL TICKET' TO WS-CLINE(3:24)
                   WHEN OTHER
                       MOVE '  OF WHICH HAIRCUT' TO WS-CLINE(3:24)
               END-EVALUATE
               MOVE WSC-LEGS(WS-K) TO WS-E-CNT
               MOVE WS-E-CNT TO WS-CLINE(28:9)
               MOVE WSC-CREDIT(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(38:14)
               MOVE WSC-PAYOUT(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(53:14)
               MOVE WSC-UPLIFT(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(68:14)
               MOVE WSC-PRIMARY(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(83:14)
               MOVE WSC-SECONDARY(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(98:14)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8730-CTL-DAILY.
           IF WS-DY-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'PRODUCTION BY BUSINESS DATE' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  DATE        LEGS  CLAWBACKS          CREDIT'
                  '    PAYOUT + UPLIFT   CUMULATIVE CREDIT'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE 0 TO WS-CUM
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-DY-N
               ADD WDY-CREDIT(WS-K) TO WS-CUM
               MOVE SPACES TO WS-CLINE
               MOVE WDY-DATE(WS-K) TO WS-CLINE(3:8)
               MOVE WDY-LEGS(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(13:6)
               MOVE WDY-CLAWS(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(21:6)
               MOVE WDY-CREDIT(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(28:18)
               MOVE WDY-PAYOUT(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(47:18)
               MOVE WS-CUM TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(66:18)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8740-CTL-TEAMS.
           IF WS-TM-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'BY TEAM' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  TEAM      MEMBERS      PRODUCTION'
                  '           GROSS             NET'
                  '  AVG PRODUCTION  TOP ADVISOR'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-TM-N
               MOVE SPACES TO WS-CLINE
               MOVE WTM-TEAM(WS-K) TO WS-CLINE(3:8)
               MOVE WTM-MEMBERS(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(13:6)
               MOVE WTM-PROD(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(20:18)
               MOVE WTM-GROSS(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(39:18)
               MOVE WTM-NET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(58:18)
               MOVE WTM-AVG(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(77:18)
               MOVE WTM-TOP-ADV(WS-K) TO WS-CLINE(98:8)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8750-CTL-LEG-AUDIT.
           PERFORM 8620-CTL-SPACE
           MOVE 'LEG AUDIT AGAINST THE ACCRUAL' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE 'LEGS CHECKED' TO WS-LBL
           MOVE WS-LA-LEGS TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'RATE AND PAYOUT MATCH ACCRUAL' TO WS-LBL
           MOVE WS-LA-MATCH TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'LEGS WITHOUT ACCRUED VALUES' TO WS-LBL
           MOVE WS-LA-NOST TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'RATE DIFFERS' TO WS-LBL
           MOVE WS-LA-RATE-DIFF TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'PAYOUT DIFFERS' TO WS-LBL
           MOVE WS-LA-PAY-DIFF TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           IF WS-LA-N = 0
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-CLINE
           STRING '  ADVISOR  TRADE ID             L K'
                  '        CREDIT  ACCR RT  ENG RT'
                  '  ACCRUED PAY   ENGINE PAY FLAGS'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-LA-N
               MOVE SPACES TO WS-CLINE
               MOVE WLA-ADV(WS-K) TO WS-CLINE(3:8)
               MOVE WLA-TRADE(WS-K) TO WS-CLINE(12:20)
               MOVE WLA-LEG(WS-K) TO WS-CLINE(33:1)
               MOVE WLA-KIND(WS-K) TO WS-CLINE(35:2)
               MOVE WLA-CREDIT(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(38:14)
               MOVE WLA-SRATE(WS-K) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(54:6)
               MOVE WLA-RATE(WS-K) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(63:6)
               MOVE WLA-SPAY(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(70:14)
               MOVE WLA-PAY(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(85:14)
               MOVE WLA-FLAGS(WS-K) TO WS-CLINE(101:6)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8760-CTL-EXCEPTIONS.
           PERFORM 8620-CTL-SPACE
           MOVE 'EXCEPTION LIST' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           IF WS-EX-N = 0
               MOVE '   NONE' TO WS-CLINE
               PERFORM 8600-PUT-CTL
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-CLINE
           STRING '  ADVISOR  CODE  DESCRIPTION'
                  '                                  NET PAY'
                  '      RECEIVABLE'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-EX-N
               MOVE SPACES TO WS-CLINE
               MOVE WEX-ADV(WS-K) TO WS-CLINE(3:8)
               MOVE WEX-CODE(WS-K) TO WS-CLINE(12:4)
               MOVE WEX-TEXT(WS-K) TO WS-CLINE(18:44)
               MOVE WEX-NET(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(63:14)
               MOVE WEX-RECV(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(78:14)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
      *----------------------------------------------------------------*
      * NOTE PROJECTION: FOR EACH NOTE, THE FORGIVENESS SCHEDULE FROM  *
      * THE START PERIOD, MONTHS REMAINING AND THE PROJECTED END.      *
      * ALSO THE YEAR-TO-DATE FORGIVENESS AND THE BALANCE THAT WOULD   *
      * BE DUE IF THE ADVISOR LEFT AT THE END OF THE COMP MONTH.       *
      *----------------------------------------------------------------*
       7000-NOTE-PROJECTION.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NOTE-N
               INITIALIZE WS-NP-E(WS-I)
               MOVE WN-ID(WS-I) TO WNP-ID(WS-I)
               MOVE WN-ADV(WS-I) TO WNP-ADV(WS-I)
               IF WN-TERM(WS-I) > 0
                   COMPUTE WNP-MONTHLY(WS-I) ROUNDED =
                       WN-PRINCIPAL(WS-I) / WN-TERM(WS-I)
               END-IF
               COMPUTE WNP-ELAPSED(WS-I) =
                   (WS-PER-YYYY * 12 + WS-PER-MM)
                 - (FUNCTION NUMVAL(WN-START(WS-I)(1:4)) * 12
                    + FUNCTION NUMVAL(WN-START(WS-I)(5:2))) + 1
               IF WNP-ELAPSED(WS-I) < 0
                   MOVE 0 TO WNP-ELAPSED(WS-I)
               END-IF
               COMPUTE WNP-REMAIN(WS-I) =
                   WN-TERM(WS-I) - WN-FORG-CNT(WS-I)
               IF WNP-REMAIN(WS-I) < 0
                   MOVE 0 TO WNP-REMAIN(WS-I)
               END-IF
               COMPUTE WNP-SCHED(WS-I) =
                   WNP-MONTHLY(WS-I) * WNP-ELAPSED(WS-I)
               IF WNP-SCHED(WS-I) > WN-PRINCIPAL(WS-I)
                   MOVE WN-PRINCIPAL(WS-I) TO WNP-SCHED(WS-I)
               END-IF
               COMPUTE WNP-IF-LEFT(WS-I) =
                   WN-PRINCIPAL(WS-I) - WN-FORG-AMT(WS-I)
               IF WN-STATUS(WS-I) = 'A' AND
                  WN-FORG-CNT(WS-I) < WNP-ELAPSED(WS-I) AND
                  WNP-ELAPSED(WS-I) <= WN-TERM(WS-I)
                   MOVE 'BEHIND SCHEDULE' TO WNP-STATE(WS-I)
                   ADD 1 TO WS-NP-BEHIND
               ELSE
                   IF WN-STATUS(WS-I) = 'A'
                       MOVE 'ON SCHEDULE' TO WNP-STATE(WS-I)
                   ELSE
                       IF WN-STATUS(WS-I) = 'F'
                           MOVE 'FULLY FORGIVEN' TO WNP-STATE(WS-I)
                       ELSE
                           MOVE 'TERMINATED' TO WNP-STATE(WS-I)
                       END-IF
                   END-IF
               END-IF
               COMPUTE WNP-END(WS-I) =
                   FUNCTION NUMVAL(WN-START(WS-I)(1:4)) * 12
                 + FUNCTION NUMVAL(WN-START(WS-I)(5:2))
                 + WN-TERM(WS-I) - 1
               COMPUTE WNP-END-YYYY(WS-I) = (WNP-END(WS-I) - 1) / 12
               COMPUTE WNP-END-MM(WS-I) =
                   WNP-END(WS-I) - WNP-END-YYYY(WS-I) * 12
               ADD WN-FORG-AMT(WS-I) TO WS-NP-FORGIVEN
               ADD WNP-IF-LEFT(WS-I) TO WS-NP-BALANCE
           END-PERFORM
           MOVE WS-NOTE-N TO WS-NP-N.
      *----------------------------------------------------------------*
      * RECEIVABLE AGEING: ADVISOR RECEIVABLES ON STORED PAYOUTS OF    *
      * EARLIER MONTHS, BY MONTHS SINCE THEY AROSE, AND THE AMOUNT     *
      * STILL TO RECOVER AFTER THIS MONTH'S INSTALMENT.                *
      *----------------------------------------------------------------*
       7100-RECEIVABLE-AGEING.
           MOVE 0 TO WS-RA-N
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PAY-N
               IF WP-PERIOD(WS-I) < WS-PERIOD AND
                  WP-RECEIVABLE(WS-I) > 0 AND WS-RA-N < 2000
                   ADD 1 TO WS-RA-N
                   MOVE WS-RA-N TO WS-K
                   INITIALIZE WS-RA-E(WS-K)
                   MOVE WP-ADV(WS-I) TO WRA-ADV(WS-K)
                   MOVE WP-PERIOD(WS-I) TO WRA-PERIOD(WS-K)
                   MOVE WP-RECEIVABLE(WS-I) TO WRA-AMOUNT(WS-K)
                   COMPUTE WRA-AGE(WS-K) =
                       (WS-PER-YYYY * 12 + WS-PER-MM)
                     - (FUNCTION NUMVAL(WP-PERIOD(WS-I)(1:4)) * 12
                        + FUNCTION NUMVAL(WP-PERIOD(WS-I)(5:2)))
                   EVALUATE TRUE
                       WHEN WRA-AGE(WS-K) <= 1
                           MOVE '0-1 MONTHS' TO WRA-BUCKET(WS-K)
                           ADD 1 TO WS-RA-B-CNT(1)
                           ADD WRA-AMOUNT(WS-K) TO WS-RA-B-AMT(1)
                       WHEN WRA-AGE(WS-K) <= 3
                           MOVE '2-3 MONTHS' TO WRA-BUCKET(WS-K)
                           ADD 1 TO WS-RA-B-CNT(2)
                           ADD WRA-AMOUNT(WS-K) TO WS-RA-B-AMT(2)
                       WHEN OTHER
                           MOVE 'OVER 3 MONTHS' TO WRA-BUCKET(WS-K)
                           ADD 1 TO WS-RA-B-CNT(3)
                           ADD WRA-AMOUNT(WS-K) TO WS-RA-B-AMT(3)
                   END-EVALUATE
                   COMPUTE WRA-INST(WS-K) ROUNDED =
                       WRA-AMOUNT(WS-K) / 3
                   EVALUATE WRA-AGE(WS-K)
                       WHEN 1
                           MOVE WRA-INST(WS-K) TO WRA-RECOV(WS-K)
                       WHEN 2
                           COMPUTE WRA-RECOV(WS-K) = WRA-INST(WS-K) * 2
                       WHEN OTHER
                           MOVE WRA-AMOUNT(WS-K) TO WRA-RECOV(WS-K)
                   END-EVALUATE
                   IF WRA-AGE(WS-K) > 3
                       MOVE WRA-AMOUNT(WS-K) TO WRA-OPEN(WS-K)
                   ELSE
                       COMPUTE WRA-OPEN(WS-K) =
                           WRA-AMOUNT(WS-K) - WRA-RECOV(WS-K)
                   END-IF
                   ADD WRA-AMOUNT(WS-K) TO WS-RA-TOTAL
                   ADD WRA-OPEN(WS-K) TO WS-RA-OPEN
               END-IF
           END-PERFORM
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               IF WR-RECEIVABLE(WS-A) > 0
                   ADD WR-RECEIVABLE(WS-A) TO WS-RA-NEW
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * ADVISOR RANKING BY NET PAY (DESCENDING), WITH SHARE OF THE     *
      * TOTAL NET PAY AND CUMULATIVE SHARE (CONCENTRATION).            *
      *----------------------------------------------------------------*
       7200-RANK-ADVISORS.
           MOVE 0 TO WS-RK-N
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               IF WR-STATUS(WS-A) NOT = 'HELD'
                   ADD 1 TO WS-RK-N
                   MOVE WR-ADV(WS-A) TO WRK-ADV(WS-RK-N)
                   MOVE WS-A TO WRK-IDX(WS-RK-N)
                   MOVE WR-NET(WS-A) TO WRK-NET(WS-RK-N)
                   MOVE WR-PROD-NET(WS-A) TO WRK-PROD(WS-RK-N)
                   MOVE WR-GROSS(WS-A) TO WRK-GROSS(WS-RK-N)
               END-IF
           END-PERFORM
           PERFORM VARYING WS-I FROM 2 BY 1 UNTIL WS-I > WS-RK-N
               MOVE WS-RK-E(WS-I) TO WS-SW-RK
               COMPUTE WS-J = WS-I - 1
               MOVE 'Y' TO WS-SWAPPED
               PERFORM UNTIL WS-J < 1 OR WS-SWAPPED = 'N'
                   IF WRK-NET(WS-J) < WS-SW-RK-NET
                       MOVE WS-RK-E(WS-J) TO WS-RK-E(WS-J + 1)
                       SUBTRACT 1 FROM WS-J
                   ELSE
                       MOVE 'N' TO WS-SWAPPED
                   END-IF
               END-PERFORM
               MOVE WS-SW-RK TO WS-RK-E(WS-J + 1)
           END-PERFORM
           MOVE 0 TO WS-CUM
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RK-N
               MOVE WS-K TO WRK-RANK(WS-K)
               IF WS-T-NET > 0
                   COMPUTE WRK-SHARE(WS-K) ROUNDED =
                       WRK-NET(WS-K) * 100 / WS-T-NET
               ELSE
                   MOVE 0 TO WRK-SHARE(WS-K)
               END-IF
               ADD WRK-SHARE(WS-K) TO WS-CUM
               MOVE WS-CUM TO WRK-CUM(WS-K)
               MOVE WRK-IDX(WS-K) TO WS-A
               IF WRK-PROD(WS-K) > 0
                   COMPUTE WRK-EFF-RATE(WS-K) ROUNDED =
                       WRK-GROSS(WS-K) / WRK-PROD(WS-K)
               ELSE
                   MOVE 0 TO WRK-EFF-RATE(WS-K)
               END-IF
           END-PERFORM
           MOVE 0 TO WS-RK-TOP5
           PERFORM VARYING WS-K FROM 1 BY 1
               UNTIL WS-K > WS-RK-N OR WS-K > 5
               ADD WRK-SHARE(WS-K) TO WS-RK-TOP5
           END-PERFORM.
      *----------------------------------------------------------------*
      * YEAR TO DATE: STORED PAYOUTS OF THE SAME YEAR UP TO AND        *
      * INCLUDING THE COMP MONTH, PER ADVISOR.                         *
      *----------------------------------------------------------------*
       7300-YEAR-TO-DATE.
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               MOVE 0 TO WY-MONTHS(WS-A) WY-GROSS(WS-A)
                         WY-NET(WS-A) WY-DEFERRED(WS-A)
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-PAY-N
                   IF WP-ADV(WS-I) = WR-ADV(WS-A) AND
                      WP-PERIOD(WS-I)(1:4) = WS-PERIOD(1:4) AND
                      WP-PERIOD(WS-I) <= WS-PERIOD
                       ADD 1 TO WY-MONTHS(WS-A)
                       ADD WP-GROSS(WS-I) TO WY-GROSS(WS-A)
                       COMPUTE WY-NET(WS-A) = WY-NET(WS-A)
                           + WP-NET(WS-I) + WP-SUNSET(WS-I)
                       ADD WP-DEFERRED(WS-I) TO WY-DEFERRED(WS-A)
                   END-IF
               END-PERFORM
               IF WR-STORED-FOUND(WS-A) = 'N' AND
                  WR-STATUS(WS-A) NOT = 'HELD'
                   ADD 1 TO WY-MONTHS(WS-A)
                   ADD WR-GROSS(WS-A) TO WY-GROSS(WS-A)
                   ADD WR-NET(WS-A) TO WY-NET(WS-A)
                   ADD WR-DEFERRED(WS-A) TO WY-DEFERRED(WS-A)
               END-IF
               ADD WY-GROSS(WS-A) TO WS-YTD-GROSS
               ADD WY-NET(WS-A) TO WS-YTD-NET
               ADD WY-DEFERRED(WS-A) TO WS-YTD-DEFERRED
           END-PERFORM.
      *----------------------------------------------------------------*
      * DEFERRED COMPENSATION: MONTH DEFERRAL AND CUMULATIVE DEFERRED  *
      * BALANCE FROM STORED PAYOUTS; VESTING IS 3 YEARS CLIFF FROM    *
      * THE END OF THE PLAN YEAR (ADV-BR-050).                         *
      *----------------------------------------------------------------*
       7400-DEFERRED-BALANCES.
           MOVE 0 TO WS-DF-N
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               IF WY-DEFERRED(WS-A) > 0 OR WR-DEFERRED(WS-A) > 0
                   ADD 1 TO WS-DF-N
                   MOVE WS-DF-N TO WS-K
                   INITIALIZE WS-DF-E(WS-K)
                   MOVE WR-ADV(WS-A) TO WDF-ADV(WS-K)
                   MOVE WR-DEFERRED(WS-A) TO WDF-MONTH(WS-K)
                   MOVE WY-DEFERRED(WS-A) TO WDF-YTD(WS-K)
                   MOVE 0 TO WDF-PRIOR(WS-K)
                   PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-PAY-N
                       IF WP-ADV(WS-I) = WR-ADV(WS-A) AND
                          WP-PERIOD(WS-I)(1:4) < WS-PERIOD(1:4)
                           ADD WP-DEFERRED(WS-I) TO WDF-PRIOR(WS-K)
                       END-IF
                   END-PERFORM
                   COMPUTE WDF-BALANCE(WS-K) =
                       WDF-PRIOR(WS-K) + WDF-YTD(WS-K)
                   COMPUTE WDF-VEST-YEAR(WS-K) = WS-PER-YYYY + 3
                   IF WR-AI(WS-A) > 0
                       IF WA-TERM(WR-AI(WS-A)) NOT = 0
                           MOVE 'FORFEIT ON VOLUNTARY TERM?'
                             TO WDF-NOTE(WS-K)
                       ELSE
                           MOVE 'UNVESTED' TO WDF-NOTE(WS-K)
                       END-IF
                   END-IF
                   ADD WDF-BALANCE(WS-K) TO WS-DF-TOTAL
               END-IF
           END-PERFORM.
      *----------------------------------------------------------------*
      * NOTE PROJECTION, RECEIVABLE AGEING, RANKING, YEAR TO DATE AND  *
      * DEFERRED BALANCES ON THE CONTROL REPORT                        *
      *----------------------------------------------------------------*
       8800-CTL-PROJECTIONS.
           PERFORM 8810-CTL-NOTE-PROJ
           PERFORM 8820-CTL-RECV-AGE
           PERFORM 8830-CTL-RANKING
           PERFORM 8840-CTL-YTD
           PERFORM 8850-CTL-DEFERRED.
       8810-CTL-NOTE-PROJ.
           IF WS-NP-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'FORGIVABLE NOTE PROJECTION' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  NOTE       ADVISOR    MONTHLY PART'
                  '  ELAPSED  LEFT   SCHEDULED'
                  '   IF LEFT NOW  END     STATE'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NP-N
               MOVE SPACES TO WS-CLINE
               MOVE WNP-ID(WS-I) TO WS-CLINE(3:10)
               MOVE WNP-ADV(WS-I) TO WS-CLINE(14:8)
               MOVE WNP-MONTHLY(WS-I) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(23:14)
               MOVE WNP-ELAPSED(WS-I) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(38:6)
               MOVE WNP-REMAIN(WS-I) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(45:6)
               MOVE WNP-SCHED(WS-I) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(52:14)
               MOVE WNP-IF-LEFT(WS-I) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(67:14)
               MOVE WNP-END-YYYY(WS-I) TO WS-CLINE(83:4)
               MOVE '-' TO WS-CLINE(87:1)
               MOVE WNP-END-MM(WS-I) TO WS-CLINE(88:2)
               MOVE WNP-STATE(WS-I) TO WS-CLINE(92:16)
               PERFORM 8600-PUT-CTL
           END-PERFORM
           MOVE 'NOTES BEHIND SCHEDULE' TO WS-LBL
           MOVE WS-NP-BEHIND TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'FORGIVEN TO DATE (ALL NOTES)' TO WS-LBL
           MOVE WS-NP-FORGIVEN TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'UNFORGIVEN BALANCE (ALL NOTES)' TO WS-LBL
           MOVE WS-NP-BALANCE TO WS-AMT
           PERFORM 8016-CTL-AMOUNT.
       8820-CTL-RECV-AGE.
           PERFORM 8620-CTL-SPACE
           MOVE 'ADVISOR RECEIVABLE AGEING' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           IF WS-RA-N > 0
               MOVE SPACES TO WS-CLINE
               STRING '  ADVISOR  AROSE   AGE  BUCKET'
                  '              AMOUNT    RECOVERED'
                  '      STILL OPEN'
                      DELIMITED BY SIZE INTO WS-CLINE
               PERFORM 8600-PUT-CTL
               PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > WS-RA-N
                   MOVE SPACES TO WS-CLINE
                   MOVE WRA-ADV(WS-K) TO WS-CLINE(3:8)
                   MOVE WRA-PERIOD(WS-K) TO WS-CLINE(12:6)
                   MOVE WRA-AGE(WS-K) TO WS-E-CNT6
                   MOVE WS-E-CNT6 TO WS-CLINE(19:6)
                   MOVE WRA-BUCKET(WS-K) TO WS-CLINE(26:14)
                   MOVE WRA-AMOUNT(WS-K) TO WS-E-AMT9
                   MOVE WS-E-AMT9 TO WS-CLINE(41:14)
                   MOVE WRA-RECOV(WS-K) TO WS-E-AMT9
                   MOVE WS-E-AMT9 TO WS-CLINE(56:14)
                   MOVE WRA-OPEN(WS-K) TO WS-E-AMT9
                   MOVE WS-E-AMT9 TO WS-CLINE(71:14)
                   PERFORM 8600-PUT-CTL
               END-PERFORM
               MOVE '0-1 MONTHS' TO WS-LBL
               MOVE WS-RA-B-CNT(1) TO WS-LBL-CNT
               PERFORM 8015-CTL-COUNT
               MOVE WS-RA-B-AMT(1) TO WS-AMT
               PERFORM 8016-CTL-AMOUNT
               MOVE '2-3 MONTHS' TO WS-LBL
               MOVE WS-RA-B-CNT(2) TO WS-LBL-CNT
               PERFORM 8015-CTL-COUNT
               MOVE WS-RA-B-AMT(2) TO WS-AMT
               PERFORM 8016-CTL-AMOUNT
               MOVE 'OVER 3 MONTHS' TO WS-LBL
               MOVE WS-RA-B-CNT(3) TO WS-LBL-CNT
               PERFORM 8015-CTL-COUNT
               MOVE WS-RA-B-AMT(3) TO WS-AMT
               PERFORM 8016-CTL-AMOUNT
           END-IF
           MOVE 'EARLIER RECEIVABLES OUTSTANDING' TO WS-LBL
           MOVE WS-RA-TOTAL TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'STILL OPEN AFTER THIS MONTH' TO WS-LBL
           MOVE WS-RA-OPEN TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'NEW RECEIVABLES THIS MONTH' TO WS-LBL
           MOVE WS-RA-NEW TO WS-AMT
           PERFORM 8016-CTL-AMOUNT.
       8830-CTL-RANKING.
           IF WS-RK-N = 0
               EXIT PARAGRAPH
           END-IF
           IF WS-CT-LINES > 48
               PERFORM 8610-CTL-PAGE
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'ADVISOR RANKING BY NET PAY' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  RANK  ADVISOR        PRODUCTION'
                  '           GROSS         NET PAY'
                  '   SHARE%    CUM%  EFF RATE'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RK-N
               MOVE SPACES TO WS-CLINE
               MOVE WRK-RANK(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(3:6)
               MOVE WRK-ADV(WS-K) TO WS-CLINE(10:8)
               MOVE WRK-PROD(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(19:18)
               MOVE WRK-GROSS(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(38:18)
               MOVE WRK-NET(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(57:18)
               MOVE WRK-SHARE(WS-K) TO WS-E-PCT
               MOVE WS-E-PCT TO WS-CLINE(77:8)
               MOVE WRK-CUM(WS-K) TO WS-E-PCT
               MOVE WS-E-PCT TO WS-CLINE(86:8)
               MOVE WRK-EFF-RATE(WS-K) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(97:6)
               PERFORM 8600-PUT-CTL
           END-PERFORM
           MOVE SPACES TO WS-CLINE
           MOVE 'TOP 5 ADVISORS SHARE OF NET PAY %' TO WS-CLINE(3:34)
           MOVE WS-RK-TOP5 TO WS-E-PCT
           MOVE WS-E-PCT TO WS-CLINE(40:8)
           PERFORM 8600-PUT-CTL.
       8840-CTL-YTD.
           PERFORM 8620-CTL-SPACE
           MOVE 'YEAR TO DATE BY ADVISOR' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  ADVISOR  MONTHS       YTD GROSS'
                  '        YTD NET PAY    YTD DEFERRED'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               MOVE SPACES TO WS-CLINE
               MOVE WR-ADV(WS-A) TO WS-CLINE(3:8)
               MOVE WY-MONTHS(WS-A) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(12:6)
               MOVE WY-GROSS(WS-A) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(19:18)
               MOVE WY-NET(WS-A) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(38:18)
               MOVE WY-DEFERRED(WS-A) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(57:18)
               PERFORM 8600-PUT-CTL
           END-PERFORM
           MOVE SPACES TO WS-CLINE
           MOVE 'TOTAL' TO WS-CLINE(3:5)
           MOVE WS-YTD-GROSS TO WS-E-AMT
           MOVE WS-E-AMT TO WS-CLINE(19:18)
           MOVE WS-YTD-NET TO WS-E-AMT
           MOVE WS-E-AMT TO WS-CLINE(38:18)
           MOVE WS-YTD-DEFERRED TO WS-E-AMT
           MOVE WS-E-AMT TO WS-CLINE(57:18)
           PERFORM 8600-PUT-CTL.
       8850-CTL-DEFERRED.
           IF WS-DF-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'DEFERRED COMPENSATION BALANCES' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  ADVISOR    THIS MONTH      YTD DEFERRED'
                  '     PRIOR YEARS         BALANCE  VESTS'
                  '  STATUS'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-DF-N
               MOVE SPACES TO WS-CLINE
               MOVE WDF-ADV(WS-K) TO WS-CLINE(3:8)
               MOVE WDF-MONTH(WS-K) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(12:14)
               MOVE WDF-YTD(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(27:18)
               MOVE WDF-PRIOR(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(46:18)
               MOVE WDF-BALANCE(WS-K) TO WS-E-AMT
               MOVE WS-E-AMT TO WS-CLINE(65:18)
               MOVE WDF-VEST-YEAR(WS-K) TO WS-CLINE(85:4)
               MOVE WDF-NOTE(WS-K) TO WS-CLINE(91:26)
               PERFORM 8600-PUT-CTL
           END-PERFORM
           MOVE 'TOTAL DEFERRED BALANCE' TO WS-LBL
           MOVE WS-DF-TOTAL TO WS-AMT
           PERFORM 8016-CTL-AMOUNT.
      *----------------------------------------------------------------*
      * PRE-PAYMENT CHECKS PER ADVISOR: REGISTRATION, STATE LICENCE    *
      * PRESENCE, GRID BOUNDS, EFFECTIVE RATE, SPLIT PERCENT TOTALS,   *
      * LEG DATES INSIDE THE COMP MONTH, PAY DATE.                     *
      *----------------------------------------------------------------*
       7500-PREPAY-CHECKS.
           MOVE 0 TO WS-PC-N
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               PERFORM 7510-CHECK-ADVISOR
           END-PERFORM
           PERFORM 7600-SPLIT-SUMMARY
           CONTINUE.
       7510-CHECK-ADVISOR.
           IF WS-PC-N >= 1000
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-PC-N
           MOVE WS-PC-N TO WS-K
           INITIALIZE WS-PC-E(WS-K)
           MOVE WR-ADV(WS-A) TO WPC-ADV(WS-K)
           MOVE 'PASS' TO WPC-RESULT(WS-K)
           IF WR-AI(WS-A) = 0
               MOVE 'NO MASTER' TO WPC-REG(WS-K)
               MOVE 'FAIL' TO WPC-RESULT(WS-K)
           ELSE
               MOVE WR-AI(WS-A) TO WS-I
               MOVE SPACES TO WPC-REG(WS-K)
               IF WA-REG-S7(WS-I) = 'Y'
                   MOVE 'S7' TO WPC-REG(WS-K)(1:2)
               END-IF
               IF WA-REG-ADV(WS-I) = 'Y'
                   MOVE 'ADV' TO WPC-REG(WS-K)(4:3)
               END-IF
               IF WPC-REG(WS-K) = SPACES
                   MOVE 'NONE' TO WPC-REG(WS-K)
                   MOVE 'FAIL' TO WPC-RESULT(WS-K)
               END-IF
               MOVE WA-STATUS(WS-I) TO WPC-STATUS(WS-K)
               COMPUTE WPC-TENURE(WS-K) =
                   (WS-PER-YYYY * 12 + WS-PER-MM)
                 - (FUNCTION NUMVAL(WA-HIRE(WS-I)(1:4)) * 12
                    + FUNCTION NUMVAL(WA-HIRE(WS-I)(5:2)))
               IF WA-HIRE(WS-I) = 0
                   MOVE 0 TO WPC-TENURE(WS-K)
               END-IF
           END-IF
           IF WR-GI(WS-A) > 0
               MOVE WG-ID(WR-GI(WS-A)) TO WPC-GRID(WS-K)
           END-IF
           IF WR-RATE-START(WS-A) < 0.20 OR
              WR-RATE-START(WS-A) > 0.46
               MOVE 'RATE OUT OF BOUNDS' TO WPC-NOTE(WS-K)
               MOVE 'FAIL' TO WPC-RESULT(WS-K)
               ADD 1 TO WS-PC-FAIL
           END-IF
           IF WR-PROD-NET(WS-A) NOT = 0
               COMPUTE WPC-EFF(WS-K) ROUNDED =
                   WR-GROSS(WS-A) / WR-PROD-NET(WS-A)
           END-IF
           IF WR-LEG-CNT(WS-A) > 0
               PERFORM 7520-CHECK-LEGS
           END-IF
           IF WR-STATUS(WS-A) = 'HELD'
               MOVE 'HELD' TO WPC-RESULT(WS-K)
           END-IF
           IF WPC-RESULT(WS-K) = 'FAIL'
               ADD 1 TO WS-PC-FAIL
           END-IF.
       7520-CHECK-LEGS.
           MOVE 0 TO WPC-PCT-BAD(WS-K) WPC-DATE-BAD(WS-K)
                     WPC-ROLE-BAD(WS-K)
           PERFORM VARYING WS-L FROM WR-FIRST-LEG(WS-A) BY 1
               UNTIL WS-L > WR-LAST-LEG(WS-A)
               IF WL-PCT(WS-L) <= 0 OR WL-PCT(WS-L) > 100
                   ADD 1 TO WPC-PCT-BAD(WS-K)
               END-IF
               IF WL-DATE(WS-L)(1:6) NOT = WS-PERIOD AND
                  WL-KIND(WS-L) NOT = 'XP'
                   ADD 1 TO WPC-DATE-BAD(WS-K)
               END-IF
               IF WL-ROLE(WS-L) NOT = 'P' AND
                  WL-ROLE(WS-L) NOT = 'S' AND
                  WL-ROLE(WS-L) NOT = ' '
                   ADD 1 TO WPC-ROLE-BAD(WS-K)
               END-IF
               IF WL-ROLE(WS-L) = 'P'
                   ADD 1 TO WPC-PRIMARY(WS-K)
               END-IF
           END-PERFORM
           IF WPC-PCT-BAD(WS-K) > 0 OR WPC-DATE-BAD(WS-K) > 0
               MOVE 'LEG DATA' TO WPC-NOTE(WS-K)
               IF WPC-RESULT(WS-K) = 'PASS'
                   MOVE 'WARN' TO WPC-RESULT(WS-K)
               END-IF
           END-IF.
      *----------------------------------------------------------------*
      * SPLIT AGREEMENT SUMMARY                                        *
      *----------------------------------------------------------------*
       7600-SPLIT-SUMMARY.
           INITIALIZE WS-SPLIT-SUM
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-SPLT-N
               ADD 1 TO WS-SS-TOTAL
               IF WS-SA-STATUS(WS-K) = 'ACTIVE' OR
                  WS-SA-STATUS(WS-K) = 'APPR' OR
                  WS-SA-STATUS(WS-K) = 'APPROVED'
                   ADD 1 TO WS-SS-ACTIVE
               END-IF
               IF WS-SA-TO(WS-K) NOT = 0 AND
                  WS-SA-TO(WS-K) < WS-PERIOD * 100 + 1
                   ADD 1 TO WS-SS-EXPIRED
               END-IF
               IF WS-SA-CNT(WS-K) > 1 AND
                  WS-SA-PCT-SUM(WS-K) NOT = 100
                   ADD 1 TO WS-SS-BADSUM
               END-IF
               IF WS-SA-CNT(WS-K) > 4 OR WS-SA-CNT(WS-K) = 0
                   ADD 1 TO WS-SS-BADCNT
               END-IF
               EVALUATE WS-SA-CNT(WS-K)
                   WHEN 1
                       ADD 1 TO WS-SS-BY-LEGS(1)
                   WHEN 2
                       ADD 1 TO WS-SS-BY-LEGS(2)
                   WHEN 3
                       ADD 1 TO WS-SS-BY-LEGS(3)
                   WHEN 4
                       ADD 1 TO WS-SS-BY-LEGS(4)
                   WHEN OTHER
                       CONTINUE
               END-EVALUATE
           END-PERFORM.
      *----------------------------------------------------------------*
      * PAYROLL EXTRACT CHECK: DETAIL COUNT AND NET AGAINST THE RUN    *
      *----------------------------------------------------------------*
       7700-PAYROLL-CHECK.
           MOVE 0 TO WS-PY-CNT WS-PY-NET WS-PY-TAX WS-PY-NEG
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               IF WR-STATUS(WS-A) NOT = 'HELD'
                   ADD 1 TO WS-PY-CNT
                   ADD WR-NET(WS-A) TO WS-PY-NET
                   ADD WR-TAXABLE(WS-A) TO WS-PY-TAX
                   IF WR-NET(WS-A) < 0
                       ADD 1 TO WS-PY-NEG
                   END-IF
               END-IF
           END-PERFORM
           IF WS-PY-CNT = WS-N-PAYROLL AND WS-PY-NET = WS-PR-NET
               MOVE 'Y' TO WS-PY-OK
           ELSE
               MOVE 'N' TO WS-PY-OK
           END-IF.
      *----------------------------------------------------------------*
      * PRE-PAYMENT CHECK, SPLIT AGREEMENT AND PAYROLL CHECK SECTIONS  *
      *----------------------------------------------------------------*
       8900-CTL-CHECKS.
           PERFORM 8910-CTL-PREPAY
           PERFORM 8920-CTL-SPLITS
           PERFORM 8930-CTL-PAYROLL.
       8910-CTL-PREPAY.
           IF WS-PC-N = 0
               EXIT PARAGRAPH
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'PRE-PAYMENT CHECKS' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE SPACES TO WS-CLINE
           STRING '  ADVISOR  REG      STATUS    TENURE'
                  '  GRID        EFF RATE  PRIMARY'
                  '  PCT BAD  DATE BAD  NOTE'
                  '                 RESULT'
                  DELIMITED BY SIZE INTO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-PC-N
               MOVE SPACES TO WS-CLINE
               MOVE WPC-ADV(WS-K) TO WS-CLINE(3:8)
               MOVE WPC-REG(WS-K) TO WS-CLINE(12:8)
               MOVE WPC-STATUS(WS-K) TO WS-CLINE(21:8)
               MOVE WPC-TENURE(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(30:6)
               MOVE WPC-GRID(WS-K) TO WS-CLINE(38:10)
               MOVE WPC-EFF(WS-K) TO WS-E-PCT
               MOVE WS-E-PCT TO WS-CLINE(50:8)
               MOVE WPC-PRIMARY(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(60:6)
               MOVE WPC-PCT-BAD(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(68:6)
               MOVE WPC-DATE-BAD(WS-K) TO WS-E-CNT6
               MOVE WS-E-CNT6 TO WS-CLINE(77:6)
               MOVE WPC-NOTE(WS-K) TO WS-CLINE(85:20)
               MOVE WPC-RESULT(WS-K) TO WS-CLINE(107:4)
               PERFORM 8600-PUT-CTL
           END-PERFORM
           MOVE 'ADVISORS FAILING PRE-PAYMENT CHECKS' TO WS-LBL
           MOVE WS-PC-FAIL TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT.
       8920-CTL-SPLITS.
           PERFORM 8620-CTL-SPACE
           MOVE 'SPLIT AGREEMENTS' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE 'AGREEMENTS LOADED' TO WS-LBL
           MOVE WS-SS-TOTAL TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ACTIVE / APPROVED' TO WS-LBL
           MOVE WS-SS-ACTIVE TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'EXPIRED BEFORE THE COMP MONTH' TO WS-LBL
           MOVE WS-SS-EXPIRED TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'LEGS NOT SUMMING TO 100%' TO WS-LBL
           MOVE WS-SS-BADSUM TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'LEG COUNT OUTSIDE 1-4' TO WS-LBL
           MOVE WS-SS-BADCNT TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
               MOVE SPACES TO WS-LBL
               MOVE WS-I TO WS-E-CNT4
               STRING 'AGREEMENTS WITH ' WS-E-CNT4 ' LEG(S)'
                   DELIMITED BY SIZE INTO WS-LBL
               MOVE WS-SS-BY-LEGS(WS-I) TO WS-LBL-CNT
               PERFORM 8015-CTL-COUNT
           END-PERFORM.
       8930-CTL-PAYROLL.
           PERFORM 8620-CTL-SPACE
           MOVE 'PAYROLL EXTRACT CHECK' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           MOVE 'PAYROLL DETAIL RECORDS' TO WS-LBL
           MOVE WS-N-PAYROLL TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'ADVISORS EXPECTED IN PAYROLL' TO WS-LBL
           MOVE WS-PY-CNT TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE 'PAYROLL NET PAY' TO WS-LBL
           MOVE WS-PY-NET TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'PAYROLL TAXABLE COMPENSATION' TO WS-LBL
           MOVE WS-PY-TAX TO WS-AMT
           PERFORM 8016-CTL-AMOUNT
           MOVE 'NEGATIVE PAYROLL AMOUNTS' TO WS-LBL
           MOVE WS-PY-NEG TO WS-LBL-CNT
           PERFORM 8015-CTL-COUNT
           MOVE SPACES TO WS-CLINE
           IF WS-PY-OK = 'Y'
               MOVE ' PAYROLL EXTRACT AGREES WITH THE PAYOUT RUN'
                 TO WS-CLINE
           ELSE
               MOVE ' PAYROLL EXTRACT DOES NOT AGREE WITH THE RUN'
                 TO WS-CLINE
           END-IF
           PERFORM 8600-PUT-CTL.
      *----------------------------------------------------------------*
      * GRID TIERS AND RULE PARAMETERS USED BY THE RUN                 *
      *----------------------------------------------------------------*
       8940-CTL-GRIDS.
           IF WS-CT-LINES > 46
               PERFORM 8610-CTL-PAGE
           END-IF
           PERFORM 8620-CTL-SPACE
           MOVE 'PAYOUT GRIDS USED' TO WS-CLINE
           PERFORM 8600-PUT-CTL
           PERFORM VARYING WS-G FROM 1 BY 1 UNTIL WS-G > WS-GRID-N
               MOVE SPACES TO WS-CLINE
               MOVE WG-ID(WS-G) TO WS-CLINE(3:10)
               MOVE 'TIERS' TO WS-CLINE(14:5)
               MOVE WG-TIER-CNT(WS-G) TO WS-CLINE(20:1)
               PERFORM 8600-PUT-CTL
               PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WG-TIER-CNT(WS-G)
                   MOVE SPACES TO WS-CLINE
                   MOVE 'FROM T12' TO WS-CLINE(7:8)
                   MOVE WG-FLOOR(WS-G, WS-I) TO WS-E-AMT
                   MOVE WS-E-AMT TO WS-CLINE(16:18)
                   MOVE 'RATE' TO WS-CLINE(36:4)
                   MOVE WG-RATE(WS-G, WS-I) TO WS-E-RATE
                   MOVE WS-E-RATE TO WS-CLINE(41:6)
                   PERFORM 8950-TIER-ADVISORS
                   MOVE 'ADVISORS STARTING IN TIER' TO WS-CLINE(50:25)
                   MOVE WS-GT-CNT TO WS-E-CNT6
                   MOVE WS-E-CNT6 TO WS-CLINE(76:6)
                   PERFORM 8600-PUT-CTL
               END-PERFORM
               MOVE SPACES TO WS-CLINE
               MOVE 'SMALL TICKET BELOW' TO WS-CLINE(7:18)
               MOVE WG-SMALL-LIMIT(WS-G) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(26:14)
               MOVE 'RATE' TO WS-CLINE(42:4)
               MOVE WG-SMALL-RATE(WS-G) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(47:6)
               PERFORM 8600-PUT-CTL
               MOVE SPACES TO WS-CLINE
               MOVE 'HAIRCUT WHEN DISCOUNT OVER %' TO WS-CLINE(7:28)
               MOVE WG-HAIRCUT-PCT(WS-G) TO WS-E-PCT
               MOVE WS-E-PCT TO WS-CLINE(36:8)
               MOVE 'LESS' TO WS-CLINE(46:4)
               MOVE WG-HAIRCUT(WS-G) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(51:6)
               PERFORM 8600-PUT-CTL
               MOVE SPACES TO WS-CLINE
               MOVE 'GUARANTEE RATE' TO WS-CLINE(7:14)
               MOVE WG-GUAR-RATE(WS-G) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(22:6)
               MOVE 'DEFERRAL ABOVE' TO WS-CLINE(30:14)
               MOVE WG-DEFER-THOLD(WS-G) TO WS-E-AMT9
               MOVE WS-E-AMT9 TO WS-CLINE(45:14)
               MOVE 'AT' TO WS-CLINE(61:2)
               MOVE WG-DEFER-PCT(WS-G) TO WS-E-RATE
               MOVE WS-E-RATE TO WS-CLINE(64:6)
               PERFORM 8600-PUT-CTL
           END-PERFORM.
       8950-TIER-ADVISORS.
           MOVE 0 TO WS-GT-CNT
           PERFORM VARYING WS-A FROM 1 BY 1
               UNTIL WS-A > WS-RES-N
               IF WR-GI(WS-A) = WS-G AND
                  WR-STATUS(WS-A) NOT = 'HELD' AND
                  WR-T12(WS-A) >= WG-FLOOR(WS-G, WS-I)
                   IF WS-I = WG-TIER-CNT(WS-G) OR
                      WR-T12(WS-A) < WG-FLOOR(WS-G, WS-I + 1)
                       ADD 1 TO WS-GT-CNT
                   END-IF
               END-IF
           END-PERFORM.
       COPY WCPOSTP.
       COPY WCPSTD.
