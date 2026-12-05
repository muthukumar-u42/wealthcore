      *================================================================*
      * ADVCNOTE - FORGIVABLE NOTE  KSDS WCx.ADV.NOTE.KSDS  LRECL 150  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULE ADV-BR-051: PRINCIPAL FORGIVEN MONTHLY IN EQUAL PARTS     *
      * OVER THE TERM; ON TERMINATION THE UNFORGIVEN BALANCE IS DUE.   *
      *================================================================*
       01  ADV-NOTE-REC.
           05  NT-NOTE-ID               PIC X(10).
           05  NT-ADVISOR-ID            PIC X(8).
           05  NT-PRINCIPAL             PIC S9(9)V99    COMP-3.
           05  NT-TERM-MONTHS           PIC 9(3).
           05  NT-START-PERIOD          PIC 9(6).
           05  NT-FORGIVEN-CNT          PIC 9(3).
           05  NT-FORGIVEN-AMT          PIC S9(9)V99    COMP-3.
           05  NT-BALANCE               PIC S9(9)V99    COMP-3.
           05  NT-LAST-PERIOD           PIC 9(6).
           05  NT-STATUS                PIC X(1).
               88  NT-ACTIVE                VALUE 'A'.
               88  NT-FORGIVEN              VALUE 'F'.
               88  NT-TERMINATED            VALUE 'T'.
           05  NT-RECEIVABLE            PIC S9(9)V99    COMP-3.
           05  NT-TERM-DATE             PIC 9(8).
           05  NT-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(65).
