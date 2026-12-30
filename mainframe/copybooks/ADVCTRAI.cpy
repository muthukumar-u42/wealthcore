      *================================================================*
      * ADVCTRAI - TRAIL (12B-1) RECEIPT, LANDED FROM trails.yaml      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER TRAIL RECEIPT OF AN ACCOUNT, AS      *
      * RECEIVED FROM THE FUND COMPANY. ADV-BR-012: TRAILS (12B-1,     *
      * ILLUSTRATIVE) CREDITED ON RECEIPT.                             *
      * TI-RECEIPT-DATE 0 = RECEIVED ON THE BUSINESS DATE.             *
      * FILE WCL.ADV.IN.TRAIL(+1), FRAMED BY HD/TL (WCSU0030).         *
      *================================================================*
       01  ADV-TRAIL-RECEIPT.
           05  TI-REC-TYPE              PIC X(2).
           05  TI-RECEIPT-ID            PIC X(16).
           05  TI-ACCOUNT-NO            PIC X(10).
           05  TI-FUND-ID               PIC X(12).
           05  TI-AMOUNT                PIC S9(13)V99 COMP-3.
           05  TI-RECEIPT-DATE          PIC 9(8).
           05  FILLER                   PIC X(94).
