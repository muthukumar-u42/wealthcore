      *================================================================*
      * CPAR8100 - DAILY CORPORATE-ACTION ACTIVITY REPORT              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCPARTRN STEP AT010 (DAILY 22:50 ET).                      *
      *   1 EVENTS WHOSE STATUS MOVED TODAY (ANNOUNCED, CONFIRMED,     *
      *     SNAPPED, ENTITLED, PAID, CANCELLED) WITH TERMS AND DATES;  *
      *   2 ENTITLEMENTS CALCULATED TODAY (ELIGIBLE, GROSS, WHT, NET); *
      *   3 DISTRIBUTIONS PAID TODAY (NET CREDITED TO CSH);            *
      *   4 OPEN EVENT CALENDAR: EVERY EVENT NOT YET PAID OR CANCELLED *
      *     WITH ITS NEXT KEY DATE (RECORD OR PAY);                    *
      *   5 TOTALS.                                                    *
      * READ : CPAEVNT, CPAENTL (KSDS, SEQUENTIAL)                     *
      * OUT  : RPTOUT -> WCL.CPA.JCPARTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: CPA-BR-020, CPA-BR-021, CPA-BR-050 (REPORTED)           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CPAR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EVT-FILE     ASSIGN TO CPAEVNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS EVF-KEY FILE STATUS IS WS-FS-EV.
           SELECT ENTL-FILE    ASSIGN TO CPAENTL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ENF-KEY FILE STATUS IS WS-FS-EN.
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
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY CPACEVNT.
       COPY CPACENTL.
       01  WS-FS-EV                     PIC X(2).
       01  WS-FS-EN                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-YMD6                      PIC X(6).
       01  WS-TERMS                     PIC X(14).
       01  WS-NEXT                      PIC X(18).
       01  WS-E-RATE                    PIC ZZZZ9.999999.
       01  WS-E-PCT                     PIC ZZ9.99.
       01  WS-E-NET                     PIC ----,---,--9.99.
       01  WS-E-WHT                     PIC ----,---,--9.99.
       01  WS-E-GRS                     PIC ----,---,--9.99.
       01  WS-E-Q                       PIC ---,---,--9.9999.
       01  WS-TOT.
           05  WS-EV-TODAY              PIC 9(7) VALUE 0.
           05  WS-EV-OPEN               PIC 9(7) VALUE 0.
           05  WS-CALC-CNT              PIC 9(7) VALUE 0.
           05  WS-CALC-GROSS            PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CALC-WHT              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-CALC-NET              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-PAID-CNT              PIC 9(7) VALUE 0.
           05  WS-PAID-GROSS            PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-PAID-WHT              PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-PAID-NET              PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CPAR8100' TO WS-PGM-ID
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
           MOVE RX-BUS-DATE(3:6) TO WS-YMD6
           MOVE 'CPA' TO RP-APP
           MOVE 'DAILY CORPORATE-ACTION ACTIVITY REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-EVENTS-TODAY
           PERFORM 2000-ENTITLEMENTS
           PERFORM 3000-CALENDAR
           PERFORM 4000-TOTALS
           PERFORM 8090-RPT-CLOSE
           COMPUTE WS-CTL-COUNT = WS-EV-TODAY + WS-CALC-CNT
                                + WS-PAID-CNT
           CLOSE EVT-FILE ENTL-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       0100-START-EVENTS.
           MOVE 'N' TO WS-IN-EOF
           MOVE LOW-VALUES TO EVF-KEY
           START EVT-FILE KEY IS NOT LESS THAN EVF-KEY
               INVALID KEY MOVE 'Y' TO WS-IN-EOF
           END-START.
       0200-TERMS.
           MOVE SPACES TO WS-TERMS
           IF EV-CASH-DIV
               MOVE EV-RATE TO WS-E-RATE
               MOVE WS-E-RATE TO WS-TERMS
           ELSE
               STRING EV-RATIO-NEW ':' EV-RATIO-OLD
                      DELIMITED BY SIZE INTO WS-TERMS
           END-IF.
       1000-EVENTS-TODAY.
           MOVE 'EVENTS WITH A STATUS CHANGE TODAY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'EVENT            TYPE SECURITY     EX       '
                  'RECORD   PAY      RATE / RATIO   STATUS   SOURCES'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM 0100-START-EVENTS
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ EVT-FILE NEXT INTO CPA-EVENT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF EV-STATUS-DATE = RX-BUS-DATE
                       ADD 1 TO WS-EV-TODAY
                       PERFORM 0200-TERMS
                       STRING EV-EVENT-ID ' ' EV-EVENT-TYPE ' '
                              EV-SECURITY-ID ' ' EV-EX-DATE ' '
                              EV-RECORD-DATE ' ' EV-PAY-DATE ' '
                              WS-TERMS ' ' EV-STATUS ' '
                              EV-SOURCE-1 ' ' EV-SOURCE-2
                              DELIMITED BY SIZE INTO RP-TEXT
                       PERFORM 8020-RPT-DETAIL
                   END-IF
               END-IF
           END-PERFORM
           IF WS-EV-TODAY = 0
               MOVE '   NONE - NO EVENT CHANGED STATUS TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
      *> RULE CPA-BR-020 / 021 / 050 ENTITLEMENTS CALCULATED AND PAID
       2000-ENTITLEMENTS.
           MOVE 'ENTITLEMENTS CALCULATED TODAY (CPA-BR-020/021)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'EVENT            ACCOUNT            ELIGIBLE      '
                  '     GROSS WHT     %    WITHHELD             NET'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM 2900-START-ENTL
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ENTL-FILE NEXT INTO CPA-ENTL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND EN-CALC-DATE = RX-BUS-DATE
                   ADD 1 TO WS-CALC-CNT
                   ADD EN-GROSS-CASH TO WS-CALC-GROSS
                   ADD EN-WHT-AMOUNT TO WS-CALC-WHT
                   ADD EN-NET-CASH TO WS-CALC-NET
                   PERFORM 2800-ENTL-LINE
               END-IF
           END-PERFORM
           IF WS-CALC-CNT = 0
               MOVE '   NONE - NO ENTITLEMENT CALCULATED TODAY'
                 TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF
           MOVE 'DISTRIBUTIONS PAID TODAY (CPA-BR-050)' TO RP-SECTION
           PERFORM 8030-RPT-SECTION
           PERFORM 2900-START-ENTL
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ ENTL-FILE NEXT INTO CPA-ENTL-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND EN-PAID
                  AND EN-PAID-RUN-ID(2:6) = WS-YMD6
                   ADD 1 TO WS-PAID-CNT
                   ADD EN-GROSS-CASH TO WS-PAID-GROSS
                   ADD EN-WHT-AMOUNT TO WS-PAID-WHT
                   ADD EN-NET-CASH TO WS-PAID-NET
                   PERFORM 2800-ENTL-LINE
               END-IF
           END-PERFORM
           IF WS-PAID-CNT = 0
               MOVE '   NONE - NO DISTRIBUTION PAID TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       2800-ENTL-LINE.
           MOVE EN-ELIGIBLE-QTY TO WS-E-Q
           MOVE EN-GROSS-CASH TO WS-E-GRS
           MOVE EN-WHT-RATE TO WS-E-PCT
           MOVE EN-WHT-AMOUNT TO WS-E-WHT
           MOVE EN-NET-CASH TO WS-E-NET
           STRING EN-EVENT-ID ' ' EN-ACCOUNT-NO ' ' WS-E-Q ' '
                  WS-E-GRS ' ' EN-WHT-CODE ' ' WS-E-PCT ' '
                  WS-E-WHT ' ' WS-E-NET
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       2900-START-ENTL.
           MOVE 'N' TO WS-IN-EOF
           MOVE LOW-VALUES TO ENF-KEY
           START ENTL-FILE KEY IS NOT LESS THAN ENF-KEY
               INVALID KEY MOVE 'Y' TO WS-IN-EOF
           END-START.
       3000-CALENDAR.
           MOVE 'OPEN EVENT CALENDAR (NOT PAID / CANCELLED)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'EVENT            TYPE SECURITY     STATUS   '
                  'NEXT KEY DATE      RATE / RATIO   HOLDERS'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM 0100-START-EVENTS
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ EVT-FILE NEXT INTO CPA-EVENT-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y' AND NOT EV-PAID
                  AND NOT EV-CANCELLED
                   ADD 1 TO WS-EV-OPEN
                   MOVE SPACES TO WS-NEXT
                   IF EV-RECORD-DATE >= RX-BUS-DATE
                       STRING 'RECORD ' EV-RECORD-DATE
                              DELIMITED BY SIZE INTO WS-NEXT
                   ELSE
                       STRING 'PAY    ' EV-PAY-DATE
                              DELIMITED BY SIZE INTO WS-NEXT
                   END-IF
                   PERFORM 0200-TERMS
                   MOVE EV-HOLDER-CNT TO RP-E-CNT
                   STRING EV-EVENT-ID ' ' EV-EVENT-TYPE ' '
                          EV-SECURITY-ID ' ' EV-STATUS ' ' WS-NEXT
                          ' ' WS-TERMS ' ' RP-E-CNT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-EV-OPEN = 0
               MOVE '   NONE - NO OPEN EVENT' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       4000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-EV-TODAY TO RP-E-CNT
           STRING 'EVENTS CHANGED TODAY         ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-EV-OPEN TO RP-E-CNT
           STRING 'OPEN EVENTS                  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-CALC-CNT TO RP-E-CNT
           MOVE WS-CALC-GROSS TO RP-E-AMT
           MOVE WS-CALC-WHT TO RP-E-AMT2
           STRING 'ENTITLEMENTS CALCULATED      ' RP-E-CNT
                  ' GROSS ' RP-E-AMT ' WHT ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-PAID-CNT TO RP-E-CNT
           MOVE WS-PAID-NET TO RP-E-AMT
           MOVE WS-PAID-WHT TO RP-E-AMT2
           STRING 'DISTRIBUTIONS PAID           ' RP-E-CNT
                  ' NET   ' RP-E-AMT ' WHT ' RP-E-AMT2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
