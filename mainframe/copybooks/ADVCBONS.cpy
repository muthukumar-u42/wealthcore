      *================================================================*
      * ADVCBONS - BONUS CALCULATION (ADVB3500)                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 150. ONE RECORD PER ADVISOR.                             *
      * ADV-BR-031: >= 10 YEARS SERVICE -> +1 PP ON THE GRID,          *
      * CAPPED AT 46%.                                                 *
      * ADV-BR-030: GROWTH BONUS AT YEAR END FROM NET NEW ASSETS.      *
      * NO NET-NEW-ASSETS SOURCE EXISTS, SO THE GROWTH BONUS IS 0.     *
      * BN-RESULT: NONE  NO SERVICE ADJUSTMENT AND NO GROWTH BONUS;    *
      *            SERV  SERVICE ADJUSTMENT APPLIED;                   *
      *            NOGD  ADVISOR GRID NOT FOUND.                       *
      * FILES WCL.ADV.JADVBONS.BONUS(+1) AND WCL.ADV.BONSCUR ARE       *
      * FRAMED BY HD/TL (WCSU0030). BN-SORT-SEQ: 0 HD, 1 NONE,         *
      * 2 SERV, 3 NOGD, 4 TL.                                          *
      *================================================================*
       01  ADV-BONUS-REC.
           05  BN-REC-TYPE              PIC X(2).
           05  BN-ADVISOR-ID            PIC X(8).
           05  BN-SERVICE-YEARS         PIC 9(2).
           05  BN-T12                   PIC S9(11)V99 COMP-3.
           05  BN-NNA                   PIC S9(13)V99 COMP-3.
           05  BN-GRID-RATE             PIC S9(1)V9(4) COMP-3.
           05  BN-SERVICE-RATE          PIC S9(1)V9(4) COMP-3.
           05  BN-ADJ-RATE              PIC S9(1)V9(4) COMP-3.
           05  BN-GROWTH-PCT            PIC S9(1)V9(4) COMP-3.
           05  BN-GROWTH-BONUS          PIC S9(9)V99 COMP-3.
           05  BN-RESULT                PIC X(4).
           05  BN-BUS-DATE              PIC 9(8).
           05  BN-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(76).
           05  BN-SORT-SEQ              PIC X(1).
