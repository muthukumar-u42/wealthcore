      *================================================================*
      * FEECBAUM - BILLING AUM (FEE.IN.BILLAUM) LRECL 150, WCFILHDR    *
      *            FRAMED. ONE ROW PER ADVISORY ACCOUNT: BILLABLE AUM  *
      *            AT THE PRIOR QUARTER-END CLOSE (PRT JPRTAUMX), OR   *
      *            THE FUNDING DATE/AUM OF AN ACCOUNT FUNDED IN THE    *
      *            BILLING QUARTER (FEE-BR-010, FEE-BR-030)            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  FEE-BILL-AUM.
           05  FA-REC-TYPE              PIC X(2).
           05  FA-ACCOUNT-NO            PIC X(10).
           05  FA-VALUATION-DATE        PIC 9(8).
           05  FA-BILLABLE-AUM          PIC S9(13)V99   COMP-3.
           05  FA-EXCLUDED-AUM          PIC S9(13)V99   COMP-3.
           05  FA-FUNDING-DATE          PIC 9(8).
           05  FA-FUNDING-AUM           PIC S9(13)V99   COMP-3.
           05  FILLER                   PIC X(97).
           05  FA-FILLER-SEQ            PIC X(1).
