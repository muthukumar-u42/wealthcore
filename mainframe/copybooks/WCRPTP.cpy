      *================================================================*
      * WCRPTP   - STANDARD REPORT PARAGRAPHS (WITH WCRPTWS)           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * 8000-RPT-OPEN    OPEN RPTOUT, EDIT THE BUSINESS DATE           *
      * 8010-RPT-HEADER  NEW PAGE: BANNER, RUN LINE, SECTION, HEADINGS *
      * 8020-RPT-DETAIL  WRITE RP-TEXT (BREAKS THE PAGE WHEN FULL)     *
      * 8030-RPT-SECTION START A SECTION (RP-SECTION + RP-COLHDR1/2)   *
      * 8040-RPT-BLANK   ONE BLANK LINE                                *
      * 8090-RPT-CLOSE   END-OF-REPORT LINE WITH THE DETAIL COUNT      *
      * RULES : WC-NFR-004 (EVERY REPORT ENDS WITH A CONTROL LINE)     *
      *================================================================*
       8000-RPT-OPEN.
           OPEN OUTPUT RPT-FILE
           MOVE SPACES TO RP-LINE
           STRING RX-BUS-DATE(1:4) '-' RX-BUS-DATE(5:2) '-'
                  RX-BUS-DATE(7:2) DELIMITED BY SIZE INTO RP-E-BDATE
           MOVE 999 TO RP-LINE-CNT.
       8010-RPT-HEADER.
           ADD 1 TO RP-PAGE
           MOVE RP-PAGE TO RP-E-PAGE
           MOVE SPACES TO RP-LINE
           MOVE '1' TO RP-CC
           STRING 'WEALTHCORE ' RP-APP '  ' RP-TITLE ' BUS DATE '
                  RP-E-BDATE '   PAGE ' RP-E-PAGE
                  DELIMITED BY SIZE INTO RP-TEXT
           WRITE RPT-REC FROM RP-LINE
           MOVE SPACES TO RP-LINE
           STRING 'PROGRAM ' WS-PGM-ID '  JOB ' RX-JOB-NAME
                  '  RUN ' RX-RUN-ID
                  '  TERRAFORTUNA TECHNOLOGIES - SYNTHETIC DATA'
                  DELIMITED BY SIZE INTO RP-TEXT
           WRITE RPT-REC FROM RP-LINE
           MOVE 2 TO RP-LINE-CNT
           IF RP-SECTION NOT = SPACES
               MOVE SPACES TO RP-LINE
               MOVE '0' TO RP-CC
               MOVE RP-SECTION TO RP-TEXT
               WRITE RPT-REC FROM RP-LINE
               ADD 2 TO RP-LINE-CNT
           END-IF
           IF RP-COLHDR1 NOT = SPACES
               MOVE SPACES TO RP-LINE
               MOVE '0' TO RP-CC
               MOVE RP-COLHDR1 TO RP-TEXT
               WRITE RPT-REC FROM RP-LINE
               ADD 2 TO RP-LINE-CNT
           END-IF
           IF RP-COLHDR2 NOT = SPACES
               MOVE SPACES TO RP-LINE
               MOVE RP-COLHDR2 TO RP-TEXT
               WRITE RPT-REC FROM RP-LINE
               ADD 1 TO RP-LINE-CNT
           END-IF.
       8020-RPT-DETAIL.
      *    THE PAGE HEADER REUSES RP-LINE: KEEP THE PENDING DETAIL TEXT
           IF RP-LINE-CNT >= RP-MAX-LINES
               MOVE RP-TEXT TO RP-HOLD
               PERFORM 8010-RPT-HEADER
               MOVE RP-HOLD TO RP-TEXT
           END-IF
           MOVE ' ' TO RP-CC
           WRITE RPT-REC FROM RP-LINE
           ADD 1 TO RP-LINE-CNT RP-DETAIL-CNT
           MOVE SPACES TO RP-LINE.
       8030-RPT-SECTION.
           IF RP-LINE-CNT + 6 >= RP-MAX-LINES
               PERFORM 8010-RPT-HEADER
           ELSE
               MOVE SPACES TO RP-LINE
               MOVE '0' TO RP-CC
               MOVE RP-SECTION TO RP-TEXT
               WRITE RPT-REC FROM RP-LINE
               ADD 2 TO RP-LINE-CNT
               IF RP-COLHDR1 NOT = SPACES
                   MOVE SPACES TO RP-LINE
                   MOVE '0' TO RP-CC
                   MOVE RP-COLHDR1 TO RP-TEXT
                   WRITE RPT-REC FROM RP-LINE
                   ADD 2 TO RP-LINE-CNT
               END-IF
               IF RP-COLHDR2 NOT = SPACES
                   MOVE SPACES TO RP-LINE
                   MOVE RP-COLHDR2 TO RP-TEXT
                   WRITE RPT-REC FROM RP-LINE
                   ADD 1 TO RP-LINE-CNT
               END-IF
           END-IF
           MOVE SPACES TO RP-LINE.
       8040-RPT-BLANK.
           MOVE SPACES TO RP-LINE
           IF RP-LINE-CNT < RP-MAX-LINES
               WRITE RPT-REC FROM RP-LINE
               ADD 1 TO RP-LINE-CNT
           END-IF.
       8090-RPT-CLOSE.
           IF RP-PAGE = 0
               PERFORM 8010-RPT-HEADER
           END-IF
           MOVE RP-DETAIL-CNT TO RP-E-CNT
           MOVE SPACES TO RP-LINE
           MOVE '0' TO RP-CC
           STRING '*** END OF REPORT ' WS-PGM-ID ' - ' RP-E-CNT
                  ' DETAIL LINES ***' DELIMITED BY SIZE INTO RP-TEXT
           WRITE RPT-REC FROM RP-LINE
           CLOSE RPT-FILE
           MOVE RP-DETAIL-CNT TO WS-WRITE-CNT.
