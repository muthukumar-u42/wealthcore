      *================================================================*
      * FEECDEFR - DEFERRED ADVISORY FEE REVENUE TO GLX (FEEB7300)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 200. ONE RECORD PER ADVISORY FEE INVOICE BILLED IN       *
      * ADVANCE (BILL TYPE Q QUARTERLY, N NEW ACCOUNT) WHOSE SERVICE   *
      * PERIOD COVERS THE BUSINESS DATE, PLUS ONE RECORD PER           *
      * TERMINATION REFUND (BILL TYPE T) ISSUED ON OR BEFORE THE       *
      * BUSINESS DATE FOR AN ACCOUNT WHOSE QUARTER IS STILL RUNNING.   *
      * GLX-BR-021: FEES BILLED IN ADVANCE ARE DEFERRED (2500-00) AND  *
      * RECOGNISED DAILY BY ACTUAL DAYS; RECOGNISED TO DATE =          *
      * ROUND(FEE X DAYS ELAPSED / DAYS IN PERIOD), THE LAST DAY OF    *
      * THE PERIOD TAKES THE REMAINDER.                                *
      * DR-KIND: BILL DEFERRAL OF A BILL; RFND TERMINATION REFUND,     *
      *   DR-FEE NEGATIVE, RECOGNISED FROM THE DAY AFTER THE CLOSURE.  *
      * DR-DEFERRED = DR-FEE - DR-RECOG-TO-DATE (UNEARNED PART).       *
      * FILES WCL.FEE.JFEEDEFR.DEFREV(+1) AND WCL.FEE.DEFRCUR ARE      *
      * FRAMED BY HD/TL (WCSU0030). DR-SORT-SEQ: 0 HD, 1 BILL,         *
      * 2 RFND, 4 TL.                                                  *
      *================================================================*
       01  FEE-DEFREV-REC.
           05  DR-REC-TYPE              PIC X(2).
           05  DR-ACCOUNT-NO            PIC X(10).
           05  DR-PERIOD                PIC X(6).
           05  DR-BILL-TYPE             PIC X(1).
           05  DR-INVOICE-ID            PIC X(16).
           05  DR-HOUSEHOLD-ID          PIC X(10).
           05  DR-KIND                  PIC X(4).
           05  DR-STATUS                PIC X(2).
           05  DR-FEE                   PIC S9(13)V99 COMP-3.
           05  DR-PERIOD-START          PIC 9(8).
           05  DR-PERIOD-END            PIC 9(8).
           05  DR-PERIOD-DAYS           PIC 9(3).
           05  DR-DAYS-ELAPSED          PIC 9(3).
           05  DR-RECOG-TO-DATE         PIC S9(13)V99 COMP-3.
           05  DR-RECOG-TODAY           PIC S9(13)V99 COMP-3.
           05  DR-RECOG-MTD             PIC S9(13)V99 COMP-3.
           05  DR-DEFERRED              PIC S9(13)V99 COMP-3.
           05  DR-ISSUE-DATE            PIC 9(8).
           05  DR-BUS-DATE              PIC 9(8).
           05  DR-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(54).
           05  DR-SORT-SEQ              PIC X(1).
