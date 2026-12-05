      *================================================================*
      * WCAUDREC - AUDIT RECORD (LRECL 250)  ESDS ...HIST / DB2 AUDIT  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * WHO, WHAT, BEFORE/AFTER KEY, WHEN, TERMINAL/API (06 SECURITY)  *
      *================================================================*
       01  WC-AUDIT-REC.
           05  AU-REC-TYPE              PIC X(2)  VALUE 'AU'.
           05  AU-TIMESTAMP             PIC X(26).
           05  AU-BUS-DATE              PIC 9(8).
           05  AU-RUN-ID                PIC X(16).
           05  AU-APP                   PIC X(3).
           05  AU-USER-ID               PIC X(8).
           05  AU-CHECKER-ID            PIC X(8).
           05  AU-FUNCTION              PIC X(16).
           05  AU-ENTITY                PIC X(16).
           05  AU-ENTITY-KEY            PIC X(40).
           05  AU-ACTION                PIC X(1).
               88  AU-ADD                   VALUE 'A'.
               88  AU-CHANGE                VALUE 'C'.
               88  AU-DELETE                VALUE 'D'.
               88  AU-APPROVE               VALUE 'P'.
               88  AU-REJECT                VALUE 'R'.
           05  AU-BEFORE-IMAGE-KEY      PIC X(40).
           05  AU-AFTER-IMAGE-KEY       PIC X(40).
           05  AU-TERMINAL              PIC X(8).
           05  AU-CORREL-ID             PIC X(36).
           05  FILLER                   PIC X(4).
