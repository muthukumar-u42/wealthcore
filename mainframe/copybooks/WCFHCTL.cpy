      *================================================================*
      * WCFHCTL - LINKAGE FOR WCSU0030 HEADER/TRAILER SERVICE          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  FH-CTL.
           05  FH-CTL-FUNCTION          PIC X(4).
           05  FH-CTL-FILE-ID           PIC X(8).
           05  FH-CTL-BUS-DATE          PIC 9(8).
           05  FH-CTL-RUN-ID            PIC X(16).
           05  FH-CTL-JOB               PIC X(8).
           05  FH-CTL-TIMESTAMP         PIC X(26).
           05  FH-CTL-AMOUNT            PIC S9(15)V99 COMP-3.
           05  FH-CTL-KEY               PIC X(40).
           05  FH-CTL-COUNT             PIC 9(9).
           05  FH-CTL-HASH              PIC S9(15)V99 COMP-3.
           05  FH-CTL-KEY-HASH          PIC 9(18).
           05  FH-CTL-RESULT            PIC X(2).
           05  FH-CTL-MESSAGE           PIC X(80).
