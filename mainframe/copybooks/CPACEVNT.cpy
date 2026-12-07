      *================================================================*
      * CPACEVNT - CORPORATE-ACTION EVENT (GOLDEN COPY)                *
      *            WCx.CPA.EVENT.KSDS LRECL 240, KEY EV-EVENT-ID (16)  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER EVENT WITH ITS KEY DATES (CPA-BR-010/011) AND   *
      * TERMS. LIFE CYCLE: ANNOUNCD -> CONFIRMD (TWO SOURCES AGREE OR  *
      * MAKER-CHECKER, CPA-BR-001) -> SNAPPED (RECORD-DATE HOLDERS ON  *
      * HOLDSNAP) -> ENTITLED (ENTL ROWS) -> PAID. TOTALS ARE STAMPED  *
      * BY THE JOB THAT MOVES THE STATUS. CANCLD = VENDOR CANCEL       *
      * BEFORE THE RECORD DATE. EV-DUE-BILL Y = LARGE DISTRIBUTION     *
      * (>= 25% OF THE SHARE VALUE): EX-DATE AFTER THE PAY DATE.       *
      *================================================================*
       01  CPA-EVENT-REC.
           05  EV-EVENT-ID              PIC X(16).
           05  EV-EVENT-TYPE            PIC X(4).
               88  EV-CASH-DIV              VALUE 'CDIV'.
               88  EV-STOCK-DIV             VALUE 'SDIV'.
               88  EV-SPLIT                 VALUE 'SPLT'.
               88  EV-REV-SPLIT             VALUE 'RSPL'.
               88  EV-MERGER                VALUE 'MRGR'.
               88  EV-COUPON                VALUE 'CPN '.
           05  EV-SECURITY-ID           PIC X(12).
           05  EV-NEW-SECURITY-ID       PIC X(12).
           05  EV-ANNOUNCE-DATE         PIC 9(8).
           05  EV-EX-DATE               PIC 9(8).
           05  EV-RECORD-DATE           PIC 9(8).
           05  EV-PAY-DATE              PIC 9(8).
           05  EV-ELECT-DEADLINE        PIC 9(8).
           05  EV-RATE                  PIC S9(5)V9(6)  COMP-3.
           05  EV-RATIO-NEW             PIC 9(5).
           05  EV-RATIO-OLD             PIC 9(5).
           05  EV-CASH-PER-SHARE        PIC S9(7)V9(6)  COMP-3.
           05  EV-CIL-PRICE             PIC S9(7)V9(6)  COMP-3.
           05  EV-STATUS                PIC X(8).
               88  EV-ANNOUNCED             VALUE 'ANNOUNCD'.
               88  EV-CONFIRMED             VALUE 'CONFIRMD'.
               88  EV-SNAPPED               VALUE 'SNAPPED '.
               88  EV-ENTITLED              VALUE 'ENTITLED'.
               88  EV-PAID                  VALUE 'PAID    '.
               88  EV-DEFAULTED             VALUE 'DEFAULTD'.
               88  EV-CANCELLED             VALUE 'CANCLD  '.
           05  EV-MANDATORY             PIC X(1).
           05  EV-DEFAULT-OPTION        PIC X(4).
           05  EV-SOURCE-CNT            PIC 9(1).
           05  EV-QUALIFIED             PIC X(1).
           05  EV-HOLDER-CNT            PIC 9(7).
           05  EV-ELIG-TOTAL            PIC S9(13)V9(4) COMP-3.
           05  EV-GROSS-TOTAL           PIC S9(13)V99   COMP-3.
           05  EV-WHT-TOTAL             PIC S9(13)V99   COMP-3.
           05  EV-STATUS-DATE           PIC 9(8).
           05  EV-LAST-RUN-ID           PIC X(16).
           05  EV-SOURCE-1              PIC X(8).
           05  EV-SOURCE-2              PIC X(8).
           05  EV-DUE-BILL              PIC X(1).
           05  FILLER                   PIC X(38).
