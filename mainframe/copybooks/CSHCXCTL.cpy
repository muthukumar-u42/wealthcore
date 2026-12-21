      *================================================================*
      * CSHCXCTL - CASH EXTRACT CONTROL KSDS WCx.CSH.XTRCTL.KSDS       *
      *            LRECL 100, KEY XC-ACCOUNT-NO                        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CSHB7100 KEEPS THE LAST EXTRACTED CASH NET OF EACH ACCOUNT:    *
      * THE OPENING CASH NET OF THE NEXT BUSINESS DAY (ROLL-FORWARD    *
      * CHECK OPENING + DAY NET = CLOSING, REC-BR-010). A RERUN ON    *
      * THE SAME BUSINESS DATE KEEPS THE STORED OPENING.               *
      *================================================================*
       01  CSH-XTRCTL-REC.
           05  XC-ACCOUNT-NO            PIC X(10).
           05  XC-BUS-DATE              PIC 9(8).
           05  XC-OPEN-NET              PIC S9(13)V99   COMP-3.
           05  XC-CLOSE-NET             PIC S9(13)V99   COMP-3.
           05  XC-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(50).
