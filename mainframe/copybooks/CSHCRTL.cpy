      *================================================================*
      * CSHCRTL  - CALL INTERFACE FOR CSHU3210 (TIER RATE RESOLVER)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-RATE-PARMS.
           05  RP-TYPE                  PIC X(2).
           05  RP-AS-OF-DATE            PIC 9(8).
           05  RP-BALANCE               PIC S9(13)V99   COMP-3.
           05  RP-BASE-RATE             PIC S9(3)V9(6)  COMP-3.
           05  RP-RATE                  PIC S9(3)V9(6)  COMP-3.
           05  RP-TIER-SEQ              PIC 9(2).
           05  RP-RESULT                PIC X(2).
               88  RP-OK                    VALUE '00'.
               88  RP-NO-TIER               VALUE '23'.
               88  RP-FILE-ERROR            VALUE '35'.
