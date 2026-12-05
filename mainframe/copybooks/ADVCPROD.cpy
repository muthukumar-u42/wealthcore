      *================================================================*
      * ADVCPROD - DAILY PRODUCTION CREDIT KSDS WCx.ADV.PRODDLY.KSDS   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  ADV-PROD-REC.
           05  PD-KEY.
               10  PD-ADVISOR-ID        PIC X(8).
               10  PD-PERIOD            PIC 9(6).
               10  PD-TRADE-ID          PIC X(20).
               10  PD-LEG-NO            PIC 9(1).
           05  PD-BUS-DATE              PIC 9(8).
           05  PD-SOURCE                PIC X(4).
               88  PD-SRC-COMMISSION        VALUE 'COMM'.
               88  PD-SRC-FEE               VALUE 'FEE '.
               88  PD-SRC-CLAWBACK          VALUE 'CLAW'.
           05  PD-ROLE                  PIC X(1).
           05  PD-SPLIT-PCT             PIC S9(3)V9(4)  COMP-3.
           05  PD-CREDIT                PIC S9(9)V99    COMP-3.
           05  PD-TRADE-COMMISSION      PIC S9(9)V99    COMP-3.
           05  PD-DISCOUNT-AMT          PIC S9(9)V99    COMP-3.
           05  PD-ORIG-TRADE-ID         PIC X(20).
           05  PD-ORIG-PERIOD           PIC 9(6).
           05  PD-ORIG-RATE             PIC S9(1)V9(4)  COMP-3.
           05  PD-RATE-APPLIED          PIC S9(1)V9(4)  COMP-3.
           05  PD-PAYOUT                PIC S9(9)V99    COMP-3.
           05  PD-STATUS                PIC X(1).
               88  PD-LOADED                VALUE 'L'.
               88  PD-ACCRUED               VALUE 'A'.
               88  PD-PAID                  VALUE 'P'.
           05  PD-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(30).
