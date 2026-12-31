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
           05  AC-SAVED.
               10  AC-AGR               PIC X(12).
               10  AC-REP               PIC X(8).
               10  AC-FROM              PIC X(8).
               10  AC-TO                PIC X(8).
               10  AC-BDATE             PIC X(8).
               10  AC-LEGS              PIC X(60).
               10  AC-APPR              PIC X(40).
               10  AC-BMGR              PIC X(1).
               10  AC-COMP              PIC X(1).
               10  AC-FIN               PIC X(1).
           05  AC-GGRID                 PIC X(10).
           05  AC-GACT                  PIC X(1).
           05  AC-GROLE                 PIC X(8).
           05  AC-ADJID                 PIC X(16).
           05  AC-AACT                  PIC X(1).
           05  AC-AROLE                 PIC X(8).
           05  FILLER                   PIC X(310).
