      *================================================================*
      * WCPGMWS - STANDARD BATCH PROGRAM WORKING STORAGE               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  WS-PGM-ID                    PIC X(8).
       01  WS-CTL-COUNT                 PIC S9(9)  COMP VALUE 0.
       01  WS-CTL-AMOUNT                PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-READ-CNT                  PIC S9(9)  COMP VALUE 0.
       01  WS-WRITE-CNT                 PIC S9(9)  COMP VALUE 0.
       01  WS-REJECT-CNT                PIC S9(9)  COMP VALUE 0.
       01  WS-MAX-SEV                   PIC 9(2)   VALUE 0.
       01  WS-EOF                       PIC X(1)   VALUE 'N'.
           88  END-OF-INPUT                 VALUE 'Y'.
       01  WS-DISP-CNT                  PIC Z(8)9.
       01  WS-DISP-AMT                  PIC -(13)9.99.
      *    GL POSTING REQUEST OUTPUT COUNTERS (USED WITH WCPOSTP)
       01  WS-GP-CNT                    PIC 9(9)   VALUE 0.
       01  WS-GP-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCRUNLNK.
       COPY WCSTMLNK.
       COPY WCERRREC.
       COPY WCFHCTL.
       COPY WCFILHDR.
