      *================================================================*
      * CPAR8200 - DAILY CORPORATE-ACTION DECISION REPORT              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCPARDEC STEP AD020 (DAILY 22:52 ET).                      *
      *   1 EVENT CONFIRMATION DECISIONS (CPA-BR-001): EVERY EVENT NOT *
      *     YET PAID - CONFIRMED BY TWO SOURCES, AWAITING A SECOND     *
      *     SOURCE, RECORD DATE REACHED UNCONFIRMED (NOT PROCESSED),   *
      *     PROCESSED, CANCELLED; DUE-BILL FLAG (CPA-BR-011);          *
      *   2 WITHHOLDING DECISIONS (CPA-BR-021) ON THE ENTITLEMENTS     *
      *     CALCULATED TODAY WITH THE REASON, AND TOTALS BY CODE;      *
      *   3 OVERDUE DISTRIBUTIONS: ENTITLEMENTS STILL UNPAID AFTER     *
      *     THEIR PAY DATE (CPA-BR-050 / CPA-BR-051);                  *
      *   4 EVERY CPA REJECT (TODAY AND OPEN HISTORY);                 *
      *   5 SUMMARY.                                                   *
      * IN   : CPAEVNT, CPAENTL (KSDS), DECIN (SORTED CPA REJECTS)     *
      * OUT  : RPTOUT -> WCL.CPA.JCPARDEC.DECRPT(+1) (133, ASA)        *
      * RULES: CPA-BR-001, CPA-BR-011, CPA-BR-021, CPA-BR-050          *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CPAR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EVT-FILE     ASSIGN TO CPAEVNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS EVF-KEY FILE STATUS IS WS-FS-EV.
           SELECT ENTL-FILE    ASSIGN TO CPAENTL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ENF-KEY FILE STATUS IS WS-FS-EN.
           SELECT DECIN-FILE   ASSIGN TO DECIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  EVT-FILE.
       01  EVF-REC.
           05  EVF-KEY                  PIC X(16).
           05  FILLER                   PIC X(224).
       FD  ENTL-FILE.
       01  ENF-REC.
           05  ENF-KEY                  PIC X(26).
           05  FILLER                   PIC X(174).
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
       COPY CPACEVNT.
       COPY CPACENTL.
       01  WS-FS-EV                     PIC X(2).
       01  WS-FS-EN                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-DECISION                  PIC X(44).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-E-PCT                     PIC ZZ9.99.
       01  WS-E-GRS                     PIC ----,---,--9.99.
       01  WS-E-WHT                     PIC ----,---,--9.99.
       01  WS-WHT-TAB.
           05  WS-WT-ENT OCCURS 5 TIMES.
               10  WS-WT-CODE           PIC X(4).
               10  WS-WT-CNT            PIC 9(7).
               10  WS-WT-GROSS          PIC S9(15)V99 COMP-3.
               10  WS-WT-AMT            PIC S9(15)V99 COMP-3.
       01  WS-CNT.
           05  WS-EV-CNT                PIC 9(7) VALUE 0.
           05  WS-CONF-CNT              PIC 9(7) VALUE 0.
           05  WS-AWAIT-CNT             PIC 9(7) VALUE 0.
           05  WS-UNCONF-CNT            PIC 9(7) VALUE 0.
           05  WS-WHT-CNT               PIC 9(7) VALUE 0.
           05  WS-OVERDUE-CNT           PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CPAR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT EVT-FILE ENTL-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-EV NOT = '00' OR WS-FS-EN NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CPAEVNT / CPAENTL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'NONE' TO WS-WT-CODE(1)
           MOVE 'IRA ' TO WS-WT-CODE(2)
           MOVE 'BKUP' TO WS-WT-CODE(3)
           MOVE 'NRA ' TO WS-WT-CODE(4)
           MOVE 'TRTY' TO WS-WT-CODE(5)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               MOVE 0 TO WS-WT-CNT(WS-I) WS-WT-GROSS(WS-I)
                         WS-WT-AMT(WS-I)
           END-PERFORM
           MOVE 'CPA' TO RP-APP
           MOVE 'DAILY CORPORATE-ACTION DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-CONFIRMATION
           PERFORM 2000-WITHHOLDING
           PERFORM 3000-OVERDUE
           PERFORM 8500-REJ-SECTION
           PERFORM 4000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE EVT-FILE ENTL-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> RULE CPA-BR-001 ONLY CONFIRMED EVENTS ARE PROCESSED
       1000-CONFIRMATION.
           MOVE 'EVENT CONFIRMATION DECISIONS (CPA-BR-001 / 011)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'EVENT            TYPE SECURITY     RECORD   '
                  'SOURCES           DB DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           MOVE LOW-VALUES TO EVF-KEY
           START EVT-FILE KEY IS NOT LESS THAN EVF-KEY
               INVALID KEY MOVE 'Y' TO WS-IN-EOF
           END-START
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ EVT-FILE NEXT INTO CPA-EVENT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND NOT EV-PAID
                   ADD 1 TO WS-READ-CNT WS-EV-CNT
                   PERFORM 1100-ONE-EVENT
               END-IF
           END-PERFORM
           IF WS-EV-CNT = 0
               MOVE '   NONE - NO OPEN EVENT' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ONE-EVENT.
           EVALUATE TRUE
               WHEN EV-CONFIRMED
                   ADD 1 TO WS-CONF-CNT
                   MOVE 'CONFIRMED - TWO SOURCES AGREE'
                     TO WS-DECISION
               WHEN EV-ANNOUNCED AND EV-RECORD-DATE <= RX-BUS-DATE
                   ADD 1 TO WS-UNCONF-CNT
                   MOVE 'RECORD DATE REACHED UNCONFIRMED - NOT DONE'
                     TO WS-DECISION
               WHEN EV-ANNOUNCED
                   ADD 1 TO WS-AWAIT-CNT
                   MOVE 'AWAITING AGREEING SECOND SOURCE'
                     TO WS-DECISION
               WHEN EV-CANCELLED
                   MOVE 'CANCELLED BY VENDOR BEFORE RECORD DATE'
                     TO WS-DECISION
               WHEN EV-SNAPPED
                   MOVE 'HOLDERS OF RECORD SNAPPED' TO WS-DECISION
               WHEN EV-ENTITLED
                   MOVE 'ENTITLED - AWAITING PAY DATE' TO WS-DECISION
               WHEN OTHER
                   MOVE EV-STATUS TO WS-DECISION
           END-EVALUATE
           STRING EV-EVENT-ID ' ' EV-EVENT-TYPE ' ' EV-SECURITY-ID ' '
                  EV-RECORD-DATE ' ' EV-SOURCE-1 ' ' EV-SOURCE-2 ' '
                  EV-DUE-BILL '  ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
      *> RULE CPA-BR-021 WITHHOLDING DECISION PER ENTITLEMENT
       2000-WITHHOLDING.
           MOVE 'WITHHOLDING DECISIONS TODAY (CPA-BR-021)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'EVENT            ACCOUNT    CODE     %          '
                  'GROSS        WITHHELD REASON'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM 2900-START-ENTL
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ENTL-FILE NEXT INTO CPA-ENTL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND EN-CALC-DATE = RX-BUS-DATE
                   ADD 1 TO WS-WHT-CNT
                   PERFORM 2100-ONE-WHT
               END-IF
           END-PERFORM
           IF WS-WHT-CNT = 0
               MOVE '   NONE - NO ENTITLEMENT CALCULATED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               IF WS-WT-CNT(WS-I) > 0
                   MOVE WS-WT-CNT(WS-I) TO RP-E-CNT
                   MOVE WS-WT-GROSS(WS-I) TO RP-E-AMT
                   MOVE WS-WT-AMT(WS-I) TO RP-E-AMT2
                   STRING '  TOTAL ' WS-WT-CODE(WS-I) ' ' RP-E-CNT
                          ' GROSS ' RP-E-AMT ' WITHHELD ' RP-E-AMT2
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM.
       2100-ONE-WHT.
           EVALUATE EN-WHT-CODE
               WHEN 'NONE'
                   MOVE 'US PERSON, CERTIFIED W-9 - NO WITHHOLDING'
                     TO WS-DECISION
               WHEN 'IRA '
                   MOVE 'IRA ACCOUNT - EXEMPT' TO WS-DECISION
               WHEN 'BKUP'
                   MOVE 'NO CERTIFIED W-9 / TAX STATUS - BACKUP'
                     TO WS-DECISION
               WHEN 'NRA '
                   MOVE 'NON-US WITHOUT VALID W-8BEN / TREATY - NRA'
                     TO WS-DECISION
               WHEN 'TRTY'
                   MOVE 'VALID W-8BEN - TREATY RATE OF RESIDENCE'
                     TO WS-DECISION
               WHEN OTHER
                   MOVE 'UNKNOWN WITHHOLDING CODE' TO WS-DECISION
           END-EVALUATE
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > 5 OR WS-WT-CODE(WS-I) = EN-WHT-CODE
               CONTINUE
           END-PERFORM
           IF WS-I NOT > 5
               ADD 1 TO WS-WT-CNT(WS-I)
               ADD EN-GROSS-CASH TO WS-WT-GROSS(WS-I)
               ADD EN-WHT-AMOUNT TO WS-WT-AMT(WS-I)
           END-IF
           MOVE EN-WHT-RATE TO WS-E-PCT
           MOVE EN-GROSS-CASH TO WS-E-GRS
           MOVE EN-WHT-AMOUNT TO WS-E-WHT
           STRING EN-EVENT-ID ' ' EN-ACCOUNT-NO ' ' EN-WHT-CODE ' '
                  WS-E-PCT ' ' WS-E-GRS ' ' WS-E-WHT ' ' WS-DECISION
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       2900-START-ENTL.
           MOVE 'N' TO WS-IN-EOF
           MOVE LOW-VALUES TO ENF-KEY
           START ENTL-FILE KEY IS NOT LESS THAN ENF-KEY
               INVALID KEY MOVE 'Y' TO WS-IN-EOF
           END-START.
      *> RULE CPA-BR-050 / 051 DISTRIBUTIONS NOT PAID ON THE PAY DATE
       3000-OVERDUE.
           MOVE 'OVERDUE DISTRIBUTIONS (UNPAID AFTER PAY DATE)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'EVENT            ACCOUNT    PAY DATE STAT'
                  '            NET DECISION'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM 2900-START-ENTL
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ENTL-FILE NEXT INTO CPA-ENTL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND NOT EN-PAID
                  AND EN-PAY-DATE < RX-BUS-DATE
                   ADD 1 TO WS-OVERDUE-CNT
                   MOVE EN-NET-CASH TO WS-E-GRS
                   STRING EN-EVENT-ID ' ' EN-ACCOUNT-NO ' '
                          EN-PAY-DATE ' ' EN-STATUS ' ' WS-E-GRS
                          ' NOT PAID - CHECK CSH BALANCE / DTC FUNDS'
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-OVERDUE-CNT = 0
               MOVE '   NONE - EVERY DUE DISTRIBUTION IS PAID'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       4000-SUMMARY.
           MOVE 'SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-EV-CNT TO RP-E-CNT
           STRING 'OPEN EVENTS                  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CONF-CNT TO RP-E-CNT
           STRING '  CONFIRMED, NOT YET SNAPPED ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-AWAIT-CNT TO RP-E-CNT
           STRING '  AWAITING SECOND SOURCE     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-UNCONF-CNT TO RP-E-CNT
           STRING '  UNCONFIRMED AT RECORD DATE ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-WHT-CNT TO RP-E-CNT
           STRING 'WITHHOLDING DECISIONS        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-OVERDUE-CNT TO RP-E-CNT
           STRING 'OVERDUE DISTRIBUTIONS        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'CPA REJECTS / EXCEPTIONS     ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-EV-CNT + WS-WHT-CNT
                                + WS-OVERDUE-CNT + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
