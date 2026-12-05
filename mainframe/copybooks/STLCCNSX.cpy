      *================================================================*
      * STLCCNSX - CNS PROJECTION EXTRACT (STLB2100 -> SORT -> STLB2200)
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * LRECL 120. QUANTITIES/MONEY ZONED SO SORT CARDS CAN READ THEM.
      * SORT KEY: SETTLE DATE (3,8) SECURITY (11,12) TRADE ID (25,20).
      *================================================================*
       01  STL-CNSX-REC.
           05  CX-REC-TYPE              PIC X(2).
               88  CX-IS-DETAIL             VALUE 'CX'.
           05  CX-SETTLE-DATE           PIC 9(8).
           05  CX-SECURITY-ID           PIC X(12).
           05  CX-SIDE                  PIC X(2).
           05  CX-TRADE-ID              PIC X(20).
           05  CX-ACCOUNT-NO            PIC X(10).
           05  CX-ACCT-CLASS            PIC X(1).
               88  CX-CLIENT                VALUE 'C'.
               88  CX-HOUSE                 VALUE 'H'.
               88  CX-ERROR                 VALUE 'E'.
           05  CX-QTY                   PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
           05  CX-MONEY                 PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
           05  CX-TRADE-DATE            PIC 9(8).
           05  FILLER                   PIC X(23).
