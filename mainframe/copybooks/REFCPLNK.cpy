      *================================================================*
      * REFCPLNK - LINKAGE FOR REFU0400 PARAMETER READ (REF-BR-040)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  REF-PARM-PARMS.
           05  PP-PARAM-ID              PIC X(16).
           05  PP-AS-OF-DATE            PIC 9(8).
           05  PP-VALUE                 PIC S9(9)V9(8)  COMP-3.
           05  PP-RESULT                PIC X(2).
               88  PP-OK                    VALUE '00'.
               88  PP-NOT-FOUND             VALUE '23'.
