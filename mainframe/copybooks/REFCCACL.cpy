      *================================================================*
      * REFCCACL - CORPORATE-ACTION CALENDAR KSDS WCx.REF.CACAL.KSDS   *
      *            LRECL 150 (ALSO THE CORPACT FEED LAYOUT)             *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * REF KEEPS THE ANNOUNCED EVENT DATES THAT AFFECT REFERENCE DATA *
      * (SPLIT RATIO FOR REF-BR-024, SYMBOL/NAME CHANGES, DELISTINGS); *
      * CPA OWNS ENTITLEMENT PROCESSING. KEY SECURITY + EX-DATE + TYPE.*
      * CC-ACTION (FEED ONLY): A ADD, C CHANGE, X CANCEL.              *
      * TYPES: SPLT FORWARD SPLIT, RSPL REVERSE SPLIT, CDIV CASH DIV,  *
      *        SDIV STOCK DIVIDEND, DLST DELISTING, NAME NAME CHANGE.  *
      *================================================================*
       01  REF-CACAL-REC.
           05  CC-KEY.
               10  CC-SECURITY-ID       PIC X(12).
               10  CC-EX-DATE           PIC 9(8).
               10  CC-EVENT-TYPE        PIC X(4).
           05  CC-ACTION                PIC X(1).
           05  CC-EVENT-ID              PIC X(16).
           05  CC-STATUS                PIC X(3).
               88  CC-ANNOUNCED             VALUE 'ANN'.
               88  CC-CONFIRMED             VALUE 'CNF'.
               88  CC-CANCELLED             VALUE 'CXL'.
           05  CC-RATIO-NEW             PIC 9(5).
           05  CC-RATIO-OLD             PIC 9(5).
           05  CC-CASH-RATE             PIC S9(5)V9(6)
                                        SIGN LEADING SEPARATE.
           05  CC-RECORD-DATE           PIC 9(8).
           05  CC-PAY-DATE              PIC 9(8).
           05  CC-NEW-SYMBOL            PIC X(10).
           05  CC-SOURCE                PIC X(8).
           05  CC-LOAD-DATE             PIC 9(8).
           05  FILLER                   PIC X(42).
