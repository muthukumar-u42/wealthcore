      *================================================================*
      * ORDCOMM - ORD ONLINE COMMAREA (OE00-OE04 PSEUDO-CONVERSATION)  *
      * CARRIED ON EVERY RETURN TRANSID/XCTL BETWEEN THE ORD SCREENS.  *
      * OC-FROM-PGM TELLS A PROGRAM WHETHER IT IS BEING ENTERED (SEND  *
      * A FRESH MAP) OR RE-ENTERED BY ITS OWN TRANSID (RECEIVE MAP).   *
      * LENGTH IS FIXED AT 600 (FILLER ABSORBS NEW FIELDS).            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  ORD-COMMAREA.
           05  OC-EYE                   PIC X(4).
               88  OC-VALID                       VALUE 'ORDC'.
           05  OC-FROM-PGM              PIC X(8).
           05  OC-RETURN-PGM            PIC X(8).
           05  OC-STATE                 PIC X(1).
               88  OC-EDITING                     VALUE ' '.
               88  OC-VERIFIED                    VALUE 'V'.
               88  OC-SUBMITTED                   VALUE 'S'.
               88  OC-HELD                        VALUE 'H'.
           05  OC-ACCOUNT               PIC X(10).
           05  OC-ORDER-ID              PIC X(16).
           05  OC-TICKET.
               10  OC-SIDE              PIC X(2).
               10  OC-SECURITY          PIC X(12).
               10  OC-QTY               PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
               10  OC-ORDER-TYPE        PIC X(2).
               10  OC-LIMIT             PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
               10  OC-TIF               PIC X(3).
               10  OC-SOLICITED         PIC X(1).
               10  OC-QTY-TXT           PIC X(13).
               10  OC-LIMIT-TXT         PIC X(12).
           05  OC-MSG                   PIC X(79).
           05  OC-BROWSE.
               10  OC-PAGE              PIC 9(4).
               10  OC-FIRST-KEY         PIC X(40).
               10  OC-LAST-KEY          PIC X(40).
               10  OC-MORE              PIC X(1).
               10  OC-STATUS-FILTER     PIC X(2).
               10  OC-LIST-ID OCCURS 10 PIC X(16).
               10  OC-SCOPE             PIC X(1).
               10  OC-SCOPE-VALUE       PIC X(10).
               10  OC-TSQ-ITEMS         PIC 9(4).
      *> FIXED 600 BYTES: EVERY ORD PROGRAM DECLARES DFHCOMMAREA X(600)
           05  FILLER                   PIC X(133).
