      *================================================================*
      * PRTCAMDL - ACCOUNT TO MODEL ASSIGNMENT                         *
      *            WCx.PRT.ACCTMDL.KSDS LRECL 80, KEY MA-ACCOUNT-NO    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  PRT-ACCTMDL-REC.
           05  MA-ACCOUNT-NO            PIC X(10).
           05  MA-MODEL-ID              PIC X(8).
           05  MA-STATUS                PIC X(1).
               88  MA-ACTIVE                VALUE 'A'.
           05  MA-EFF-DATE              PIC 9(8).
           05  MA-ASSIGNED-BY           PIC X(8).
           05  FILLER                   PIC X(45).
