      *================================================================*
      * FEECINVR - INVOICE EXTRACT TO RPT (FEEB2700)                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 200. ONE RECORD PER FEE INVOICE ISSUED ON THE BUSINESS   *
      * DATE. IV-KIND: BILL (Q QUARTERLY, N NEW ACCOUNT), RFND         *
      * (T TERMINATION REFUND), FLOW (F FLOW ADJUSTMENT), OTHR.        *
      * FILES WCL.FEE.JFEEINVC.INVOICES(+1) AND WCL.FEE.INVCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). IV-SORT-SEQ: 0 HD, 1 BILL,         *
      * 2 RFND / FLOW, 3 OTHR, 4 TL.                                   *
      *================================================================*
       01  FEE-INVOICE-EXTRACT.
           05  IV-REC-TYPE              PIC X(2).
           05  IV-CLIENT-ID             PIC X(10).
           05  IV-ACCOUNT-NO            PIC X(10).
           05  IV-HOUSEHOLD-ID          PIC X(10).
           05  IV-INVOICE-ID            PIC X(16).
           05  IV-PERIOD                PIC X(6).
           05  IV-BILL-TYPE             PIC X(1).
           05  IV-KIND                  PIC X(4).
           05  IV-STATUS                PIC X(2).
           05  IV-ACCT-TYPE             PIC X(2).
           05  IV-AMOUNT                PIC S9(13)V99 COMP-3.
           05  IV-ISSUE-DATE            PIC 9(8).
           05  IV-PERIOD-START          PIC 9(8).
           05  IV-PERIOD-END            PIC 9(8).
           05  IV-BUS-DATE              PIC 9(8).
           05  IV-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(80).
           05  IV-SORT-SEQ              PIC X(1).
