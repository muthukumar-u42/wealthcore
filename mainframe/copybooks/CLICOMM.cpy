      *================================================================*
      * CLICOMM - CLI ONLINE COMMAREA (CL00-CL08 PSEUDO-CONVERSATION)  *
      * CARRIED ON EVERY RETURN TRANSID/XCTL BETWEEN THE CLI SCREENS.  *
      * CC-FROM-PGM TELLS A PROGRAM WHETHER IT IS BEING ENTERED (SEND  *
      * A FRESH MAP) OR RE-ENTERED BY ITS OWN TRANSID (RECEIVE MAP).   *
      * CC-CLIENT / CC-ACCOUNT ARE THE CONTEXT PASSED BETWEEN SCREENS. *
      * LENGTH IS FIXED AT 600 (FILLER ABSORBS NEW FIELDS).            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CLI-COMMAREA.
           05  CC-EYE                   PIC X(4).
               88  CC-VALID                       VALUE 'CLIC'.
           05  CC-FROM-PGM              PIC X(8).
           05  CC-RETURN-PGM            PIC X(8).
           05  CC-STATE                 PIC X(1).
           05  CC-CLIENT                PIC X(10).
           05  CC-ACCOUNT               PIC X(10).
           05  CC-MSG                   PIC X(79).
           05  CC-SEARCH.
               10  CC-SRCH-ID           PIC X(10).
               10  CC-SRCH-NAME         PIC X(30).
           05  CC-BROWSE.
               10  CC-PAGE              PIC 9(4).
               10  CC-TSQ-ITEMS         PIC 9(4).
               10  CC-LIST-KEY OCCURS 8 PIC X(10).
      *> RETURN STACK: A SCREEN PUSHES ITSELF BEFORE IT XCTLS TO ANOTHER
      *> SCREEN; PF3 POPS THE CALLER (EMPTY STACK -> CLIENT SEARCH).
           05  CC-STACK-N               PIC 9(2).
           05  CC-STACK OCCURS 6        PIC X(8).
      *> FIXED 600 BYTES: EVERY CLI PROGRAM DECLARES DFHCOMMAREA X(600)
           05  FILLER                   PIC X(302).
