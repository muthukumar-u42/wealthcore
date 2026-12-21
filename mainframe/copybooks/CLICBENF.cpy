      *================================================================*
      * CLICBENF - ACCOUNT BENEFICIARY KSDS WCx.CLI.BENEF.KSDS         *
      *            LRECL 200, KEY BN-BENEF-ID (ACCOUNT + B + 2 DIGITS) *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * BATCH MIRROR OF WCL_CLI.CLI_BENEFICIARY (CLISP008, CL07): THE  *
      * PAYLOAD KEYS account_no, tier, name, relation, dob, share,     *
      * status, added_on. CSHB5600 REFRESHES IT FROM DB2 WHEN DATASRC  *
      * IS SET AND KEEPS THE LAST OFAC SCREEN RESULT ON EACH ROW.      *
      * BN-SCREEN-RES  CLR CLEAR / HIT WATCH-LIST HIT / RVW HIT KEPT   *
      *                FOR COMPLIANCE (ALREADY REPORTED, STILL OPEN)   *
      *================================================================*
       01  CLI-BENEF-REC.
           05  BN-BENEF-ID              PIC X(20).
           05  BN-ACCOUNT-NO            PIC X(10).
           05  BN-TIER                  PIC X(1).
           05  BN-NAME                  PIC X(40).
           05  BN-RELATION              PIC X(8).
           05  BN-DOB                   PIC 9(8).
           05  BN-SHARE                 PIC S9(3)V99    COMP-3.
           05  BN-STATUS                PIC X(8).
               88  BN-ACTIVE                VALUE 'ACTIVE'.
           05  BN-ADDED-ON              PIC 9(8).
           05  BN-SCREEN-DATE           PIC 9(8).
           05  BN-SCREEN-RES            PIC X(4).
           05  BN-WATCH-ENTRY           PIC X(10).
           05  BN-SCORE                 PIC 9V9(4).
           05  BN-HIT-DATE              PIC 9(8).
           05  FILLER                   PIC X(59).
