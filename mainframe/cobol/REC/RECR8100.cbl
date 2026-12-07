      *================================================================*
      * RECR8100 - DAILY RECONCILIATION MATCHING REPORT                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JRECRTRN STEP RT020 (AFTER SORT RECSMTCH, DAILY 22:34 ET). *
      *   1 EVERY ITEM MATCHED ON THE BUSINESS DATE (MATCHES GDGS OF   *
      *     THE RECON MATCHER JOBS): RECON, MATCH GROUP, PASS (EXACT / *
      *     TOLERANCE / ONE-MANY / AGG-MATCH, REC-BR-001..004), SIDE,  *
      *     ITEM, SECONDARY KEY, QUANTITY, AMOUNT;                     *
      *   2 TOTALS PER RECON (DESCRIPTION FROM RECDEFN) AND PASS:      *
      *     GROUPS, ITEMS, SIDE A / SIDE B AMOUNT.                     *
      * IN : MTCHIN (SORTED MATCHES), RECDEFN (KSDS, RANDOM)           *
      * OUT: RPTOUT -> WCL.REC.JRECRTRN.TRNRPT(+1) (133, ASA)          *
      * RULES: REC-BR-001..004, REC-BR-021 (REPORTED), WC-NFR-004      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MTCH-FILE    ASSIGN TO MTCHIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT DEFN-FILE    ASSIGN TO RECDEFN
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS RDF-KEY FILE STATUS IS WS-FS-RD.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  MTCH-FILE RECORDING MODE F.
       01  MTCH-REC                     PIC X(120).
       FD  DEFN-FILE.
       01  RDF-REC.
           05  RDF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY RECCMTCH.
       COPY RECCDEFN.
       01  WS-FS-RD                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-LAST-GRP                  PIC X(15) VALUE SPACES.
       01  WS-THIS-GRP                  PIC X(15).
       01  WS-E-QTY                     PIC --,---,--9.9999.
       01  WS-E-AMT                     PIC --,---,---,--9.99.
       01  WS-E-GRP                     PIC Z(6)9.
       01  WS-TOT.
           05  WS-ITEM-CNT              PIC 9(7) VALUE 0.
           05  WS-GRP-CNT               PIC 9(7) VALUE 0.
      *> ONE SLOT PER RECON + PASS
       01  WS-RP.
           05  WS-RP-N                  PIC S9(4) COMP VALUE 0.
           05  WS-RP-E OCCURS 40.
               10  WS-RP-RECON          PIC X(8).
               10  WS-RP-TYPE           PIC X(10).
               10  WS-RP-GRPS           PIC 9(7).
               10  WS-RP-ITEMS          PIC 9(7).
               10  WS-RP-AMT-A          PIC S9(15)V99 COMP-3.
               10  WS-RP-AMT-B          PIC S9(15)V99 COMP-3.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RECR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT MTCH-FILE DEFN-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-RD NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RECDEFN' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'REC' TO RP-APP
           MOVE 'DAILY RECONCILIATION MATCHING REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-MATCHES
           PERFORM 2000-TOTALS
           PERFORM 8090-RPT-CLOSE
           MOVE WS-ITEM-CNT TO WS-CTL-COUNT
           CLOSE MTCH-FILE DEFN-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-MATCHES.
           MOVE 'ITEMS MATCHED TODAY (RECON MATCHES GDGS)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'RECON      GROUP PASS        S ITEM                '
                  '     SECONDARY KEY                   QUANTITY     '
                  '        AMOUNT'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ MTCH-FILE INTO REC-MATCH-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND MT-BUS-DATE = RX-BUS-DATE
                   ADD 1 TO WS-READ-CNT
                   PERFORM 1100-ITEM
               END-IF
           END-PERFORM
           IF WS-ITEM-CNT = 0
               MOVE '   NONE - NO ITEMS MATCHED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ITEM.
           ADD 1 TO WS-ITEM-CNT
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-RP-N
                      OR (WS-RP-RECON(WS-I) = MT-RECON-ID
                          AND WS-RP-TYPE(WS-I) = MT-TYPE)
               CONTINUE
           END-PERFORM
           IF WS-I > WS-RP-N
               IF WS-RP-N < 40
                   ADD 1 TO WS-RP-N
               ELSE
                   MOVE 40 TO WS-I
               END-IF
               MOVE MT-RECON-ID TO WS-RP-RECON(WS-I)
               MOVE MT-TYPE TO WS-RP-TYPE(WS-I)
               MOVE 0 TO WS-RP-GRPS(WS-I) WS-RP-ITEMS(WS-I)
                         WS-RP-AMT-A(WS-I) WS-RP-AMT-B(WS-I)
           END-IF
           STRING MT-RECON-ID MT-GROUP-ID DELIMITED BY SIZE
             INTO WS-THIS-GRP
           IF WS-THIS-GRP NOT = WS-LAST-GRP
               ADD 1 TO WS-GRP-CNT WS-RP-GRPS(WS-I)
               MOVE WS-THIS-GRP TO WS-LAST-GRP
           END-IF
           ADD 1 TO WS-RP-ITEMS(WS-I)
           IF MT-SIDE = 'A'
               ADD MT-AMOUNT TO WS-RP-AMT-A(WS-I)
           ELSE
               ADD MT-AMOUNT TO WS-RP-AMT-B(WS-I)
           END-IF
           MOVE MT-GROUP-ID TO WS-E-GRP
           MOVE MT-QTY TO WS-E-QTY
           MOVE MT-AMOUNT TO WS-E-AMT
           STRING MT-RECON-ID ' ' WS-E-GRP ' ' MT-PASS ' ' MT-TYPE
                  ' ' MT-SIDE ' ' MT-ITEM-ID ' ' MT-SEC-KEY ' '
                  WS-E-QTY ' ' WS-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       2000-TOTALS.
           MOVE 'TOTALS BY RECON AND PASS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RP-N
               IF WS-I = 1
                  OR WS-RP-RECON(WS-I) NOT = WS-RP-RECON(WS-I - 1)
                   MOVE WS-RP-RECON(WS-I) TO RDF-KEY
                   READ DEFN-FILE INTO REC-DEFN-REC
                       INVALID KEY
                           MOVE '*** NOT DEFINED ON RECDEFN ***'
                             TO RD-DESCRIPTION
                   END-READ
                   STRING 'RECON ' WS-RP-RECON(WS-I) ' - '
                          RD-DESCRIPTION
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
               MOVE WS-RP-GRPS(WS-I) TO RP-E-CNT
               MOVE WS-RP-ITEMS(WS-I) TO WS-E-GRP
               MOVE WS-RP-AMT-A(WS-I) TO RP-E-AMT
               MOVE WS-RP-AMT-B(WS-I) TO RP-E-AMT2
               STRING '  ' WS-RP-TYPE(WS-I) ' GROUPS ' RP-E-CNT
                      ' ITEMS ' WS-E-GRP ' SIDE A ' RP-E-AMT
                      ' SIDE B ' RP-E-AMT2
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE WS-GRP-CNT TO RP-E-CNT
           STRING 'MATCH GROUPS TODAY       ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-ITEM-CNT TO RP-E-CNT
           STRING 'ITEMS MATCHED TODAY      ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
