      *================================================================*
      * RECR8200 - DAILY RECONCILIATION DECISION REPORT                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRECRDEC STEP RD020 (AFTER SORT WCSRDECN). FROM RECBRK:    *
      *   1 BREAKS RAISED TODAY (FIRST SEEN = BUSINESS DATE): RECON,   *
      *     CATEGORY (MISSING-A/B, QTY, AMOUNT, PRICE, GL-SUBL,        *
      *     LIFECYCLE ...), ITEM, SIDE A / SIDE B / DIFFERENCE, OWNER; *
      *   2 BREAKS RESOLVED TODAY (STATUS RS, LAST TOUCHED BY A RUN OF *
      *     THE BUSINESS DATE - REC-BR-005 AUTO-RESOLVE OR GL PROOF);  *
      *   3 OPEN BREAKS CARRIED FORWARD WITH THEIR AGE, BUCKET AND     *
      *     ESCALATION (REC-BR-032: 2-5 BD TEAM LEAD, > 5 BD OPS       *
      *     MANAGER, > 30 BD CONTROLLER + CAPITAL FLAG);               *
      *   4 EVERY REC REJECT OF THE DAY;                               *
      *   5 SUMMARY: OPEN BREAKS AND NET DIFFERENCE BY CATEGORY.       *
      * IN : RECBRK (KSDS), DECIN (SORTED REC REJECTS)                 *
      * OUT: RPTOUT -> WCL.REC.JRECRDEC.DECRPT(+1) (133, ASA)          *
      * RULES : REC-BR-005, REC-BR-030..032, WC-NFR-004                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECR8200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BRK-FILE     ASSIGN TO RECBRK
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS BKF-KEY FILE STATUS IS WS-FS-BK.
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
       FD  BRK-FILE.
       01  BKF-REC.
           05  BKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(234).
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
       COPY RECCBRK.
       01  WS-FS-BK                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-PASS                      PIC 9.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-LINES                     PIC 9(7).
       01  WS-ESC                       PIC X(18).
       01  WS-E-A                       PIC ---,---,--9.99.
       01  WS-E-B                       PIC ---,---,--9.99.
       01  WS-E-D                       PIC ---,---,--9.99.
       01  WS-E-AGE                     PIC ZZZZ9.
       01  WS-CNT.
           05  WS-NEW-CNT               PIC 9(7) VALUE 0.
           05  WS-RES-CNT               PIC 9(7) VALUE 0.
           05  WS-OPN-CNT               PIC 9(7) VALUE 0.
           05  WS-CAP-CNT               PIC 9(7) VALUE 0.
       01  WS-CT.
           05  WS-CT-N                  PIC S9(4) COMP VALUE 0.
           05  WS-CT-E OCCURS 20.
               10  WS-CT-CAT            PIC X(10).
               10  WS-CT-CNT            PIC 9(7).
               10  WS-CT-DIFF           PIC S9(15)V99 COMP-3.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RECR8200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           MOVE 'REC' TO RP-APP
           MOVE 'DAILY RECONCILIATION DECISION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM VARYING WS-PASS FROM 1 BY 1 UNTIL WS-PASS > 3
               PERFORM 1000-PASS
           END-PERFORM
           PERFORM 8500-REJ-SECTION
           PERFORM 3000-SUMMARY
           PERFORM 8090-RPT-CLOSE
           CLOSE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *> ONE READ OF RECBRK PER SECTION
       1000-PASS.
           EVALUATE WS-PASS
               WHEN 1
                   MOVE 'BREAKS RAISED TODAY (REC-BR-030)'
                     TO RP-SECTION
                   MOVE SPACES TO RP-COLHDR1
                   STRING 'BREAK ID         RECON    CATEGORY   ITEM'
                          '                                   SIDE A'
                          '         SIDE B     DIFFERENCE OWNER'
                          DELIMITED BY SIZE INTO RP-COLHDR1
               WHEN 2
                   MOVE 'BREAKS RESOLVED TODAY (REC-BR-005)'
                     TO RP-SECTION
                   MOVE SPACES TO RP-COLHDR1
                   STRING 'BREAK ID         RECON    CATEGORY   ITEM'
                          '                                DIFFERENCE'
                          ' FIRST SEEN AGE / RESOLVING JOB'
                          DELIMITED BY SIZE INTO RP-COLHDR1
               WHEN 3
                   MOVE 'OPEN BREAKS CARRIED FORWARD - AGE AND '
                     & 'ESCALATION (REC-BR-032)' TO RP-SECTION
                   MOVE SPACES TO RP-COLHDR1
                   STRING 'BREAK ID         RECON    CATEGORY   ITEM'
                          '                                DIFFERENCE'
                          ' FIRST SN   AGE BUCKT OWNER    ESCALATION'
                          DELIMITED BY SIZE INTO RP-COLHDR1
           END-EVALUATE
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           OPEN INPUT BRK-FILE
           IF WS-FS-BK NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RECBRK' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 0 TO WS-LINES
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ BRK-FILE INTO REC-BREAK-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   EVALUATE WS-PASS
                       WHEN 1
                           ADD 1 TO WS-READ-CNT
                           IF BK-FIRST-SEEN = RX-BUS-DATE
                               PERFORM 1100-NEW-LINE
                           END-IF
                       WHEN 2
                           IF BK-STATUS = 'RS'
                              AND BK-RUN-ID(2:6) = RX-BUS-DATE(3:6)
                               PERFORM 1200-RESOLVED-LINE
                           END-IF
                       WHEN 3
                           IF BK-STATUS NOT = 'RS'
                              AND BK-STATUS NOT = 'CL'
                               PERFORM 1300-CATEGORY
                               IF BK-FIRST-SEEN < RX-BUS-DATE
                                   PERFORM 1400-OPEN-LINE
                               END-IF
                           END-IF
                   END-EVALUATE
               END-IF
           END-PERFORM
           CLOSE BRK-FILE
           IF WS-LINES = 0
               MOVE '   NONE' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-NEW-LINE.
           ADD 1 TO WS-LINES WS-NEW-CNT
           MOVE BK-SIDE-A-VAL TO WS-E-A
           MOVE BK-SIDE-B-VAL TO WS-E-B
           MOVE BK-DIFF TO WS-E-D
           STRING BK-BREAK-ID ' ' BK-RECON-ID ' ' BK-CATEGORY ' '
                  BK-ITEM-KEY(1:30) ' ' WS-E-A ' ' WS-E-B ' ' WS-E-D
                  ' ' BK-OWNER-ROLE
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       1200-RESOLVED-LINE.
           ADD 1 TO WS-LINES WS-RES-CNT
           MOVE BK-DIFF TO WS-E-D
           MOVE BK-AGE-BD TO WS-E-AGE
           STRING BK-BREAK-ID ' ' BK-RECON-ID ' ' BK-CATEGORY ' '
                  BK-ITEM-KEY(1:30) ' ' WS-E-D ' FIRST SEEN '
                  BK-FIRST-SEEN ' AGE ' WS-E-AGE ' RESOLVED BY '
                  BK-RUN-ID(8:8)
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       1300-CATEGORY.
           ADD 1 TO WS-OPN-CNT
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-CT-N
                      OR WS-CT-CAT(WS-I) = BK-CATEGORY
               CONTINUE
           END-PERFORM
           IF WS-I > WS-CT-N AND WS-CT-N < 20
               ADD 1 TO WS-CT-N
               MOVE BK-CATEGORY TO WS-CT-CAT(WS-I)
               MOVE 0 TO WS-CT-CNT(WS-I) WS-CT-DIFF(WS-I)
           END-IF
           IF WS-I <= WS-CT-N
               ADD 1 TO WS-CT-CNT(WS-I)
               ADD BK-DIFF TO WS-CT-DIFF(WS-I)
           END-IF.
      *> RULE REC-BR-032 ESCALATION BY AGE (SET BY RECB3200)
       1400-OPEN-LINE.
           ADD 1 TO WS-LINES
           EVALUATE BK-OWNER-ROLE
               WHEN 'OPS-SUP'  MOVE 'TEAM LEAD' TO WS-ESC
               WHEN 'OPS-MGR'  MOVE 'OPS MANAGER' TO WS-ESC
               WHEN 'FIN-CTL'
                   IF BK-AGE-BD > 30
                       MOVE 'CONTROLLER+CAPITAL' TO WS-ESC
                       ADD 1 TO WS-CAP-CNT
                   ELSE
                       MOVE 'CONTROLLER' TO WS-ESC
                   END-IF
               WHEN OTHER      MOVE 'ANALYST' TO WS-ESC
           END-EVALUATE
           MOVE BK-DIFF TO WS-E-D
           MOVE BK-AGE-BD TO WS-E-AGE
           STRING BK-BREAK-ID ' ' BK-RECON-ID ' ' BK-CATEGORY ' '
                  BK-ITEM-KEY(1:30) ' ' WS-E-D ' ' BK-FIRST-SEEN ' '
                  WS-E-AGE ' ' BK-BUCKET ' ' BK-OWNER-ROLE ' ' WS-ESC
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       3000-SUMMARY.
           MOVE 'DECISION SUMMARY' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-NEW-CNT TO RP-E-CNT
           STRING 'BREAKS RAISED TODAY              ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-RES-CNT TO RP-E-CNT
           STRING 'BREAKS RESOLVED TODAY            ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-OPN-CNT TO RP-E-CNT
           STRING 'BREAKS OPEN AT END OF DAY        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CT-N
               MOVE WS-CT-CNT(WS-I) TO RP-E-CNT
               MOVE WS-CT-DIFF(WS-I) TO RP-E-AMT
               STRING '  ' WS-CT-CAT(WS-I) '                     '
                      RP-E-CNT ' NET DIFF ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE WS-CAP-CNT TO RP-E-CNT
           STRING 'REGULATORY CAPITAL FLAGS (>30BD) ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE RJ-TODAY-CNT TO RP-E-CNT
           STRING 'REC REJECTS / EXCEPTIONS RAISED  ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           COMPUTE WS-CTL-COUNT = WS-NEW-CNT + WS-RES-CNT
                                + WS-OPN-CNT + RJ-TODAY-CNT.
       COPY WCRPTRJP.
       COPY WCRPTP.
       COPY WCPSTD.
