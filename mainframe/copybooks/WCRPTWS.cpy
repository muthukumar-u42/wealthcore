      *================================================================*
      * WCRPTWS  - STANDARD 133-BYTE ASA REPORT WORKING STORAGE        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * USED WITH WCRPTP BY THE DAILY <APP>R81nn TRANSACTION AND       *
      * <APP>R82nn DECISION REPORTS. THE CALLER SETS RP-APP, RP-TITLE, *
      * RP-COLHDR1/2, THEN MOVES A LINE TO RP-TEXT AND PERFORMS        *
      * 8020-RPT-DETAIL (PAGE BREAK + HEADINGS EVERY RP-MAX-LINES).    *
      * REPORT FILE: FD RPT-FILE (DD RPTOUT), 01 RPT-REC PIC X(133).   *
      *================================================================*
       01  RP-CTL.
           05  RP-APP                   PIC X(3).
           05  RP-TITLE                 PIC X(50).
           05  RP-PAGE                  PIC 9(4)   VALUE 0.
           05  RP-LINE-CNT              PIC 9(3)   VALUE 999.
           05  RP-MAX-LINES             PIC 9(3)   VALUE 58.
           05  RP-DETAIL-CNT            PIC 9(7)   VALUE 0.
           05  RP-COLHDR1               PIC X(132) VALUE SPACES.
           05  RP-COLHDR2               PIC X(132) VALUE SPACES.
           05  RP-SECTION               PIC X(100) VALUE SPACES.
       01  RP-LINE.
           05  RP-CC                    PIC X(1).
           05  RP-TEXT                  PIC X(132).
       01  RP-HOLD                      PIC X(132).
       01  RP-E-BDATE                   PIC X(10).
       01  RP-E-PAGE                    PIC ZZZ9.
       01  RP-E-CNT                     PIC Z,ZZZ,ZZ9.
       01  RP-E-AMT                     PIC ----,---,---,--9.99.
       01  RP-E-AMT2                    PIC ----,---,---,--9.99.
       01  RP-E-QTY                     PIC ----,---,--9.9999.
