      *================================================================*
      * ADVCPAYO - MONTHLY ADVISOR PAYOUT  KSDS WCx.ADV.PAYOUT.KSDS    *
      *            LRECL 200, KEY PO-KEY (ADVISOR + COMP PERIOD)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * FOOTING (ADV-BR-061): PO-LEG-PAYOUT + PO-CLAW-PAYOUT +          *
      *   PO-TIER-ADJ + PO-GUAR-ADJ = PO-GROSS;                        *
      *   PO-GROSS - PO-DEFERRED + PO-RECEIVABLE = PO-NET (BEFORE THE   *
      *   SUNSET SPLIT; ADVB5300 THEN ADDS PO-SUNSET-ADJ TO PO-NET).   *
      *================================================================*
       01  ADV-PAYOUT-REC.
           05  PO-KEY.
               10  PO-ADVISOR-ID        PIC X(8).
               10  PO-PERIOD            PIC 9(6).
           05  PO-T12-START             PIC S9(11)V99   COMP-3.
           05  PO-RATE-START            PIC S9(1)V9(4)  COMP-3.
           05  PO-RATE-END              PIC S9(1)V9(4)  COMP-3.
           05  PO-PROD-COMM             PIC S9(11)V99   COMP-3.
           05  PO-PROD-CLAW             PIC S9(11)V99   COMP-3.
           05  PO-LEG-PAYOUT            PIC S9(9)V99    COMP-3.
           05  PO-CLAW-PAYOUT           PIC S9(9)V99    COMP-3.
           05  PO-TIER-ADJ              PIC S9(9)V99    COMP-3.
           05  PO-GUAR-ADJ              PIC S9(9)V99    COMP-3.
           05  PO-GROSS                 PIC S9(9)V99    COMP-3.
           05  PO-DEFERRED              PIC S9(9)V99    COMP-3.
           05  PO-RECEIVABLE            PIC S9(9)V99    COMP-3.
           05  PO-NET                   PIC S9(9)V99    COMP-3.
           05  PO-LEG-CNT               PIC 9(5).
           05  PO-PAY-DATE              PIC 9(8).
           05  PO-STATUS                PIC X(1).
               88  PO-CALCULATED            VALUE 'C'.
           05  PO-RUN-ID                PIC X(16).
           05  PO-SUNSET-ADJ            PIC S9(9)V99    COMP-3.
           05  FILLER                   PIC X(75).
