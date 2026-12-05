      *================================================================*
      * WCRUNCTL - RUN CONTROL RECORD (LRECL 300) KSDS WCx.WC.RUNCTL   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * KEY = RC-RUN-ID.  RULES: BO-004, BO-CR-01..06, WC-TRC-001      *
      *================================================================*
       01  WC-RUNCTL-REC.
           05  RC-RUN-ID                PIC X(16).
           05  RC-BUS-DATE              PIC 9(8).
           05  RC-JOB-NAME              PIC X(8).
           05  RC-STEP-NAME             PIC X(8).
           05  RC-PROGRAM               PIC X(8).
           05  RC-STATUS                PIC X(1).
               88  RC-RUNNING               VALUE 'R'.
               88  RC-COMPLETE              VALUE 'C'.
               88  RC-ABENDED               VALUE 'A'.
               88  RC-RERUN                 VALUE 'X'.
           05  RC-RUN-MODE              PIC X(1).
               88  RC-MODE-NORMAL           VALUE 'N'.
               88  RC-MODE-RESTART          VALUE 'R'.
               88  RC-MODE-RERUN            VALUE 'X'.
           05  RC-START-TS              PIC X(26).
           05  RC-END-TS                PIC X(26).
           05  RC-COMMIT-FREQ           PIC 9(5).
           05  RC-COMMIT-COUNT          PIC 9(9).
           05  RC-RESTART-KEY           PIC X(40).
           05  RC-RECS-READ             PIC 9(9).
           05  RC-RECS-WRITTEN          PIC 9(9).
           05  RC-RECS-REJECTED         PIC 9(9).
           05  RC-CTL-NET-AMT           PIC S9(15)V99 COMP-3.
           05  RC-CTL-DR-AMT            PIC S9(15)V99 COMP-3.
           05  RC-CTL-CR-AMT            PIC S9(15)V99 COMP-3.
           05  RC-MAX-RC                PIC 9(4).
           05  RC-ABEND-CODE            PIC X(5).
           05  FILLER                   PIC X(81).
