      *================================================================*
      * ADVCSUNS - SUNSET (RETIRING ADVISOR) AGREEMENT                 *
      *            KSDS WCx.ADV.SUNSET.KSDS  LRECL 300                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULE ADV-BR-052: ON THE TRANSITIONED ACCOUNTS THE RETIRING     *
      * ADVISOR RECEIVES 50% / 30% / 15% OF THE SUCCESSOR'S PAYOUT IN  *
      * AGREEMENT YEARS 1 / 2 / 3; THE SUCCESSOR KEEPS THE REST.       *
      *================================================================*
       01  ADV-SUNSET-REC.
           05  SS-AGREEMENT-ID          PIC X(10).
           05  SS-RETIRING-ADV          PIC X(8).
           05  SS-SUCCESSOR-ADV         PIC X(8).
           05  SS-START-DATE            PIC 9(8).
           05  SS-STATUS                PIC X(1).
               88  SS-ACTIVE                VALUE 'A'.
           05  SS-ACCT-CNT              PIC 9(2).
           05  SS-ACCOUNT               PIC X(10) OCCURS 20 TIMES.
           05  SS-LAST-PERIOD           PIC 9(6).
           05  SS-PAID-TOTAL            PIC S9(9)V99    COMP-3.
           05  SS-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(35).
