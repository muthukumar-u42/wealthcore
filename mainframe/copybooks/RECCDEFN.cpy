      *================================================================*
      * RECCDEFN - RECON DEFINITION  KSDS WCL.REC.DEFN.KSDS  LRECL 200 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * DRIVES THE GENERIC MATCHER RECB1100 (REC_DEFINITION): KEY TYPE *
      * FOR RECU1110, TOLERANCES FOR RECU1120 (REC-BR-010), PASSES     *
      * ENABLED (REC-BR-001..004), BREAK OWNER AND BREAK KEY PREFIX.   *
      *================================================================*
       01  REC-DEFN-REC.
           05  RD-RECON-ID              PIC X(8).
           05  RD-DESCRIPTION           PIC X(40).
           05  RD-KEY-TYPE              PIC X(2).
               88  RD-KEY-TRADE-STREET      VALUE 'TS'.
               88  RD-KEY-POSITION          VALUE 'PO'.
               88  RD-KEY-CASH              VALUE 'CA'.
           05  RD-QTY-TOL               PIC S9(9)V9(4)  COMP-3.
           05  RD-AMT-TOL               PIC S9(9)V99    COMP-3.
           05  RD-PRICE-TOL-PCT         PIC S9(3)V9(4)  COMP-3.
           05  RD-PASSES.
               10  RD-PASS-ON           PIC X(1) OCCURS 4.
           05  RD-MAX-GROUP             PIC 9(1).
           05  RD-OWNER-ROLE            PIC X(8).
           05  RD-RULE-ID               PIC X(12).
           05  RD-BRK-PREFIX            PIC X(4).
           05  RD-STATUS                PIC X(1).
               88  RD-ACTIVE                VALUE 'A'.
           05  FILLER                   PIC X(103).
