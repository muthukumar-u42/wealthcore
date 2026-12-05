      *================================================================*
      * WCCHKPT  - CHECKPOINT / RESTART WORK AREA                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULES: BO-CR-01 COMMIT EVERY N, BO-CR-02 SKIP TO LAST KEY,     *
      *        BO-CR-04 DR=CR AT EVERY COMMIT, BO-CR-05 RESTART MODE   *
      *================================================================*
       01  WC-CHECKPOINT.
           05  CK-COMMIT-FREQ           PIC 9(5)  VALUE 500.
           05  CK-UNITS-SINCE-COMMIT    PIC 9(5)  VALUE 0.
           05  CK-COMMIT-COUNT          PIC 9(9)  VALUE 0.
           05  CK-RESTART-MODE          PIC X(1)  VALUE 'N'.
               88  CK-IS-RESTART            VALUE 'R'.
           05  CK-RESTART-KEY           PIC X(40) VALUE SPACES.
           05  CK-LAST-KEY              PIC X(40) VALUE SPACES.
           05  CK-SKIPPING              PIC X(1)  VALUE 'N'.
               88  CK-SKIP-ACTIVE           VALUE 'Y'.
           05  CK-ABEND-AT-COMMIT       PIC 9(5)  VALUE 0.
           05  CK-CTL-NET               PIC S9(15)V99 COMP-3 VALUE 0.
           05  CK-CTL-DR                PIC S9(15)V99 COMP-3 VALUE 0.
           05  CK-CTL-CR                PIC S9(15)V99 COMP-3 VALUE 0.
