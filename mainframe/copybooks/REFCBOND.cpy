      *================================================================*
      * REFCBOND - BOND TERMS  KSDS WCx.REF.BONDTERM.KSDS  LRECL 200   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  REF-BONDTERM-REC.
           05  BT-SECURITY-ID           PIC X(12).
           05  BT-COUPON-RATE           PIC S9(3)V9(8)  COMP-3.
           05  BT-COUPON-FREQ           PIC 9(2).
           05  BT-DAY-COUNT             PIC X(4).
           05  BT-EOM-FLAG              PIC X(1).
           05  BT-ISSUE-DATE            PIC 9(8).
           05  BT-DATED-DATE            PIC 9(8).
           05  BT-FIRST-CPN-DATE        PIC 9(8).
           05  BT-MATURITY-DATE         PIC 9(8).
           05  BT-CALL-FLAG             PIC X(1).
           05  BT-PAR                   PIC S9(7)V99    COMP-3.
           05  BT-MIN-PIECE             PIC 9(9).
           05  BT-FLAT-FLAG             PIC X(1).
           05  BT-RATING-BUCKET         PIC X(4).
           05  BT-FIRST-CALL-DATE       PIC 9(8).
           05  BT-FIRST-CALL-PRICE      PIC S9(5)V9(4)  COMP-3.
           05  FILLER                   PIC X(110).
