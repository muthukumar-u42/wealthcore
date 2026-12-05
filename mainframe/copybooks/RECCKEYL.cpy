      *================================================================*
      * RECCKEYL - RECU1110 KEY BUILDER LINKAGE                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  REC-KEY-PARMS.
           05  KB-KEY-TYPE              PIC X(2).
           05  KB-TRADE-DATE            PIC 9(8).
           05  KB-CUSIP                 PIC X(9).
           05  KB-SIDE                  PIC X(2).
           05  KB-QTY                   PIC S9(13)V9(4) COMP-3.
           05  KB-CONTRA                PIC X(8).
           05  KB-ACCOUNT               PIC X(10).
           05  KB-LOCATION              PIC X(4).
           05  KB-VALUE-DATE            PIC 9(8).
           05  KB-AMOUNT                PIC S9(13)V99   COMP-3.
           05  KB-REF                   PIC X(20).
           05  KB-KEY-OUT               PIC X(60).
           05  KB-RC                    PIC 9(2).
               88  KB-OK                    VALUE 0.
               88  KB-BAD-TYPE              VALUE 8.
