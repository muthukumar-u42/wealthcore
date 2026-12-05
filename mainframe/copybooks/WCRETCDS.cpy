      *================================================================*
      * WCRETCDS - RETURN CODES, USER ABENDS, SP RESULT CODES          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULES: BO-003, WC-SP-002                                       *
      *================================================================*
       01  WC-RETURN-CODES.
           05  RC-OK                    PIC S9(4) COMP VALUE 0.
           05  RC-WARNING               PIC S9(4) COMP VALUE 4.
           05  RC-ERROR                 PIC S9(4) COMP VALUE 8.
           05  RC-SEVERE                PIC S9(4) COMP VALUE 12.
           05  RC-FATAL                 PIC S9(4) COMP VALUE 16.
       01  WC-USER-ABENDS.
           05  AB-FILE-CONTROL          PIC X(5) VALUE 'U0100'.
           05  AB-DB2-ERROR             PIC X(5) VALUE 'U0200'.
           05  AB-ALLOC-RESIDUAL        PIC X(5) VALUE 'U0221'.
           05  AB-BUS-DATE              PIC X(5) VALUE 'U0300'.
           05  AB-CHECKPOINT            PIC X(5) VALUE 'U0400'.
           05  AB-VSAM-ERROR            PIC X(5) VALUE 'U0500'.
       01  WC-SP-RESULTS.
           05  SPR-OK                   PIC X(4) VALUE '0000'.
           05  SPR-DUPLICATE            PIC X(4) VALUE '0001'.
           05  SPR-BUSINESS-REJECT      PIC X(1) VALUE '1'.
           05  SPR-TECHNICAL            PIC X(4) VALUE '8000'.
