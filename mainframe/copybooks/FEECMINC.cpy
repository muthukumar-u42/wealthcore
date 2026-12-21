      *================================================================*
      * FEECMINC - MINIMUM / CAP CHECK OF THE BILLING DETAIL           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER BILLING UNIT OF A PERIOD: A          *
      * HOUSEHOLD (BILL TYPE Q) OR A NEW ACCOUNT (BILL TYPE N).        *
      * MC-RESULT: MINQ MINIMUM APPLIED, CAPQ CAP APPLIED (CAP WINS),  *
      *   BOTH MINIMUM THEN CAP, NONE NO OVERRIDE, DIFF BILLED         *
      *   AMOUNTS DIFFER FROM THE RECOMPUTED FEE-BR-013 AMOUNTS.       *
      * MC-SORT-SEQ: 0 HD, 1 DIFF, 2 OVERRIDES, 3 NONE, 4 TL.          *
      * FILES WCL.FEE.JFEEMINC.MINCAP(+1) AND WCL.FEE.MINCUR ARE       *
      * FRAMED BY HD/TL (WCSU0030).                                    *
      *================================================================*
       01  FEE-MINCAP-REC.
           05  MC-PERIOD                PIC X(6).
           05  MC-HOUSEHOLD-ID          PIC X(10).
           05  MC-ACCOUNT-NO            PIC X(10).
           05  MC-BILL-TYPE             PIC X(1).
           05  MC-BUS-DATE              PIC 9(8).
           05  MC-RESULT                PIC X(4).
           05  MC-ACCT-CNT              PIC 9(3).
           05  MC-DAYS                  PIC 9(3).
           05  MC-YEAR-DAYS             PIC 9(3).
           05  MC-HH-AUM                PIC S9(13)V99 COMP-3.
           05  MC-GROSS-FEE             PIC S9(13)V99 COMP-3.
           05  MC-MIN-ADJ               PIC S9(13)V99 COMP-3.
           05  MC-CAP-ADJ               PIC S9(13)V99 COMP-3.
           05  MC-EXP-MIN-ADJ           PIC S9(13)V99 COMP-3.
           05  MC-EXP-CAP-ADJ           PIC S9(13)V99 COMP-3.
           05  MC-CAP-AMOUNT            PIC S9(13)V99 COMP-3.
           05  MC-NET-FEE               PIC S9(13)V99 COMP-3.
           05  MC-EXP-NET               PIC S9(13)V99 COMP-3.
           05  MC-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(13).
           05  MC-SORT-SEQ              PIC X(1).
