      *================================================================*
      * CUSCSTKP - STOCK-RECORD BALANCE PROOF  LRECL 120               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER SECURITY. FILE WCL.CUS.JCUSSTKR.STKPROOF(+1),   *
      * FRAMED BY HD/TL. SR-RESULT IS BALANCED OR BREAK.               *
      * CUS-BR-001: OWNERSHIP = SETTLED LONG + ABS(SHORT).             *
      * DIFFERENCE = OWNERSHIP - SUM OF LOCATION QUANTITIES.           *
      *================================================================*
       01  CUS-STKPROOF-REC.
           05  SR-REC-TYPE              PIC X(2).
           05  SR-SECURITY-ID           PIC X(12).
           05  SR-OWNERSHIP             PIC S9(13)V9(4) COMP-3.
           05  SR-LOCATED               PIC S9(13)V9(4) COMP-3.
           05  SR-DIFFERENCE            PIC S9(13)V9(4) COMP-3.
           05  SR-RESULT                PIC X(8).
           05  SR-BUS-DATE              PIC 9(8).
           05  FILLER                   PIC X(63).
