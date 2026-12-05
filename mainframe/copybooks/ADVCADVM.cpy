      *================================================================*
      * ADVCADVM - ADVISOR MASTER  KSDS WCx.ADV.ADVMAST.KSDS  LRECL 400 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  ADV-ADVISOR-REC.
           05  AM-ADVISOR-ID            PIC X(8).
           05  AM-NAME                  PIC X(40).
           05  AM-STATUS                PIC X(8).
               88  AM-ACTIVE                VALUE 'ACTIVE'.
           05  AM-BRANCH                PIC X(6).
           05  AM-TEAM-ID               PIC X(8).
           05  AM-HIRE-DATE             PIC 9(8).
           05  AM-TERM-DATE             PIC 9(8).
           05  AM-REG-S7                PIC X(1).
           05  AM-REG-S65               PIC X(1).
           05  AM-REG-S66               PIC X(1).
           05  AM-STATES                PIC X(40).
           05  AM-T12-PROD              PIC S9(11)V99   COMP-3.
           05  AM-T12-ASOF-PERIOD       PIC 9(6).
           05  AM-GRID-ID               PIC X(10).
           05  AM-SERVICE-YEARS         PIC 9(2).
           05  AM-GUARANTEE-END         PIC 9(8).
           05  AM-MTD-PROD              PIC S9(11)V99   COMP-3.
           05  AM-TEAM-POOL-ID          PIC X(8).
           05  FILLER                   PIC X(223).
