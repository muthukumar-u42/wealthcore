      *================================================================*
      * ADVCOMM - ADV ONLINE COMMAREA (AD01-AD04 PSEUDO-CONVERSATION)  *
      * CC-FROM-PGM TELLS A PROGRAM WHETHER IT IS BEING ENTERED OR     *
      * RE-ENTERED BY ITS OWN TRANSID. CC-ADVISOR IS THE CONTEXT.      *
      * LENGTH IS FIXED AT 600.                                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  ADV-COMMAREA.
           05  AC-EYE                   PIC X(4).
               88  AC-VALID                       VALUE 'ADVC'.
           05  AC-FROM-PGM              PIC X(8).
           05  AC-ADVISOR               PIC X(8).
           05  AC-MSG                   PIC X(79).
           05  FILLER                   PIC X(501).
