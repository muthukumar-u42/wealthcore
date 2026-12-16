      *================================================================*
      * CSHCOMM - CSH ONLINE COMMAREA (CS00-CS07 PSEUDO-CONVERSATION)  *
      * CARRIED ON EVERY RETURN TRANSID/XCTL BETWEEN THE CSH SCREENS.  *
      * SC-FROM-PGM TELLS A PROGRAM WHETHER IT IS BEING ENTERED (SEND  *
      * A FRESH MAP) OR RE-ENTERED BY ITS OWN TRANSID (RECEIVE MAP).   *
      * SC-ACCOUNT / SC-WIRE-ID ARE THE CONTEXT PASSED BETWEEN SCREENS.*
      * SC-WIRE HOLDS THE WIRE BEING ENTERED UNTIL IT IS CONFIRMED ON  *
      * THE VERIFY SCREEN.                                             *
      * LENGTH IS FIXED AT 600 (FILLER ABSORBS NEW FIELDS).            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-COMMAREA.
           05  SC-EYE                   PIC X(4).
               88  SC-VALID                       VALUE 'CSHC'.
           05  SC-FROM-PGM              PIC X(8).
           05  SC-RETURN-PGM            PIC X(8).
           05  SC-STATE                 PIC X(1).
           05  SC-ACCOUNT               PIC X(10).
           05  SC-WIRE-ID               PIC X(20).
           05  SC-MSG                   PIC X(79).
           05  SC-PAGE                  PIC 9(4).
           05  SC-WIRE.
               10  SC-W-AMOUNT          PIC S9(13)V99.
               10  SC-W-AMOUNT-TXT      PIC X(18).
               10  SC-W-BENE            PIC X(12).
               10  SC-W-BENE-ADDED      PIC X(8).
               10  SC-W-THIRD           PIC X(1).
               10  SC-W-LOA             PIC X(20).
           05  SC-JOURNAL.
               10  SC-J-TO              PIC X(10).
               10  SC-J-AMOUNT          PIC S9(13)V99.
               10  SC-J-AMOUNT-TXT      PIC X(18).
               10  SC-J-LOA             PIC X(20).
               10  SC-J-CODE            PIC X(2).
               10  SC-J-CHECKER         PIC X(8).
      *> RETURN STACK: A SCREEN PUSHES ITSELF BEFORE IT XCTLS TO ANOTHER
      *> SCREEN; PF3 POPS THE CALLER (EMPTY STACK -> CASH MENU).
           05  SC-STACK-N               PIC 9(2).
           05  SC-STACK OCCURS 6        PIC X(8).
      *> ACTIVITY BROWSE FILTERS (CS04)
           05  SC-ACT-TYPE              PIC X(6).
           05  SC-ACT-FROM              PIC X(8).
           05  SC-ACT-TO                PIC X(8).
      *> WIRE ENTRY IDEMPOTENCY (CS01/CS02): REQUEST ID ASSIGNED WHEN
      *> THE WIRE IS SENT TO VERIFY; SC-W-REQ-ST 'D' = ALREADY CREATED
           05  SC-W-REQ-ID              PIC X(36).
           05  SC-W-REQ-ST              PIC X(1).
      *> FIXED 600 BYTES: EVERY CSH PROGRAM DECLARES DFHCOMMAREA X(600)
      *> JOURNAL CS07: TAX YEAR OF AN IRA CONTRIBUTION
           05  SC-J-TAX-YEAR            PIC X(4).
      *> FIXED 600 BYTES: EVERY CSH PROGRAM DECLARES DFHCOMMAREA X(600)
           05  FILLER                   PIC X(10).
