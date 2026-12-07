      *================================================================*
      * WCRPTRJW - DECISION REPORT REJECT SECTION WORKING STORAGE      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * USED WITH WCRPTRJP. INPUT FD DECIN-FILE (DD DECIN): THE APP'S  *
      * REJECTS GDG (ALL GENERATIONS) SORTED BY WCSRDECN, LRECL 400.   *
      *================================================================*
       COPY WCERRREC REPLACING ==WC-ERROR-REC== BY ==RJ-IN-REC==
                               LEADING ==ER-== BY ==RJ-==.
       01  RJ-CTL.
           05  RJ-EOF                   PIC X(1)   VALUE 'N'.
           05  RJ-TODAY-CNT             PIC 9(7)   VALUE 0.
           05  RJ-SEV-CNT               PIC 9(7)   OCCURS 4 TIMES.
           05  RJ-RULE-CNT              PIC S9(4) COMP VALUE 0.
           05  RJ-RULE OCCURS 60 TIMES.
               10  RJ-R-ID              PIC X(12).
               10  RJ-R-CNT             PIC 9(7).
               10  RJ-R-MAXSEV          PIC 9(2).
           05  RJ-I                     PIC S9(4) COMP.
           05  RJ-E-SEV                 PIC Z9.
