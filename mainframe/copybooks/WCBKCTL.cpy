      *================================================================*
      * WCBKCTL - BACKUP VERIFICATION CONTROL  KSDS WCL.WC.BKCTL.KSDS  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * ONE ROW PER CLUSTER AND BUSINESS DATE, WRITTEN BY THE <APP>U9900*
      * VERIFIERS (BO-BK-02): SOURCE AND BACKUP RECORD COUNT + CONTROL *
      * HASH (SUM OF THE CLUSTER'S BUSINESS CONTROL FIELD). A RESTORE  *
      * (BO-BK-03) CHECKS THE RESTORED CLUSTER AGAINST THIS ROW. LRECL 150
      *================================================================*
       01  WC-BKCTL-REC.
           05  BC-KEY.
               10  BC-CLUSTER           PIC X(44).
               10  BC-BUS-DATE          PIC 9(8).
           05  BC-JOB                   PIC X(8).
           05  BC-RUN-ID                PIC X(16).
           05  BC-HASH-FIELD            PIC X(20).
           05  BC-SRC-COUNT             PIC 9(9).
           05  BC-BKP-COUNT             PIC 9(9).
           05  BC-SRC-HASH              PIC S9(15)V9(4) COMP-3.
           05  BC-BKP-HASH              PIC S9(15)V9(4) COMP-3.
           05  BC-STATUS                PIC X(1).
               88  BC-VERIFIED              VALUE 'V'.
               88  BC-MISMATCH              VALUE 'F'.
           05  FILLER                   PIC X(15).
