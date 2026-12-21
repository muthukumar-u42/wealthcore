      *================================================================*
      * CSHCXTRC - CASH EXTRACT TO REC / RPT / RSK (CSHB7100)          *
      *            WCL.CSH.JCSHXTRC.CASHOUT(+1) LRECL 300              *
      *            WCFILHDR FRAMED (HD / TL), FILE ID CASHOUT          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CX-REC-TYPE  CX ONE RECORD PER CASH BALANCE ACCOUNT            *
      * CX-CASH-NET  CASH + SWEEP - MARGIN DEBIT (CLIENT CASH POSITION) *
      * CX-FREE-CR   FREE CREDIT = MAX(CASH, 0) + SWEEP (15C3-3 BASE)  *
      * CX-AVAILABLE AVAILABLE CASH (CSH-BR-001): CASH CREDIT + SWEEP  *
      *              - PENDING DEBITS                                  *
      * CX-WD-BLOCK  Y WHEN WITHDRAWALS ARE BLOCKED (CSH-BR-030)       *
      * CX-DAY-*     MOVEMENTS VALUED ON THE BUSINESS DATE, BY CLASS:  *
      *              SETTLE (TBUY/TSEL/TCXL), SWEEP (SWPI/SWPR/SWPX),  *
      *              MONEY MOVEMENT (ACH/CHECK/JOURNAL/WIRE), INCOME   *
      *              AND INTEREST, CORPORATE ACTION, OTHER             *
      * CX-RECON     OK / BREAK WHEN OPENING + DAY NET <> CLOSING      *
      *              CASH + SWEEP - MARGIN DEBIT (SEV 4)               *
      * CX-SORT-SEQ  1 HEADER / 2 DATA / 3 TRAILER (SORT ORDER); THE   *
      *              HEADER AND TRAILER CARRY IT IN BYTE 300 TOO       *
      *================================================================*
       01  CSH-CASH-EXTRACT.
           05  CX-REC-TYPE              PIC X(2).
           05  CX-ACCOUNT-NO            PIC X(10).
           05  CX-BUS-DATE              PIC 9(8).
           05  CX-CLIENT-ID             PIC X(10).
           05  CX-ACCT-TYPE             PIC X(2).
           05  CX-ACCT-STATUS           PIC X(8).
           05  CX-CASH-BAL              PIC S9(13)V99   COMP-3.
           05  CX-SWEEP-BAL             PIC S9(13)V99   COMP-3.
           05  CX-MARGIN-DEBIT          PIC S9(13)V99   COMP-3.
           05  CX-SHORT-BAL             PIC S9(13)V99   COMP-3.
           05  CX-PENDING-CREDIT        PIC S9(13)V99   COMP-3.
           05  CX-PENDING-DEBIT         PIC S9(13)V99   COMP-3.
           05  CX-CASH-NET              PIC S9(13)V99   COMP-3.
           05  CX-FREE-CR               PIC S9(13)V99   COMP-3.
           05  CX-AVAILABLE             PIC S9(13)V99   COMP-3.
           05  CX-WD-BLOCK              PIC X(1).
           05  CX-OPEN-NET              PIC S9(13)V99   COMP-3.
           05  CX-DAY-SETTLE            PIC S9(13)V99   COMP-3.
           05  CX-DAY-SWEEP             PIC S9(13)V99   COMP-3.
           05  CX-DAY-MONEY             PIC S9(13)V99   COMP-3.
           05  CX-DAY-INCOME            PIC S9(13)V99   COMP-3.
           05  CX-DAY-CA                PIC S9(13)V99   COMP-3.
           05  CX-DAY-OTHER             PIC S9(13)V99   COMP-3.
           05  CX-DAY-NET               PIC S9(13)V99   COMP-3.
           05  CX-DAY-CNT               PIC 9(5).
           05  CX-RECON                 PIC X(5).
           05  CX-LAST-MOVE-DATE        PIC 9(8).
           05  CX-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(88).
           05  CX-SORT-SEQ              PIC X(1).
