      *================================================================*
      * WCRUNLNK - LINKAGE FOR WCSU0020 (RUN CONTEXT / PARM SERVICE)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  WC-RUN-CONTEXT.
           05  RX-FUNCTION              PIC X(4).
               88  RX-FN-INIT               VALUE 'INIT'.
               88  RX-FN-CKPT               VALUE 'CKPT'.
               88  RX-FN-TERM               VALUE 'TERM'.
               88  RX-FN-ABND               VALUE 'ABND'.
           05  RX-PROGRAM               PIC X(8).
           05  RX-JOB-NAME              PIC X(8).
           05  RX-STEP-NAME             PIC X(8).
           05  RX-RUN-ID                PIC X(16).
           05  RX-BUS-DATE              PIC 9(8).
           05  RX-PRIOR-DATE            PIC 9(8).
           05  RX-NEXT-DATE             PIC 9(8).
           05  RX-MONTH-END-FLAG        PIC X(1).
           05  RX-COMP-PERIOD           PIC 9(6).
           05  RX-GL-PERIOD             PIC 9(6).
           05  RX-PARM                  PIC X(100).
           05  RX-TIMESTAMP             PIC X(26).
           05  RX-RESTART-MODE          PIC X(1).
           05  RX-RESTART-KEY           PIC X(40).
           05  RX-ABEND-AT-COMMIT       PIC 9(5).
           05  RX-COMMIT-FREQ           PIC 9(5).
           05  RX-ABEND-CODE            PIC X(5).
           05  RX-ABEND-REASON          PIC X(80).
           05  RX-CTL-COUNT             PIC 9(9).
           05  RX-CTL-AMOUNT            PIC S9(15)V99 COMP-3.
           05  RX-RESULT                PIC X(2).
