      *================================================================*
      * FEECRFND - FEE REFUND PAYMENT RESULT (FEEB3300)                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER OPEN REFUND / CREDIT INVOICE         *
      * (FI-STATUS IS, NEGATIVE AMOUNT) ISSUED BEFORE THE BUSINESS     *
      * DATE.                                                          *
      * RF-RESULT: RFND CREDITED TO THE ACCOUNT (SWEEP), INVOICE PD;   *
      *   HOLD NOT CREDITED (ACCOUNT UNKNOWN, NO CASH BALANCE, OR      *
      *   REFUND OF A QUARTER BILL THAT IS NOT PAID).                  *
      * RF-REFUND IS THE AMOUNT CREDITED (POSITIVE).                   *
      * FILES WCL.FEE.JFEEFREF.REFUND(+1) AND WCL.FEE.RFNDCUR ARE      *
      * FRAMED BY HD/TL (WCSU0030). RF-SORT-SEQ: 0 HD, 1 RFND,         *
      * 2 HOLD, 3 TL.                                                  *
      *================================================================*
       01  FEE-REFUND-REC.
           05  RF-ACCOUNT-NO            PIC X(10).
           05  RF-PERIOD                PIC X(6).
           05  RF-BILL-TYPE             PIC X(1).
           05  RF-INVOICE-ID            PIC X(16).
           05  RF-HOUSEHOLD-ID          PIC X(10).
           05  RF-BUS-DATE              PIC 9(8).
           05  RF-ISSUE-DATE            PIC 9(8).
           05  RF-RESULT                PIC X(4).
           05  RF-ACCT-TYPE             PIC X(2).
           05  RF-ACCT-STATUS           PIC X(8).
           05  RF-ORIG-STATUS           PIC X(2).
           05  RF-AMOUNT                PIC S9(13)V99 COMP-3.
           05  RF-REFUND                PIC S9(13)V99 COMP-3.
           05  RF-SWEEP-AFTER           PIC S9(13)V99 COMP-3.
           05  RF-MOVE-ID               PIC X(16).
           05  RF-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(18).
           05  RF-SORT-SEQ              PIC X(1).
