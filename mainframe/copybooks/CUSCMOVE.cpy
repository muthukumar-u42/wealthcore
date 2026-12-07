      *================================================================*
      * CUSCMOVE - CUSTODY LOCATION MOVEMENT JOURNAL                   *
      *            WCx.CUS.LOCMOVE.KSDS LRECL 120, KEY MV-KEY (21)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE DOUBLE-ENTRY MOVEMENT PER SOURCE EVENT (CUS-BR-002): THE   *
      * FROM LOCATION GOES -Q, THE TO LOCATION +Q. 'STRT' IS THE       *
      * STREET SIDE (CNS / DVP COUNTERPARTY) - NOT A CUSTOMER HOLDING. *
      * THE KEY (SOURCE REFERENCE + LEG) MAKES A RERUN POST NOTHING.   *
      * A BUY-IN CLOSE IS TWO LEGS ON THE FAIL ACCOUNT: 1 RECEIPT      *
      * STRT -> DTC, 2 DELIVERY DTC -> STRT (NET ZERO, AUDITED).       *
      *================================================================*
       01  CUS-MOVE-REC.
           05  MV-KEY.
               10  MV-SOURCE-REF        PIC X(20).
               10  MV-LEG               PIC 9(1).
           05  MV-SOURCE                PIC X(4).
               88  MV-SRC-SETTLE            VALUE 'STL '.
               88  MV-SRC-BUYIN             VALUE 'BYIN'.
           05  MV-ACCOUNT-NO            PIC X(10).
           05  MV-SECURITY-ID           PIC X(12).
           05  MV-FROM-LOC              PIC X(4).
           05  MV-TO-LOC                PIC X(4).
           05  MV-QTY                   PIC S9(13)V9(4) COMP-3.
           05  MV-BUS-DATE              PIC 9(8).
           05  MV-SETTLE-METHOD         PIC X(4).
           05  MV-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(28).
