      *================================================================*
      * FEECVSCH - SCHEDULE VALIDATION RESULT (FEEB1200) LRECL 150     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER SCHEDULE ON WCL.FEE.SCHED.KSDS, WRITTEN TO THE  *
      * CURRENT FILE WCL.FEE.VSCHCUR (READ BY THE FEE DECISION REPORT) *
      * AND SORTED TO WCL.FEE.JFEEVSCH.VSCHED(+1).                     *
      *   VS-STATUS ERR  AT LEAST ONE ERROR (REJECT SEV 4)             *
      *   VS-STATUS WARN ONLY WARNINGS (REJECT SEV 2)                  *
      *   VS-STATUS OK   NO FINDING                                    *
      *   VS-STATUS MISS REQUIRED STANDARD SCHEDULE NOT ON FILE        *
      * VS-SORT-SEQ 1 ERR / MISS, 2 WARN, 3 OK                         *
      *================================================================*
       01  FEE-SCHED-VALID-REC.
           05  VS-SCHED-ID              PIC X(8).
           05  VS-BUS-DATE              PIC 9(8).
           05  VS-METHOD                PIC X(4).
           05  VS-STATUS                PIC X(4).
           05  VS-ERR-CNT               PIC 9(3).
           05  VS-WARN-CNT              PIC 9(3).
           05  VS-TIER-CNT              PIC 9(1).
           05  VS-MIN                   PIC S9(7)V99    COMP-3.
           05  VS-MAX                   PIC S9(7)V99    COMP-3.
           05  VS-EFF-FROM              PIC 9(8).
           05  VS-EFF-TO                PIC 9(8).
           05  VS-FIRST-RULE            PIC X(10).
           05  VS-FIRST-MSG             PIC X(60).
           05  VS-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(6).
           05  VS-SORT-SEQ              PIC X(1).
